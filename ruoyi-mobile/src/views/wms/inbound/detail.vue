<template>
  <div class="wms-page edop-dark-page" :class="{ 'has-action': actionType }">
    <PageHeader
      :title="order?.orderNo || '入库单详情'"
      subtitle="入库单详情"
      fallback="/wms/inbound"
    />

    <div class="wms-content">
      <AppState v-if="loading" type="loading" text="加载入库单" />
      <AppState v-else-if="error" type="error" :text="errorText" @retry="loadData()" />

      <template v-else-if="order">
        <section class="hero edop-panel">
          <div class="hero-top">
            <span class="wms-tag type-tag" :style="tagStyle(typeMeta(order.orderType))">
              {{ typeMeta(order.orderType).label }}
            </span>
            <span class="wms-tag" :style="tagStyle(statusMeta(order.status))">
              {{ statusMeta(order.status).label }}
            </span>
          </div>
          <h2 class="hero-no wms-mono">{{ order.orderNo }}</h2>
          <p class="hero-meta">
            <van-icon name="logistics" size="12" />
            <span>{{ order.warehouseName || '-' }}</span>
            <i class="mdot" />
            <span>{{ warehouseModeText }}</span>
          </p>
          <div class="kpis">
            <div class="kpi">
              <span>总数量</span>
              <b>{{ formatQty(order.totalQty) }}</b>
            </div>
            <div class="kpi">
              <span>已收货</span>
              <b :class="{ 't-primary': receivedTotal > 0 }">{{ formatQty(receivedTotal) }}</b>
            </div>
            <div class="kpi">
              <span>已上架</span>
              <b :class="{ 't-succ': putawayTotal > 0 }">{{ formatQty(putawayTotal) }}</b>
            </div>
          </div>
          <div class="steps">
            <span v-for="step in steps" :key="step.label" class="step-i" :class="step.cls">
              <i class="step-dot" />
              <span class="step-lb">{{ step.label }}</span>
            </span>
          </div>
        </section>

        <p class="notice" :class="{ warn: noticeWarn }">
          <van-icon name="info-o" size="13" />
          <span>{{ noticeText }}</span>
        </p>

        <section class="section edop-panel">
          <h2 class="sec-title">单据信息</h2>
          <div class="info-grid">
            <div class="info-cell">
              <span>供应商</span>
              <b>{{ order.supplierName || '-' }}</b>
            </div>
            <div class="info-cell">
              <span>目标仓库</span>
              <b>{{ order.warehouseName || '-' }}</b>
            </div>
            <div class="info-cell">
              <span>入库日期</span>
              <b>{{ order.inboundDate || '-' }}</b>
            </div>
            <div class="info-cell">
              <span>完成时间</span>
              <b>{{ order.completeDate || '-' }}</b>
            </div>
          </div>
        </section>

        <section class="section edop-panel">
          <div class="sec-head">
            <h2 class="sec-title">物料明细</h2>
            <span class="sec-count">{{ details.length }} 项</span>
          </div>
          <p v-if="!details.length" class="empty-inline">暂无物料明细</p>
          <div v-else class="detail-list">
            <div v-for="item in details" :key="item.detailId" class="detail-item">
              <div class="detail-head">
                <span class="detail-name">{{ item.materialName }}</span>
                <span v-if="pendingText(item)" class="detail-rem">{{ pendingText(item) }}</span>
                <span class="detail-qty">
                  {{ formatQty(item.planQty) }}
                  <small v-if="item.unit">{{ unitLabel(item.unit) }}</small>
                </span>
              </div>
              <p class="detail-code wms-mono">
                {{ item.materialCode }}
                <template v-if="item.specModel"> · {{ item.specModel }}</template>
              </p>
              <div class="detail-metrics">
                <div>
                  <span>计划</span>
                  <b>{{ formatQty(item.planQty) }}</b>
                </div>
                <div>
                  <span>已收</span>
                  <b>{{ formatQty(item.receivedQty) }}</b>
                </div>
                <div>
                  <span>已上架</span>
                  <b>{{ formatQty(item.putawayQty) }}</b>
                </div>
              </div>
              <div class="detail-foot">
                <span>
                  库位：{{
                    item.locationName ||
                    item.locationCode ||
                    (Number(item.putawayQty || 0) > 0 ? '默认库位' : '未上架')
                  }}
                </span>
                <span v-if="item.batchNo">批次：{{ item.batchNo }}</span>
              </div>
            </div>
          </div>
        </section>
      </template>
    </div>

    <div v-if="order && actionType" class="action-bar">
      <!-- 草稿单据：与 PC 状态 0 的「提交 / 删除」同口径（修改请在 PC 端） -->
      <template v-if="actionType === 'draft'">
        <div class="action-info">
          <span class="action-label">草稿单据</span>
          <span class="action-sub">修改单据内容请在 PC 端操作</span>
        </div>
        <button type="button" class="action-btn edop-btn edop-btn--md edop-btn--ghost" :disabled="submitting" @click="deleteDraft">
          删除
        </button>
        <button type="button" class="action-btn edop-btn edop-btn--lg edop-btn--success" :disabled="submitting" @click="submitDraft">
          {{ submitting ? '提交中...' : '提交' }}
        </button>
      </template>
      <template v-else>
        <div class="action-info">
          <span class="action-label">{{ actionType === 'receive' ? '待收货' : '待上架' }}</span>
          <span class="action-sub">{{ actionCount }} 行待处理</span>
        </div>
        <button type="button" class="action-btn edop-btn edop-btn--lg" :class="actionType === 'receive' ? 'edop-btn--success' : 'edop-btn--warning'" @click="openAction">
          {{ actionType === 'receive' ? '确认收货' : '确认上架' }}
        </button>
      </template>
    </div>

    <van-popup
      v-model:show="receiveOpen"
      position="bottom"
      round
      class="wms-sheet-popup"
      :style="{ maxHeight: '84vh' }"
    >
      <div class="sheet">
        <div class="sheet-head">
          <div>
            <h3 class="sheet-title">确认收货</h3>
            <p class="sheet-sub">{{ order?.orderNo }}</p>
          </div>
          <button type="button" class="sheet-close" @click="receiveOpen = false">
            <van-icon name="cross" size="16" />
          </button>
        </div>
        <div class="sheet-body">
          <p class="sheet-tip">
            填写本次实收数量；{{
              locationEnabled ? '全部收货后进入待上架' : '仓库级仓库收货后直接入库'
            }}。
          </p>
          <div v-for="line in receiveLines" :key="line.detailId" class="sheet-line">
            <div class="line-head">
              <span class="line-name">{{ line.materialName }}</span>
              <span v-if="line.batchNo" class="line-batch">批次 {{ line.batchNo }}</span>
            </div>
            <p class="line-code wms-mono">{{ line.materialCode }}</p>
            <div class="line-meta">
              <span>计划 {{ formatQty(line.planQty) }}</span>
              <span>已收 {{ formatQty(line.receivedQty) }}</span>
              <span class="line-remain">待收 {{ formatQty(line.remaining) }}</span>
            </div>
            <div class="line-input">
              <span>本次收货</span>
              <input
                v-model.number="line.qty"
                type="number"
                inputmode="decimal"
                min="0"
                :max="line.remaining"
              />
              <span class="line-unit">{{ unitLabel(line.unit) || '数量' }}</span>
              <button type="button" class="line-all" @click="line.qty = line.remaining">全部</button>
            </div>
          </div>
        </div>
        <div class="sheet-foot">
          <button type="button" class="sheet-btn edop-btn edop-btn--md edop-btn--ghost" @click="receiveOpen = false">取消</button>
          <button
            type="button"
            class="sheet-btn edop-btn edop-btn--md edop-btn--success"
            :disabled="submitting"
            @click="submitReceive"
          >
            {{ submitting ? '提交中...' : '提交收货' }}
          </button>
        </div>
      </div>
    </van-popup>

    <van-popup
      v-model:show="putawayOpen"
      position="bottom"
      round
      class="wms-sheet-popup"
      :style="{ maxHeight: '84vh' }"
    >
      <div class="sheet">
        <div class="sheet-head">
          <div>
            <h3 class="sheet-title">确认上架</h3>
            <p class="sheet-sub">{{ order?.orderNo }}</p>
          </div>
          <button type="button" class="sheet-close" @click="putawayOpen = false">
            <van-icon name="cross" size="16" />
          </button>
        </div>
        <div class="sheet-body">
          <div v-if="locationEnabled" class="sheet-location">
            <span>上架库位</span>
            <select v-model="putawayLocationId" class="location-select">
              <option value="">请选择库位</option>
              <option v-for="loc in locations" :key="loc.warehouseId" :value="loc.warehouseId">
                {{ loc.warehouseCode }}
                <template v-if="loc.warehouseName"> - {{ loc.warehouseName }}</template>
              </option>
            </select>
          </div>
          <p v-else class="sheet-tip">该仓库为仓库级管理，无需选择库位。</p>
          <div v-for="line in putawayLines" :key="line.detailId" class="sheet-line">
            <div class="line-head">
              <span class="line-name">{{ line.materialName }}</span>
              <span v-if="line.batchNo" class="line-batch">批次 {{ line.batchNo }}</span>
            </div>
            <p class="line-code wms-mono">{{ line.materialCode }}</p>
            <div class="line-meta">
              <span>已收 {{ formatQty(line.receivedQty) }}</span>
              <span>已上架 {{ formatQty(line.putawayQty) }}</span>
              <span class="line-remain">待上架 {{ formatQty(line.remaining) }}</span>
            </div>
            <div class="line-input">
              <span>本次上架</span>
              <input
                v-model.number="line.qty"
                type="number"
                inputmode="decimal"
                min="0"
                :max="line.remaining"
              />
              <span class="line-unit">{{ unitLabel(line.unit) || '数量' }}</span>
              <button type="button" class="line-all" @click="line.qty = line.remaining">全部</button>
            </div>
          </div>
        </div>
        <div class="sheet-foot">
          <button type="button" class="sheet-btn edop-btn edop-btn--md edop-btn--ghost" @click="putawayOpen = false">取消</button>
          <button
            type="button"
            class="sheet-btn edop-btn edop-btn--md edop-btn--warning"
            :disabled="submitting"
            @click="submitPutaway"
          >
            {{ submitting ? '提交中...' : '提交上架' }}
          </button>
        </div>
      </div>
    </van-popup>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { showConfirmDialog, showToast } from 'vant'
