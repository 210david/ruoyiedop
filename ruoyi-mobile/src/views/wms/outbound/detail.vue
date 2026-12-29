<template>
  <div class="wms-page edop-dark-page" :class="{ 'has-action': actionType }">
    <PageHeader
      :title="order?.orderNo || '出库单详情'"
      subtitle="出库单详情"
      fallback="/wms/outbound"
    />

    <div class="wms-content">
      <AppState v-if="loading" type="loading" text="加载出库单" />
      <AppState v-else-if="error" type="error" :text="errorText" @retry="loadData()" />

      <template v-else-if="order">
        <section class="hero edop-panel">
          <div class="hero-top">
            <span class="wms-tag type-tag" :style="tagStyle(typeMeta(order.orderType))">
              {{ typeMeta(order.orderType).label }}
            </span>
            <span class="wms-tag" :style="tagStyle(statusMeta(order.status))">
              {{ statusMeta(order.status).label }}
            </span>
          </div>
          <h2 class="hero-no wms-mono">{{ order.orderNo }}</h2>
          <p class="hero-meta">
            <van-icon name="logistics" size="12" />
            <span>{{ order.warehouseName || '-' }}</span>
            <i class="mdot" />
            <span>{{ order.waveNo || '无波次' }}</span>
          </p>
          <div class="kpis">
            <div class="kpi">
              <span>总数量</span>
              <b>{{ formatQty(order.totalQty) }}</b>
            </div>
            <div class="kpi">
              <span>已拣货</span>
              <b :class="{ 't-accent': pickedTotal > 0 }">{{ formatQty(pickedTotal) }}</b>
            </div>
            <div class="kpi">
              <span>待拣货</span>
              <b :class="{ 't-danger': pendingTotal > 0 }">{{ formatQty(pendingTotal) }}</b>
            </div>
          </div>
          <div class="steps">
            <span v-for="step in steps" :key="step.label" class="step-i" :class="step.cls">
              <i class="step-dot" />
              <span class="step-lb">{{ step.label }}</span>
            </span>
          </div>
        </section>

        <p v-if="noticeText" class="notice" :class="{ warn: noticeWarn }">
          <van-icon name="info-o" size="13" />
          <span>{{ noticeText }}</span>
        </p>

        <section class="section edop-panel">
          <h2 class="sec-title">单据信息</h2>
          <div class="info-grid">
            <div class="info-cell">
              <span>出库仓库</span>
              <b>{{ order.warehouseName || '-' }}</b>
            </div>
            <div class="info-cell">
              <span>波次号</span>
              <b>{{ order.waveNo || '-' }}</b>
            </div>
            <div class="info-cell">
              <span>出库日期</span>
              <b>{{ order.outboundDate || '-' }}</b>
            </div>
            <div class="info-cell">
              <span>完成时间</span>
              <b>{{ order.completeDate || '-' }}</b>
            </div>
          </div>
        </section>

        <section class="section edop-panel">
          <div class="sec-head">
            <h2 class="sec-title">出库明细</h2>
            <span class="sec-count">{{ details.length }} 项</span>
          </div>
          <p v-if="!details.length" class="empty-inline">暂无出库明细</p>
          <div v-else class="detail-list">
            <div v-for="item in details" :key="item.detailId" class="detail-item">
              <div class="detail-head">
                <span class="detail-name">{{ item.materialName }}</span>
                <span v-if="pendingText(item)" class="detail-rem">{{ pendingText(item) }}</span>
                <span class="detail-qty">
                  {{ formatQty(item.planQty) }}
                  <small v-if="item.unit">{{ unitLabel(item.unit) }}</small>
                </span>
              </div>
              <p class="detail-code wms-mono">
                {{ item.materialCode }}
                <template v-if="item.specModel"> · {{ item.specModel }}</template>
              </p>
              <div class="detail-metrics">
                <div>
                  <span>计划</span>
                  <b>{{ formatQty(item.planQty) }}</b>
                </div>
                <div>
                  <span>已拣</span>
                  <b>{{ formatQty(item.pickQty) }}</b>
                </div>
                <div>
                  <span>待拣</span>
                  <b>{{ formatQty(Number(item.planQty || 0) - Number(item.pickQty || 0)) }}</b>
                </div>
              </div>
              <div class="detail-foot">
                <span>库位：{{ item.locationName || item.locationCode || '默认库位' }}</span>
                <span v-if="item.batchNo">批次：{{ item.batchNo }}</span>
              </div>
            </div>
          </div>
        </section>
      </template>
    </div>

    <div v-if="order && actionType" class="action-bar">
      <!-- 草稿单据：与 PC 状态 0 的「提交 / 删除」同口径 -->
      <template v-if="actionType === 'draft'">
        <div class="action-info">
          <span class="action-label">草稿单据</span>
          <span class="action-sub">提交后进入待拣货并锁定库存</span>
        </div>
        <button type="button" class="action-btn edop-btn edop-btn--md edop-btn--ghost" :disabled="submitting" @click="deleteDraft">
          删除
        </button>
        <button type="button" class="action-btn edop-btn edop-btn--lg edop-btn--warning" :disabled="submitting" @click="submitDraft">
          {{ submitting ? '提交中...' : '提交' }}
        </button>
      </template>
      <template v-else>
        <div class="action-info">
          <span class="action-label">待拣货</span>
          <span class="action-sub">{{ actionCount }} 行待处理</span>
        </div>
        <button type="button" class="action-btn edop-btn edop-btn--lg edop-btn--warning" @click="openPick">确认拣货</button>
      </template>
    </div>

    <van-popup
      v-model:show="pickOpen"
      position="bottom"
      round
      class="wms-sheet-popup"
      :style="{ maxHeight: '84vh' }"
    >
      <div class="sheet">
        <div class="sheet-head">
          <div>
            <h3 class="sheet-title">确认拣货</h3>
            <p class="sheet-sub">{{ order?.orderNo }}</p>
          </div>
          <button type="button" class="sheet-close" @click="pickOpen = false">
            <van-icon name="cross" size="16" />
          </button>
        </div>
        <div class="sheet-body">
          <p class="sheet-tip">按库位和批次拣货；全部明细拣完后出库单自动完成并扣减库存。</p>
          <div v-for="line in pickLines" :key="line.detailId" class="sheet-line">
            <div class="line-head">
              <span class="line-name">{{ line.materialName }}</span>
              <span v-if="line.batchNo" class="line-batch">批次 {{ line.batchNo }}</span>
            </div>
            <p class="line-code wms-mono">
              {{ line.materialCode }}
              <template v-if="line.specModel"> · {{ line.specModel }}</template>
            </p>
            <p class="line-location">
              <van-icon name="location-o" size="12" />
              {{ line.locationName || line.locationCode || '默认库位' }}
            </p>
            <div class="line-meta">
              <span>计划 {{ formatQty(line.planQty) }}</span>
              <span>已拣 {{ formatQty(line.pickQty) }}</span>
              <span class="line-remain">待拣 {{ formatQty(line.remaining) }}</span>
            </div>
            <div class="line-input">
              <span>本次拣货</span>
              <input
                v-model.number="line.qty"
                type="number"
                inputmode="decimal"
                min="0"
                :max="line.remaining"
              />
              <span class="line-unit">{{ unitLabel(line.unit) || '数量' }}</span>
              <button type="button" class="line-all" @click="line.qty = line.remaining">全部</button>
            </div>
          </div>
        </div>
        <div class="sheet-foot">
          <button type="button" class="sheet-btn edop-btn edop-btn--md edop-btn--ghost" @click="pickOpen = false">取消</button>
          <button type="button" class="sheet-btn edop-btn edop-btn--md edop-btn--warning" :disabled="submitting" @click="submitPick">
            {{ submitting ? '提交中...' : '提交拣货' }}
          </button>
        </div>
      </div>
    </van-popup>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { showConfirmDialog, showToast } from 'vant'
