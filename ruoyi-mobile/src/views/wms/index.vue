<template>
  <div class="wms-page wms-home edop-dark-page">
    <header class="wms-hero">
      <div class="hero-top">
        <div class="hero-title-row">
          <button
            type="button"
            class="hero-back"
            aria-label="返回应用中心"
            @click="goBack"
          >
            <TileIcon name="i-back" />
          </button>
          <h1 class="hero-title">仓库管理</h1>
        </div>
      </div>
      <div class="hero-sub">
        <p>
          <b>{{ alertTotal }}</b> 条预警
          <span class="hero-dot" />
          <b>{{ todoTotal }}</b> 项待办
        </p>
        <button type="button" class="hero-link" @click="router.push('/wms/inventory')">
          库存查询
          <TileIcon name="i-arrow" />
        </button>
      </div>
      <div class="hero-rule" aria-hidden="true" />
      <p class="hero-tip">预警按物料分类汇总 · 数字为待处理单据数</p>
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
            <h2 class="panel-title is-danger">库存预警</h2>
            <p class="panel-sub">
              {{ alertTotal ? `${alertTotal} 条待关注` : '当前无库存预警' }}
            </p>
            <button type="button" class="link-btn" @click="goAlerts('')">
              全部
              <TileIcon name="i-arrow" />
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
              <span class="alert-count" :style="{ color: alertToneColor(tile.tone) }">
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
            <h2 class="panel-title">全部待办</h2>
            <p class="panel-sub">共 {{ todoTotal }} 单</p>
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
            <span>今日已完成入库<b>{{ inboundDone }}</b></span>
            <span class="done-divider" />
            <span>今日已完成出库<b>{{ outboundDone }}</b></span>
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
                  color: action.color,
                  background: action.bg,
                  borderColor: action.bd
                }"
              >
                <TileIcon :name="action.icon" />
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
                <TileIcon :name="item.kind === 'inbound' ? 'i-down' : 'i-up'" />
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
              <TileIcon class="recent-arrow" name="i-arrow" />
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
import TileIcon from '@/components/base/TileIcon.vue'
import {
  getStockAlertSummary,
  listInbound,
  listMoveOrders,
  listOutbound,
  listStockTakes,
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
  /** 图标色（对齐设计稿 --i4 系列低饱和彩色图标体系） */
  color: string
  /** 图标底色（13% 透明度） */
  bg: string
  /** 图标边框色（26% 透明度） */
  bd: string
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
const stocktakeTodo = ref(0)
const moveTodo = ref(0)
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
  { key: 'expired', label: '过期批次', count: alertCounts.value.expired || 0, tone: 'neutral' },
  {
    key: 'negative_stock',
    label: '负库存',
    count: alertCounts.value.negative_stock || 0,
    tone: 'danger'
  },
  { key: 'overstock', label: '库存积压', count: alertCounts.value.overstock || 0, tone: 'warning' }
])

/** 预警数字语义色（设计稿：低库存/负库存红、临期/积压橙，过期等用白色默认态） */
function alertToneColor(tone: Tone) {
  return tone === 'neutral' ? 'var(--edop-text-1)' : tonePalette[tone].color
}

// 设计稿口径（wms-v1.html）：待办区为「全部待办」5 项单行等分；
// 出库无复核环节去掉「待复核」，补「待盘点」（待执行盘点单）与「待调拨」（已批准待执行调拨单）
const todoTiles = computed<TodoTile[]>(() => [
  { key: 'receive', label: '待收货', count: inboundReceive.value, route: '/wms/inbound?status=1' },
  { key: 'putaway', label: '待上架', count: inboundPutaway.value, route: '/wms/inbound?status=2' },
  { key: 'pick', label: '待拣货', count: outboundPick.value, route: '/wms/outbound?status=1' },
  {
    key: 'stocktake',
    label: '待盘点',
    count: stocktakeTodo.value,
    route: '/wms/stocktake?status=0'
  },
  { key: 'move', label: '待调拨', count: moveTodo.value, route: '/wms/move?status=1' }
])

const todoTotal = computed(() => todoTiles.value.reduce((sum, item) => sum + item.count, 0))

