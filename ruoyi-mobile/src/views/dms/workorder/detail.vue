<template>
  <div class="wms-page edop-dark-page" :class="{ 'has-action': showActionBar }">
    <PageHeader
      title="工单详情"
      :subtitle="order ? order.orderNo : '维修处理'"
      fallback="/dms/workorder"
    >
      <template #extra>
        <!-- PC 列表任意行可删除工单，移动端同口径 -->
        <button type="button" class="delete-btn edop-btn edop-btn--xs edop-btn--ghost" :disabled="actionLoading" @click="deleteOrder">
          <van-icon name="delete-o" size="12" />
          删除
        </button>
      </template>
    </PageHeader>

    <div class="wms-content">
      <AppState v-if="loading" type="loading" text="加载工单详情" />
      <AppState v-else-if="error" type="error" :text="errorText" @retry="loadDetail" />

      <template v-else-if="order">
        <div v-if="partialError" class="load-error">
          <van-icon name="warning-o" size="13" />
          <span>操作记录加载失败</span>
          <button type="button" @click="loadDetail">重试</button>
        </div>

        <!-- 工单 hero：单号 + 状态标签 + 类型/优先级 + 状态推进条 + SLA + 设备入口 -->
        <section class="hero edop-panel">
          <div class="hero-top">
            <h2 class="hero-no wms-mono">{{ order.orderNo }}</h2>
            <span
              class="wms-tag"
              :style="tagStyle(dictOf(workOrderStatusMap, order.orderStatus))"
            >
              {{ dictOf(workOrderStatusMap, order.orderStatus).label }}
            </span>
          </div>
          <div class="hero-tags">
            <span
              class="wms-tag"
              :style="tagStyle(dictOf(workOrderTypeMap, order.orderType))"
            >
              {{ dictOf(workOrderTypeMap, order.orderType).label }}
            </span>
            <span
              class="wms-tag"
              :style="tagStyle(dictOf(priorityMap, order.priority))"
            >
              {{ dictOf(priorityMap, order.priority).label }}优先级
            </span>
          </div>

          <!-- 6 段状态推进条：待派→已派→已接→处理→完工→验收 -->
          <div v-if="order.orderStatus !== '6'" class="step">
            <span
              v-for="(label, idx) in STEP_LABELS"
              :key="label"
              class="step-i"
              :class="{ done: Number(idx) < stepIndex, cur: Number(idx) === stepIndex }"
            >
              <i class="step-dot" />
              <span class="step-lb">{{ label }}</span>
            </span>
          </div>

          <p v-if="order.slaTimeoutStatus === '2' && !isTerminal" class="sla">
            <van-icon name="warning-o" size="11" />
            已超出处理时效，请尽快完工或申请延期
          </p>

          <button
            v-if="order.equipmentId"
            type="button"
            class="eq"
            @click="router.push(`/dms/equipment/${order.equipmentId}`)"
          >
            <span class="eq-ico">
              <van-icon name="cluster-o" size="14" />
            </span>
            <span class="eq-main">
              <span class="eq-name">{{ order.equipmentName || '未关联设备' }}</span>
              <span class="eq-code wms-mono">{{ order.equipmentCode || '-' }}</span>
            </span>
            <van-icon name="arrow" size="11" />
          </button>
        </section>

        <!-- 工单信息 -->
        <section class="card edop-panel">
          <div class="panel-head">
            <span class="g-bar" />
            <h2>工单信息</h2>
          </div>
          <div class="spec">
            <div v-for="item in infoItems" :key="item.label" class="spec-item">
              <span class="spec-k">{{ item.label }}</span>
              <span class="spec-v">{{ item.value }}</span>
            </div>
          </div>
        </section>

        <!-- 故障描述 -->
        <section class="card edop-panel">
          <div class="panel-head">
            <span class="g-bar" />
            <h2>故障描述</h2>
            <span class="head-spacer" />
            <span v-if="order.reportTime" class="panel-sub">{{ formatTime(order.reportTime) }}</span>
          </div>
          <p class="desc">{{ cleanFaultDescription(order.faultDescription) || '—' }}</p>
        </section>

        <!-- 维修结果 -->
        <section v-if="hasRepairResult" class="card edop-panel">
          <div class="panel-head">
            <span class="g-bar g-bar--success" />
            <h2>维修结果</h2>
            <span class="head-spacer" />
            <span v-if="order.completeTime" class="panel-sub">{{ formatTime(order.completeTime) }}</span>
          </div>
          <div class="result-list">
            <div v-if="order.faultCause" class="result-row">
              <span class="result-label">故障原因</span>
              <span class="result-value">{{ order.faultCause }}</span>
            </div>
            <div v-if="order.repairMeasure" class="result-row">
              <span class="result-label">维修措施</span>
              <span class="result-value">{{ order.repairMeasure }}</span>
            </div>
            <div v-if="order.sparePartsUsed" class="result-row">
              <span class="result-label">更换备件</span>
              <span class="result-value">{{ order.sparePartsUsed }}</span>
            </div>
            <div v-if="order.repairCost != null" class="result-row">
              <span class="result-label">维修费用</span>
              <span class="result-value">{{ order.repairCost }} 元</span>
            </div>
            <div v-if="order.downtimeDuration != null" class="result-row">
              <span class="result-label">停机时长</span>
              <span class="result-value">{{ order.downtimeDuration }} 小时</span>
            </div>
            <div v-if="order.completeRemark" class="result-row">
              <span class="result-label">完工说明</span>
              <span class="result-value">{{ order.completeRemark }}</span>
            </div>
          </div>
        </section>

        <!-- 任务清单 -->
        <section v-if="checklist.length" class="card edop-panel">
          <div class="panel-head">
            <span class="g-bar g-bar--warning" />
            <h2>任务清单</h2>
            <span class="head-spacer" />
            <span
              class="panel-sub"
              :style="doneChecklistCount < checklist.length ? 'color: var(--edop-color-warning)' : ''"
            >
              {{ doneChecklistCount }} / {{ checklist.length }} 已完成
            </span>
          </div>
          <div class="cl">
            <div
              v-for="(item, index) in checklist"
              :key="index"
              class="cl-row"
              :class="{ done: item.result === 'done', undone: item.result === 'undone' }"
            >
              <span class="cl-box">
                <van-icon v-if="item.result === 'done'" name="success" size="9" />
                <van-icon v-else-if="item.result === 'undone'" name="close" size="9" />
              </span>
              <span class="cl-txt">
                {{ item.text }}
                <em v-if="item.duration" class="checklist-duration">约 {{ item.duration }} 分钟</em>
              </span>
              <span class="wms-tag cl-tag" :style="tagStyle({ tone: item.result === 'done' ? 'success' : item.result === 'undone' ? 'danger' : 'neutral' })">
                {{ checklistResultLabel(item.result) }}
              </span>
            </div>
          </div>
        </section>

        <!-- 操作记录 -->
        <section class="card edop-panel">
          <div class="panel-head">
            <span class="g-bar g-bar--neutral" />
            <h2>操作记录</h2>
          </div>
          <div v-if="logs.length" class="log">
            <div v-for="log in logs" :key="log.logId || `${log.action}-${log.createTime}`" class="log-row">
              <span class="log-axis">
                <span class="log-dot on" />
                <span class="log-line" />
              </span>
              <span class="log-main">
                <span class="log-title">
                  <b>{{ actionLabel(log.action) }}</b>
                  <em v-if="log.operatorName"> · {{ log.operatorName }}</em>
                </span>
                <span v-if="log.remark" class="log-remark">{{ log.remark }}</span>
              </span>
              <span class="log-time">{{ formatTime(log.createTime) }}</span>
            </div>
          </div>
          <div v-else class="record-empty">暂无操作记录</div>
        </section>

        <div v-if="order.orderStatus === '4'" class="verify-tip edop-panel">
          维修已完成，请在下方完成验收或驳回重做；备件出库请在 PC 端处理
        </div>
      </template>
    </div>

    <div v-if="!loading && !error && order && showActionBar" class="action-bar">
      <div v-if="!compactActionBar" class="action-info">
        <span class="action-label">{{ actionHint.label }}</span>
        <span class="action-sub">{{ actionHint.sub }}</span>
      </div>
      <button
        v-if="canCancel"
        type="button"
        class="action-btn edop-btn edop-btn--md edop-btn--ghost"
        :disabled="actionLoading"
        @click="cancelOrder"
      >
        撤销
      </button>
      <!-- 状态0：PC 支持派给任意维修人，移动端补齐「选择维修人」 -->
      <button
        v-if="status === '0'"
        type="button"
        class="action-btn edop-btn edop-btn--md edop-btn--ghost"
        :disabled="actionLoading"
        @click="openUserPicker('dispatch')"
      >
        选择维修人
      </button>
      <!-- 状态1：PC 有「改派」，移动端补齐 -->
      <button
        v-if="status === '1'"
        type="button"
        class="action-btn edop-btn edop-btn--md edop-btn--ghost"
        :disabled="actionLoading"
        @click="openUserPicker('reassign')"
      >
        改派
      </button>
      <!-- 状态4：PC 有「验收 / 驳回」，移动端补齐 -->
      <button
        v-if="status === '4'"
        type="button"
        class="action-btn edop-btn edop-btn--md edop-btn--danger"
        :disabled="actionLoading"
        @click="openReject"
      >
        驳回
      </button>
      <button
        type="button"
        class="action-btn edop-btn edop-btn--lg edop-btn--primary"
        :disabled="actionLoading"
        @click="primaryAction"
      >
        {{ actionLoading ? '处理中...' : primaryLabel }}
      </button>
    </div>

    <van-popup
      :show="showComplete"
      position="bottom"
      round
      class="wms-sheet-popup"
      :style="{ maxHeight: '88vh' }"
      @update:show="(value: boolean) => (showComplete = value)"
    >
      <div class="sheet">
        <div class="sheet-head">
          <div>
            <h3 class="sheet-title">填写维修结果</h3>
            <p class="sheet-sub">完工后状态变为「已完成」</p>
          </div>
          <button type="button" class="sheet-close edop-icon-btn edop-icon-btn--sm" @click="showComplete = false">
            <van-icon name="cross" size="16" />
          </button>
        </div>

        <div class="sheet-body">
          <div class="sheet-field">
            <span class="sheet-label">故障原因 <em>*</em></span>
            <textarea
              v-model="completeForm.faultCause"
              class="sheet-textarea"
              rows="2"
              placeholder="请输入故障原因"
            />
          </div>
          <div class="sheet-field">
            <span class="sheet-label">维修措施 <em>*</em></span>
            <textarea
              v-model="completeForm.repairMeasure"
              class="sheet-textarea"
              rows="2"
              placeholder="请输入维修措施"
            />
          </div>
          <div class="sheet-field">
            <span class="sheet-label">更换备件</span>
            <input
              v-model="completeForm.sparePartsUsed"
              class="sheet-input"
              type="text"
              placeholder="如：轴承×2，密封圈×5"
            />
          </div>
          <div class="sheet-grid">
            <div class="sheet-field">
              <span class="sheet-label">维修费用（元）</span>
              <input
                v-model="completeForm.repairCost"
                class="sheet-input"
                type="number"
                inputmode="decimal"
                placeholder="0"
              />
            </div>
            <div class="sheet-field">
              <span class="sheet-label">停机时长（小时）</span>
              <input
                v-model="completeForm.downtimeDuration"
                class="sheet-input"
                type="number"
                inputmode="decimal"
                placeholder="0"
              />
            </div>
          </div>

          <div v-if="completeChecklist.length" class="sheet-field">
            <span class="sheet-label">任务清单 <em>*</em></span>
            <div class="checklist-edit">
              <div v-for="(item, index) in completeChecklist" :key="index" class="checklist-edit-row">
                <div class="checklist-edit-head">
                  <span class="checklist-text">{{ index + 1 }}. {{ item.text }}</span>
                  <span class="checklist-actions">
                    <button
                      type="button"
                      class="mini-btn"
                      :class="{ active: item.result === 'done' }"
                      @click="item.result = 'done'"
                    >
                      完成
                    </button>
                    <button
                      type="button"
                      class="mini-btn danger"
                      :class="{ active: item.result === 'undone' }"
                      @click="item.result = 'undone'"
                    >
                      未完成
                    </button>
                  </span>
                </div>
                <input
                  v-if="item.result === 'undone'"
                  v-model="item.remark"
                  class="sheet-input"
                  type="text"
                  placeholder="未完成原因（必填）"
                />
              </div>
            </div>
          </div>

          <div class="sheet-field">
            <span class="sheet-label">完工说明 <em>*</em></span>
            <textarea
              v-model="completeForm.completeRemark"
              class="sheet-textarea"
              rows="3"
              placeholder="请输入完工说明"
            />
          </div>
        </div>

        <div class="sheet-foot">
          <button type="button" class="sheet-cancel" @click="showComplete = false">取消</button>
          <button
            type="button"
            class="sheet-submit"
            :disabled="actionLoading"
            @click="submitComplete"
          >
            {{ actionLoading ? '提交中...' : '提交完工' }}
          </button>
        </div>
      </div>
    </van-popup>

    <!-- 人员选择（派工给他人 / 改派 / 验收人）：与 PC 用户选择器同口径 -->
    <OptionSheet
      v-model="pickerOpen"
      :title="pickerTitle"
      :options="userOptions"
      searchable
      search-placeholder="搜索姓名 / 账号 / 部门"
      :loading="pickerLoading"
      empty-text="没有匹配的人员"
      @search="onUserSearch"
      @select="onUserSelect"
    />

    <!-- 验收弹层（PC 验收同口径：验收人必填 + 评价 + 验收意见） -->
    <van-popup
      :show="verifyOpen"
      position="bottom"
      round
      class="wms-sheet-popup"
      :style="{ maxHeight: '84vh' }"
      @update:show="(value: boolean) => (verifyOpen = value)"
    >
      <div class="sheet">
        <div class="sheet-head">
          <div>
            <h3 class="sheet-title">验收工单</h3>
            <p class="sheet-sub">{{ order?.orderNo }}</p>
          </div>
          <button type="button" class="sheet-close edop-icon-btn edop-icon-btn--sm" @click="verifyOpen = false">
            <van-icon name="cross" size="16" />
          </button>
        </div>
        <div class="sheet-body">
          <div class="sheet-field">
            <span class="sheet-label">验收人 <em>*</em></span>
            <button type="button" class="sheet-input picker-field" @click="openUserPicker('verifier')">
              <span :class="{ placeholder: !verifyForm.verifierName }">
                {{ verifyForm.verifierName || '请选择验收人' }}
              </span>
              <van-icon name="arrow" size="12" />
            </button>
          </div>
          <div class="sheet-field">
            <span class="sheet-label">评价</span>
            <div class="rate-row">
              <button
                v-for="n in 5"
                :key="n"
                type="button"
                class="rate-star"
                :class="{ on: verifyForm.rating >= n }"
                @click="verifyForm.rating = verifyForm.rating === n ? 0 : n"
              >
                <van-icon name="star" size="20" />
              </button>
            </div>
          </div>
          <div class="sheet-field">
            <span class="sheet-label">验收意见</span>
            <textarea
              v-model="verifyForm.verifyOpinion"
              class="sheet-textarea"
              rows="2"
              placeholder="请输入验收意见（选填）"
            />
          </div>
          <p class="sheet-tip">验收通过后工单变为「已验收」，流程结束。</p>
        </div>
        <div class="sheet-foot">
          <button type="button" class="sheet-cancel" @click="verifyOpen = false">取消</button>
          <button type="button" class="sheet-submit" :disabled="actionLoading" @click="submitVerify">
            {{ actionLoading ? '提交中...' : '确认验收' }}
          </button>
        </div>
      </div>
    </van-popup>

    <!-- 驳回弹层（PC 驳回同口径：驳回原因必填，状态回到驳回重做） -->
    <van-popup
      :show="rejectOpen"
      position="bottom"
      round
      class="wms-sheet-popup"
      :style="{ maxHeight: '72vh' }"
      @update:show="(value: boolean) => (rejectOpen = value)"
    >
      <div class="sheet">
        <div class="sheet-head">
          <div>
            <h3 class="sheet-title">驳回工单</h3>
            <p class="sheet-sub">{{ order?.orderNo }}</p>
          </div>
          <button type="button" class="sheet-close edop-icon-btn edop-icon-btn--sm" @click="rejectOpen = false">
            <van-icon name="cross" size="16" />
          </button>
        </div>
        <div class="sheet-body">
          <div class="sheet-field">
            <span class="sheet-label">驳回原因 <em>*</em></span>
            <textarea
              v-model="rejectReason"
              class="sheet-textarea"
              rows="3"
              placeholder="请输入驳回原因，以便维修人员了解问题并重新处理"
            />
          </div>
          <p class="sheet-tip">驳回后工单变为「驳回重做」，由维修人重新处理。</p>
        </div>
        <div class="sheet-foot">
          <button type="button" class="sheet-cancel" @click="rejectOpen = false">取消</button>
          <button type="button" class="sheet-submit" :disabled="actionLoading" @click="submitReject">
            {{ actionLoading ? '提交中...' : '确认驳回' }}
          </button>
        </div>
      </div>
    </van-popup>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, reactive, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { showConfirmDialog, showToast } from 'vant'
