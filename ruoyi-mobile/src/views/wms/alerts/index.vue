<template>
  <div class="wms-page edop-dark-page">
    <PageHeader
      title="库存预警"
      :subtitle="total ? `共 ${total} 条预警` : '低库存、效期与异常库存'"
      fallback="/wms"
    >
      <template #extra>
        <button
          type="button"
          class="wms-filter-btn"
          :class="{ active: showFilter || !!filterWarehouse }"
          @click="toggleFilter"
        >
          <van-icon name="filter-o" size="14" />
          筛选
        </button>
      </template>
    </PageHeader>

    <div class="wms-content">
      <div v-if="showFilter" class="wms-filter-panel">
        <button type="button" class="wms-field" @click="warehouseOpen = true">
          <span>仓库</span>
          <span class="wms-field-value" :class="{ placeholder: !filterWarehouse }">
            {{ filterWarehouse?.warehouseName || '全部仓库' }}
          </span>
          <van-icon name="arrow" size="12" />
        </button>
      </div>

      <div class="wms-chips">
        <button
          v-for="option in alertTypeOptions"
          :key="option.value"
          type="button"
          class="wms-chip"
          :class="{ active: type === option.value }"
          @click="changeType(option.value)"
        >
          {{ option.label }}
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
              v-for="(row, index) in rows"
              :key="`${row.alertType}-${row.materialId}-${row.warehouseId || 0}-${row.expiryDate || ''}-${index}`"
              type="button"
              class="alert-card edop-panel"
              @click="openInventory(row)"
            >
              <span class="wms-card-head">
                <span class="wms-card-title">{{ row.materialName || '-' }}</span>
                <span class="wms-tag" :style="tagStyle(alertMeta(row.alertType))">
                  {{ alertMeta(row.alertType).label }}
                </span>
              </span>
              <span class="alert-code wms-mono">
                {{ row.materialCode || '-' }}
                <template v-if="row.specModel"> · {{ row.specModel }}</template>
              </span>
              <span class="alert-metrics">
                <span v-for="metric in metrics(row)" :key="metric.label" class="alert-metric">
                  <span>{{ metric.label }}</span>
                  <b>{{ metric.value }}</b>
                </span>
              </span>
              <span class="alert-foot">
                <span class="alert-location">
                  {{ row.warehouseName || '全部仓库' }}
                  <template v-if="row.batchNo"> · {{ row.batchNo }}</template>
                </span>
                <span class="alert-link">
                  查看库存
                  <van-icon name="arrow" size="10" />
                </span>
              </span>
            </button>
          </div>
        </van-list>

        <AppState
          v-if="!rows.length && (loading || !loaded)"
          type="loading"
          text="加载预警明细"
        />
        <AppState
          v-else-if="!rows.length && error"
          type="error"
          :text="errorText"
          @retry="retry"
        />
        <AppState v-else-if="!rows.length && loaded" type="empty" text="暂无预警" />
      </van-pull-refresh>
    </div>

    <OptionSheet
      v-model="warehouseOpen"
      title="筛选仓库"
      :options="warehouseOptions"
      :loading="warehouseLoading"
      :selected-id="filterWarehouse?.warehouseId"
      @select="onWarehouseSelect"
    />
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import PageHeader from '@/components/base/PageHeader.vue'
import AppState from '@/components/base/AppState.vue'
import OptionSheet from '../components/OptionSheet.vue'
import {
  listStockAlerts,
  listWarehouseOptions,
  type WmsStockAlert,
  type WmsWarehouseInfo
} from '@/api/wms'
import {
  alertTypeMap,
  alertTypeOptions,
  dictOf,
  unitLabel,
  type DictMeta,
  type SheetOption
} from '../dict'
import { usePagedList } from '@/composables/usePagedList'
import { tonePalette } from '@/utils/tone'

const route = useRoute()
const router = useRouter()

const allowedTypes = alertTypeOptions.map((item) => item.value)
const queryType = String(route.query.type || '')
const type = ref(allowedTypes.includes(queryType) ? queryType : '')

const showFilter = ref(false)
const filterWarehouse = ref<WmsWarehouseInfo | null>(null)
const warehouses = ref<WmsWarehouseInfo[]>([])
const warehouseLoading = ref(false)
const warehouseOpen = ref(false)

const warehouseOptions = computed<SheetOption[]>(() =>
  warehouses.value.map((item) => ({
    id: item.warehouseId,
    title: item.warehouseName || '-',
    subtitle: item.warehouseCode || ''
  }))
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
} = usePagedList<WmsStockAlert>({
  errorFallback: '预警明细加载失败，请稍后重试',
  fetch: (query) => {
    const params: Record<string, string> = {}
    if (type.value) params.alertType = type.value
    return listStockAlerts({
      ...query,
      ...params,
      ...(filterWarehouse.value ? { warehouseId: filterWarehouse.value.warehouseId } : {})
    })
  }
})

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
  reload()
}

