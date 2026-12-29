<template>
  <div class="wms-page edop-dark-page" :class="{ 'has-action': canAct }">
    <PageHeader
      :title="take?.takeNo || '盘点详情'"
      subtitle="盘点单详情"
      fallback="/wms/stocktake"
    >
      <template #extra>
        <!-- PC 列表任意行可删除盘点单，移动端同口径 -->
        <button type="button" class="delete-btn edop-btn edop-btn--xs edop-btn--ghost" :disabled="deleting" @click="deleteTake">
          <van-icon name="delete-o" size="12" />
          删除
        </button>
      </template>
    </PageHeader>

    <div class="wms-content">
      <AppState v-if="loading" type="loading" text="加载盘点单" />
      <AppState v-else-if="error" type="error" :text="errorText" @retry="loadData()" />

      <template v-else-if="take">
        <section class="hero edop-panel">
          <div class="hero-top">
            <div class="hero-text">
              <p class="hero-no wms-mono">{{ take.takeNo }}</p>
              <p class="hero-desc">
                <span class="wms-tag type-tag" :style="tagStyle(typeMeta(take.takeType))">
                  {{ typeMeta(take.takeType).label }}
                </span>
                <span class="hero-hint">{{ take.warehouseName || '-' }}</span>
              </p>
            </div>
            <span class="wms-tag" :style="tagStyle(statusMeta(take.status))">
              {{ statusMeta(take.status).label }}
            </span>
          </div>
          <!-- 盘点进度 + 差异摘要（随录入实时重算） -->
          <div class="tk-progress">
            <div class="tk-bar">
              <i :style="{ width: `${progressPercent}%` }" />
            </div>
            <div class="tk-progress-meta">
              <span>已盘 <b>{{ countedCount }}</b> / {{ lines.length }} 项</span>
              <span class="tk-pct">{{ progressPercent }}%</span>
            </div>
          </div>
          <div class="tk-diff">
            <span class="loss">盘亏 <b>{{ lossCount }}</b> 项</span>
            <i class="mdot" />
            <span class="gain">盘盈 <b>{{ gainCount }}</b> 项</span>
          </div>

          <div class="info-grid">
            <div class="info-cell">
              <span>库区</span>
              <b>{{ take.areaName || '全仓库' }}</b>
            </div>
            <div class="info-cell">
              <span>计划日期</span>
              <b>{{ take.planDate || '-' }}</b>
            </div>
            <div class="info-cell">
              <span>明细数量</span>
              <b>{{ lines.length }} 项</b>
            </div>
            <div class="info-cell">
              <span>开始时间</span>
              <b>{{ take.startTime || '-' }}</b>
            </div>
          </div>
        </section>

        <section v-if="take.status === '0'" class="notice edop-panel">
          <van-icon name="info-o" size="15" />
          <span>点击下方「开始盘点」后，进入盘点中即可录入实盘数量。</span>
        </section>
        <section v-else-if="take.status === '1'" class="notice edop-panel">
          <van-icon name="info-o" size="15" />
          <span>实盘数量与账面不一致时必须填写差异原因，全部录入后可提交审批。</span>
        </section>
        <section v-else-if="take.status === '2'" class="notice edop-panel">
          <van-icon name="clock-o" size="15" />
          <span>已提交审批，等待审批人处理。</span>
        </section>

        <section v-if="take.approveLogList && take.approveLogList.length" class="section edop-panel">
          <div class="sec-head">
            <h2 class="sec-title">审批记录</h2>
            <span class="sec-count">{{ take.approveLogList.length }} 条</span>
          </div>
          <div class="log-list">
            <div v-for="log in take.approveLogList" :key="log.logId" class="log-item">
              <div class="log-head">
                <span class="log-action" :class="log.approveAction">
                  {{ log.approveAction === 'pass' ? '审批通过' : '审批驳回' }}
                </span>
                <span class="log-time">{{ log.approveTime || '-' }}</span>
              </div>
              <p class="log-meta">审批人：{{ log.approveBy || '-' }}</p>
              <p v-if="log.approveOpinion" class="log-opinion">审批意见：{{ log.approveOpinion }}</p>
            </div>
          </div>
        </section>

        <section class="section edop-panel">
          <div class="sec-head">
            <h2 class="sec-title">盘点明细</h2>
            <span class="sec-count">{{ lines.length }} 项</span>
          </div>

          <p v-if="!lines.length" class="empty-inline">暂无盘点明细</p>

          <div v-else class="detail-list">
            <div v-for="line in lines" :key="line.detailId" class="detail-item">
              <div class="detail-head">
                <span class="detail-name">{{ line.materialName || '-' }}</span>
                <span class="detail-diff" :class="diffClass(line)">
                  {{ diffText(line) }}
                </span>
              </div>
              <p class="detail-code wms-mono">
                {{ line.materialCode }}
                <template v-if="line.batchNo"> · 批次 {{ line.batchNo }}</template>
              </p>
              <p v-if="line.areaName || line.locationName" class="detail-loc">
                <van-icon name="location-o" size="12" />
                {{ [line.areaName, line.locationName].filter(Boolean).join(' / ') }}
              </p>

              <div class="qty-grid">
                <div class="qty-cell">
                  <span>账面数量</span>
                  <b>{{ formatQty(line.bookQty) }}</b>
                </div>

                <label v-if="editable" class="qty-cell input-cell">
                  <span>实盘数量</span>
                  <input v-model="line.actualQty" type="number" inputmode="decimal" min="0" />
                </label>
                <div v-else class="qty-cell">
                  <span>实盘数量</span>
                  <b>{{ line.actualQty === '' ? '-' : formatQty(line.actualQty) }}</b>
                </div>
              </div>

              <label v-if="editable" class="reason-row" :class="{ 'has-diff': diffQty(line) !== 0 }">
                <span>差异原因<i v-if="diffQty(line) !== 0" class="req">*</i></span>
                <input v-model="line.diffReason" type="text" placeholder="无差异可不填" />
              </label>
              <p v-else-if="line.diffReason" class="reason-text">差异原因：{{ line.diffReason }}</p>
            </div>
          </div>
        </section>
      </template>
    </div>

    <div v-if="take && canAct" class="action-bar">
      <button
        v-if="take.status === '0'"
        type="button"
        class="action-btn edop-btn edop-btn--lg edop-btn--primary"
        :disabled="submitting"
        @click="startTake"
      >
        开始盘点
      </button>
      <template v-else-if="take.status === '1'">
        <button type="button" class="action-btn edop-btn edop-btn--lg edop-btn--ghost" :disabled="submitting" @click="saveEntries">
          保存录入
        </button>
        <button type="button" class="action-btn edop-btn edop-btn--lg edop-btn--primary" :disabled="submitting" @click="submitApproval">
          提交审批
        </button>
      </template>
      <button
        v-else-if="take.status === '2'"
        type="button"
        class="action-btn edop-btn edop-btn--lg edop-btn--primary"
        :disabled="submitting"
        @click="approveOpen = true"
      >
        审批
      </button>
    </div>

    <ApprovalSheet
      v-model="approveOpen"
      title="盘点审批"
      :subtitle="take ? `${take.takeNo} · ${take.warehouseName || ''}` : ''"
      :loading="approveLoading"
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
import ApprovalSheet from '../components/ApprovalSheet.vue'
import {
  approveStockTake,
  batchSubmitStockTakeDetails,
  delStockTake,
  getStockTake,
  rejectStockTake,
  startStockTake,
  submitStockTakeApproval,
  type WmsStockTake,
  type WmsStockTakeDetail
} from '@/api/wms'
import { takeStatusMap, takeTypeMap, type DictMeta } from '../dict'
import { tonePalette } from '@/utils/tone'
import { describeRequestError } from '@/utils/request'

