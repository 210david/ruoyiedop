<template>
  <div class="wms-page edop-dark-page">
    <PageHeader
      title="入库单"
      :subtitle="total ? `共 ${total} 张入库单` : '收货与上架进度'"
      fallback="/wms"
    >
      <template #extra>
        <button type="button" class="wms-create-btn" @click="router.push('/wms/inbound/create')">
          <van-icon name="plus" size="13" />
          新建
        </button>
        <button
          type="button"
          class="wms-filter-btn"
          :class="{ active: showFilter || !!supplierName.trim() || !!orderType || !!filterWarehouse }"
          @click="toggleFilter"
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
          v-model="orderNo"
          type="search"
          placeholder="搜索入库单号"
          @keyup.enter="applySearch"
          @search="applySearch"
        />
        <button v-if="orderNo" type="button" class="wms-search-clear" @click="clearSearch">
          <van-icon name="clear" size="14" />
        </button>
      </div>

      <div v-if="showFilter" class="wms-filter-panel">
        <label class="wms-field">
          <span>供应商</span>
          <input v-model="supplierName" type="search" placeholder="供应商名称" @keyup.enter="applyFilter" />
        </label>
        <div class="filter-label">入库类型</div>
        <div class="wms-chips">
          <button
            v-for="chip in typeChips"
            :key="chip.value"
            type="button"
            class="wms-chip"
            :class="{ active: orderType === chip.value }"
            @click="changeOrderType(chip.value)"
          >
            {{ chip.label }}
          </button>
        </div>
        <button type="button" class="wms-field" @click="warehouseOpen = true">
          <span>目标仓库</span>
          <span class="wms-field-value" :class="{ placeholder: !filterWarehouse }">
            {{ filterWarehouse?.warehouseName || '全部仓库' }}
          </span>
          <van-icon name="arrow" size="12" />
        </button>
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
              class="order-card edop-panel"
              @click="openDetail(row)"
            >
              <span class="wms-card-head">
                <span class="wms-card-title wms-mono">{{ row.orderNo }}</span>
                <span class="wms-tag" :style="tagStyle(statusMeta(row.status))">
                  {{ statusMeta(row.status).label }}
                </span>
              </span>
              <span class="order-body">
                <span class="wms-tag type-tag" :style="tagStyle(typeMeta(row.orderType))">
                  {{ typeMeta(row.orderType).label }}
                </span>
                <span class="order-supplier">{{ row.supplierName || '未指定供应商' }}</span>
              </span>
              <span class="wms-card-foot">
                <span class="order-warehouse">
                  <van-icon name="logistics" size="12" />
                  {{ row.warehouseName || '未指定仓库' }}
                </span>
                <span class="order-side">
                  <span>{{ row.inboundDate || '-' }}</span>
                  <span class="wms-qty">{{ formatQty(row.totalQty) }} <small>总量</small></span>
                </span>
              </span>
            </button>
          </div>
        </van-list>

        <AppState
          v-if="!rows.length && (loading || !loaded)"
          type="loading"
          text="加载入库单"
        />
        <AppState
          v-else-if="!rows.length && error"
          type="error"
          :text="errorText"
          @retry="retry"
        />
        <AppState v-else-if="!rows.length && loaded" type="empty" text="暂无入库单" />
      </van-pull-refresh>
    </div>

    <OptionSheet
      v-model="warehouseOpen"
      title="选择目标仓库"
      :options="warehouseOptions"
      :loading="warehouseLoading"
      :selected-id="filterWarehouse?.warehouseId"
      @select="onWarehouseSelect"
    />
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import PageHeader from '@/components/base/PageHeader.vue'
import AppState from '@/components/base/AppState.vue'
import OptionSheet from '../components/OptionSheet.vue'
import {
  listInbound,
  listWarehouseOptions,
  type WmsInboundOrder,
  type WmsWarehouseInfo
} from '@/api/wms'
import { dictOf, inboundStatusMap, inboundTypeMap, type DictMeta, type SheetOption } from '../dict'
import { usePagedList } from '@/composables/usePagedList'
import { useKeywordSearch } from '@/composables/useKeywordSearch'
import { tonePalette } from '@/utils/tone'

const router = useRouter()
const route = useRoute()

const { keyword: orderNo, search, sync: syncSearch, clear: clearSearch } = useKeywordSearch({
  onSearch: () => reload()
})

function applySearch() {
  search()
}

const supplierName = ref('')
const showFilter = ref(false)
const orderType = ref('')
const filterWarehouse = ref<WmsWarehouseInfo | null>(null)
const warehouses = ref<WmsWarehouseInfo[]>([])
const warehouseLoading = ref(false)
const warehouseOpen = ref(false)

const typeChips = [
  { label: '全部', value: '' },
  ...Object.entries(inboundTypeMap).map(([value, meta]) => ({ label: meta.label, value }))
]

