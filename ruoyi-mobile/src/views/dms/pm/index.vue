<template>
  <div class="wms-page edop-dark-page">
    <PageHeader
      title="保养计划"
      :subtitle="dueMode ? '到期待执行的 PM 计划' : '全部启用的 PM 计划'"
      fallback="/dms"
    >
      <template #extra>
        <button
          type="button"
          class="wms-filter-btn"
          :class="{ active: showFilter || !!planName.trim() || !!equipmentName.trim() }"
          @click="showFilter = !showFilter"
        >
          <van-icon name="filter-o" size="14" />
          筛选
        </button>
      </template>
    </PageHeader>

    <div class="wms-content">
      <div class="wms-search">
        <van-icon name="search" size="16" />
        <input
          v-model="planName"
          type="search"
          placeholder="搜索保养计划名称"
          @keyup.enter="applySearch"
          @search="applySearch"
        />
        <button v-if="planName" type="button" class="wms-search-clear" @click="clearSearch">
          <van-icon name="clear" size="14" />
        </button>
      </div>

      <div v-if="showFilter" class="wms-filter-panel">
        <label class="wms-field">
          <span>关联设备</span>
          <input v-model="equipmentName" type="search" placeholder="设备名称关键字" @keyup.enter="applyFilter" />
        </label>
        <div class="wms-filter-actions">
          <button type="button" class="wms-btn" @click="resetFilter">重置</button>
          <button type="button" class="wms-btn primary" @click="applyFilter">查询</button>
        </div>
      </div>

      <div class="pm-kpi">
        <div class="pm-kpi-item">
          <span class="pm-kpi-num t-warning">{{ dueTodayCount }}</span>
          <span class="pm-kpi-label">今日到期</span>
        </div>
        <div class="pm-kpi-item">
          <span class="pm-kpi-num t-danger">{{ overdueCount }}</span>
          <span class="pm-kpi-label">已逾期</span>
        </div>
        <div class="pm-kpi-item">
          <span class="pm-kpi-num">{{ weekCount }}</span>
          <span class="pm-kpi-label">本周到期</span>
        </div>
      </div>

      <div class="wms-chips chips-dark">
        <button
          type="button"
          class="wms-chip"
          :class="{ active: dueMode }"
          @click="changeMode(true)"
        >
          到期计划
        </button>
        <button
          type="button"
          class="wms-chip"
          :class="{ active: !dueMode }"
          @click="changeMode(false)"
        >
          全部启用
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
            <!-- 保养计划卡（对齐 dms-pm-v1：逾期左竖条 + 下次执行紧急度着色） -->
            <div
              v-for="row in rows"
              :key="row.planId"
              class="pm"
              :class="{ 'is-od': isOverdue(row) }"
            >
              <div class="pm-top">
                <span class="pm-name">{{ row.planName }}</span>
                <span
                  v-if="isOverdue(row)"
                  class="wms-tag"
                  :style="tagStyle({ tone: 'danger' })"
                >
                  逾期
                </span>
                <span class="wms-tag" :style="tagStyle(dictOf(pmTriggerMap, row.triggerType))">
                  {{ dictOf(pmTriggerMap, row.triggerType).label }}
                </span>
              </div>
              <span class="pm-eq">
                {{ row.equipmentName || row.categoryName || '未关联设备' }}
                <template v-if="row.equipmentCode"> · <span class="wms-mono">{{ row.equipmentCode }}</span></template>
              </span>
              <span class="pm-meta">
                <span>周期 {{ row.cycleValue || '-' }} {{ row.cycleUnit || '' }}</span>
                <template v-if="row.advanceDays">
                  <span class="dot" />
                  <span>提前 {{ row.advanceDays }} 天</span>
                </template>
                <template v-if="row.autoAssign === '1'">
                  <span class="dot" />
                  <span>自动派工 {{ row.assigneeName || '' }}</span>
                </template>
              </span>
              <div class="pm-foot">
                <span class="pm-next">
                  <span class="pm-next-l">下次执行</span>
                  <span class="pm-next-v" :class="{ d: isOverdue(row), w: !isOverdue(row) && isDueToday(row) }">
                    <template v-if="row.nextExecuteTime">
                      {{ formatTime(row.nextExecuteTime) }}
                      <template v-if="isOverdue(row)"> · 已逾期</template>
                      <template v-else-if="isDueToday(row)"> · 今天</template>
                    </template>
                    <template v-else>未设置下次执行</template>
                  </span>
                </span>
                <button
                  type="button"
                  class="pm-gen edop-btn edop-btn--sm edop-btn--tonal"
                  :disabled="generatingId === row.planId"
                  @click="generate(row)"
                >
                  {{ generatingId === row.planId ? '生成中...' : '生成工单' }}
                </button>
              </div>
            </div>
          </div>
        </van-list>

        <AppState
          v-if="!rows.length && (loading || !loaded)"
          type="loading"
          text="加载保养计划"
        />
        <AppState
          v-else-if="!rows.length && error"
          type="error"
          :text="errorText"
          @retry="retry"
        />
        <AppState
          v-else-if="!rows.length && loaded"
          type="empty"
          :text="dueMode ? '暂无到期保养计划' : '暂无启用的保养计划'"
        />
      </van-pull-refresh>
    </div>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { showConfirmDialog, showToast } from 'vant'
