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
                <span class="inv-qty">
                  {{ formatQty(row.qty) }}
                  <small v-if="row.unit">{{ unitLabel(row.unit) }}</small>
                </span>
              </div>
              <p class="wms-card-meta wms-mono">
                {{ row.materialCode }}
                <template v-if="row.specModel"> · {{ row.specModel }}</template>
              </p>
              <p class="inv-location">
                <van-icon name="location-o" size="12" />
                {{ locationText(row) }}
              </p>
              <div class="wms-card-foot">
                <span>{{ row.batchNo ? `批次 ${row.batchNo}` : '无批次' }}</span>
                <span>锁定 {{ formatQty(row.lockQty) }}</span>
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
import { computed, onMounted, reactive, ref } from 'vue'
import { useRoute } from 'vue-router'
import PageHeader from '@/components/base/PageHeader.vue'
import AppState from '@/components/base/AppState.vue'
import { listInventory, type WmsInventory } from '@/api/wms'
import { usePagedList } from '@/composables/usePagedList'
import { unitLabel } from '../dict'

const materialName = ref('')
const showFilter = ref(false)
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
  const params: Record<string, string> = {}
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

function locationText(row: WmsInventory) {
  const parts = [row.warehouseName, row.areaName, row.locationName].filter(Boolean)
  return parts.length ? parts.join(' / ') : '未分配库位'
}

function applySearch() {
  reload()
}

function clearSearch() {
  materialName.value = ''
  reload()
}

function applyFilter() {
  showFilter.value = false
  reload()
}

function resetFilter() {
  filters.materialCode = ''
  filters.specModel = ''
  filters.locationKeyword = ''
  filters.batchNo = ''
  materialName.value = ''
  reload()
}

onMounted(reload)
</script>

<style scoped lang="scss">
.inv-card {
  padding: var(--edop-card-pad) var(--edop-page-x);
}

.inv-qty {
  flex: none;
  font-size: 16px;
  font-weight: 600;
  color: var(--edop-color-primary-light-3);
  font-variant-numeric: tabular-nums;
}

.inv-qty small {
  margin-left: 2px;
  font-size: 10px;
  font-weight: 400;
  color: var(--edop-text-on-dark-3);
}

.inv-location {
  display: flex;
  align-items: center;
  gap: 4px;
  margin: 8px 0 0;
  overflow: hidden;
  font-size: 11px;
  color: var(--edop-text-on-dark-2);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.inv-location .van-icon {
  flex: none;
  color: var(--edop-color-primary-light-3);
}
</style>