import PageHeader from '@/components/base/PageHeader.vue'
import AppState from '@/components/base/AppState.vue'
import {
  delInboundOrder,
  getInbound,
  getWarehouse,
  listLocations,
  putawayInbound,
  receiveInbound,
  submitInboundOrder,
  type WmsInboundOrder,
  type WmsInboundOrderDetail,
  type WmsLocation
} from '@/api/wms'
import { dictOf, inboundStatusMap, inboundTypeMap, unitLabel, type DictMeta } from '../dict'
import { tonePalette } from '@/utils/tone'
import { describeRequestError } from '@/utils/request'

interface ReceiveLine extends WmsInboundOrderDetail {
  remaining: number
  qty: number | string
}

interface PutawayLine extends WmsInboundOrderDetail {
  remaining: number
  qty: number | string
}

const route = useRoute()
const router = useRouter()
const orderId = String(route.params.orderId || '')

const order = ref<WmsInboundOrder | null>(null)
const loading = ref(true)
const error = ref(false)
const errorText = ref('入库单加载失败，请稍后重试')
const submitting = ref(false)

const locationEnabled = ref(false)
const warehouseModeKnown = ref(false)
const locations = ref<WmsLocation[]>([])

const receiveOpen = ref(false)
const receiveLines = ref<ReceiveLine[]>([])
const putawayOpen = ref(false)
const putawayLines = ref<PutawayLine[]>([])
const putawayLocationId = ref<number | ''>('')

