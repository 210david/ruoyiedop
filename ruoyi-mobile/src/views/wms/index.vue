<template>
  <div class="wms-page wms-home edop-dark-page">
    <header class="wms-hero">
      <div class="hero-ambient" aria-hidden="true">
        <span class="amb-glow amb-glow-a" />
        <span class="amb-glow amb-glow-b" />
        <span class="amb-grid" />
      </div>
      <div class="hero-top">
        <h1 class="hero-title">仓库管理</h1>
        <button
          type="button"
          class="hero-back edop-icon-btn edop-icon-btn--md"
          aria-label="返回"
          @click="goBack"
        >
          <van-icon name="arrow-left" size="18" />
        </button>
      </div>
      <div class="hero-sub">
        <p>
          <b>{{ alertTotal }}</b> 条预警
          <span class="hero-dot" />
          <b>{{ todoTotal }}</b> 项今日待办
        </p>
        <button type="button" class="hero-link" @click="router.push('/wms/inventory')">
          库存查询
          <van-icon name="arrow" size="11" />
        </button>
      </div>
      <div class="hero-rule" aria-hidden="true" />
    </header>

    <div class="wms-content">
      <AppState v-if="loading" type="loading" text="加载仓库数据" />
      <AppState
        v-else-if="failedAll"
        type="error"
        :text="homeErrorText"
        @retry="loadHome"
      />

      <template v-else>
        <div v-if="partialError" class="load-error">
          <van-icon name="warning-o" size="13" />
          <span>部分数据加载失败</span>
          <button type="button" @click="loadHome">重试</button>
        </div>

        <section class="panel edop-panel">
          <div class="panel-head">
            <div class="panel-titles">
              <h2 class="panel-title">库存预警</h2>
              <p class="panel-sub">
                {{ alertTotal ? `${alertTotal} 条预警待关注` : '当前无库存预警' }}
              </p>
            </div>
            <button type="button" class="link-btn" @click="goAlerts('')">
              全部
              <van-icon name="arrow" size="11" />
            </button>
          </div>
          <div class="alert-grid">
            <button
              v-for="tile in alertTiles"
              :key="tile.label"
              type="button"
              class="alert-tile"
              :class="{ zero: !tile.count }"
              @click="goAlerts(tile.key)"
            >
              <span class="alert-count" :style="{ color: tonePalette[tile.tone].color }">
                {{ tile.count }}
              </span>
              <span class="alert-label">
                <i :style="{ background: tonePalette[tile.tone].color }" />
                {{ tile.label }}
              </span>
            </button>
          </div>
        </section>

        <section class="panel edop-panel">
          <div class="panel-head">
            <h2 class="panel-title">今日待办</h2>
            <span class="panel-hint">共 {{ todoTotal }} 单</span>
          </div>
          <div class="todo-grid">
            <button
              v-for="item in todoTiles"
              :key="item.key"
              type="button"
              class="todo-tile"
              :class="{ zero: !item.count }"
              @click="router.push(item.route)"
            >
              <span class="todo-count">{{ item.count }}</span>
              <span class="todo-label">{{ item.label }}</span>
            </button>
          </div>
          <div class="done-strip">
            <span>已完成入库 <b>{{ inboundDone }}</b></span>
            <span class="done-divider" />
            <span>已完成出库 <b>{{ outboundDone }}</b></span>
          </div>
        </section>

        <section class="panel edop-panel">
          <div class="panel-head">
            <h2 class="panel-title">快捷操作</h2>
            <span class="panel-hint">现场作业入口</span>
          </div>
          <div class="action-row">
            <button
              v-for="action in quickActions"
              :key="action.key"
              type="button"
              class="action-card"
              @click="handleAction(action)"
            >
              <span
                class="action-icon"
                :style="{
                  color: tonePalette[action.tone].color,
                  background: tonePalette[action.tone].bg
                }"
              >
                <van-icon :name="action.icon" size="22" />
              </span>
              <span class="action-title">{{ action.title }}</span>
              <span class="action-desc">{{ action.desc }}</span>
            </button>
          </div>
        </section>

        <section class="panel edop-panel">
          <div class="panel-head">
            <h2 class="panel-title">最近处理</h2>
            <span class="panel-hint">已完成单据</span>
          </div>
          <div v-if="recentOrders.length" class="recent-list">
            <button
              v-for="item in recentOrders"
              :key="item.key"
              type="button"
              class="recent-row"
              @click="openRecent(item)"
            >
              <span class="recent-icon" :class="item.kind">
                <van-icon :name="item.kind === 'inbound' ? 'down' : 'upgrade'" size="15" />
              </span>
              <span class="recent-body">
                <span class="recent-line">
                  <span class="recent-no wms-mono">{{ item.orderNo }}</span>
                  <span class="recent-qty">{{ formatQty(item.totalQty) }}</span>
                </span>
                <span class="recent-meta">
                  {{ item.kind === 'inbound' ? '入库' : '出库' }} ·
                  {{ item.warehouseName || '-' }} · {{ formatTime(item.completeDate) }}
                </span>
              </span>
              <van-icon class="recent-arrow" name="arrow" size="12" />
            </button>
          </div>
          <div v-else class="recent-empty">暂无已处理单据</div>
        </section>
      </template>
    </div>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { useRouter } from 'vue-router'