interface DetailLine extends WmsStockTakeDetail {
  actualQty: number | string
  diffReason: string
}

const route = useRoute()
const router = useRouter()
const takeId = String(route.params.takeId || '')

/** 删除盘点单（与 PC 列表「删除」同口径，任意状态可删） */
async function deleteTake() {
  const item = take.value
  if (!item || deleting.value) return
  try {
    await showConfirmDialog({
      title: '确认删除',
      message: `确认删除盘点单「${item.takeNo}」？删除后不可恢复。`
    })
  } catch {
    return
  }
  deleting.value = true
  try {
    await delStockTake(takeId)
    showToast('已删除')
    router.back()
  } catch {
    // 请求层已统一提示
  } finally {
    deleting.value = false
  }
}

const take = ref<WmsStockTake | null>(null)
const lines = ref<DetailLine[]>([])
const loading = ref(true)
const deleting = ref(false)
const error = ref(false)
const errorText = ref('盘点单加载失败，请稍后重试')
const submitting = ref(false)
const approveOpen = ref(false)
const approveLoading = ref(false)

const editable = computed(() => take.value?.status === '1')
const canAct = computed(() =>
  ['0', '1', '2'].includes(String(take.value?.status ?? ''))
)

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

function formatQty(value?: number | string | null) {
  const num = Number(value)
  if (!Number.isFinite(num)) return '0'
  return num.toLocaleString('zh-CN', { maximumFractionDigits: 2 })
}

