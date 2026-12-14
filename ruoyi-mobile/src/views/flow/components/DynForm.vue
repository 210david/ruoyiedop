<template>
  <van-collapse
    v-if="groups.length"
    v-model="activeGroups"
    class="flow-collapse"
    :class="{ flat }"
  >
    <van-collapse-item
      v-for="group in groups"
      :key="group.key"
      :name="group.key"
      :title="flat ? '' : group.title"
      :value="flat ? '' : `${group.fields.length} 项`"
    >
      <div class="dyn-list">
        <template v-for="field in group.fields" :key="field.field">
          <!-- 只读回显 -->
          <div v-if="permOf(field) !== 'edit'" class="kv-row" :class="{ block: isBlockField(field) }">
            <span class="kv-label">{{ field.label || field.field }}</span>
            <span class="kv-value">{{ displayValue(field) }}</span>
          </div>

          <!-- browse 选择型：打开数据面板选择（与 PC 同接口同存储口径：值=名称、__id=ID） -->
          <div v-else-if="field.form === 'browse'" class="dyn-field">
            <button type="button" class="browse-row" @click="openBrowse(field)">
              <span class="dyn-label">
                {{ field.label || field.field }}
                <i v-if="field.required">*</i>
              </span>
              <span class="browse-value" :class="{ placeholder: !displayValue(field) }">
                {{ displayValue(field) || browsePlaceholder(field) }}
              </span>
              <van-icon
                v-if="values[field.field]"
                name="cross"
                size="14"
                class="browse-clear"
                @click.stop="clearBrowse(field)"
              />
              <van-icon v-else name="arrow" size="12" class="browse-arrow" />
            </button>
          </div>

          <!-- attach 附件型：拍照/文件上传，与 PC FileUpload 同存储口径（逗号分隔文件地址） -->
          <div v-else-if="field.form === 'attach'" class="dyn-field block">
            <span class="dyn-label">
              {{ field.label || field.field }}
              <i v-if="field.required">*</i>
            </span>
            <AttachUpload
              :model-value="attachValue(field)"
              :limit="field.attachLimit || 5"
              :file-type="attachFileTypes(field)"
              :image-only="String(field.attachType || '') === 'image'"
              @update:model-value="setAttach(field, $event)"
            />
          </div>

          <!-- 可编辑控件 -->
          <div v-else class="dyn-field" :class="{ block: isBlockControl(field) }">
            <span class="dyn-label">
              {{ field.label || field.field }}
              <i v-if="field.required">*</i>
            </span>

            <!-- textarea -->
            <textarea
              v-if="controlType(field) === 'textarea'"
              :value="textOf(field)"
              rows="3"
              maxlength="500"
              :placeholder="`请输入${field.label || field.field}`"
              @input="setValue(field, eventValue($event))"
            />

            <!-- 日期 / 日期时间（提交格式与 PC 一致：date=yyyy-MM-dd，datetime=yyyy-MM-dd HH:mm:ss） -->
            <input
              v-else-if="controlType(field) === 'date' || controlType(field) === 'datetime'"
              :type="controlType(field) === 'datetime' ? 'datetime-local' : 'date'"
              :value="dateOf(field)"
              @change="setDate(field, eventValue($event))"
            />

            <!-- 时间（提交 HH:mm:ss，与 PC ElTimePicker 一致） -->
            <input
              v-else-if="controlType(field) === 'time'"
              type="time"
              :value="timeOf(field)"
              @change="setTime(field, eventValue($event))"
            />

            <!-- 勾选框（check，值 '1'/'0'） -->
            <van-checkbox
              v-else-if="controlType(field) === 'check'"
              class="wms-checkbox"
              :model-value="checkOf(field)"
              @update:model-value="setValue(field, $event ? '1' : '0')"
            >
              是
            </van-checkbox>

            <!-- 开关（switch，值 '1'/'0'） -->
            <van-switch
              v-else-if="controlType(field) === 'switch'"
              size="20"
              :model-value="checkOf(field)"
              @update:model-value="setValue(field, $event ? '1' : '0')"
            />

            <!-- 评分（rate，数字 1-5） -->
            <van-rate
              v-else-if="controlType(field) === 'rate'"
              :model-value="rateOf(field)"
              @update:model-value="setValue(field, $event)"
            />

            <!-- 数字 -->
            <input
              v-else-if="controlType(field) === 'number'"
              class="wms-mono"
              type="number"
              inputmode="decimal"
              :step="field.dtype === 'int' ? '1' : '0.01'"
              :value="numberOf(field)"
              placeholder="0"
              @change="setNumber(field, eventValue($event))"
            />

            <!-- 选择型（select/radio/checkbox）：选项 ≤4 平铺轻量 chips，>4 收起为下拉避免撑高页面 -->
            <template v-else-if="isChoiceControl(field)">
              <!-- 平铺 chips（选项少） -->
              <div v-if="optionCount(field) <= CHIP_THRESHOLD" class="opt-chips">
                <button
                  v-for="opt in optionList(field)"
                  :key="String(opt.value)"
                  type="button"
                  class="wms-chip"
                  :class="{ active: isChipActive(field, opt) }"
                  @click="toggleChip(field, opt)"
                >
                  {{ opt.label }}
                </button>
              </div>

              <!-- 收起式下拉（选项多）：未展开只显示当前选中值/占位，点击弹底部选择器 -->
              <button v-else type="button" class="select-row" @click="openOptions(field)">
                <span class="select-value" :class="{ placeholder: !choiceDisplay(field) }">
                  {{ choiceDisplay(field) || '请选择' }}
                </span>
                <van-icon name="arrow" size="12" class="select-arrow" />
              </button>
            </template>

            <!-- 默认文本输入 -->
            <input
              v-else
              :value="textOf(field)"
              :placeholder="`请输入${field.label || field.field}`"
              @input="setValue(field, eventValue($event))"
            />
          </div>
        </template>
      </div>
    </van-collapse-item>
  </van-collapse>

  <p v-else class="dyn-empty">该流程未配置表单</p>

  <!-- browse 数据面板（共享单实例，随打开字段切换数据源） -->
  <DataPicker
    :visible="pickerVisible"
    :source="browseField?.browseType || 'user'"
    :multiple="!!browseField?.browseMultiple"
    :selected-ids="browseSelectedIds"
    @update:visible="pickerVisible = $event"
    @confirm="onBrowseConfirm"
  />

  <!-- 选择字段弹层（选项 >4 的 select/radio/checkbox 共享单实例） -->
  <OptionPopup
    :visible="optionPopup"
    :title="optionField ? `请选择${optionField.label || optionField.field}` : '请选择'"
    :multiple="!!optionField && controlType(optionField) === 'checkbox'"
    :options="optionField ? optionList(optionField) : []"
    :selected="optionSelected"
    @update:visible="optionPopup = $event"
    @confirm="onOptionsConfirm"
  />
