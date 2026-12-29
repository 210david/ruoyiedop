<template>
  <div class="wms-page move-detail-page edop-dark-page">
    <PageHeader title="调拨单" :subtitle="order ? order.moveNo : ''" fallback="/wms/move">
      <template #extra>
        <button
          v-if="order && canDelete"
          type="button"
          class="ph-del"
          :disabled="acting"
          @click="onDelete"
        >
          <TileIcon name="i-trash" />
          删除
        </button>
      </template>
    </PageHeader>

    <div class="wms-content">
      <AppState v-if="loading" type="loading" text="加载调拨单" />
      <AppState v-else-if="error" type="error" :text="errorText" @retry="loadDetail" />

      <template v-else-if="order">
        <!-- 头图卡：类型/状态 + 单号 + 申请信息 + 路线 + 步骤 -->
        <section class="hero">
          <div class="hero-top">
            <span class="tag tag-primary">调拨移库</span>
            <span class="tag hero-status" :style="tagStyle(statusMeta(order.status))">
              {{ statusMeta(order.status).label }}
            </span>
          </div>

          <p class="hero-no wms-mono">{{ order.moveNo }}</p>

          <p class="hero-meta">
            <van-icon name="user-o" class="hero-meta-ico" />
            <span>{{ order.createBy || '-' }} 申请 · {{ order.createTime || '-' }}</span>
          </p>

          <div class="mv-route">
            <div class="rt-side">
              <span class="rt-cap">源仓库</span>
              <span class="rt-wh">{{ order.fromWarehouseName || '-' }}</span>
              <span class="rt-loc wms-mono">{{ order.fromLocationName || '未指定库位' }}</span>
            </div>
            <div class="rt-mid">
              <svg viewBox="0 0 46 10" aria-hidden="true">
                <path d="M1 5h32" stroke-dasharray="3 3" opacity="0.5" />
                <path d="M33 1.6 39 5l-6 3.4" />
              </svg>
              <span class="rt-qty">{{ qtyText }}</span>
            </div>
            <div class="rt-side right">
              <span class="rt-cap">目标仓库</span>
              <span class="rt-wh">{{ order.toWarehouseName || '-' }}</span>
              <span class="rt-loc wms-mono">{{ order.toLocationName || '未指定库位' }}</span>
            </div>
          </div>

          <div class="steps">
            <span v-for="step in steps" :key="step.label" class="step" :class="step.state">
              <span class="step-dot"></span>
              <span class="step-label">{{ step.label }}</span>
            </span>
          </div>
        </section>

        <!-- 状态提示条 -->
        <p v-if="statusNote(order.status)" class="notice" :class="noticeTone">
          <TileIcon class="notice-ico" name="i-info" />
          <span>{{ statusNote(order.status) }}</span>
        </p>

        <!-- 物料信息 -->
        <section class="card">
          <div class="panel-head">
            <h2 class="panel-title">物料信息</h2>
          </div>
          <div class="info-grid">
            <div class="info-cell wide">
              <span>物料名称</span>
              <b>{{ order.materialName || '-' }}</b>
            </div>
            <div class="info-cell">
              <span>物料编码</span>
              <b class="wms-mono">{{ order.materialCode || '-' }}</b>
            </div>
            <div class="info-cell">
              <span>批次</span>
              <b>{{ order.batchNo || '-' }}</b>
            </div>
            <div class="info-cell">
              <span>调拨数量</span>
              <b>{{ qtyText }}</b>
            </div>
            <div class="info-cell">
              <span>计量单位</span>
              <b>{{ order.unit || '-' }}</b>
            </div>
          </div>
        </section>

        <!-- 审批信息 -->
        <section class="card">
          <div class="panel-head">
            <h2 class="panel-title">审批信息</h2>
          </div>
          <div class="info-grid">
            <div class="info-cell">
              <span>申请人</span>
              <b>{{ order.createBy || '-' }}</b>
            </div>
            <div class="info-cell">
              <span>申请时间</span>
              <b>{{ order.createTime || '-' }}</b>
            </div>
            <div class="info-cell">
              <span>审批人</span>
              <b>{{ order.approveBy || order.approverName || '-' }}</b>
            </div>
            <div class="info-cell">
              <span>审批时间</span>
              <b>{{ order.approveTime || '-' }}</b>
            </div>
          </div>
          <div v-if="order.approveOpinion" class="txt-row">
            <span>审批意见</span>
            <p>{{ order.approveOpinion }}</p>
          </div>
          <div v-if="order.remark" class="txt-row">
            <span>备注</span>
            <p>{{ order.remark }}</p>
          </div>
        </section>

        <!-- 操作记录 -->
        <section class="card">
          <div class="panel-head">
            <h2 class="panel-title">操作记录</h2>
            <span class="panel-sub">{{ records.length }} 条</span>
          </div>
          <div class="tl">
            <div v-for="(rec, index) in records" :key="`${rec.title}-${index}`" class="tl-row">
              <span class="tl-axis">
                <i class="tl-dot" :class="{ on: index === 0, danger: rec.tone === 'danger' }"></i>
                <i class="tl-line"></i>
              </span>
              <span class="tl-main">
                <span class="tl-t"><b>{{ rec.title }}</b> · {{ rec.operator }}</span>
                <p v-if="rec.note" class="tl-m">{{ rec.note }}</p>
              </span>
              <span class="tl-time">{{ rec.time }}</span>
            </div>
          </div>
        </section>
      </template>
    </div>

    <!-- 底部动作条：按状态显示（动作口径与列表页一致） -->
    <div v-if="order && actionBarVisible" class="action-bar">
      <div class="action-info">
        <b>{{ statusMeta(order.status).label }}</b>
        <span>{{ actionNote }}</span>
      </div>
      <button
        v-if="order.status === '0'"
        type="button"
        class="edop-btn edop-btn--md edop-btn--reject"
        :disabled="acting"
        @click="openApprove"
      >
        驳回
      </button>
      <button
        v-if="order.status === '0'"
        type="button"
        class="edop-btn edop-btn--md edop-btn--primary"
        :disabled="acting"
        @click="openApprove"
      >
        通过
      </button>
      <button
        v-if="order.status === '1'"
        type="button"
        class="edop-btn edop-btn--md edop-btn--ghost"
        :disabled="acting"
        @click="onVoid"
      >
        作废
      </button>
      <button
        v-if="order.status === '1'"
        type="button"
        class="edop-btn edop-btn--md edop-btn--primary"
        :disabled="acting"
        @click="onExecute"
      >
        执行调拨
      </button>
    </div>

    <ApprovalSheet
      v-model="approveOpen"
      title="调拨审批"
      :subtitle="order ? `${order.moveNo} · ${order.materialName || ''}` : ''"
      :loading="acting"
      @submit="onApprovalSubmit"
    />
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { showConfirmDialog, showToast } from 'vant'
import PageHeader from '@/components/base/PageHeader.vue'
import AppState from '@/components/base/AppState.vue'
import TileIcon from '@/components/base/TileIcon.vue'
import ApprovalSheet from '@/views/wms/components/ApprovalSheet.vue'
import {
  approveMoveOrder,
  delMoveOrder,
  executeMoveOrder,
  getMoveOrder,
  rejectMoveOrder,
  voidMoveOrder,
  type WmsMoveOrder
} from '@/api/wms'
import { describeRequestError } from '@/utils/request'
import { moveStatusMap, type DictMeta } from '../dict'