const details = computed(() => order.value?.detailList || [])

const pendingReceiveLines = computed(() =>
  details.value.filter(
    (item) => Number(item.planQty || 0) - Number(item.receivedQty || 0) > 0
  )
)

const pendingPutawayLines = computed(() =>
  details.value.filter(
    (item) => Number(item.receivedQty || 0) - Number(item.putawayQty || 0) > 0
  )
)

const actionType = computed<'receive' | 'putaway' | 'draft' | ''>(() => {
  if (order.value?.status === '0') return 'draft'
  if (order.value?.status === '1' && pendingReceiveLines.value.length) return 'receive'
  if (order.value?.status === '2' && pendingPutawayLines.value.length) return 'putaway'
  return ''
})

const actionCount = computed(() =>
  actionType.value === 'receive'
    ? pendingReceiveLines.value.length
    : pendingPutawayLines.value.length
)

const receivedTotal = computed(() =>
  details.value.reduce((sum, item) => sum + (Number(item.receivedQty) || 0), 0)
)

const putawayTotal = computed(() =>
  details.value.reduce((sum, item) => sum + (Number(item.putawayQty) || 0), 0)
)

const warehouseModeText = computed(() => {
  if (!warehouseModeKnown.value) return '—'
  return locationEnabled.value ? '库位管理' : '仓库级管理'
})