</template>

<script setup lang="ts">
import { computed, ref } from 'vue'
import { formatFormValue } from '../dict'
import AttachUpload from '@/components/AttachUpload.vue'
import DataPicker, { type PickerItem } from '@/components/DataPicker.vue'
import OptionPopup from '@/components/OptionPopup.vue'

export interface DynField {
  field: string
  label?: string
  form?: string
  dtype?: string
  type?: string
  required?: boolean
  table?: string
  selectOptions?: unknown[]
  options?: unknown
  defaultMode?: string
  defaultValue?: unknown
  [key: string]: any
}

export interface DynGroup {
  key: string
  title: string
  fields: DynField[]
}

const props = withDefaults(
  defineProps<{
    groups: DynGroup[]
    values: Record<string, any>
    /** field → edit/readonly/hidden；未配置时按 readonly 处理 */
    perms?: Record<string, string>
    /** 单组直渲染：隐藏折叠头（组名由外层卡片标题承担，避免双层「表单信息」） */
    flat?: boolean
  }>(),
  { perms: () => ({}), flat: false }
)

const activeGroups = ref<string[]>([])
// 首个分组默认展开
if (props.groups.length) activeGroups.value = [props.groups[0].key]

/** 平铺全部字段（校验用） */
const allFields = computed(() => props.groups.flatMap((group) => group.fields))

defineExpose({ allFields })

function permOf(field: DynField) {
  return props.perms[field.field] || 'readonly'
}

