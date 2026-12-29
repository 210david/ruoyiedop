<template>
  <div class="wms-page edop-dark-page">
    <PageHeader
      title="库存查询"
      :subtitle="total ? `共 ${total} 条库存记录` : '按物料与库位检索库存'"
      fallback="/wms"
    >
      <template #extra>
        <button
          type="button"
          class="wms-filter-btn"
          :class="{ active: showFilter || activeFilterCount > 0 }"
          @click="showFilter = !showFilter"
        >
          <van-icon name="filter-o" size="14" />
          筛选<template v-if="activeFilterCount">·{{ activeFilterCount }}</template>
        </button>
      </template>
    </PageHeader>

    <div class="wms-content">
      <div class="wms-search">
        <van-icon name="search" size="16" />
        <input
          v-model="materialName"
          type="search"
          placeholder="搜索物料名称"
          @keyup.enter="applySearch"
          @search="applySearch"
        />
        <button
          v-if="materialName"
          type="button"
          class="wms-search-clear"
          @click="clearSearch"
        >
          <van-icon name="clear" size="14" />
        </button>
      </div>

      <!-- 仓库 chips：与搜索、筛选弹层叠加过滤（对齐 wms-stock-query-v1） -->
      <div class="wms-chips inv-wh-chips">
        <button
          type="button"
          class="wms-chip"
          :class="{ active: warehouseId === '' }"
          @click="changeWarehouse('')"
        >
          全部
        </button>
        <button
          v-for="wh in warehouses"
          :key="wh.warehouseId"
          type="button"
          class="wms-chip"
          :class="{ active: warehouseId === wh.warehouseId }"
          @click="changeWarehouse(wh.warehouseId)"
        >
          {{ wh.warehouseName }}
        </button>
      </div>

      <div v-if="showFilter" class="wms-filter-panel">
        <label class="wms-field">
          <span>物料编码</span>
          <input v-model="filters.materialCode" type="search" placeholder="如 MAT20250005" />
        </label>
        <label class="wms-field">
          <span>规格型号</span>
          <input v-model="filters.specModel" type="search" placeholder="规格型号关键字" />
        </label>
        <label class="wms-field">
          <span>仓库库位</span>
          <input v-model="filters.locationKeyword" type="search" placeholder="仓库 / 库区 / 库位" />
        </label>
        <label class="wms-field">
          <span>批次号</span>
          <input v-model="filters.batchNo" type="search" placeholder="批次号关键字" />
        </label>
        <div class="wms-filter-actions">
          <button type="button" class="wms-btn" @click="resetFilter">重置</button>
          <button type="button" class="wms-btn primary" @click="applyFilter">查询</button>
        </div>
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
            <div v-for="row in rows" :key="row.inventoryId" class="inv-card edop-panel">
              <div class="wms-card-head">
                <span class="wms-card-title">{{ row.materialName }}</span>
                <span class="inv-st" :class="`is-${invStatus(row).kind}`">{{ invStatus(row).label }}</span>
              </div>
              <div class="inv-mid">
                <span class="inv-code wms-mono">{{ row.materialCode }}</span>
                <span class="inv-party">
                  在库 {{ formatQty(row.qty) }}{{ unitLabel(row.unit) }} · 锁定
                  {{ formatQty(row.lockQty) }}
                </span>
              </div>
              <div class="inv-foot">
                <van-icon name="location-o" />
                <span class="inv-wh">{{ row.warehouseName || '未分配库位' }}</span>
                <template v-if="row.areaName || row.locationName">
                  <span class="inv-dot"></span>
                  <span class="inv-loc">{{ [row.areaName, row.locationName].filter(Boolean).join('-') }}</span>
                </template>
                <template v-if="row.batchNo">
                  <span class="inv-dot"></span>
                  <span class="inv-batch wms-mono">{{ row.batchNo }}</span>
                </template>
                <span class="inv-avail">
                  可用<b>{{ formatQty(availableQty(row)) }}</b>{{ unitLabel(row.unit) }}
                </span>
              </div>
            </div>
          </div>
        </van-list>

        <AppState
          v-if="!rows.length && (loading || !loaded)"
          type="loading"
          text="加载库存"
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
          text="未找到匹配的库存"
        />
      </van-pull-refresh>
    </div>
  </div>
</template>

<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, reactive, ref, watch } from 'vue'
import { useRoute } from 'vue-router'
import PageHeader from '@/components/base/PageHeader.vue'
import AppState from '@/components/base/AppState.vue'
import {
  listInventory,
  listWarehouseOptions,
  type WmsInventory,
  type WmsWarehouseInfo
} from '@/api/wms'
import { usePagedList } from '@/composables/usePagedList'
import { unitLabel } from '../dict'

const materialName = ref('')
const showFilter = ref(false)
const warehouseId = ref<number | ''>('')
const warehouses = ref<WmsWarehouseInfo[]>([])

async function loadWarehouses() {
  try {
    const res = await listWarehouseOptions({ pageNum: 1, pageSize: 200 })
    warehouses.value = (res.rows || []).filter((item) => !!item.warehouseId)
  } catch {
    warehouses.value = []
  }
}

function changeWarehouse(id: number | '') {
  if (warehouseId.value === id) return
  warehouseId.value = id
  window.clearTimeout(searchTimer)
  lastKeyword = materialName.value.trim()
  reload()
}

const filters = reactive({
  materialCode: '',
  specModel: '',
  locationKeyword: '',
  batchNo: ''
})

// 从库存预警下钻：按物料编码带入筛选
const route = useRoute()
const queryMaterialCode = String(route.query.materialCode || '')
if (queryMaterialCode) {
  filters.materialCode = queryMaterialCode
  showFilter.value = true
}