/* 三段进度：已创建 → 已收货 → 已上架 */
const steps = computed(() => {
  const status = String(order.value?.status ?? '')
  const labels = ['已创建', '已收货', '已上架']
  let current = 0
  if (status === '1') current = 1
  else if (status === '2') current = 2
  else if (status === '3') current = 3
  else if (status === '4') current = -1
  return labels.map((label, idx) => {
    if (status === '3' || (current >= 0 && idx < current)) return { label, cls: 'done' }
    if (status === '4' && idx === 1) return { label, cls: 'rej' }
    if (current >= 0 && idx === current) return { label, cls: 'cur' }
    return { label, cls: '' }
  })
})

const noticeWarn = computed(() => String(order.value?.status) === '4')

const noticeText = computed(() => {
  const status = String(order.value?.status ?? '')
  if (status === '0') return '草稿单据 · 提交后进入待收货；修改单据内容请在 PC 端操作。'
  if (status === '1') return '待收货 · 逐行填写本次实收数量；全部收货后进入待上架。'
  if (status === '2') return '待上架 · 已收数量全部上架后，单据自动完成并计入库存。'
  if (status === '3') return '已完成 · 全部明细已收货并上架，库存已增加。'
  if (status === '4') return '已作废 · 该单据不再参与收货与上架。'
  return ''
})

function pendingText(item: WmsInboundOrderDetail) {
  const status = String(order.value?.status ?? '')
  if (status === '1') {
    const remain = Number(item.planQty || 0) - Number(item.receivedQty || 0)
    return remain > 0 ? `待收 ${formatQty(remain)}` : ''
  }
  if (status === '2') {
    const remain = Number(item.receivedQty || 0) - Number(item.putawayQty || 0)
    return remain > 0 ? `待上架 ${formatQty(remain)}` : ''
  }
  return ''
}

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

function toNumber(value: number | string) {
  return Number(value)
}

async function loadWarehouseMode() {
  const warehouseId = order.value?.warehouseId
  if (!warehouseId) {
    locationEnabled.value = false
    warehouseModeKnown.value = true
    return
  }
  try {
    const res = await getWarehouse(warehouseId)
    locationEnabled.value = res.data?.enableLocation === 1
    warehouseModeKnown.value = true
  } catch {
    warehouseModeKnown.value = false
  }
}

async function loadData(silent = false) {
  if (!silent) loading.value = true
  if (!silent) error.value = false
  try {
    const res = await getInbound(orderId)
    order.value = res.data || null
    await loadWarehouseMode()
  } catch (err) {
    if (!silent) {
      error.value = true
      errorText.value = describeRequestError(err, '入库单加载失败，请稍后重试').text
    }
  } finally {
    if (!silent) loading.value = false
  }
}