import PageHeader from '@/components/base/PageHeader.vue'
import AppState from '@/components/base/AppState.vue'
import {
  delOutboundOrder,
  getOutbound,
  pickOutbound,
  submitOutboundOrder,
  type WmsOutboundOrder,
  type WmsOutboundOrderDetail
} from '@/api/wms'
import { dictOf, outboundStatusMap, outboundTypeMap, unitLabel, type DictMeta } from '../dict'
import { tonePalette } from '@/utils/tone'
import { describeRequestError } from '@/utils/request'

interface PickLine extends WmsOutboundOrderDetail {
  remaining: number
  qty: number | string
}

const route = useRoute()
const router = useRouter()
const orderId = String(route.params.orderId || '')

const order = ref<WmsOutboundOrder | null>(null)
const loading = ref(true)
const error = ref(false)
const errorText = ref('出库单加载失败，请稍后重试')
const submitting = ref(false)

const pickOpen = ref(false)
const pickLines = ref<PickLine[]>([])

const details = computed(() => order.value?.detailList || [])

const pendingLines = computed(() =>
  details.value.filter(
    (item) => Number(item.planQty || 0) - Number(item.pickQty || 0) > 0
  )
)

const actionType = computed(() =>
  order.value?.status === '0'
    ? 'draft'
    : order.value?.status === '1' && pendingLines.value.length
      ? 'pick'
      : ''
)