function diffQty(line: DetailLine) {
  const actual = Number(line.actualQty)
  const book = Number(line.bookQty)
  if (line.actualQty === '' || !Number.isFinite(actual)) return 0
  return actual - (Number.isFinite(book) ? book : 0)
}

function diffText(line: DetailLine) {
  if (line.actualQty === '' && !editable.value) return '未录入'
  const diff = diffQty(line)
  if (diff === 0) return '无差异'
  return `${diff > 0 ? '盘盈' : '盘亏'} ${formatQty(Math.abs(diff))}`
}

function diffClass(line: DetailLine) {
  const diff = diffQty(line)
  if (diff > 0) return 'gain'
  if (diff < 0) return 'loss'
  return 'even'
}

/* 盘点进度与盘亏/盘盈摘要（随实盘输入实时重算） */
const countedCount = computed(
  () =>
    lines.value.filter(
      (line) => line.actualQty !== '' && line.actualQty !== null && line.actualQty !== undefined
    ).length
)

const progressPercent = computed(() => {
  const total = lines.value.length
  if (!total) return 0
  return Math.round((countedCount.value / total) * 100)
})

const gainCount = computed(() => lines.value.filter((line) => diffQty(line) > 0).length)
const lossCount = computed(() => lines.value.filter((line) => diffQty(line) < 0).length)

function syncLines() {
  lines.value = (take.value?.detailList || []).map((item) => ({
    ...item,
    actualQty: item.actualQty === null || item.actualQty === undefined ? '' : item.actualQty,
    diffReason: item.diffReason || ''
  }))
}

async function loadData() {
  loading.value = true
  error.value = false
  try {
    const res = await getStockTake(takeId)
    take.value = res.data || null
    syncLines()
  } catch (err) {
    error.value = true
    errorText.value = describeRequestError(err, '盘点单加载失败，请稍后重试').text
  } finally {
    loading.value = false
  }
}

function buildPayload(): Array<{ detailId: number | string; actualQty: number; diffReason?: string }> | null {
  const payload: Array<{ detailId: number | string; actualQty: number; diffReason?: string }> = []
  for (let i = 0; i < lines.value.length; i++) {
    const line = lines.value[i]
    if (line.actualQty === '' || line.actualQty === null || line.actualQty === undefined) {
      showToast(`第${i + 1}行：请录入实盘数量`)
      return null
    }
    const qty = Number(line.actualQty)
    if (!Number.isFinite(qty) || qty < 0) {
      showToast(`第${i + 1}行：实盘数量不能为负数`)
      return null
    }
    if (diffQty(line) !== 0 && !line.diffReason.trim()) {
      showToast(`第${i + 1}行：有差异，请填写差异原因`)
      return null
    }
    payload.push({
      detailId: line.detailId,
      actualQty: qty,
      diffReason: line.diffReason.trim() || undefined
    })
  }
  return payload
}