function openReceive() {
  receiveLines.value = pendingReceiveLines.value.map((item) => {
    const remaining = Number(item.planQty || 0) - Number(item.receivedQty || 0)
    return { ...item, remaining, qty: remaining }
  })
  receiveOpen.value = true
}

async function openPutaway() {
  if (!warehouseModeKnown.value) {
    await loadWarehouseMode()
    if (!warehouseModeKnown.value) {
      showToast('无法获取仓库库位模式，请稍后重试')
      return
    }
  }
  if (locationEnabled.value) {
    try {
      const res = await listLocations({
        pageNum: 1,
        pageSize: 999,
        warehouseId: order.value?.warehouseId,
        status: '0'
      })
      locations.value = res.rows || []
    } catch {
      locations.value = []
    }
    if (!locations.value.length) {
      showToast('该仓库暂无可用库位')
      return
    }
  }
  putawayLocationId.value = ''
  putawayLines.value = pendingPutawayLines.value.map((item) => {
    const remaining = Number(item.receivedQty || 0) - Number(item.putawayQty || 0)
    return { ...item, remaining, qty: remaining }
  })
  putawayOpen.value = true
}

function openAction() {
  if (actionType.value === 'receive') openReceive()
  else if (actionType.value === 'putaway') openPutaway()
}

function validateLines(
  lines: Array<{ qty: number | string; remaining: number; materialName: string }>,
  label: string
) {
  let hasValue = false
  for (const line of lines) {
    if (line.qty === '' || line.qty === null || line.qty === undefined) continue
    const qty = toNumber(line.qty)
    if (!Number.isFinite(qty)) {
      showToast('请输入有效数量')
      return false
    }
    if (qty < 0) {
      showToast('数量不能为负数')
      return false
    }
    if (qty > line.remaining + 0.000001) {
      showToast(`${line.materialName} ${label}数量不能超过待处理数量`)
      return false
    }
    if (qty > 0) hasValue = true
  }
  if (!hasValue) {
    showToast(`请填写${label}数量`)
    return false
  }
  return true
}

async function submitReceive() {
  if (submitting.value) return
  if (!validateLines(receiveLines.value, '收货')) return
  submitting.value = true
  let failed = false
  try {
    for (const line of receiveLines.value) {
      const qty = toNumber(line.qty)
      if (qty > 0) await receiveInbound(orderId, line.detailId, qty)
    }
  } catch {
    failed = true
  } finally {
    submitting.value = false
    receiveOpen.value = false
  }
  await loadData(true)
  if (!failed) showToast('收货成功')
}

async function submitPutaway() {
  if (submitting.value) return
  if (!validateLines(putawayLines.value, '上架')) return
  if (locationEnabled.value && !putawayLocationId.value) {
    showToast('请选择上架库位')
    return
  }
  submitting.value = true
  let failed = false
  try {
    for (const line of putawayLines.value) {
      const qty = toNumber(line.qty)
      if (qty > 0) {
        await putawayInbound(
          orderId,
          line.detailId,
          qty,
          locationEnabled.value ? putawayLocationId.value : null
        )
      }
    }
  } catch {
    failed = true
  } finally {
    submitting.value = false
    putawayOpen.value = false
  }
  await loadData(true)
  if (!failed) showToast('上架成功')
}

/* ===== 草稿单据：提交 / 删除（与 PC 状态 0 操作同口径） ===== */
async function submitDraft() {
  const item = order.value
  if (!item || submitting.value) return
  try {
    await showConfirmDialog({
      title: '确认提交',
      message: `确认提交入库单「${item.orderNo}」？提交后将进入待收货，无法再修改。`
    })
  } catch {
    return
  }
  submitting.value = true
  try {
    await submitInboundOrder(orderId)
    showToast('已提交，进入待收货')
    await loadData(true)
  } catch {
    // 请求层已统一提示
  } finally {
    submitting.value = false
  }
}