type StepState = 'done' | 'cur' | 'rej' | ''
type RecordTone = 'primary' | 'danger' | 'default'

interface MoveRecord {
  title: string
  operator: string
  time: string
  note?: string
  tone?: RecordTone
}

const route = useRoute()
const router = useRouter()

const loading = ref(true)
const error = ref(false)
const errorText = ref('调拨单加载失败，请稍后重试')
const order = ref<WmsMoveOrder | null>(null)
const acting = ref(false)
const approveOpen = ref(false)

function tagStyle(meta: DictMeta) {
  const palette: Record<string, { color: string; background: string }> = {
    warning: { color: 'var(--edop-color-warning)', background: 'rgba(221, 166, 92, 0.14)' },
    primary: { color: 'var(--edop-color-primary-lift)', background: 'rgba(110, 159, 232, 0.14)' },
    success: { color: 'var(--edop-color-success)', background: 'rgba(93, 187, 138, 0.14)' },
    danger: { color: 'var(--edop-color-danger)', background: 'rgba(228, 131, 117, 0.14)' },
    neutral: { color: 'var(--edop-text-2)', background: 'rgba(255, 255, 255, 0.08)' }
  }
  return palette[meta.tone] || palette.neutral
}

function statusMeta(code?: string) {
  return moveStatusMap[String(code)] || { label: '-', tone: 'neutral' as const }
}

