<template>
  <div class="wms-page flow-draft edop-dark-page">
    <PageHeader title="草稿详情" :subtitle="processName || '流程草稿'" fallback="/flow/todo?tab=draft" />

    <div class="wms-content">
      <AppState v-if="loading" type="loading" text="加载草稿详情" />
      <AppState v-else-if="failed" type="error" :text="errorText" @retry="load" />

      <template v-else>
        <section class="flow-hero edop-panel">
          <div class="hero-head">
            <h2 class="hero-title">{{ title }}</h2>
            <span class="wms-tag" :style="tagStyle({ tone: 'neutral' })">草稿</span>
          </div>
          <p class="hero-sub">{{ processName || '未命名流程' }}</p>
          <div class="hero-meta">
            <div class="meta-item">
              <span class="meta-label">创建人</span>
              <span class="meta-value">{{ starter || '—' }}</span>
            </div>
            <div class="meta-item">
              <span class="meta-label">保存时间</span>
              <span class="meta-value">{{ formatFullTime(savedTime) }}</span>
            </div>
            <div class="meta-item">
              <span class="meta-label">所属流程</span>
              <span class="meta-value">{{ processName || '—' }}</span>
            </div>
          </div>
        </section>

        <p class="flow-tip">
          <van-icon name="info-o" size="13" />
          草稿可在移动端继续填写并提交
          <button type="button" class="draft-edit-btn edop-btn edop-btn--sm edop-btn--primary" @click="editDraft">
            编辑草稿
          </button>
        </p>

        <section class="flow-card edop-panel">
          <div class="card-head">
            <h3 class="card-title">表单信息</h3>
            <span class="card-hint">只读</span>
          </div>
          <div v-if="mainRows.length" class="kv-list">
            <div
              v-for="row in mainRows"
              :key="row.field"
              class="kv-row"
              :class="{ block: row.block }"
            >
              <span class="kv-label">{{ row.label }}</span>
              <!-- 附件字段：文件列表回显（可在线预览），不显示原始逗号串 -->
              <AttachUpload
                v-if="row.attach"
                class="kv-attach"
                :model-value="row.attach"
                disabled
              />
              <span v-else class="kv-value">{{ row.value }}</span>
            </div>
          </div>
          <p v-else class="card-empty">草稿暂无表单数据</p>
        </section>

        <section v-if="detailTables.length" class="flow-card edop-panel">
          <div class="card-head">
            <h3 class="card-title">明细数据</h3>
            <span class="card-hint">{{ detailTables.length }} 张明细表</span>
          </div>
          <van-collapse v-model="activeTables" class="flow-collapse">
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
                    :class="{ block: isBlock(column.label, rowValue(row, column.field)) }"
                  >
                    <span class="kv-label">{{ column.label }}</span>
                    <span class="kv-value">{{ rowValue(row, column.field) }}</span>
                  </div>
                </div>
              </div>
            </van-collapse-item>
          </van-collapse>
        </section>
      </template>
    </div>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { showToast } from 'vant'
import PageHeader from '@/components/base/PageHeader.vue'
import AppState from '@/components/base/AppState.vue'
import { getFlowDraft, getFlowFormByProcess, type FlowDraftRow, type FlowFormDef } from '@/api/flow'
import { describeRequestError } from '@/utils/request'
import { tonePalette } from '@/utils/tone'
import type { Tone } from '@/mock/workbench'
import { formatFormValue, parseJson } from '../dict'
import AttachUpload from '@/components/AttachUpload.vue'

interface FormField {
  field: string
  label?: string
  form?: string
  table?: string
  [key: string]: any
}

interface KvRow {
  field: string
  label: string
  value: string
  attach: string
  block: boolean
}

interface DetailTable {
  key: string
  title: string
  columns: { field: string; label: string }[]
  rows: Record<string, any>[]
}

/** 流程系统字段在页头展示，不重复放进表单键值（与流程详情页同一口径） */
const SYS_FIELDS = new Set(['title', 'processNo', 'urgency', 'signOpinion', 'printCount', 'procStatus'])