import { showToast } from 'vant'
import AppState from '@/components/base/AppState.vue'
import {
  getStockAlertSummary,
  listInbound,
  listOutbound,
  type WmsInboundOrder,
  type WmsOutboundOrder
} from '@/api/wms'
import { tonePalette } from '@/utils/tone'
import { describeRequestError } from '@/utils/request'
import type { Tone } from '@/mock/workbench'

interface AlertTile {
  key: string
  label: string
  count: number
  tone: Tone
}

interface TodoTile {
  key: string
  label: string
  count: number
  route: string
}

interface QuickAction {
  key: string
  title: string
  desc: string
  icon: string
  tone: Tone
  path?: string
}

interface RecentOrder {
  key: string
  kind: 'inbound' | 'outbound'
  orderId: number
  orderNo: string
  warehouseName?: string
  completeDate?: string
  totalQty?: number | string
}

const router = useRouter()

const loading = ref(true)
const failedAll = ref(false)
const partialError = ref(false)
const homeErrorText = ref('仓库数据加载失败，请稍后重试')

const alertCounts = ref<Record<string, number>>({})
const inboundReceive = ref(0)
const inboundPutaway = ref(0)
const outboundPick = ref(0)
const outboundCheck = ref(0)
const inboundDone = ref(0)
const outboundDone = ref(0)
const inboundRecent = ref<WmsInboundOrder[]>([])
const outboundRecent = ref<WmsOutboundOrder[]>([])

const alertTotal = computed(() =>
  Object.values(alertCounts.value).reduce((sum, count) => sum + count, 0)
)

const alertTiles = computed<AlertTile[]>(() => [
  { key: 'low_stock', label: '低库存', count: alertCounts.value.low_stock || 0, tone: 'danger' },
  {
    key: 'near_expiry',
    label: '临期批次',
    count: alertCounts.value.near_expiry || 0,
    tone: 'warning'
  },
  { key: 'expired', label: '过期批次', count: alertCounts.value.expired || 0, tone: 'danger' },
  {
    key: 'negative_stock',
    label: '负库存',
    count: alertCounts.value.negative_stock || 0,
    tone: 'danger'
  },
  { key: 'overstock', label: '库存积压', count: alertCounts.value.overstock || 0, tone: 'warning' },
  { key: '', label: '全部预警', count: alertTotal.value, tone: 'primary' }
])

const todoTiles = computed<TodoTile[]>(() => [
  { key: 'receive', label: '待收货', count: inboundReceive.value, route: '/wms/inbound?status=1' },
  { key: 'putaway', label: '待上架', count: inboundPutaway.value, route: '/wms/inbound?status=2' },
  { key: 'pick', label: '待拣货', count: outboundPick.value, route: '/wms/outbound?status=1' },
  { key: 'check', label: '待复核', count: outboundCheck.value, route: '/wms/outbound?status=2' }
])

const todoTotal = computed(() => todoTiles.value.reduce((sum, item) => sum + item.count, 0))

const quickActions: QuickAction[] = [
  { key: 'inbound-create', title: '新建入库', desc: '采购/生产', icon: 'down', tone: 'success', path: '/wms/inbound/create' },
  { key: 'outbound-create', title: '新建出库', desc: '销售/领料', icon: 'upgrade', tone: 'warning', path: '/wms/outbound/create' },
  { key: 'move', title: '调拨', desc: '仓库间移库', icon: 'exchange', tone: 'primary', path: '/wms/move' },
  { key: 'stocktake', title: '盘点', desc: '实盘与差异', icon: 'records', tone: 'primary', path: '/wms/stocktake' },
  { key: 'scan-in', title: '扫码收货', desc: '扫码定位单据', icon: 'scan', tone: 'success', path: '/wms/scan/inbound' },
  { key: 'scan-out', title: '扫码发货', desc: '扫码定位单据', icon: 'qr', tone: 'warning', path: '/wms/scan/outbound' }
]

