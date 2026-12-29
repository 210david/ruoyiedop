<template>
  <div class="wms-page flow-detail edop-dark-page" :class="{ 'has-action': hasActions }">
    <PageHeader
      :title="isTask ? '流程办理' : '流程详情'"
      :subtitle="processName || '流程信息'"
      :fallback="isTask ? '/flow/todo' : '/flow'"
    />

    <div class="wms-content">
      <AppState v-if="loading" type="loading" text="加载流程详情" />
      <AppState v-else-if="failed" type="error" :text="errorText" @retry="load" />

      <template v-else>
        <!-- 概览卡：标题 + 紧急程度 + 流程编号 + 发起人 + 当前节点（对齐 flow-detail-v1.html .ov） -->
        <section class="ov-card edop-panel">
          <div class="ov-top">
            <h2 class="ov-title">{{ detailTitle }}</h2>
            <span
              v-if="ovUrgency.label"
              class="wms-tag"
              :style="tagStyle({ tone: ovUrgency.tone })"
            >
              {{ ovUrgency.label }}
            </span>
          </div>
          <p class="ov-meta">
            {{ processName || '未知流程' }}
            <template v-if="ovProcessNo"> · 编号 <b class="ov-mono">{{ ovProcessNo }}</b></template>
          </p>
          <p class="ov-meta">
            {{ ovStarter }}<template v-if="ovStartTime"> · 提交于 {{ formatFullTime(ovStartTime) }}</template>
          </p>
          <div v-if="ovCurrent" class="ov-cur">
            <span class="ov-cur-label">当前节点</span>
            <span class="ov-cur-value">{{ ovCurrent }}</span>
            <span v-if="isTask && !resubmitMode" class="ov-cur-flag"><i class="ov-pulse" />待我处理</span>
          </div>
        </section>

        <section class="flow-card edop-panel">
          <div class="card-head">
            <h3 class="card-title">{{ formGroups.length === 1 ? formGroups[0].title : '表单信息' }}</h3>
            <span class="card-hint">{{ resubmitMode ? '可编辑' : '只读' }}</span>
          </div>
          <!-- 发起人节点重提：主表字段可编辑（与 PC 办理页 editableAll 同口径） -->
          <DynForm
            v-if="resubmitMode && resubmitGroups.length"
            :groups="resubmitGroups"
            :values="editValues"
            :perms="resubmitPerms"
            flat
          />
          <!-- 单组直渲染（组名已作为卡片标题，避免双层「表单信息」）；多组用折叠分组 -->
          <div v-else-if="formGroups.length === 1" class="kv-list">
            <div
              v-for="field in formGroups[0].fields"
              :key="field.field"
              class="kv-row"
              :class="{ block: isBlockField(field, variables[field.field]) || isAttachField(field) }"
            >
              <span class="kv-label">{{ field.label || field.field }}</span>
              <AttachUpload
                v-if="isAttachField(field)"
                class="kv-attach"
                :model-value="String(variables[field.field] || '')"
                disabled
              />
              <span v-else class="kv-value">{{ valueOf(variables[field.field]) }}</span>
            </div>
          </div>
          <van-collapse v-else-if="formGroups.length" v-model="activeGroups" class="flow-collapse">
            <van-collapse-item
              v-for="group in formGroups"
              :key="group.key"
              :name="group.key"
              :title="group.title"
              :value="`${group.fields.length} 项`"
            >
              <div class="kv-list">
                <div
                  v-for="field in group.fields"
                  :key="field.field"
                  class="kv-row"
                  :class="{ block: isBlockField(field, variables[field.field]) || isAttachField(field) }"
                >
                  <span class="kv-label">{{ field.label || field.field }}</span>
                  <!-- 附件字段：文件列表展示（可预览/打开），不显示原始逗号串 -->
                  <AttachUpload
                    v-if="isAttachField(field)"
                    class="kv-attach"
                    :model-value="String(variables[field.field] || '')"
                    disabled
                  />
                  <span v-else class="kv-value">{{ valueOf(variables[field.field]) }}</span>
                </div>
              </div>
            </van-collapse-item>
          </van-collapse>
          <p v-else class="card-empty">该流程未配置表单或暂无表单数据</p>
        </section>

        <section v-if="detailTables.length" class="flow-card edop-panel">
          <div class="card-head">
            <h3 class="card-title">明细数据</h3>
            <span class="card-hint">{{ detailTables.length }} 张明细表</span>
          </div>
          <!-- 重提模式：明细行可编辑（添加行 / 删除行），与 PC 办理页明细编辑同口径 -->
          <template v-if="resubmitMode">
            <div v-for="table in detailTables" :key="table.key" class="resubmit-table">
              <div class="table-head">
                <span class="table-name">{{ table.title }}</span>
                <button type="button" class="line-add" @click="addResubmitRow(table.key)">
                  <van-icon name="plus" size="12" />
                  添加一行
                </button>
              </div>
              <div
                v-for="(row, rowIndex) in resubmitDetailRows[table.key]"
                :key="rowIndex"
                class="detail-line"
              >
                <div class="detail-line-head">
                  <span>第 {{ rowIndex + 1 }} 行</span>
                  <button type="button" class="line-remove" @click="removeResubmitRow(table.key, rowIndex)">
                    删除
                  </button>
                </div>
                <div
                  v-for="column in table.columns"
                  :key="column.field"
                  class="dyn-field"
                  :class="{ block: column.form === 'textarea' }"
                >
                  <span class="dyn-label">{{ column.label || column.field }}</span>
                  <textarea
                    v-if="column.form === 'textarea'"
                    :value="lineText(row[column.field])"
                    rows="2"
                    @input="row[column.field] = eventValue($event)"
                  />
                  <input
                    v-else-if="column.form === 'number' || column.dtype === 'int' || column.dtype === 'float'"
                    class="wms-mono"
                    type="number"
                    :step="column.dtype === 'int' ? '1' : '0.01'"
                    :value="lineText(row[column.field])"
                    @change="row[column.field] = numberOrNull(eventValue($event))"
                  />
                  <input
                    v-else-if="column.form === 'date' || column.form === 'datetime'"
                    :type="column.form === 'datetime' ? 'datetime-local' : 'date'"
                    :value="lineDate(row[column.field])"
                    @change="row[column.field] = eventValue($event)"
                  />
                  <input
                    v-else
                    :value="lineText(row[column.field])"
                    :placeholder="`请输入${column.label || column.field}`"
                    @input="row[column.field] = eventValue($event)"
                  />
                </div>
              </div>
            </div>
          </template>
          <van-collapse v-else v-model="activeTables" class="flow-collapse">
            <van-collapse-item
              v-for="table in detailTables"
              :key="table.key"
              :name="table.key"
              :title="table.title"
              :value="`${table.rows.length} 行`"
            >
              <div class="detail-rows">
                <div v-for="(row, rowIndex) in table.rows" :key="rowIndex" class="detail-row">
                  <p class="detail-row-title">第 {{ rowIndex + 1 }} 行</p>
                  <div
                    v-for="column in table.columns"
                    :key="column.field"
                    class="kv-row"
                    :class="{ block: isBlockField(column, row[column.field]) }"
                  >
                    <span class="kv-label">{{ column.label || column.field }}</span>
                    <span class="kv-value">{{ valueOf(row[column.field]) }}</span>
                  </div>
                </div>
              </div>
            </van-collapse-item>
          </van-collapse>
        </section>

        <section class="flow-card edop-panel">
          <div class="card-head">
            <h3 class="card-title">审批记录</h3>
            <span class="card-hint">{{ historyRows.length }} 条</span>
          </div>
          <div v-if="historyRows.length" class="timeline">
            <div v-for="(item, index) in historyRows" :key="`${item.taskId || 'row'}-${index}`" class="tl-row">
              <span class="tl-axis">
                <span class="tl-dot" :style="{ background: tagColor(outcomeMeta(item).tone) }" />
                <span v-if="index < historyRows.length - 1" class="tl-line" />
              </span>
              <span class="tl-body">
                <span class="tl-head">
                  <b class="tl-name">{{ item.taskName || (item.outcome === 'start' ? '发起申请' : '流程节点') }}</b>
                  <span class="wms-tag" :style="tagStyle(outcomeMeta(item))">{{ outcomeMeta(item).label }}</span>
                </span>
                <span class="tl-meta">
                  {{ item.assigneeName || item.startUserName || '待认领' }} ·
                  {{ formatFullTime(item.endTime || item.createTime) }}
                </span>
                <span v-if="receiverText(index)" class="tl-receiver">{{ receiverText(index) }}</span>
                <!-- 意见（富文本转纯文本）；空意见显示与 PC 一致的默认文案，不留空白 -->
                <span
                  v-if="commentText(item)"
                  class="tl-comment"
                  :class="{ clamped: isLongOpinion(item) && !expandedOpinions[opinionKey(item, index)] }"
                >
                  {{ commentText(item) }}
                </span>
                <span v-else class="tl-comment is-none">{{ noneNote(item) }}</span>
                <button
                  v-if="commentText(item) && isLongOpinion(item)"
                  type="button"
                  class="tl-more"
                  @click="toggleOpinion(opinionKey(item, index))"
                >
                  {{ expandedOpinions[opinionKey(item, index)] ? '收起' : '展开全部' }}
                </button>
              </span>
            </div>
          </div>
          <p v-else class="card-empty">暂无审批记录</p>
        </section>
      </template>
    </div>

    <!-- 底栏与发起页同一套规则：次要按钮（转办/加签/抄送/终止/保存）小尺寸在左，主按钮（同意/驳回）小尺寸靠右 -->
    <div v-if="isTask && !loading && !failed && hasActions" class="flow-action-bar">
      <button
        v-if="canTransfer"
        type="button"
        class="flow-action edop-btn edop-btn--sm edop-btn--ghost"
        @click="openUserPicker('transfer')"
      >
        {{ actionLabel('transfer', '转办') }}
      </button>
      <button
        v-if="canAddSign"
        type="button"
        class="flow-action edop-btn edop-btn--sm edop-btn--ghost"
        @click="openUserPicker('addSign')"
      >
        {{ actionLabel('addSign', '加签') }}
      </button>
      <button
        v-if="canCc"
        type="button"
        class="flow-action edop-btn edop-btn--sm edop-btn--ghost"
        @click="openUserPicker('cc')"
      >
        {{ actionLabel('cc', '抄送') }}
      </button>
      <button
        v-if="canTerminate"
        type="button"
        class="flow-action edop-btn edop-btn--sm edop-btn--reject"
        @click="terminateOpen = true"
      >
        {{ actionLabel('terminate', '终止') }}
      </button>
      <button
        v-if="resubmitMode"
        type="button"
        class="flow-action edop-btn edop-btn--sm edop-btn--ghost"
        :disabled="submitting"
        @click="saveResubmit"
      >
        保存
      </button>
      <button v-if="canReject" type="button" class="flow-action edop-btn edop-btn--sm edop-btn--reject" @click="openApprove('rejected')">
        {{ actionLabel('reject', '驳回') }}
      </button>
      <button v-if="canSubmit" type="button" class="flow-action edop-btn edop-btn--sm edop-btn--success" @click="openApprove('approved')">
        {{ resubmitMode ? '重新提交' : actionLabel('submit', '同意') }}
      </button>
    </div>

    <!-- 已办收回：下一节点办理前可收回重新办理（与 PC 已办「收回」同口径） -->
    <div v-if="!isTask && !loading && !failed && canRecall" class="flow-action-bar">
      <button type="button" class="flow-action edop-btn edop-btn--sm edop-btn--warning" @click="recallInstance">
        收回流程
      </button>
    </div>

    <van-popup
      v-model:show="approveOpen"
      position="bottom"
      round
      class="wms-sheet-popup"
      :style="{ maxHeight: '88vh' }"
    >
      <div class="approve-sheet">
        <div class="sheet-head">
          <div class="sheet-titles">
            <h3 class="sheet-title">{{ approveSheetTitle }}</h3>
            <p class="sheet-sub">{{ detailTitle }}</p>
          </div>
          <button type="button" class="sheet-close edop-icon-btn edop-icon-btn--sm" @click="approveOpen = false">
            <van-icon name="cross" size="16" />
          </button>
        </div>

        <div class="sheet-body">
          <template v-if="approveMode === 'rejected'">
            <div class="sheet-label">退回环节<i>*</i></div>
            <div class="wms-chips return-chips">
              <button
                v-for="node in returnNodes"
                :key="node.id"
                type="button"
                class="wms-chip"
                :class="{ active: returnNodeId === node.id }"
                @click="returnNodeId = node.id"
              >
                {{ node.name }}
              </button>
            </div>
            <p class="sheet-hint">退回后由所选环节重新办理</p>
          </template>

          <template v-else>
            <template v-if="pickNodes.length">
              <div class="sheet-label">下一环节办理人<i>*</i></div>
              <button
                v-for="node in pickNodes"
                :key="node.id"
                type="button"
                class="next-row"
                @click="openNextPicker(node)"
              >
                <span>{{ node.name }}</span>
                <span class="next-value">
                  {{ nextPicked[node.id]?.title || '请选择' }}
                  <van-icon name="arrow" size="12" />
                </span>
              </button>
            </template>
            <p v-else-if="nextLoading" class="sheet-hint">正在获取下一环节…</p>
          </template>

          <div class="sheet-label opinion-label">
            审批意见<i v-if="opinionRequired">*</i>
          </div>
          <textarea
            v-model="opinion"
            rows="4"
            maxlength="200"
            :placeholder="opinionRequired ? '请输入审批意见' : '选填，可填写审批意见'"
          />
          <div class="opinion-foot">
            <p class="sheet-hint">
              {{ opinionRequired ? '当前节点要求填写审批意见' : '意见将记录到流程审批记录' }}
            </p>
            <span class="opinion-count">{{ opinion.length }}/200</span>
          </div>

          <div class="sheet-label opinion-sub">快捷意见</div>
          <div class="wms-chips preset-chips">
            <button
              v-for="preset in opinionPresets"
              :key="preset"
              type="button"
              class="wms-chip"
              @click="appendOpinion(preset)"
            >
              {{ preset }}
            </button>
          </div>

          <p class="flow-tip-sheet">
            <van-icon name="info-o" size="12" />
            <span>{{ flowTipText }}</span>
          </p>
        </div>

        <div class="sheet-foot">
          <button type="button" class="sheet-btn edop-btn edop-btn--md edop-btn--ghost" @click="approveOpen = false">取消</button>
          <button
            type="button"
            class="sheet-btn edop-btn edop-btn--md"
            :class="approveMode === 'approved' ? 'edop-btn--success' : 'edop-btn--reject'"
            :disabled="submitting"
            @click="submitApproval"
          >
            {{ submitting ? '提交中...' : approveMode === 'approved' ? '确认同意' : '确认驳回' }}
          </button>
        </div>
      </div>
    </van-popup>

    <OptionSheet
      v-model="pickerOpen"
      :title="pickerTitle"
      :options="pickerOptions"
      :loading="pickerLoading"
      searchable
      :search-placeholder="pickerMode === 'next' ? '搜索办理人' : '搜索姓名 / 账号'"
      :empty-text="pickerMode === 'next' ? '暂无可选办理人' : '暂无人员数据'"
      @search="filterPicker"
      @select="onPickerSelect"
    />

    <!-- 终止：办理人强制结束流程（与 PC 办理页同口径，需填写终止原因） -->
    <van-popup
      v-model:show="terminateOpen"
      position="bottom"
      round
      class="wms-sheet-popup"
      :style="{ maxHeight: '72vh' }"
    >
      <div class="approve-sheet">
        <div class="sheet-head">
          <div class="sheet-titles">
            <h3 class="sheet-title">终止流程</h3>
            <p class="sheet-sub">终止后流程将立即结束且无法恢复</p>
          </div>
          <button type="button" class="sheet-close edop-icon-btn edop-icon-btn--sm" @click="terminateOpen = false">
            <van-icon name="cross" size="16" />
          </button>
        </div>
        <div class="sheet-body">
          <div class="sheet-label">终止原因</div>
          <textarea
            v-model="terminateReason"
            rows="3"
            placeholder="请输入终止原因（留空默认为「办理人终止」）"
          />
          <p class="sheet-hint">终止后该流程进入「已中断」，请谨慎操作。</p>
        </div>
        <div class="sheet-foot">
          <button type="button" class="sheet-btn edop-btn edop-btn--md edop-btn--ghost" @click="terminateOpen = false">取消</button>
          <button
            type="button"
            class="sheet-btn edop-btn edop-btn--md edop-btn--reject"
            :disabled="submitting"
            @click="submitTerminate"
          >
            {{ submitting ? '提交中...' : '确认终止' }}
          </button>
        </div>
      </div>
    </van-popup>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, reactive, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { showConfirmDialog, showToast } from 'vant'
