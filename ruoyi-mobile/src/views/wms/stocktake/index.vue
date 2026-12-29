<template>
  <div class="wms-page edop-dark-page">
    <PageHeader
      title="盘点"
      :subtitle="total ? `共 ${total} 张盘点单` : '按库存快照生成盘点明细'"
      fallback="/wms"
    >
      <template #extra>
        <button type="button" class="wms-create-btn" @click="openCreate">
          <van-icon name="plus" size="13" />
          新建
        </button>
        <button
          type="button"
          class="wms-filter-btn"
          :class="{ active: showFilter || !!filterTakeType || !!filterWarehouse }"
          @click="toggleFilter"
        >
          <van-icon name="filter-o" size="14" />
          筛选
        </button>
      </template>
    </PageHeader>

    <div class="wms-content">
      <div v-if="showFilter" class="wms-filter-panel">
        <button type="button" class="wms-field" @click="filterWarehouseOpen = true">
          <span>盘点仓库</span>
          <span class="wms-field-value" :class="{ placeholder: !filterWarehouse }">
            {{ filterWarehouse?.warehouseName || '全部仓库' }}
          </span>
          <van-icon name="arrow" size="12" />
        </button>
        <div class="filter-label">盘点类型</div>
        <div class="wms-chips">
          <button
            v-for="chip in filterTypeChips"
            :key="chip.value"
            type="button"
            class="wms-chip"
            :class="{ active: filterTakeType === chip.value }"
            @click="changeTakeType(chip.value)"
          >
            {{ chip.label }}
          </button>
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
            <div
              v-for="row in rows"
              :key="row.takeId"
              class="take-card edop-panel"
              @click="openDetail(row)"
            >
              <div class="take-head">
                <span class="take-no wms-mono">{{ row.takeNo }}</span>
                <span class="wms-tag" :style="tagStyle(statusMeta(row.status))">
                  {{ statusMeta(row.status).label }}
                </span>
              </div>
              <div class="take-meta">
                <span>
                  <van-icon name="logistics" size="12" />
                  {{ row.warehouseName || '-' }}
                </span>
                <span class="wms-tag type-tag" :style="tagStyle(typeMeta(row.takeType))">
                  {{ typeMeta(row.takeType).label }}
                </span>
              </div>
              <div class="take-foot">
                <span>计划 {{ row.planDate || '-' }}</span>
                <span v-if="row.areaName">库区 {{ row.areaName }}</span>
                <span
                  class="take-actions"
                  v-if="row.status === '0' || row.status === '1' || row.status === '2'"
                >
                  <button
                    v-if="row.status === '0'"
                    type="button"
                    class="mini-btn edop-btn edop-btn--sm edop-btn--tonal"
                    @click.stop="start(row)"
                  >
                    开始盘点
                  </button>
                  <button
                    v-if="row.status === '2'"
                    type="button"
                    class="mini-btn edop-btn edop-btn--sm edop-btn--tonal"
                    @click.stop="openDetail(row)"
                  >
                    审批
                  </button>
                  <button
                    v-if="row.status === '0' || row.status === '1'"
                    type="button"
                    class="mini-btn edop-btn edop-btn--sm edop-btn--reject"
                    @click.stop="voidOrder(row)"
                  >
                    作废
                  </button>
                </span>
              </div>
            </div>
          </div>
        </van-list>

        <AppState v-if="!rows.length && (loading || !loaded)" type="loading" text="加载盘点单" />
        <AppState
          v-else-if="!rows.length && error"
          type="error"
          :text="errorText"
          @retry="retry"
        />
        <AppState v-else-if="!rows.length && loaded" type="empty" text="暂无盘点单" />
      </van-pull-refresh>
    </div>

    <van-popup
      v-model:show="createOpen"
      position="bottom"
      round
      class="wms-sheet-popup"
      :style="{ maxHeight: '90vh' }"
    >
      <div class="create-sheet">
        <div class="sheet-head">
          <div>
            <h3 class="sheet-title">新建盘点单</h3>
            <p class="sheet-sub">保存时按当前库存快照生成盘点明细</p>
          </div>
          <button type="button" class="sheet-close" @click="createOpen = false">
            <van-icon name="cross" size="16" />
          </button>
        </div>

        <div class="sheet-body">
          <button type="button" class="field-row" @click="warehouseOpen = true">
            <span class="field-label">盘点仓库<i class="req">*</i></span>
            <span class="field-value" :class="{ placeholder: !warehouse }">
              {{ warehouse?.warehouseName || '请选择仓库' }}
            </span>
            <van-icon name="arrow" size="12" class="field-arrow" />
          </button>

          <button
            v-if="warehouse && warehouse.enableLocation === 1"
            type="button"
            class="field-row"
            @click="openArea"
          >
            <span class="field-label">盘点库区</span>
            <span class="field-value" :class="{ placeholder: !area }">
              {{ area?.warehouseName || '全仓库（可选）' }}
            </span>
            <van-icon name="arrow" size="12" class="field-arrow" />
          </button>

          <button type="button" class="field-row" @click="typeOpen = true">
            <span class="field-label">盘点类型<i class="req">*</i></span>
            <span class="field-value">{{ takeTypeLabel }}</span>
            <van-icon name="arrow" size="12" class="field-arrow" />
          </button>

          <label v-if="takeType === '1'" class="field-row">
            <span class="field-label">抽样比例</span>
            <input
              v-model="sampleRatio"
              class="field-input"
              type="number"
              inputmode="numeric"
              min="10"
              max="100"
            />
            <span class="field-unit">%</span>
          </label>

          <label v-if="takeType === '2'" class="field-row">
            <span class="field-label">循环批次</span>
            <select v-model="cycleNo" class="field-select">
              <option :value="1">第1轮（共4轮）</option>
              <option :value="2">第2轮（共4轮）</option>
              <option :value="3">第3轮（共4轮）</option>
              <option :value="4">第4轮（共4轮）</option>
            </select>
          </label>

          <label class="field-row">
            <span class="field-label">计划日期<i class="req">*</i></span>
            <input v-model="planDate" class="field-input" type="date" />
          </label>

          <label class="field-row align-top">
            <span class="field-label">备注</span>
            <textarea v-model="remark" class="field-textarea" rows="2" placeholder="选填" />
          </label>
        </div>

        <div class="sheet-foot">
          <button type="button" class="sheet-btn edop-btn edop-btn--md edop-btn--ghost" @click="createOpen = false">取消</button>
          <button
            type="button"
            class="sheet-btn edop-btn edop-btn--md edop-btn--primary"
            :disabled="submitting"
            @click="submitCreate"
          >
            {{ submitting ? '提交中...' : '生成盘点单' }}
          </button>
        </div>
      </div>
    </van-popup>

    <OptionSheet
      v-model="warehouseOpen"
      title="选择盘点仓库"
      :options="warehouseOptions"
      :loading="warehouseLoading"
      :selected-id="warehouse?.warehouseId"
      @select="onWarehouseSelect"
    />
    <OptionSheet
      v-model="areaOpen"
      title="选择盘点库区"
      :options="areaOptions"
      :loading="areaLoading"
      :selected-id="area?.warehouseId"
      @select="onAreaSelect"
    />
    <OptionSheet
      v-model="typeOpen"
      title="选择盘点类型"
      :options="typeOptions"
      :selected-id="takeType"
      @select="onTypeSelect"
    />
    <OptionSheet
      v-model="filterWarehouseOpen"
      title="筛选盘点仓库"
      :options="warehouseOptions"
      :loading="warehouseLoading"
      :selected-id="filterWarehouse?.warehouseId"
      @select="onFilterWarehouseSelect"
    />
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { showConfirmDialog, showToast } from 'vant'
import PageHeader from '@/components/base/PageHeader.vue'
import AppState from '@/components/base/AppState.vue'
import OptionSheet from '../components/OptionSheet.vue'
import {
  addStockTake,
  listAreaOptions,
  listStockTakes,
  listWarehouseOptions,
  startStockTake,
  voidStockTake,
  type WmsStockTake,
  type WmsWarehouseInfo
} from '@/api/wms'
import { takeStatusMap, takeTypeMap, type DictMeta, type SheetOption } from '../dict'
import { usePagedList } from '@/composables/usePagedList'
import { tonePalette } from '@/utils/tone'

