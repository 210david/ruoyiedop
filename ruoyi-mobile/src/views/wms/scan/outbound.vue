<template>
  <div class="wms-page edop-dark-page">
    <PageHeader title="扫码发货" subtitle="扫描或输入出库单号" fallback="/wms" />
    <div class="wms-content">
      <ScanPanel
        :loading="locating"
        placeholder="扫码枪扫描或手动输入出库单号"
        button-text="定位出库单"
        tip="扫描成功后自动进入该出库单的拣货办理页"
        @locate="locate"
      />

      <!-- 定位结果卡（设计稿 wms-scan-ship-v1 .res） -->
      <section v-if="result" class="edop-panel res-card">
        <button type="button" class="res-row" @click="goHandle">
          <span class="res-ico">
            <van-icon name="description-o" size="15" />
          </span>
          <span class="res-main">
            <span class="res-name">
              <span class="res-title">{{ result.typeLabel }}</span>
              <span class="wms-tag" :style="tagStyle(outboundStatusMap[result.status])">
                {{ outboundStatusMap[result.status]?.label || '-' }}
              </span>
            </span>
            <span class="res-code wms-mono">{{ result.orderNo }}</span>
            <span class="res-meta">
              {{ result.warehouseName || '-' }} · {{ result.details.length }} 项明细 · 应发
              {{ formatQty(result.totalQty) }}
            </span>
          </span>
          <van-icon class="res-arrow" name="arrow" size="12" />
        </button>
      </section>

      <!-- 收货明细（设计稿 .row 明细行） -->
      <section v-if="result && result.details.length" class="edop-panel res-card">
        <div class="panel-head">
          <h2 class="panel-title">拣货明细</h2>
          <span class="panel-sub">{{ result.details.length }} 项</span>
          <span class="head-spacer"></span>
          <button type="button" class="head-act" @click="goHandle">全部</button>
        </div>
        <div class="detail-list">
          <div v-for="detail in result.details" :key="detail.detailId" class="row">
            <span class="row-main">
              <span class="row-title">{{ detail.materialName }}</span>
              <span class="row-meta">
                {{ detail.materialCode }}
                <template v-if="detail.specModel"> · {{ detail.specModel }}</template>
              </span>
            </span>
            <span class="row-qty">
              <span class="qty-num">{{ formatQty(detail.planQty) }}</span>
              <span class="qty-unit">{{ detail.unit || '' }}</span>
            </span>
          </div>
        </div>
      </section>

      <!-- 最近扫码（本地历史，sessionStorage） -->
      <section v-if="recent.length" class="edop-panel res-card">
        <div class="panel-head">
          <h2 class="panel-title">最近扫码</h2>
          <span class="panel-sub">本地记录</span>
        </div>
        <div class="recent">
          <button
            v-for="item in recent"
            :key="item.orderId + item.time"
            type="button"
            class="recent-row"
            @click="locate(item.orderNo)"
          >
            <span class="recent-main">
              <span class="recent-name wms-mono">{{ item.orderNo }}</span>
              <span class="recent-meta">{{ item.time }}</span>
            </span>
            <van-icon class="res-arrow" name="arrow" size="12" />
          </button>
        </div>
      </section>
    </div>
  </div>
</template>

<script setup lang="ts">
import { onMounted, ref } from 'vue'
import { useRouter } from 'vue-router'
import { showToast } from 'vant'
import PageHeader from '@/components/base/PageHeader.vue'
import ScanPanel from '@/components/base/ScanPanel.vue'
import {
  getOutbound,
  listOutbound,
  type WmsOutboundOrder,
  type WmsOutboundOrderDetail
} from '@/api/wms'
import { outboundStatusMap, type DictMeta } from '../dict'

const HISTORY_KEY = 'edop-scan-history:outbound'
const HISTORY_LIMIT = 5

interface ScanRecentItem {
  orderId: number
  orderNo: string
  time: string
}

interface ScanResult {
  orderId: number
  orderNo: string
  typeLabel: string
  status: string
  warehouseName?: string
  totalQty?: number | string
  details: WmsOutboundOrderDetail[]
}

