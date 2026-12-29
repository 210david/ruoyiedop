<template>
  <div class="wms-page edop-dark-page outbound-create has-footer">
    <header class="nav-bar">
      <button type="button" class="nav-back" aria-label="返回" @click="goBack">
        <TileIcon name="i-back" />
      </button>
      <h1 class="nav-title">新建出库</h1>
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
          <button type="button" class="field-row" @click="openWarehouse">
            <span class="field-label">出库仓库<i class="req">*</i></span>
            <span class="field-value" :class="{ placeholder: !warehouse }">
              {{ warehouse?.warehouseName || '请选择仓库' }}
              <span v-if="warehouse?.warehouseCode" class="tagline">{{ warehouse.warehouseCode }}</span>
            </span>
            <TileIcon class="field-arrow" name="i-arrow" />
          </button>

          <!-- 出库方式结论条：由出库仓库是否启用库位决定 -->
          <div v-if="warehouse" class="mode">
            <div class="mode-row">
              <TileIcon class="mode-ico" name="i-shield" />
              <span>出库方式 <b>{{ modeTitle }}</b></span>
              <span class="mode-end">{{ modeEnd }}</span>
            </div>
            <p class="mode-sub">{{ modeSub }}</p>
          </div>

          <label class="field-row date-row">
            <span class="field-label">出库日期<i class="req">*</i></span>
            <span class="field-value">{{ outboundDate }}<span class="tagline">{{ weekdayText }}</span></span>
            <TileIcon class="field-arrow" name="i-arrow" />
            <input v-model="outboundDate" class="date-input" type="date" aria-label="出库日期" />
          </label>

          <label class="field-row">
            <span class="field-label">备注</span>
            <input
              v-model="remark"
              class="field-input"
              type="text"
              placeholder="选填，如客户 / 领料单号"
            />
            <TileIcon class="field-arrow" name="i-arrow" />
          </label>
        </div>
      </section>

      <!-- 出库明细 -->
      <section class="form-card">
        <div class="panel-head">
          <h2 class="panel-title">出库明细</h2>
          <span class="panel-sub">{{ lines.length }} 项</span>
          <button type="button" class="head-act" @click="openInventory">
            <TileIcon name="i-plus" />
            从库存加
          </button>
        </div>

        <div class="dlist">
          <p v-if="!lines.length" class="empty-line">
            {{ warehouse ? '尚未添加出库明细' : '请先选择出库仓库，再从库存添加物料' }}
          </p>

          <div v-for="(line, index) in lines" :key="line.inventoryId" class="line-card">
            <div class="line-head">
              <span class="line-idx">{{ index + 1 }}</span>
              <div class="line-title">
                <span class="line-name">{{ line.materialName }}</span>
                <span class="line-code wms-mono">
                  {{ line.materialCode }}
                  <template v-if="line.specModel"> · {{ line.specModel }}</template>
                </span>
              </div>
              <button type="button" class="line-remove" aria-label="删除明细" @click="removeLine(index)">
                <TileIcon name="i-trash" />
              </button>
            </div>

            <div class="dmeta">
              <span>批次 <b>{{ line.batchNo || '—' }}</b></span>
              <span class="mdot" />
              <span>库位 <b>{{ line.locationName || line.locationCode || '—' }}</b></span>
              <span class="mdot" />
              <span>可用 <b>{{ formatQty(line.availableQty) }}{{ line.unit ? ` ${unitLabel(line.unit)}` : '' }}</b></span>
            </div>

            <div class="qrow">
              <span class="qlabel">出库数量<i class="req">*</i></span>
              <span class="dbox qty">
                <input
                  v-model="line.planQty"
                  type="number"
                  inputmode="decimal"
                  min="0"
                  :max="line.availableQty"
                  placeholder="0"
                  aria-label="出库数量"
                />
                <span v-if="unitLabel(line.unit)" class="dunit">{{ unitLabel(line.unit) }}</span>
              </span>
              <button type="button" class="qall" @click="fillAll(line)">全部</button>
            </div>

            <div class="usage">
              <span class="ubar">
                <i :class="{ warn: isLowRemaining(line) }" :style="{ width: `${usagePercent(line)}%` }" />
              </span>
              <span class="utxt" :class="{ warn: isLowRemaining(line) }">
                <template v-if="isLowRemaining(line)">
                  出库后仅剩 <b>{{ remainingText(line) }}</b>
                </template>
                <template v-else>
                  出库后剩余 <b>{{ remainingText(line) }}</b>
                </template>
              </span>
            </div>
          </div>

          <button type="button" class="add-line" @click="openInventory">
            <TileIcon name="i-plus" />
            从库存添加物料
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
          <span v-if="lowRemainingCount > 0" class="s-flag">
            <TileIcon name="i-alert" />
            {{ lowRemainingCount }} 项余量偏低
          </span>
        </div>
      </section>
    </div>

    <div class="action-bar">
      <div class="bar-sum">
        <span class="v">{{ lines.length }} 项 · {{ locationCount }} 库位</span>
        <span class="k">{{ modeTitle }}</span>
      </div>
      <button type="button" class="submit-btn" :disabled="submitting" @click="submit">
        <TileIcon name="i-check" />
        {{ submitting ? '提交中...' : submitText }}
      </button>
    </div>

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
      title="从库存添加"
      :options="inventoryOptions"
      :loading="inventoryLoading"
      searchable
      search-placeholder="物料编码 / 名称 / 批次"
      @search="searchInventory"
      @select="onInventorySelect"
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

