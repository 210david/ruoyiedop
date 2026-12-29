<template>
  <div class="wms-page edop-dark-page inbound-create has-footer">
    <header class="nav-bar">
      <button type="button" class="nav-back" aria-label="返回" @click="goBack">
        <TileIcon name="i-back" />
      </button>
      <h1 class="nav-title">新建入库</h1>
      <button type="button" class="nav-scan" @click="goScan">
        <TileIcon name="i-scan-line" />
        扫码
      </button>
    </header>

    <div class="wms-content">
      <!-- 单据信息 -->
      <section class="form-card">
        <div class="panel-head">
          <h2 class="panel-title">单据信息</h2>
          <span class="panel-sub">3 项必填</span>
        </div>

        <div class="seg">
          <button
            v-for="chip in typeOptions"
            :key="chip.id"
            type="button"
            class="seg-btn"
            :class="{ on: orderType === String(chip.id) }"
            @click="orderType = String(chip.id)"
          >
            {{ chip.title }}
          </button>
        </div>

        <div class="fields">
          <button
            type="button"
            class="field-row"
            @click="openSupplier"
          >
            <span class="field-label">
              供应商
              <i v-if="orderType === '0'" class="req">*</i>
            </span>
            <span class="field-value" :class="{ placeholder: !supplier }">
              {{ supplier?.supplierName || '请选择供应商' }}
            </span>
            <TileIcon class="field-arrow" name="i-arrow" />
          </button>

          <button type="button" class="field-row" @click="openWarehouse">
            <span class="field-label">目标仓库<i class="req">*</i></span>
            <span class="field-value" :class="{ placeholder: !warehouse }">
              {{ warehouse?.warehouseName || '请选择仓库' }}
              <span v-if="warehouse?.warehouseCode" class="tagline">{{ warehouse.warehouseCode }}</span>
            </span>
            <TileIcon class="field-arrow" name="i-arrow" />
          </button>

          <!-- 入库方式结论条：由目标仓库是否启用库位决定 -->
          <div v-if="warehouse" class="mode">
            <div class="mode-row">
              <TileIcon class="mode-ico" name="i-shield" />
              <span>入库方式 <b>{{ modeTitle }}</b></span>
              <span class="mode-end">{{ modeEnd }}</span>
            </div>
            <p class="mode-sub">{{ modeSub }}</p>
          </div>

          <label class="field-row date-row">
            <span class="field-label">入库日期<i class="req">*</i></span>
            <span class="field-value">{{ inboundDate }}<span class="tagline">{{ weekdayText }}</span></span>
            <TileIcon class="field-arrow" name="i-arrow" />
            <input v-model="inboundDate" class="date-input" type="date" aria-label="入库日期" />
          </label>

          <label class="field-row">
            <span class="field-label">备注</span>
            <input
              v-model="remark"
              class="field-input"
              type="text"
              placeholder="选填，如送货单号 / 验收说明"
            />
            <TileIcon class="field-arrow" name="i-arrow" />
          </label>
        </div>
      </section>

      <!-- 入库明细 -->
      <section class="form-card">
        <div class="panel-head panel-head--success">
          <h2 class="panel-title">入库明细</h2>
          <span class="panel-sub">{{ lines.length }} 项</span>
          <button type="button" class="head-act" @click="openMaterial">
            <TileIcon name="i-plus" />
            添加
          </button>
        </div>

        <div class="dlist">
          <p v-if="!lines.length" class="empty-line">尚未添加入库明细</p>

          <div v-for="(line, index) in lines" :key="line.key" class="line-card">
            <div class="line-head">
              <span class="line-idx">{{ index + 1 }}</span>
              <div class="line-title">
                <span class="line-name">{{ line.materialName }}</span>
                <span class="line-code wms-mono">
                  {{ line.materialCode }}
                  <template v-if="line.specModel"> · {{ line.specModel }}</template>
                  <template v-if="line.isBatchManage !== '1'"> · 免批次</template>
                </span>
              </div>
              <button type="button" class="line-remove" aria-label="删除明细" @click="removeLine(index)">
                <TileIcon name="i-trash" />
              </button>
            </div>

            <div class="line-grid">
              <label class="mini-field">
                <span>计划数量<i class="req">*</i></span>
                <span class="mini-box qty">
                  <input
                    v-model="line.planQty"
                    type="number"
                    inputmode="decimal"
                    min="0"
                    placeholder="0"
                  />
                  <span v-if="unitLabel(line.unit)" class="mini-unit">{{ unitLabel(line.unit) }}</span>
                </span>
              </label>
              <label class="mini-field">
                <span>单价（元）</span>
                <span class="mini-box">
                  <input
                    v-model="line.unitPrice"
                    type="number"
                    inputmode="decimal"
                    min="0"
                    placeholder="0"
                  />
                </span>
              </label>
              <label v-if="line.isBatchManage === '1'" class="mini-field">
                <span>批次号<i class="req">*</i></span>
                <span class="mini-box">
                  <input v-model="line.batchNo" type="text" placeholder="批次号" />
                </span>
              </label>
              <label v-if="line.isExpiryManage === '1'" class="mini-field">
                <span>生产日期<i class="req">*</i></span>
                <span class="mini-box">
                  <input v-model="line.productionDate" type="date" />
                </span>
              </label>
            </div>
          </div>

          <button type="button" class="add-line" @click="openMaterial">
            <TileIcon name="i-plus" />
            添加物料
          </button>
        </div>

        <div v-if="lines.length" class="dsum">
          <template v-if="unitTotals.length">
            <template v-for="(item, idx) in unitTotals" :key="`${item.unit}-${idx}`">
              <span v-if="idx > 0" class="s-dot" />
              <span>
                <template v-if="idx === 0">合计 </template>
                <b>{{ formatQty(item.qty) }}</b>
                <template v-if="item.unit"> {{ item.unit }}</template>
              </span>
            </template>
          </template>
          <span v-else>合计 <b>0</b></span>
          <span class="s-amt">¥{{ formatAmount(totalAmount) }}</span>
        </div>
      </section>
    </div>

    <div class="action-bar">
      <div class="bar-sum">
        <span class="v">
          {{ lines.length }} 项<template v-if="totalAmount > 0"> · ¥{{ formatAmount(totalAmount) }}</template>
        </span>
        <span class="k">{{ modeTitle }}</span>
      </div>
      <button type="button" class="submit-btn" :disabled="submitting" @click="submit">
        <TileIcon name="i-check" />
        {{ submitting ? '提交中...' : submitText }}
      </button>
    </div>

    <OptionSheet
      v-model="supplierOpen"
      title="选择供应商"
      :options="supplierOptions"
      :loading="supplierLoading"
      searchable
      search-placeholder="供应商名称"
      :selected-id="supplier?.supplierId"
      @search="searchSuppliers"
      @select="onSupplierSelect"
    />
    <OptionSheet
      v-model="warehouseOpen"
      title="选择目标仓库"
      :options="warehouseOptions"
      :loading="warehouseLoading"
      :selected-id="warehouse?.warehouseId"
      @select="onWarehouseSelect"
    />
    <OptionSheet
      v-model="materialOpen"
      title="选择物料"
      :options="materialOptions"
      :loading="materialLoading"
      searchable
      search-placeholder="物料编码 / 名称"
      @select="onMaterialSelect"
      @search="searchMaterials"
    />
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { useRouter } from 'vue-router'
import { showConfirmDialog, showToast } from 'vant'
import TileIcon from '@/components/base/TileIcon.vue'
import OptionSheet from '../components/OptionSheet.vue'
import {
  addInboundOrder,
  listMaterialOptions,
  listSupplierOptions,
  listWarehouseOptions,
  saveAndReceiveInboundOrder,
  type WmsMaterialOption,
  type WmsSupplierOption,
  type WmsWarehouseInfo
} from '@/api/wms'
import { inboundTypeMap, unitLabel, type SheetOption } from '../dict'

