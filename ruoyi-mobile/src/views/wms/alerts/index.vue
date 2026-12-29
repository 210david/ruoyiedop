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
          :class="{ active: showFilter || hasActiveFilter }"
          @click="toggleFilter"
        >
          <van-icon name="filter-o" size="14" />
          筛选
        </button>
      </template>
    </PageHeader>

    <div class="wms-content">
      <!-- 筛选面板：与库存查询统一为「字段行 + 重置/查询」样式 -->
      <div v-if="showFilter" class="wms-filter-panel">
        <label class="wms-field">
          <span>物料编码</span>
          <input v-model="filterForm.materialCode" type="search" placeholder="物料编码关键字" />
        </label>
        <label class="wms-field">
          <span>物料名称</span>
          <input v-model="filterForm.materialName" type="search" placeholder="物料名称关键字" />
        </label>
        <button type="button" class="wms-field" @click="warehouseOpen = true">
          <span>仓库</span>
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
          v-for="option in alertTypeOptions"
          :key="option.value"
          type="button"
          class="wms-chip"
          :class="{ active: type === option.value }"
          @click="changeType(option.value)"
        >
          {{ option.label }}
          <span class="chip-count">{{ chipCount(option.value) }}</span>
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
                <span
                  v-for="metric in metrics(row)"
                  :key="metric.label"
                  class="alert-metric"
                  :class="metric.tone ? `is-${metric.tone}` : ''"
                >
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
import { computed, onMounted, reactive, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import PageHeader from '@/components/base/PageHeader.vue'
import AppState from '@/components/base/AppState.vue'
import OptionSheet from '../components/OptionSheet.vue'
import {
  getStockAlertSummary,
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

const route = useRoute()
const router = useRouter()

const allowedTypes = alertTypeOptions.map((item) => item.value)
const queryType = String(route.query.type || '')
const type = ref(allowedTypes.includes(queryType) ? queryType : '')

const showFilter = ref(false)
// 筛选草稿（点击「查询」后生效）与已应用条件
const filterForm = reactive({
  materialCode: '',
  materialName: ''
})
const filterWarehouse = ref<WmsWarehouseInfo | null>(null)
const appliedFilter = reactive({
  materialCode: '',
  materialName: '',
  warehouseId: undefined as number | undefined
})
const hasActiveFilter = computed(
  () => !!(appliedFilter.materialCode || appliedFilter.materialName || appliedFilter.warehouseId)
)
const warehouses = ref<WmsWarehouseInfo[]>([])
const warehouseLoading = ref(false)
const warehouseOpen = ref(false)

// 分类计数（对齐 wms-alert-v1：chips 带计数，与首页口径一致）
const alertSummary = ref<Record<string, number>>({})
const summaryTotal = computed(() =>
  Object.values(alertSummary.value).reduce((sum, count) => sum + count, 0)
)

async function loadAlertSummary() {
  try {
    const res = await getStockAlertSummary({ suppressError: true })
    const map: Record<string, number> = {}
    ;(res.data || []).forEach((item) => {
      map[item.alertType] = Number(item.count) || 0
    })
    alertSummary.value = map
  } catch {
    alertSummary.value = {}
  }
}

function chipCount(value: string) {
  if (!value) return summaryTotal.value
  return alertSummary.value[value] || 0
}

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
    if (appliedFilter.materialCode) params.materialCode = appliedFilter.materialCode
    if (appliedFilter.materialName) params.materialName = appliedFilter.materialName
    return listStockAlerts({
      ...query,
      ...params,
      ...(appliedFilter.warehouseId ? { warehouseId: appliedFilter.warehouseId } : {})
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
}

function applyFilter() {
  appliedFilter.materialCode = filterForm.materialCode.trim()
  appliedFilter.materialName = filterForm.materialName.trim()
  appliedFilter.warehouseId = filterWarehouse.value?.warehouseId
  showFilter.value = false
  reload()
}

function resetFilter() {
  filterForm.materialCode = ''
  filterForm.materialName = ''
  filterWarehouse.value = null
  appliedFilter.materialCode = ''
  appliedFilter.materialName = ''
  appliedFilter.warehouseId = undefined
  reload()
}

function alertMeta(code: string) {
  return dictOf(alertTypeMap, code)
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
  const hit = obsidianTagPalette[meta.tone] || obsidianTagPalette.neutral
  return { color: hit.color, background: hit.background }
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

function metrics(row: WmsStockAlert): Array<{ label: string; value: string; tone?: string }> {
  if (row.alertType === 'low_stock') {
    const gap = Number(row.safetyStockMin) - Number(row.qty)
    return [
      { label: '库存数量', value: formatQtyUnit(row.qty, row.unit) },
      { label: '安全下限', value: formatQtyUnit(row.safetyStockMin, row.unit) },
      { label: '缺口', value: formatQtyUnit(gap, row.unit), tone: 'danger' }
    ]
  }
  if (row.alertType === 'overstock') {
    const over = Number(row.qty) - Number(row.safetyStockMax)
    return [
      { label: '库存数量', value: formatQtyUnit(row.qty, row.unit) },
      { label: '安全上限', value: formatQtyUnit(row.safetyStockMax, row.unit) },
      { label: '超出', value: formatQtyUnit(over, row.unit), tone: 'warning' }
    ]
  }
  if (row.alertType === 'near_expiry' || row.alertType === 'expired') {
    return [
      { label: '批次数量', value: formatQtyUnit(row.qty, row.unit) },
      { label: '有效期', value: row.expiryDate || '-' },
      { label: '距过期', value: expiryText(row.daysUntilExpiry), tone: 'warning' }
    ]
  }
  return [
    { label: '库存数量', value: formatQtyUnit(row.qty, row.unit), tone: 'danger' },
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

onMounted(() => {
  void loadAlertSummary()
  reload()
})
</script>

<style scoped lang="scss">
.wms-chips .wms-chip {
  display: inline-flex;
  flex: none;
  align-items: center;
  white-space: nowrap;
}

.chip-count {
  margin-left: 3px;
  font-size: 10px;
  opacity: 0.55;
  font-variant-numeric: tabular-nums;
}

.wms-chip.active .chip-count {
  opacity: 1;
  color: var(--edop-color-primary-lift);
}

.wms-field-value {
  flex: 1;
  min-width: 0;
  overflow: hidden;
  font-size: var(--edop-font-size-12);
  color: var(--edop-text-on-dark);
  text-align: left;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.wms-field-value.placeholder {
  color: var(--edop-text-on-dark-4);
}

.wms-field > .van-icon {
  flex: none;
  color: var(--edop-text-on-dark-3);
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
  color: var(--edop-text-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

/* 类型徽标：曜石标签规格（18px 高 / 11px / 5px 圆角），颜色由 tagStyle 内联给出 */
.alert-card .wms-tag {
  display: inline-flex;
  flex: none;
  align-items: center;
  height: 18px;
  padding: 0 6px;
  font-size: 11px;
  font-weight: 600;
  line-height: 1;
  border-radius: 5px;
}

.alert-metrics {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: var(--edop-card-gap);
  margin-top: 8px;
  padding-top: 8px;
  border-top: 1px solid var(--edop-dark-border-weak);
}

.alert-metric {
  display: flex;
  flex-direction: column;
  gap: 3px;
  min-width: 0;
}

.alert-metric + .alert-metric {
  padding-left: 12px;
  border-left: 1px solid var(--edop-dark-border-weak);
}

.alert-metric > span {
  font-size: 10.5px;
  color: var(--edop-text-3);
}

.alert-metric b {
  overflow: hidden;
  font-size: 13px;
  font-weight: 600;
  color: var(--edop-text-1);
  white-space: nowrap;
  text-overflow: ellipsis;
  font-variant-numeric: tabular-nums;
}

.alert-metric.is-danger b {
  color: #e48375;
}

.alert-metric.is-warning b {
  color: #dda65c;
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
