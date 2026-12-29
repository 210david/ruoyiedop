<template>
  <div class="wms-page edop-dark-page launch-create">
    <PageHeader :title="draftId ? '继续填写草稿' : '发起申请'" :subtitle="processName || '流程申请'" fallback="/flow/launch" />

    <div class="wms-content">
      <AppState v-if="loading" type="loading" text="加载流程表单" />
      <AppState v-else-if="failed" type="error" :text="errorText" @retry="load" />

      <template v-else>
        <section class="edop-panel hero">
          <div class="hero-top">
            <h2 class="hero-title">{{ processName || '未命名流程' }}</h2>
            <span v-if="version" class="wms-tag" :style="tagStyle({ tone: 'primary' })">v{{ version }}</span>
            <span class="wms-tag draft-tag">待提交</span>
          </div>
          <p v-if="noRulePreview" class="hero-no">
            编号 <b class="wms-mono">{{ noRulePreview }}</b>
          </p>
          <p class="hero-sub">提交后进入下一环节审批，可先保存草稿</p>
        </section>

        <section class="edop-panel form-card">
          <div class="panel-head">
            <span class="g-bar" />
            <h3 class="card-title">流程表单</h3>
            <span class="card-hint">{{ requiredTotal }} 项必填</span>
            <span v-if="needFill > 0" class="need-pill">待填 {{ needFill }} 项</span>
          </div>
          <div class="form-progress">
            <i :style="{ width: `${formProgress}%` }" />
          </div>
          <DynForm v-if="mainGroups.length" :groups="mainGroups" :values="values" :perms="permMap" />
          <p v-else class="card-empty">该流程未绑定表单</p>
        </section>

        <section v-for="table in detailTables" :key="table.key" class="edop-panel form-card">
          <div class="card-head">
            <h3 class="card-title">{{ table.key }}</h3>
            <button type="button" class="line-add" @click="addDetailRow(table.key)">
              <van-icon name="plus" size="12" />
              添加一行
            </button>
          </div>

          <p v-if="!detailRows[table.key]?.length" class="card-empty">
            暂无明细行，点击「添加一行」录入（移动端空表允许提交）
          </p>

          <div v-for="(row, rowIndex) in detailRows[table.key]" :key="rowIndex" class="detail-line">
            <div class="detail-line-head">
              <span>第 {{ rowIndex + 1 }} 行</span>
              <button type="button" class="line-remove" @click="removeDetailRow(table.key, rowIndex)">删除</button>
            </div>
            <div v-for="field in table.fields" :key="field.field" class="dyn-field" :class="{ block: field.form === 'textarea' }">
              <span class="dyn-label">
                {{ field.label || field.field }}
                <i v-if="field.required">*</i>
              </span>
              <textarea
                v-if="field.form === 'textarea'"
                :value="lineText(row[field.field])"
                rows="2"
                @input="row[field.field] = eventValue($event)"
              />
              <input
                v-else-if="field.form === 'number' || field.dtype === 'int' || field.dtype === 'float'"
                class="wms-mono"
                type="number"
                :step="field.dtype === 'int' ? '1' : '0.01'"
                :value="lineText(row[field.field])"
                @change="row[field.field] = numberOrNull(eventValue($event))"
              />
              <input
                v-else-if="field.form === 'date' || field.form === 'datetime'"
                :type="field.form === 'datetime' ? 'datetime-local' : 'date'"
                :value="lineDate(row[field.field])"
                @change="row[field.field] = eventValue($event)"
              />
              <input
                v-else
                :value="lineText(row[field.field])"
                :placeholder="`请输入${field.label || field.field}`"
                @input="row[field.field] = eventValue($event)"
              />
            </div>
          </div>
        </section>

      </template>
    </div>

    <!-- 底栏与办理页同一套规则：次要按钮（保存草稿）小尺寸在左，主按钮（提交申请）小尺寸靠右 -->
    <div v-if="!loading && !failed" class="submit-bar">
      <button type="button" class="edop-btn edop-btn--sm edop-btn--ghost" :disabled="submitting" @click="saveDraft">
        保存草稿
      </button>
      <button
        type="button"
        class="edop-btn edop-btn--sm edop-btn--success"
        :disabled="submitting"
        @click="openSubmit"
      >
        {{ submitting ? '提交中...' : '提交申请' }}
      </button>
    </div>

    <!-- 提交确认：下一环节办理人 -->
    <van-popup v-model:show="submitOpen" position="bottom" round class="wms-sheet-popup" :style="{ maxHeight: '80vh' }">
      <div class="approve-sheet">
        <div class="sheet-head">
          <div class="sheet-titles">
            <h3 class="sheet-title">提交申请</h3>
            <p class="sheet-sub">{{ processName }}</p>
          </div>
          <button type="button" class="sheet-close" @click="submitOpen = false">
            <van-icon name="cross" size="16" />
          </button>
        </div>
        <div class="sheet-body">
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
          <p v-else class="sheet-hint">下一环节办理人由流程配置自动确定</p>
        </div>
        <div class="sheet-foot">
          <button type="button" class="sheet-btn edop-btn edop-btn--md edop-btn--ghost" @click="submitOpen = false">取消</button>
          <button
            type="button"
            class="sheet-btn edop-btn edop-btn--md edop-btn--success"
            :disabled="submitting"
            @click="doLaunch"
          >
            {{ submitting ? '提交中...' : '确认提交' }}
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
      search-placeholder="搜索办理人"
      empty-text="暂无可选办理人"
      @search="filterPicker"
      @select="onPickerSelect"
    />
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, reactive, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { showToast } from 'vant'
import PageHeader from '@/components/base/PageHeader.vue'
import AppState from '@/components/base/AppState.vue'
import OptionSheet from '@/views/wms/components/OptionSheet.vue'
import DynForm, { type DynField, type DynGroup } from '../components/DynForm.vue'
import {
  delFlowDraft,
  getFlowDraft,
  getFlowFormByProcess,
  getNextNodesByKey,
  launchFlow,
  previewProcessNo,
  saveFlowDraft,
  type FlowNextNode
} from '@/api/flow'
import { describeRequestError } from '@/utils/request'
import { tonePalette } from '@/utils/tone'
import type { Tone } from '@/mock/workbench'
import { parseJson } from '../dict'
import useUserStore from '@/store/modules/user'