import PageHeader from '@/components/base/PageHeader.vue'
import AppState from '@/components/base/AppState.vue'
import OptionSheet from '@/views/wms/components/OptionSheet.vue'
import {
  addSignFlowTask,
  completeFlowTask,
  getFlowFormByProcess,
  getFlowHistory,
  getFlowInstance,
  getFlowNextNodes,
  getFlowReturnNodes,
  getFlowTaskForm,
  listFlowUsers,
  listOpinionPresets,
  listTodoTasks,
  recallFlowTask,
  saveFlowTaskForm,
  sendFlowTaskCc,
  terminateFlowTask,
  transferFlowTask,
  type FlowFormDef,
  type FlowInstanceRow,
  type FlowNextNode,
  type FlowReturnNode,
  type FlowTaskFormData,
  type FlowTaskRow
} from '@/api/flow'
import DynForm, { type DynField, type DynGroup } from '../components/DynForm.vue'
import AttachUpload from '@/components/AttachUpload.vue'
import { describeRequestError } from '@/utils/request'
import { tonePalette } from '@/utils/tone'
import type { Tone } from '@/mock/workbench'
import {
  dictOf,
  formatFormValue,
  outcomeMap,
  parseJson
} from '../dict'

interface FormField {
  field: string
  label?: string
  form?: string
  type?: string
  table?: string
  options?: unknown[]
  [key: string]: any
}