async function startTake() {
  if (submitting.value) return
  try {
    await showConfirmDialog({
      title: '确认开始盘点？',
      message: '开始后进入盘点中，可逐行录入实盘数量。'
    })
  } catch {
    return
  }
  submitting.value = true
  try {
    await startStockTake(takeId)
    showToast('已开始盘点')
    await loadData()
  } catch {
    // 请求拦截器已提示错误
  } finally {
    submitting.value = false
  }
}

async function saveEntries() {
  if (submitting.value) return
  const payload = buildPayload()
  if (!payload) return
  submitting.value = true
  try {
    await batchSubmitStockTakeDetails(takeId, payload)
    showToast('录入已保存')
    await loadData()
  } catch {
    // 已提示
  } finally {
    submitting.value = false
  }
}

async function submitApproval() {
  if (submitting.value) return
  const payload = buildPayload()
  if (!payload) return
  try {
    await showConfirmDialog({
      title: '确认提交盘点审批？',
      message: '提交后等待审批，审批通过后系统按差异自动调整库存。'
    })
  } catch {
    return
  }
  submitting.value = true
  try {
    await batchSubmitStockTakeDetails(takeId, payload)
    await submitStockTakeApproval(takeId)
    showToast('已提交审批')
    await loadData()
  } catch {
    // 已提示
  } finally {
    submitting.value = false
  }
}

async function onApprovalSubmit(action: 'pass' | 'reject', opinion: string) {
  if (!take.value || approveLoading.value) return
  approveLoading.value = true
  try {
    if (action === 'pass') {
      await approveStockTake(takeId, opinion)
      showToast('审批通过，库存已按差异调整')
    } else {
      await rejectStockTake(takeId, opinion)
      showToast('已驳回，退回盘点中')
    }
    approveOpen.value = false
    await loadData()
  } catch {
    // 请求拦截器已提示错误
  } finally {
    approveLoading.value = false
  }
}

onMounted(loadData)
</script>

<style scoped lang="scss">
.hero {
  padding: var(--edop-card-pad);
}