const router = useRouter()
// 支持首页待办提醒等入口带 ?status= 直达对应状态
const route = useRoute()
const queryStatus = String(route.query.status || '')

const statusChips = [
  { label: '全部', value: '' },
  { label: '待盘点', value: '0' },
  { label: '盘点中', value: '1' },
  { label: '待审批', value: '2' },
  { label: '已完成', value: '3' },
  { label: '已作废', value: '4' }
]
const status = ref(statusChips.some((item) => item.value === queryStatus) ? queryStatus : '')

const showFilter = ref(false)
const filterWarehouse = ref<WmsWarehouseInfo | null>(null)
const filterTakeType = ref('')
const filterWarehouseOpen = ref(false)

const filterTypeChips = [
  { label: '全部', value: '' },
  ...Object.entries(takeTypeMap).map(([value, meta]) => ({ label: meta.label, value }))
]

const createOpen = ref(false)
const submitting = ref(false)

const warehouseLoading = ref(false)
const areaLoading = ref(false)

const warehouses = ref<WmsWarehouseInfo[]>([])
const areas = ref<WmsWarehouseInfo[]>([])

const warehouse = ref<WmsWarehouseInfo | null>(null)
const area = ref<WmsWarehouseInfo | null>(null)
const takeType = ref('0')
const sampleRatio = ref(30)
const cycleNo = ref(1)
const planDate = ref(today())
const remark = ref('')