function statusNote(code?: string) {
  const notes: Record<string, string> = {
    '0': '审批通过后才可执行移库',
    '1': '已批准，等待仓管执行移库',
    '2': '移库已完成，库存已扣减/转入',
    '3': '单据已作废',
    '4': '审批驳回，单据终止'
  }
  return notes[String(code)] || ''
}

function formatQty(value?: number | string) {
  const num = Number(value)
  if (!Number.isFinite(num)) return '0'
  return num.toLocaleString('zh-CN', { maximumFractionDigits: 2 })
}

const unitText = computed(() => {
  const unit = order.value?.unit
  if (!unit) return ''
  return /^\d+(\.\d+)?$/.test(String(unit)) ? '' : String(unit)
})

const qtyText = computed(() => {
  const qty = formatQty(order.value?.moveQty)
  return unitText.value ? `${qty} ${unitText.value}` : qty
})

const steps = computed(() => {
  const status = String(order.value?.status)
  let states: StepState[] = ['', '', '']
  if (status === '4') {
    states = ['done', 'rej', '']
  } else if (status === '2') {
    states = ['done', 'done', 'done']
  } else if (status === '1') {
    states = ['done', 'done', 'cur']
  } else if (status === '0') {
    states = ['done', 'cur', '']
  } else if (status === '3') {
    states = ['done', order.value?.approveTime ? 'done' : '', '']
  }
  return ['提交', '审批', '执行'].map((label, index) => ({ label, state: states[index] }))
})

const noticeTone = computed(() => {
  const status = String(order.value?.status)
  if (status === '2') return 'ok'
  if (status === '3' || status === '4') return 'warn'
  return ''
})

const canDelete = computed(() => {
  return !!order.value && ['0', '3', '4'].includes(String(order.value.status))
})

const records = computed<MoveRecord[]>(() => {
  const o = order.value
  if (!o) return []
  const status = String(o.status)
  const list: MoveRecord[] = []

  if (status === '2' || o.completeTime) {
    list.push({
      title: '执行调拨完成',
      operator: '系统',
      time: o.completeTime || '-',
      note: '库存已同步，源库位扣减、目标库位增加',
      tone: 'primary'
    })
  }

  if (['1', '2', '4'].includes(status) && o.approveTime) {
    const rejected = status === '4'
    list.push({
      title: rejected ? '审批驳回' : '审批通过',
      operator: o.approveBy || o.approverName || '-',
      time: o.approveTime,
      note: o.approveOpinion || '',
      tone: rejected ? 'danger' : 'primary'
    })
  }

  list.push({
    title: '提交调拨申请',
    operator: o.createBy || '-',
    time: o.createTime || '-'
  })

  return list
})

const actionBarVisible = computed(() => !!order.value && ['0', '1'].includes(String(order.value.status)))

const actionNote = computed(() => {
  if (String(order.value?.status) === '0') return '审批通过后才可执行移库'
  return '已批准，执行时才扣减源库位库存'
})

async function loadDetail() {
  loading.value = true
  error.value = false
  try {
    const moveId = Number(route.params.moveId)
    const res = await getMoveOrder(moveId)
    order.value = res.data || null
    if (!order.value) {
      error.value = true
      errorText.value = '调拨单不存在或已删除'
    }
  } catch (e) {
    error.value = true
    errorText.value = describeRequestError(e, '调拨单加载失败，请稍后重试').text
  } finally {
    loading.value = false
  }
}

function openApprove() {
  approveOpen.value = true
}

async function onApprovalSubmit(action: 'pass' | 'reject', opinion: string) {
  if (!order.value) return
  acting.value = true
  try {
    if (action === 'pass') {
      await approveMoveOrder(order.value.moveId, opinion || '同意')
      showToast('审批通过，等待执行移库')
    } else {
      await rejectMoveOrder(order.value.moveId, opinion || '驳回')
      showToast('已驳回')
    }
    approveOpen.value = false
    await loadDetail()
  } catch (e) {
    showToast(describeRequestError(e, '操作失败，请稍后重试').text)
  } finally {
    acting.value = false
  }
}