.delete-btn {
  color: var(--edop-color-danger);
  border-color: rgba(228, 131, 117, 0.4);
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

.hero-top .wms-tag {
  height: 18px;
  padding: 0 6px;
  font-size: 10px;
  line-height: 18px;
  border-radius: 5px;
}

.hero-no {
  margin: 6px 0 0;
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
  overflow: hidden;
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

/* 盘点进度条 + 差异摘要 */
.tk-progress {
  margin-top: 9px;
  padding-top: 8px;
  border-top: 1px solid var(--edop-dark-border-weak);
}

.tk-bar {
  height: 5px;
  overflow: hidden;
  background: rgba(255, 255, 255, 0.08);
  border-radius: 3px;
}

.tk-bar i {
  display: block;
  height: 100%;
  background: linear-gradient(90deg, var(--edop-color-primary), var(--edop-color-primary-lift));
  border-radius: 3px;
  transition: width 0.2s ease;
}

.tk-progress-meta {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-top: 5px;
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
}

.tk-progress-meta b {
  font-weight: 600;
  color: var(--edop-text-on-dark);
  font-variant-numeric: tabular-nums;
}

.tk-pct {
  font-size: 11px;
  font-weight: 600;
  color: var(--edop-color-primary-lift);
  font-variant-numeric: tabular-nums;
}

.tk-diff {
  display: flex;
  align-items: center;
  gap: 6px;
  margin-top: 6px;
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
}

.tk-diff b {
  font-weight: 600;
  font-variant-numeric: tabular-nums;
}

.tk-diff .loss b {
  color: var(--edop-color-danger);
}

.tk-diff .gain b {
  color: var(--edop-color-success);
}

.tk-diff .mdot {
  width: 2px;
  height: 2px;
  background: rgba(255, 255, 255, 0.24);
  border-radius: 50%;
}

.info-grid {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: var(--edop-space-12);
  margin-top: 8px;
  padding-top: var(--edop-space-12);
  border-top: 1px solid var(--edop-dark-border-weak);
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

.notice {
  display: flex;
  align-items: flex-start;
  gap: var(--edop-card-gap);
  padding: var(--edop-card-pad) var(--edop-page-x);
  font-size: 11px;
  line-height: 1.5;
  color: var(--edop-color-primary-light-3);
}

.notice .van-icon {
  flex: none;
  margin-top: 1px;
}

.section {
  padding: var(--edop-card-pad);
}

.sec-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
}

.sec-title {
  margin: 0;
  font-size: var(--edop-font-size-14);
  font-weight: 600;
  color: var(--edop-text-on-dark);
}

.sec-count {
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
}

.empty-inline {
  margin: var(--edop-space-12) 0 0;
  font-size: var(--edop-font-size-12);
  color: var(--edop-text-on-dark-3);
  text-align: center;
}

.log-list {
  display: flex;
  flex-direction: column;
  gap: var(--edop-card-gap);
  margin-top: var(--edop-section-gap);
}

.log-item {
  padding: 10px var(--edop-space-12);
  background: rgba(255, 255, 255, 0.035);
  border: 1px solid var(--edop-dark-border-weak);
  border-radius: var(--edop-radius-12);
}

.log-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: var(--edop-card-gap);
}

.log-action {
  font-size: var(--edop-font-size-12);
  font-weight: 600;
  color: var(--edop-text-on-dark);
}

.log-action.pass {
  color: var(--edop-color-success);
}

.log-action.reject {
  color: var(--edop-color-danger);
}

.log-time {
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

.log-meta,
.log-opinion {
  margin: 5px 0 0;
  font-size: 10px;
  line-height: 1.5;
  color: var(--edop-text-on-dark-3);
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

.detail-diff {
  flex: none;
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
}

.detail-diff.gain {
  color: var(--edop-color-success);
}

.detail-diff.loss {
  color: var(--edop-color-danger);
}

.detail-code {
  margin: 4px 0 0;
  overflow: hidden;
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.detail-loc {
  display: flex;
  align-items: center;
  gap: 4px;
  margin: 5px 0 0;
  overflow: hidden;
  font-size: 10px;
  color: var(--edop-color-primary-light-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.detail-loc .van-icon {
  flex: none;
}

.qty-grid {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: var(--edop-card-gap);
  margin-top: var(--edop-section-gap);
  padding-top: 10px;
  border-top: 1px solid var(--edop-dark-border-weak);
}

.qty-cell {
  display: flex;
  flex-direction: column;
  gap: 3px;
  min-width: 0;
}

.qty-cell span {
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

.qty-cell b {
  font-size: var(--edop-font-size-13);
  font-weight: 600;
  color: var(--edop-text-on-dark);
  font-variant-numeric: tabular-nums;
}

.input-cell input {
  width: 100%;
  height: 36px;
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

.reason-row {
  display: flex;
  align-items: center;
  gap: var(--edop-card-gap);
  margin-top: 10px;
}

.reason-row > span {
  flex: none;
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
}

.reason-row input {
  flex: 1;
  min-width: 0;
  height: 34px;
  padding: 0 10px;
  font-family: inherit;
  font-size: var(--edop-font-size-12);
  color: var(--edop-text-on-dark);
  background: rgba(255, 255, 255, 0.05);
  border: 1px solid var(--edop-dark-border-weak);
  border-radius: var(--edop-radius-8);
  outline: none;
}

.reason-row.has-diff > span {
  color: var(--edop-color-danger);
}

.reason-row.has-diff input {
  border-color: rgba(228, 131, 117, 0.5);
  box-shadow: 0 0 0 2px rgba(228, 131, 117, 0.1);
}

.reason-text {
  margin: 8px 0 0;
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
}

.req {
  margin-left: 2px;
  font-style: normal;
  color: var(--edop-color-danger);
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
  justify-content: flex-end;
  gap: var(--edop-card-gap);
  padding: 8px var(--edop-space-12) calc(var(--edop-safe-area-bottom) + 8px);
  background: rgba(15, 20, 28, 0.94);
  border-top: 1px solid var(--edop-dark-border);
  -webkit-backdrop-filter: blur(18px);
  backdrop-filter: blur(18px);
}

/* 底栏按钮样式由公共类 edop-btn--lg/-block/-primary/-ghost 提供 */
</style>