const warehouseOpen = ref(false)
const areaOpen = ref(false)
const typeOpen = ref(false)

const { rows, total, loading, finished, refreshing, error, errorText, loaded, load, refresh, reload, retry } =
  usePagedList<WmsStockTake>({
    errorFallback: '盘点单加载失败，请稍后重试',
    fetch: (query) =>
      listStockTakes({
        ...query,
        ...(status.value ? { status: status.value } : {}),
        ...(filterTakeType.value ? { takeType: filterTakeType.value } : {}),
        ...(filterWarehouse.value ? { warehouseId: filterWarehouse.value.warehouseId } : {})
      })
  })

const typeOptions: SheetOption[] = Object.entries(takeTypeMap).map(([value, meta]) => ({
  id: value,
  title: meta.label
}))

const takeTypeLabel = computed(() => takeTypeMap[takeType.value]?.label || '请选择')

const warehouseOptions = computed<SheetOption[]>(() =>
  warehouses.value.map((item) => ({
    id: item.warehouseId,
    title: item.warehouseName || '-',
    subtitle: item.warehouseCode || '',
    extra: item.enableLocation === 1 ? '库位管理' : '仓库级'
  }))
)

const areaOptions = computed<SheetOption[]>(() =>
  areas.value.map((item) => ({
    id: item.warehouseId,
    title: item.warehouseName || '-',
    subtitle: item.warehouseCode || ''
  }))
)