/* 出库方式结论条：待拣货并锁定 / 立即出库 */
const modeTitle = computed(() =>
  warehouse.value && warehouse.value.enableLocation !== 1 ? '立即出库' : '待拣货并锁定'
)

const modeEnd = computed(() =>
  warehouse.value && warehouse.value.enableLocation !== 1 ? '仓库级管理' : '该仓启用库位'
)

const modeSub = computed(() =>
  warehouse.value && warehouse.value.enableLocation !== 1
    ? '提交后立即出库并扣减库存'
    : '提交后进入待拣货，所选库存先锁定不扣减，拣货完成即出库扣减'
)

/* 出库日期补充星期显示 */
const weekdayText = computed(() => {
  const parts = outboundDate.value.split('-').map(Number)
  if (parts.length !== 3 || parts.some((n) => !Number.isFinite(n))) return ''
  const date = new Date(parts[0], parts[1] - 1, parts[2])
  return ['周日', '周一', '周二', '周三', '周四', '周五', '周六'][date.getDay()] || ''
})

/* 明细汇总：按单位小计、库位数、余量偏低项数 */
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

const locationCount = computed(() => {
  const keys = new Set<string>()
  lines.value.forEach((line) => {
    const key = String(line.locationId ?? line.locationCode ?? line.locationName ?? 'default')
    keys.add(key)
  })
  return keys.size
})

function usagePercent(line: OutboundLine) {
  const available = Number(line.availableQty)
  const qty = Number(line.planQty)
  if (!Number.isFinite(available) || available <= 0 || !Number.isFinite(qty) || qty <= 0) return 0
  return Math.min(100, Math.max(0, (qty / available) * 100))
}

function isLowRemaining(line: OutboundLine) {
  const qty = Number(line.planQty)
  if (!Number.isFinite(qty) || qty <= 0) return false
  return usagePercent(line) >= 90
}

function remainingText(line: OutboundLine) {
  const available = Number(line.availableQty) || 0
  const qty = Number(line.planQty)
  const remaining = Math.max(0, available - (Number.isFinite(qty) && qty > 0 ? qty : 0))
  const unit = unitLabel(line.unit)
  return `${formatQty(remaining)}${unit ? ` ${unit}` : ''}`
}

const lowRemainingCount = computed(() => lines.value.filter((line) => isLowRemaining(line)).length)

function fillAll(line: OutboundLine) {
  line.planQty = Number(line.availableQty) || 0
}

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

function goBack() {
  const state = window.history.state as { back?: string } | null
  if (state?.back) {
    router.back()
  } else {
    router.replace('/wms')
  }
}

function goScan() {
  router.push('/wms/scan/outbound')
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
/* 对齐设计稿 obsidian/wms-outbound-create-v1.html：出库语义使用橙色系 */
.outbound-create {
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

  --out-accent: #e4b174;
  --out-accent-soft: rgba(221, 166, 92, 0.12);
  --out-accent-line: rgba(221, 166, 92, 0.22);

  background: var(--edop-dark-bg);
  padding-bottom: calc(var(--edop-safe-area-bottom) + 96px);
}

/* 页头：返回 + 居中标题 + 扫码（橙色系） */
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
  color: var(--out-accent);
  background: var(--out-accent-soft);
  border: 1px solid var(--out-accent-line);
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
  background: var(--edop-color-warning);
  border-radius: 2px;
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
  color: var(--out-accent);
  background: var(--out-accent-soft);
  border: 1px solid rgba(221, 166, 92, 0.2);
  border-radius: 8px;
}