const actionCount = computed(() => pendingLines.value.length)

const pickedTotal = computed(() =>
  details.value.reduce((sum, item) => sum + (Number(item.pickQty) || 0), 0)
)

const pendingTotal = computed(() =>
  details.value.reduce(
    (sum, item) => sum + Math.max(0, Number(item.planQty || 0) - Number(item.pickQty || 0)),
    0
  )
)

/* 三段进度：已创建 → 拣货 → 已出库 */
const steps = computed(() => {
  const status = String(order.value?.status ?? '')
  const labels = ['已创建', '拣货', '已出库']
  let current = 0
  if (status === '1') current = 1
  else if (status === '2') current = 2
  else if (status === '3') current = 3
  else if (status === '4') current = -1
  return labels.map((label, idx) => {
    if (status === '3' || (current >= 0 && idx < current)) return { label, cls: 'done' }
    if (status === '4' && idx === 1) return { label, cls: 'rej' }
    if (current >= 0 && idx === current) return { label, cls: 'cur' }
    return { label, cls: '' }
  })
})

const noticeWarn = computed(() => String(order.value?.status) === '4')

const noticeText = computed(() => {
  const status = String(order.value?.status ?? '')
  if (status === '0') return '草稿单据 · 提交后进入待拣货并锁定库存；修改单据内容请在 PC 端操作。'
  if (status === '1' || status === '2')
    return '待拣货 · 按库位和批次拣货；全部明细拣完后自动完成并扣减库存（无复核环节）。'
  if (status === '3') return '已完成 · 明细已全部拣货并扣减库存。'
  if (status === '4') return '已作废 · 该单据不再参与拣货与出库。'
  return ''
})

function pendingText(item: WmsOutboundOrderDetail) {
  if (String(order.value?.status) !== '1') return ''
  const remain = Number(item.planQty || 0) - Number(item.pickQty || 0)
  return remain > 0 ? `待拣 ${formatQty(remain)}` : ''
}

function statusMeta(code: string) {
  return dictOf(outboundStatusMap, code)
}

function typeMeta(code: string) {
  return dictOf(outboundTypeMap, code)
}

// 曜石语义标签色（与设计稿 tag 底 14% 口径一致）
const obsidianTagPalette: Record<string, { color: string; background: string }> = {
  danger: { color: '#E48375', background: 'rgba(228, 131, 117, 0.14)' },
  warning: { color: '#DDA65C', background: 'rgba(221, 166, 92, 0.14)' },
  success: { color: '#5DBB8A', background: 'rgba(93, 187, 138, 0.14)' },
  primary: { color: '#8CB6F0', background: 'rgba(110, 159, 232, 0.14)' },
  neutral: { color: 'rgba(255, 255, 255, 0.62)', background: 'rgba(255, 255, 255, 0.08)' }
}