interface FormGroup {
  key: string
  title: string
  fields: FormField[]
}

interface DetailTable {
  key: string
  title: string
  columns: FormField[]
  rows: Record<string, any>[]
}

interface PickerOption {
  id: number | string
  title: string
  subtitle?: string
  extra?: string
}

type ApproveMode = 'approved' | 'rejected'
type PickerMode = '' | 'transfer' | 'addSign' | 'cc' | 'next'

/** 流程系统字段在页头 / 审批记录展示，不重复放进表单键值 */
const SYS_FIELDS = new Set(['title', 'processNo', 'urgency', 'signOpinion', 'printCount', 'procStatus'])

const route = useRoute()
const router = useRouter()

const taskId = computed(() => String(route.params.taskId || ''))
const isTask = computed(() => !!taskId.value)
const instanceId = ref(String(route.params.instanceId || route.query.instanceId || ''))

const loading = ref(true)
const failed = ref(false)
const errorText = ref('流程详情加载失败，请稍后重试')

const taskForm = ref<FlowTaskFormData | null>(null)
const flowInstance = ref<FlowInstanceRow | null>(null)
const historyRows = ref<FlowTaskRow[]>([])
const variables = ref<Record<string, any>>({})
const formFields = ref<FormField[]>([])
const formGroups = ref<FormGroup[]>([])
const detailTables = ref<DetailTable[]>([])
const activeGroups = ref<string[]>([])
const activeTables = ref<string[]>([])
const returnNodes = ref<FlowReturnNode[]>([])

const approveOpen = ref(false)
const approveMode = ref<ApproveMode>('approved')
const opinion = ref('')
const returnNodeId = ref('')
const submitting = ref(false)

/* 快捷审批意见：与 PC 办理页同源（/flowable/opinionPreset/list，个人配置→系统默认优先级） */
const OPINION_PRESETS_FALLBACK = [
  '同意',
  '情况属实，同意办理',
  '同意，请领导审批',
  '请补充相关材料后再提交',
  '不同意，请修改后重新提交'
]
const opinionPresetList = ref<string[]>([])
const opinionPresets = computed(() =>
  opinionPresetList.value.length ? opinionPresetList.value : OPINION_PRESETS_FALLBACK
)

/** 加载快捷意见（取不到时用内置兜底短语，不阻塞审批） */
function loadOpinionPresets() {
  listOpinionPresets()
    .then((res) => {
      const current = res.data?.current
      opinionPresetList.value = Array.isArray(current) ? current : []
    })
    .catch(() => {
      /* 保持兜底短语 */
    })
}

/** 点击快捷意见：追加到意见末尾（不覆盖已手写内容，换行分隔，对齐 PC 分段追加） */
function appendOpinion(text: string) {
  if (!text) return
  const cur = opinion.value.trim()
  opinion.value = cur ? `${cur}\n${text}` : text
}

/* 终止流程（与 PC 办理页 terminate 同口径） */
const terminateOpen = ref(false)
const terminateReason = ref('')

async function submitTerminate() {
  submitting.value = true
  try {
    const res = await terminateFlowTask(
      taskId.value,
      terminateReason.value.trim() || '办理人终止'
    )
    terminateOpen.value = false
    showToast(res.msg || '流程已终止')
    router.replace('/flow/todo')
  } catch {
    // 请求层已统一提示
  } finally {
    submitting.value = false
  }
}

/** 已办收回：确认后流程回到原办理环节（与 PC recallMyTask 同口径） */
async function recallInstance() {
  try {
    await showConfirmDialog({
      title: '收回流程',
      message: `确认收回流程「${
        flowInstance.value?.title || flowInstance.value?.processDefinitionName || '-'
      }」？收回后流程回到您办理的环节，由您重新办理。`
    })
  } catch {
    return
  }
  submitting.value = true
  try {
    const res = await recallFlowTask(instanceId.value)
    showToast(res.msg || '已收回')
    router.back()
  } catch {
    // 请求层已统一提示
  } finally {
    submitting.value = false
  }
}
const nextNodes = ref<FlowNextNode[]>([])
const nextLoading = ref(false)
const nextPicked = ref<Record<string, PickerOption>>({})

const pickerOpen = ref(false)
const pickerMode = ref<PickerMode>('')
const pickerTitle = ref('')
const pickerLoading = ref(false)
const pickerOptions = ref<PickerOption[]>([])
const pickerBaseOptions = ref<PickerOption[]>([])
const pickerTarget = ref<FlowNextNode | null>(null)

const processName = computed(
  () => flowInstance.value?.processDefinitionName || taskForm.value?.nodeFormName || ''
)
const detailTitle = computed(
  () => flowInstance.value?.title || String(variables.value.title || '') || '流程详情'
)

/** 发起人节点重提模式（与 PC 办理页 editableAll 同口径） */
const resubmitMode = computed(() => isTask.value && !!taskForm.value?.editableAll)

/** 重提可编辑字段（明细表字段除外） */
const resubmitGroups = ref<DynGroup[]>([])
const resubmitPerms = reactive<Record<string, string>>({})
const editValues = reactive<Record<string, any>>({})
const resubmitDetailRows = ref<Record<string, Record<string, any>[]>>({})

/** 系统只读字段（与 PC SYS_READONLY_FIELDS / FlowSystemFields 对齐） */
const RESUBMIT_SYS_READONLY = new Set(['procStatus', 'printCount', 'processNo'])
/** 重提表单隐藏的系统字段 */
const RESUBMIT_HIDDEN = new Set(['signOpinion', 'printCount', 'procStatus', 'detailData'])

const menuKeys = computed(() => {
  const menus = taskForm.value?.opMenus || []
  if (menus.length) {
    return taskForm.value?.editableAll ? menus.filter((key) => key === 'submit') : menus
  }
  return taskForm.value?.editableAll ? ['submit'] : ['submit', 'reject']
})

const canSubmit = computed(() => menuKeys.value.includes('submit') && (resubmitMode.value || !taskForm.value?.editableAll))
const canTransfer = computed(() => menuKeys.value.includes('transfer'))
const canAddSign = computed(() => menuKeys.value.includes('addSign') && !taskForm.value?.editableAll)
const canCc = computed(() => menuKeys.value.includes('cc') && !taskForm.value?.editableAll)
const canTerminate = computed(() => menuKeys.value.includes('terminate'))
const canReject = computed(
  () => menuKeys.value.includes('reject') && returnNodes.value.length > 0 && !taskForm.value?.editableAll
)
const hasActions = computed(
  () =>
    canSubmit.value || canTransfer.value || canAddSign.value || canCc.value || canTerminate.value || canReject.value
)

