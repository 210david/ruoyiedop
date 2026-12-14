<template>
  <div class="wms-page edop-dark-page has-footer">
    <PageHeader title="新建出库" subtitle="从现有库存中选择物料开单" fallback="/wms" />

    <div class="wms-content">
      <div class="type-chips">
        <button
          v-for="chip in typeOptions"
          :key="chip.id"
          type="button"
          class="type-chip"
          :class="{ on: orderType === String(chip.id) }"
          @click="orderType = String(chip.id)"
        >
          {{ chip.title }}
        </button>
      </div>

      <section class="form-card edop-panel">
        <h2 class="card-title">单据信息</h2>

        <button type="button" class="field-row" @click="openWarehouse">
          <span class="field-label">出库仓库<i class="req">*</i></span>
          <span class="field-value" :class="{ placeholder: !warehouse }">
            {{ warehouse?.warehouseName || '请选择仓库' }}
          </span>
          <van-icon name="arrow" size="12" class="field-arrow" />
        </button>

        <label class="field-row">
          <span class="field-label">出库日期<i class="req">*</i></span>
          <input v-model="outboundDate" class="field-input" type="date" />
        </label>

        <label class="field-row align-top">
          <span class="field-label">备注</span>
          <textarea v-model="remark" class="field-textarea" rows="2" placeholder="选填" />
        </label>

        <p v-if="warehouse" class="mode-tip">
          <van-icon name="info-o" size="13" />
          <span>
            {{ warehouse.enableLocation === 1
              ? '该仓库启用库位管理：保存后进入待拣货并锁定库存'
              : '该仓库为仓库级管理：保存后立即出库并扣减库存' }}
          </span>
        </p>
      </section>

      <section class="form-card edop-panel">
        <div class="card-head">
          <h2 class="card-title">出库明细</h2>
          <span class="card-hint">{{ lines.length }} 项</span>
        </div>

        <button type="button" class="add-line" :disabled="!warehouse" @click="openInventory">
          <van-icon name="plus" size="14" />
          {{ warehouse ? '从库存添加物料' : '请先选择出库仓库' }}
        </button>

        <p v-if="!lines.length" class="empty-line">尚未添加出库明细</p>

        <div v-for="(line, index) in lines" :key="line.inventoryId" class="line-card">
          <div class="line-head">
            <div class="line-title">
              <span class="line-name">{{ line.materialName }}</span>
              <span class="line-code wms-mono">
                {{ line.materialCode }}
                <template v-if="line.specModel"> · {{ line.specModel }}</template>
              </span>
            </div>
            <button type="button" class="line-remove" @click="removeLine(index)">
              <van-icon name="delete-o" size="16" />
            </button>
          </div>

          <div class="line-meta">
            <span>批次：{{ line.batchNo || '无' }}</span>
            <span>库位：{{ line.locationName || '默认库位' }}</span>
            <span class="available">可用 {{ formatQty(line.availableQty) }}</span>
          </div>

          <div class="qty-row">
            <span>出库数量<i class="req">*</i></span>
            <input
              v-model="line.planQty"
              type="number"
              inputmode="decimal"
              min="0"
              :max="line.availableQty"
              placeholder="0"
            />
            <span class="qty-unit">{{ unitLabel(line.unit) || '数量' }}</span>
            <button type="button" class="qty-all" @click="line.planQty = line.availableQty">
              全部
            </button>
          </div>
        </div>
      </section>
    </div>

    <div class="action-bar">
      <div class="bar-sum">
        <span class="v">{{ lines.length }} 项</span>
        <span class="k">{{ warehouse && warehouse.enableLocation !== 1 ? '立即出库' : '待拣货并锁定' }}</span>
      </div>
      <button type="button" class="submit-btn edop-btn edop-btn--lg edop-btn--warning" :disabled="submitting" @click="submit">
        {{ submitting ? '提交中...' : submitText }}
      </button>
    </div>

    <OptionSheet
      v-model="typeOpen"
      title="选择出库类型"
      :options="typeOptions"
      :selected-id="orderType"
      @select="onTypeSelect"
    />
    <OptionSheet
      v-model="warehouseOpen"
      title="选择出库仓库"
      :options="warehouseOptions"
      :loading="warehouseLoading"
      :selected-id="warehouse?.warehouseId"
      @select="onWarehouseSelect"
    />
    <OptionSheet
      v-model="inventoryOpen"
      title="选择库存物料"
      :options="inventoryOptions"
      :loading="inventoryLoading"
      searchable
      search-placeholder="物料编码 / 名称"
      @search="searchInventory"
      @select="onInventorySelect"
    />
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { useRouter } from 'vue-router'
import { showConfirmDialog, showToast } from 'vant'
import PageHeader from '@/components/base/PageHeader.vue'
import OptionSheet from '../components/OptionSheet.vue'
import {
  addOutboundOrder,
  listInventory,
  listWarehouseOptions,
  type WmsInventory,
  type WmsWarehouseInfo
} from '@/api/wms'
import { outboundTypeMap, unitLabel, type SheetOption } from '../dict'

