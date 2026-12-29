<template>
  <div class="wms-page edop-dark-page has-action">
    <header class="nav-bar">
      <button type="button" class="nav-back" aria-label="返回" @click="goBack">
        <TileIcon name="i-back" />
      </button>
      <h1 class="nav-title">新增出库</h1>
      <button type="button" class="nav-scan" @click="goScan">
        <TileIcon name="i-scan-line" />
        扫码
      </button>
    </header>

    <div class="wms-content">
      <!-- 出库类型 -->
      <section class="card edop-panel">
        <div class="panel-head">
          <span class="g-bar" />
          <h2>出库类型</h2>
          <span class="head-spacer" />
          <span class="head-note head-note--req">必填</span>
        </div>
        <div class="type-grid">
          <button
            v-for="(meta, code) in partOutTypeMap"
            :key="code"
            type="button"
            class="type-i"
            :class="{ on: form.targetType === code }"
            @click="form.targetType = code"
          >
            <van-icon :name="typeIcons[code] || 'orders-o'" size="14" />
            {{ meta.label }}
          </button>
        </div>
      </section>

      <!-- 备件 -->
      <section class="card edop-panel">
        <div class="panel-head">
          <span class="g-bar" />
          <h2>备件</h2>
          <span class="head-spacer" />
          <span class="head-note head-note--req">必填</span>
        </div>
        <button type="button" class="pick" @click="openStockPicker">
          <span class="pick-ico">
            <van-icon name="gift-o" size="16" />
          </span>
          <span class="pick-main">
            <template v-if="form.partCode">
              <span class="pick-name">{{ form.partName }}</span>
              <span class="pick-meta wms-mono">
                {{ form.partCode }}
                <template v-if="form.warehouseName"> · {{ form.warehouseName }}</template>
              </span>
            </template>
            <template v-else>
              <span class="pick-name pick-name--ph">选择有库存的备件</span>
              <span class="pick-meta">仅显示有库存的备件</span>
            </template>
          </span>
          <van-icon class="pick-arrow" name="arrow" size="11" />
        </button>
        <div v-if="form.stockId" class="stock">
          <div class="stock-top">
            <span>现有库存 <b class="wms-mono">{{ form.currentStock }}</b> {{ unitLabel(form.unit) }}</span>
            <span class="sp" />
            <span v-if="form.warehouseName">{{ form.warehouseName }}</span>
          </div>
          <div class="stock-bar">
            <i :style="{ width: stockPercent + '%' }" />
          </div>
          <p class="stock-note">
            可用 {{ form.currentStock }} {{ unitLabel(form.unit) }} · 已被其他单据占用 0
            {{ unitLabel(form.unit) }}
          </p>
        </div>
        <div class="qty-row">
          <span class="qty-label">出库数量<em>*</em></span>
          <input
            v-model.number="form.quantity"
            class="qty-input wms-mono"
            type="number"
            inputmode="decimal"
            min="0.01"
            :max="maxQty"
            placeholder="0.00"
          />
          <span v-if="form.unit" class="qty-unit">{{ unitLabel(form.unit) }}</span>
          <button type="button" class="qty-all" @click="fillAllQty">全部</button>
        </div>
        <p v-if="form.stockId" class="qty-after">
          出库后剩余 {{ afterQty }} {{ unitLabel(form.unit) }}
        </p>
      </section>

      <!-- 领用信息 -->
      <section class="card edop-panel">
        <div class="panel-head">
          <span class="g-bar" />
          <h2>领用信息</h2>
          <span class="head-spacer" />
          <span class="head-note">自动带入</span>
        </div>
        <div class="field">
          <div class="field-flex">
            <span class="f-label">出库日期<em>*</em></span>
            <input v-model="form.operateDate" class="f-input" type="date" />
          </div>
        </div>
        <button type="button" class="field" @click="openReceiverPicker">
          <div class="field-flex">
            <span class="f-label">领用人<em>*</em></span>
            <span class="f-value" :class="{ ph: !form.receiver }">{{ form.receiver || '请选择领用人' }}</span>
            <van-icon class="f-arrow" name="arrow" size="11" />
          </div>
        </button>
        <button type="button" class="field" @click="openDeptPicker">
          <div class="field-flex">
            <span class="f-label">领用部门<em>*</em></span>
            <span class="f-value" :class="{ ph: !form.supplierOrDept }">{{ form.supplierOrDept || '请选择领用部门' }}</span>
            <van-icon class="f-arrow" name="arrow" size="11" />
          </div>
        </button>
        <div class="field field--block">
          <span class="f-label">备注</span>
          <textarea
            v-model="form.remark"
            rows="2"
            maxlength="200"
            placeholder="选填，如关联工单号或用途"
          />
        </div>
      </section>

      <p class="note">提交后立即扣减库存并生成出库单号，可在出库列表中查看</p>
    </div>

    <div class="action-bar">
      <div class="action-info">
        <span class="action-label">{{ stockFlowText }}</span>
        <span class="action-sub">提交后不可修改，请核对数量</span>
      </div>
      <button type="button" class="submit-btn" :disabled="submitting" @click="submit">
        {{ submitting ? '提交中...' : '提交出库' }}
      </button>
    </div>

    <OptionSheet
      v-model="pickerOpen"
      :title="pickerTitle"
      :options="pickerOptions"
      :loading="pickerLoading"
      searchable
      search-placeholder="搜索编号 / 名称"
      empty-text="暂无可选数据"
      @search="filterPicker"
      @select="onPickerSelect"
    />
  </div>
