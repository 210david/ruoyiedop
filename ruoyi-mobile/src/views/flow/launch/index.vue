<template>
  <div class="wms-page edop-dark-page">
    <PageHeader title="发起申请" subtitle="选择流程模板发起审批" fallback="/workflow" />

    <div class="wms-content">
      <!-- 搜索：本地前端过滤模板名（flow-launch-v1.html .search） -->
      <div class="tpl-search">
        <van-icon name="search" size="14" class="tpl-search-ico" />
        <input v-model="keyword" type="search" placeholder="搜索流程模板名称" aria-label="搜索流程模板" />
      </div>

      <div v-if="categories.length > 1" class="flow-tabs">
        <button
          type="button"
          class="flow-tab"
          :class="{ active: activeCategory === 'all' }"
          @click="activeCategory = 'all'"
        >
          <span class="tab-dot"></span>
          <span>全部</span>
        </button>
        <button
          v-for="cat in categories"
          :key="cat.value"
          type="button"
          class="flow-tab"
          :class="{ active: activeCategory === cat.value }"
          @click="activeCategory = cat.value"
        >
          <span class="tab-dot"></span>
          <span>{{ cat.label }}</span>
        </button>
      </div>

      <!-- 草稿提醒：chips 下方，有草稿时优先于模板列表（flow-launch-v1.html .draft） -->
      <section v-if="draftTotal > 0" class="draft-bar">
        <span class="draft-ico"><van-icon name="notes-o" size="15" /></span>
        <span class="draft-main">
          <span class="draft-title">{{ draftTotal }} 份草稿待提交</span>
          <span v-if="latestDraftName" class="draft-meta">{{ latestDraftMeta }}</span>
        </span>
        <button type="button" class="draft-btn" @click="router.push('/flow/todo?tab=draft')">继续</button>
      </section>

      <AppState v-if="loading" type="loading" text="加载流程模板" />
      <AppState v-else-if="failed" type="error" :text="errorText" @retry="load" />
      <AppState v-else-if="!visibleGroups.length" type="empty" text="暂无可发起的流程" />

      <template v-else>
        <section v-for="group in visibleGroups" :key="group.value" class="edop-panel tpl-panel">
          <div class="panel-head">
            <h2 class="panel-title">{{ group.label }}</h2>
            <span class="panel-count">{{ group.items.length }} 个模板</span>
          </div>
          <div class="tpl-list">
            <button
              v-for="item in group.items"
              :key="item.modelKey"
              type="button"
              class="tpl-row"
              @click="openCreate(item)"
            >
              <span class="tpl-icon" :style="tagStyle(catTone(group.value))">
                <van-icon name="description" size="18" />
              </span>
              <span class="tpl-main">
                <span class="tpl-name">{{ item.modelName || item.modelKey }}</span>
                <span class="tpl-meta">
                  v{{ item.version ?? 1 }}<template v-if="deployDate(item)"> · {{ deployDate(item) }} 更新</template>
                </span>
              </span>
              <van-icon name="arrow" size="13" class="tpl-arrow" />
            </button>
          </div>
        </section>
      </template>
    </div>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { useRouter } from 'vue-router'
import PageHeader from '@/components/base/PageHeader.vue'
import AppState from '@/components/base/AppState.vue'
import { listDrafts, listFlowDefinitions, type FlowDefinitionRow } from '@/api/flow'
import { describeRequestError } from '@/utils/request'
import { tonePalette } from '@/utils/tone'
import type { Tone } from '@/mock/workbench'

/** 流程分类 flowable_category（与 PC 发起页同字典口径） */
const CATEGORY_MAP: Record<string, { label: string; tone: Tone }> = {
  oa: { label: '行政办公', tone: 'primary' },
  hr: { label: '人事流程', tone: 'success' },
  fin: { label: '财务流程', tone: 'warning' },
  pms: { label: '采购流程', tone: 'danger' },
  biz: { label: '业务流程', tone: 'neutral' }
}

interface CategoryGroup {
  value: string
  label: string
  tone: Tone
  items: FlowDefinitionRow[]
}

const router = useRouter()

const loading = ref(true)
const failed = ref(false)
const errorText = ref('流程模板加载失败，请稍后重试')
const defs = ref<FlowDefinitionRow[]>([])
const activeCategory = ref('all')

/** 搜索关键词：仅本地前端过滤模板名，不新增接口调用 */
const keyword = ref('')

const filteredDefs = computed(() => {
  const kw = keyword.value.trim().toLowerCase()
  if (!kw) return defs.value
  return defs.value.filter((item) =>
    (item.modelName || item.modelKey || '').toLowerCase().includes(kw)
  )
})