async function deleteDraft() {
  const item = order.value
  if (!item || submitting.value) return
  try {
    await showConfirmDialog({
      title: '确认删除',
      message: `确认删除入库单「${item.orderNo}」？删除后不可恢复。`
    })
  } catch {
    return
  }
  submitting.value = true
  try {
    await delInboundOrder(orderId)
    showToast('已删除')
    router.back()
  } catch {
    // 请求层已统一提示
  } finally {
    submitting.value = false
  }
}

async function handleScanEntry() {
  if (String(route.query.receive || '') !== '1') return
  await router.replace({ path: route.path, query: {} })
  if (order.value?.status === '1') {
    openReceive()
  } else if (order.value?.status === '2') {
    showToast('该单据已收货，请确认上架')
  } else {
    showToast('该单据当前状态不可收货')
  }
}

onMounted(async () => {
  await loadData()
  await handleScanEntry()
})
</script>

<style scoped lang="scss">
.hero {
  padding: var(--edop-card-pad);
}

.hero-top {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: var(--edop-space-12);
}

.hero-text {
  min-width: 0;
}

.hero-no {
  margin: 0;
  font-size: 18px;
  font-weight: 600;
  color: var(--edop-text-on-dark);
}

.hero-desc {
  display: flex;
  align-items: center;
  gap: var(--edop-card-gap);
  margin: 8px 0 0;
}

.type-tag {
  padding: 1px 7px;
}

.hero-hint {
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
}

.hero-qty {
  display: flex;
  align-items: baseline;
  gap: 6px;
  margin-top: var(--edop-section-gap);
  padding-top: var(--edop-space-12);
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
  border-top: 1px solid var(--edop-dark-border-weak);
}

.hero-qty b {
  font-size: 24px;
  font-weight: 600;
  color: var(--edop-text-on-dark);
  font-variant-numeric: tabular-nums;
}

.hero-top .wms-tag {
  height: 18px;
  padding: 0 6px;
  font-size: 10px;
  line-height: 18px;
  border-radius: 5px;
}

.hero-no {
  margin-top: 6px;
}

.hero-meta {
  display: flex;
  align-items: center;
  gap: 5px;
  margin: 4px 0 0;
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
}

.hero-meta .mdot {
  width: 2px;
  height: 2px;
  background: rgba(255, 255, 255, 0.24);
  border-radius: 50%;
}

.kpis {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 8px;
  margin-top: 8px;
  padding-top: 8px;
  border-top: 1px solid var(--edop-dark-border-weak);
}

.kpi {
  display: flex;
  flex-direction: column;
  gap: 2px;
  min-width: 0;
}