import PageHeader from '@/components/base/PageHeader.vue'
import AppState from '@/components/base/AppState.vue'
import {
  acceptWorkOrder,
  cancelWorkOrder,
  completeWorkOrder,
  delWorkOrder,
  dispatchWorkOrder,
  getWorkOrder,
  getWorkOrderLog,
  processWorkOrder,
  reassignWorkOrder,
  rejectWorkOrder,
  verifyWorkOrder,
  type DmsWorkOrder,
  type DmsWorkOrderLog
} from '@/api/dms'
import { listFlowUsers } from '@/api/flow'
import OptionSheet from '@/views/wms/components/OptionSheet.vue'
import type { SheetOption } from '@/views/wms/dict'
import useUserStore from '@/store/modules/user'
import { describeRequestError } from '@/utils/request'
import { tonePalette } from '@/utils/tone'
import type { Tone } from '@/mock/workbench'
import { dictOf, priorityMap, workOrderStatusMap, workOrderTypeMap } from '../dict'
import {
  cleanFaultDescription,
  resolveTaskChecklist,
  type TaskChecklistItem,
  type TaskResult
} from '../taskChecklist'

type ChecklistItem = TaskChecklistItem

const route = useRoute()
const router = useRouter()
const userStore = useUserStore()

const loading = ref(true)
const error = ref(false)
const errorText = ref('工单详情加载失败，请稍后重试')
const partialError = ref(false)
const actionLoading = ref(false)
const order = ref<DmsWorkOrder | null>(null)
const logs = ref<DmsWorkOrderLog[]>([])