const route = useRoute()
const router = useRouter()
const draftId = computed(() => String(route.params.draftId || ''))

const loading = ref(true)
const failed = ref(false)
const errorText = ref('草稿详情加载失败，请稍后重试')

const draft = ref<FlowDraftRow | null>(null)
const dynData = ref<Record<string, any>>({})
const labelMap = ref<Map<string, string>>(new Map())
/** 字段 → 控件类型（fieldsJson form），attach 字段用附件组件回显 */
const formMap = ref<Map<string, string>>(new Map())
const fieldOrder = ref<string[]>([])
const activeTables = ref<string[]>([])

const title = computed(() => draft.value?.title || '未命名草稿')
const processName = computed(() => draft.value?.processName || '')
const starter = computed(() => draft.value?.startNickName || draft.value?.startUserName || '')
const savedTime = computed(() => draft.value?.updateTime || draft.value?.createTime || '')

/** 跳发起页续填草稿（create 页按 draftId 回显后可保存或提交） */
function editDraft() {
  const d = draft.value
  if (!d?.processKey) {
    showToast('该草稿缺少流程标识，请前往 PC 端处理')
    return
  }
  router.push({
    path: '/flow/launch/create',
    query: { key: d.processKey, name: d.processName || '', draftId: String(d.draftId) }
  })
}

const mainRows = computed<KvRow[]>(() => {
  const fields = Object.keys(dynData.value).filter(
    (key) => !SYS_FIELDS.has(key) && key !== 'detailData'
  )
  // 有表单定义时按定义顺序展示，其余字段按数据原顺序追加
  const ordered = [...fieldOrder.value.filter((key) => fields.includes(key))]
  for (const key of fields) {
    if (!ordered.includes(key)) ordered.push(key)
  }
  return ordered.map((field) => {
    const label = labelMap.value.get(field) || field
    const attach = formMap.value.get(field) === 'attach' ? String(dynData.value[field] || '') : ''
    const value = formatFormValue(dynData.value[field])
    return { field, label, value, attach, block: !!attach || isBlock(label, value) }
  })
})

const detailTables = computed<DetailTable[]>(() => {
  const data = dynData.value.detailData
  if (!data || typeof data !== 'object' || Array.isArray(data)) return []
  const tables: DetailTable[] = []
  for (const [key, value] of Object.entries(data)) {
    if (!Array.isArray(value) || !value.length) continue
    const rows = value.filter((row) => row && typeof row === 'object') as Record<string, any>[]
    if (!rows.length) continue
    const columns = rows[0] ? Object.keys(rows[0]) : []
    tables.push({
      key,
      title: labelMap.value.get(key) || key,
      columns: columns.map((field) => ({ field, label: labelMap.value.get(field) || field })),
      rows
    })
  }
  return tables
})

function tagStyle(meta: { tone: Tone }) {
  return { color: tonePalette[meta.tone].color, background: tonePalette[meta.tone].bg }
}

function formatFullTime(value?: string) {
  if (!value) return '—'
  return String(value).slice(0, 16)
}

function isBlock(label: string, value: string) {
  return label.length > 6 || value.length > 24 || value.includes('\n')
}

function rowValue(row: Record<string, any>, field: string) {
  return formatFormValue(row[field])
}