.kpi span {
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

.kpi b {
  font-size: 13px;
  font-weight: 600;
  color: var(--edop-text-on-dark);
  font-variant-numeric: tabular-nums;
}

.kpi b.t-primary {
  color: var(--edop-color-primary-lift);
}

.kpi b.t-succ {
  color: var(--edop-color-success);
}

.steps {
  display: flex;
  margin-top: 9px;
  padding-top: 8px;
  border-top: 1px solid var(--edop-dark-border-weak);
}

.step-i {
  position: relative;
  display: flex;
  flex: 1;
  flex-direction: column;
  align-items: center;
  gap: 3px;
}

.step-i::before,
.step-i::after {
  position: absolute;
  top: 4px;
  height: 1px;
  content: '';
  background: rgba(255, 255, 255, 0.08);
}

.step-i::before {
  right: 50%;
  left: 0;
}

.step-i::after {
  right: 0;
  left: 50%;
}

.step-i:first-child::before,
.step-i:last-child::after {
  display: none;
}

.step-dot {
  position: relative;
  z-index: 1;
  width: 9px;
  height: 9px;
  background: var(--edop-surface-2);
  border: 1px solid rgba(255, 255, 255, 0.14);
  border-radius: 50%;
}

.step-lb {
  font-size: 10px;
  line-height: 1.2;
  color: var(--edop-text-on-dark-4);
  white-space: nowrap;
}

.step-i.done .step-dot {
  background: var(--edop-color-primary);
  border-color: var(--edop-color-primary);
}

.step-i.done::before,
.step-i.done::after {
  background: rgba(110, 159, 232, 0.45);
}

.step-i.done .step-lb {
  color: var(--edop-text-on-dark-3);
}

.step-i.cur .step-dot {
  background: #fff;
  border-color: var(--edop-color-primary);
  box-shadow: 0 0 0 3px rgba(110, 159, 232, 0.18);
}

.step-i.cur .step-lb {
  font-weight: 600;
  color: var(--edop-text-on-dark);
}

.step-i.cur::before {
  background: rgba(110, 159, 232, 0.45);
}

.step-i.rej .step-dot {
  background: var(--edop-color-danger);
  border-color: var(--edop-color-danger);
}

.step-i.rej .step-lb {
  font-weight: 600;
  color: var(--edop-color-danger);
}

.notice {
  display: flex;
  align-items: flex-start;
  gap: 5px;
  margin: 0;
  padding: 7px 9px;
  font-size: 11px;
  line-height: 1.45;
  color: var(--edop-color-primary-lift);
  background: rgba(110, 159, 232, 0.07);
  border: 1px solid rgba(110, 159, 232, 0.18);
  border-radius: 10px;
}

.notice :deep(.van-icon) {
  flex: none;
  margin-top: 1px;
}

.notice.warn {
  color: #f3b8ad;
  background: rgba(228, 131, 117, 0.08);
  border-color: rgba(228, 131, 117, 0.2);
}

.detail-rem {
  flex: none;
  padding: 1px 5px;
  font-size: 9.5px;
  color: var(--edop-color-warning);
  background: rgba(221, 166, 92, 0.14);
  border-radius: 4px;
}

.section {
  padding: var(--edop-card-pad);
}

.sec-title {
  margin: 0;
  font-size: var(--edop-font-size-14);
  font-weight: 600;
  color: var(--edop-text-on-dark);
}

.sec-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
}

.sec-count {
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
}

.info-grid {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: var(--edop-space-12);
  margin-top: var(--edop-section-gap);
}

.info-cell {
  display: flex;
  flex-direction: column;
  gap: 3px;
  min-width: 0;
}