const showComplete = ref(false)
const completeForm = reactive({
  faultCause: '',
  repairMeasure: '',
  sparePartsUsed: '',
  repairCost: '',
  downtimeDuration: '',
  completeRemark: ''
})
const completeChecklist = ref<ChecklistItem[]>([])

/* ===== 人员选择 / 验收 / 驳回（对齐 PC 操作口径） ===== */
type PickerMode = 'dispatch' | 'reassign' | 'verifier'
const pickerOpen = ref(false)
const pickerLoading = ref(false)
const pickerMode = ref<PickerMode>('dispatch')
const pickerTitle = ref('选择维修人')
const userOptions = ref<SheetOption[]>([])

const verifyOpen = ref(false)
const verifyForm = reactive({
  verifierId: undefined as number | undefined,
  verifierName: '',
  rating: 0,
  verifyOpinion: ''
})
const rejectOpen = ref(false)
const rejectReason = ref('')

function tagStyle(meta: { tone: Tone }) {
  return { color: tonePalette[meta.tone].color, background: tonePalette[meta.tone].bg }
}

function formatTime(value?: string) {
  if (!value) return '-'
  return value.length >= 16 ? value.slice(0, 16) : value
}

function formatDateTime(date: Date) {
  const pad = (value: number) => String(value).padStart(2, '0')
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())} ${pad(
    date.getHours()
  )}:${pad(date.getMinutes())}:${pad(date.getSeconds())}`
}

function display(value?: string | number | null) {
  if (value === undefined || value === null || value === '') return '-'
  return String(value)
}

const status = computed(() => order.value?.orderStatus || '')
const isTerminal = computed(() => status.value === '5' || status.value === '6')
/** 状态推进条：orderStatus → 已完成节点数（-1 表示尚无进度） */
const STEP_LABELS = ['待派', '已派', '已接', '处理', '完工', '验收'] as const
const stepIndex = computed(() => {
  const map: Record<string, number> = { '0': 0, '1': 1, '2': 2, '7': 3, '3': 3, '4': 4, '5': 5 }
  const s = status.value
  return s ? (map[s] ?? -1) : -1
})
const canCancel = computed(
  () => (status.value === '0' || status.value === '1') && !actionLoading.value
)
// 状态 0/1 底栏含「撤销+选择维修人/改派+主按钮」三个按钮，隐藏左侧提示文案避免挤压换行
const compactActionBar = computed(() => status.value === '0' || status.value === '1')
const showActionBar = computed(
  () => ['0', '1', '2', '3', '4', '7'].includes(status.value)
)

const primaryLabel = computed(() => {
  switch (status.value) {
    case '0':
      return '派工给我'
    case '1':
      return '接单'
    case '2':
    case '7':
      return '开始处理'
    case '3':
      return '填写维修结果'
    case '4':
      return '验收工单'
    default:
      return '处理'
  }
})

const actionHint = computed(() => {
  switch (status.value) {
    case '0':
      return { label: '工单待派工', sub: '派工给您后可继续接单' }
    case '1':
      return { label: '已派工待接单', sub: '接单后开始维修' }
    case '2':
    case '7':
      return { label: status.value === '7' ? '驳回重做' : '已接单', sub: '到达现场后开始处理' }
    case '3':
      return { label: '维修处理中', sub: '填写故障原因、维修措施后完工' }
    case '4':
      return { label: '维修已完成', sub: '请验收确认或驳回重做' }
    default:
      return { label: '', sub: '' }
  }
})

const infoItems = computed(() => {
  const item = order.value
  if (!item) return []
  return [
    { label: '工单号', value: display(item.orderNo) },
    { label: '工单类型', value: dictOf(workOrderTypeMap, item.orderType).label },
    { label: '优先级', value: dictOf(priorityMap, item.priority).label },
    { label: '报修人', value: display(item.reporterName) },
    { label: '报修时间', value: display(item.reportTime) },
    { label: '维修人', value: display(item.assigneeName) },
    { label: '派工时间', value: display(item.assignTime) },
    { label: '接单时间', value: display(item.arriveTime) }
  ]
})

const hasRepairResult = computed(() => {
  const item = order.value
  if (!item) return false
  return Boolean(
    item.faultCause ||
      item.repairMeasure ||
      item.sparePartsUsed ||
      item.completeRemark ||
      item.repairCost != null ||
      item.downtimeDuration != null
  )
})

const checklist = computed(() => (order.value ? resolveTaskChecklist(order.value) : []))
const doneChecklistCount = computed(
  () => checklist.value.filter((item) => item.result === 'done').length
)

function checklistResultLabel(result: TaskResult) {
  if (result === 'done') return '已完成'
  if (result === 'undone') return '未完成'
  if (result === 'na') return '不适用'
  return '未填写'
}

function actionLabel(action?: string) {
  const map: Record<string, string> = {
    create: '创建工单',
    dispatch: '派工',
    reassign: '改派',
    accept: '接单',
    process: '开始处理',
    complete: '完工',
    verify: '验收通过',
    reject: '驳回',
    cancel: '撤销'
  }
  return map[action || ''] || action || '操作'
}

async function ensureUser() {
  if (!userStore.nickName) {
    try {
      await userStore.fetchInfo()
    } catch {
      // 401 已由请求层统一处理
    }
  }
}

async function loadDetail() {
  loading.value = true
  error.value = false
  partialError.value = false
  try {
    const orderId = String(route.params.orderId)
    const res = await getWorkOrder(orderId)
    order.value = res.data || null
    if (!order.value) {
      error.value = true
      errorText.value = '工单不存在或已删除'
      return
    }
    try {
      const logRes = await getWorkOrderLog(orderId)
      logs.value = logRes.data || []
    } catch {
      partialError.value = true
    }
  } catch (err) {
    error.value = true
    errorText.value = describeRequestError(err, '工单详情加载失败，请稍后重试').text
  } finally {
    loading.value = false
  }
}

async function runAction(action: () => Promise<unknown>, message: string) {
  actionLoading.value = true
  try {
    await action()
    showToast(message)
    await loadDetail()
  } catch {
    // 请求层已统一提示
  } finally {
    actionLoading.value = false
  }
}

async function confirmDialog(options: { title: string; message: string }) {
  try {
    await showConfirmDialog(options)
    return true
  } catch {
    return false
  }
}

async function dispatchToMe() {
  const item = order.value
  if (!item) return
  await ensureUser()
  if (!userStore.userId) {
    showToast('无法获取当前用户信息，请重新登录')
    return
  }
  const confirmed = await confirmDialog({
    title: '确认派工',
    message: `将工单派工给您自己（${userStore.nickName || userStore.name}）？`
  })
  if (!confirmed) return
  await runAction(
    () =>
      dispatchWorkOrder({
        orderId: item.orderId,
        assigneeId: Number(userStore.userId),
        assigneeName: userStore.nickName || userStore.name,
        assignerId: Number(userStore.userId),
        assignerName: userStore.nickName || userStore.name,
        assignTime: formatDateTime(new Date())
      }),
    '派工成功，请接单处理'
  )
}

async function acceptOrder() {
  const item = order.value
  if (!item) return
  const confirmed = await confirmDialog({
    title: '确认接单',
    message: `确认接下工单 ${item.orderNo}？`
  })
  if (!confirmed) return
  await runAction(() => acceptWorkOrder(item.orderId), '接单成功')
}

async function startProcess() {
  const item = order.value
  if (!item) return
  const confirmed = await confirmDialog({
    title: '开始处理',
    message: '确认已到达现场并开始处理？'
  })
  if (!confirmed) return
  await runAction(() => processWorkOrder(item.orderId), '已开始处理')
}

async function cancelOrder() {
  const item = order.value
  if (!item) return
  const confirmed = await confirmDialog({
    title: '撤销工单',
    message: `确认撤销工单 ${item.orderNo}？撤销后不可恢复。`
  })
  if (!confirmed) return
  await runAction(() => cancelWorkOrder(item.orderId), '工单已撤销')
}

/** 删除工单（与 PC 列表「删除」同口径，任意状态可删） */
async function deleteOrder() {
  const item = order.value
  if (!item || actionLoading.value) return
  const confirmed = await confirmDialog({
    title: '确认删除',
    message: `确认删除工单 ${item.orderNo}？删除后不可恢复。`
  })
  if (!confirmed) return
  actionLoading.value = true
  try {
    await delWorkOrder(item.orderId)
    showToast('已删除')
    router.back()
  } catch {
    // 请求层已统一提示
  } finally {
    actionLoading.value = false
  }
}

function openComplete() {
  completeForm.faultCause = ''
  completeForm.repairMeasure = ''
  completeForm.sparePartsUsed = ''
  completeForm.repairCost = ''
  completeForm.downtimeDuration = ''
  completeForm.completeRemark = ''
  completeChecklist.value = (order.value ? resolveTaskChecklist(order.value) : []).map((item) => ({
    ...item
  }))
  showComplete.value = true
}

function primaryAction() {
  if (status.value === '0') dispatchToMe()
  else if (status.value === '1') acceptOrder()
  else if (status.value === '2' || status.value === '7') startProcess()
  else if (status.value === '3') openComplete()
  else if (status.value === '4') openVerify()
}

/* ===== 派工给他人 / 改派：人员选择器（与 PC openUserPicker 同口径） ===== */
async function loadUsers(keyword = '') {
  pickerLoading.value = true
  try {
    const res = await listFlowUsers(keyword || undefined)
    userOptions.value = (res.data || []).map((user) => ({
      id: user.userId,
      title: user.nickName || user.userName || String(user.userId),
      subtitle: user.deptName || '',
      extra: user.postName || user.userName || ''
    }))
  } catch {
    userOptions.value = []
  } finally {
    pickerLoading.value = false
  }
}

function openUserPicker(mode: PickerMode) {
  pickerMode.value = mode
  pickerTitle.value =
    mode === 'verifier' ? '选择验收人' : mode === 'reassign' ? '选择改派维修人' : '选择维修人'
  userOptions.value = []
  pickerOpen.value = true
  loadUsers()
}

function onUserSearch(keyword: string) {
  loadUsers(keyword)
}

async function onUserSelect(option: SheetOption) {
  const item = order.value
  if (!item) return
  if (pickerMode.value === 'verifier') {
    verifyForm.verifierId = Number(option.id)
    verifyForm.verifierName = option.title
    return
  }

  const mode = pickerMode.value
  const name = option.title
  const confirmed = await confirmDialog({
    title: mode === 'reassign' ? '确认改派' : '确认派工',
    message:
      mode === 'reassign'
        ? `确认把工单改派给「${name}」？改派后由对方接单处理。`
        : `确认把工单派工给「${name}」？派工后对方需在 SLA 时限内接单。`
  })
  if (!confirmed) return

  const assignerId = Number(userStore.userId) || undefined
  const assignerName = userStore.nickName || userStore.name
  const payload = {
    orderId: item.orderId,
    assigneeId: Number(option.id),
    assigneeName: name,
    assignerId,
    assignerName,
    assignTime: formatDateTime(new Date())
  }
  if (mode === 'reassign') {
    await runAction(() => reassignWorkOrder(payload), `已改派给 ${name}`)
  } else {
    await runAction(() => dispatchWorkOrder(payload), `已派工给 ${name}`)
  }
}

/* ===== 验收 / 驳回（与 PC verify / reject 同口径） ===== */
async function openVerify() {
  await ensureUser()
  if (verifyForm.verifierId === undefined && userStore.userId) {
    verifyForm.verifierId = Number(userStore.userId)
    verifyForm.verifierName = userStore.nickName || userStore.name
  }
  verifyOpen.value = true
}

async function submitVerify() {
  const item = order.value
  if (!item) return
  if (!verifyForm.verifierId) {
    showToast('请选择验收人')
    return
  }
  verifyOpen.value = false
  await runAction(
    () =>
      verifyWorkOrder({
        orderId: item.orderId,
        verifierId: verifyForm.verifierId,
        verifierName: verifyForm.verifierName,
        rating: verifyForm.rating || undefined,
        verifyOpinion: verifyForm.verifyOpinion.trim() || undefined
      }),
    '验收成功'
  )
}

function openReject() {
  rejectReason.value = ''
  rejectOpen.value = true
}

async function submitReject() {
  const item = order.value
  if (!item) return
  if (!rejectReason.value.trim()) {
    showToast('请输入驳回原因')
    return
  }
  rejectOpen.value = false
  await runAction(
    () => rejectWorkOrder({ orderId: item.orderId, verifyOpinion: rejectReason.value.trim() }),
    '已驳回，等待维修人重新处理'
  )
}

async function submitComplete() {
  const item = order.value
  if (!item) return
  if (!completeForm.faultCause.trim()) {
    showToast('请输入故障原因')
    return
  }
  if (!completeForm.repairMeasure.trim()) {
    showToast('请输入维修措施')
    return
  }
  if (!completeForm.completeRemark.trim()) {
    showToast('请输入完工说明')
    return
  }
  const unselected = completeChecklist.value.find((task) => !task.result)
  if (unselected) {
    showToast(`任务清单「${unselected.text}」请选择完成情况`)
    return
  }
  const noRemark = completeChecklist.value.find(
    (task) => task.result === 'undone' && !task.remark.trim()
  )
  if (noRemark) {
    showToast(`未完成任务「${noRemark.text}」请填写原因`)
    return
  }

  actionLoading.value = true
  try {
    await completeWorkOrder({
      orderId: item.orderId,
      faultCause: completeForm.faultCause.trim(),
      repairMeasure: completeForm.repairMeasure.trim(),
      sparePartsUsed: completeForm.sparePartsUsed.trim() || undefined,
      repairCost: completeForm.repairCost === '' ? undefined : Number(completeForm.repairCost),
      downtimeDuration:
        completeForm.downtimeDuration === '' ? undefined : Number(completeForm.downtimeDuration),
      completeRemark: completeForm.completeRemark.trim(),
      taskChecklist: completeChecklist.value.length
        ? JSON.stringify(
            completeChecklist.value.map((task) => ({
              text: task.text,
              done: task.result === 'done',
              result: task.result,
              remark: task.remark
            }))
          )
        : undefined
    })
    showToast('完工成功')
    showComplete.value = false
    await loadDetail()
  } catch {
    // 请求层已统一提示
  } finally {
    actionLoading.value = false
  }
}

onMounted(loadDetail)
</script>

<style scoped lang="scss">
.has-action {
  padding-bottom: calc(var(--edop-safe-area-bottom) + 96px);
}

.load-error {
  display: flex;
  align-items: center;
  gap: 6px;
  padding: 9px var(--edop-space-12);
  font-size: 11px;
  color: var(--edop-color-warning);
  background: rgba(221, 166, 92, 0.1);
  border: 1px solid rgba(221, 166, 92, 0.24);
  border-radius: var(--edop-radius-8);
}

.load-error button {
  margin-left: auto;
  padding: 0;
  font-family: inherit;
  font-size: 11px;
  color: var(--edop-color-primary-lift);
  background: none;
  border: none;
}

/* 工单详情（对齐 dms-workorder-detail-v1：hero + 推进条 + panel 卡组） */
.hero {
  position: relative;
  padding: 9px var(--edop-card-pad) 8px;
}

.delete-btn {
  color: var(--edop-color-danger);
  border-color: rgba(228, 131, 117, 0.4);
}

.hero-top {
  display: flex;
  align-items: center;
  gap: var(--edop-card-gap);
}

.hero-no {
  flex: 1;
  min-width: 0;
  margin: 0;
  overflow: hidden;
  font-size: var(--edop-font-lg);
  font-weight: 600;
  color: #fff;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.hero .wms-tag,
.cl .wms-tag {
  height: 18px;
  padding: 0 5px;
  font-size: var(--edop-font-xs);
  line-height: 18px;
  border-radius: 5px;
}

.hero-tags {
  display: flex;
  flex-wrap: wrap;
  gap: 4px;
  margin-top: 4px;
}

/* 6 段状态推进条 */
.step {
  display: flex;
  margin-top: 9px;
  padding-top: 8px;
  border-top: 1px solid rgba(255, 255, 255, 0.1);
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
  content: '';
  position: absolute;
  top: 4px;
  height: 1px;
  background: rgba(255, 255, 255, 0.12);
}

.step-i::before {
  left: 0;
  right: 50%;
}

.step-i::after {
  left: 50%;
  right: 0;
}

.step-i:first-child::before,
.step-i:last-child::after {
  display: none;
}

.step-i.done::before,
.step-i.done::after,
.step-i.cur::before {
  background: rgba(110, 159, 232, 0.45);
}

.step-dot {
  position: relative;
  z-index: 1;
  flex: none;
  width: 9px;
  height: 9px;
  background: rgba(255, 255, 255, 0.14);
  border: 1px solid rgba(255, 255, 255, 0.12);
  border-radius: 50%;
}

.step-i.done .step-dot {
  background: var(--edop-color-primary);
  border-color: var(--edop-color-primary);
}

.step-i.cur .step-dot {
  background: #fff;
  border-color: var(--edop-color-primary);
  box-shadow: 0 0 0 3px rgba(110, 159, 232, 0.22);
}

.step-lb {
  font-size: 9.5px;
  line-height: 1.2;
  color: var(--edop-text-on-dark-4);
  white-space: nowrap;
}

.step-i.done .step-lb {
  color: var(--edop-text-3);
}

.step-i.cur .step-lb {
  color: #fff;
}

/* SLA 超时提示 */
.sla {
  display: flex;
  align-items: flex-start;
  gap: 4px;
  margin: 8px 0 0;
  padding: 5px 7px;
  font-size: var(--edop-font-xs);
  line-height: 1.4;
  color: #f3b8ad;
  background: rgba(228, 131, 117, 0.1);
  border: 1px solid rgba(228, 131, 117, 0.22);
  border-radius: 7px;
}

.sla .van-icon {
  flex: none;
  margin-top: 1px;
}

/* 设备入口 */
.eq {
  display: flex;
  align-items: center;
  gap: 6px;
  width: 100%;
  margin-top: 8px;
  padding: 6px 7px;
  font-family: inherit;
  text-align: left;
  cursor: pointer;
  background: rgba(255, 255, 255, 0.035);
  border: 1px solid var(--edop-dark-border-weak);
  border-radius: 9px;
}

.eq-ico {
  display: grid;
  flex: none;
  place-items: center;
  width: 26px;
  height: 26px;
  color: var(--edop-color-primary-lift);
  background: rgba(110, 159, 232, 0.1);
  border-radius: 7px;
}

.eq-main {
  flex: 1;
  min-width: 0;
}

.eq-name {
  display: block;
  overflow: hidden;
  font-size: var(--edop-font-sm);
  font-weight: 500;
  line-height: 1.3;
  color: #fff;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.eq-code {
  display: block;
  margin-top: 1px;
  font-size: 10px;
  color: var(--edop-text-3);
}

.eq > .van-icon {
  flex: none;
  color: rgba(255, 255, 255, 0.24);
}

/* panel 卡组 */
.card {
  margin-top: var(--edop-card-gap);
  overflow: hidden;
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-card);
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);
}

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

.g-bar--success {
  background: var(--edop-color-success);
}

.g-bar--warning {
  background: var(--edop-color-warning);
}

.g-bar--neutral {
  background: rgba(255, 255, 255, 0.35);
}

.panel-head h2 {
  margin: 0;
  font-size: var(--edop-font-sm);
  font-weight: 500;
  line-height: 1.2;
  color: #fff;
}

.panel-sub {
  margin: 0;
  font-size: var(--edop-font-sm);
  line-height: 1.2;
  color: var(--edop-text-3);
}

.head-spacer {
  flex: 1;
}

/* 工单信息：双列 spec */
.spec {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 0 8px;
  padding: 2px var(--edop-card-pad) 7px;
}

.spec-item {
  min-width: 0;
  padding: 5px 0;
}

.spec-item:nth-child(n + 3) {
  border-top: 1px solid var(--edop-dark-border-weak);
}

.spec-k {
  display: block;
  font-size: 10px;
  line-height: 1.3;
  color: var(--edop-text-on-dark-4);
}

.spec-v {
  display: block;
  margin-top: 1px;
  overflow: hidden;
  font-size: var(--edop-font-sm);
  line-height: 1.35;
  color: #fff;
  white-space: nowrap;
  text-overflow: ellipsis;
}

/* 故障描述 */
.desc {
  margin: 0;
  padding: 7px var(--edop-card-pad) 9px;
  font-size: var(--edop-font-sm);
  line-height: 1.6;
  color: var(--edop-text-2);
  white-space: pre-wrap;
}

/* 维修结果 */
.result-list {
  padding: 2px var(--edop-card-pad) 6px;
}

.result-row {
  display: flex;
  gap: var(--edop-space-12);
  padding: 7px 0;
}

.result-row + .result-row {
  border-top: 1px solid var(--edop-dark-border-weak);
}

.result-label {
  flex: none;
  width: 60px;
  font-size: 10px;
  line-height: 1.5;
  color: var(--edop-text-on-dark-4);
}

.result-value {
  flex: 1;
  min-width: 0;
  font-size: var(--edop-font-sm);
  line-height: 1.6;
  color: var(--edop-text-2);
  white-space: pre-wrap;
}

/* 任务清单 */
.cl {
  padding: 2px var(--edop-card-pad) 6px;
}

.cl-row {
  display: flex;
  align-items: flex-start;
  gap: 6px;
  padding: 5px 0;
}

.cl-row + .cl-row {
  border-top: 1px solid var(--edop-dark-border-weak);
}

.cl-box {
  display: grid;
  flex: none;
  place-items: center;
  width: 13px;
  height: 13px;
  margin-top: 1px;
  color: #fff;
  background: rgba(255, 255, 255, 0.06);
  border: 1px solid rgba(255, 255, 255, 0.12);
  border-radius: 4px;
}

.cl-row.done .cl-box {
  background: var(--edop-color-success);
  border-color: var(--edop-color-success);
}

.cl-row.undone .cl-box {
  background: rgba(228, 131, 117, 0.16);
  border-color: rgba(228, 131, 117, 0.34);
}

.cl-txt {
  flex: 1;
  min-width: 0;
  font-size: var(--edop-font-sm);
  line-height: 1.4;
  color: #fff;
}

.cl-row.done .cl-txt {
  color: var(--edop-text-3);
  text-decoration: line-through;
  text-decoration-color: rgba(255, 255, 255, 0.18);
}

.cl-tag {
  margin-top: 1px;
}

.checklist-duration {
  margin-left: 4px;
  font-size: 10px;
  font-style: normal;
  color: var(--edop-text-on-dark-4);
}

/* 操作记录时间轴 */
.log {
  padding: 2px var(--edop-card-pad) 7px;
}

.log-row {
  position: relative;
  display: flex;
  gap: 7px;
  padding: 5px 0;
}

.log-axis {
  position: relative;
  display: flex;
  flex: none;
  justify-content: center;
  width: 5px;
}

.log-dot {
  flex: none;
  width: 5px;
  height: 5px;
  margin-top: 4px;
  background: rgba(255, 255, 255, 0.24);
  border-radius: 50%;
}

.log-dot.on {
  background: var(--edop-color-primary);
}

.log-line {
  position: absolute;
  top: 11px;
  bottom: -9px;
  width: 1px;
  background: rgba(255, 255, 255, 0.1);
}

.log-row:last-child .log-line {
  display: none;
}

.log-main {
  flex: 1;
  min-width: 0;
}

.log-title {
  font-size: var(--edop-font-sm);
  line-height: 1.35;
  color: var(--edop-text-2);
}

.log-title b {
  font-weight: 500;
  color: #fff;
}

.log-title em {
  font-style: normal;
}

.log-remark {
  font-size: 10px;
  color: var(--edop-text-3);
}

.log-time {
  flex: none;
  font-size: 10px;
  line-height: 1.5;
  color: var(--edop-text-on-dark-4);
  font-variant-numeric: tabular-nums;
}

.record-empty {
  padding: 18px var(--edop-card-pad);
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
  text-align: center;
}

.verify-tip {
  margin-top: var(--edop-card-gap);
  padding: 9px var(--edop-card-pad);
  font-size: var(--edop-font-xs);
  line-height: 1.4;
  color: var(--edop-color-warning);
  text-align: center;
}

.action-bar {
  position: fixed;
  right: 0;
  bottom: 0;
  left: 0;
  z-index: 30;
  display: flex;
  align-items: center;
  gap: var(--edop-card-gap);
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
  display: -webkit-box;
  overflow: hidden;
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
  white-space: normal;
  word-break: break-all;
  -webkit-box-orient: vertical;
  -webkit-line-clamp: 2;
}

/* 底栏按钮样式由公共类 edop-btn--lg/-primary/-ghost 提供，自有宽度靠右 */

.action-btn:disabled {
  opacity: 0.6;
}

.sheet {
  display: flex;
  flex-direction: column;
  max-height: 88vh;
  color: var(--edop-text-on-dark);
}

.sheet-head {
  display: flex;
  flex: none;
  align-items: flex-start;
  justify-content: space-between;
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

/* 弹层关闭按钮样式由公共类 edop-icon-btn--sm 提供 */

.sheet-body {
  flex: 1;
  display: flex;
  flex-direction: column;
  gap: var(--edop-space-12);
  padding: 0 var(--edop-page-x) var(--edop-card-gap);
  overflow-y: auto;
}

.sheet-field {
  display: flex;
  flex-direction: column;
  gap: 6px;
}

.sheet-label {
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
}

.sheet-label em {
  font-style: normal;
  color: var(--edop-color-danger);
}

.picker-field {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: var(--edop-card-gap);
  font-family: inherit;
  text-align: left;
}

.picker-field .placeholder {
  color: var(--edop-text-on-dark-4);
}

.picker-field .van-icon {
  flex: none;
  color: var(--edop-text-on-dark-4);
}

.rate-row {
  display: flex;
  align-items: center;
  gap: 6px;
}

.rate-star {
  padding: 2px;
  font-family: inherit;
  color: var(--edop-text-on-dark-4);
  background: none;
  border: none;
}

.rate-star.on {
  color: var(--edop-color-warning);
}

.sheet-textarea,
.sheet-input {
  width: 100%;
  padding: 9px var(--edop-space-12);
  font-family: inherit;
  font-size: var(--edop-font-size-12);
  line-height: 1.6;
  color: var(--edop-text-on-dark);
  background: rgba(255, 255, 255, 0.04);
  border: 1px solid var(--edop-dark-border-weak);
  border-radius: var(--edop-radius-8);
  outline: none;
}

.sheet-textarea {
  resize: vertical;
}

.sheet-textarea::placeholder,
.sheet-input::placeholder {
  color: var(--edop-text-on-dark-4);
}

.sheet-textarea:focus,
.sheet-input:focus {
  border-color: rgba(110, 159, 232, 0.5);
}

.sheet-grid {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: var(--edop-card-gap);
}

.checklist-edit {
  display: flex;
  flex-direction: column;
  gap: var(--edop-card-gap);
  padding: var(--edop-space-8);
  background: rgba(255, 255, 255, 0.03);
  border: 1px solid var(--edop-dark-border-weak);
  border-radius: var(--edop-radius-8);
}

.checklist-edit-row {
  display: flex;
  flex-direction: column;
  gap: 6px;
  padding-bottom: var(--edop-space-8);
}

.checklist-edit-row + .checklist-edit-row {
  border-top: 1px solid var(--edop-dark-border-weak);
  padding-top: var(--edop-space-8);
}

.checklist-edit-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: var(--edop-card-gap);
}

.checklist-actions {
  display: flex;
  flex: none;
  gap: 4px;
}

.mini-btn {
  padding: 3px 8px;
  font-family: inherit;
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
  background: rgba(255, 255, 255, 0.05);
  border: 1px solid var(--edop-dark-border-weak);
  border-radius: 999px;
}

.mini-btn.active {
  color: #a9dfb7;
  background: rgba(93, 187, 138, 0.16);
  border-color: rgba(93, 187, 138, 0.42);
}

.mini-btn.danger.active {
  color: #ffd7d7;
  background: rgba(228, 131, 117, 0.16);
  border-color: rgba(228, 131, 117, 0.42);
}

.sheet-foot {
  display: flex;
  flex: none;
  gap: var(--edop-card-gap);
  padding: 10px var(--edop-space-16) calc(var(--edop-safe-area-bottom) + 10px);
  border-top: 1px solid var(--edop-dark-border-weak);
}

.sheet-cancel,
.sheet-submit {
  flex: 1;
  height: 42px;
  font-family: inherit;
  font-size: var(--edop-font-size-14);
  font-weight: 600;
  border-radius: var(--edop-radius-12);
}

.sheet-cancel {
  color: var(--edop-text-on-dark-2);
  background: var(--edop-dark-surface);
  border: 1px solid var(--edop-dark-border);
}

.sheet-submit {
  color: #fff;
  background: var(--edop-color-primary);
  border: none;
}

.sheet-submit:disabled {
  opacity: 0.6;
}
</style>