const recentOrders = computed<RecentOrder[]>(() => {
  const list: RecentOrder[] = [
    ...inboundRecent.value.map((item) => ({
      key: `in-${item.orderId}`,
      kind: 'inbound' as const,
      orderId: item.orderId,
      orderNo: item.orderNo,
      warehouseName: item.warehouseName,
      completeDate: item.completeDate,
      totalQty: item.totalQty
    })),
    ...outboundRecent.value.map((item) => ({
      key: `out-${item.orderId}`,
      kind: 'outbound' as const,
      orderId: item.orderId,
      orderNo: item.orderNo,
      warehouseName: item.warehouseName,
      completeDate: item.completeDate,
      totalQty: item.totalQty
    }))
  ]
  return list
    .sort((a, b) => (b.completeDate || '').localeCompare(a.completeDate || ''))
    .slice(0, 4)
})

function formatQty(value?: number | string) {
  const num = Number(value)
  if (!Number.isFinite(num)) return '0'
  return num.toLocaleString('zh-CN', { maximumFractionDigits: 2 })
}

function formatTime(value?: string) {
  if (!value) return '-'
  const matched = value.match(/^\d{4}-(\d{2})-(\d{2})[ T](\d{2}):(\d{2})/)
  return matched ? `${matched[1]}-${matched[2]} ${matched[3]}:${matched[4]}` : value
}

function goAlerts(type: string) {
  router.push(type ? `/wms/alerts?type=${type}` : '/wms/alerts')
}

/** 页头返回：有历史则后退，否则兜底回工作台 */
function goBack() {
  const state = window.history.state as { back?: string } | null
  if (state?.back) {
    router.back()
  } else {
    router.replace('/workbench')
  }
}

function handleAction(action: QuickAction) {
  if (action.path) {
    router.push(action.path)
    return
  }
  showToast(`${action.title}功能即将上线`)
}

function openRecent(item: RecentOrder) {
  router.push(`/wms/${item.kind}/${item.orderId}`)
}

async function loadHome() {
  loading.value = true
  failedAll.value = false
  partialError.value = false

  const results = await Promise.allSettled([
    getStockAlertSummary(),
    listInbound({ pageNum: 1, pageSize: 1, status: '1' }),
    listInbound({ pageNum: 1, pageSize: 1, status: '2' }),
    listOutbound({ pageNum: 1, pageSize: 1, status: '1' }),
    listOutbound({ pageNum: 1, pageSize: 1, status: '2' }),
    listInbound({ pageNum: 1, pageSize: 3, status: '3' }),
    listOutbound({ pageNum: 1, pageSize: 3, status: '3' })
  ])

  const failed = results.filter((item) => item.status === 'rejected').length
  failedAll.value = failed === results.length
  partialError.value = failed > 0 && failed < results.length
  const rejected = results.find(
    (item): item is PromiseRejectedResult => item.status === 'rejected'
  )
  homeErrorText.value = describeRequestError(
    rejected?.reason,
    '仓库数据加载失败，请稍后重试'
  ).text

  const [alertRes, receiveRes, putawayRes, pickRes, checkRes, inboundDoneRes, outboundDoneRes] =
    results

  if (alertRes.status === 'fulfilled') {
    const counts: Record<string, number> = {}
    ;(alertRes.value.data || []).forEach((item) => {
      counts[item.alertType] = Number(item.count) || 0
    })
    alertCounts.value = counts
  }
  if (receiveRes.status === 'fulfilled') inboundReceive.value = Number(receiveRes.value.total) || 0
  if (putawayRes.status === 'fulfilled') inboundPutaway.value = Number(putawayRes.value.total) || 0
  if (pickRes.status === 'fulfilled') outboundPick.value = Number(pickRes.value.total) || 0
  if (checkRes.status === 'fulfilled') outboundCheck.value = Number(checkRes.value.total) || 0
  if (inboundDoneRes.status === 'fulfilled') {
    inboundDone.value = Number(inboundDoneRes.value.total) || 0
    inboundRecent.value = inboundDoneRes.value.rows || []
  }
  if (outboundDoneRes.status === 'fulfilled') {
    outboundDone.value = Number(outboundDoneRes.value.total) || 0
    outboundRecent.value = outboundDoneRes.value.rows || []
  }

  loading.value = false
}