function tagStyle(meta: DictMeta) {
  const hit = obsidianTagPalette[meta.tone] || tonePalette[meta.tone] || tonePalette.neutral
  return { color: hit.color, background: hit.background }
}

function formatQty(value?: number | string) {
  const num = Number(value)
  if (!Number.isFinite(num)) return '0'
  return num.toLocaleString('zh-CN', { maximumFractionDigits: 2 })
}

async function loadData(silent = false) {
  if (!silent) loading.value = true
  if (!silent) error.value = false
  try {
    const res = await getOutbound(orderId)
    order.value = res.data || null
  } catch (err) {
    if (!silent) {
      error.value = true
      errorText.value = describeRequestError(err, '出库单加载失败，请稍后重试').text
    }
  } finally {
    if (!silent) loading.value = false
  }
}

function openPick() {
  pickLines.value = pendingLines.value.map((item) => {
    const remaining = Number(item.planQty || 0) - Number(item.pickQty || 0)
    return { ...item, remaining, qty: remaining }
  })
  pickOpen.value = true
}

function validateLines() {
  let hasValue = false
  for (const line of pickLines.value) {
    if (line.qty === '' || line.qty === null || line.qty === undefined) continue
    const qty = Number(line.qty)
    if (!Number.isFinite(qty)) {
      showToast('请输入有效数量')
      return false
    }
    if (qty < 0) {
      showToast('数量不能为负数')
      return false
    }
    if (qty > line.remaining + 0.000001) {
      showToast(`${line.materialName} 拣货数量不能超过待拣数量`)
      return false
    }
    if (qty > 0) hasValue = true
  }
  if (!hasValue) {
    showToast('请填写拣货数量')
    return false
  }
  return true
}

async function submitPick() {
  if (submitting.value) return
  if (!validateLines()) return
  submitting.value = true
  let failed = false
  try {
    for (const line of pickLines.value) {
      const qty = Number(line.qty)
      if (qty > 0) await pickOutbound(orderId, line.detailId, qty)
    }
  } catch {
    failed = true
  } finally {
    submitting.value = false
    pickOpen.value = false
  }
  await loadData(true)
  if (!failed) showToast('拣货成功')
}

/* ===== 草稿单据：提交 / 删除（与 PC 状态 0 操作同口径） ===== */
async function submitDraft() {
  const item = order.value
  if (!item || submitting.value) return
  try {
    await showConfirmDialog({
      title: '确认提交',
      message: `确认提交出库单「${item.orderNo}」？提交后进入待拣货并锁定库存，无法再修改。`
    })
  } catch {
    return
  }
  submitting.value = true
  try {
    await submitOutboundOrder(orderId)
    showToast('已提交，进入待拣货')
    await loadData(true)
  } catch {
    // 请求层已统一提示
  } finally {
    submitting.value = false
  }
}

async function deleteDraft() {
  const item = order.value
  if (!item || submitting.value) return
  try {
    await showConfirmDialog({
      title: '确认删除',
      message: `确认删除出库单「${item.orderNo}」？删除后不可恢复。`
    })
  } catch {
    return
  }
  submitting.value = true
  try {
    await delOutboundOrder(orderId)
    showToast('已删除')
    router.back()
  } catch {
    // 请求层已统一提示
  } finally {
    submitting.value = false
  }
}

async function handleScanEntry() {
  if (String(route.query.pick || '') !== '1') return
  await router.replace({ path: route.path, query: {} })
  if (order.value?.status === '1') {
    openPick()
  } else {
    showToast('该单据当前状态不可拣货')
  }
}

onMounted(async () => {
  await loadData()
  await handleScanEntry()
})
</script>

<style scoped lang="scss">
.hero {
  padding: var(--edop-card-pad);
}

.hero-top {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: var(--edop-space-12);
}

.hero-text {
  min-width: 0;
}

.hero-no {
  margin: 0;
  font-size: 18px;
  font-weight: 600;
  color: var(--edop-text-on-dark);
}

.hero-desc {
  display: flex;
  align-items: center;
  gap: var(--edop-card-gap);
  margin: 8px 0 0;
}

.type-tag {
  padding: 1px 7px;
}