/** 流程系统字段：发起页处理口径（title 可编辑，processNo 只读，其余隐藏） */
const SYS_HIDDEN = new Set(['signOpinion', 'printCount', 'procStatus', 'detailData'])

interface PickerOption {
  id: number | string
  title: string
  subtitle?: string
  extra?: string
}

interface DetailTable {
  key: string
  fields: DynField[]
}

const route = useRoute()
const router = useRouter()
const userStore = useUserStore()

const loading = ref(true)
const failed = ref(false)
const errorText = ref('流程表单加载失败，请稍后重试')

const processKey = computed(() => String(route.query.key || ''))
const processName = computed(() => String(route.query.name || ''))
const version = computed(() => String(route.query.version || ''))
const draftId = ref<string>(String(route.query.draftId || ''))
const formId = ref<number | null>(null)

const fields = ref<DynField[]>([])
const mainGroups = ref<DynGroup[]>([])

/* 表单完成度（对齐 flow-launch-form-v1：必填项数 / 待填数 / 进度条） */
const requiredFields = computed(() =>
  mainGroups.value
    .flatMap((group) => group.fields)
    .filter((field) => field.required && permMap[field.field] === 'edit')
)

const requiredTotal = computed(() => requiredFields.value.length)

const filledRequired = computed(
  () => requiredFields.value.filter((field) => !isBlank(values[field.field])).length
)

const needFill = computed(() => Math.max(0, requiredTotal.value - filledRequired.value))

const formProgress = computed(() => {
  if (!requiredTotal.value) return 100
  return Math.round((filledRequired.value / requiredTotal.value) * 100)
})
const detailTables = ref<DetailTable[]>([])
const detailRows = ref<Record<string, Record<string, any>[]>>({})

const values = reactive<Record<string, any>>({})
const permMap = reactive<Record<string, string>>({})

const noRulePreview = ref('')

const submitting = ref(false)
const submitOpen = ref(false)

const nextNodes = ref<FlowNextNode[]>([])
const nextPicked = ref<Record<string, PickerOption>>({})

const pickerOpen = ref(false)
const pickerTarget = ref<FlowNextNode | null>(null)
const pickerTitle = ref('')
const pickerLoading = ref(false)
const pickerOptions = ref<PickerOption[]>([])
const pickerBaseOptions = ref<PickerOption[]>([])

function tagStyle(meta: { tone: Tone }) {
  return { color: tonePalette[meta.tone].color, background: tonePalette[meta.tone].bg }
}