const approveSheetTitle = computed(() => {
  if (approveMode.value === 'rejected') return '驳回退回'
  return resubmitMode.value ? '重新提交' : '同意审批'
})

/** 已办收回：下一节点办理前可收回（列表行带 canRecall=1 进入，与 PC 同口径） */
const canRecall = computed(
  () =>
    route.query.canRecall === '1' &&
    flowInstance.value?.status === 'running' &&
    !flowInstance.value?.endTime
)

const opinionRequired = computed(() => !!taskForm.value?.signOpinionRequired)

/** 流转提示条：同意=流转至下一环节并通知申请人；驳回=退回至所选环节（与 PC 提交弹窗提示同口径） */
const flowTipText = computed(() => {
  if (approveMode.value === 'rejected') {
    const node = returnNodes.value.find((item) => item.id === returnNodeId.value)
    return node
      ? `驳回后流程将退回至「${node.name}」重新办理`
      : '驳回后流程将退回至所选环节重新办理'
  }
  if (nextLoading.value) return '正在获取下一环节…'
  const names = nextNodes.value.map((node) => node.name).filter(Boolean)
  return names.length
    ? `提交后将流转至「${names.join('、')}」，并通知申请人`
    : '未解析到下一步审批节点，提交后由流程引擎自动流转'
})

const pickNodes = computed(() =>
  nextNodes.value.filter(
    (node) => node.needPick && (node.people || []).some((person) => person.userId)
  )
)

function tagStyle(meta: { tone: Tone }) {
  return { color: tonePalette[meta.tone].color, background: tonePalette[meta.tone].bg }
}

/* ===== 概览卡（呈现层）：状态/紧急度/编号/发起人/当前节点（与 PC 详情同口径） ===== */
const ovUrgency = computed<{ label: string; tone: Tone }>(() => {
  const raw = String(flowInstance.value?.urgency || variables.value.urgency || '')
  if (raw === '2') return { label: '紧急', tone: 'danger' }
  if (raw === '3') return { label: '特急', tone: 'danger' }
  return { label: '', tone: 'neutral' }
})

const ovProcessNo = computed(() => String(flowInstance.value?.processNo || variables.value.processNo || ''))

const ovStarter = computed(() => {
  const row = flowInstance.value
  if (!row?.startUserName && !taskForm.value) return ''
  return row?.startUserName || ''
})

const ovStartTime = computed(() => flowInstance.value?.startTime || '')

const ovCurrent = computed(() => {
  const row = flowInstance.value
  if (row?.status === 'completed') return '流程已结束'
  if (row?.status === 'canceled') return '流程已中断'
  return row?.currentActivityName || ''
})

function tagColor(tone: Tone) {
  return tonePalette[tone].color
}

function formatFullTime(value?: string) {
  if (!value) return '—'
  return String(value).slice(0, 16)
}

function valueOf(value: unknown) {
  return formatFormValue(value)
}

function isBlockField(field: FormField, value: unknown) {
  const text = formatFormValue(value)
  return field.form === 'textarea' || field.form === 'attach' || text.length > 24 || text.includes('\n')
}

/** 附件字段（fieldsJson 的 form=attach 或 PC 归集 rtype=attach） */
function isAttachField(field: FormField) {
  return String(field.form || field.rtype || '') === 'attach'
}