.info-cell span {
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

.info-cell b {
  overflow: hidden;
  font-size: var(--edop-font-size-12);
  font-weight: 500;
  color: var(--edop-text-on-dark);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.empty-inline {
  margin: var(--edop-space-12) 0 0;
  font-size: var(--edop-font-size-12);
  color: var(--edop-text-on-dark-3);
  text-align: center;
}

.detail-list {
  display: flex;
  flex-direction: column;
  gap: var(--edop-card-gap);
  margin-top: var(--edop-section-gap);
}

.detail-item {
  padding: var(--edop-card-pad);
  background: rgba(255, 255, 255, 0.035);
  border: 1px solid var(--edop-dark-border-weak);
  border-radius: var(--edop-radius-12);
}

.detail-head {
  display: flex;
  align-items: baseline;
  justify-content: space-between;
  gap: var(--edop-card-gap);
}

.detail-name {
  flex: 1;
  min-width: 0;
  overflow: hidden;
  font-size: 13px;
  font-weight: 500;
  color: var(--edop-text-on-dark);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.detail-qty {
  flex: none;
  font-size: 13px;
  font-weight: 600;
  color: var(--edop-color-primary-light-3);
  font-variant-numeric: tabular-nums;
}

.detail-qty small {
  font-size: 10px;
  font-weight: 400;
  color: var(--edop-text-on-dark-3);
}

.detail-code {
  margin: 4px 0 0;
  overflow: hidden;
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.detail-metrics {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: var(--edop-card-gap);
  margin-top: var(--edop-section-gap);
  padding: var(--edop-space-8) 0;
  border-top: 1px solid var(--edop-dark-border-weak);
  border-bottom: 1px solid var(--edop-dark-border-weak);
}

.detail-metrics div {
  display: flex;
  flex-direction: column;
  gap: 2px;
}

.detail-metrics span {
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

.detail-metrics b {
  font-size: var(--edop-font-size-12);
  font-weight: 600;
  color: var(--edop-text-on-dark);
  font-variant-numeric: tabular-nums;
}

.detail-foot {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: var(--edop-card-gap);
  margin-top: var(--edop-section-gap);
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
}

.detail-foot span {
  overflow: hidden;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.has-action {
  padding-bottom: calc(var(--edop-safe-area-bottom) + 92px);
}

.action-bar {
  position: fixed;
  right: 0;
  bottom: 0;
  left: 0;
  z-index: 30;
  display: flex;
  align-items: center;
  gap: var(--edop-space-12);
  padding: 10px var(--edop-space-16) calc(var(--edop-safe-area-bottom) + 10px);
  background: rgba(15, 20, 28, 0.94);
  border-top: 1px solid var(--edop-dark-border);
  -webkit-backdrop-filter: blur(18px);
  backdrop-filter: blur(18px);
}

.action-info {
  display: flex;
  flex: 1;
  flex-direction: column;
  gap: 2px;
  min-width: 0;
}

.action-label {
  font-size: var(--edop-font-size-12);
  font-weight: 500;
  color: var(--edop-text-on-dark);
}

.action-sub {
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
}

/* 底栏主按钮样式由公共类 edop-btn--lg/-success/-warning 提供，自有宽度靠右 */

.sheet {
  display: flex;
  flex-direction: column;
  max-height: 84vh;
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

.sheet-tip {
  margin: 0 0 10px;
  padding: 8px 10px;
  font-size: 10px;
  line-height: 1.5;
  color: var(--edop-color-primary-lift);
  background: var(--edop-color-primary-soft);
  border: 1px solid var(--edop-color-primary-line);
  border-radius: var(--edop-radius-8);
}

.sheet-location {
  display: flex;
  align-items: center;
  gap: var(--edop-card-gap);
  margin-bottom: 10px;
}

.sheet-location > span {
  flex: none;
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
}

.location-select {
  flex: 1;
  min-width: 0;
  height: 38px;
  padding: 0 10px;
  font-family: inherit;
  font-size: var(--edop-font-size-12);
  color: var(--edop-text-on-dark);
  background: rgba(255, 255, 255, 0.05);
  border: 1px solid var(--edop-dark-border);
  border-radius: var(--edop-radius-8);
  outline: none;
}

.location-select option {
  color: var(--edop-text-on-dark);
  background: #0c1729;
}

.sheet-line {
  padding: var(--edop-card-pad);
  background: rgba(255, 255, 255, 0.035);
  border: 1px solid var(--edop-dark-border-weak);
  border-radius: var(--edop-radius-12);
}

.sheet-line + .sheet-line {
  margin-top: var(--edop-section-gap);
}

.line-head {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: var(--edop-card-gap);
}

.line-name {
  flex: 1;
  min-width: 0;
  font-size: 13px;
  font-weight: 500;
  line-height: 1.4;
  word-break: break-word;
}

.line-batch {
  flex: none;
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
}

.line-code {
  margin: 3px 0 0;
  overflow: hidden;
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.line-meta {
  display: flex;
  flex-wrap: wrap;
  gap: 10px;
  margin-top: 8px;
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
}

.line-remain {
  color: var(--edop-color-warning);
}

.line-input {
  display: flex;
  align-items: center;
  gap: var(--edop-card-gap);
  margin-top: 10px;
  padding-top: 10px;
  border-top: 1px solid var(--edop-dark-border-weak);
}

.line-input > span:first-child {
  flex: none;
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
}

.line-input input {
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

.line-unit {
  flex: none;
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
}

.line-all {
  flex: none;
  padding: 5px 10px;
  font-family: inherit;
  font-size: 11px;
  color: var(--edop-color-primary-lift);
  background: var(--edop-color-primary-soft);
  border: 1px solid var(--edop-color-primary-line);
  border-radius: var(--edop-radius-circle);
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

/* 弹层按钮样式由公共类 edop-btn--lg/-block/-ghost/-success/-warning 提供 */
</style>