</template>

<script setup lang="ts">
import { computed, reactive, ref } from 'vue'
import { useRouter } from 'vue-router'
import { showToast } from 'vant'
import TileIcon from '@/components/base/TileIcon.vue'
import OptionSheet from '@/views/wms/components/OptionSheet.vue'
import { addPartOut, listPartStocks, type PartOutRecord, type PartStockRow } from '@/api/dms'
import { listFlowUsers, type FlowPickerUser } from '@/api/flow'
import { get, type ApiResult } from '@/utils/request'
import { partOutTypeMap } from '../dict'

interface PickerOption {
  id: number | string
  title: string
  subtitle?: string
  extra?: string
}

interface DeptRow {
  deptId: number
  deptName?: string
  status?: string
}

type PickerKind = '' | 'stock' | 'receiver' | 'dept'

const router = useRouter()

/** 纯展示映射：出库类型图标（不影响业务逻辑） */
const typeIcons: Record<string, string> = {
  '1': 'orders-o',
  '2': 'exchange',
  '3': 'delete-o',
  '4': 'replay'
}

const form = reactive<Partial<PartOutRecord>>({
  targetType: '',
  stockId: undefined,
  partId: undefined,
  partCode: '',
  partName: '',
  unit: '',
  warehouseName: '',
  currentStock: undefined,
  quantity: 1,
  operateDate: today(),
  receiver: '',
  supplierOrDept: '',
  deptId: undefined,
  remark: ''
})

const submitting = ref(false)

const maxQty = computed(() => (form.currentStock != null ? Number(form.currentStock) : undefined))

/** 出库后剩余（不足 0 按 0 展示） */
const afterQty = computed(() => {
  const stock = Number(form.currentStock) || 0
  const qty = Number(form.quantity)
  const used = Number.isFinite(qty) && qty > 0 ? qty : 0
  return Math.max(0, Number((stock - used).toFixed(2)))
})

/** 余量条视觉比例：接口无安全库存字段，以当前库存为基数，满格展示（避免除 0） */
const stockPercent = computed(() => {
  const stock = Number(form.currentStock) || 0
  return stock > 0 ? 100 : 0
})

/** 底栏库存流向文案 */
const stockFlowText = computed(() => {
  if (!form.stockId) return '提交后立即扣减库存'
  const unit = unitLabel(form.unit)
  const head = `库存 ${form.currentStock ?? 0} → ${afterQty.value}`
  return unit ? `${head} ${unit}` : head
})

function goBack() {
  const state = window.history.state as { back?: string } | null
  if (state?.back) {
    router.back()
  } else {
    router.replace('/dms/part')
  }
}

function goScan() {
  router.push('/dms/scan')
}

function fillAllQty() {
  form.quantity = maxQty.value ?? (Number(form.currentStock) || 0)
}

const pickerOpen = ref(false)
const pickerKind = ref<PickerKind>('')
const pickerTitle = ref('')
const pickerLoading = ref(false)
const pickerOptions = ref<PickerOption[]>([])
const pickerBaseOptions = ref<PickerOption[]>([])