import PageHeader from '@/components/base/PageHeader.vue'
import AppState from '@/components/base/AppState.vue'
import { generatePmWorkOrder, listPmPlans, type DmsPmPlan } from '@/api/dms'
import { usePagedList } from '@/composables/usePagedList'
import { useKeywordSearch } from '@/composables/useKeywordSearch'
import { tonePalette } from '@/utils/tone'
import type { Tone } from '@/mock/workbench'
import { dictOf, pmTriggerMap } from '../dict'

const dueMode = ref(true)
const generatingId = ref<number | null>(null)
const { keyword: planName, search, sync: syncSearch, clear: clearSearch } = useKeywordSearch({
  onSearch: () => reload()
})

function applySearch() {
  search()
}

const equipmentName = ref('')
const showFilter = ref(false)

function tagStyle(meta: { tone: Tone }) {
  return { color: tonePalette[meta.tone].color, background: tonePalette[meta.tone].bg }
}

function formatDate(date: Date) {
  const month = String(date.getMonth() + 1).padStart(2, '0')
  const day = String(date.getDate()).padStart(2, '0')
  return `${date.getFullYear()}-${month}-${day}`
}

function formatTime(value?: string) {
  if (!value) return '-'
  return value.length >= 16 ? value.slice(0, 16) : value
}

/** 纯展示辅助：按下次执行时间判断逾期 / 今日到期（不影响业务逻辑） */
function isOverdue(row: DmsPmPlan) {
  return !!row.nextExecuteTime && row.nextExecuteTime.slice(0, 10) < formatDate(new Date())
}

function isDueToday(row: DmsPmPlan) {
  return !!row.nextExecuteTime && row.nextExecuteTime.slice(0, 10) === formatDate(new Date())
}

/* ===== 以下为纯展示性新增：页头 kpi 数字格（基于已加载行的下次执行时间前端统计） ===== */

const dueTodayCount = computed(() => rows.value.filter((row) => isDueToday(row)).length)

const overdueCount = computed(() => rows.value.filter((row) => isOverdue(row)).length)

const weekCount = computed(() => {
  const today = new Date(`${formatDate(new Date())}T00:00:00`)
  const end = new Date(today)
  end.setDate(end.getDate() + ((7 - today.getDay()) % 7))
  const endStr = formatDate(end)
  const todayStr = formatDate(today)
  return rows.value.filter((row) => {
    const date = row.nextExecuteTime ? row.nextExecuteTime.slice(0, 10) : ''
    return !!date && date >= todayStr && date <= endStr
  }).length
})

const { rows, loading, finished, refreshing, error, errorText, loaded, load, refresh, reload, retry } =
  usePagedList<DmsPmPlan>({
    errorFallback: '保养计划加载失败，请稍后重试',
    fetch: (query) => {
      const params: Record<string, string> = { status: '0' }
      if (dueMode.value) params.endNextExecuteTime = formatDate(new Date())
      if (planName.value.trim()) params.planName = planName.value.trim()
      if (equipmentName.value.trim()) params.equipmentName = equipmentName.value.trim()
      return listPmPlans({ ...query, ...params })
    }
  })

function changeMode(value: boolean) {
  if (dueMode.value === value) return
  dueMode.value = value
  syncSearch()
  reload()
}

function applyFilter() {
  showFilter.value = false
  syncSearch()
  reload()
}

function resetFilter() {
  planName.value = ''
  equipmentName.value = ''
  syncSearch()
  reload()
}

async function generate(row: DmsPmPlan) {
  try {
    await showConfirmDialog({
      title: '生成保养工单',
      message: `根据计划「${row.planName}」生成 PM 维护工单？`
    })
  } catch {
    return
  }
  generatingId.value = row.planId
  try {
    await generatePmWorkOrder(row.planId)
    showToast('保养工单已生成')
    reload()
  } catch {
    // 请求层已统一提示
  } finally {
    generatingId.value = null
  }
}