.hero-hint {
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
}

.hero-qty {
  display: flex;
  align-items: baseline;
  gap: 6px;
  margin-top: var(--edop-section-gap);
  padding-top: var(--edop-space-12);
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
  border-top: 1px solid var(--edop-dark-border-weak);
}

.hero-qty b {
  font-size: 24px;
  font-weight: 600;
  color: var(--edop-text-on-dark);
  font-variant-numeric: tabular-nums;
}

.hero-top .wms-tag {
  height: 18px;
  padding: 0 6px;
  font-size: 10px;
  line-height: 18px;
  border-radius: 5px;
}

.hero-no {
  margin-top: 6px;
}

.hero-meta {
  display: flex;
  align-items: center;
  gap: 5px;
  margin: 4px 0 0;
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
}

.hero-meta .mdot {
  width: 2px;
  height: 2px;
  background: rgba(255, 255, 255, 0.24);
  border-radius: 50%;
}

.kpis {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 8px;
  margin-top: 8px;
  padding-top: 8px;
  border-top: 1px solid var(--edop-dark-border-weak);
}

.kpi {
  display: flex;
  flex-direction: column;
  gap: 2px;
  min-width: 0;
}

.kpi span {
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

.kpi b {
  font-size: 13px;
  font-weight: 600;
  color: var(--edop-text-on-dark);
  font-variant-numeric: tabular-nums;
}

.kpi b.t-accent {
  color: #e4b174;
}

.kpi b.t-danger {
  color: var(--edop-color-danger);
}

.steps {
  display: flex;
  margin-top: 9px;
  padding-top: 8px;
  border-top: 1px solid var(--edop-dark-border-weak);
}

.step-i {
  position: relative;
  display: flex;
  flex: 1;
  flex-direction: column;
  align-items: center;
  gap: 3px;
}

.step-i::before,
.step-i::after {
  position: absolute;
  top: 4px;
  height: 1px;
  content: '';
  background: rgba(255, 255, 255, 0.08);
}

.step-i::before {
  right: 50%;
  left: 0;
}

.step-i::after {
  right: 0;
  left: 50%;
}

.step-i:first-child::before,
.step-i:last-child::after {
  display: none;
}

.step-dot {
  position: relative;
  z-index: 1;
  width: 9px;
  height: 9px;
  background: var(--edop-surface-2);
  border: 1px solid rgba(255, 255, 255, 0.14);
  border-radius: 50%;
}

.step-lb {
  font-size: 10px;
  line-height: 1.2;
  color: var(--edop-text-on-dark-4);
  white-space: nowrap;
}

.step-i.done .step-dot {
  background: #e4b174;
  border-color: #e4b174;
}

.step-i.done::before,
.step-i.done::after {
  background: rgba(221, 166, 92, 0.45);
}

.step-i.done .step-lb {
  color: var(--edop-text-on-dark-3);
}

.step-i.cur .step-dot {
  background: #fff;
  border-color: #e4b174;
  box-shadow: 0 0 0 3px rgba(221, 166, 92, 0.18);
}

.step-i.cur .step-lb {
  font-weight: 600;
  color: var(--edop-text-on-dark);
}

.step-i.cur::before {
  background: rgba(221, 166, 92, 0.45);
}

.step-i.rej .step-dot {
  background: var(--edop-color-danger);
  border-color: var(--edop-color-danger);
}

.step-i.rej .step-lb {
  font-weight: 600;
  color: var(--edop-color-danger);
}

.notice {
  display: flex;
  align-items: flex-start;
  gap: 5px;
  margin: 0;
  padding: 7px 9px;
  font-size: 11px;
  line-height: 1.45;
  color: #e4b174;
  background: rgba(221, 166, 92, 0.07);
  border: 1px solid rgba(221, 166, 92, 0.2);
  border-radius: 10px;
}

.notice :deep(.van-icon) {
  flex: none;
  margin-top: 1px;
}

.notice.warn {
  color: #f3b8ad;
  background: rgba(228, 131, 117, 0.08);
  border-color: rgba(228, 131, 117, 0.2);
}

.detail-rem {
  flex: none;
  padding: 1px 5px;
  font-size: 9.5px;
  color: var(--edop-color-warning);
  background: rgba(221, 166, 92, 0.14);
  border-radius: 4px;
}

.notice {
  display: flex;
  align-items: flex-start;
  gap: var(--edop-card-gap);
  padding: var(--edop-card-pad) var(--edop-page-x);
  font-size: 11px;
  line-height: 1.5;
  color: var(--edop-color-primary-light-3);
}

.notice .van-icon {
  flex: none;
  margin-top: 1px;
}

.section {
  padding: var(--edop-card-pad);
}

.sec-title {
  margin: 0;
  font-size: var(--edop-font-size-14);
  font-weight: 600;
  color: var(--edop-text-on-dark);
}

.sec-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
}