const pickNodes = computed(() =>
  nextNodes.value.filter((node) => node.needPick && (node.people || []).some((person) => person.userId))
)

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

/** 系统字段处理：title/urgency 保留可编辑，processNo 只读，其余隐藏；check 可勾选（移动端已适配） */
function visibleMainFields(list: DynField[]) {
  return list.filter((field) => !field.table || field.table === 'main').filter((field) => {
    if (SYS_HIDDEN.has(field.field)) return false
    if (field.field === 'urgency' || field.field === 'title' || field.field === 'processNo') return true
    return String(field.form || '') !== 'editor'
  })
}

/** 与 detail 页 buildFormView 同口径：sections 布局分组 + 未布局字段回退区 */
function buildGroups(list: DynField[], layoutJson?: string) {
  const fieldMap = new Map(list.map((field) => [field.field, field]))
  const layout = parseJson<{ sections?: any[] }>(layoutJson, {})
  const sections = Array.isArray(layout.sections) ? layout.sections : []
  const groups: DynGroup[] = []
  const used = new Set<string>()

  sections.forEach((section, index) => {
    const list: DynField[] = []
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
    if (list.length) groups.push({ key: `section-${index}`, title: section?.title || '表单信息', fields: list })
  })

  const rest = list.filter((field) => !used.has(field.field))
  if (rest.length) {
    groups.push({ key: 'rest', title: sections.length ? '其他信息' : '表单信息', fields: rest })
  }
  return groups
}

function buildDetailTables(list: DynField[]) {
  const tables: DetailTable[] = []
  for (const field of list) {
    if (!field.table || field.table === 'main') continue
    let hit = tables.find((item) => item.key === field.table)
    if (!hit) {
      hit = { key: field.table, fields: [] }
      tables.push(hit)
    }
    hit.fields.push(field)
  }
  detailTables.value = tables
  const rows: Record<string, Record<string, any>[]> = {}
  for (const table of tables) rows[table.key] = detailRows.value[table.key] || []
  detailRows.value = rows
}

function addDetailRow(table: string) {
  const fieldsOf = detailTables.value.find((item) => item.key === table)?.fields || []
  const row: Record<string, any> = {}
  for (const field of fieldsOf) row[field.field] = undefined
  detailRows.value[table] = [...(detailRows.value[table] || []), row]
}

function removeDetailRow(table: string, index: number) {
  detailRows.value[table] = (detailRows.value[table] || []).filter((_, i) => i !== index)
}

/** 默认值：固定值 / 当前用户 / 当前部门（与 PC applyDefaultsAll 常用分支同口径） */
function applyDefaults(list: DynField[]) {
  for (const field of list) {
    if (values[field.field] != null && values[field.field] !== '') continue
    if (field.defaultMode === 'currentUser') {
      values[field.field] = userStore.nickName || userStore.name || ''
    } else if (field.defaultMode === 'currentDept') {
      values[field.field] = userStore.deptName || ''
    } else if (field.defaultMode === 'currentDate') {
      values[field.field] = today()
    } else if (field.defaultValue != null && field.defaultValue !== '') {
      values[field.field] = field.defaultValue
    }
  }
  // 标题默认值：流程名-申请人-日期（与 PC genDefaultTitle 同口径）
  if (list.some((field) => field.field === 'title') && !values.title) {
    values.title = [processName.value, userStore.nickName || userStore.name, today()]
      .filter(Boolean)
      .join('-')
  }
}