async function onExecute() {
  if (!order.value) return
  try {
    await showConfirmDialog({
      title: '执行调拨',
      message: '执行时才扣减源库位库存并转入目标库位，确认执行？'
    })
  } catch {
    return
  }
  acting.value = true
  try {
    await executeMoveOrder(order.value.moveId)
    showToast('移库完成')
    await loadDetail()
  } catch (e) {
    showToast(describeRequestError(e, '执行失败，请稍后重试').text)
  } finally {
    acting.value = false
  }
}

async function onVoid() {
  if (!order.value || acting.value) return
  try {
    await showConfirmDialog({
      title: '确认作废该调拨单？',
      message: '作废后单据终止，不可再执行移库。'
    })
  } catch {
    return
  }
  acting.value = true
  try {
    await voidMoveOrder(order.value.moveId)
    showToast('已作废')
    await loadDetail()
  } catch (e) {
    showToast(describeRequestError(e, '作废失败，请稍后重试').text)
  } finally {
    acting.value = false
  }
}

async function onDelete() {
  if (!order.value || acting.value) return
  const moveNo = order.value.moveNo
  try {
    await showConfirmDialog({
      title: '确认删除',
      message: `确认删除调拨单「${moveNo}」？删除后不可恢复。`
    })
  } catch {
    return
  }
  acting.value = true
  try {
    await delMoveOrder(order.value.moveId)
    showToast('已删除')
    router.replace('/wms/move')
  } catch (e) {
    showToast(describeRequestError(e, '删除失败，请稍后重试').text)
  } finally {
    acting.value = false
  }
}

onMounted(loadDetail)
</script>

<style scoped lang="scss">
.move-detail-page {
  padding-bottom: calc(var(--edop-safe-area-bottom) + 84px);
}

/* 顶栏轻量危险按钮（设计稿 .lbar-act.danger） */
.ph-del {
  flex: none;
  display: inline-flex;
  align-items: center;
  gap: 3px;
  height: 28px;
  padding: 0 9px;
  font-family: inherit;
  font-size: var(--edop-font-sm);
  font-weight: 500;
  color: var(--edop-color-danger);
  background: rgba(228, 131, 117, 0.14);
  border: 1px solid transparent;
  border-radius: 8px;
  transition: transform var(--edop-duration) var(--edop-ease);

  :deep(svg) {
    width: 12px;
    height: 12px;
  }

  &:active {
    transform: scale(0.96);
  }

  &:disabled {
    opacity: 0.5;
  }
}

/* ---- hero ---- */
.hero {
  position: relative;
  padding: 10px var(--edop-card-pad) 9px;
  overflow: hidden;
  background: linear-gradient(156deg, #243349 0%, #1a2331 62%, #243349 100%);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-card);
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);

  &::after {
    position: absolute;
    top: -62px;
    right: -48px;
    width: 196px;
    height: 156px;
    pointer-events: none;
    content: '';
    background: radial-gradient(closest-side, rgba(110, 159, 232, 0.3), transparent);
    border-radius: 50%;
  }
}

.hero-top {
  position: relative;
  z-index: 1;
  display: flex;
  align-items: center;
  gap: 5px;
}

.tag {
  flex: none;
  display: inline-flex;
  align-items: center;
  height: 19px;
  padding: 0 6px;
  font-size: 11px;
  font-weight: 600;
  line-height: 1;
  white-space: nowrap;
  border-radius: 5px;
}

.tag-primary {
  color: var(--edop-color-primary-lift);
  background: rgba(110, 159, 232, 0.14);
}

.hero-status {
  margin-left: auto;
}

