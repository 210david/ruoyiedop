<template>
  <div class="wms-page edop-dark-page">
    <PageHeader
      title="维修工单"
      :subtitle="total ? `共 ${total} 张工单` : '报修、接单与完工'"
      fallback="/dms"
    >
      <template #extra>
        <button type="button" class="wms-create-btn" @click="router.push('/dms/workorder/create')">
          <van-icon name="plus" size="13" />
          报修
        </button>
        <button
          type="button"
          class="wms-filter-btn"
          :class="{ active: showFilter || !!orderType || !!priority || !!reporterName.trim() || !!assigneeName.trim() }"
          @click="showFilter = !showFilter"
        >
          <van-icon name="filter-o" size="14" />
          类型
        </button>
      </template>
    </PageHeader>

    <div class="wms-content">
      <div class="wms-search">
        <van-icon name="search" size="16" />
        <input
          v-model="orderNo"
          type="search"
          placeholder="搜索工单号"
          @keyup.enter="reload"
        />
        <button v-if="orderNo" type="button" class="wms-search-clear" @click="clearSearch">
          <van-icon name="clear" size="14" />
        </button>
      </div>

      <div v-if="showFilter" class="wms-filter-panel">
        <div class="filter-label">工单类型</div>
        <div class="wms-chips">
          <button
            v-for="item in typeOptions"
            :key="item.value"
            type="button"
            class="wms-chip"
            :class="{ active: orderType === item.value }"
            @click="changeType(item.value)"
          >
            {{ item.label }}
          </button>
        </div>
        <div class="filter-label">优先级</div>
        <div class="wms-chips">
          <button
            v-for="chip in priorityChips"
            :key="chip.value"
            type="button"
            class="wms-chip"
            :class="{ active: priority === chip.value }"
            @click="changePriority(chip.value)"
          >
            {{ chip.label }}
          </button>
        </div>
        <label class="wms-field">
          <span>报修人</span>
          <input v-model="reporterName" type="search" placeholder="报修人姓名" @keyup.enter="applyFilter" />
        </label>
        <label class="wms-field">
          <span>维修人</span>
          <input v-model="assigneeName" type="search" placeholder="维修人姓名" @keyup.enter="applyFilter" />
        </label>
        <div class="wms-filter-actions">
          <button type="button" class="wms-btn" @click="resetFilter">重置</button>
          <button type="button" class="wms-btn primary" @click="applyFilter">查询</button>
        </div>
      </div>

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
              :key="row.orderId"
              type="button"
              class="order-card"
              :class="{ 'is-sla': row.slaTimeoutStatus === '2' }"
              @click="openDetail(row)"
            >
              <span class="wms-card-head">
                <span class="wms-card-title wms-mono">{{ row.orderNo }}</span>
                <span
                  class="wms-tag"
                  :style="tagStyle(dictOf(workOrderStatusMap, row.orderStatus))"
                >
                  {{ dictOf(workOrderStatusMap, row.orderStatus).label }}
                </span>
              </span>
              <span class="order-tags">
                <span
                  class="wms-tag"
                  :style="tagStyle(dictOf(workOrderTypeMap, row.orderType))"
                >
                  {{ dictOf(workOrderTypeMap, row.orderType).label }}
                </span>
                <span class="wms-tag" :style="tagStyle(dictOf(priorityMap, row.priority))">
                  {{ dictOf(priorityMap, row.priority).label }}优先级
                </span>
                <span v-if="row.slaTimeoutStatus === '2'" class="wms-tag sla">
                  处理超时
                </span>
              </span>
              <span class="order-equipment">
                {{ row.equipmentName || '未关联设备' }}
                <template v-if="row.equipmentCode"> · {{ row.equipmentCode }}</template>
              </span>
              <span v-if="taskSummary(row)" class="order-tasks">
                <van-icon name="records" size="11" />
                <span class="order-tasks-text">{{ taskSummary(row) }}</span>
              </span>
              <span class="order-desc">{{ cleanFaultDescription(row.faultDescription) || '—' }}</span>
              <span class="wms-card-foot">
                <span>报修 {{ row.reporterName || '-' }}</span>
                <span>{{ row.assigneeName ? `维修 ${row.assigneeName}` : '未派工' }}</span>
              </span>
            </button>
          </div>
        </van-list>

        <AppState
          v-if="!rows.length && (loading || !loaded)"
          type="loading"
          text="加载维修工单"
        />
        <AppState
          v-else-if="!rows.length && error"
          type="error"
          :text="errorText"
          @retry="retry"
        />
        <AppState v-else-if="!rows.length && loaded" type="empty" text="暂无维修工单" />
      </van-pull-refresh>
    </div>
  </div>
</template>

