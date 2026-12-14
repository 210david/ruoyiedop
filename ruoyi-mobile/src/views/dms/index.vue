<template>
  <div class="wms-page dms-home edop-dark-page">
    <PageHeader title="设备管理" subtitle="点检 · 保养 · 维修" fallback="/workbench">
      <template #extra>
        <button type="button" class="wms-filter-btn" @click="router.push('/dms/scan')">
          <van-icon name="scan" size="14" />
          扫码
        </button>
      </template>
    </PageHeader>

    <div class="wms-content">
      <AppState v-if="loading" type="loading" text="加载设备数据" />
      <AppState v-else-if="failedAll" type="error" :text="homeErrorText" @retry="loadHome" />

      <template v-else>
        <div v-if="partialError" class="load-error">
          <van-icon name="warning-o" size="13" />
          <span>部分数据加载失败</span>
          <button type="button" @click="loadHome">重试</button>
        </div>

        <section class="overview">
          <button
            v-for="(stat, index) in stats"
            :key="stat.key"
            type="button"
            class="stat-item"
            :class="{ divided: index > 0 }"
            @click="router.push(stat.route)"
          >
            <span class="stat-value" :class="{ 't-warning': stat.tone === 'warning', 't-danger': stat.tone === 'danger' }">
              {{ stat.count }}
            </span>
            <span class="stat-label">{{ stat.label }}</span>
          </button>
        </section>

        <section class="panel edop-panel">
          <div class="panel-head">
            <span class="g-bar"></span>
            <h2 class="section-title">快捷操作</h2>
            <span class="section-hint">现场作业入口</span>
          </div>
          <div class="action-grid">
            <button
              v-for="action in quickActions"
              :key="action.key"
              type="button"
              class="action-tile"
              @click="router.push(action.path)"
            >
              <span
                class="action-icon"
                :style="{ color: tonePalette[action.tone].color, background: tonePalette[action.tone].bg }"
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
            <span class="g-bar"></span>
            <h2 class="section-title">最近工单</h2>
            <button type="button" class="section-more" @click="router.push('/dms/workorder')">
              全部
              <van-icon name="arrow" size="11" />
            </button>
          </div>
          <div v-if="recentOrders.length" class="recent-list">
            <button
              v-for="order in recentOrders"
              :key="order.orderId"
              type="button"
              class="recent-row"
              @click="router.push(`/dms/workorder/${order.orderId}`)"
            >
              <span class="recent-line">
                <span class="recent-no wms-mono">{{ order.orderNo }}</span>
                <span
                  class="wms-tag"
                  :style="tagStyle(dictOf(workOrderStatusMap, order.orderStatus))"
                >
                  {{ dictOf(workOrderStatusMap, order.orderStatus).label }}
                </span>
                <span
                  class="wms-tag"
                  :style="tagStyle(dictOf(workOrderTypeMap, order.orderType))"
                >
                  {{ dictOf(workOrderTypeMap, order.orderType).label }}
                </span>
              </span>
              <span class="recent-meta">
                {{ order.equipmentName || '未关联设备' }}
                <template v-if="order.equipmentCode"> · {{ order.equipmentCode }}</template>
              </span>
              <span class="recent-bottom">
                <span class="recent-desc">{{ cleanFaultDescription(order.faultDescription) || '—' }}</span>
                <span class="recent-time">{{ formatTime(order.reportTime) }}</span>
              </span>
            </button>
          </div>
          <div v-else class="recent-empty">暂无工单记录</div>
        </section>
      </template>
    </div>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { useRouter } from 'vue-router'
import PageHeader from '@/components/base/PageHeader.vue'
import AppState from '@/components/base/AppState.vue'
import {
  countInspectionStatus,
  countWorkOrderStatus,
  listPmPlans,
  listWorkOrders,
  type DmsWorkOrder
} from '@/api/dms'
import { tonePalette } from '@/utils/tone'
import { describeRequestError } from '@/utils/request'
import type { Tone } from '@/mock/workbench'
import { dictOf, workOrderStatusMap, workOrderTypeMap } from './dict'
import { cleanFaultDescription } from './taskChecklist'

interface StatItem {
  key: string
  label: string
  count: number
  icon: string
  tone: Tone
  route: string
}

interface QuickAction {
  key: string
  title: string
  desc: string
  icon: string
  tone: Tone
  path: string
}

const router = useRouter()

const loading = ref(true)
const failedAll = ref(false)
const partialError = ref(false)
const homeErrorText = ref('设备数据加载失败，请稍后重试')

const inspectionCounts = ref<Record<string, number | string>>({})
const workOrderCounts = ref<Record<string, number | string>>({})
const pmDueCount = ref(0)
const recentOrders = ref<DmsWorkOrder[]>([])

function numberValue(value: number | string | undefined) {
  const num = Number(value)
  return Number.isFinite(num) ? num : 0
}