function today() {
  const d = new Date()
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(
    d.getDate()
  ).padStart(2, '0')}`
}

function statusMeta(code?: string) {
  return takeStatusMap[String(code)] || { label: '-', tone: 'neutral' as const }
}

function typeMeta(code?: string) {
  return takeTypeMap[String(code)] || { label: '-', tone: 'neutral' as const }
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

function changeStatus(value: string) {
  if (status.value === value) return
  status.value = value
  reload()
}

function changeTakeType(value: string) {
  if (filterTakeType.value === value) return
  filterTakeType.value = value
  reload()
}

function toggleFilter() {
  showFilter.value = !showFilter.value
  if (showFilter.value && !warehouses.value.length) void loadWarehouses()
}

function onFilterWarehouseSelect(option: SheetOption) {
  filterWarehouse.value =
    warehouses.value.find((item) => item.warehouseId === Number(option.id)) || null
  reload()
}

function openDetail(row: WmsStockTake) {
  router.push(`/wms/stocktake/${row.takeId}`)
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

function openCreate() {
  resetCreate()
  createOpen.value = true
  if (!warehouses.value.length) void loadWarehouses()
}

function resetCreate() {
  warehouse.value = null
  area.value = null
  areas.value = []
  takeType.value = '0'
  sampleRatio.value = 30
  cycleNo.value = 1
  planDate.value = today()
  remark.value = ''
}

function onWarehouseSelect(option: SheetOption) {
  const picked = warehouses.value.find((item) => item.warehouseId === Number(option.id)) || null
  if (warehouse.value?.warehouseId !== picked?.warehouseId) {
    area.value = null
    areas.value = []
  }
  warehouse.value = picked
}

async function loadAreas(warehouseId: number) {
  areaLoading.value = true
  try {
    const res = await listAreaOptions({ warehouseId, pageNum: 1, pageSize: 999 })
    areas.value = (res.rows || []).filter((item) => !!item.warehouseId)
  } catch {
    areas.value = []
  } finally {
    areaLoading.value = false
  }
}

function openArea() {
  areaOpen.value = true
  if (warehouse.value && !areas.value.length) void loadAreas(warehouse.value.warehouseId)
}

function onAreaSelect(option: SheetOption) {
  area.value = areas.value.find((item) => item.warehouseId === Number(option.id)) || null
}

function onTypeSelect(option: SheetOption) {
  takeType.value = String(option.id)
}

async function submitCreate() {
  if (submitting.value) return
  if (!warehouse.value) {
    showToast('请选择盘点仓库')
    return
  }
  if (!planDate.value) {
    showToast('请选择计划日期')
    return
  }
  if (takeType.value === '1') {
    const ratio = Number(sampleRatio.value)
    if (!Number.isFinite(ratio) || ratio < 10 || ratio > 100) {
      showToast('抽样比例需在 10% - 100% 之间')
      return
    }
  }

  try {
    await showConfirmDialog({
      title: '确认生成盘点单？',
      message: '保存后将按当前库存快照生成盘点明细，之后开始盘点并录入实盘数量。'
    })
  } catch {
    return
  }

  submitting.value = true
  try {
    await addStockTake({
      warehouseId: warehouse.value.warehouseId,
      warehouseName: warehouse.value.warehouseName,
      areaId: area.value?.warehouseId,
      areaName: area.value?.warehouseName,
      takeType: takeType.value,
      sampleRatio: takeType.value === '1' ? Number(sampleRatio.value) : undefined,
      cycleNo: takeType.value === '2' ? Number(cycleNo.value) : undefined,
      planDate: planDate.value,
      remark: remark.value || undefined
    })
    showToast('盘点单已生成')
    createOpen.value = false
    reload()
  } catch {
    // 请求拦截器已提示错误
  } finally {
    submitting.value = false
  }
}

async function start(row: WmsStockTake) {
  try {
    await showConfirmDialog({
      title: '确认开始盘点？',
      message: `盘点单 ${row.takeNo}，开始后进入盘点中，可录入实盘数量。`
    })
  } catch {
    return
  }
  try {
    await startStockTake(row.takeId)
    showToast('已开始盘点')
    router.push(`/wms/stocktake/${row.takeId}`)
  } catch {
    // 已提示
  }
}

async function voidOrder(row: WmsStockTake) {
  try {
    await showConfirmDialog({ title: '确认作废该盘点单？', message: `盘点单 ${row.takeNo}` })
  } catch {
    return
  }
  try {
    await voidStockTake(row.takeId)
    showToast('已作废')
    reload()
  } catch {
    // 已提示
  }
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

.take-card {
  padding: var(--edop-card-pad) var(--edop-page-x);
}

.take-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: var(--edop-card-gap);
}

.take-no {
  overflow: hidden;
  font-size: var(--edop-font-size-12);
  color: var(--edop-text-on-dark-2);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.take-meta {
  display: flex;
  align-items: center;
  gap: var(--edop-card-gap);
  margin-top: 8px;
  font-size: 11px;
  color: var(--edop-text-on-dark-2);
}

.take-meta > span:first-child {
  display: inline-flex;
  align-items: center;
  gap: 4px;
  min-width: 0;
  overflow: hidden;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.take-meta .van-icon {
  flex: none;
  color: var(--edop-color-primary-light-3);
}

.type-tag {
  flex: none;
  padding: 1px 7px;
}

.take-foot {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 10px;
  margin-top: 8px;
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
}

.take-actions {
  display: flex;
  gap: 6px;
  margin-left: auto;
}

/* 卡片迷你按钮样式由公共类 edop-btn--sm/-pill/-tonal/-reject 提供 */

.create-sheet {
  display: flex;
  flex-direction: column;
  max-height: 90vh;
  color: var(--edop-text-on-dark);
}

.sheet-head {
  display: flex;
  flex: none;
  align-items: flex-start;
  justify-content: space-between;
  gap: var(--edop-space-12);
  padding: 8px var(--edop-page-x) 10px;
}

.sheet-title {
  margin: 0;
  font-size: var(--edop-font-size-16);
  font-weight: 600;
}

.sheet-sub {
  margin: 3px 0 0;
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
}

.sheet-close {
  display: flex;
  flex: none;
  align-items: center;
  justify-content: center;
  width: 28px;
  height: 28px;
  padding: 0;
  color: var(--edop-text-on-dark-2);
  background: var(--edop-dark-surface);
  border: 1px solid var(--edop-dark-border);
  border-radius: var(--edop-radius-circle);
}

.sheet-body {
  flex: 1;
  padding: 0 var(--edop-page-x) var(--edop-card-gap);
  overflow-y: auto;
}

.field-row {
  display: flex;
  align-items: center;
  gap: var(--edop-space-12);
  width: 100%;
  min-height: 44px;
  padding: 8px 0;
  font-family: inherit;
  text-align: left;
  background: none;
  border: none;
  border-bottom: 1px solid var(--edop-dark-border-weak);
}

.field-row.align-top {
  align-items: flex-start;
}

.field-label {
  flex: none;
  width: 76px;
  font-size: var(--edop-font-size-12);
  color: var(--edop-text-on-dark-3);
}

.field-value {
  flex: 1;
  min-width: 0;
  overflow: hidden;
  font-size: var(--edop-font-size-13);
  color: var(--edop-text-on-dark);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.field-value.placeholder {
  color: var(--edop-text-on-dark-4);
}

.field-arrow {
  flex: none;
  color: var(--edop-text-on-dark-4);
}

.field-input,
.field-select,
.field-textarea {
  flex: 1;
  min-width: 0;
  padding: 0;
  font-family: inherit;
  font-size: var(--edop-font-size-13);
  color: var(--edop-text-on-dark);
  background: transparent;
  border: none;
  outline: none;
  color-scheme: dark;
}

.field-select {
  appearance: none;
}

.field-textarea {
  resize: none;
  line-height: 1.5;
}

.field-unit {
  flex: none;
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
}

.req {
  margin-left: 2px;
  font-style: normal;
  color: var(--edop-color-danger);
}

.sheet-foot {
  display: flex;
  flex: none;
  justify-content: center;
  gap: var(--edop-space-12);
  padding: 10px var(--edop-space-16) calc(var(--edop-safe-area-bottom) + 10px);
  background: rgba(15, 20, 28, 0.96);
  border-top: 1px solid var(--edop-dark-border-weak);
}

/* 弹层按钮样式由公共类 edop-btn--lg/-block/-ghost/-primary 提供 */

/* ========== 设计基线 V1 对齐（design-preview/wms-stocktake-v1.html） ========== */
.take-card {
  padding: 8px var(--edop-card-pad) 7px;
  overflow: hidden;
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-card);
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);
}

.take-no {
  flex: none;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-1);
}

.take-meta {
  gap: 5px;
  margin-top: 4px;
}

.take-meta > span:first-child {
  font-size: var(--edop-font-size-13);
  font-weight: 500;
  color: var(--edop-text-1);
}

.type-tag {
  height: 17px;
  padding: 0 5px;
  border-radius: 5px;
}

.take-foot {
  gap: 6px;
  margin-top: 6px;
  padding-top: 6px;
  border-top: 1px solid var(--edop-dark-border-weak);
  font-variant-numeric: tabular-nums;
}

/* 弹层字段行贴近设计稿 */
.field-row {
  gap: 8px;
  min-height: 38px;
  padding: 6px 0;
}

.field-label {
  width: 62px;
  font-size: var(--edop-font-sm);
  line-height: 1.4;
}

.field-value {
  text-align: right;
  font-size: var(--edop-font-size-13);
  line-height: 1.45;
}

.field-input {
  text-align: right;
  font-size: var(--edop-font-md);
  font-weight: 600;
  font-variant-numeric: tabular-nums;
}

.field-select {
  text-align: right;
}

.field-unit {
  margin-left: -4px;
  font-size: var(--edop-font-xs);
  color: var(--edop-text-3);
}
</style>