const OUTBOUND_TYPE_LABELS: Record<string, string> = {
  '0': '销售出库',
  '1': '领料出库',
  '2': '调拨出库',
  '3': '退货出库'
}

const router = useRouter()
const locating = ref(false)
const result = ref<ScanResult | null>(null)
const recent = ref<ScanRecentItem[]>([])

function tagStyle(meta: DictMeta) {
  const palette: Record<string, { color: string; background: string }> = {
    warning: { color: 'var(--edop-color-warning)', background: 'rgba(221, 166, 92, 0.14)' },
    primary: { color: 'var(--edop-color-primary-lift)', background: 'rgba(110, 159, 232, 0.14)' },
    success: { color: 'var(--edop-color-success)', background: 'rgba(93, 187, 138, 0.14)' },
    danger: { color: 'var(--edop-color-danger)', background: 'rgba(228, 131, 117, 0.14)' },
    neutral: { color: 'var(--edop-text-2)', background: 'rgba(255, 255, 255, 0.08)' }
  }
  return palette[meta.tone] || palette.neutral
}

function formatQty(value?: number | string) {
  const num = Number(value)
  if (!Number.isFinite(num)) return '0'
  return num.toLocaleString('zh-CN', { maximumFractionDigits: 2 })
}

function loadHistory() {
  try {
    recent.value = JSON.parse(sessionStorage.getItem(HISTORY_KEY) || '[]')
  } catch {
    recent.value = []
  }
}

function saveHistory(order: WmsOutboundOrder) {
  try {
    const list: ScanRecentItem[] = JSON.parse(sessionStorage.getItem(HISTORY_KEY) || '[]')
    const filtered = list.filter((item) => item.orderId !== order.orderId)
    filtered.unshift({
      orderId: order.orderId,
      orderNo: order.orderNo,
      time: new Date().toLocaleString('zh-CN', { month: '2-digit', day: '2-digit', hour: '2-digit', minute: '2-digit' })
    })
    const capped = filtered.slice(0, HISTORY_LIMIT)
    sessionStorage.setItem(HISTORY_KEY, JSON.stringify(capped))
    recent.value = capped
  } catch {
    // 历史记录失败不影响主流程
  }
}

async function locate(code: string) {
  locating.value = true
  try {
    const res = await listOutbound({ pageNum: 1, pageSize: 5, orderNo: code })
    const rows = res.rows || []
    const matched = rows.find((item) => item.orderNo.toUpperCase() === code.toUpperCase())
    if (!matched) {
      showToast('未找到该出库单')
      return
    }
    // 设计稿 wms-scan-ship-v1：结果卡 + 明细卡展示在本页，点击进入办理页
    const detailRes = await getOutbound(matched.orderId)
    const order = detailRes.data
    if (!order) {
      showToast('出库单详情加载失败')
      return
    }
    result.value = {
      orderId: order.orderId,
      orderNo: order.orderNo,
      typeLabel: OUTBOUND_TYPE_LABELS[order.orderType] || '销售出库',
      status: order.status,
      warehouseName: order.warehouseName,
      totalQty: order.totalQty,
      details: order.detailList || []
    }
    saveHistory(order)
  } finally {
    locating.value = false
  }
}

function goHandle() {
  if (!result.value) return
  router.push(`/wms/outbound/${result.value.orderId}?pick=1`)
}

onMounted(loadHistory)
</script>

<style scoped lang="scss">
/* 曜石对齐（design-preview/obsidian/wms-scan-ship-v1.html）：
   仅做页面级呈现覆盖，ScanPanel 识别/提交逻辑不动 */
.wms-content :deep(.scan-panel) {
  padding: 12px var(--edop-card-pad) 10px;
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: 14px;
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);
  overflow: hidden;
  text-align: center;
}

.wms-content :deep(.scan-frame) {
  width: 180px;
  height: 180px;
  margin: 2px auto 0;
  border: 1px solid transparent;
  border-radius: 14px;
  background: radial-gradient(circle at 50% 40%, rgba(110, 159, 232, 0.1), rgba(110, 159, 232, 0) 70%);
}