onMounted(loadHome)
</script>

<style scoped lang="scss">
.panel {
  padding: var(--edop-card-pad);
}

.panel-head {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: var(--edop-space-12);
}

.panel-titles {
  min-width: 0;
}

.panel-title {
  margin: 0;
  font-size: 15px;
  font-weight: 600;
  color: var(--edop-text-on-dark);
}

.panel-sub {
  margin: 3px 0 0;
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
}

.panel-hint {
  flex: none;
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
}

.link-btn {
  display: inline-flex;
  flex: none;
  align-items: center;
  gap: 2px;
  padding: 2px 0;
  font-family: inherit;
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
  background: none;
  border: none;
}

.alert-grid {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: var(--edop-card-gap);
  margin-top: var(--edop-space-6);
}

.alert-tile {
  display: flex;
  flex-direction: column;
  align-items: flex-start;
  gap: 2px;
  padding: 6px 9px;
  font-family: inherit;
  text-align: left;
  background: none;
  border: none;
  border-radius: var(--edop-radius-10);
}

.alert-tile.zero {
  opacity: 0.48;
}

.alert-count {
  font-size: 18px;
  font-weight: 600;
  line-height: 1.1;
  font-variant-numeric: tabular-nums;
}

.alert-label {
  display: inline-flex;
  align-items: center;
  gap: 4px;
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
  white-space: nowrap;
}

.alert-label i {
  flex: none;
  width: 4px;
  height: 4px;
  border-radius: 50%;
}

.todo-grid {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: var(--edop-card-gap);
  margin-top: var(--edop-section-gap);
}

.todo-tile {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 2px;
  padding: 6px 2px;
  font-family: inherit;
  background: none;
  border: none;
  border-radius: var(--edop-radius-10);
}

.todo-tile.zero {
  opacity: 0.55;
}

.todo-count {
  font-size: 18px;
  font-weight: 600;
  line-height: 1.1;
  color: var(--edop-text-on-dark);
  font-variant-numeric: tabular-nums;
}

.todo-label {
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
}

.done-strip {
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 10px;
  margin-top: var(--edop-section-gap);
  padding-top: 8px;
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
  border-top: 1px solid var(--edop-dark-border-weak);
}

.done-strip b {
  font-weight: 600;
  color: var(--edop-text-on-dark);
  font-variant-numeric: tabular-nums;
}

.done-divider {
  width: 1px;
  height: 10px;
  background: var(--edop-dark-border);
}

.section {
  margin-top: var(--edop-space-4);
}

.section-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-bottom: var(--edop-space-8);
}

.section-title {
  margin: 0;
  font-size: var(--edop-font-size-15);
  font-weight: 600;
  color: var(--edop-text-on-dark);
}

.section-hint {
  font-size: 11px;
  color: var(--edop-text-on-dark-4);
}

.action-row {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: var(--edop-card-gap);
}

.action-card {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 4px;
  padding: 10px 4px;
  font-family: inherit;
  transition: transform var(--edop-duration-150) var(--edop-ease-standard);
}

.action-card:active {
  transform: scale(0.96);
}

.action-icon {
  display: flex;
  align-items: center;
  justify-content: center;
  width: 34px;
  height: 34px;
  border-radius: var(--edop-radius-10);
}

.action-title {
  font-size: var(--edop-font-size-12);
  font-weight: 500;
  color: var(--edop-text-on-dark);
}