const warehouseOptions = computed<SheetOption[]>(() =>
  warehouses.value.map((item) => ({
    id: item.warehouseId,
    title: item.warehouseName || '-',
    subtitle: item.warehouseCode || ''
  }))
)

const statusChips = [
  { label: '全部', value: '' },
  { label: '草稿', value: '0' },
  { label: '待收货', value: '1' },
  { label: '待上架', value: '2' },
  { label: '已完成', value: '3' },
  { label: '已作废', value: '4' }
]

// 首页待办下钻：按 URL 中的状态初始化筛选
const queryStatus = String(route.query.status || '')
const status = ref(
  statusChips.some((item) => item.value === queryStatus) ? queryStatus : ''
)

const {
  rows,
  total,
  loading,
  finished,
  refreshing,
  error,
  errorText,
  loaded,
  load,
  refresh,
  reload,
  retry
} = usePagedList<WmsInboundOrder>({
  errorFallback: '入库单加载失败，请稍后重试',
  fetch: (query) => {
    const params: Record<string, string> = {}
    if (orderNo.value.trim()) params.orderNo = orderNo.value.trim()
    if (supplierName.value.trim()) params.supplierName = supplierName.value.trim()
    if (status.value) params.status = status.value
    return listInbound({
      ...query,
      ...params,
      ...(orderType.value ? { orderType: orderType.value } : {}),
      ...(filterWarehouse.value ? { warehouseId: filterWarehouse.value.warehouseId } : {})
    })
  }
})

function statusMeta(code: string) {
  return dictOf(inboundStatusMap, code)
}

function typeMeta(code: string) {
  return dictOf(inboundTypeMap, code)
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

function changeStatus(value: string) {
  if (status.value === value) return
  status.value = value
  syncSearch()
  reload()
}

function changeOrderType(value: string) {
  if (orderType.value === value) return
  orderType.value = value
  syncSearch()
  reload()
}

async function loadWarehouses() {
  warehouseLoading.value = true
  try {
    const res = await listWarehouseOptions({ pageNum: 1, pageSize: 999, status: '0' })
    warehouses.value = (res.rows || []).filter((item) => !!item.warehouseId)
  } catch {
    warehouses.value = []
  } finally {
    warehouseLoading.value = false
  }
}

function toggleFilter() {
  showFilter.value = !showFilter.value
  if (showFilter.value && !warehouses.value.length) void loadWarehouses()
}

function onWarehouseSelect(option: SheetOption) {
  filterWarehouse.value =
    warehouses.value.find((item) => item.warehouseId === Number(option.id)) || null
  syncSearch()
  reload()
}

function applyFilter() {
  showFilter.value = false
  syncSearch()
  reload()
}

function resetFilter() {
  supplierName.value = ''
  orderNo.value = ''
  status.value = ''
  orderType.value = ''
  filterWarehouse.value = null
  syncSearch()
  reload()
}

function openDetail(row: WmsInboundOrder) {
  router.push(`/wms/inbound/${row.orderId}`)
}

onMounted(reload)
</script>

<style scoped lang="scss">
.filter-label {
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

.wms-field-value {
  flex: 1;
  min-width: 0;
  overflow: hidden;
  font-size: var(--edop-font-size-12);
  color: var(--edop-text-on-dark);
  text-align: right;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.wms-field-value.placeholder {
  color: var(--edop-text-on-dark-4);
}

.order-card {
  display: flex;
  flex-direction: column;
  width: 100%;
  padding: var(--edop-card-pad) var(--edop-page-x);
  font-family: inherit;
  text-align: left;
  transition: transform var(--edop-duration-150) var(--edop-ease-standard);
}

.order-card:active {
  transform: scale(0.985);
}

.order-body {
  display: flex;
  align-items: flex-start;
  gap: var(--edop-card-gap);
  margin-top: 8px;
  min-width: 0;
}

.type-tag {
  flex: none;
  margin-top: 1px;
}

.order-supplier {
  flex: 1;
  min-width: 0;
  font-size: 11px;
  line-height: 1.45;
  color: var(--edop-text-on-dark-2);
  white-space: normal;
  word-break: break-word;
  overflow-wrap: anywhere;
}

.order-warehouse {
  display: inline-flex;
  flex: 1;
  align-items: center;
  gap: 4px;
  min-width: 0;
  overflow: hidden;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.order-side {
  display: inline-flex;
  flex: none;
  align-items: center;
  gap: var(--edop-card-gap);
  white-space: nowrap;
}

.order-warehouse .van-icon {
  flex: none;
  color: var(--edop-color-primary-light-3);
}

.wms-qty small {
  margin-left: 2px;
  font-size: 10px;
  font-weight: 400;
  color: var(--edop-text-on-dark-3);
}
</style>