interface InboundLine {
  key: number
  materialId: number
  materialCode: string
  materialName: string
  specModel?: string
  unit?: string
  isBatchManage: string
  isExpiryManage: string
  planQty: number | string
  batchNo: string
  productionDate: string
  unitPrice: number | string
}

const router = useRouter()

const orderType = ref('0')
const supplier = ref<WmsSupplierOption | null>(null)
const warehouse = ref<WmsWarehouseInfo | null>(null)
const inboundDate = ref(today())
const remark = ref('')
const lines = ref<InboundLine[]>([])
const submitting = ref(false)

const supplierOpen = ref(false)
const warehouseOpen = ref(false)
const materialOpen = ref(false)

const warehouseLoading = ref(false)
const supplierLoading = ref(false)
const materialLoading = ref(false)

const warehouses = ref<WmsWarehouseInfo[]>([])
const suppliers = ref<WmsSupplierOption[]>([])
const materials = ref<WmsMaterialOption[]>([])

let lineKey = 0

const typeOptions: SheetOption[] = Object.entries(inboundTypeMap).map(([value, meta]) => ({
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

const supplierOptions = computed<SheetOption[]>(() =>
  suppliers.value.map((item) => ({
    id: item.supplierId,
    title: item.supplierName,
    subtitle: [item.supplierCode, item.supplierShortName].filter(Boolean).join(' · ')
  }))
)

const materialOptions = computed<SheetOption[]>(() =>
  materials.value.map((item) => ({
    id: item.materialId,
    title: item.materialName,
    subtitle: [item.materialCode, item.specModel].filter(Boolean).join(' · '),
    extra: unitLabel(item.unit)
  }))
)

const submitText = computed(() => {
  if (warehouse.value && warehouse.value.enableLocation !== 1) return '保存并入库'
  return '保存并提交'
})

/* 入库方式结论条：目标仓库是否启用库位 */
const modeTitle = computed(() =>
  warehouse.value && warehouse.value.enableLocation !== 1 ? '立即入库' : '待收货上架'
)

const modeEnd = computed(() =>
  warehouse.value && warehouse.value.enableLocation !== 1 ? '仓库级管理' : '该仓启用库位'
)

const modeSub = computed(() =>
  warehouse.value && warehouse.value.enableLocation !== 1
    ? '提交后立即入库并更新库存'
    : '提交后进入待收货，需在单据详情中收货、上架，完成才更新库存'
)

/* 入库日期补充星期显示（与设计稿一致） */
const weekdayText = computed(() => {
  const parts = inboundDate.value.split('-').map(Number)
  if (parts.length !== 3 || parts.some((n) => !Number.isFinite(n))) return ''
  const date = new Date(parts[0], parts[1] - 1, parts[2])
  return ['周日', '周一', '周二', '周三', '周四', '周五', '周六'][date.getDay()] || ''
})

/* 明细汇总：按单位小计 + 金额合计 */
const unitTotals = computed(() => {
  const map = new Map<string, number>()
  lines.value.forEach((line) => {
    const qty = Number(line.planQty)
    if (!Number.isFinite(qty) || qty <= 0) return
    const unit = unitLabel(line.unit)
    map.set(unit, (map.get(unit) || 0) + qty)
  })
  return Array.from(map, ([unit, qty]) => ({ unit, qty }))
})

const totalAmount = computed(() =>
  lines.value.reduce((sum, line) => {
    const qty = Number(line.planQty)
    const price = Number(line.unitPrice)
    if (!Number.isFinite(qty) || !Number.isFinite(price) || qty <= 0 || price <= 0) return sum
    return sum + qty * price
  }, 0)
)

function formatQty(value: number) {
  return value.toLocaleString('zh-CN', { maximumFractionDigits: 2 })
}

function formatAmount(value: number) {
  return value.toLocaleString('zh-CN', { minimumFractionDigits: 0, maximumFractionDigits: 2 })
}

function goBack() {
  const state = window.history.state as { back?: string } | null
  if (state?.back) {
    router.back()
  } else {
    router.replace('/wms')
  }
}

function goScan() {
  router.push('/wms/scan/inbound')
}

function today() {
  const d = new Date()
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(
    d.getDate()
  ).padStart(2, '0')}`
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
  if (target) warehouse.value = target
}

function openSupplier() {
  supplierOpen.value = true
  if (!suppliers.value.length) void searchSuppliers('')
}

async function searchSuppliers(keyword: string) {
  supplierLoading.value = true
  try {
    const res = await listSupplierOptions({
      pageNum: 1,
      pageSize: 50,
      status: '0',
      supplierName: keyword || undefined
    })
    suppliers.value = res.rows || []
  } catch {
    suppliers.value = []
  } finally {
    supplierLoading.value = false
  }
}

function onSupplierSelect(option: SheetOption) {
  supplier.value = suppliers.value.find((item) => item.supplierId === Number(option.id)) || null
}

function openMaterial() {
  materialOpen.value = true
  if (!materials.value.length) void searchMaterials('')
}

async function searchMaterials(keyword: string) {
  materialLoading.value = true
  try {
    const base = { pageNum: 1, pageSize: 50, status: '0' }
    if (!keyword) {
      const res = await listMaterialOptions(base)
      materials.value = res.rows || []
    } else {
      const [byCode, byName] = await Promise.all([
        listMaterialOptions({ ...base, materialCode: keyword }),
        listMaterialOptions({ ...base, materialName: keyword })
      ])
      const merged = new Map<number, WmsMaterialOption>()
      ;[...(byCode.rows || []), ...(byName.rows || [])].forEach((item) => {
        merged.set(item.materialId, item)
      })
      materials.value = Array.from(merged.values())
    }
  } catch {
    materials.value = []
  } finally {
    materialLoading.value = false
  }
}

function onMaterialSelect(option: SheetOption) {
  const target = materials.value.find((item) => item.materialId === Number(option.id))
  if (!target) return
  if (lines.value.some((line) => line.materialId === target.materialId)) {
    showToast('该物料已在明细中')
    return
  }
  lines.value.push({
    key: ++lineKey,
    materialId: target.materialId,
    materialCode: target.materialCode,
    materialName: target.materialName,
    specModel: target.specModel,
    unit: target.unit,
    isBatchManage: target.isBatchManage || '0',
    isExpiryManage: target.isExpiryManage || '0',
    planQty: '',
    batchNo: '',
    productionDate: '',
    unitPrice: ''
  })
}

function removeLine(index: number) {
  lines.value.splice(index, 1)
}

function validate(): string | null {
  if (orderType.value === '0' && !supplier.value) return '采购入库请选择供应商'
  if (!warehouse.value) return '请选择目标仓库'
  if (!inboundDate.value) return '请选择入库日期'
  if (!lines.value.length) return '请至少添加一条入库明细'
  for (let i = 0; i < lines.value.length; i++) {
    const line = lines.value[i]
    const qty = Number(line.planQty)
    if (!Number.isFinite(qty) || qty <= 0) return `第${i + 1}行：计划数量必须大于0`
    if (line.isBatchManage === '1' && !line.batchNo.trim()) {
      return `第${i + 1}行：该物料启用批次管理，批次号必填`
    }
    if (line.isExpiryManage === '1' && !line.productionDate) {
      return `第${i + 1}行：该物料启用效期管理，生产日期必填`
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
      title: oneStep ? '确认保存并入库？' : '确认保存并提交？',
      message: oneStep
        ? '保存后将立即完成入库并更新库存，无法再修改。'
        : '保存后将进入待收货，需在入库单详情中收货、上架。'
    })
  } catch {
    return
  }

  const payload = {
    orderType: orderType.value,
    supplierId: supplier.value?.supplierId,
    supplierName: supplier.value?.supplierName,
    warehouseId: target.warehouseId,
    warehouseName: target.warehouseName,
    inboundDate: inboundDate.value,
    remark: remark.value || undefined,
    detailList: lines.value.map((line) => ({
      materialId: line.materialId,
      materialCode: line.materialCode,
      materialName: line.materialName,
      specModel: line.specModel,
      unit: line.unit,
      planQty: Number(line.planQty),
      batchNo: line.batchNo.trim() || undefined,
      productionDate: line.productionDate || undefined,
      unitPrice: line.unitPrice === '' ? 0 : Number(line.unitPrice),
      isBatchManage: line.isBatchManage,
      isExpiryManage: line.isExpiryManage
    }))
  }

  submitting.value = true
  try {
    if (oneStep) {
      await saveAndReceiveInboundOrder(payload)
      showToast('入库成功，库存已更新')
    } else {
      await addInboundOrder(payload)
      showToast('已提交，进入待收货')
    }
    router.replace('/wms/inbound')
  } catch {
    // 请求拦截器已提示错误
  } finally {
    submitting.value = false
  }
}

onMounted(loadWarehouses)
</script>

<style scoped lang="scss">
/* 对齐设计稿 obsidian/wms-inbound-create-v1.html 的令牌口径 */
.inbound-create {
  --edop-color-primary-soft: rgba(110, 159, 232, 0.12);
  --edop-color-primary-line: rgba(110, 159, 232, 0.2);
  --edop-border: rgba(255, 255, 255, 0.08);
  --edop-dark-border: rgba(255, 255, 255, 0.08);
  --edop-dark-border-weak: rgba(255, 255, 255, 0.06);
  --edop-text-on-dark: #ffffff;
  --edop-text-on-dark-2: rgba(255, 255, 255, 0.62);
  --edop-text-on-dark-3: rgba(255, 255, 255, 0.42);
  --edop-text-on-dark-4: rgba(255, 255, 255, 0.26);
  --edop-text-1: #ffffff;
  --edop-text-2: rgba(255, 255, 255, 0.62);
  --edop-text-3: rgba(255, 255, 255, 0.42);
  --edop-radius-card: 14px;
  --edop-radius-inner: 11px;

  background: var(--edop-dark-bg);
  padding-bottom: calc(var(--edop-safe-area-bottom) + 96px);
}

/* 页头：返回 + 居中标题 + 扫码 */
.nav-bar {
  position: sticky;
  top: 0;
  z-index: 20;
  display: flex;
  align-items: center;
  gap: 4px;
  padding: calc(var(--edop-safe-area-top) + 5px) var(--edop-page-x) 5px;
  background: rgba(15, 20, 28, 0.94);
  -webkit-backdrop-filter: blur(16px);
  backdrop-filter: blur(16px);
}

.nav-back {
  flex: none;
  display: grid;
  place-items: center;
  width: 34px;
  height: 34px;
  margin-left: -4px;
  color: #ffffff;
  background: none;
  border: none;
  border-radius: 10px;
  transition:
    background var(--edop-duration) var(--edop-ease),
    transform var(--edop-duration) var(--edop-ease);
}

.nav-back :deep(svg) {
  width: 20px;
  height: 20px;
}

.nav-back:active {
  background: rgba(255, 255, 255, 0.07);
  transform: scale(0.94);
}

.nav-title {
  flex: 1;
  min-width: 0;
  margin: 0;
  overflow: hidden;
  font-size: 16px;
  font-weight: 500;
  line-height: 34px;
  color: #ffffff;
  text-align: center;
  letter-spacing: 0.3px;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.nav-scan {
  flex: none;
  display: inline-flex;
  align-items: center;
  gap: 3px;
  height: 28px;
  margin-right: -2px;
  padding: 0 8px 0 6px;
  font-family: inherit;
  font-size: var(--edop-font-sm);
  color: var(--edop-color-primary-lift);
  background: rgba(110, 159, 232, 0.1);
  border: 1px solid rgba(110, 159, 232, 0.2);
  border-radius: 9px;
}

.nav-scan :deep(svg) {
  width: 13px;
  height: 13px;
}

.nav-scan:active {
  opacity: 0.7;
}

.wms-content {
  gap: var(--edop-card-gap);
  padding: 8px var(--edop-page-x) 0;
}

.form-card {
  padding: 0;
  overflow: hidden;
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-card);
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);
}

.panel-head {
  display: flex;
  align-items: center;
  gap: 6px;
  padding: 7px var(--edop-card-pad);
  border-bottom: 1px solid rgba(255, 255, 255, 0.1);
}

.panel-title {
  display: flex;
  align-items: center;
  gap: 6px;
  margin: 0;
  font-size: var(--edop-font-md);
  font-weight: 500;
  line-height: 1.2;
  color: #ffffff;
}

.panel-title::before {
  flex: none;
  width: 3px;
  height: 14px;
  content: '';
  background: var(--edop-color-primary);
  border-radius: 2px;
}

.panel-head--success .panel-title::before {
  background: var(--edop-color-success);
}

.panel-sub {
  margin: 0;
  font-size: var(--edop-font-sm);
  line-height: 1.2;
  color: var(--edop-text-3);
}

.head-act {
  flex: none;
  display: inline-flex;
  align-items: center;
  gap: 3px;
  height: 24px;
  margin-right: -2px;
  margin-left: auto;
  padding: 0 8px 0 6px;
  font-family: inherit;
  font-size: var(--edop-font-sm);
  color: var(--edop-color-primary-lift);
  background: rgba(110, 159, 232, 0.1);
  border: 1px solid rgba(110, 159, 232, 0.18);
  border-radius: 8px;
}

.head-act :deep(svg) {
  width: 12px;
  height: 12px;
}

.head-act:active {
  opacity: 0.7;
}

/* 入库类型：4 格分段控件 */
.seg {
  display: flex;
  gap: 3px;
  margin: 7px var(--edop-card-pad) 0;
  padding: 3px;
  background: rgba(255, 255, 255, 0.04);
  border: 1px solid var(--edop-border-weak);
  border-radius: 10px;
}

.seg-btn {
  flex: 1;
  height: 29px;
  padding: 0 2px;
  font-family: inherit;
  font-size: var(--edop-font-sm);
  line-height: 1;
  color: var(--edop-text-2);
  white-space: nowrap;
  background: none;
  border: none;
  border-radius: 8px;
  transition: all var(--edop-duration) var(--edop-ease);
}

.seg-btn.on {
  font-weight: 500;
  color: #ffffff;
  background: rgba(110, 159, 232, 0.18);
  box-shadow: inset 0 0 0 1px rgba(110, 159, 232, 0.238);
}

.seg-btn:active {
  transform: scale(0.97);
}

/* 单据信息字段行 */
.fields {
  padding: 1px var(--edop-card-pad) 0;
}

.field-row {
  position: relative;
  display: flex;
  align-items: center;
  gap: 8px;
  width: 100%;
  min-height: 34px;
  padding: 4px 0;
  font-family: inherit;
  text-align: left;
  cursor: pointer;
  background: none;
  border: 0;
  border-bottom: 1px solid var(--edop-border-weak);
}

.field-row:last-child {
  border-bottom: none;
}

.field-label {
  flex: none;
  width: 62px;
  font-size: var(--edop-font-sm);
  line-height: 1.4;
  color: var(--edop-text-3);
}

.req {
  margin-left: 1px;
  font-style: normal;
  color: var(--edop-color-danger);
}

.field-value {
  flex: 1;
  min-width: 0;
  overflow: hidden;
  font-size: 13px;
  line-height: 1.45;
  color: rgba(255, 255, 255, 0.92);
  text-align: right;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.field-value.placeholder {
  color: var(--edop-text-4);
}

.tagline {
  margin-left: 4px;
  font-size: var(--edop-font-xs);
  color: var(--edop-text-3);
}

.field-arrow {
  flex: none;
  width: 12px;
  height: 12px;
  color: rgba(255, 255, 255, 0.22);
}

.field-input {
  flex: 1;
  min-width: 0;
  height: 100%;
  padding: 0;
  font-family: inherit;
  font-size: 13px;
  color: rgba(255, 255, 255, 0.92);
  text-align: right;
  background: none;
  border: none;
  outline: none;
}

.field-input::placeholder {
  color: var(--edop-text-4);
}

/* 日期行：显示 YYYY-MM-DD 周X，透明 date 控件覆盖触发原生选择器 */
.date-row {
  cursor: pointer;
}

.date-input {
  position: absolute;
  inset: 0;
  width: 100%;
  height: 100%;
  cursor: pointer;
  opacity: 0;
}

/* 入库方式结论条 */
.mode {
  margin: 0 calc(var(--edop-card-pad) * -1);
  padding: 5px var(--edop-card-pad) 6px;
  background: rgba(110, 159, 232, 0.06);
  border-top: 1px solid var(--edop-border-weak);
  border-bottom: 1px solid var(--edop-border-weak);
}

.mode-row {
  display: flex;
  align-items: center;
  gap: 5px;
  font-size: var(--edop-font-xs);
  line-height: 1.3;
  color: var(--edop-color-primary-lift);
}

.mode-ico {
  flex: none;
  width: 12px;
  height: 12px;
}

.mode-row b {
  font-weight: 500;
}

.mode-end {
  flex: none;
  margin-left: auto;
  color: var(--edop-text-3);
}

.mode-sub {
  margin: 3px 0 0 17px;
  font-size: 10px;
  line-height: 1.45;
  color: var(--edop-text-3);
}

/* 入库明细 */
.dlist {
  padding: 6px var(--edop-card-pad) 0;
}

.empty-line {
  margin: 10px 0 6px;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
  text-align: center;
}

.line-card {
  padding: 5px 8px 6px;
  background: rgba(255, 255, 255, 0.035);
  border: 1px solid rgba(255, 255, 255, 0.05);
  border-radius: 11px;
}

.line-card + .line-card {
  margin-top: 4px;
}

.line-head {
  display: flex;
  align-items: flex-start;
  gap: 6px;
}

.line-idx {
  flex: none;
  display: grid;
  place-items: center;
  width: 14px;
  height: 14px;
  margin-top: 1.5px;
  font-size: 9.5px;
  line-height: 1;
  color: var(--edop-text-3);
  background: rgba(255, 255, 255, 0.07);
  border-radius: 4px;
  font-variant-numeric: tabular-nums;
}

.line-title {
  display: flex;
  flex: 1;
  flex-direction: column;
  gap: 1px;
  min-width: 0;
}

.line-name {
  display: block;
  overflow: hidden;
  font-size: 13px;
  font-weight: 500;
  line-height: 1.35;
  color: #ffffff;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.line-code {
  display: block;
  overflow: hidden;
  font-size: 10px;
  line-height: 1.35;
  color: var(--edop-text-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.line-remove {
  flex: none;
  display: grid;
  place-items: center;
  width: 20px;
  height: 20px;
  margin: -2px -2px 0 0;
  padding: 0;
  color: rgba(255, 255, 255, 0.26);
  background: none;
  border: none;
  border-radius: 6px;
  transition: color var(--edop-duration) var(--edop-ease);
}

.line-remove :deep(svg) {
  width: 14px;
  height: 14px;
}

.line-remove:active {
  color: var(--edop-color-danger);
}

.line-grid {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 4px;
  margin-top: 4px;
}

.mini-field {
  display: flex;
  flex-direction: column;
  gap: 3px;
  min-width: 0;
}

.mini-field > span {
  display: flex;
  align-items: center;
  gap: 2px;
  font-size: 9.5px;
  line-height: 1.2;
  color: var(--edop-text-4);
}

.mini-box {
  position: relative;
  display: block;
}

.mini-box input {
  width: 100%;
  height: 30px;
  padding: 0 8px;
  font-family: inherit;
  font-size: var(--edop-font-sm);
  color: #ffffff;
  background: rgba(255, 255, 255, 0.05);
  border: 1px solid rgba(255, 255, 255, 0.07);
  border-radius: 8px;
  outline: none;
  color-scheme: dark;
  font-variant-numeric: tabular-nums;
}

.mini-box input:focus {
  background: rgba(110, 159, 232, 0.07);
  border-color: rgba(110, 159, 232, 0.45);
}

.mini-box input::-webkit-calendar-picker-indicator {
  opacity: 0.3;
  filter: invert(1);
}

.mini-box input::-webkit-inner-spin-button,
.mini-box input::-webkit-outer-spin-button {
  display: none;
  -webkit-appearance: none;
  appearance: none;
}

.mini-box input[type='number'] {
  -webkit-appearance: textfield;
  appearance: textfield;
}

/* 计划数量主视觉 + 内嵌单位 */
.mini-box.qty input {
  padding-right: 26px;
  font-size: var(--edop-font-md);
  font-weight: 600;
  letter-spacing: 0.2px;
}

.mini-unit {
  position: absolute;
  top: 50%;
  right: 8px;
  font-size: 10px;
  color: var(--edop-text-3);
  pointer-events: none;
  transform: translateY(-50%);
}

.add-line {
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 4px;
  width: 100%;
  height: 29px;
  margin: 4px 0 6px;
  font-family: inherit;
  font-size: var(--edop-font-sm);
  color: var(--edop-color-primary-lift);
  background: rgba(110, 159, 232, 0.06);
  border: 1px dashed rgba(110, 159, 232, 0.3);
  border-radius: 10px;
  transition: background var(--edop-duration) var(--edop-ease);
}

.add-line :deep(svg) {
  width: 13px;
  height: 13px;
}

.add-line:active {
  background: rgba(110, 159, 232, 0.12);
}

/* 卡底汇总条 */
.dsum {
  display: flex;
  align-items: center;
  gap: 6px;
  padding: 5px var(--edop-card-pad);
  font-size: var(--edop-font-xs);
  line-height: 1.3;
  color: var(--edop-text-3);
  border-top: 1px solid rgba(255, 255, 255, 0.1);
  font-variant-numeric: tabular-nums;
}

.dsum b {
  font-weight: 600;
  color: rgba(255, 255, 255, 0.78);
}

.dsum .s-dot {
  flex: none;
  width: 2px;
  height: 2px;
  background: rgba(255, 255, 255, 0.24);
  border-radius: 50%;
}

.dsum .s-amt {
  flex: none;
  margin-left: auto;
  font-size: var(--edop-font-sm);
  font-weight: 600;
  color: var(--edop-color-primary-lift);
}

/* 底栏 */
.action-bar {
  position: fixed;
  right: 0;
  bottom: 0;
  left: 0;
  z-index: 30;
  display: flex;
  align-items: center;
  gap: 8px;
  padding: 8px var(--edop-page-x) calc(var(--edop-safe-area-bottom) + 8px);
  background: linear-gradient(180deg, rgba(15, 20, 28, 0.86), rgba(15, 20, 28, 0.97));
  border-top: 1px solid rgba(255, 255, 255, 0.08);
  -webkit-backdrop-filter: blur(14px);
  backdrop-filter: blur(14px);
}

.bar-sum {
  display: flex;
  flex: none;
  flex-direction: column;
  gap: 1px;
  min-width: 0;
  padding-left: 2px;
}

.bar-sum .v {
  font-size: 13px;
  font-weight: 600;
  line-height: 1.2;
  color: #ffffff;
  font-variant-numeric: tabular-nums;
}

.bar-sum .k {
  font-size: 10px;
  line-height: 1.2;
  color: var(--edop-text-3);
}

.submit-btn {
  flex: 1;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  gap: 5px;
  height: 40px;
  font-family: inherit;
  font-size: var(--edop-font-md);
  font-weight: 500;
  color: #ffffff;
  background: linear-gradient(180deg, #86afec, #5d8edb);
  border: none;
  border-radius: 11px;
  box-shadow: 0 6px 16px rgba(110, 159, 232, 0.26);
  transition: transform var(--edop-duration) var(--edop-ease);
}

.submit-btn :deep(svg) {
  width: 15px;
  height: 15px;
}

.submit-btn:active {
  transform: scale(0.97);
}

.submit-btn:disabled {
  opacity: 0.5;
}
</style>