onMounted(reload)
</script>

<style scoped lang="scss">
/* 模式 chips（对齐 dms-pm-v1：26px 方角 chip） */
.chips-dark .wms-chip {
  height: 26px;
  padding: 0 9px;
  font-size: var(--edop-font-sm);
  line-height: 26px;
  color: var(--edop-text-2);
  background: rgba(255, 255, 255, 0.05);
  border: 1px solid transparent;
  border-radius: var(--edop-radius-8);
}

/* kpi3 贴背景数字格（对齐 dms-pm-v1 的 .stat3：今日到期橙 / 已逾期红 / 本周到期白） */
.pm-kpi {
  display: flex;
  padding: 9px 0;
}

.pm-kpi-item {
  position: relative;
  display: flex;
  flex: 1;
  flex-direction: column;
  align-items: center;
  gap: 2px;
  padding: 0 2px;
}

.pm-kpi-item + .pm-kpi-item::before {
  content: '';
  position: absolute;
  top: 50%;
  left: 0;
  width: 1px;
  height: 26px;
  background: rgba(255, 255, 255, 0.1);
  transform: translateY(-50%);
}

.pm-kpi-num {
  font-size: var(--edop-font-2xl);
  font-weight: 600;
  line-height: 1.1;
  color: var(--edop-text-1);
  font-variant-numeric: tabular-nums;
}

.pm-kpi-num.t-warning {
  color: var(--edop-color-warning);
}

.pm-kpi-num.t-danger {
  color: var(--edop-color-danger);
}

.pm-kpi-label {
  font-size: var(--edop-font-sm);
  color: var(--edop-text-2);
  line-height: 1.2;
}

.chips-dark .wms-chip.active {
  color: #fff;
  background: var(--edop-color-primary-soft);
  border-color: var(--edop-color-primary-line);
}

/* 保养计划卡（surface-1 + 逾期左竖条） */
.pm {
  position: relative;
  display: flex;
  flex-direction: column;
  padding: 8px var(--edop-card-pad) 7px;
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-card);
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);
  overflow: hidden;
}

.pm.is-od {
  border-color: rgba(228, 131, 117, 0.24);
}

.pm::after {
  content: '';
  position: absolute;
  top: 0;
  bottom: 0;
  left: 0;
  width: 2.5px;
  background: transparent;
}

.pm.is-od::after {
  background: var(--edop-color-danger);
}

.pm-top {
  display: flex;
  align-items: center;
  gap: var(--edop-card-gap);
}

.pm-name {
  flex: 1;
  min-width: 0;
  overflow: hidden;
  font-size: var(--edop-font-md);
  font-weight: 500;
  line-height: 1.3;
  color: #fff;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.pm .wms-tag {
  height: 18px;
  padding: 0 5px;
  font-size: var(--edop-font-xs);
  line-height: 18px;
  border-radius: 5px;
}

.pm-eq {
  margin-top: 3px;
  overflow: hidden;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-2);
  line-height: 1.35;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.pm-eq .wms-mono {
  color: var(--edop-text-3);
}

.pm-meta {
  display: flex;
  align-items: center;
  gap: 4px;
  margin-top: 3px;
  font-size: var(--edop-font-xs);
  color: var(--edop-text-3);
}

.pm-meta .dot {
  flex: none;
  width: 2px;
  height: 2px;
  background: rgba(255, 255, 255, 0.26);
  border-radius: 50%;
}

.pm-foot {
  display: flex;
  align-items: center;
  gap: var(--edop-card-gap);
  margin-top: var(--edop-card-gap);
  padding-top: 7px;
  border-top: 1px solid var(--edop-dark-border-weak);
}

.pm-next {
  display: flex;
  flex: 1;
  min-width: 0;
  flex-direction: column;
  gap: 1px;
}

.pm-next-l {
  font-size: 10px;
  color: var(--edop-text-3);
}

.pm-next-v {
  overflow: hidden;
  font-size: var(--edop-font-sm);
  line-height: 1.3;
  color: #fff;
  white-space: nowrap;
  text-overflow: ellipsis;
  font-variant-numeric: tabular-nums;
}

.pm-next-v.w {
  color: var(--edop-color-warning);
}

.pm-next-v.d {
  color: #f3b8ad;
}

/* 生成按钮：对齐 dms-pm-v1 的 .pm-gen（28px 紧凑） */
.pm-gen {
  flex: none;
  height: 28px;
  padding: 0 10px;
  font-size: var(--edop-font-sm);
}
</style>