.sec-count {
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
}

.info-grid {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: var(--edop-space-12);
  margin-top: var(--edop-section-gap);
}

.info-cell {
  display: flex;
  flex-direction: column;
  gap: 3px;
  min-width: 0;
}

.info-cell span {
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

.info-cell b {
  overflow: hidden;
  font-size: var(--edop-font-size-12);
  font-weight: 500;
  color: var(--edop-text-on-dark);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.empty-inline {
  margin: var(--edop-space-12) 0 0;
  font-size: var(--edop-font-size-12);
  color: var(--edop-text-on-dark-3);
  text-align: center;
}

.detail-list {
  display: flex;
  flex-direction: column;
  gap: var(--edop-card-gap);
  margin-top: var(--edop-section-gap);
}

.detail-item {
  padding: var(--edop-card-pad);
  background: rgba(255, 255, 255, 0.035);
  border: 1px solid var(--edop-dark-border-weak);
  border-radius: var(--edop-radius-12);
}

.detail-head {
  display: flex;
  align-items: baseline;
  justify-content: space-between;
  gap: var(--edop-card-gap);
}

.detail-name {
  flex: 1;
  min-width: 0;
  overflow: hidden;
  font-size: 13px;
  font-weight: 500;
  color: var(--edop-text-on-dark);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.detail-qty {
  flex: none;
  font-size: 13px;
  font-weight: 600;
  color: var(--edop-color-primary-light-3);
  font-variant-numeric: tabular-nums;
}

.detail-qty small {
  font-size: 10px;
  font-weight: 400;
  color: var(--edop-text-on-dark-3);
}

.detail-code {
  margin: 4px 0 0;
  overflow: hidden;
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.detail-metrics {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: var(--edop-card-gap);
  margin-top: var(--edop-section-gap);
  padding: var(--edop-space-8) 0;
  border-top: 1px solid var(--edop-dark-border-weak);
  border-bottom: 1px solid var(--edop-dark-border-weak);
}

.detail-metrics div {
  display: flex;
  flex-direction: column;
  gap: 2px;
}

.detail-metrics span {
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

.detail-metrics b {
  font-size: var(--edop-font-size-12);
  font-weight: 600;
  color: var(--edop-text-on-dark);
  font-variant-numeric: tabular-nums;
}

.detail-foot {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: var(--edop-card-gap);
  margin-top: var(--edop-section-gap);
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
}

.detail-foot span {
  overflow: hidden;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.has-action {
  padding-bottom: calc(var(--edop-safe-area-bottom) + 92px);
}

.action-bar {
  position: fixed;
  right: 0;
  bottom: 0;
  left: 0;
  z-index: 30;
  display: flex;
  align-items: center;
  gap: var(--edop-space-12);
  padding: 10px var(--edop-space-16) calc(var(--edop-safe-area-bottom) + 10px);
  background: rgba(15, 20, 28, 0.94);
  border-top: 1px solid var(--edop-dark-border);
  -webkit-backdrop-filter: blur(18px);
  backdrop-filter: blur(18px);
}

.action-info {
  display: flex;
  flex: 1;
  flex-direction: column;
  gap: 2px;
  min-width: 0;
}

.action-label {
  font-size: var(--edop-font-size-12);
  font-weight: 500;
  color: var(--edop-text-on-dark);
}

.action-sub {
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
}

/* 底栏主按钮样式由公共类 edop-btn--lg/-warning 提供，自有宽度靠右 */

.sheet {
  display: flex;
  flex-direction: column;
  max-height: 84vh;
  color: var(--edop-text-on-dark);
}

.sheet-head {
  display: flex;
  flex: none;
  align-items: flex-start;
  justify-content: space-between;
  gap: var(--edop-space-12);
  padding: 8px var(--edop-page-x) 10px;
}

.sheet-title {
  margin: 0;
  font-size: var(--edop-font-size-16);
  font-weight: 600;
}

.sheet-sub {
  margin: 3px 0 0;
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
}

.sheet-close {
  display: flex;
  flex: none;
  align-items: center;
  justify-content: center;
  width: 28px;
  height: 28px;
  padding: 0;
  color: var(--edop-text-on-dark-2);
  background: var(--edop-dark-surface);
  border: 1px solid var(--edop-dark-border);
  border-radius: var(--edop-radius-circle);
}

.sheet-body {
  flex: 1;
  padding: 0 var(--edop-page-x) var(--edop-card-gap);
  overflow-y: auto;
}

.sheet-tip {
  margin: 0 0 10px;
  padding: 8px 10px;
  font-size: 10px;
  line-height: 1.5;
  color: var(--edop-color-primary-lift);
  background: var(--edop-color-primary-soft);
  border: 1px solid var(--edop-color-primary-line);
  border-radius: var(--edop-radius-8);
}

.sheet-line {
  padding: var(--edop-card-pad);
  background: rgba(255, 255, 255, 0.035);
  border: 1px solid var(--edop-dark-border-weak);
  border-radius: var(--edop-radius-12);
}

.sheet-line + .sheet-line {
  margin-top: var(--edop-section-gap);
}

.line-head {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: var(--edop-card-gap);
}

.line-name {
  flex: 1;
  min-width: 0;
  font-size: 13px;
  font-weight: 500;
  line-height: 1.4;
  word-break: break-word;
}

.line-batch {
  flex: none;
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
}

.line-code {
  margin: 3px 0 0;
  overflow: hidden;
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.line-location {
  display: flex;
  align-items: center;
  gap: 4px;
  margin: 6px 0 0;
  overflow: hidden;
  font-size: 10px;
  color: var(--edop-color-primary-light-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.line-location .van-icon {
  flex: none;
}

.line-meta {
  display: flex;
  flex-wrap: wrap;
  gap: 10px;
  margin-top: 8px;
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
}

.line-remain {
  color: var(--edop-color-warning);
}

.line-input {
  display: flex;
  align-items: center;
  gap: var(--edop-card-gap);
  margin-top: 10px;
  padding-top: 10px;
  border-top: 1px solid var(--edop-dark-border-weak);
}

.line-input > span:first-child {
  flex: none;
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
}

.line-input input {
  flex: 1;
  min-width: 0;
  height: 34px;
  padding: 0 10px;
  font-family: inherit;
  font-size: var(--edop-font-size-14);
  color: var(--edop-text-on-dark);
  text-align: right;
  background: rgba(255, 255, 255, 0.05);
  border: 1px solid var(--edop-dark-border);
  border-radius: var(--edop-radius-8);
  outline: none;
}

.line-unit {
  flex: none;
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
}

.line-all {
  flex: none;
  padding: 5px 10px;
  font-family: inherit;
  font-size: 11px;
  color: var(--edop-color-primary-lift);
  background: var(--edop-color-primary-soft);
  border: 1px solid var(--edop-color-primary-line);
  border-radius: var(--edop-radius-circle);
}

.sheet-foot {
  display: flex;
  flex: none;
  justify-content: center;
  gap: var(--edop-space-12);
  padding: 10px var(--edop-space-16) calc(var(--edop-safe-area-bottom) + 10px);
  background: rgba(15, 20, 28, 0.96);
  border-top: 1px solid var(--edop-dark-border-weak);
}

/* 弹层按钮样式由公共类 edop-btn--lg/-block/-ghost/-warning 提供 */
</style>