interface OutboundLine {
  inventoryId: number
  materialId?: number
  materialCode: string
  materialName: string
  specModel?: string
  unit?: string
  batchNo: string
  locationId?: number
  locationCode?: string
  locationName?: string
  availableQty: number | string
  planQty: number | string
}

const router = useRouter()

const orderType = ref('0')
const warehouse = ref<WmsWarehouseInfo | null>(null)
const outboundDate = ref(today())
const remark = ref('')
const lines = ref<OutboundLine[]>([])
const submitting = ref(false)

const typeOpen = ref(false)
const warehouseOpen = ref(false)
const inventoryOpen = ref(false)

const warehouseLoading = ref(false)
const inventoryLoading = ref(false)

const warehouses = ref<WmsWarehouseInfo[]>([])
const inventories = ref<WmsInventory[]>([])

const typeOptions: SheetOption[] = Object.entries(outboundTypeMap).map(([value, meta]) => ({
  id: value,
  title: meta.label
}))

const warehouseOptions = computed<SheetOption[]>(() =>
  warehouses.value.map((item) => ({
    id: item.warehouseId,
    title: item.warehouseName || '-',
    subtitle: item.warehouseCode || '',
    extra: item.enableLocation === 1 ? '库位管理' : '仓库级'
  }))
)

const inventoryOptions = computed<SheetOption[]>(() =>
  inventories.value.map((item) => ({
    id: item.inventoryId,
    title: item.materialName,
    subtitle: [item.materialCode, item.specModel, item.batchNo].filter(Boolean).join(' · '),
    extra: `可用 ${formatQty(item.qty)}`
  }))
)

const submitText = computed(() =>
  warehouse.value && warehouse.value.enableLocation !== 1 ? '保存并出库' : '保存并提交'
)