.wms-content :deep(.scan-frame.active) {
  border-color: var(--edop-color-primary-line);
}

/* 四角取景框：22px 角标、主色 2.5px 实线 */
.wms-content :deep(.scan-frame)::before {
  content: '';
  position: absolute;
  inset: 0;
  z-index: 2;
  pointer-events: none;
  background:
    linear-gradient(var(--edop-color-primary), var(--edop-color-primary)) left 0 top 0 / 22px 2.5px no-repeat,
    linear-gradient(var(--edop-color-primary), var(--edop-color-primary)) left 0 top 0 / 2.5px 22px no-repeat,
    linear-gradient(var(--edop-color-primary), var(--edop-color-primary)) right 0 top 0 / 22px 2.5px no-repeat,
    linear-gradient(var(--edop-color-primary), var(--edop-color-primary)) right 0 top 0 / 2.5px 22px no-repeat,
    linear-gradient(var(--edop-color-primary), var(--edop-color-primary)) left 0 bottom 0 / 22px 2.5px no-repeat,
    linear-gradient(var(--edop-color-primary), var(--edop-color-primary)) left 0 bottom 0 / 2.5px 22px no-repeat,
    linear-gradient(var(--edop-color-primary), var(--edop-color-primary)) right 0 bottom 0 / 22px 2.5px no-repeat,
    linear-gradient(var(--edop-color-primary), var(--edop-color-primary)) right 0 bottom 0 / 2.5px 22px no-repeat;
}

/* 扫描线：主色发光渐变，上下往复 */
.wms-content :deep(.scan-frame)::after {
  content: '';
  position: absolute;
  top: 50%;
  left: 12px;
  right: 12px;
  z-index: 3;
  height: 2px;
  border-radius: 1px;
  background: linear-gradient(90deg, rgba(110, 159, 232, 0), rgba(110, 159, 232, 0.9), rgba(110, 159, 232, 0));
  box-shadow: 0 0 10px rgba(110, 159, 232, 0.42);
  animation: scan-line-move 2.4s var(--edop-ease) infinite alternate;
}

@keyframes scan-line-move {
  from {
    transform: translateY(-46px);
  }

  to {
    transform: translateY(46px);
  }
}

.wms-content :deep(.scan-icon) {
  width: auto;
  height: auto;
  color: rgba(255, 255, 255, 0.1);
  background: none;
  border: none;
}

.wms-content :deep(.scan-title) {
  margin: 9px 0 0;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-2);
}

.wms-content :deep(.scan-desc) {
  margin: 2px 0 0;
  font-size: 10px;
  color: var(--edop-text-4);
}

.wms-content :deep(.camera-btn) {
  height: 30px;
  margin-top: var(--edop-section-gap);
  font-size: var(--edop-font-sm);
  font-weight: 500;
  color: var(--edop-color-primary-lift);
  background: var(--edop-color-primary-soft);
  border-color: var(--edop-color-primary-line);
}

.wms-content :deep(.manual-panel) {
  gap: var(--edop-space-8);
  padding: 0;
  margin-top: var(--edop-section-gap);
  background: none;
  border: none;
}

.wms-content :deep(.manual-label) {
  display: none;
}

/* 手输行：bg 白 .05 + --edop-border + 10px 圆角，聚焦主色描边 */
.wms-content :deep(.manual-panel .wms-search) {
  background: rgba(255, 255, 255, 0.05);
  border: 1px solid var(--edop-border);
  border-radius: 10px;
  transition: border-color var(--edop-duration) var(--edop-ease);
}

.wms-content :deep(.manual-panel .wms-search:focus-within) {
  border-color: var(--edop-color-primary-line);
}

.wms-content :deep(.scan-submit) {
  height: 34px;
  padding: 0 14px;
  font-size: var(--edop-font-base);
  background: var(--edop-color-primary);
  border-color: transparent;
  box-shadow: 0 4px 12px rgba(110, 159, 232, 0.32);
}