<script setup lang="ts">
import { onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import PageHeader from '@/components/base/PageHeader.vue'
import AppState from '@/components/base/AppState.vue'
import { listWorkOrders, type DmsWorkOrder } from '@/api/dms'
import { usePagedList } from '@/composables/usePagedList'
import { tonePalette } from '@/utils/tone'
import type { Tone } from '@/mock/workbench'
import {
  dictOf,
  priorityMap,
  workOrderStatusMap,
  workOrderTypeMap
} from '../dict'
import {
  cleanFaultDescription,
  resolveTaskChecklist,
  taskChecklistSummary
} from '../taskChecklist'

const route = useRoute()
const router = useRouter()

const statusChips = [
  { label: '全部', value: '' },
  { label: '待派工', value: '0' },
  { label: '已派工', value: '1' },
  { label: '已接单', value: '2' },
  { label: '处理中', value: '3' },
  { label: '已完成', value: '4' },
  { label: '已验收', value: '5' },
  { label: '已撤销', value: '6' },
  { label: '驳回', value: '7' }
]

const typeOptions = [
  { label: '全部类型', value: '' },
  { label: '故障报修', value: '0' },
  { label: 'PM保养', value: '1' },
  { label: '点检整改', value: '2' },
  { label: '临时任务', value: '3' },
  { label: '改造安装', value: '4' }
]

const queryStatus = String(route.query.status || '')
const queryType = String(route.query.type || '')
const status = ref(statusChips.some((item) => item.value === queryStatus) ? queryStatus : '')
const orderType = ref(typeOptions.some((item) => item.value === queryType) ? queryType : '')
const orderNo = ref('')
const priority = ref('')
const reporterName = ref('')
const assigneeName = ref('')
const showFilter = ref(false)

const priorityChips = [
  { label: '全部', value: '' },
  ...Object.entries(priorityMap).map(([value, meta]) => ({ label: meta.label, value }))
]

const { rows, total, loading, finished, refreshing, error, errorText, loaded, load, refresh, reload, retry } =
  usePagedList<DmsWorkOrder>({
    errorFallback: '维修工单加载失败，请稍后重试',
    fetch: (query) => {
      const params: Record<string, string> = {}
      if (orderNo.value.trim()) params.orderNo = orderNo.value.trim()
      if (status.value) params.orderStatus = status.value
      if (orderType.value) params.orderType = orderType.value
      if (priority.value) params.priority = priority.value
      if (reporterName.value.trim()) params.reporterName = reporterName.value.trim()
      if (assigneeName.value.trim()) params.assigneeName = assigneeName.value.trim()
      return listWorkOrders({ ...query, ...params })
    }
  })

function tagStyle(meta: { tone: Tone }) {
  return { color: tonePalette[meta.tone].color, background: tonePalette[meta.tone].bg }
}

function taskSummary(row: DmsWorkOrder) {
  return taskChecklistSummary(resolveTaskChecklist(row))
}

function changeStatus(value: string) {
  if (status.value === value) return
  status.value = value
  reload()
}

function changeType(value: string) {
  if (orderType.value === value) return
  orderType.value = value
  reload()
}

function changePriority(value: string) {
  if (priority.value === value) return
  priority.value = value
  reload()
}

function applyFilter() {
  showFilter.value = false
  reload()
}

function resetFilter() {
  orderNo.value = ''
  status.value = ''
  orderType.value = ''
  priority.value = ''
  reporterName.value = ''
  assigneeName.value = ''
  reload()
}

function clearSearch() {
  orderNo.value = ''
  reload()
}

function openDetail(row: DmsWorkOrder) {
  router.push(`/dms/workorder/${row.orderId}`)
}

onMounted(reload)
</script>

<style scoped lang="scss">
.filter-label {
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

/* 工单卡（对齐 dms-workorder-v1：surface-1 + 超时左竖条） */
.order-card {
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

.order-card:active {
  background: var(--edop-surface-2);
}

.order-card.is-sla {
  border-color: rgba(245, 108, 108, 0.24);
}

.order-card::after {
  content: '';
  position: absolute;
  top: 0;
  bottom: 0;
  left: 0;
  width: 2.5px;
  background: transparent;
}

.order-card.is-sla::after {
  background: var(--edop-color-danger);
}

.order-card .wms-card-title {
  font-size: var(--edop-font-base);
  font-weight: 500;
  letter-spacing: 0.2px;
}

.order-card .wms-tag {
  height: 18px;
  padding: 0 5px;
  font-size: var(--edop-font-xs);
  line-height: 18px;
  border-radius: 5px;
}

.order-tags {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 4px;
  margin-top: 4px;
}

.order-tags .sla {
  color: #ffd7d7;
  background: rgba(245, 108, 108, 0.18);
}

.order-equipment {
  margin-top: 4px;
  overflow: hidden;
  font-size: var(--edop-font-sm);
  line-height: 1.35;
  color: var(--edop-text-2);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.order-desc {
  display: -webkit-box;
  margin-top: 1px;
  overflow: hidden;
  font-size: var(--edop-font-sm);
  line-height: 1.45;
  color: var(--edop-text-3);
  -webkit-line-clamp: 1;
  -webkit-box-orient: vertical;
}

.order-tasks {
  display: flex;
  align-items: center;
  gap: 4px;
  align-self: flex-start;
  margin-top: 5px;
  padding: 3px 6px;
  font-size: 10px;
  line-height: 1.4;
  color: #bfe0ff;
  background: rgba(64, 158, 255, 0.1);
  border-radius: 6px;
}

.order-tasks-text {
  flex: 1;
  min-width: 0;
  overflow: hidden;
  white-space: nowrap;
  text-overflow: ellipsis;
}
</style>