async function load() {
  loading.value = true
  failed.value = false
  errorText.value = ''
  draft.value = null
  dynData.value = {}
  labelMap.value = new Map()
  fieldOrder.value = []
  activeTables.value = []

  try {
    const res = await getFlowDraft(draftId.value)
    draft.value = res.data || null
    const form = parseJson<{ dynData?: Record<string, any>; detailData?: Record<string, any> }>(
      draft.value?.formData,
      {}
    )
    dynData.value = form.dynData || {}

    // 表单定义提供字段中文名（加载失败时回退展示字段名）
    if (draft.value?.processKey) {
      try {
        const defRes = await getFlowFormByProcess(draft.value.processKey)
        const def = (defRes.data || {}) as FlowFormDef
        const fields = parseJson<FormField[]>(def.fieldsJson, [])
        const map = new Map<string, string>()
        const fmap = new Map<string, string>()
        const order: string[] = []
        for (const item of fields) {
          if (!item?.field) continue
          map.set(item.field, item.label || item.field)
          fmap.set(item.field, String(item.form || ''))
          if (!item.table || item.table === 'main') order.push(item.field)
        }
        for (const key of Object.keys(form.detailData || {})) {
          map.set(key, map.get(key) || key)
        }
        labelMap.value = map
        formMap.value = fmap
        fieldOrder.value = order
      } catch {
        // 保留字段名兜底
      }
    }

    const tables = detailTables.value
    activeTables.value = tables.length ? [tables[0].key] : []
  } catch (err) {
    failed.value = true
    errorText.value = describeRequestError(err, '草稿详情加载失败，请稍后重试').text
  } finally {
    loading.value = false
  }
}

onMounted(load)
</script>

<style scoped lang="scss">
.flow-hero {
  padding: var(--edop-card-pad);
}

.hero-head {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: var(--edop-card-gap);
}

.hero-title {
  flex: 1;
  min-width: 0;
  margin: 0;
  font-size: var(--edop-font-size-16);
  font-weight: 600;
  line-height: 1.45;
  color: var(--edop-text-on-dark);
  overflow-wrap: anywhere;
}

.hero-sub {
  margin: 6px 0 0;
  overflow: hidden;
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.hero-meta {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 12px var(--edop-space-12);
  margin-top: var(--edop-section-gap);
  padding-top: var(--edop-space-16);
  border-top: 1px solid var(--edop-dark-border-weak);
}

.meta-item {
  display: flex;
  flex-direction: column;
  gap: 3px;
  min-width: 0;
}

.meta-label {
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

.meta-value {
  overflow: hidden;
  font-size: var(--edop-font-size-12);
  color: var(--edop-text-on-dark);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.flow-tip {
  display: flex;
  align-items: flex-start;
  gap: 6px;
  margin: 0;
  padding: 10px var(--edop-space-12);
  font-size: 11px;
  line-height: 1.5;
  color: var(--edop-color-warning);
  background: rgba(221, 166, 92, 0.1);
  border: 1px solid rgba(221, 166, 92, 0.24);
  border-radius: var(--edop-radius-8);
}

.draft-edit-btn {
  margin-left: auto;
  flex: none;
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

/* ========== 设计基线 V1 对齐（design-preview/flow-draft-v1.html） ========== */
.flow-draft .edop-panel {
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
  font-size: var(--edop-font-lg);
  line-height: 1.34;
}

.hero-sub {
  margin-top: 5px;
  font-size: var(--edop-font-sm);
}

.hero-meta {
  margin-top: var(--edop-card-gap);
  padding-top: var(--edop-card-gap);
}

.meta-value {
  font-size: var(--edop-font-sm);
}

/* 说明条：设计基线为蓝色 note 条 */
.flow-tip {
  gap: var(--edop-card-gap);
  padding: 7px var(--edop-space-8);
  font-size: var(--edop-font-xs);
  line-height: 1.4;
  color: rgba(255, 255, 255, 0.58);
  background: rgba(110, 159, 232, 0.07);
  border: 1px solid rgba(110, 159, 232, 0.14);
  border-radius: var(--edop-radius-inner);
}

.flow-tip .van-icon {
  color: var(--edop-color-primary-lift);
}

.draft-edit-btn {
  height: 26px;
  padding: 0 10px;
  font-size: var(--edop-font-sm);
  border-radius: var(--edop-radius-8);
}

/* 卡片头：panel-head 形态（g-bar + 底部分隔线） */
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

/* 键值行：13px 值 / 12px 标签 */
.kv-row {
  gap: 10px;
  padding: 9px 0;
  min-height: 38px;
}

.kv-label {
  max-width: 104px;
  width: auto;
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

.detail-row {
  padding: 7px var(--edop-space-8);
  border-radius: 10px;
}
</style>