function formatDate(date: Date) {
  const month = String(date.getMonth() + 1).padStart(2, '0')
  const day = String(date.getDate()).padStart(2, '0')
  return `${date.getFullYear()}-${month}-${day}`
}

function formatTime(value?: string) {
  if (!value) return '-'
  return value.length >= 16 ? value.slice(5, 16) : value
}

function tagStyle(meta: { tone: Tone }) {
  return { color: tonePalette[meta.tone].color, background: tonePalette[meta.tone].bg }
}

const stats = computed<StatItem[]>(() => [
  {
    key: 'inspection',
    label: '待点检',
    count:
      numberValue(inspectionCounts.value['0']) + numberValue(inspectionCounts.value['1']),
    icon: 'records',
    tone: 'warning',
    route: '/dms/inspection?status=0'
  },
  {
    key: 'pm',
    label: '待保养',
    count: pmDueCount.value,
    icon: 'clock-o',
    tone: 'primary',
    route: '/dms/pm'
  },
  {
    key: 'repair',
    label: '待维修',
    count:
      numberValue(workOrderCounts.value['0']) +
      numberValue(workOrderCounts.value['1']) +
      numberValue(workOrderCounts.value['2']) +
      numberValue(workOrderCounts.value['3']) +
      numberValue(workOrderCounts.value['7']),
    icon: 'setting-o',
    tone: 'danger',
    route: '/dms/workorder'
  }
])

const quickActions: QuickAction[] = [
  { key: 'equipment', title: '设备查询', desc: '台账与履历', icon: 'search', tone: 'primary', path: '/dms/equipment' },
  { key: 'inspection', title: '点检任务', desc: '按模板点检', icon: 'records', tone: 'warning', path: '/dms/inspection' },
  { key: 'report', title: '故障报修', desc: '发起维修工单', icon: 'warning-o', tone: 'danger', path: '/dms/workorder/create' },
  { key: 'workorder', title: '维修工单', desc: '接单与完工', icon: 'setting-o', tone: 'primary', path: '/dms/workorder' },
  { key: 'pm', title: '保养计划', desc: '到期计划', icon: 'clock-o', tone: 'success', path: '/dms/pm' },
  { key: 'part', title: '备件出库', desc: '领用与记录', icon: 'gift-o', tone: 'neutral', path: '/dms/part' }
]

async function loadHome() {
  loading.value = true
  failedAll.value = false
  partialError.value = false
  // 统计类接口失败静默降级：不弹全局错误，卡片显示占位值 + 局部提示
  const QUIET = { suppressError: true } as const
  const results = await Promise.allSettled([
    countInspectionStatus(QUIET),
    countWorkOrderStatus(QUIET),
    listPmPlans(
      {
        pageNum: 1,
        pageSize: 1,
        status: '0',
        params: { endNextExecuteTime: formatDate(new Date()) }
      },
      QUIET
    ),
    listWorkOrders({ pageNum: 1, pageSize: 4 }, QUIET)
  ])

  const [inspectionResult, workOrderResult, pmResult, recentResult] = results
  let failedCount = 0
  let firstError: unknown = null

  if (inspectionResult.status === 'fulfilled') {
    inspectionCounts.value = inspectionResult.value.data || {}
  } else {
    failedCount += 1
    firstError = firstError || inspectionResult.reason
  }

  if (workOrderResult.status === 'fulfilled') {
    workOrderCounts.value = workOrderResult.value.data || {}
  } else {
    failedCount += 1
    firstError = firstError || workOrderResult.reason
  }

  if (pmResult.status === 'fulfilled') {
    pmDueCount.value = Number(pmResult.value.total) || 0
  } else {
    failedCount += 1
    firstError = firstError || pmResult.reason
  }

  if (recentResult.status === 'fulfilled') {
    recentOrders.value = recentResult.value.rows || []
  } else {
    failedCount += 1
    firstError = firstError || recentResult.reason
  }

  if (failedCount === results.length) {
    failedAll.value = true
    homeErrorText.value = describeRequestError(firstError, '设备数据加载失败，请稍后重试').text
  } else if (failedCount > 0) {
    partialError.value = true
  }
  loading.value = false
}

onMounted(loadHome)
</script>

<style scoped lang="scss">
.dms-home {
  padding-bottom: calc(var(--edop-safe-area-bottom) + 64px);
}

.load-error {
  display: flex;
  align-items: center;
  gap: 6px;
  padding: 9px var(--edop-space-12);
  font-size: 11px;
  color: var(--edop-color-warning);
  background: rgba(230, 162, 60, 0.1);
  border: 1px solid rgba(230, 162, 60, 0.24);
  border-radius: var(--edop-radius-8);
}

.load-error button {
  margin-left: auto;
  padding: 0;
  font-family: inherit;
  font-size: 11px;
  color: #bfe0ff;
  background: none;
  border: none;
}