.head-act :deep(svg) {
  width: 12px;
  height: 12px;
}

.head-act:active {
  opacity: 0.7;
}

/* 出库类型：4 格分段控件 */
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
  background: rgba(221, 166, 92, 0.18);
  box-shadow: inset 0 0 0 1px rgba(221, 166, 92, 0.252);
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

/* 出库方式结论条（橙色） */
.mode {
  margin: 0 calc(var(--edop-card-pad) * -1);
  padding: 5px var(--edop-card-pad) 6px;
  background: rgba(221, 166, 92, 0.06);
  border-top: 1px solid var(--edop-border-weak);
  border-bottom: 1px solid var(--edop-border-weak);
}

.mode-row {
  display: flex;
  align-items: center;
  gap: 5px;
  font-size: var(--edop-font-xs);
  line-height: 1.3;
  color: var(--out-accent);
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

/* 出库明细 */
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
  padding: 5px 8px 7px;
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
  margin-top: 1px;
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

/* 批次 / 库位 / 可用量 约束信息 */
.dmeta {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 7px;
  margin: 4px 0 0 20px;
  font-size: 10px;
  line-height: 1.35;
  color: var(--edop-text-3);
  font-variant-numeric: tabular-nums;
}

.dmeta b {
  font-weight: 500;
  color: rgba(255, 255, 255, 0.78);
}

.dmeta .mdot {
  flex: none;
  width: 2px;
  height: 2px;
  background: rgba(255, 255, 255, 0.2);
  border-radius: 50%;
}

/* 出库数量行 */
.qrow {
  display: flex;
  align-items: center;
  gap: 6px;
  margin-top: 5px;
}

.qlabel {
  flex: none;
  width: 52px;
  font-size: 10px;
  color: var(--edop-text-4);
}

.dbox {
  position: relative;
  flex: 1;
  min-width: 0;
}

.dbox input {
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

.dbox input:focus {
  background: rgba(221, 166, 92, 0.07);
  border-color: rgba(221, 166, 92, 0.45);
}

.dbox input::-webkit-inner-spin-button,
.dbox input::-webkit-outer-spin-button {
  display: none;
  -webkit-appearance: none;
  appearance: none;
}

.dbox input[type='number'] {
  -webkit-appearance: textfield;
  appearance: textfield;
}

.dbox.qty input {
  padding-right: 26px;
  font-size: var(--edop-font-md);
  font-weight: 600;
  letter-spacing: 0.2px;
}

.dunit {
  position: absolute;
  top: 50%;
  right: 8px;
  font-size: 10px;
  color: var(--edop-text-3);
  pointer-events: none;
  transform: translateY(-50%);
}

.qall {
  flex: none;
  height: 26px;
  padding: 0 7px;
  font-family: inherit;
  font-size: 10px;
  color: var(--edop-color-primary-lift);
  background: rgba(110, 159, 232, 0.12);
  border: 1px solid rgba(110, 159, 232, 0.2);
  border-radius: 7px;
}

.qall:active {
  opacity: 0.7;
}

/* 占用条 + 出库后余量 */
.usage {
  display: flex;
  align-items: center;
  gap: 6px;
  margin: 5px 0 0 52px;
}

.ubar {
  flex: 1;
  height: 3px;
  overflow: hidden;
  background: rgba(255, 255, 255, 0.09);
  border-radius: 2px;
}

.ubar i {
  display: block;
  height: 100%;
  background: linear-gradient(90deg, #86afec, #8cb6f0);
  border-radius: 2px;
  transition: width var(--edop-duration) var(--edop-ease);
}

.ubar i.warn {
  background: linear-gradient(90deg, #d09a5c, #e4b174);
}

.utxt {
  flex: none;
  font-size: 9.5px;
  line-height: 1.2;
  color: var(--edop-text-3);
  font-variant-numeric: tabular-nums;
}

.utxt b {
  font-weight: 500;
  color: rgba(255, 255, 255, 0.72);
}

.utxt.warn b {
  color: var(--out-accent);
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

.dsum .s-flag {
  flex: none;
  display: inline-flex;
  align-items: center;
  gap: 3px;
  margin-left: auto;
  font-size: 10px;
  color: var(--out-accent);
}

.dsum .s-flag :deep(svg) {
  width: 11px;
  height: 11px;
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
  color: var(--out-accent);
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
  background: linear-gradient(180deg, #dda65c, #ce995d);
  border: none;
  border-radius: 11px;
  box-shadow: 0 6px 16px rgba(221, 166, 92, 0.24);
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
