<template>
  <div class="wms-page edop-dark-page">
    <PageHeader
      title="点检任务"
      :subtitle="total ? `共 ${total} 条任务` : '按路线模板逐项点检'"
      fallback="/dms"
    />

    <div class="wms-content">
      <!-- KPI 三格（对齐 dms-inspection-v1 .kpi3） -->
      <section class="kpi3-card edop-panel">
        <div class="kpi3">
          <div class="kpi-item">
            <span class="kpi-num t-warning">{{ numberOf(statusCounts['0']) }}</span>
            <span class="kpi-label">待执行</span>
          </div>
          <div class="kpi-item">
            <span class="kpi-num t-primary">{{ numberOf(statusCounts['1']) }}</span>
            <span class="kpi-label">执行中</span>
          </div>
          <div class="kpi-item">
            <span class="kpi-num t-danger">{{ numberOf(statusCounts.overdue) }}</span>
            <span class="kpi-label">已逾期</span>
          </div>
        </div>
      </section>

      <div class="wms-chips">
        <button
          v-for="chip in statusChips"
          :key="chip.value"
          type="button"
          class="wms-chip"
          :class="{ active: status === chip.value }"
          @click="changeStatus(chip.value)"
        >
          {{ chip.label }}
          <b v-if="chipCount(chip.value) !== null">{{ chipCount(chip.value) }}</b>
        </button>
      </div>

      <van-pull-refresh v-model="refreshing" @refresh="refresh">
        <van-list
          v-model:loading="loading"
          :finished="finished"
          :immediate-check="false"
          :finished-text="rows.length ? '没有更多了' : ''"
          @load="load"
        >
          <div class="wms-list">
            <button
              v-for="row in rows"
              :key="row.taskId"
              type="button"
              class="task-card"
              :class="{ 'is-od': isOverdue(row) }"
              @click="openTask(row)"
            >
              <span class="wms-card-head">
                <span class="wms-card-title wms-mono">{{ row.taskNo }}</span>
                <span class="task-tags">
                  <span
                    v-if="isOverdue(row)"
                    class="wms-tag"
                    :style="tagStyle({ tone: 'danger' })"
                  >
                    {{ overdueDays(row) > 0 ? `逾期 ${overdueDays(row)} 天` : '逾期' }}
                  </span>
                  <span
                    class="wms-tag"
                    :style="tagStyle(dictOf(inspectionStatusMap, row.taskStatus))"
                  >
                    {{ dictOf(inspectionStatusMap, row.taskStatus).label }}
                  </span>
                </span>
              </span>
              <span class="task-route">{{ row.routeName || '未命名路线' }}</span>
              <span class="wms-card-meta">
                计划 {{ row.planDate || '-' }} · 点检人 {{ row.inspectorName || '-' }}
              </span>
              <span class="wms-card-foot task-foot">
                <span v-if="overdueDays(row) > 0" class="task-od-tip">
                  超计划 {{ overdueDays(row) }} 天，请优先处理
                </span>
                <span v-else class="task-note">{{ footText(row) }}</span>
                <span class="task-go" :class="{ done: row.taskStatus === '2' }">
                  {{ goText(row) }}
                  <van-icon name="arrow" size="10" />
                </span>
              </span>
            </button>
          </div>
        </van-list>

        <AppState
          v-if="!rows.length && (loading || !loaded)"
          type="loading"
          text="加载点检任务"
        />
        <AppState
          v-else-if="!rows.length && error"
          type="error"
          :text="errorText"
          @retry="retry"
        />
        <AppState v-else-if="!rows.length && loaded" type="empty" text="暂无点检任务" />
      </van-pull-refresh>
    </div>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import PageHeader from '@/components/base/PageHeader.vue'
import AppState from '@/components/base/AppState.vue'
import { countInspectionStatus, listInspectionTasks, type DmsInspectionTask } from '@/api/dms'
import { usePagedList } from '@/composables/usePagedList'
import type { Tone } from '@/mock/workbench'
import { dictOf, inspectionStatusMap } from '../dict'