const quickActions: QuickAction[] = [
  {
    key: 'inbound-create',
    title: '新建入库',
    desc: '采购 / 生产',
    icon: 'i-down',
    color: '#69be92',
    bg: 'rgba(105, 190, 146, 0.13)',
    bd: 'rgba(105, 190, 146, 0.26)',
    path: '/wms/inbound/create'
  },
  {
    key: 'outbound-create',
    title: '新建出库',
    desc: '销售 / 领料',
    icon: 'i-up',
    color: '#e3b06a',
    bg: 'rgba(227, 176, 106, 0.13)',
    bd: 'rgba(227, 176, 106, 0.26)',
    path: '/wms/outbound/create'
  },
  {
    key: 'move',
    title: '调拨',
    desc: '仓库间移库',
    icon: 'i-swap',
    color: '#8aa6ec',
    bg: 'rgba(138, 166, 236, 0.13)',
    bd: 'rgba(138, 166, 236, 0.26)',
    path: '/wms/move'
  },
  {
    key: 'stocktake',
    title: '盘点',
    desc: '实盘与差异',
    icon: 'i-scale-check',
    color: '#b09be0',
    bg: 'rgba(176, 155, 224, 0.13)',
    bd: 'rgba(176, 155, 224, 0.26)',
    path: '/wms/stocktake'
  },
  {
    key: 'scan-in',
    title: '扫码收货',
    desc: '定位单据',
    icon: 'i-scan',
    color: '#63bdb4',
    bg: 'rgba(99, 189, 180, 0.13)',
    bd: 'rgba(99, 189, 180, 0.26)',
    path: '/wms/scan/inbound'
  },
  {
    key: 'scan-out',
    title: '扫码发货',
    desc: '定位单据',
    icon: 'i-qr',
    color: '#e58c80',
    bg: 'rgba(229, 140, 128, 0.13)',
    bd: 'rgba(229, 140, 128, 0.26)',
    path: '/wms/scan/outbound'
  }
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

/** 页头返回：有历史则后退，否则兜底回应用中心（设计稿：二级模块页返回应用中心） */
function goBack() {
  const state = window.history.state as { back?: string } | null
  if (state?.back) {
    router.back()
  } else {
    router.replace('/apps')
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
    listStockTakes({ pageNum: 1, pageSize: 1, status: '0' }),
    listMoveOrders({ pageNum: 1, pageSize: 1, status: '1' }),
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

  const [
    alertRes,
    receiveRes,
    putawayRes,
    pickRes,
    stocktakeRes,
    moveRes,
    inboundDoneRes,
    outboundDoneRes
  ] = results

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
  if (stocktakeRes.status === 'fulfilled') {
    stocktakeTodo.value = Number(stocktakeRes.value.total) || 0
  }
  if (moveRes.status === 'fulfilled') moveTodo.value = Number(moveRes.value.total) || 0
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
  align-items: center;
  gap: 6px;
}

.panel-title {
  margin: 0;
  font-size: 15px;
  font-weight: 600;
  color: var(--edop-text-on-dark);
}

.panel-sub {
  margin: 0;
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
  margin-left: auto;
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
  transform: scale(0.95);
}

.action-icon {
  display: flex;
  align-items: center;
  justify-content: center;
  width: 34px;
  height: 34px;
  border-radius: var(--edop-radius-10);
}

/* 定制线性图标 20px（对齐设计稿 .op-ico .ico） */
.action-icon :deep(svg) {
  width: 20px;
  height: 20px;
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
  align-items: center;
  justify-content: center;
  width: 28px;
  height: 28px;
  border-radius: var(--edop-radius-8);
}

/* 最近处理行内定制图标 16px（对齐设计稿 .row-ico .ico） */
.recent-icon :deep(svg) {
  width: 16px;
  height: 16px;
}

.recent-icon.inbound {
  color: var(--edop-color-success);
  background: rgba(93, 187, 138, 0.12);
}

.recent-icon.outbound {
  color: var(--edop-color-warning);
  background: rgba(221, 166, 92, 0.12);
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
  background: rgba(221, 166, 92, 0.1);
  border: 1px solid rgba(221, 166, 92, 0.22);
  border-radius: var(--edop-radius-8);
}

.load-error button {
  margin-left: auto;
  font-family: inherit;
  font-size: 11px;
  color: var(--edop-color-primary-lift);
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

.panel-title.is-danger::before {
  background: var(--edop-color-danger);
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

.link-btn :deep(svg) {
  width: 10px;
  height: 10px;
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

/* 全部待办：5 项单行等分 */
.todo-grid {
  display: flex;
  flex-wrap: wrap;
  gap: 0;
  margin: 0 calc(var(--edop-card-pad) * -1);
  padding: 8px var(--edop-card-pad) 6px;
}

.todo-tile {
  width: 20%;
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
  margin-left: 3px;
}

/* 快捷操作：6 项一行（对齐设计稿 v4 .grid3） */
.action-row {
  display: flex;
  flex-wrap: wrap;
  gap: 0;
  margin: 0 calc(var(--edop-card-pad) * -1);
  padding: 8px 4px 10px;
}

.action-card {
  width: 16.666%;
  gap: 3px;
  padding: 4px 0;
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
  font-weight: 400;
  white-space: nowrap;
}

.action-desc {
  font-size: 10px;
  line-height: 1.2;
  color: var(--edop-text-on-dark-4);
  white-space: nowrap;
}

/* 最近处理列表贴卡边 */
.recent-list {
  margin: 0 calc(var(--edop-card-pad) * -1);
}

.recent-row {
  position: relative;
  gap: 8px;
  padding: 8px var(--edop-card-pad);
}

.recent-row:active {
  background: rgba(255, 255, 255, 0.035);
}

.recent-row + .recent-row {
  border-top: none;
}

/* 设计稿：行分隔线左右各内缩 8px */
.recent-row + .recent-row::before {
  content: '';
  position: absolute;
  top: 0;
  right: var(--edop-card-pad);
  left: var(--edop-card-pad);
  height: 1px;
  background: var(--edop-border-weak);
}

.recent-icon {
  width: 32px;
  height: 32px;
  border-radius: 9px;
}

.recent-no {
  font-size: var(--edop-font-base);
  font-weight: 500;
  letter-spacing: 0.2px;
}

.recent-qty {
  font-weight: 400;
  color: var(--edop-text-2);
}

.recent-meta {
  font-size: var(--edop-font-sm);
}

.recent-arrow {
  width: 12px;
  height: 12px;
}

/* ========== 页头大标题（对齐 design-preview/obsidian/wms-v1.html：环境光禁用、纯色底） ========== */
.wms-home {
  /* 本页按仓库管理设计稿（obsidian/wms-v1.html）精确对齐令牌 */
  --edop-color-primary-soft: rgba(110, 159, 232, 0.12);
  --edop-color-primary-line: rgba(110, 159, 232, 0.2);
  --edop-border: rgba(255, 255, 255, 0.08);
  --edop-dark-border: rgba(255, 255, 255, 0.08);
  --edop-dark-border-weak: rgba(255, 255, 255, 0.06);
  --edop-text-on-dark: #ffffff;
  --edop-text-on-dark-2: rgba(255, 255, 255, 0.62);
  --edop-text-on-dark-3: rgba(255, 255, 255, 0.42);
  --edop-text-on-dark-4: rgba(255, 255, 255, 0.25);
  --edop-text-1: #ffffff;
  --edop-text-2: rgba(255, 255, 255, 0.62);
  --edop-text-3: rgba(255, 255, 255, 0.42);
  --edop-radius-card: 14px;
  --edop-radius-inner: 11px;

  position: relative;
  /* 设计稿 .screen 为纯色 --edop-dark-bg，覆盖全局渐变，保证页头与内容区背景一致 */
  background: var(--edop-dark-bg);
  /* 二级模块页无全局底栏，底部预留对齐设计稿 .screen 28px */
  padding-bottom: calc(var(--edop-safe-area-bottom) + 28px);
}

.wms-hero {
  position: relative;
  padding: calc(var(--edop-safe-area-top) + 8px) var(--edop-page-x) 0;
}

.hero-top {
  position: relative;
  z-index: 1;
}

.hero-title-row {
  display: flex;
  align-items: center;
  gap: 8px;
}

.hero-title {
  margin: 0;
  overflow: hidden;
  font-size: 26px;
  font-weight: 600;
  line-height: 1.12;
  color: var(--edop-text-1);
  white-space: nowrap;
  letter-spacing: 0.6px;
  text-shadow: 0 1px 16px rgba(110, 159, 232, 0.28);
}

/* 返回应用中心（对齐设计稿 .pg-back） */
.hero-back {
  flex: none;
  display: grid;
  place-items: center;
  width: 32px;
  height: 32px;
  margin-left: -2px;
  color: var(--edop-color-primary-lift);
  background: var(--edop-color-primary-soft);
  border: 1px solid var(--edop-color-primary-line);
  border-radius: 11px;
  transition:
    transform var(--edop-duration) var(--edop-ease),
    opacity var(--edop-duration) var(--edop-ease);
}

.hero-back:active {
  transform: scale(0.94);
  opacity: 0.82;
}

.hero-back :deep(svg) {
  width: 18px;
  height: 18px;
}

.hero-tip {
  position: relative;
  z-index: 1;
  margin: 7px 0 0;
  padding: 0 2px;
  font-size: var(--edop-font-xs);
  color: rgba(255, 255, 255, 0.38);
  line-height: 1.4;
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

.hero-link :deep(svg) {
  width: 11px;
  height: 11px;
  opacity: 0.8;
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