/* ===== browse 选择型（存储口径与 PC FormBrowse 一致：值=名称「、」连接，${field}__id=ID 逗号分隔） ===== */

const pickerVisible = ref(false)
const browseField = ref<DynField | null>(null)

const browseSelectedIds = computed<(number | string)[]>(() => {
  const field = browseField.value
  if (!field) return []
  return String(props.values[`${field.field}__id`] ?? '')
    .split(',')
    .map((s) => s.trim())
    .filter(Boolean)
})

const BROWSE_LABELS: Record<string, string> = {
  user: '人员',
  dept: '部门',
  post: '岗位',
  role: '角色',
  customer: '客户',
  supplier: '供应商',
  material: '物料',
  equipment: '设备',
  warehouse: '仓库',
  part: '备件',
  product: '产品',
  project: '项目',
  oaVehicle: '车辆',
  oaDriver: '司机',
  oaSeal: '印章'
}

function browsePlaceholder(field: DynField) {
  return '请选择' + (BROWSE_LABELS[field.browseType] || '数据')
}

function openBrowse(field: DynField) {
  browseField.value = field
  pickerVisible.value = true
}

function clearBrowse(field: DynField) {
  props.values[field.field] = undefined
  props.values[`${field.field}__id`] = undefined
}

/** 与 PC browse pick 回调同口径：写名称值 + __id 伴生键（提交时由发起页剔除 __id） */
function onBrowseConfirm(items: PickerItem[]) {
  const field = browseField.value
  if (!field) return
  props.values[field.field] = items.map((item) => item.name).join('、')
  props.values[`${field.field}__id`] = items.map((item) => item.id).join(',')
}

/* ===== attach 附件型（与 PC FileUpload 一致：字段值=逗号分隔文件地址） ===== */

function attachValue(field: DynField) {
  const value = props.values[field.field]
  return value == null ? '' : String(value)
}

function setAttach(field: DynField, value: string) {
  props.values[field.field] = value || undefined
}

/** PC attachType 口径：doc=文档类白名单，其余不限；image 走九宫格 */
function attachFileTypes(field: DynField) {
  return String(field.attachType || '') === 'doc'
    ? ['doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx', 'txt', 'pdf']
    : []
}

/* ===== 选择型（select/radio/checkbox）：阈值内平铺 chips，超出收起为下拉 ===== */

/** 平铺 chips 的选项数阈值：≤4 直接可见，>4 收起为底部选择器 */
const CHIP_THRESHOLD = 4

const optionPopup = ref(false)
const optionField = ref<DynField | null>(null)
const optionSelected = ref<string[]>([])

function isChoiceControl(field: DynField) {
  const t = controlType(field)
  return t === 'select' || t === 'radio' || t === 'checkbox'
}

function optionCount(field: DynField) {
  return optionList(field).length
}

/** chips 高亮/点击：select/radio 单值比较，checkbox 数组包含 */
function isChipActive(field: DynField, opt: { label: string; value: string }) {
  return controlType(field) === 'checkbox'
    ? arrayOf(field).includes(opt.value)
    : String(props.values[field.field] ?? '') === String(opt.value)
}

function toggleChip(field: DynField, opt: { label: string; value: string }) {
  if (controlType(field) === 'checkbox') toggleArrayValue(field, opt.value)
  else setValue(field, opt.value)
}

/** 打开下拉弹层（值→字符串数组回显，取值/提交格式与 chips 完全一致） */
function openOptions(field: DynField) {
  optionField.value = field
  optionSelected.value =
    controlType(field) === 'checkbox'
      ? arrayOf(field).map(String)
      : props.values[field.field] == null || props.values[field.field] === ''
        ? []
        : [String(props.values[field.field])]
  optionPopup.value = true
}

/** 弹层确认：写回原始 value（单选=字符串值，多选=逗号分隔字符串，与 PC checkbox 同格式） */
function onOptionsConfirm(values: string[]) {
  const field = optionField.value
  if (!field) return
  if (controlType(field) === 'checkbox') props.values[field.field] = values.join(',')
  else props.values[field.field] = values[0]
}