/* 设计稿 dms-inspection-v1 状态标签配色（danger #E48375 / warning #DDA65C / success #5DBB8A / primary-lift #8CB6F0，底 14%） */
const TAG_TONE_STYLE: Record<Tone, { color: string; background: string }> = {
  primary: { color: 'var(--edop-color-primary-lift)', background: 'rgba(110, 159, 232, 0.14)' },
  success: { color: 'var(--edop-color-success)', background: 'rgba(93, 187, 138, 0.14)' },
  warning: { color: 'var(--edop-color-warning)', background: 'rgba(221, 166, 92, 0.14)' },
  danger: { color: 'var(--edop-color-danger)', background: 'rgba(228, 131, 117, 0.14)' },
  neutral: { color: 'var(--edop-text-2)', background: 'rgba(255, 255, 255, 0.08)' }
}

const route = useRoute()
const router = useRouter()

const statusChips = [
  { label: '全部', value: '' },
  { label: '待执行', value: '0' },
  { label: '执行中', value: '1' },
  { label: '已完成', value: '2' }
]

const queryStatus = String(route.query.status || '')
const status = ref(statusChips.some((item) => item.value === queryStatus) ? queryStatus : '')

const { rows, total, loading, finished, refreshing, error, errorText, loaded, load, refresh, reload, retry } =
  usePagedList<DmsInspectionTask>({
    errorFallback: '点检任务加载失败，请稍后重试',
    fetch: (query) => {
      const params: Record<string, string> = {}
      if (status.value) params.taskStatus = status.value
      return listInspectionTasks({ ...query, ...params })
    }
  })

/* ===== 以下为纯展示性新增：chip 计数与逾期提示 ===== */

/** 各状态数量（countByStatus 接口，失败静默降级为不显示徽标） */
const statusCounts = ref<Record<string, number | string>>({})

function numberOf(value: number | string | undefined) {
  const num = Number(value)
  return Number.isFinite(num) ? num : 0
}

const totalTaskCount = computed(() => {
  if (statusCounts.value.all != null) return numberOf(statusCounts.value.all)
  return ['0', '1', '2'].reduce<number>(
    (sum, key) => sum + numberOf(statusCounts.value[key]),
    0
  )
})

function chipCount(value: string): number | null {
  if (!Object.keys(statusCounts.value).length) return null
  return value === '' ? totalTaskCount.value : numberOf(statusCounts.value[value])
}

async function loadStatusCounts() {
  try {
    const res = await countInspectionStatus({ suppressError: true })
    statusCounts.value = res.data || {}
  } catch {
    // 计数失败时 chip 不显示徽标
  }
}

function todayStr() {
  const now = new Date()
  const month = String(now.getMonth() + 1).padStart(2, '0')
  const day = String(now.getDate()).padStart(2, '0')
  return `${now.getFullYear()}-${month}-${day}`
}

/** 纯展示辅助：计划日期已过且仍待执行时，返回逾期天数（否则 0） */
function overdueDays(row: DmsInspectionTask): number {
  if (row.taskStatus !== '0' || !row.planDate) return 0
  const plan = new Date(`${row.planDate.slice(0, 10)}T00:00:00`)
  if (Number.isNaN(plan.getTime())) return 0
  const days = Math.floor((Date.now() - plan.getTime()) / 86400000)
  return days > 0 ? days : 0
}

function isOverdue(row: DmsInspectionTask) {
  return row.overdueFlag === '1' || overdueDays(row) > 0
}

function tagStyle(meta: { tone: Tone }) {
  return TAG_TONE_STYLE[meta.tone]
}

function formatTime(value?: string) {
  if (!value) return '-'
  return value.length >= 16 ? value.slice(5, 16) : value
}

/* 卡底说明与动作文案（对齐 dms-inspection-v1） */
function footText(row: DmsInspectionTask) {
  if (row.taskStatus === '2') {
    const abnormal = Number(row.abnormalCount) || 0
    return abnormal > 0
      ? `异常 ${abnormal} 项 · 已生成整改工单`
      : `全部正常${row.completeTime ? ` · 完成 ${formatTime(row.completeTime)}` : ''}`
  }
  if (row.taskStatus === '1') {
    return row.startTime ? `已开始 ${formatTime(row.startTime)} · 继续填写` : '继续填写点检项'
  }
  if (row.planDate === todayStr()) return '今日到期'
  return row.planDate ? `计划 ${String(row.planDate).slice(5, 10)}` : '待执行'
}