function today() {
  const d = new Date()
  const p = (n: number) => String(n).padStart(2, '0')
  return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())}`
}

function unitLabel(unit?: string) {
  return unit || ''
}

function filterPicker(keyword: string) {
  const text = keyword.trim().toLowerCase()
  if (!text) {
    pickerOptions.value = pickerBaseOptions.value
    return
  }
  pickerOptions.value = pickerBaseOptions.value.filter((option) =>
    `${option.title} ${option.subtitle || ''} ${option.extra || ''}`.toLowerCase().includes(text)
  )
}

function openStockPicker() {
  pickerKind.value = 'stock'
  pickerTitle.value = '选择备件（仅显示有库存）'
  pickerLoading.value = true
  pickerOpen.value = true
  listPartStocks({ pageNum: 1, pageSize: 500, partName: '' })
    .then((res) => {
      const stocks = (res.rows || []).filter(
        (item) => item.currentStock != null && Number(item.currentStock) > 0
      )
      stockCache.value = stocks
      pickerBaseOptions.value = stocks.map((item) => ({
        id: item.stockId,
        title: `${item.partName}（${item.partCode || '-'}）`,
        subtitle: `库存 ${item.currentStock} ${item.unit || ''}`,
        extra: item.warehouseName || ''
      }))
      pickerOptions.value = pickerBaseOptions.value
    })
    .catch(() => {
      pickerBaseOptions.value = []
      pickerOptions.value = []
    })
    .finally(() => {
      pickerLoading.value = false
    })
}

function openReceiverPicker() {
  pickerKind.value = 'receiver'
  pickerTitle.value = '选择领用人'
  pickerLoading.value = true
  pickerOpen.value = true
  listFlowUsers('')
    .then((res) => {
      receiverCache.value = res.data || []
      pickerBaseOptions.value = receiverCache.value.map((user: FlowPickerUser) => ({
        id: user.userId,
        title: user.nickName || user.userName || String(user.userId),
        subtitle: [user.deptName, user.postName].filter(Boolean).join(' · '),
        extra: user.userName
      }))
      pickerOptions.value = pickerBaseOptions.value
    })
    .catch(() => {
      pickerBaseOptions.value = []
      pickerOptions.value = []
    })
    .finally(() => {
      pickerLoading.value = false
    })
}

function openDeptPicker() {
  pickerKind.value = 'dept'
  pickerTitle.value = '选择领用部门'
  pickerLoading.value = true
  pickerOpen.value = true
  get<DeptRow[]>('/system/dept/list')
    .then((res: ApiResult<DeptRow[]>) => {
      const list = (res.data || res.rows || []) as DeptRow[]
      pickerBaseOptions.value = list
        .filter((dept) => dept.status === '0' || !dept.status)
        .map((dept) => ({ id: dept.deptId, title: dept.deptName || String(dept.deptId) }))
      pickerOptions.value = pickerBaseOptions.value
    })
    .catch(() => {
      pickerBaseOptions.value = []
      pickerOptions.value = []
    })
    .finally(() => {
      pickerLoading.value = false
    })
}

function onPickerSelect(option: PickerOption) {
  pickerOpen.value = false
  if (pickerKind.value === 'stock') {
    // 从原始行数据回填（pickerBaseOptions 只带展示字段，数量需要真实库存）
    const hit = stockCache.value.find((item) => item.stockId === option.id)
    if (hit) applyStock(hit)
    return
  }
  if (pickerKind.value === 'receiver') {
    form.receiver = option.title
    // 选人自动带出部门（与 PC onReceiverPickerConfirm 同口径）；部门允许后续手动改
    const user = receiverCache.value.find((item) => item.userId === option.id)
    if (user?.deptName) {
      form.supplierOrDept = user.deptName
      if (user.deptId) form.deptId = user.deptId
    }
    return
  }
  if (pickerKind.value === 'dept') {
    form.supplierOrDept = option.title
    form.deptId = option.id as number
  }
}

const stockCache = ref<PartStockRow[]>([])
const receiverCache = ref<FlowPickerUser[]>([])

function applyStock(part: PartStockRow) {
  form.stockId = part.stockId
  form.partId = part.partId
  form.partCode = part.partCode || ''
  form.partName = part.partName || ''
  form.unit = part.unit || ''
  form.warehouseName = part.warehouseName || ''
  form.currentStock = Number(part.currentStock) || 0
  if (form.quantity != null && Number(form.quantity) > Number(form.currentStock)) {
    form.quantity = form.currentStock
  }
}

function submit() {
  if (!form.targetType) {
    showToast('请选择出库类型')
    return
  }
  if (!form.stockId) {
    showToast('请选择备件')
    return
  }
  const qty = Number(form.quantity)
  if (!Number.isFinite(qty) || qty <= 0) {
    showToast('出库数量必须大于 0')
    return
  }
  if (maxQty.value != null && qty > maxQty.value) {
    showToast(`出库数量不能大于库存数量（${maxQty.value}）`)
    return
  }
  if (!form.operateDate) {
    showToast('请选择出库日期')
    return
  }
  if (!form.receiver) {
    showToast('请选择领用人')
    return
  }
  if (!form.supplierOrDept) {
    showToast('请选择领用部门')
    return
  }

  submitting.value = true
  addPartOut({ ...form, quantity: qty })
    .then((res) => {
      showToast(res.msg || '出库成功')
      router.replace('/dms/part')
    })
    .catch(() => {
      // 请求层已统一提示
    })
    .finally(() => {
      submitting.value = false
    })
}
</script>

<style scoped lang="scss">
.has-action {
  padding-bottom: calc(var(--edop-safe-area-bottom) + 88px);
}

/* 页头：返回 + 居中标题 + 扫码（对齐设计稿 .navbar） */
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

/* 卡片（对齐 dms-part-create-v1 的 .blk） */
.card {
  overflow: hidden;
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-card);
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);
}

/* 对齐 dms-part-create-v1 的 .blk-head：gap 5px / padding 7px / 标题 font-sm */
.panel-head {
  display: flex;
  align-items: center;
  gap: 5px;
  padding: 7px var(--edop-card-pad);
  border-bottom: 1px solid rgba(255, 255, 255, 0.1);
}

.g-bar {
  flex: none;
  width: 3px;
  height: 14px;
  background: var(--edop-color-primary);
  border-radius: 2px;
}

.panel-head h2 {
  margin: 0;
  font-size: var(--edop-font-sm);
  font-weight: 500;
  line-height: 1.2;
  color: #fff;
}

.head-spacer {
  flex: 1;
}

.head-note {
  flex: none;
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

.head-note--req {
  color: var(--edop-color-danger);
}

/* 出库类型 2×2 图标格 */
.type-grid {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 5px;
  padding: 8px var(--edop-card-pad);
}

.type-i {
  display: flex;
  align-items: center;
  gap: 5px;
  height: 38px;
  padding: 0 8px;
  font-family: inherit;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
  text-align: left;
  background: rgba(255, 255, 255, 0.04);
  border: 1px solid transparent;
  border-radius: 9px;
  transition:
    color var(--edop-duration) var(--edop-ease),
    background var(--edop-duration) var(--edop-ease),
    border-color var(--edop-duration) var(--edop-ease);
}

.type-i.on {
  color: #fff;
  background: var(--edop-color-primary-soft);
  border-color: var(--edop-color-primary-line);
}

.type-i.on .van-icon {
  color: var(--edop-color-primary-lift);
}

/* 备件选择行 */
.pick {
  display: flex;
  align-items: center;
  gap: 7px;
  width: 100%;
  padding: 8px var(--edop-card-pad);
  font-family: inherit;
  text-align: left;
  background: none;
  border: none;
}

.pick:active {
  background: rgba(255, 255, 255, 0.035);
}

.pick-ico {
  flex: none;
  display: grid;
  place-items: center;
  width: 30px;
  height: 30px;
  color: var(--edop-color-primary-lift);
  background: rgba(110, 159, 232, 0.1);
  border-radius: var(--edop-radius-8);
}

.pick-main {
  flex: 1;
  min-width: 0;
}

.pick-name {
  display: block;
  overflow: hidden;
  font-size: var(--edop-font-base);
  font-weight: 500;
  line-height: 1.3;
  color: #fff;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.pick-name--ph {
  color: var(--edop-text-on-dark-4);
}

.pick-meta {
  display: block;
  margin-top: 1px;
  overflow: hidden;
  font-size: 10px;
  color: var(--edop-text-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.pick-arrow {
  flex: none;
  color: rgba(255, 255, 255, 0.24);
}

/* 库存信息 */
.stock {
  padding: 0 var(--edop-card-pad) 8px;
}

.stock-top {
  display: flex;
  align-items: center;
  gap: 4px;
  font-size: var(--edop-font-xs);
  color: var(--edop-text-3);
}

.stock-top b {
  font-weight: 600;
  color: #fff;
}

.stock-top .sp {
  flex: 1;
}

.stock-bar {
  height: 4px;
  margin-top: 5px;
  overflow: hidden;
  background: rgba(255, 255, 255, 0.08);
  border-radius: 2px;
}

.stock-bar i {
  display: block;
  height: 100%;
  background: var(--edop-color-success);
  border-radius: 2px;
}

.stock-note {
  margin: 3px 0 0;
  font-size: 9.5px;
  color: var(--edop-text-on-dark-4);
}

/* 数量行 */
.qty-row {
  display: flex;
  align-items: center;
  gap: 6px;
  padding: 8px var(--edop-card-pad);
  border-top: 1px solid var(--edop-dark-border-weak);
}

.qty-label {
  flex: none;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
}

.qty-label em {
  margin-left: 1px;
  font-style: normal;
  color: var(--edop-color-danger);
}

.qty-input {
  flex: 1;
  min-width: 0;
  height: 34px;
  padding: 0 9px;
  font-family: inherit;
  font-size: 19px;
  font-weight: 600;
  color: #fff;
  text-align: right;
  background: rgba(255, 255, 255, 0.04);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-8);
  outline: none;
  font-variant-numeric: tabular-nums;
}

.qty-unit {
  flex: none;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
}

.qty-all {
  flex: none;
  height: 26px;
  padding: 0 8px;
  font-family: inherit;
  font-size: var(--edop-font-xs);
  color: var(--edop-color-primary-lift);
  background: rgba(110, 159, 232, 0.1);
  border: 1px solid rgba(110, 159, 232, 0.2);
  border-radius: 7px;
}

.qty-all:active {
  opacity: 0.7;
}

.qty-after {
  margin: 0;
  padding: 0 var(--edop-card-pad) 8px;
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

/* 字段行（label 左 + 值右，内缩式分隔线） */
.field {
  position: relative;
  width: 100%;
  padding: 8px var(--edop-card-pad);
  font-family: inherit;
  text-align: left;
  background: none;
  border: none;
}

.field + .field::before {
  content: '';
  position: absolute;
  top: 0;
  left: var(--edop-card-pad);
  right: var(--edop-card-pad);
  height: 1px;
  background: var(--edop-dark-border-weak);
}

.field--block {
  display: block;
}

.field-flex {
  display: flex;
  align-items: center;
  gap: var(--edop-space-8);
}

.f-label {
  flex: none;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
}

.f-label em {
  margin-left: 1px;
  font-style: normal;
  color: var(--edop-color-danger);
}

.f-input {
  flex: 1;
  min-width: 0;
  height: 24px;
  padding: 0;
  font-family: inherit;
  font-size: var(--edop-font-sm);
  color: #fff;
  text-align: right;
  background: none;
  border: none;
  outline: none;
  color-scheme: dark;
}

.f-value {
  flex: 1;
  min-width: 0;
  overflow: hidden;
  font-size: var(--edop-font-sm);
  color: #fff;
  text-align: right;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.f-value.ph {
  color: var(--edop-text-on-dark-4);
}

.f-arrow {
  flex: none;
  color: rgba(255, 255, 255, 0.24);
}

.field--block .f-label {
  display: block;
}

.field--block textarea {
  width: 100%;
  min-height: 44px;
  margin-top: 5px;
  padding: 6px 8px;
  font-family: inherit;
  font-size: var(--edop-font-sm);
  line-height: 1.5;
  color: #fff;
  resize: none;
  outline: none;
  background: rgba(255, 255, 255, 0.04);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-8);
}

.field--block textarea::placeholder {
  color: var(--edop-text-on-dark-4);
}

.note {
  margin: 8px 2px 0;
  font-size: 10px;
  line-height: 1.5;
  color: rgba(255, 255, 255, 0.34);
}

.action-bar {
  position: fixed;
  right: 0;
  bottom: 0;
  left: 0;
  z-index: 30;
  display: flex;
  align-items: center;
  gap: 8px;
  padding: 9px var(--edop-page-x) calc(var(--edop-safe-area-bottom) + 22px);
  background: rgba(15, 20, 28, 0.94);
  border-top: 1px solid rgba(255, 255, 255, 0.07);
  -webkit-backdrop-filter: blur(20px);
  backdrop-filter: blur(20px);
}

.action-info {
  display: flex;
  flex: 1;
  flex-direction: column;
  gap: 2px;
  min-width: 0;
}

.action-label {
  font-size: var(--edop-font-sm);
  font-weight: 500;
  line-height: 1.3;
  color: #fff;
}

.action-sub {
  overflow: hidden;
  font-size: 10px;
  line-height: 1.3;
  color: rgba(255, 255, 255, 0.38);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.submit-btn {
  flex: none;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  height: 38px;
  padding: 0 16px;
  font-family: inherit;
  font-size: var(--edop-font-md);
  font-weight: 500;
  color: #ffffff;
  background: linear-gradient(180deg, #84cfa8, #5dbb8a);
  border: none;
  border-radius: 11px;
  box-shadow: 0 6px 16px rgba(93, 187, 138, 0.24);
  transition: transform var(--edop-duration) var(--edop-ease);
}

.submit-btn:active {
  transform: scale(0.97);
}

.submit-btn:disabled {
  opacity: 0.5;
}
</style>