const categories = computed<CategoryGroup[]>(() => {
  const map: Record<string, CategoryGroup> = {}
  for (const def of filteredDefs.value) {
    const key = def.category || 'biz'
    const meta = CATEGORY_MAP[key] || { label: key || '未分类', tone: 'neutral' as Tone }
    if (!map[key]) map[key] = { value: key, label: meta.label, tone: meta.tone, items: [] }
    map[key].items.push(def)
  }
  return Object.values(map)
})

const visibleGroups = computed(() =>
  activeCategory.value === 'all'
    ? categories.value
    : categories.value.filter((group) => group.value === activeCategory.value)
)

function catTone(value: string): { tone: Tone } {
  return { tone: (CATEGORY_MAP[value] || { tone: 'neutral' as Tone }).tone }
}

/** 模板更新日期：定义列表无 updateTime/createTime，用 deployTime（部署时间即该版本更新时间）取 MM-dd */
function deployDate(def: FlowDefinitionRow): string {
  const match = String(def.deployTime || '').match(/\d{4}-(\d{2})-(\d{2})/)
  return match ? `${match[1]}-${match[2]}` : ''
}

/* ==================== 草稿提醒（复用现有 listDrafts 接口） ==================== */
const draftTotal = ref(0)
const latestDraftName = ref('')

const latestDraftMeta = computed(() => {
  if (!latestDraftName.value) return ''
  return `${latestDraftName.value} · 待继续填写`
})

async function loadDraftHint() {
  try {
    const res = await listDrafts({ pageNum: 1, pageSize: 1 })
    draftTotal.value = Number(res.total) || 0
    latestDraftName.value = res.rows?.[0]?.title || ''
  } catch {
    // 草稿数获取失败不打断模板列表
    draftTotal.value = 0
    latestDraftName.value = ''
  }
}

function tagStyle(meta: { tone: Tone }) {
  return { color: tonePalette[meta.tone].color, background: tonePalette[meta.tone].bg }
}

function openCreate(def: FlowDefinitionRow) {
  router.push({
    path: '/flow/launch/create',
    query: { key: def.modelKey, name: def.modelName || '', version: String(def.version ?? '') }
  })
}

async function load() {
  loading.value = true
  failed.value = false
  try {
    const res = await listFlowDefinitions({ pageNum: 1, pageSize: 100 })
    // 锁定 / 挂起流程不可发起，与 PC getList 同口径
    defs.value = (res.rows || []).filter((item) => !item.suspended && !item.locked)
  } catch (err) {
    failed.value = true
    errorText.value = describeRequestError(err, '流程模板加载失败，请稍后重试').text
  } finally {
    loading.value = false
  }
  loadDraftHint()
}

onMounted(load)
</script>

<style scoped lang="scss">
.flow-tabs {
  display: flex;
  gap: var(--edop-card-gap);
  margin-bottom: var(--edop-card-gap);
  overflow-x: auto;
}

.flow-tab {
  display: inline-flex;
  flex: none;
  align-items: center;
  gap: 5px;
  padding: 7px 12px;
  font-family: inherit;
  font-size: var(--edop-font-size-12);
  color: var(--edop-text-on-dark-3);
  background: rgba(255, 255, 255, 0.04);
  border: 1px solid var(--edop-dark-border-weak);
  border-radius: var(--edop-radius-10);
}

.flow-tab.active {
  color: var(--edop-text-on-dark);
  border-color: var(--edop-color-primary, #4d7cfe);
  background: rgba(77, 124, 254, 0.14);
}

.tab-dot {
  width: 6px;
  height: 6px;
  border-radius: 50%;
  background: currentColor;
  opacity: 0.6;
}

.tpl-panel {
  padding: var(--edop-card-pad);
}

.panel-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-bottom: var(--edop-space-8);
}

.panel-title {
  margin: 0;
  font-size: var(--edop-font-size-14);
  font-weight: 600;
  color: var(--edop-text-on-dark);
}

