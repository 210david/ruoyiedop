<template>
  <div class="wms-page edop-dark-page">
    <PageHeader
      title="点检任务"
      :subtitle="total ? `共 ${total} 条任务` : '按路线模板逐项点检'"
      fallback="/dms"
    />

    <div class="wms-content">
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
                <span v-else class="task-note">
                  {{
                    row.completeTime
                      ? `完成 ${formatTime(row.completeTime)}`
                      : row.planDate === todayStr()
                        ? '今日到期'
                        : '待执行'
                  }}
                </span>
                <span class="task-go">
                  去点检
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
import { tonePalette } from '@/utils/tone'
import type { Tone } from '@/mock/workbench'
import { dictOf, inspectionStatusMap } from '../dict'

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

const totalTaskCount = computed(() =>
  Object.values(statusCounts.value).reduce<number>((sum, value) => sum + numberOf(value), 0)
)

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
  return { color: tonePalette[meta.tone].color, background: tonePalette[meta.tone].bg }
}

function formatTime(value?: string) {
  if (!value) return '-'
  return value.length >= 16 ? value.slice(5, 16) : value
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
  border-color: rgba(245, 108, 108, 0.24);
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
  gap: var(--edop-card-gap);
  margin-top: 6px;
  padding-top: 6px;
  border-top: 1px solid var(--edop-border-weak);
}

.task-od-tip {
  flex: 1;
  min-width: 0;
  overflow: hidden;
  padding: 3px 6px;
  font-size: 11px;
  line-height: 1.3;
  color: var(--edop-color-danger);
  text-overflow: ellipsis;
  white-space: nowrap;
  background: rgba(245, 108, 108, 0.08);
  border-radius: 5px;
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

.task-go {
  display: inline-flex;
  flex: none;
  align-items: center;
  gap: 2px;
  font-size: var(--edop-font-xs);
  color: var(--edop-color-primary-lift);
}
</style>