/** 下拉行回显：显示选中项 label（多选「、」连接），未匹配到选项时兜底原值 */
function choiceDisplay(field: DynField) {
  const opts = optionList(field)
  if (controlType(field) === 'checkbox') {
    const arr = arrayOf(field).map(String)
    return opts.filter((o) => arr.includes(String(o.value))).map((o) => o.label).join('、')
  }
  const v = props.values[field.field]
  if (v == null || v === '') return ''
  return opts.find((o) => String(o.value) === String(v))?.label || String(v)
}

function controlType(field: DynField) {
  const t = field.form || field.type || ''
  if (['browse', 'attach'].includes(t)) return 'readonly'
  if (t === 'check') return 'check'
  if (t === 'textarea') return 'textarea'
  if (t === 'select' || t === 'radio') return t
  if (t === 'checkbox') return 'checkbox'
  if (t === 'date' || t === 'datetime') return t
  if (t === 'time') return 'time'
  if (t === 'switch') return 'switch'
  if (t === 'rate') return 'rate'
  if (t === 'number') return 'number'
  return 'text'
}

function isBlockField(field: DynField) {
  const text = displayValue(field)
  return field.form === 'textarea' || field.form === 'attach' || text.length > 24 || text.includes('\n')
}

function isBlockControl(field: DynField) {
  const t = controlType(field)
  return t === 'textarea' || t === 'checkbox'
}

/** 选项：selectOptions [{label,value}] / options 字符串 "label:value" 逗号分隔，与 PC parseOptionPair 同口径 */
function optionList(field: DynField): { label: string; value: string }[] {
  if (Array.isArray(field.selectOptions) && field.selectOptions.length) {
    return field.selectOptions.map((o: any) => {
      if (o && typeof o === 'object') return { label: o.label ?? o.value, value: String(o.value ?? o.label) }
      return { label: String(o), value: String(o) }
    })
  }
  const raw = field.options
  const arr = Array.isArray(raw)
    ? raw
    : String(raw || '')
        .split(/[,，、;；]/)
        .map((s) => s.trim())
        .filter(Boolean)
  return arr.map((item: any) => {
    if (item && typeof item === 'object') {
      return { label: item.label ?? item.value, value: String(item.value ?? item.label) }
    }
    const s = String(item)
    const idx = s.indexOf(':')
    if (idx > 0) return { label: s.slice(0, idx).trim(), value: s.slice(idx + 1).trim() }
    return { label: s, value: s }
  })
}

/** 只读回显：check 的 '1'/'0' 显示为是/否，其余走通用格式化 */
function displayValue(field: DynField) {
  const value = props.values[field.field]
  if (value == null || value === '') return ''
  if ((field.form || field.type) === 'check') return String(value) === '1' ? '是' : '否'
  return formatFormValue(value)
}

function textOf(field: DynField) {
  const value = props.values[field.field]
  return value == null ? '' : String(value)
}

function dateOf(field: DynField) {
  const value = props.values[field.field]
  if (!value) return ''
  // datetime-local 需要 yyyy-MM-ddTHH:mm
  return controlType(field) === 'datetime'
    ? String(value).replace(' ', 'T').slice(0, 16)
    : String(value).slice(0, 10)
}

/** 提交格式与 PC 一致：date=yyyy-MM-dd，datetime=yyyy-MM-dd HH:mm:ss */
function setDate(field: DynField, raw: string) {
  if (!raw) {
    props.values[field.field] = undefined
    return
  }
  if (controlType(field) === 'datetime') {
    props.values[field.field] = raw.length === 16 ? `${raw.replace('T', ' ')}:00` : raw.replace('T', ' ')
    return
  }
  props.values[field.field] = raw
}

function timeOf(field: DynField) {
  const value = props.values[field.field]
  return value == null || value === '' ? '' : String(value).slice(0, 5)
}

/** time input 值 HH:mm → 提交 HH:mm:ss（与 PC ElTimePicker 一致） */
function setTime(field: DynField, raw: string) {
  props.values[field.field] = raw ? `${raw}:00` : undefined
}

/** check/switch 布尔态（值 '1'/'0'，与 PC ElCheckbox/ElSwitch 同口径） */
function checkOf(field: DynField) {
  return String(props.values[field.field] ?? '') === '1'
}

function rateOf(field: DynField) {
  const num = Number(props.values[field.field])
  return Number.isFinite(num) && num > 0 ? num : 0
}