.action-desc {
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

.recent-list {
  display: flex;
  flex-direction: column;
}

.recent-row {
  display: flex;
  align-items: center;
  gap: 10px;
  width: 100%;
  padding: 7px 0;
  font-family: inherit;
  text-align: left;
  background: none;
  border: none;
}

.recent-row + .recent-row {
  border-top: 1px solid var(--edop-dark-border-weak);
}

.recent-icon {
  display: flex;
  flex: none;
  align-items: center;
  justify-content: center;
  width: 28px;
  height: 28px;
  border-radius: var(--edop-radius-8);
}

.recent-icon.inbound {
  color: var(--edop-color-success);
  background: rgba(103, 194, 58, 0.14);
}

.recent-icon.outbound {
  color: var(--edop-color-warning);
  background: rgba(230, 162, 60, 0.14);
}

.recent-body {
  display: flex;
  flex: 1;
  flex-direction: column;
  gap: 3px;
  min-width: 0;
}

.recent-line {
  display: flex;
  align-items: baseline;
  justify-content: space-between;
  gap: var(--edop-card-gap);
}

.recent-no {
  overflow: hidden;
  font-size: var(--edop-font-size-12);
  color: var(--edop-text-on-dark);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.recent-qty {
  flex: none;
  font-size: var(--edop-font-size-12);
  font-weight: 600;
  color: var(--edop-text-on-dark);
  font-variant-numeric: tabular-nums;
}

.recent-meta {
  overflow: hidden;
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.recent-arrow {
  flex: none;
  color: var(--edop-text-on-dark-4);
}

.recent-empty {
  padding: var(--edop-card-pad);
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
  text-align: center;
}

.load-error {
  display: flex;
  align-items: center;
  gap: 6px;
  padding: 8px var(--edop-space-12);
  font-size: 11px;
  color: var(--edop-color-warning);
  background: rgba(230, 162, 60, 0.1);
  border: 1px solid rgba(230, 162, 60, 0.22);
  border-radius: var(--edop-radius-8);
}

.load-error button {
  margin-left: auto;
  font-family: inherit;
  font-size: 11px;
  color: #bfe0ff;
  background: none;
  border: none;
}

/* ========== 设计基线 V1 对齐（design-preview/wms-v1.html） ========== */
.panel {
  overflow: hidden;
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-card);
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);
}

.panel-head {
  align-items: center;
  gap: 6px;
  margin: calc(var(--edop-card-pad) * -1) calc(var(--edop-card-pad) * -1) 0;
  padding: 8px var(--edop-card-pad);
  border-bottom: 1px solid rgba(255, 255, 255, 0.1);
}

.panel-title {
  display: flex;
  align-items: center;
  gap: 6px;
  font-size: var(--edop-font-md);
  font-weight: 500;
  line-height: 1.2;
}

.panel-title::before {
  content: '';
  flex: none;
  width: 3px;
  height: 14px;
  border-radius: 2px;
  background: var(--edop-color-primary);
}

.panel-sub,
.panel-hint {
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
  line-height: 1.2;
}

.link-btn {
  font-size: var(--edop-font-sm);
  color: var(--edop-color-primary-lift);
}

/* 库存预警：5 类、数字在上 */
.alert-grid {
  display: flex;
  flex-wrap: wrap;
  gap: 0;
  margin: 0 calc(var(--edop-card-pad) * -1);
  padding: 8px var(--edop-card-pad) 10px;
}

.alert-tile {
  width: 19.8%;
  align-items: center;
  gap: 3px;
  padding: 2px 0;
  transition: transform var(--edop-duration) var(--edop-ease);
}

.alert-tile:active {
  transform: scale(0.94);
}

/* 「全部预警」入口已上移卡头链接 */
.alert-tile:last-child {
  display: none;
}

.alert-tile.zero {
  opacity: 0.36;
}

.alert-count {
  font-size: var(--edop-font-2xl);
}

.alert-label {
  justify-content: center;
  font-size: var(--edop-font-xs);
  color: var(--edop-text-2);
}

.alert-label i {
  display: none;
}

/* 今日待办：4 列大格 */
.todo-grid {
  display: flex;
  flex-wrap: wrap;
  gap: 0;
  margin: 0 calc(var(--edop-card-pad) * -1);
  padding: 8px var(--edop-card-pad) 6px;
}

.todo-tile {
  width: 25%;
  gap: 3px;
  padding: 4px 0;
  transition: transform var(--edop-duration) var(--edop-ease);
}

.todo-tile:active {
  transform: scale(0.94);
}

.todo-tile.zero {
  opacity: 0.36;
}

.todo-count {
  font-size: var(--edop-font-2xl);
}

.todo-label {
  font-size: var(--edop-font-sm);
  color: var(--edop-text-2);
}

.done-strip {
  justify-content: flex-start;
  gap: 8px;
  margin: 0 calc(var(--edop-card-pad) * -1);
  padding: 7px var(--edop-card-pad);
  border-top: 1px solid var(--edop-dark-border-weak);
}

.done-strip b {
  color: var(--edop-color-success);
}

/* 快捷操作：3 列卡片 */
.action-row {
  display: flex;
  flex-wrap: wrap;
  gap: 0;
  margin: 0 calc(var(--edop-card-pad) * -1);
  padding: 8px var(--edop-card-pad) 10px;
}

.action-card {
  width: 33.33%;
  gap: 3px;
  padding: 5px 0;
  background: none;
  border: none;
  font-family: inherit;
  cursor: pointer;
}

.action-icon {
  width: 40px;
  height: 40px;
  border: 1px solid var(--edop-color-primary-line);
  border-radius: var(--edop-radius-inner);
}

.action-title {
  font-size: var(--edop-font-sm);
}

.action-desc {
  font-size: var(--edop-font-xs);
}

/* 最近处理列表贴卡边 */
.recent-list {
  margin: 0 calc(var(--edop-card-pad) * -1);
}

.recent-row {
  gap: 8px;
  padding: 8px var(--edop-card-pad);
}

.recent-row + .recent-row {
  border-top-color: var(--edop-dark-border-weak);
}

.recent-icon {
  width: 32px;
  height: 32px;
  border-radius: var(--edop-radius-8);
}

.recent-no {
  font-size: var(--edop-font-base);
}

.recent-meta {
  font-size: var(--edop-font-sm);
}

/* ========== 页头大标题 + 环境光（对齐 design-preview/wms-v1.html） ========== */
.wms-home {
  position: relative;
}

.wms-hero {
  position: relative;
  padding: calc(var(--edop-safe-area-top) + 8px) var(--edop-page-x) 0;
}

.hero-ambient {
  position: absolute;
  top: 0;
  right: 0;
  left: 0;
  height: 140px;
  overflow: hidden;
  pointer-events: none;
}

.amb-glow {
  position: absolute;
  border-radius: 50%;
}

.amb-glow-a {
  width: 520px;
  height: 300px;
  left: -100px;
  top: -170px;
  background: radial-gradient(closest-side, rgba(64, 158, 255, 0.2), rgba(64, 158, 255, 0) 100%);
}

.amb-glow-b {
  width: 300px;
  height: 300px;
  left: 170px;
  top: -130px;
  background: radial-gradient(closest-side, rgba(51, 184, 219, 0.16), rgba(51, 184, 219, 0) 100%);
}

.amb-grid {
  position: absolute;
  inset: 0;
  background-image:
    linear-gradient(to right, rgba(255, 255, 255, 0.055) 1px, transparent 1px),
    linear-gradient(to bottom, rgba(255, 255, 255, 0.055) 1px, transparent 1px);
  background-size: 24px 24px;
  -webkit-mask-image: linear-gradient(to bottom, #000 0, #000 62px, rgba(0, 0, 0, 0) 132px);
  mask-image: linear-gradient(to bottom, #000 0, #000 62px, rgba(0, 0, 0, 0) 132px);
}

.hero-top {
  position: relative;
  z-index: 1;
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 8px;
}

.hero-title {
  margin: 0;
  overflow: hidden;
  font-size: var(--edop-font-2xl);
  font-weight: 600;
  line-height: 1.12;
  color: var(--edop-text-1);
  white-space: nowrap;
  letter-spacing: 0.6px;
  text-shadow: 0 1px 16px rgba(64, 158, 255, 0.28);
}

.hero-back {
  flex: none;
  color: var(--edop-text-on-dark);
}

.hero-sub {
  position: relative;
  z-index: 1;
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 8px;
  margin-top: 8px;
}

.hero-sub p {
  display: flex;
  align-items: center;
  gap: 5px;
  min-width: 0;
  margin: 0;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
  line-height: 1.3;
}

.hero-sub b {
  font-weight: 600;
  color: rgba(255, 255, 255, 0.74);
  font-variant-numeric: tabular-nums;
}

.hero-dot {
  flex: none;
  width: 2px;
  height: 2px;
  border-radius: 50%;
  background: rgba(255, 255, 255, 0.26);
}

.hero-link {
  display: inline-flex;
  flex: none;
  align-items: center;
  gap: 2px;
  margin: 0 -2px 0 0;
  padding: 2px;
  font-family: inherit;
  font-size: var(--edop-font-sm);
  line-height: 1.3;
  color: var(--edop-color-primary-lift);
  background: none;
  border: none;
  border-radius: 6px;
  transition:
    opacity var(--edop-duration) var(--edop-ease),
    transform var(--edop-duration) var(--edop-ease);
}

.hero-link:active {
  opacity: 0.6;
  transform: scale(0.97);
}

.hero-rule {
  position: relative;
  z-index: 1;
  height: 1px;
  margin: 9px 0 0;
  background: linear-gradient(
    90deg,
    rgba(255, 255, 255, 0),
    rgba(255, 255, 255, 0.22) 12%,
    rgba(255, 255, 255, 0.22) 88%,
    rgba(255, 255, 255, 0)
  );
}
</style>