function today() {
  const d = new Date()
  const p = (n: number) => String(n).padStart(2, '0')
  return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())}`
}

/** 权限：发起页全部可编辑，processNo 为系统编号只读 */
function buildPerms(list: DynField[]) {
  for (const field of list) permMap[field.field] = field.field === 'processNo' ? 'readonly' : 'edit'
}

function collectDetailData() {
  const out: Record<string, Record<string, any>[]> = {}
  for (const table of detailTables.value) {
    const rows = (detailRows.value[table.key] || []).filter((row) =>
      table.fields.some((field) => row[field.field] != null && row[field.field] !== '')
    )
    if (rows.length) out[table.key] = rows
  }
  return out
}

/** 提交变量：剔除 browse 的 __id 伴生键（与 PC formVariables 同口径） */
function formVariables() {
  const names = new Set(fields.value.map((field) => field.field))
  const out: Record<string, any> = {}
  for (const [key, value] of Object.entries(values)) {
    if (key.length > 4 && key.endsWith('__id') && names.has(key.slice(0, -4))) continue
    out[key] = value
  }
  const detail = collectDetailData()
  if (Object.keys(detail).length) out.detailData = detail
  return out
}

function isBlank(value: unknown) {
  if (value === undefined || value === null) return true
  if (typeof value === 'string') return value.trim() === ''
  if (Array.isArray(value)) return value.length === 0
  return false
}

/** 主表必填校验（与 PC validateForm 同口径：required 且空值拦截） */
function validateForm() {
  for (const field of fields.value) {
    if ((!field.table || field.table === 'main') && field.required && permMap[field.field] === 'edit') {
      if (isBlank(values[field.field])) {
        const verb = field.form === 'browse' || field.form === 'select' || field.form === 'radio' ? '选择' : '填写'
        showToast(`请${verb}「${field.label || field.field}」`)
        return false
      }
    }
  }
  for (const table of detailTables.value) {
    const rows = detailRows.value[table.key] || []
    for (let i = 0; i < rows.length; i++) {
      for (const field of table.fields) {
        if (!field.required) continue
        if (isBlank(rows[i][field.field])) {
          showToast(`明细表「${table.key}」第 ${i + 1} 行请填写「${field.label || field.field}」`)
          return false
        }
      }
    }
  }
  return true
}

function openSubmit() {
  if (!validateForm()) return
  nextPicked.value = {}
  submitOpen.value = true
  loadNextNodes()
}

async function loadNextNodes() {
  nextLoadingPreview()
  try {
    const res = await getNextNodesByKey(processKey.value, formVariables())
    nextNodes.value = res.data?.nodes || []
  } catch {
    nextNodes.value = []
  }
}

function nextLoadingPreview() {
  pickerLoading.value = false
}

function openNextPicker(node: FlowNextNode) {
  pickerTarget.value = node
  pickerTitle.value = `选择「${node.name}」办理人`
  pickerBaseOptions.value = (node.people || []).map((person) => ({
    id: person.userId,
    title: person.userName || person.loginName || String(person.userId),
    subtitle: person.deptName || '',
    extra: person.loginName || ''
  }))
  pickerOptions.value = pickerBaseOptions.value
  pickerOpen.value = true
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

function onPickerSelect(option: PickerOption) {
  pickerOpen.value = false
  if (pickerTarget.value) {
    nextPicked.value = { ...nextPicked.value, [pickerTarget.value.id]: option }
  }
}

async function doLaunch() {
  for (const node of pickNodes.value) {
    if (!nextPicked.value[node.id]) {
      showToast(`请选择「${node.name}」办理人`)
      return
    }
  }
  submitting.value = true
  try {
    const variables = formVariables()
    for (const node of pickNodes.value) {
      const picked = nextPicked.value[node.id]
      if (picked) variables[`nextAssignee_${node.id}`] = [picked.id]
    }
    const res = await launchFlow({
      definitionKey: processKey.value,
      formId: formId.value,
      title: String(values.title || processName.value || '流程申请'),
      variables
    })
    // 已正式发起，草稿不再需要（失败不影响发起结果）
    if (draftId.value) {
      delFlowDraft(draftId.value).catch(() => undefined)
    }
    submitOpen.value = false
    showToast(res.msg || '已提交')
    router.replace('/flow/mine')
  } catch {
    // 请求层已统一提示
  } finally {
    submitting.value = false
  }
}

async function saveDraft() {
  submitting.value = true
  try {
    const formData = JSON.stringify({ dynData: { ...values }, detailData: collectDetailData() })
    const res = await saveFlowDraft({
      draftId: draftId.value || undefined,
      processKey: processKey.value,
      processName: processName.value,
      formId: formId.value,
      title: String(values.title || processName.value || '流程申请'),
      formData
    })
    const newId = res.draftId || res.data?.draftId
    if (newId) {
      draftId.value = String(newId)
      if (String(route.query.draftId || '') !== draftId.value) {
        router.replace({ path: route.path, query: { ...route.query, draftId: draftId.value } })
      }
    }
    showToast('已保存草稿，可在「待办流程-草稿」继续填写')
  } catch {
    // 请求层已统一提示
  } finally {
    submitting.value = false
  }
}

/** 草稿续填：回填主表与明细行（与 PC restoreDraft 同口径） */
async function restoreDraft(id: string) {
  try {
    const res = await getFlowDraft(id)
    const data = res.data
    if (!data?.draftId) return
    let payload: { dynData?: Record<string, any>; detailData?: Record<string, any[]> } = {}
    try {
      payload = JSON.parse(data.formData || '{}') || {}
    } catch {
      payload = {}
    }
    if (payload.dynData) Object.assign(values, payload.dynData)
    const detailData = payload.detailData || {}
    for (const [table, rows] of Object.entries(detailData)) {
      if (Array.isArray(rows) && rows.length) {
        detailRows.value[table] = rows.filter((row) => row && typeof row === 'object')
      }
    }
    showToast('已载入草稿，可继续填写后提交')
  } catch {
    // 草稿不存在或无权访问：按新建处理
  }
}

/** 编号规则预览：启用时回填默认号 */
async function loadNoRule() {
  try {
    const res = await previewProcessNo(processKey.value, { ...values })
    const data = res.data || {}
    noRulePreview.value = data.preview || ''
    if (data.enabled && !values.processNo) {
      values.processNo = data.preview || ''
    }
  } catch {
    noRulePreview.value = ''
  }
}

/** 确保用户信息已加载（默认值依赖昵称/部门；AppLayout 拉取是异步的，可能有竞态） */
async function ensureUserInfo() {
  if (!userStore.nickName) {
    await userStore.fetchInfo().catch(() => undefined)
  }
}

async function load() {
  loading.value = true
  failed.value = false
  errorText.value = ''
  // 重置上一份表单的值与明细行（组件随 query 复用切换流程时避免串数据）
  for (const key of Object.keys(values)) delete values[key]
  detailRows.value = {}
  try {
    if (!processKey.value) {
      throw new Error('缺少流程标识，请从「发起申请」列表选择流程')
    }
    await ensureUserInfo()
    const formRes = await getFlowFormByProcess(processKey.value)
    const form = formRes.data || ({} as { formId?: number; fieldsJson?: string; layoutJson?: string })
    formId.value = form.formId ?? null

    const parsed = parseJson<DynField[]>(form.fieldsJson, [])
    fields.value = parsed
    const main = visibleMainFields(parsed)
    mainGroups.value = buildGroups(main, form.layoutJson)
    buildDetailTables(parsed)
    buildPerms(main)
    applyDefaults(parsed)
    await loadNoRule()
    if (draftId.value) {
      await restoreDraft(draftId.value)
    }
  } catch (err) {
    failed.value = true
    errorText.value = describeRequestError(err, '流程表单加载失败，请稍后重试').text
  } finally {
    loading.value = false
  }
}

onMounted(load)

// 同一组件在不同流程模板间复用（仅 query 变化）：key 变了必须重载表单，否则串数据
watch(
  () => route.query.key,
  (next, prev) => {
    if (next && next !== prev) void load()
  }
)
</script>

<style scoped lang="scss">
.launch-create {
  padding-bottom: calc(var(--edop-safe-area-bottom) + 76px);
}

.hero {
  padding: var(--edop-card-pad);
}

.hero-head,
.hero-top {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 6px;
}

.hero-top {
  justify-content: flex-start;
  flex-wrap: wrap;
}

.hero-top .wms-tag {
  flex: none;
  height: 18px;
  padding: 0 6px;
  font-size: 10px;
  line-height: 18px;
  border-radius: 5px;
}

.draft-tag {
  color: var(--edop-text-3);
  background: rgba(255, 255, 255, 0.06);
}

.hero-no {
  margin: 6px 0 0;
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
}

.hero-no b {
  font-weight: 500;
  color: var(--edop-text-on-dark);
}

.panel-head {
  display: flex;
  align-items: center;
  gap: 6px;
}

.g-bar {
  flex: none;
  width: 3px;
  height: 11px;
  background: var(--edop-color-primary);
  border-radius: 2px;
}

.panel-head .card-title {
  font-size: var(--edop-font-size-13);
}

.panel-head .card-hint {
  margin-left: auto;
}

.need-pill {
  flex: none;
  padding: 1px 6px;
  font-size: 10px;
  color: #e4b174;
  background: rgba(221, 166, 92, 0.14);
  border-radius: 5px;
}

.form-progress {
  height: 3px;
  margin: 7px 0 4px;
  overflow: hidden;
  background: rgba(255, 255, 255, 0.07);
  border-radius: 2px;
}

.form-progress i {
  display: block;
  height: 100%;
  background: linear-gradient(90deg, var(--edop-color-primary), var(--edop-color-primary-lift));
  border-radius: 2px;
  transition: width 0.2s ease;
}

.hero-title {
  flex: 1;
  min-width: 0;
  margin: 0;
  font-size: var(--edop-font-size-16);
  font-weight: 600;
  color: var(--edop-text-on-dark);
  overflow-wrap: anywhere;
}

.hero-sub {
  margin: 6px 0 0;
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
}

.form-card {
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

.pc-hint {
  margin: 0 0 4px;
  font-size: 11px;
  color: var(--edop-text-on-dark-4);
  text-align: center;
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

.dyn-label i {
  margin-left: 2px;
  font-style: normal;
  color: var(--edop-color-danger);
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

.submit-bar {
  position: fixed;
  right: 0;
  bottom: 0;
  left: 0;
  z-index: 30;
  display: flex;
  justify-content: flex-end;
  gap: 8px;
  padding: 8px var(--edop-space-12) calc(var(--edop-safe-area-bottom) + 8px);
  background: rgba(15, 20, 28, 0.94);
  border-top: 1px solid var(--edop-dark-border-weak);
  backdrop-filter: blur(18px);
}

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
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
}

.sheet-close {
  padding: 4px;
  color: var(--edop-text-on-dark-3);
  background: none;
  border: none;
}

.sheet-body {
  flex: 1;
  padding: 6px var(--edop-space-16) 10px;
  overflow-y: auto;
}

.sheet-label {
  margin: 8px 0;
  font-size: var(--edop-font-size-12);
  color: var(--edop-text-on-dark-3);
}

.sheet-label i {
  margin-left: 2px;
  font-style: normal;
  color: var(--edop-color-danger);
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

.sheet-hint {
  margin: 6px 0 0;
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

.sheet-foot {
  display: flex;
  flex: none;
  justify-content: center;
  gap: var(--edop-space-12);
  padding: 10px var(--edop-space-16) calc(var(--edop-safe-area-bottom) + 10px);
  border-top: 1px solid var(--edop-dark-border-weak);
}

.sheet-btn:disabled {
  opacity: 0.6;
}

/* ========== 设计基线 V1 对齐（design-preview/flow-launch-form-v1.html） ========== */
.launch-create .edop-panel {
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-card);
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);
  overflow: hidden;
}

.hero-head {
  gap: var(--edop-card-gap);
}

.hero-title {
  font-size: var(--edop-font-md);
  line-height: 1.3;
}

.hero-sub {
  margin-top: 5px;
  padding-top: 5px;
  font-size: var(--edop-font-xs);
  border-top: 1px solid rgba(255, 255, 255, 0.1);
}

/* 卡片头：panel-head 形态 */
.card-head {
  gap: var(--edop-card-gap);
  margin: 0 calc(var(--edop-card-pad) * -1) var(--edop-card-gap);
  padding: 7px var(--edop-card-pad);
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
  background: var(--edop-color-success);
}

.card-hint {
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
}

.line-add {
  color: var(--edop-color-primary-lift);
}

/* 明细行：设计基线 dline 摘要行形态 */
.detail-line {
  position: relative;
  padding: 7px var(--edop-card-pad);
  background: none;
  border: none;
  border-radius: 0;
}

.detail-line + .detail-line::before {
  content: '';
  position: absolute;
  top: 0;
  left: var(--edop-card-pad);
  right: var(--edop-card-pad);
  height: 1px;
  background: var(--edop-dark-border-weak);
}

.line-remove {
  font-size: var(--edop-font-xs);
}

/* 字段行：label 左固定 / 值右对齐 */
.dyn-field {
  gap: var(--edop-space-8);
  padding: 7px 0;
}

.dyn-field + .dyn-field {
  border-top: 1px solid var(--edop-dark-border-weak);
}

.dyn-label {
  width: 72px;
  font-size: 13px;
  line-height: 20px;
  color: var(--edop-text-2);
}

.dyn-field input,
.dyn-field textarea {
  padding: 0;
  font-size: var(--edop-font-base);
  text-align: right;
  background: none;
  border: none;
}

.dyn-field textarea {
  padding: 6px var(--edop-space-8);
  font-size: 13px;
  line-height: 1.5;
  text-align: left;
  background: rgba(255, 255, 255, 0.035);
  border: 1px solid rgba(255, 255, 255, 0.07);
  border-radius: 10px;
}

/* 底栏：左说明右按钮（保持现有按钮次序，布局对齐设计） */
.submit-bar {
  justify-content: space-between;
}
</style>