/* kpi 三格贴页面背景（对齐 dms-v1：无 surface 底无边框，页头下方 section-gap） */
.overview {
  display: flex;
  padding: 9px 0;
  background: none;
}

.stat-item {
  position: relative;
  display: flex;
  flex: 1;
  flex-direction: column;
  align-items: center;
  gap: 3px;
  min-width: 0;
  padding: 0 2px;
  font-family: inherit;
  background: none;
  border: none;
}

.stat-item.divided::before {
  content: '';
  position: absolute;
  top: 50%;
  left: 0;
  width: 1px;
  height: 28px;
  background: rgba(255, 255, 255, 0.1);
  transform: translateY(-50%);
}

.stat-item.divided {
  border-left: none;
}

.stat-value {
  font-size: var(--edop-font-2xl);
  font-weight: 600;
  line-height: 1.1;
  color: var(--edop-text-on-dark);
  font-variant-numeric: tabular-nums;
}

.stat-value.t-warning {
  color: var(--edop-color-warning);
}

.stat-value.t-danger {
  color: var(--edop-color-danger);
}

.stat-label {
  font-size: var(--edop-font-sm);
  color: var(--edop-text-2);
  line-height: 1.2;
}

/* 一个内容区块 = 一张卡：标题/操作/内容同卡（对齐 dms-v1 面板语言） */
.panel {
  padding: 0;
  overflow: hidden;
  background: var(--edop-surface-1);
  border-radius: var(--edop-radius-card);
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);
}

.panel-head {
  display: flex;
  align-items: center;
  gap: var(--edop-card-gap);
  padding: 8px var(--edop-card-pad);
  border-bottom: 1px solid rgba(255, 255, 255, 0.1);
}

.g-bar {
  flex: none;
  width: 3px;
  height: 14px;
  border-radius: 2px;
  background: var(--edop-color-warning);
}

.section-title {
  margin: 0;
  font-size: var(--edop-font-md);
  font-weight: 500;
  line-height: 1.2;
  color: #fff;
}

.section-hint {
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
  line-height: 1.2;
}

.section-more {
  display: inline-flex;
  align-items: center;
  gap: 2px;
  margin-left: auto;
  padding: 2px 0;
  font-family: inherit;
  font-size: var(--edop-font-sm);
  color: var(--edop-color-primary-lift);
  background: none;
  border: none;
}

.action-grid {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: var(--edop-card-gap);
  padding: 8px var(--edop-card-pad) 10px;
}

.action-tile {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 5px;
  min-width: 0;
  padding: var(--edop-space-4) 0;
  font-family: inherit;
  background: none;
  border: none;
}

.action-tile:active {
  transform: scale(0.96);
}

.action-icon {
  display: flex;
  align-items: center;
  justify-content: center;
  width: 40px;
  height: 40px;
  border-radius: var(--edop-radius-inner);
}

.action-title {
  font-size: var(--edop-font-sm);
  line-height: 1.2;
  color: #fff;
  white-space: nowrap;
}

.action-desc {
  overflow: hidden;
  max-width: 100%;
  font-size: var(--edop-font-xs);
  line-height: 1.2;
  color: var(--edop-text-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.recent-list {
  display: flex;
  flex-direction: column;
}

.recent-row {
  position: relative;
  display: block;
  width: 100%;
  padding: 8px var(--edop-card-pad);
  font-family: inherit;
  text-align: left;
  background: none;
  border: none;
}

.recent-row:active {
  background: rgba(255, 255, 255, 0.035);
}

.recent-row + .recent-row::before {
  content: '';
  position: absolute;
  top: 0;
  right: var(--edop-card-pad);
  left: var(--edop-card-pad);
  height: 1px;
  background: var(--edop-dark-border-weak);
}

.recent-line {
  display: flex;
  align-items: center;
  gap: var(--edop-card-gap);
  min-width: 0;
}

.recent-line .wms-tag {
  height: 18px;
  padding: 0 5px;
  font-size: var(--edop-font-xs);
  line-height: 18px;
  border-radius: 5px;
}

.recent-no {
  overflow: hidden;
  font-size: var(--edop-font-base);
  font-weight: 500;
  color: var(--edop-text-1);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.recent-meta {
  display: block;
  margin-top: 3px;
  overflow: hidden;
  font-size: var(--edop-font-sm);
  line-height: 1.3;
  color: var(--edop-text-2);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.recent-bottom {
  display: flex;
  align-items: baseline;
  gap: var(--edop-space-8);
  margin-top: 3px;
}

.recent-desc {
  flex: 1;
  min-width: 0;
  overflow: hidden;
  font-size: var(--edop-font-sm);
  line-height: 1.3;
  color: var(--edop-text-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.recent-time {
  flex: none;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
  font-variant-numeric: tabular-nums;
  line-height: 1.3;
}

.recent-empty {
  padding: 20px 0;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
  text-align: center;
}
</style>