function numberOf(field: DynField) {
  const value = props.values[field.field]
  return value == null || value === '' ? '' : String(value)
}

function setValue(field: DynField, value: unknown) {
  props.values[field.field] = value
}

/** input/textarea/change 事件统一取值 */
function eventValue(event: Event) {
  return (event.target as HTMLInputElement | HTMLTextAreaElement)?.value ?? ''
}

function setNumber(field: DynField, raw: string) {
  if (raw === '') {
    props.values[field.field] = undefined
    return
  }
  const num = field.dtype === 'int' ? parseInt(raw, 10) : parseFloat(raw)
  props.values[field.field] = Number.isFinite(num) ? num : undefined
}

function arrayOf(field: DynField) {
  const value = props.values[field.field]
  // PC checkbox 值格式为逗号分隔字符串；兼容历史数组数据
  if (Array.isArray(value)) return value.map(String)
  return String(value || '')
    .split(',')
    .filter(Boolean)
}

function toggleArrayValue(field: DynField, value: string) {
  const list = arrayOf(field)
  const index = list.indexOf(value)
  if (index > -1) list.splice(index, 1)
  else list.push(value)
  props.values[field.field] = list.join(',')
}
</script>

<style scoped lang="scss">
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

/* flat 模式：隐藏折叠头行（单组时组名由外层卡片标题承担） */
.flow-collapse.flat :deep(.van-collapse-item__title) {
  display: none;
}

.dyn-list {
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

.kv-label i {
  margin-left: 2px;
  font-style: normal;
  color: var(--edop-color-danger);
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

.kv-value.hint {
  color: var(--edop-text-on-dark-3);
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

.dyn-field {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: var(--edop-space-12);
  padding: 9px 0;
  border-bottom: 1px solid var(--edop-dark-border-weak);
}

.dyn-field:last-child {
  border-bottom: none;
}

.dyn-field.block {
  flex-direction: column;
  align-items: stretch;
  gap: 6px;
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
  padding: 8px 10px;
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

.opt-chips {
  display: flex;
  flex-wrap: wrap;
  justify-content: flex-end;
  flex: 1;
  gap: 6px;
}

.dyn-field.block .opt-chips {
  justify-content: flex-start;
}

.dyn-empty {
  margin: 10px 0 2px;
  font-size: var(--edop-font-size-12);
  color: var(--edop-text-on-dark-3);
  text-align: center;
}

/* browse 选择行：整行可点，值右对齐，可清除 */
.browse-row {
  display: flex;
  flex: 1;
  align-items: center;
  gap: var(--edop-space-12);
  width: 100%;
  min-height: 30px;
  padding: 0;
  font-family: inherit;
  text-align: left;
  background: none;
  border: none;
}

.dyn-field > .browse-row:first-child {
  flex: 1;
}

.browse-value {
  flex: 1;
  min-width: 0;
  font-size: var(--edop-font-size-13);
  color: var(--edop-text-on-dark);
  text-align: right;
  overflow-wrap: anywhere;
  white-space: pre-wrap;
}

.browse-value.placeholder {
  color: var(--edop-text-on-dark-4);
}

.browse-clear {
  flex: none;
  color: var(--edop-text-on-dark-4);
}

.browse-arrow {
  flex: none;
  color: var(--edop-text-on-dark-4);
}

/* 选择字段收起式下拉行（选项 >4）：一行式，未展开只显示当前值 */
.select-row {
  display: flex;
  flex: 1;
  align-items: center;
  gap: var(--edop-space-12);
  width: 100%;
  min-height: 30px;
  padding: 0;
  font-family: inherit;
  text-align: left;
  background: none;
  border: none;
}

.select-value {
  flex: 1;
  min-width: 0;
  font-size: var(--edop-font-size-13);
  color: var(--edop-text-on-dark);
  text-align: right;
  overflow-wrap: anywhere;
  white-space: pre-wrap;
}

.select-value.placeholder {
  color: var(--edop-text-on-dark-4);
}

.select-arrow {
  flex: none;
  color: var(--edop-text-on-dark-4);
}

/* check 勾选框：文字与暗色协调 */
.wms-checkbox {
  font-size: var(--edop-font-size-13);
  color: var(--edop-text-on-dark);
}
</style>