function alertMeta(code: string) {
  return dictOf(alertTypeMap, code)
}

function tagStyle(meta: DictMeta) {
  return { color: tonePalette[meta.tone].color, background: tonePalette[meta.tone].bg }
}

function formatQty(value?: number | string) {
  const num = Number(value)
  if (!Number.isFinite(num)) return '0'
  return num.toLocaleString('zh-CN', { maximumFractionDigits: 2 })
}

function formatQtyUnit(value: number | string | undefined, unit?: string) {
  const label = unitLabel(unit)
  return `${formatQty(value)}${label ? ` ${label}` : ''}`
}

function expiryText(days?: number) {
  if (days == null) return '-'
  return days < 0 ? `已过期 ${Math.abs(days)} 天` : `剩 ${days} 天`
}

function metrics(row: WmsStockAlert) {
  if (row.alertType === 'low_stock') {
    const gap = Number(row.safetyStockMin) - Number(row.qty)
    return [
      { label: '库存数量', value: formatQtyUnit(row.qty, row.unit) },
      { label: '安全下限', value: formatQtyUnit(row.safetyStockMin, row.unit) },
      { label: '缺口', value: formatQtyUnit(gap, row.unit) }
    ]
  }
  if (row.alertType === 'overstock') {
    const over = Number(row.qty) - Number(row.safetyStockMax)
    return [
      { label: '库存数量', value: formatQtyUnit(row.qty, row.unit) },
      { label: '安全上限', value: formatQtyUnit(row.safetyStockMax, row.unit) },
      { label: '超出', value: formatQtyUnit(over, row.unit) }
    ]
  }
  if (row.alertType === 'near_expiry' || row.alertType === 'expired') {
    return [
      { label: '批次数量', value: formatQtyUnit(row.qty, row.unit) },
      { label: '有效期', value: row.expiryDate || '-' },
      { label: '距过期', value: expiryText(row.daysUntilExpiry) }
    ]
  }
  return [
    { label: '库存数量', value: formatQtyUnit(row.qty, row.unit) },
    { label: '仓库', value: row.warehouseName || '全部仓库' },
    { label: '批次', value: row.batchNo || '-' }
  ]
}

function changeType(value: string) {
  if (type.value === value) return
  type.value = value
  router.replace({ path: '/wms/alerts', query: value ? { type: value } : {} })
  reload()
}

function openInventory(row: WmsStockAlert) {
  if (!row.materialCode) return
  router.push(`/wms/inventory?materialCode=${encodeURIComponent(row.materialCode)}`)
}

// 从首页预警卡片带着 type 进入时，同步筛选并重新查询
watch(
  () => route.query.type,
  (value) => {
    const next = String(value || '')
    const normalized = allowedTypes.includes(next) ? next : ''
    if (normalized === type.value) return
    type.value = normalized
    reload()
  }
)

onMounted(reload)
</script>

<style scoped lang="scss">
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

.alert-card {
  display: flex;
  flex-direction: column;
  width: 100%;
  padding: var(--edop-card-pad) var(--edop-page-x);
  font-family: inherit;
  text-align: left;
  transition: transform var(--edop-duration-150) var(--edop-ease-standard);
}

.alert-card:active {
  transform: scale(0.985);
}

.alert-code {
  margin-top: 4px;
  overflow: hidden;
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.alert-metrics {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: var(--edop-card-gap);
  margin-top: 10px;
  padding: 8px 0;
  border-top: 1px solid var(--edop-dark-border-weak);
  border-bottom: 1px solid var(--edop-dark-border-weak);
}

.alert-metric {
  display: flex;
  flex-direction: column;
  gap: 2px;
  min-width: 0;
}

.alert-metric > span {
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

.alert-metric b {
  overflow: hidden;
  font-size: var(--edop-font-size-12);
  font-weight: 600;
  color: var(--edop-text-on-dark);
  white-space: nowrap;
  text-overflow: ellipsis;
  font-variant-numeric: tabular-nums;
}

.alert-foot {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: var(--edop-card-gap);
  margin-top: 8px;
}

.alert-location {
  flex: 1;
  min-width: 0;
  overflow: hidden;
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.alert-link {
  display: inline-flex;
  flex: none;
  align-items: center;
  gap: 2px;
  font-size: 10px;
  color: var(--edop-color-primary-light-3);
}
</style>