function goText(row: DmsInspectionTask) {
  if (row.taskStatus === '2') return '查看'
  if (row.taskStatus === '1') return '继续'
  return '去点检'
}

function changeStatus(value: string) {
  if (status.value === value) return
  status.value = value
  reload()
}

function openTask(row: DmsInspectionTask) {
  router.push(`/dms/inspection/${row.taskId}`)
}

onMounted(() => {
  reload()
  loadStatusCounts()
})
</script>

<style scoped lang="scss">
/* KPI 三格（对齐 dms-inspection-v1 .kpi3） */
.kpi3-card {
  padding: var(--edop-card-pad);
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-card);
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);
}

.kpi3 {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 4px;
}

.kpi-item {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 2px;
  padding: 4px 0;
}

.kpi-num {
  font-size: 19px;
  font-weight: 600;
  line-height: 1.15;
  color: var(--edop-text-on-dark);
  font-variant-numeric: tabular-nums;
}

.kpi-num.t-warning {
  color: #e4b174;
}

.kpi-num.t-primary {
  color: var(--edop-color-primary-lift);
}

.kpi-num.t-danger {
  color: var(--edop-color-danger);
}

.kpi-label {
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
}

.task-go.done {
  color: var(--edop-text-3);
  background: rgba(255, 255, 255, 0.05);
  border-color: transparent;
}

/* 点检任务卡（对齐 dms-inspection-v1：surface-1 + 逾期左竖条） */
.task-card {
  position: relative;
  display: flex;
  flex-direction: column;
  width: 100%;
  padding: 8px var(--edop-card-pad) 7px;
  font-family: inherit;
  text-align: left;
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-card);
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);
  overflow: hidden;
}

.task-card:active {
  background: var(--edop-surface-2);
}

.task-card.is-od {
  border-color: rgba(228, 131, 117, 0.24);
}

.task-card::after {
  content: '';
  position: absolute;
  top: 0;
  bottom: 0;
  left: 0;
  width: 2.5px;
  background: transparent;
}

.task-card.is-od::after {
  background: var(--edop-color-danger);
}

.task-card .wms-tag {
  height: 18px;
  padding: 0 5px;
  font-size: var(--edop-font-xs);
  line-height: 18px;
  border-radius: 5px;
}

.task-tags {
  display: flex;
  flex: none;
  gap: 4px;
}

.task-route {
  margin-top: 3px;
  overflow: hidden;
  font-size: var(--edop-font-md);
  font-weight: 500;
  line-height: 1.3;
  color: #fff;
  white-space: nowrap;
  text-overflow: ellipsis;
}

/* chip 计数徽标（对齐 dms-inspection-v1 的 .chip b） */
.wms-chip b {
  margin-left: 3px;
  font-size: 10px;
  font-weight: 600;
  color: var(--edop-text-3);
  font-variant-numeric: tabular-nums;
}

.wms-chip.active b {
  color: var(--edop-color-primary-lift);
}

/* 卡片脚部：逾期提示条 + 去点检链接（对齐 dms-inspection-v1 的 .tk-foot/.tk-go） */
.task-foot {
  display: flex;
  align-items: center;
  gap: 6px;
  margin-top: 6px;
  padding-top: 6px;
  border-top: 1px solid var(--edop-border-weak);
}

/* 逾期提示（对齐 dms-inspection-v1 的 .tk-note.d：浅红文字，无底色） */
.task-od-tip {
  flex: 1;
  min-width: 0;
  overflow: hidden;
  font-size: var(--edop-font-xs);
  line-height: 1.3;
  color: #f3b8ad;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.task-note {
  flex: 1;
  min-width: 0;
  overflow: hidden;
  font-size: var(--edop-font-xs);
  line-height: 1.3;
  color: var(--edop-text-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

/* 去点检（对齐 dms-inspection-v1 的 .tk-go：tonal 小按钮） */
.task-go {
  display: inline-flex;
  flex: none;
  align-items: center;
  gap: 2px;
  height: 22px;
  padding: 0 7px;
  font-size: var(--edop-font-xs);
  color: var(--edop-color-primary-lift);
  background: var(--edop-color-primary-soft);
  border: 1px solid var(--edop-color-primary-line);
  border-radius: 7px;
}
</style>