.panel-count {
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

.tpl-list {
  display: flex;
  flex-direction: column;
}

.tpl-row {
  display: flex;
  align-items: center;
  gap: var(--edop-space-12);
  width: 100%;
  padding: 10px 0;
  font-family: inherit;
  text-align: left;
  background: none;
  border: none;
}

.tpl-row + .tpl-row {
  border-top: 1px solid var(--edop-dark-border-weak);
}

.tpl-icon {
  display: flex;
  align-items: center;
  justify-content: center;
  flex: none;
  width: 40px;
  height: 40px;
  border-radius: var(--edop-radius-12);
}

.tpl-main {
  display: flex;
  flex: 1;
  flex-direction: column;
  gap: 3px;
  min-width: 0;
}

.tpl-name {
  overflow: hidden;
  font-size: var(--edop-font-size-14);
  font-weight: 500;
  color: var(--edop-text-on-dark);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.tpl-meta {
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

.tpl-arrow {
  flex: none;
  color: var(--edop-text-on-dark-4);
}

/* ========== 设计基线 V1 对齐（design-preview/flow-launch-v1.html） ========== */
/* 搜索框：胶囊输入框，surface-2 底、inner 圆角、search 图标左侧 */
.tpl-search {
  display: flex;
  align-items: center;
  gap: 6px;
  height: 34px;
  margin-bottom: var(--edop-card-gap);
  padding: 0 10px;
  background: var(--edop-surface-2);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-inner);
  transition: border-color var(--edop-duration) var(--edop-ease),
    background var(--edop-duration) var(--edop-ease);
}

.tpl-search:focus-within {
  border-color: rgba(64, 158, 255, 0.42);
  background: rgba(64, 158, 255, 0.08);
}

.tpl-search-ico {
  flex: none;
  color: var(--edop-text-3);
}

.tpl-search input {
  flex: 1;
  min-width: 0;
  height: 100%;
  padding: 0;
  font-family: inherit;
  font-size: 13px;
  color: var(--edop-text-1);
  background: none;
  border: none;
  outline: none;
}

.tpl-search input::placeholder {
  color: var(--edop-text-4);
}

/* 草稿提醒条：蓝边框 + primary-soft 底（清单 2c） */
.draft-bar {
  display: flex;
  align-items: center;
  gap: 8px;
  margin-bottom: var(--edop-card-gap);
  padding: 8px var(--edop-card-pad);
  background: var(--edop-color-primary-soft);
  border: 1px solid var(--edop-color-primary-line);
  border-radius: var(--edop-radius-inner);
}

.draft-ico {
  display: grid;
  flex: none;
  width: 30px;
  height: 30px;
  place-items: center;
  color: var(--edop-color-primary-lift);
  background: rgba(64, 158, 255, 0.14);
  border-radius: 9px;
}

.draft-main {
  flex: 1;
  min-width: 0;
}

.draft-title {
  display: block;
  font-size: var(--edop-font-base);
  font-weight: 500;
  line-height: 1.25;
  color: var(--edop-text-1);
}

.draft-meta {
  display: block;
  margin-top: 2px;
  overflow: hidden;
  font-size: var(--edop-font-xs);
  line-height: 1.25;
  color: var(--edop-text-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.draft-btn {
  flex: none;
  height: 26px;
  padding: 0 10px;
  font-family: inherit;
  font-size: var(--edop-font-sm);
  color: var(--edop-color-primary-lift);
  background: rgba(64, 158, 255, 0.14);
  border: 1px solid rgba(64, 158, 255, 0.26);
  border-radius: 8px;
  transition: transform var(--edop-duration) var(--edop-ease);
}

.draft-btn:active {
  transform: scale(0.96);
}

.launch-index .edop-panel,
.edop-panel {
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-card);
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);
  overflow: hidden;
}

.tpl-panel {
  padding: 0 var(--edop-card-pad) var(--edop-card-gap);
}

/* 面板头：g-bar + 分类色条 + 模板数 */
.panel-head {
  gap: var(--edop-card-gap);
  margin: 0 calc(var(--edop-card-pad) * -1) 0;
  padding: var(--edop-card-pad);
  border-bottom: 1px solid rgba(255, 255, 255, 0.1);
}

.panel-title {
  display: inline-flex;
  align-items: center;
  gap: var(--edop-card-gap);
  font-size: var(--edop-font-md);
  font-weight: 500;
  line-height: 1.2;
}

.panel-title::before {
  content: '';
  flex: none;
  width: 3px;
  height: 14px;
  border-radius: 2px;
  background: var(--edop-color-primary);
}

.panel-count {
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
}

.tpl-row {
  gap: var(--edop-space-8);
  padding: var(--edop-card-pad) 0;
  transition: background var(--edop-duration) var(--edop-ease);
}

.tpl-row:active {
  background: rgba(255, 255, 255, 0.035);
}

.tpl-icon {
  width: 30px;
  height: 30px;
  border-radius: 9px;
}

.tpl-name {
  font-size: var(--edop-font-base);
  line-height: 1.25;
}

.tpl-meta {
  margin-top: 2px;
  font-size: var(--edop-font-xs);
  color: var(--edop-text-3);
}

.tpl-arrow {
  color: rgba(255, 255, 255, 0.22);
}

/* 分类 chips：设计基线 26 高 / 9px 圆角 */
.flow-tab {
  gap: 4px;
  height: 26px;
  padding: 0 9px;
  font-size: var(--edop-font-sm);
  line-height: 1;
  color: var(--edop-text-2);
  background: rgba(255, 255, 255, 0.05);
  border: 1px solid rgba(255, 255, 255, 0.07);
  border-radius: 9px;
  transition: color var(--edop-duration) var(--edop-ease),
    background var(--edop-duration) var(--edop-ease),
    border-color var(--edop-duration) var(--edop-ease);
}

.flow-tab.active {
  color: #fff;
  background: rgba(64, 158, 255, 0.16);
  border-color: rgba(64, 158, 255, 0.34);
}
</style>