/** 富文本转纯文本（与 PC utils htmlToText 同口径：去标签、保留换行、还原实体） */
function htmlToText(html: unknown): string {
  const s = String(html ?? '')
  if (!s) return ''
  if (!/[<&]/.test(s)) return s
  return s
    .replace(/<br\s*\/?>/gi, '\n')
    .replace(/<\/(p|div|li|h[1-6]|blockquote|pre|tr)>/gi, '\n')
    .replace(/<[^>]*>/g, '')
    .replace(/&nbsp;/gi, ' ')
    .replace(/&lt;/gi, '<')
    .replace(/&gt;/gi, '>')
    .replace(/&quot;/gi, '"')
    .replace(/&#39;/gi, "'")
    .replace(/&amp;/gi, '&')
    .replace(/\n{2,}/g, '\n')
    .trim()
}

function commentText(item: FlowTaskRow) {
  // 转办行意见列留空：转办说明并入「接收人」展示（与 PC FlowOpinion 同口径）
  if (item.outcome === 'delegate') return ''
  const raw = item.comment
  if (!raw) return ''
  // 历史数据里存在被序列化后写入批注的脏数据，含控制字符时不展示，避免撑开整屏乱码
  if (/[\u0000-\u0008\u000e-\u001f]/.test(String(raw)) || /com\.alibaba\.fastjson2|java\.lang\.|java\.util\./.test(String(raw))) {
    return ''
  }
  const text = htmlToText(raw)
  if (!text || text === '-') return ''
  return text.length > 800 ? `${text.slice(0, 800)}…` : text
}

/* ===== 审批记录空态/接收人/长意见（与 PC FlowOpinion 同口径） ===== */

const LONG_OPINION = 110
const expandedOpinions = ref<Record<string, boolean>>({})

function opinionKey(item: FlowTaskRow, index: number) {
  return (item.taskId || item.taskName || '') + '-' + index
}

function toggleOpinion(key: string) {
  expandedOpinions.value[key] = !expandedOpinions.value[key]
}

function isLongOpinion(item: FlowTaskRow) {
  const text = commentText(item)
  return text.length > LONG_OPINION || text.split('\n').length > 3
}

const flowEnded = computed(() =>
  historyRows.value.some((t) => t.outcome === 'end' || t.outcome === 'canceled')
)

/** 空意见文案：待办 / 未被处理 / 流程结束前未办理 / 正常无意见（与 PC noneNote 同口径） */
function noneNote(item: FlowTaskRow) {
  const state = item.state || (item.endTime ? 'done' : 'pending')
  if (item.skipped) return '本人未办理（该环节已由他人处理）'
  if (state === 'pending' && !flowEnded.value) return '等待办理，暂无意见'
  if (state === 'undone' && !flowEnded.value) return '本人未办理（该环节已由他人处理）'
  if (flowEnded.value && !item.outcome && state === 'undone') return '流程结束前未办理'
  return '—'
}

/** 接收人说明：转办/抄送/管理员干预直接展示，其余推导下一节点办理人（与 PC receiver 同口径） */
function receiverText(index: number) {
  const list = historyRows.value
  const item = list[index]
  if (!item) return ''
  if (item.outcome === 'end' || item.outcome === 'canceled') return ''
  const raw = commentText(item)
  if (item.outcome === 'delegate') {
    const note = raw && item.receiverName && !raw.includes(item.receiverName) ? `（${raw}）` : ''
    return `转办给 ${item.receiverName || '-'}${note}`
  }
  if (item.outcome === 'cc' || item.outcome === 'ccSend' || item.outcome === 'intervene') {
    return item.receiverName || ''
  }
  const next = list
    .slice(index + 1)
    .find(
      (x) =>
        x.taskId !== item.taskId &&
        x.taskId !== '__start__' &&
        !['cc', 'ccSend', 'intervene'].includes(x.outcome || '')
    )
  if (!next) return flowEnded.value ? '流程结束' : ''
  const names = [
    ...new Set(
      list
        .filter((x) => x.taskId === next.taskId)
        .map((x) => x.assigneeName || x.startUserName || '')
        .filter(Boolean)
    )
  ]
  return next.taskName + (names.length ? '：' + names.join('、') : '（待认领）')
}

function outcomeMeta(item: FlowTaskRow): { label: string; tone: Tone } {
  if (item.outcome) return dictOf(outcomeMap, item.outcome)
  if (!item.endTime) return { label: '办理中', tone: 'warning' }
  return { label: '已办理', tone: 'neutral' }
}

async function resolveInstanceId() {
  try {
    const res = await listTodoTasks({ pageNum: 1, pageSize: 200 })
    const hit = (res.rows || []).find((row) => row.taskId === taskId.value)
    return hit?.instanceId || ''
  } catch {
    return ''
  }
}

function buildFormView(fieldsJson: string | undefined, layoutJson: string | undefined, vars: Record<string, any>) {
  const parsedFields = parseJson<FormField[]>(fieldsJson, [])
  const seen = new Set<string>()
  const fields: FormField[] = []
  for (const item of parsedFields) {
    if (!item || !item.field || seen.has(item.field)) continue
    seen.add(item.field)
    fields.push(item)
  }
  formFields.value = fields

  const layout = parseJson<{ sections?: any[] }>(layoutJson, {})
  const sections = Array.isArray(layout.sections) ? layout.sections : []
  const mainFields = fields.filter(
    (item) => (!item.table || item.table === 'main') && !SYS_FIELDS.has(item.field)
  )
  const fieldMap = new Map(mainFields.map((item) => [item.field, item]))
  const groups: FormGroup[] = []
  const used = new Set<string>()

  sections.forEach((section, index) => {
    const list: FormField[] = []
    for (const row of section?.rows || []) {
      for (const cell of row || []) {
        const key = typeof cell === 'string' ? cell : cell?.field
        const field = key ? fieldMap.get(key) : undefined
        if (field && !used.has(field.field)) {
          used.add(field.field)
          list.push(field)
        }
      }
    }
    if (list.length) {
      groups.push({
        key: `section-${index}`,
        title: section?.title || '表单信息',
        fields: list
      })
    }
  })

  const rest = mainFields.filter((item) => !used.has(item.field))
  if (rest.length) {
    groups.push({
      key: 'rest',
      title: sections.length ? '其他信息' : '表单信息',
      fields: rest
    })
  }

  if (!groups.length) {
    const fallback = Object.keys(vars)
      .filter((key) => !SYS_FIELDS.has(key) && key !== 'detailData')
      .map((key) => ({ field: key, label: key }))
    if (fallback.length) {
      groups.push({ key: 'variables', title: '表单信息', fields: fallback })
    }
  }

  formGroups.value = groups
  activeGroups.value = groups.length ? [groups[0].key] : []
  buildDetailTables(vars)
}

function buildDetailTables(vars: Record<string, any>) {
  const detailData = vars.detailData
  if (!detailData || typeof detailData !== 'object' || Array.isArray(detailData)) {
    detailTables.value = []
    activeTables.value = []
    return
  }
  const tables: DetailTable[] = []
  for (const [key, value] of Object.entries(detailData)) {
    if (!Array.isArray(value) || !value.length) continue
    const rows = value.filter((row) => row && typeof row === 'object') as Record<string, any>[]
    if (!rows.length) continue
    // 保留完整字段定义（重提编辑需要 form/dtype 判断控件类型）
    const columns = formFields.value.filter((item) => item.table === key)
    const resolvedColumns = columns.length
      ? columns.map((item) => ({ ...item, label: item.label || item.field }))
      : Object.keys(rows[0]).map((field) => ({ field, label: field }))
    tables.push({ key, title: key, columns: resolvedColumns, rows })
  }
  detailTables.value = tables
  activeTables.value = tables.length ? [tables[0].key] : []
}

async function loadFormDefinition(processKey?: string) {
  if (!processKey) return
  try {
    const res = await getFlowFormByProcess(processKey)
    const form = (res.data || {}) as FlowFormDef
    if (form.fieldsJson) {
      buildFormView(form.fieldsJson, form.layoutJson, variables.value)
    }
  } catch {
    // 表单定义加载失败时保留流程变量兜底展示
  }
}

/** 重提模式初始化：主表可编辑组 + 明细行副本（在 buildFormView 之后调用） */
function setupResubmit() {
  if (!resubmitMode.value) {
    resubmitGroups.value = []
    for (const key of Object.keys(resubmitPerms)) delete resubmitPerms[key]
    return
  }
  let perms: Record<string, string> = {}
  try {
    perms = JSON.parse(taskForm.value?.fieldPerms || '{}') || {}
  } catch {
    perms = {}
  }
  for (const key of Object.keys(resubmitPerms)) delete resubmitPerms[key]
  for (const field of formFields.value) {
    if (!field.field) continue
    const perm = perms[field.field]
    if (perm) resubmitPerms[field.field] = perm
    else if (!RESUBMIT_SYS_READONLY.has(field.field)) resubmitPerms[field.field] = 'edit'
    else resubmitPerms[field.field] = 'readonly'
  }
  const mainFields = formFields.value.filter(
    (field) =>
      (!field.table || field.table === 'main') && !RESUBMIT_HIDDEN.has(field.field) && resubmitPerms[field.field] !== 'hidden'
  )
  resubmitGroups.value = mainFields.length ? [{ key: 'resubmit', title: '表单信息', fields: mainFields }] : []

  // 主表值副本（detailData 之外），DynForm 就地编辑
  for (const key of Object.keys(editValues)) delete editValues[key]
  for (const [key, value] of Object.entries(variables.value)) {
    if (key === 'detailData') continue
    editValues[key] = value
  }

  // 明细行副本（有明细表字段时初始化，无数据可添加行）
  const tables: Record<string, DynField[]> = {}
  for (const field of formFields.value) {
    if (field.table && field.table !== 'main') {
      (tables[field.table] ||= []).push(field)
    }
  }
  const detailData = (variables.value.detailData || {}) as Record<string, Record<string, any>[]>
  const rows: Record<string, Record<string, any>[]> = {}
  for (const table of Object.keys(tables)) {
    const existing = Array.isArray(detailData[table])
      ? detailData[table].filter((row) => row && typeof row === 'object')
      : []
    rows[table] = existing.map((row) => ({ ...row }))
  }
  resubmitDetailRows.value = rows
}

function addResubmitRow(table: string) {
  const columns = detailTables.value.find((item) => item.key === table)?.columns || []
  const row: Record<string, any> = {}
  for (const column of columns) row[column.field] = undefined
  resubmitDetailRows.value[table] = [...(resubmitDetailRows.value[table] || []), row]
}

function removeResubmitRow(table: string, index: number) {
  resubmitDetailRows.value[table] = (resubmitDetailRows.value[table] || []).filter((_, i) => i !== index)
}

function lineText(value: unknown) {
  return value == null ? '' : String(value)
}

function lineDate(value: unknown) {
  return value ? String(value).replace(' ', 'T').slice(0, 16) : ''
}

function numberOrNull(raw: string) {
  if (raw === '') return undefined
  const num = parseFloat(raw)
  return Number.isFinite(num) ? num : undefined
}

/** input/textarea/change 事件统一取值 */
function eventValue(event: Event) {
  return (event.target as HTMLInputElement | HTMLTextAreaElement)?.value ?? ''
}

/** 重提提交/保存的变量：可编辑主表字段 + 明细行（与 PC doComplete 收集口径一致） */
function resubmitVariables(): Record<string, any> | undefined {
  if (!resubmitMode.value) return undefined
  const out: Record<string, any> = {}
  for (const field of formFields.value) {
    if (
      (!field.table || field.table === 'main') &&
      !RESUBMIT_SYS_READONLY.has(field.field) &&
      resubmitPerms[field.field] === 'edit'
    ) {
      out[field.field] = editValues[field.field]
    }
  }
  const detail: Record<string, Record<string, any>[]> = {}
  for (const table of detailTables.value) {
    const rows = (resubmitDetailRows.value[table.key] || []).filter((row) =>
      table.columns.some((column) => row[column.field] != null && row[column.field] !== '')
    )
    if (rows.length) detail[table.key] = rows
  }
  if (Object.keys(detail).length) out.detailData = detail
  return Object.keys(out).length ? out : undefined
}

/** 重提暂存：PUT /flowable/task/saveForm（与 PC 发起人节点「保存」同口径） */
async function saveResubmit() {
  submitting.value = true
  try {
    const variables = resubmitVariables()
    await saveFlowTaskForm(taskId.value, variables || {})
    showToast('已保存，可继续编辑后重新提交')
  } catch {
    // 请求层已统一提示
  } finally {
    submitting.value = false
  }
}

async function loadInstanceExtra(id: string) {
  const results = await Promise.allSettled([getFlowInstance(id), getFlowHistory(id)])
  if (results[0].status === 'fulfilled') {
    flowInstance.value = results[0].value.data || null
  }
  if (results[1].status === 'fulfilled') {
    historyRows.value = results[1].value.data || []
  }
}

function resetDetail() {
  taskForm.value = null
  flowInstance.value = null
  historyRows.value = []
  resubmitGroups.value = []
  for (const key of Object.keys(resubmitPerms)) delete resubmitPerms[key]
  for (const key of Object.keys(editValues)) delete editValues[key]
  resubmitDetailRows.value = {}
  variables.value = {}
  formFields.value = []
  formGroups.value = []
  detailTables.value = []
  returnNodes.value = []
  nextNodes.value = []
  nextPicked.value = {}
  activeGroups.value = []
  activeTables.value = []
}

async function load() {
  loading.value = true
  failed.value = false
  errorText.value = ''
  resetDetail()

  try {
    if (isTask.value) {
      const formRes = await getFlowTaskForm(taskId.value)
      taskForm.value = formRes.data || {}
      variables.value = taskForm.value.variables || {}
      loadOpinionPresets()

      if (!instanceId.value) {
        instanceId.value = await resolveInstanceId()
      }
      if (instanceId.value) {
        await loadInstanceExtra(instanceId.value)
      }

      buildFormView(taskForm.value.fieldsJson, taskForm.value.layoutJson, variables.value)
      const loadedInstance: FlowInstanceRow | null = flowInstance.value
      if (!formFields.value.length && loadedInstance?.processDefinitionKey) {
        await loadFormDefinition(loadedInstance.processDefinitionKey)
      }
      setupResubmit()

      try {
        const returnRes = await getFlowReturnNodes(taskId.value)
        returnNodes.value = returnRes.data || []
      } catch {
        returnNodes.value = []
      }
    } else {
      const instanceRes = await getFlowInstance(instanceId.value)
      flowInstance.value = instanceRes.data || null
      variables.value = flowInstance.value?.variables || {}

      const results = await Promise.allSettled([
        flowInstance.value?.processDefinitionKey
          ? getFlowFormByProcess(flowInstance.value.processDefinitionKey)
          : Promise.reject(new Error('missing process key')),
        getFlowHistory(instanceId.value)
      ])
      if (results[0].status === 'fulfilled') {
        const form = (results[0].value.data || {}) as FlowFormDef
        buildFormView(form.fieldsJson, form.layoutJson, variables.value)
      } else {
        buildFormView('', '', variables.value)
      }
      if (results[1].status === 'fulfilled') {
        historyRows.value = results[1].value.data || []
      }
    }
  } catch (err) {
    failed.value = true
    errorText.value = describeRequestError(err, '流程详情加载失败，请稍后重试').text
  } finally {
    loading.value = false
  }
}

function defaultOpinionFor(key: 'submit' | 'reject') {
  const detail = (taskForm.value?.opMenuDetails || []).find((item) => item.key === key)
  return (detail?.defaultOpinion || '').trim()
}

/** 按钮自定义名称：设计器节点操作菜单配置的名称优先，未配置用默认文案（与 PC 按钮明细同口径） */
function actionLabel(key: string, fallback: string) {
  const detail = (taskForm.value?.opMenuDetails || []).find((item) => item.key === key)
  return (detail?.name || '').trim() || fallback
}

function openApprove(mode: ApproveMode) {
  approveMode.value = mode
  opinion.value =
    defaultOpinionFor(mode === 'approved' ? 'submit' : 'reject') ||
    (mode === 'approved' ? taskForm.value?.signOpinionDefault || '' : '')
  returnNodeId.value = returnNodes.value.length
    ? returnNodes.value[returnNodes.value.length - 1].id
    : ''
  nextPicked.value = {}
  approveOpen.value = true
  if (mode === 'approved') loadNextNodes()
}

async function loadNextNodes() {
  if (!taskId.value) return
  nextLoading.value = true
  try {
    const res = await getFlowNextNodes(taskId.value)
    nextNodes.value = res.data?.nodes || []
  } catch {
    nextNodes.value = []
  } finally {
    nextLoading.value = false
  }
}

async function submitApproval() {
  if (submitting.value) return
  const text = opinion.value.trim()
  if (opinionRequired.value && !text) {
    showToast('请填写审批意见')
    return
  }
  if (approveMode.value === 'rejected' && !returnNodeId.value) {
    showToast('请选择退回环节')
    return
  }
  if (approveMode.value === 'approved') {
    const missing = pickNodes.value.find((node) => !nextPicked.value[node.id])
    if (missing) {
      showToast(`请选择「${missing.name}」办理人`)
      return
    }
  }

  const vars: Record<string, any> = {}
  if (approveMode.value === 'approved') {
    for (const node of pickNodes.value) {
      const picked = nextPicked.value[node.id]
      if (picked) vars[`nextAssignee_${node.id}`] = [picked.id]
    }
    // 重提模式：合并可编辑表单字段与明细行（与 PC 发起人节点提交同口径）
    const edited = resubmitVariables()
    if (edited) Object.assign(vars, edited)
  }

  submitting.value = true
  try {
    const res = await completeFlowTask({
      taskId: taskId.value,
      comment: text,
      outcome: approveMode.value,
      targetActivityId: approveMode.value === 'rejected' ? returnNodeId.value : undefined,
      variables: Object.keys(vars).length ? vars : undefined
    })
    approveOpen.value = false
    showToast(res.msg || (approveMode.value === 'approved' ? '已提交' : '已退回'))
    router.replace('/flow/todo')
  } catch {
    // 请求层已统一提示
  } finally {
    submitting.value = false
  }
}

function openUserPicker(mode: 'transfer' | 'addSign' | 'cc') {
  pickerMode.value = mode
  pickerTitle.value =
    mode === 'transfer'
      ? '转办：选择接收人'
      : mode === 'addSign'
        ? '加签：选择加签人'
        : '抄送：选择接收人'
  pickerTarget.value = null
  pickerBaseOptions.value = []
  pickerOptions.value = []
  pickerLoading.value = true
  pickerOpen.value = true
  listFlowUsers('')
    .then((res) => {
      pickerBaseOptions.value = (res.data || []).map((user) => ({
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

function openNextPicker(node: FlowNextNode) {
  pickerMode.value = 'next'
  pickerTarget.value = node
  pickerTitle.value = `选择「${node.name}」办理人`
  pickerBaseOptions.value = (node.people || []).map((person) => ({
    id: person.userId,
    title: person.userName || person.loginName || String(person.userId),
    subtitle: person.deptName || '',
    extra: person.loginName || ''
  }))
  pickerOptions.value = pickerBaseOptions.value
  pickerLoading.value = false
  pickerOpen.value = true
}

function filterPicker(keyword: string) {
  const text = keyword.trim().toLowerCase()
  if (!text) {
    pickerOptions.value = pickerBaseOptions.value
    return
  }
  pickerOptions.value = pickerBaseOptions.value.filter((option) => {
    const haystack = `${option.title} ${option.subtitle || ''} ${option.extra || ''}`.toLowerCase()
    return haystack.includes(text)
  })
}

async function onPickerSelect(option: PickerOption) {
  pickerOpen.value = false
  if (pickerMode.value === 'next') {
    if (pickerTarget.value) {
      nextPicked.value = { ...nextPicked.value, [pickerTarget.value.id]: option }
    }
    return
  }

  const mode = pickerMode.value
  const name = option.title
  if (mode === 'cc') {
    try {
      await showConfirmDialog({
        title: '确认抄送',
        message: `确认将该流程抄送给「${name}」？被抄送人可在「待办流程-待阅」中查看。`
      })
    } catch {
      return
    }
    try {
      await sendFlowTaskCc({
        taskId: taskId.value,
        userIds: [option.id],
        comment: '办理页手动抄送'
      })
      showToast(`已抄送给 ${name}`)
    } catch {
      // 请求层已统一提示
    }
    return
  }

  try {
    await showConfirmDialog({
      title: mode === 'transfer' ? '确认转办' : '确认加签',
      message:
        mode === 'transfer'
          ? `确认把该流程转办给「${name}」？转办后由对方办理。`
          : `确认加签给「${name}」？其办理完成后流程回到您这里。`
    })
  } catch {
    return
  }

  try {
    if (mode === 'transfer') {
      await transferFlowTask(taskId.value, option.id, '')
      showToast(`已转办给 ${name}`)
    } else {
      await addSignFlowTask(taskId.value, option.id, `加签给${name}`)
      showToast('已加签')
    }
    router.replace('/flow/todo')
  } catch {
    // 请求层已统一提示
  }
}

watch(
  () => route.fullPath,
  () => {
    instanceId.value = String(route.params.instanceId || route.query.instanceId || '')
    load()
  }
)

onMounted(load)
</script>

<style scoped lang="scss">
.flow-detail.has-action {
  padding-bottom: calc(var(--edop-safe-area-bottom) + 96px);
}

.flow-tip {
  display: flex;
  align-items: flex-start;
  gap: 6px;
  margin: 0;
  padding: 10px var(--edop-space-12);
  font-size: 11px;
  line-height: 1.5;
  color: var(--edop-text-2);
  background: rgba(110, 159, 232, 0.08);
  border: 1px solid rgba(110, 159, 232, 0.14);
  border-radius: var(--edop-radius-8);
}

.flow-card {
  padding: var(--edop-card-pad);
}

.card-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-bottom: var(--edop-space-8);
}

.card-title {
  margin: 0;
  font-size: var(--edop-font-size-14);
  font-weight: 600;
  color: var(--edop-text-on-dark);
}

.card-hint {
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

.card-empty {
  margin: 10px 0 2px;
  font-size: var(--edop-font-size-12);
  color: var(--edop-text-on-dark-3);
  text-align: center;
}

.flow-collapse {
  margin: 0 calc(var(--edop-space-16) * -1) calc(var(--edop-space-8) * -1);
}

.flow-collapse :deep(.van-cell) {
  color: var(--edop-text-on-dark);
  background: transparent;
}

.flow-collapse :deep(.van-cell::after) {
  border-color: var(--edop-dark-border-weak);
}

.flow-collapse :deep(.van-collapse-item__title) {
  font-size: var(--edop-font-size-13);
  font-weight: 500;
}

.flow-collapse :deep(.van-cell__value) {
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

.flow-collapse :deep(.van-collapse-item__content) {
  color: var(--edop-text-on-dark-2);
  background: transparent;
}

.kv-list {
  display: flex;
  flex-direction: column;
}

.kv-row {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: var(--edop-space-12);
  padding: 9px 0;
  border-bottom: 1px solid var(--edop-dark-border-weak);
}

.kv-row:last-child {
  border-bottom: none;
}

.kv-label {
  flex: none;
  width: 92px;
  font-size: 11px;
  line-height: 1.6;
  color: var(--edop-text-on-dark-4);
}

.kv-value {
  flex: 1;
  min-width: 0;
  font-size: var(--edop-font-size-12);
  line-height: 1.6;
  color: var(--edop-text-on-dark);
  text-align: right;
  overflow-wrap: anywhere;
  white-space: pre-wrap;
}

.kv-row.block {
  flex-direction: column;
  gap: 4px;
}

.kv-row.block .kv-label {
  width: auto;
}

.kv-row.block .kv-value {
  text-align: left;
}

.detail-rows {
  display: flex;
  flex-direction: column;
  gap: var(--edop-space-12);
}

.detail-row {
  padding: 10px var(--edop-space-12);
  background: rgba(255, 255, 255, 0.035);
  border: 1px solid var(--edop-dark-border-weak);
  border-radius: var(--edop-radius-8);
}

.detail-row-title {
  margin: 0 0 2px;
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

.timeline {
  display: flex;
  flex-direction: column;
}

.tl-row {
  display: flex;
  gap: var(--edop-space-12);
  padding: 4px 0 14px;
}

.tl-axis {
  display: flex;
  flex: none;
  flex-direction: column;
  align-items: center;
  width: 10px;
  padding-top: 5px;
}

.tl-dot {
  flex: none;
  width: 7px;
  height: 7px;
  border-radius: 50%;
}

.tl-line {
  flex: 1;
  width: 1px;
  margin-top: 4px;
  background: var(--edop-dark-border);
}

.tl-body {
  display: flex;
  flex: 1;
  flex-direction: column;
  gap: 4px;
  min-width: 0;
  padding-bottom: 2px;
}

.tl-head {
  display: flex;
  align-items: center;
  gap: var(--edop-card-gap);
  min-width: 0;
}

.tl-name {
  flex: 1;
  min-width: 0;
  overflow: hidden;
  font-size: var(--edop-font-size-13);
  font-weight: 500;
  color: var(--edop-text-on-dark);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.tl-meta {
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

.tl-comment {
  margin-top: 4px;
  padding: 6px 8px;
  font-size: 11px;
  line-height: 1.6;
  color: var(--edop-text-on-dark-2);
  background: rgba(255, 255, 255, 0.04);
  border-radius: 6px;
  white-space: pre-wrap;
  overflow-wrap: anywhere;
}

.tl-comment.clamped {
  display: -webkit-box;
  overflow: hidden;
  -webkit-box-orient: vertical;
  -webkit-line-clamp: 3;
}

.tl-comment.is-none {
  padding: 0;
  font-size: 11px;
  color: var(--edop-text-on-dark-4);
  background: none;
}

.tl-receiver {
  margin-top: 4px;
  font-size: 11px;
  color: var(--edop-color-primary-lift);
  overflow-wrap: anywhere;
}

.tl-more {
  margin-top: 4px;
  padding: 0;
  font-size: 11px;
  color: var(--edop-color-primary-lift);
  background: none;
  border: none;
}

/* ===== 重提编辑（发起人节点） ===== */
.resubmit-table + .resubmit-table {
  margin-top: var(--edop-card-gap);
}

.table-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-bottom: var(--edop-space-8);
}

.table-name {
  font-size: var(--edop-font-size-13);
  font-weight: 500;
  color: var(--edop-text-on-dark-2);
}

.line-add {
  display: inline-flex;
  align-items: center;
  gap: 3px;
  padding: 0;
  font-family: inherit;
  font-size: var(--edop-font-size-12);
  color: var(--edop-color-primary-lift);
  background: none;
  border: none;
}

.detail-line {
  padding: 10px var(--edop-space-12);
  background: rgba(255, 255, 255, 0.035);
  border: 1px solid var(--edop-dark-border-weak);
  border-radius: var(--edop-radius-8);
}

.detail-line + .detail-line {
  margin-top: var(--edop-card-gap);
}

.detail-line-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-bottom: 4px;
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

.line-remove {
  padding: 0;
  font-family: inherit;
  font-size: 11px;
  color: var(--edop-color-danger);
  background: none;
  border: none;
}

.dyn-field {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: var(--edop-space-12);
  padding: 7px 0;
}

.dyn-field.block {
  flex-direction: column;
  align-items: stretch;
  gap: 5px;
}

.dyn-label {
  flex: none;
  width: 92px;
  font-size: 11px;
  line-height: 1.6;
  color: var(--edop-text-on-dark-4);
}

.dyn-field.block .dyn-label {
  width: auto;
}

.dyn-field input,
.dyn-field textarea {
  flex: 1;
  min-width: 0;
  padding: 7px 10px;
  font-family: inherit;
  font-size: var(--edop-font-size-13);
  color: var(--edop-text-on-dark);
  text-align: right;
  background: rgba(255, 255, 255, 0.05);
  border: 1px solid var(--edop-dark-border);
  border-radius: var(--edop-radius-8);
  outline: none;
}

.dyn-field textarea {
  width: 100%;
  font-size: var(--edop-font-size-12);
  line-height: 1.5;
  text-align: left;
  resize: none;
}

.flow-action-bar {
  position: fixed;
  right: 0;
  bottom: 0;
  left: 0;
  z-index: 30;
  display: flex;
  flex-wrap: wrap;
  justify-content: flex-end;
  gap: 8px;
  padding: 8px var(--edop-space-12) calc(var(--edop-safe-area-bottom) + 8px);
  background: rgba(15, 20, 28, 0.94);
  border-top: 1px solid var(--edop-dark-border-weak);
  -webkit-backdrop-filter: blur(18px);
  backdrop-filter: blur(18px);
}

/* 底部固定操作栏按钮样式由公共类 edop-btn--lg/-block/-ghost/-reject/-success 提供 */

/* 审批弹层 */
.approve-sheet {
  display: flex;
  flex-direction: column;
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

.sheet-titles {
  min-width: 0;
}

.sheet-title {
  margin: 0;
  font-size: var(--edop-font-size-16);
  font-weight: 600;
}

.sheet-sub {
  margin: 3px 0 0;
  overflow: hidden;
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

/* 弹层关闭按钮样式由公共类 edop-icon-btn--sm 提供 */

.sheet-body {
  flex: 1;
  padding: 6px var(--edop-space-16) 10px;
  overflow-y: auto;
}

.sheet-label {
  margin: 8px 0 8px;
  font-size: var(--edop-font-size-12);
  color: var(--edop-text-on-dark-3);
}

.sheet-label i {
  margin-left: 2px;
  font-style: normal;
  color: var(--edop-color-danger);
}

.return-chips {
  flex-wrap: wrap;
}

.sheet-body textarea {
  width: 100%;
  padding: 10px 12px;
  font-family: inherit;
  font-size: var(--edop-font-size-12);
  line-height: 1.5;
  color: var(--edop-text-on-dark);
  background: rgba(255, 255, 255, 0.05);
  border: 1px solid var(--edop-dark-border);
  border-radius: var(--edop-radius-8);
  outline: none;
  resize: none;
}

.sheet-hint {
  margin: 6px 0 0;
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

/* 意见字数统计（与 PC「x/200」同口径） */
.opinion-foot {
  display: flex;
  align-items: baseline;
  justify-content: space-between;
  gap: 8px;
}

.opinion-foot .sheet-hint {
  flex: 1;
  min-width: 0;
}

.opinion-count {
  flex: none;
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

.opinion-sub {
  margin-top: 10px;
}

.preset-chips {
  margin-top: 6px;
}

/* 流转提示条：提交/驳回后的去向说明（对齐设计稿 flow-approve-v1） */
.flow-tip-sheet {
  display: flex;
  align-items: flex-start;
  gap: 6px;
  margin: 10px 0 0;
  padding: 9px var(--edop-space-12);
  font-size: 11px;
  line-height: 1.5;
  color: var(--edop-text-2);
  background: rgba(110, 159, 232, 0.08);
  border: 1px solid rgba(110, 159, 232, 0.14);
  border-radius: var(--edop-radius-8);
}

.flow-tip-sheet :deep(.van-icon) {
  flex: none;
  color: var(--edop-color-primary-lift);
}

.next-row {
  display: flex;
  align-items: center;
  justify-content: space-between;
  width: 100%;
  padding: 11px var(--edop-space-12);
  font-family: inherit;
  font-size: var(--edop-font-size-12);
  color: var(--edop-text-on-dark);
  background: rgba(255, 255, 255, 0.04);
  border: 1px solid var(--edop-dark-border-weak);
  border-radius: var(--edop-radius-8);
}

.next-row + .next-row {
  margin-top: 8px;
}

.next-value {
  display: inline-flex;
  align-items: center;
  gap: 4px;
  color: var(--edop-text-on-dark-3);
}

.sheet-foot {
  display: flex;
  flex: none;
  justify-content: center;
  gap: var(--edop-space-12);
  padding: 10px var(--edop-space-16) calc(var(--edop-safe-area-bottom) + 10px);
  border-top: 1px solid var(--edop-dark-border-weak);
}

/* 弹层按钮由公共类 edop-btn--md/-ghost/-success/-reject 提供，成组居中 */

.sheet-btn:disabled {
  opacity: 0.6;
}
/* ========== 设计基线 V1 对齐（design-preview/flow-detail-v1.html） ========== */

/* 概览卡：左侧主色渐变竖条 + 当前节点条（对齐 .ov/.ov-cur） */
.ov-card {
  position: relative;
  padding: 10px var(--edop-card-pad) 0;
  overflow: hidden;
}

.ov-card::before {
  content: '';
  position: absolute;
  top: 0;
  bottom: 0;
  left: 0;
  width: 3px;
  background: linear-gradient(180deg, var(--edop-color-primary), rgba(110, 159, 232, 0.1));
}

.ov-top {
  display: flex;
  align-items: flex-start;
  gap: 5px;
}

.ov-title {
  flex: 1;
  min-width: 0;
  margin: 0;
  font-size: var(--edop-font-lg);
  font-weight: 600;
  line-height: 1.34;
  letter-spacing: 0.1px;
  color: var(--edop-text-1);
}

.ov-meta {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 4px;
  margin: 5px 0 0;
  font-size: var(--edop-font-sm);
  line-height: 1.45;
  color: var(--edop-text-3);
}

.ov-mono {
  font-family: ui-monospace, SFMono-Regular, Menlo, Consolas, monospace;
  font-weight: 500;
  color: var(--edop-text-2);
  letter-spacing: 0.2px;
}

.ov-cur {
  display: flex;
  align-items: center;
  gap: 6px;
  margin: 8px calc(var(--edop-card-pad) * -1) 0;
  padding: 8px var(--edop-card-pad);
  border-top: 1px solid rgba(255, 255, 255, 0.1);
  background: rgba(110, 159, 232, 0.05);
}

.ov-cur-label {
  flex: none;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
}

.ov-cur-value {
  flex: 1;
  min-width: 0;
  font-size: 13px;
  font-weight: 500;
  color: var(--edop-text-1);
}

.ov-cur-flag {
  display: inline-flex;
  align-items: center;
  gap: 3px;
  flex: none;
  font-size: var(--edop-font-sm);
  color: var(--edop-color-primary-lift);
}

.ov-pulse {
  width: 5px;
  height: 5px;
  border-radius: 50%;
  background: var(--edop-color-primary);
  box-shadow: 0 0 0 0 rgba(110, 159, 232, 0.385);
  animation: ov-pulse 2s infinite;
}

@keyframes ov-pulse {
  0% {
    box-shadow: 0 0 0 0 rgba(110, 159, 232, 0.35);
  }

  70% {
    box-shadow: 0 0 0 5px rgba(110, 159, 232, 0);
  }

  100% {
    box-shadow: 0 0 0 0 rgba(110, 159, 232, 0);
  }
}

.flow-detail .edop-panel {
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-card);
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);
  overflow: hidden;
}

/* 卡片头：g-bar + 分隔线面板头 */
.card-head {
  gap: var(--edop-card-gap);
  padding: var(--edop-card-pad);
  border-bottom: 1px solid rgba(255, 255, 255, 0.1);
}

.card-title {
  display: inline-flex;
  align-items: center;
  gap: var(--edop-card-gap);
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

.card-hint {
  margin-left: auto;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
}

/* 键值行：13px 值 / 12px 标签 */
.kv-row {
  gap: 10px;
  padding: 9px 0;
  min-height: 38px;
}

.kv-label {
  max-width: 104px;
  font-size: var(--edop-font-sm);
  line-height: 1.55;
}

.kv-value {
  font-size: 13px;
  line-height: 1.55;
  color: rgba(255, 255, 255, 0.92);
}

.kv-row.block .kv-value {
  padding: 7px var(--edop-space-8);
  font-size: var(--edop-font-sm);
  line-height: 1.6;
  color: var(--edop-text-2);
  background: rgba(255, 255, 255, 0.04);
  border: 1px solid rgba(255, 255, 255, 0.05);
  border-radius: var(--edop-radius-8);
}

/* 标签：18 高 / 5px 圆角 */
.wms-tag {
  height: 18px;
  padding: 0 5px;
  font-size: 10.5px;
  font-weight: 400;
  line-height: 18px;
  border-radius: 5px;
  letter-spacing: 0.2px;
}

/* 明细行：dg-row 形态 */
.detail-row {
  padding: 7px var(--edop-space-8);
  border-radius: 10px;
}

/* 审批记录：意见引用块 + 节点时间轴 */
.tl-comment {
  margin-top: 5px;
  padding: 6px var(--edop-space-8);
  font-size: var(--edop-font-sm);
  line-height: 1.6;
  color: var(--edop-text-2);
  background: rgba(255, 255, 255, 0.04);
  border-left: 2px solid rgba(255, 255, 255, 0.14);
  border-radius: var(--edop-radius-8);
}

.tl-comment.is-none {
  font-style: normal;
  color: var(--edop-text-3);
  background: none;
  border-left-color: rgba(255, 255, 255, 0.08);
}

/* 底栏：渐变遮罩背景 */
.flow-action-bar {
  background: linear-gradient(180deg, rgba(15, 20, 28, 0.86), rgba(15, 20, 28, 0.97));
  border-top: 1px solid var(--edop-dark-border);
  backdrop-filter: blur(14px);
}
</style>