function today() {
  const d = new Date()
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(
    d.getDate()
  ).padStart(2, '0')}`
}

function formatQty(value?: number | string) {
  const num = Number(value)
  if (!Number.isFinite(num)) return '0'
  return num.toLocaleString('zh-CN', { maximumFractionDigits: 2 })
}

function onTypeSelect(option: SheetOption) {
  orderType.value = String(option.id)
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

function openWarehouse() {
  warehouseOpen.value = true
  if (!warehouses.value.length) void loadWarehouses()
}

function onWarehouseSelect(option: SheetOption) {
  const target = warehouses.value.find((item) => item.warehouseId === Number(option.id))
  if (!target) return
  if (warehouse.value?.warehouseId !== target.warehouseId) {
    lines.value = []
  }
  warehouse.value = target
}

function openInventory() {
  if (!warehouse.value) {
    showToast('请先选择出库仓库')
    return
  }
  inventoryOpen.value = true
  void searchInventory('')
}

async function searchInventory(keyword: string) {
  if (!warehouse.value) return
  inventoryLoading.value = true
  try {
    const base = {
      pageNum: 1,
      pageSize: 50,
      warehouseId: warehouse.value.warehouseId
    }
    if (!keyword) {
      const res = await listInventory(base)
      inventories.value = res.rows || []
    } else {
      const [byCode, byName] = await Promise.all([
        listInventory({ ...base, materialCode: keyword }),
        listInventory({ ...base, materialName: keyword })
      ])
      const merged = new Map<number, WmsInventory>()
      ;[...(byCode.rows || []), ...(byName.rows || [])].forEach((item) => {
        merged.set(item.inventoryId, item)
      })
      inventories.value = Array.from(merged.values())
    }
  } catch {
    inventories.value = []
  } finally {
    inventoryLoading.value = false
  }
}

function onInventorySelect(option: SheetOption) {
  const target = inventories.value.find((item) => item.inventoryId === Number(option.id))
  if (!target) return
  if (lines.value.some((line) => line.inventoryId === target.inventoryId)) {
    showToast('该库存已在明细中')
    return
  }
  lines.value.push({
    inventoryId: target.inventoryId,
    materialId: target.materialId,
    materialCode: target.materialCode,
    materialName: target.materialName,
    specModel: target.specModel,
    unit: target.unit,
    batchNo: target.batchNo || '',
    locationId: target.locationId,
    locationCode: target.locationCode,
    locationName: target.locationName,
    availableQty: Number(target.qty) || 0,
    planQty: ''
  })
}

function removeLine(index: number) {
  lines.value.splice(index, 1)
}

function validate(): string | null {
  if (!warehouse.value) return '请选择出库仓库'
  if (!outboundDate.value) return '请选择出库日期'
  if (!lines.value.length) return '请至少添加一条出库明细'
  for (let i = 0; i < lines.value.length; i++) {
    const line = lines.value[i]
    const qty = Number(line.planQty)
    if (!Number.isFinite(qty) || qty <= 0) return `第${i + 1}行：出库数量必须大于0`
    if (qty > Number(line.availableQty) + 0.000001) {
      return `第${i + 1}行：出库数量不能超过可用库存 ${formatQty(line.availableQty)}`
    }
  }
  return null
}

async function submit() {
  if (submitting.value) return
  const message = validate()
  if (message) {
    showToast(message)
    return
  }
  const target = warehouse.value as WmsWarehouseInfo
  const oneStep = target.enableLocation !== 1
  try {
    await showConfirmDialog({
      title: oneStep ? '确认保存并出库？' : '确认保存并提交？',
      message: oneStep
        ? '保存后将立即完成出库并扣减库存，无法再修改。'
        : '保存后将进入待拣货并锁定库存，需在出库单详情中拣货。'
    })
  } catch {
    return
  }

  submitting.value = true
  try {
    await addOutboundOrder({
      orderType: orderType.value,
      warehouseId: target.warehouseId,
      warehouseName: target.warehouseName,
      outboundDate: outboundDate.value,
      remark: remark.value || undefined,
      detailList: lines.value.map((line) => ({
        inventoryId: line.inventoryId,
        materialId: line.materialId,
        materialCode: line.materialCode,
        materialName: line.materialName,
        specModel: line.specModel,
        unit: line.unit,
        batchNo: line.batchNo || undefined,
        locationId: line.locationId,
        planQty: Number(line.planQty)
      }))
    })
    showToast(oneStep ? '出库成功，库存已扣减' : '已提交，进入待拣货')
    router.replace('/wms/outbound')
  } catch {
    // 请求拦截器已提示错误
  } finally {
    submitting.value = false
  }
}

onMounted(loadWarehouses)
</script>

<style scoped lang="scss">
.has-footer {
  padding-bottom: calc(var(--edop-safe-area-bottom) + 92px);
}

.form-card {
  padding: var(--edop-card-pad);
}

.card-title {
  margin: 0;
  font-size: var(--edop-font-size-14);
  font-weight: 600;
  color: var(--edop-text-on-dark);
}

.card-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-bottom: var(--edop-section-gap);
}

.card-hint {
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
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

.field-row:last-of-type {
  border-bottom: none;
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

.field-textarea {
  resize: none;
  line-height: 1.5;
}

.req {
  margin-left: 2px;
  font-style: normal;
  color: var(--edop-color-danger);
}

.mode-tip {
  display: flex;
  align-items: flex-start;
  gap: 6px;
  margin: 10px 0 0;
  padding: 8px 10px;
  font-size: 10px;
  line-height: 1.5;
  color: var(--edop-color-primary-light-3);
  background: rgba(64, 158, 255, 0.1);
  border: 1px solid rgba(64, 158, 255, 0.22);
  border-radius: var(--edop-radius-8);
}

.mode-tip .van-icon {
  flex: none;
  margin-top: 1px;
}

.add-line {
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 4px;
  width: 100%;
  height: 38px;
  font-family: inherit;
  font-size: var(--edop-font-size-12);
  color: #bfe0ff;
  background: rgba(64, 158, 255, 0.12);
  border: 1px dashed rgba(64, 158, 255, 0.4);
  border-radius: var(--edop-radius-8);
}

.add-line:disabled {
  color: var(--edop-text-on-dark-4);
  background: rgba(255, 255, 255, 0.03);
  border-color: var(--edop-dark-border);
}

.empty-line {
  margin: var(--edop-space-12) 0 0;
  font-size: var(--edop-font-size-12);
  color: var(--edop-text-on-dark-3);
  text-align: center;
}

.line-card {
  margin-top: var(--edop-section-gap);
  padding: var(--edop-card-pad);
  background: rgba(255, 255, 255, 0.035);
  border: 1px solid var(--edop-dark-border-weak);
  border-radius: var(--edop-radius-12);
}

.line-head {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: var(--edop-card-gap);
}

.line-title {
  display: flex;
  flex-direction: column;
  gap: 2px;
  min-width: 0;
}

.line-name {
  overflow: hidden;
  font-size: var(--edop-font-size-13);
  font-weight: 500;
  color: var(--edop-text-on-dark);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.line-code {
  overflow: hidden;
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.line-remove {
  display: flex;
  flex: none;
  align-items: center;
  padding: 0;
  color: var(--edop-color-danger);
  background: none;
  border: none;
}

.line-meta {
  display: flex;
  flex-wrap: wrap;
  gap: 10px;
  margin-top: 6px;
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
}

.line-meta .available {
  color: var(--edop-color-success);
}

.qty-row {
  display: flex;
  align-items: center;
  gap: var(--edop-card-gap);
  margin-top: 10px;
  padding-top: 10px;
  border-top: 1px solid var(--edop-dark-border-weak);
}

.qty-row > span:first-child {
  flex: none;
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
}

.qty-row input {
  flex: 1;
  min-width: 0;
  height: 34px;
  padding: 0 10px;
  font-family: inherit;
  font-size: var(--edop-font-size-14);
  color: var(--edop-text-on-dark);
  text-align: right;
  background: rgba(255, 255, 255, 0.05);
  border: 1px solid var(--edop-dark-border);
  border-radius: var(--edop-radius-8);
  outline: none;
}

.qty-unit {
  flex: none;
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
}

.qty-all {
  flex: none;
  padding: 5px 10px;
  font-family: inherit;
  font-size: 11px;
  color: #bfe0ff;
  background: rgba(64, 158, 255, 0.14);
  border: 1px solid rgba(64, 158, 255, 0.32);
  border-radius: var(--edop-radius-circle);
}

.action-bar {
  position: fixed;
  right: 0;
  bottom: 0;
  left: 0;
  z-index: 30;
  display: flex;
  justify-content: center;
  padding: 8px var(--edop-space-16) calc(var(--edop-safe-area-bottom) + 8px);
  background: rgba(9, 16, 32, 0.94);
  border-top: 1px solid var(--edop-dark-border);
  -webkit-backdrop-filter: blur(18px);
  backdrop-filter: blur(18px);
}

/* 提交按钮样式由公共类 edop-btn--lg/-block/-warning 提供（禁用态统一 opacity 0.5） */

/* ========== 设计基线 V1 对齐（design-preview/wms-outbound-create-v1.html） ========== */
/* 类型 chips：入口上移页头下方，替代卡内下拉字段 */
.type-chips {
  display: flex;
  gap: 5px;
  margin-bottom: var(--edop-card-gap);
  overflow-x: auto;
  scrollbar-width: none;
}

.type-chips::-webkit-scrollbar {
  display: none;
}

.type-chip {
  flex: none;
  display: inline-flex;
  align-items: center;
  height: 28px;
  padding: 0 10px;
  font-family: inherit;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-2);
  background: var(--edop-surface-2);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-8);
  white-space: nowrap;
  transition: all var(--edop-duration) var(--edop-ease);
}

.type-chip:active {
  transform: scale(0.97);
}

.type-chip.on {
  color: var(--edop-color-primary-lift);
  background: var(--edop-color-primary-soft);
  border-color: var(--edop-color-primary-line);
}

.form-card {
  overflow: hidden;
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-card);
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);
}

.card-title {
  display: flex;
  align-items: center;
  gap: 6px;
  font-size: var(--edop-font-md);
  font-weight: 500;
  line-height: 1.2;
}

.card-title::before {
  content: '';
  flex: none;
  width: 3px;
  height: 14px;
  border-radius: 2px;
  background: var(--edop-color-primary);
}

.form-card:nth-of-type(2) .card-title::before {
  background: var(--edop-color-warning);
}

.form-card > .card-title {
  margin: calc(var(--edop-card-pad) * -1) calc(var(--edop-card-pad) * -1) 0;
  padding: 7px var(--edop-card-pad) 8px;
  border-bottom: 1px solid rgba(255, 255, 255, 0.1);
}

.card-head {
  margin: calc(var(--edop-card-pad) * -1) calc(var(--edop-card-pad) * -1) 0;
  padding: 7px var(--edop-card-pad);
  border-bottom: 1px solid rgba(255, 255, 255, 0.1);
}

.card-hint {
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
}

.field-row {
  gap: 8px;
  min-height: 34px;
  padding: 5px 0;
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
  font-size: var(--edop-font-size-13);
}

.mode-tip {
  gap: 5px;
  margin: 4px calc(var(--edop-card-pad) * -1) 0;
  padding: 5px var(--edop-card-pad) 6px;
  font-size: var(--edop-font-xs);
  color: var(--edop-color-primary-lift);
  background: var(--edop-color-primary-soft);
  border-top: 1px solid var(--edop-dark-border-weak);
  border-bottom: 1px solid var(--edop-dark-border-weak);
  border-left: none;
  border-right: none;
  border-radius: 0;
}

.add-line {
  height: 29px;
  margin: 6px 0;
  font-size: var(--edop-font-sm);
  color: var(--edop-color-primary-lift);
  background: var(--edop-color-primary-soft);
  border: 1px dashed var(--edop-color-primary-line);
  border-radius: var(--edop-radius-10);
}

.line-card {
  margin-top: 4px;
  padding: 5px var(--edop-space-8) 6px;
  background: var(--edop-dark-surface);
  border: 1px solid var(--edop-dark-border-weak);
  border-radius: var(--edop-radius-inner);
}

.line-name {
  font-size: var(--edop-font-size-13);
  font-weight: 500;
}

.qty-row {
  gap: var(--edop-space-8);
  margin-top: 8px;
  padding-top: 8px;
}

.qty-row input {
  height: 30px;
  font-size: var(--edop-font-md);
  font-weight: 600;
  font-variant-numeric: tabular-nums;
}

.qty-all {
  height: 24px;
  padding: 0 7px;
  font-size: 10px;
  color: var(--edop-color-primary-lift);
  background: var(--edop-color-primary-soft);
  border: 1px solid var(--edop-color-primary-line);
  border-radius: var(--edop-radius-8);
}

.action-bar {
  justify-content: space-between;
  gap: 8px;
  padding: 8px var(--edop-page-x) calc(var(--edop-safe-area-bottom) + 8px);
  background: linear-gradient(180deg, rgba(9, 16, 32, 0.86), rgba(9, 16, 32, 0.97));
  border-top: 1px solid var(--edop-border);
}

.bar-sum {
  display: flex;
  flex-direction: column;
  gap: 1px;
  min-width: 0;
}

.bar-sum .v {
  font-size: var(--edop-font-size-13);
  font-weight: 600;
  line-height: 1.2;
  color: var(--edop-text-1);
  font-variant-numeric: tabular-nums;
}

.bar-sum .k {
  font-size: 10px;
  line-height: 1.2;
  color: var(--edop-text-3);
}

.submit-btn {
  flex: 1;
  height: 40px;
  font-size: var(--edop-font-md);
  border-radius: var(--edop-radius-inner);
}
</style>