.hero-no {
  position: relative;
  z-index: 1;
  margin: 5px 0 0;
  overflow: hidden;
  font-size: 20px;
  font-weight: 600;
  line-height: 1.15;
  color: var(--edop-text-1);
  letter-spacing: 0.4px;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.hero-meta {
  position: relative;
  z-index: 1;
  display: flex;
  align-items: center;
  gap: 5px;
  min-width: 0;
  margin: 4px 0 0;
  font-size: 11px;
  line-height: 1.3;
  color: var(--edop-text-2);

  span {
    min-width: 0;
    overflow: hidden;
    white-space: nowrap;
    text-overflow: ellipsis;
  }
}

.hero-meta-ico {
  flex: none;
  font-size: 11px;
  opacity: 0.8;
}

/* 路线带（设计稿 .mv-route） */
.mv-route {
  position: relative;
  z-index: 1;
  display: flex;
  align-items: stretch;
  gap: 4px;
  margin-top: 8px;
  padding: 8px 9px;
  background: rgba(255, 255, 255, 0.05);
  border: 1px solid var(--edop-dark-border-weak);
  border-radius: var(--edop-radius-inner);
}

.rt-side {
  display: flex;
  flex: 1;
  flex-direction: column;
  gap: 1px;
  min-width: 0;

  &.right {
    align-items: flex-end;
    text-align: right;
  }
}

.rt-cap {
  font-size: 10px;
  line-height: 1.2;
  color: var(--edop-text-on-dark-4);
}

.rt-wh {
  max-width: 100%;
  overflow: hidden;
  font-size: var(--edop-font-sm);
  font-weight: 600;
  line-height: 1.35;
  color: var(--edop-text-1);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.rt-loc {
  font-size: 10px;
  line-height: 1.3;
  color: var(--edop-text-3);
  font-variant-numeric: tabular-nums;
}

.rt-mid {
  display: flex;
  flex: none;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: 2px;
  width: 68px;
  color: var(--edop-color-primary-lift);

  svg {
    width: 44px;
    height: 10px;
    fill: none;
    stroke: currentColor;
    stroke-width: 1.4;
    stroke-linecap: round;
  }
}

.rt-qty {
  font-size: 11px;
  font-weight: 600;
  line-height: 1.2;
  color: var(--edop-color-warning);
  white-space: nowrap;
  font-variant-numeric: tabular-nums;
}

/* 三段进度条（提交 → 审批 → 执行） */
.steps {
  position: relative;
  z-index: 1;
  display: flex;
  margin-top: 9px;
  padding-top: 8px;
  border-top: 1px solid var(--edop-dark-border-weak);
}

.step {
  position: relative;
  display: flex;
  flex: 1;
  flex-direction: column;
  align-items: center;
  gap: 3px;

  &::before,
  &::after {
    position: absolute;
    top: 4px;
    height: 1px;
    content: '';
    background: rgba(255, 255, 255, 0.1);
  }

  &::before {
    right: 50%;
    left: 0;
  }

  &::after {
    right: 0;
    left: 50%;
  }

  &:first-child::before,
  &:last-child::after {
    display: none;
  }
}

.step-dot {
  position: relative;
  z-index: 1;
  width: 9px;
  height: 9px;
  background: var(--edop-surface-2);
  border: 1px solid rgba(255, 255, 255, 0.1);
  border-radius: 50%;
}

.step-label {
  font-size: 10px;
  line-height: 1.2;
  color: var(--edop-text-on-dark-4);
  white-space: nowrap;
}

.step.done {
  &::before,
  &::after {
    background: rgba(110, 159, 232, 0.45);
  }

  .step-dot {
    background: var(--edop-color-primary);
    border-color: var(--edop-color-primary);
  }

  .step-label {
    color: var(--edop-text-3);
  }
}

.step.cur {
  &::before {
    background: rgba(110, 159, 232, 0.45);
  }

  .step-dot {
    background: var(--edop-text-on-dark);
    border-color: var(--edop-color-primary);
    box-shadow: 0 0 0 3px var(--edop-color-primary-soft);
  }

  .step-label {
    font-weight: 600;
    color: var(--edop-text-1);
  }
}

.step.rej {
  &::before {
    background: rgba(110, 159, 232, 0.45);
  }

  .step-dot {
    background: var(--edop-color-danger);
    border-color: var(--edop-color-danger);
  }

  .step-label {
    font-weight: 600;
    color: var(--edop-color-danger);
  }
}

/* ---- notice ---- */
.notice {
  display: flex;
  align-items: flex-start;
  gap: 5px;
  margin: 2px 0 0;
  padding: 7px 9px;
  font-size: 11px;
  line-height: 1.45;
  color: #9fc1f2;
  background: rgba(110, 159, 232, 0.1);
  border: 1px solid rgba(110, 159, 232, 0.2);
  border-radius: 10px;

  &.warn {
    color: var(--edop-color-warning);
    background: rgba(221, 166, 92, 0.14);
    border-color: transparent;
  }

  &.ok {
    color: var(--edop-color-success);
    background: rgba(93, 187, 138, 0.14);
    border-color: transparent;
  }
}

.notice-ico {
  flex: none;
  width: 12px;
  height: 12px;
  margin-top: 1px;
}

/* ---- card ---- */
.card {
  position: relative;
  margin-top: 2px;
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
  padding: 8px var(--edop-card-pad);
  border-bottom: 1px solid var(--edop-dark-border-weak);
}

.panel-title {
  display: flex;
  align-items: center;
  gap: 6px;
  margin: 0;
  font-size: var(--edop-font-md);
  font-weight: 600;
  line-height: 1.2;
  color: var(--edop-text-1);

  &::before {
    content: '';
    flex: none;
    width: 3px;
    height: 13px;
    border-radius: 2px;
    background: var(--edop-color-primary);
  }
}

.panel-sub {
  margin: 0 0 0 auto;
  font-size: 11px;
  line-height: 1.2;
  color: var(--edop-text-3);
  font-variant-numeric: tabular-nums;
}

/* 信息网格 */
.info-grid {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 7px 10px;
  padding: 8px var(--edop-card-pad) 9px;
}

.info-cell {
  display: flex;
  flex-direction: column;
  gap: 2px;
  min-width: 0;

  &.wide {
    grid-column: 1 / -1;
  }

  span {
    font-size: 10px;
    line-height: 1.25;
    color: var(--edop-text-on-dark-4);
  }

  b {
    overflow: hidden;
    font-size: var(--edop-font-sm);
    font-weight: 500;
    line-height: 1.35;
    color: var(--edop-text-1);
    white-space: nowrap;
    text-overflow: ellipsis;
  }
}

.txt-row {
  margin: 0 var(--edop-card-pad) 8px;
  padding: 6px 8px;
  background: var(--edop-surface-2);
  border: 1px solid var(--edop-dark-border-weak);
  border-radius: 9px;

  span {
    display: block;
    font-size: 10px;
    line-height: 1.3;
    color: var(--edop-text-on-dark-4);
  }

  p {
    margin: 2px 0 0;
    font-size: var(--edop-font-sm);
    line-height: 1.5;
    color: var(--edop-text-2);
    word-break: break-word;
  }
}

/* 操作记录时间轴（最新在上） */
.tl {
  padding: 3px var(--edop-card-pad) 8px;
}

.tl-row {
  position: relative;
  display: flex;
  gap: 7px;
  padding: 5px 0;
}

.tl-axis {
  position: relative;
  display: flex;
  flex: none;
  justify-content: center;
  width: 5px;
}

.tl-dot {
  flex: none;
  width: 5px;
  height: 5px;
  margin-top: 4px;
  background: var(--edop-text-on-dark-4);
  border-radius: 50%;

  &.on {
    background: var(--edop-color-primary);
  }

  &.danger {
    background: var(--edop-color-danger);
  }
}

.tl-line {
  position: absolute;
  top: 11px;
  bottom: -11px;
  width: 1px;
  background: var(--edop-border);
}

.tl-row:last-child .tl-line {
  display: none;
}

.tl-main {
  flex: 1;
  min-width: 0;
}

.tl-t {
  font-size: var(--edop-font-sm);
  line-height: 1.35;
  color: var(--edop-text-2);

  b {
    font-weight: 500;
    color: var(--edop-text-1);
  }
}

.tl-m {
  margin: 2px 0 0;
  font-size: 10px;
  line-height: 1.45;
  color: var(--edop-text-3);
  word-break: break-word;
}

.tl-time {
  flex: none;
  font-size: 10px;
  line-height: 1.6;
  color: var(--edop-text-on-dark-4);
  font-variant-numeric: tabular-nums;
}

/* 底部动作条（对齐设计稿 .action-bar） */
.action-bar {
  position: fixed;
  right: 0;
  bottom: 0;
  left: 0;
  z-index: 30;
  display: flex;
  align-items: center;
  gap: 7px;
  padding: 9px var(--edop-page-x) calc(var(--edop-safe-area-bottom) + 10px);
  background: rgba(15, 20, 28, 0.94);
  border-top: 1px solid var(--edop-dark-border);
  backdrop-filter: blur(18px);
}

.action-info {
  display: flex;
  flex: 1;
  flex-direction: column;
  gap: 1px;
  min-width: 0;

  b {
    overflow: hidden;
    font-size: var(--edop-font-sm);
    font-weight: 600;
    line-height: 1.3;
    color: var(--edop-text-1);
    white-space: nowrap;
    text-overflow: ellipsis;
  }

  span {
    overflow: hidden;
    font-size: 10px;
    line-height: 1.3;
    color: var(--edop-text-3);
    white-space: nowrap;
    text-overflow: ellipsis;
  }
}
</style>