const activeFilterCount = computed(
  () =>
    [filters.materialCode, filters.specModel, filters.locationKeyword, filters.batchNo].filter(
      (item) => item.trim()
    ).length
)

function queryParams() {
  const params: Record<string, string | number> = {}
  if (warehouseId.value !== '') params.warehouseId = warehouseId.value
  if (materialName.value.trim()) params.materialName = materialName.value.trim()
  if (filters.materialCode.trim()) params.materialCode = filters.materialCode.trim()
  if (filters.specModel.trim()) params.specModel = filters.specModel.trim()
  if (filters.locationKeyword.trim()) params.locationKeyword = filters.locationKeyword.trim()
  if (filters.batchNo.trim()) params.batchNo = filters.batchNo.trim()
  return params
}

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
} = usePagedList<WmsInventory>({
  errorFallback: '库存加载失败，请稍后重试',
  fetch: (query) => listInventory({ ...query, ...queryParams() })
})

function formatQty(value?: number | string) {
  const num = Number(value)
  if (!Number.isFinite(num)) return '0'
  return num.toLocaleString('zh-CN', { maximumFractionDigits: 2 })
}

// 以下均为展示层推导：库存状态标签与可用量，不影响接口与业务逻辑
function availableQty(row: WmsInventory) {
  const qty = Number(row.qty) || 0
  const lock = Number(row.lockQty) || 0
  return Math.max(qty - lock, 0)
}

function invStatus(row: WmsInventory) {
  const qty = Number(row.qty) || 0
  if (qty < 0) return { kind: 'danger', label: '负库存' }
  return { kind: 'success', label: '正常' }
}

/** 输入物料名称自动搜索（防抖 300ms），并记录已应用的关键词避免重复请求 */
let searchTimer: number | undefined
let lastKeyword = ''

function runSearch() {
  window.clearTimeout(searchTimer)
  const keyword = materialName.value.trim()
  if (keyword === lastKeyword) return
  lastKeyword = keyword
  reload()
}

watch(materialName, () => {
  window.clearTimeout(searchTimer)
  searchTimer = window.setTimeout(runSearch, 300)
})

function applySearch() {
  runSearch()
}

function clearSearch() {
  materialName.value = ''
  runSearch()
}

function applyFilter() {
  showFilter.value = false
  window.clearTimeout(searchTimer)
  lastKeyword = materialName.value.trim()
  reload()
}

function resetFilter() {
  filters.materialCode = ''
  filters.specModel = ''
  filters.locationKeyword = ''
  filters.batchNo = ''
  materialName.value = ''
  warehouseId.value = ''
  window.clearTimeout(searchTimer)
  lastKeyword = ''
  reload()
}

onMounted(() => {
  void loadWarehouses()
  reload()
})
onBeforeUnmount(() => window.clearTimeout(searchTimer))
</script>

<style scoped lang="scss">
/* 仓库 chips 行（对齐 wms-stock-query-v1：横向滑动） */
.inv-wh-chips {
  display: flex;
  flex-wrap: nowrap;
  gap: 6px;
  margin: 0;
  padding: 8px var(--edop-page-x) 2px;
  overflow-x: auto;
  scrollbar-width: none;
}

.inv-wh-chips::-webkit-scrollbar {
  display: none;
}

.inv-wh-chips .wms-chip {
  flex: none;
  white-space: nowrap;
}

.inv-card {
  padding: 10px 10px 9px;
}

/* 状态标签：曜石语义色，底 14%、高 18px、11px、5px 圆角 */
.inv-st {
  display: inline-flex;
  flex: none;
  align-items: center;
  height: 18px;
  padding: 0 6px;
  font-size: 11px;
  font-weight: 600;
  line-height: 1;
  white-space: nowrap;
  border-radius: 5px;
}

.inv-st.is-success {
  color: #5dbb8a;
  background: rgba(93, 187, 138, 0.14);
}

.inv-st.is-danger {
  color: #e48375;
  background: rgba(228, 131, 117, 0.14);
}

.inv-mid {
  display: flex;
  align-items: center;
  gap: 6px;
  min-width: 0;
  margin-top: 2px;
}

.inv-code {
  display: inline-flex;
  flex: none;
  align-items: center;
  height: 18px;
  padding: 0 6px;
  font-size: 11px;
  font-weight: 500;
  line-height: 1;
  color: var(--edop-color-primary-lift);
  background: var(--edop-color-primary-soft);
  border-radius: 5px;
}

.inv-party {
  min-width: 0;
  overflow: hidden;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-2);
  line-height: 1.3;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.inv-foot {
  display: flex;
  align-items: center;
  gap: 5px;
  margin-top: 7px;
  padding-top: 7px;
  overflow: hidden;
  font-size: 11px;
  color: var(--edop-text-3);
  border-top: 1px solid var(--edop-dark-border-weak);
}

.inv-foot > .van-icon {
  flex: none;
  font-size: 12px;
  opacity: 0.75;
}

.inv-wh,
.inv-loc,
.inv-batch {
  flex: none;
  overflow: hidden;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.inv-dot {
  flex: none;
  width: 2px;
  height: 2px;
  background: currentcolor;
  border-radius: 50%;
  opacity: 0.7;
}

.inv-avail {
  flex: none;
  margin-left: auto;
  white-space: nowrap;
}

.inv-avail b {
  margin: 0 1px;
  font-size: 13px;
  font-weight: 600;
  color: var(--edop-text-1);
  font-variant-numeric: tabular-nums;
}
</style>