.wms-content :deep(.scan-tip) {
  margin: var(--edop-section-gap) 2px 0;
  font-size: 10px;
  color: var(--edop-text-4);
  line-height: 1.4;
}

/* ==================== 结果卡 / 明细 / 最近扫码（对齐设计稿） ==================== */
.res-card {
  margin-top: var(--edop-card-gap);
  overflow: hidden;
}

.res-row {
  display: flex;
  align-items: center;
  gap: 8px;
  width: 100%;
  padding: 8px var(--edop-card-pad);
  font-family: inherit;
  text-align: left;
  background: none;
  border: none;
}

.res-row:active {
  background: rgba(255, 255, 255, 0.035);
}

.res-ico {
  display: flex;
  flex: none;
  align-items: center;
  justify-content: center;
  width: 32px;
  height: 32px;
  color: var(--edop-color-primary-lift);
  background: rgba(110, 159, 232, 0.12);
  border-radius: 9px;
}

.res-main {
  display: flex;
  flex: 1;
  flex-direction: column;
  gap: 3px;
  min-width: 0;
}

.res-name {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 6px;
}

.res-title {
  overflow: hidden;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-2);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.res-code {
  font-size: var(--edop-font-base);
  font-weight: 500;
  color: var(--edop-text-on-dark);
}

.res-meta {
  overflow: hidden;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.res-arrow {
  flex: none;
  color: rgba(255, 255, 255, 0.25);
}

.panel-head {
  display: flex;
  align-items: center;
  gap: 6px;
  padding: 8px var(--edop-card-pad);
  border-bottom: 1px solid rgba(255, 255, 255, 0.1);
}

.panel-title {
  display: flex;
  align-items: center;
  gap: 6px;
  margin: 0;
  font-size: var(--edop-font-md);
  font-weight: 500;
  color: var(--edop-text-on-dark);
}

.panel-title::before {
  content: '';
  flex: none;
  width: 3px;
  height: 14px;
  border-radius: 2px;
  background: var(--edop-color-primary);
}

.panel-sub {
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
}

.head-spacer {
  flex: 1;
}

.head-act {
  padding: 0;
  font-family: inherit;
  font-size: var(--edop-font-sm);
  color: var(--edop-color-primary-lift);
  background: none;
  border: none;
}

.detail-list {
  padding: 2px var(--edop-card-pad) 4px;
}

.row {
  display: flex;
  align-items: center;
  gap: 8px;
  width: 100%;
  padding: 7px 0;
}

.row + .row {
  border-top: 1px solid var(--edop-dark-border-weak);
}

.row-main {
  display: flex;
  flex: 1;
  flex-direction: column;
  gap: 3px;
  min-width: 0;
}

.row-title {
  overflow: hidden;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-on-dark);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.row-meta {
  overflow: hidden;
  font-size: 10px;
  color: var(--edop-text-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.row-qty {
  display: flex;
  flex: none;
  align-items: baseline;
  gap: 2px;
}

.qty-num {
  font-size: var(--edop-font-base);
  font-weight: 600;
  line-height: 1.2;
  color: var(--edop-text-1);
  font-variant-numeric: tabular-nums;
}

.qty-unit {
  font-size: 10px;
  color: var(--edop-text-3);
  line-height: 1.2;
  white-space: nowrap;
}

.recent {
  padding: 2px var(--edop-card-pad) 4px;
}

.recent-row {
  display: flex;
  align-items: center;
  gap: 6px;
  width: 100%;
  padding: 6px 0;
  font-family: inherit;
  text-align: left;
  background: none;
  border: none;
}

.recent-row + .recent-row {
  border-top: 1px solid var(--edop-dark-border-weak);
}

.recent-main {
  display: flex;
  flex: 1;
  flex-direction: column;
  gap: 1px;
  min-width: 0;
}

.recent-name {
  overflow: hidden;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-2);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.recent-meta {
  font-size: 10px;
  color: var(--edop-text-4);
  font-variant-numeric: tabular-nums;
}
</style>
