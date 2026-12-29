<template>
  <div class="wms-page edop-dark-page">
    <PageHeader :title="pageTitle" :subtitle="subtitle" fallback="/flow">
      <template #extra>
        <button
          v-if="mode === 'todo'"
          type="button"
          class="wms-filter-btn"
          :class="{ active: showFilter || !!processKey }"
          @click="showFilter = !showFilter"
        >
          <van-icon name="filter-o" size="14" />
          类型
        </button>
      </template>
    </PageHeader>

    <div class="wms-content">
      <div v-if="showFilter" class="wms-filter-panel">
        <div class="filter-label">流程类型</div>
        <div class="wms-chips">
          <button
            type="button"
            class="wms-chip"
            :class="{ active: !processKey }"
            @click="changeType('')"
          >
            全部
          </button>
          <button
            v-for="item in typeOptions"
            :key="item.key"
            type="button"
            class="wms-chip"
            :class="{ active: processKey === item.key }"
            @click="changeType(item.key)"
          >
            {{ item.label }} · {{ item.count }}
          </button>
        </div>
        <button v-if="treeFailed" type="button" class="filter-retry" @click="loadTree">
          流程类型加载失败，点击重试
        </button>
      </div>

      <!-- 草稿 tab 提示条：仅草稿页签显示（对齐 flow-draft-v1.html） -->
      <div v-if="mode === 'todo' && tabState === 'draft'" class="draft-tip">
        <van-icon name="info-o" size="12" />
        <span>草稿仅自己可见，提交成功后自动删除</span>
      </div>

      <van-pull-refresh v-model="refreshing" @refresh="refreshAll">
        <van-list
          v-model:loading="loading"
          :finished="finished"
          :immediate-check="false"
          :finished-text="rows.length ? '没有更多了' : ''"
          @load="load"
        >
          <div class="wms-list">
            <!-- 待阅分组标签（设计稿 flow-cc-v1 .glabel：计数为当前页口径） -->
            <template v-if="ccGlabels">
              <div v-if="ccGlabels.unreadCount" class="flow-glabel">
                <span class="dot"></span>
                <span>未读 <b>{{ ccGlabels.unreadCount }}</b> 条</span>
                <span class="ln"></span>
                <span class="gl-note">点开即标记已读</span>
              </div>
              <div v-if="ccGlabels.readCount" class="flow-glabel">
                <span class="dot dot--muted"></span>
                <span>已读 <b>{{ ccGlabels.readCount }}</b> 条</span>
                <span class="ln"></span>
              </div>
            </template>
            <button
              v-for="row in rows"
              :key="rowKey(row)"
              type="button"
              class="flow-card edop-panel"
              :class="{ 'is-unread': isCcUnread(row) }"
              @click="openDetail(row)"
            >
              <span class="wms-card-head">
                <!-- 退回流程：标题红色醒目提示（退回项与普通待办同列表，不再单独页签） -->
                <span class="wms-card-title" :class="{ 'title-returned': taskReturned(row) }">
                  {{ row.title || '未命名流程' }}
                </span>
                <span class="wms-tag" :style="tagStyle(headTag(row))">
                  {{ headTag(row).label }}
                </span>
              </span>

              <span class="flow-tags">
                <span v-if="row.urgency === '2' || row.urgency === '3'" class="wms-tag" :style="tagStyle(dictOf(urgencyMap, row.urgency))">
                  {{ dictOf(urgencyMap, row.urgency).label }}
                </span>
                <span v-if="taskReturned(row)" class="wms-tag" :style="tagStyle({ tone: 'danger' })">
                  退回自 {{ taskRow(row).returnFrom || '上一环节' }}
                </span>
                <span v-if="mode === 'done' && taskRow(row).status === 'running'" class="wms-tag" :style="tagStyle({ tone: 'primary' })">
                  流程进行中
                </span>
              </span>

              <span class="flow-node">
                {{ processNameOf(row) || '未知流程' }}
                <template v-if="nodeName(row)"> · {{ nodeName(row) }}</template>
              </span>

              <span class="wms-card-foot">
                <span>{{ rowUser(row) }}</span>
                <span>{{ formatFlowTime(rowTime(row)) }}</span>
              </span>
            </button>
          </div>
        </van-list>

        <AppState
          v-if="!rows.length && (loading || !loaded)"
          type="loading"
          :text="`加载${pageTitle}`"
        />
        <AppState
          v-else-if="!rows.length && error"
          type="error"
          :text="errorText"
          @retry="retry"
        />
        <AppState v-else-if="!rows.length && loaded" type="empty" :text="`暂无${pageTitle}`" />
      </van-pull-refresh>
    </div>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { showToast } from 'vant'
import PageHeader from '@/components/base/PageHeader.vue'
import AppState from '@/components/base/AppState.vue'
import {
  getFlowProcessTree,
  listCcTasks,
  listDoneTasks,
  listDrafts,
  listMyProcesses,
  listTodoTasks,
  readCcTask,
  type FlowInstanceRow,
  type FlowTaskRow,
  type FlowTreeCategory,
  type PageQuery
} from '@/api/flow'
import { usePagedList } from '@/composables/usePagedList'
import { tonePalette } from '@/utils/tone'
import type { Tone } from '@/mock/workbench'
import {
  dictOf,
  formatFlowTime,
  doneOutcomeMap,
  instanceStatusMap,
  urgencyMap
} from '../dict'

type FlowMode = 'todo' | 'done' | 'mine'
/** 页面分类（由首页入口 ?tab= 区分）：待办 / 待阅 / 草稿；退回不单独分类，混在待办列表中红色提示 */
type TabState = 'todo' | 'cc' | 'draft'
type FlowRow = FlowTaskRow | FlowInstanceRow

interface TypeOption {
  key: string
  label: string
  count: number | string
}

const route = useRoute()
const router = useRouter()

const mode = computed<FlowMode>(() => {
  const value = String(route.meta.flowMode || 'todo')
  return value === 'done' || value === 'mine' ? value : 'todo'
})

/** tab 从地址栏推导（首页入口直跳待阅/草稿），未知值回退待办 */
const TAB_KEYS: TabState[] = ['todo', 'cc', 'draft']
function resolveTab(): TabState {
  const q = route.query.tab
  return TAB_KEYS.includes(q as TabState) ? (q as TabState) : 'todo'
}

const tabState = ref<TabState>(resolveTab())

const pageTitle = computed(() => {
  if (mode.value === 'done') return '已办流程'
  if (mode.value === 'mine') return '我发起的'
  const map: Record<TabState, string> = {
    todo: '待办流程',
    cc: '待阅',
    draft: '草稿箱'
  }
  return map[tabState.value]
})

const showFilter = ref(false)
const processKey = ref('')
const treeOptions = ref<TypeOption[]>([])
const treeFailed = ref(false)

const subtitle = computed(() => {
  if (mode.value === 'todo') {
    const desc: Record<TabState, string> = {
      todo: '待我审批的流程',
      cc: '抄送给我查阅的流程',
      draft: '我保存未提交的流程'
    }
    return total.value ? `共 ${total.value} 条 · ${desc[tabState.value]}` : desc[tabState.value]
  }
  if (total.value) return `共 ${total.value} 条`
  return mode.value === 'done' ? '我办理过的流程' : '我提交的流程'
})

const typeOptions = computed(() => treeOptions.value)

const { rows, total, loading, finished, refreshing, error, errorText, loaded, load, refresh, reload, retry } =
  usePagedList<FlowRow>({
    errorFallback: '流程列表加载失败，请稍后重试',
    fetch: (query) => {
      const params: PageQuery = { ...query }
      if (mode.value === 'done') return listDoneTasks(params)
      if (mode.value === 'mine') return listMyProcesses(params)
      // 待办=待办接口（含退回项）；待阅/草稿=独立接口+processKey
      if (tabState.value === 'cc') {
        return listCcTasks({ ...params, processKey: params.processDefinitionKey })
      }
      if (tabState.value === 'draft') {
        return listDrafts({ ...params, processKey: params.processDefinitionKey })
      }
      return listTodoTasks(params)
    }
  })

/** 下拉刷新：刷新当前列表 */
async function refreshAll() {
  await refresh()
}

function taskRow(row: FlowRow) {
  return row as FlowTaskRow
}

function instanceRow(row: FlowRow) {
  return row as FlowInstanceRow
}

function rowBizType(row: FlowRow): 'task' | 'cc' | 'draft' {
  const biz = taskRow(row).bizType
  if (biz === 'cc' || biz === 'draft') return biz
  if (mode.value === 'todo') return tabState.value === 'cc' ? 'cc' : tabState.value === 'draft' ? 'draft' : 'task'
  return 'task'
}

/** 所属流程名：合并/待阅/草稿行用 processName，实例行用 processDefinitionName */
function processNameOf(row: FlowRow) {
  return taskRow(row).processDefinitionName || taskRow(row).processName || ''
}

function taskReturned(row: FlowRow) {
  return rowBizType(row) === 'task' && !!taskRow(row).returned
}

function rowKey(row: FlowRow) {
  if (mode.value === 'mine') return instanceRow(row).instanceId
  const biz = rowBizType(row)
  if (biz === 'draft') return `draft-${taskRow(row).draftId}`
  if (biz === 'cc') return `cc-${taskRow(row).ccId}`
  return taskRow(row).taskId || taskRow(row).instanceId
}

function rowTime(row: FlowRow) {
  if (mode.value === 'mine') return instanceRow(row).startTime
  if (mode.value === 'done') return taskRow(row).endTime || taskRow(row).createTime
  const biz = rowBizType(row)
  if (biz === 'draft') return taskRow(row).updateTime || taskRow(row).time || taskRow(row).createTime
  if (biz === 'cc') return taskRow(row).createTime || taskRow(row).time
  // 全部页签的合并行时间在 time 字段（task 行无 createTime）
  return taskRow(row).time || taskRow(row).createTime
}

/** 脚注人名：草稿/待办=创建人，待阅=抄送人（对齐 PC 列） */
function rowUser(row: FlowRow) {
  if (mode.value === 'done' || mode.value === 'mine') return taskRow(row).startUserName || '—'
  const biz = rowBizType(row)
  if (biz === 'cc') return taskRow(row).senderName || '—'
  return taskRow(row).startNickName || taskRow(row).startUserName || '—'
}

function nodeName(row: FlowRow) {
  if (mode.value === 'mine') {
    const instance = instanceRow(row)
    return instance.status === 'running' ? instance.currentActivityName : ''
  }
  const biz = rowBizType(row)
  if (biz === 'draft') return ''
  if (biz === 'cc') return taskRow(row).taskName || ''
  return taskRow(row).currentTaskName || taskRow(row).taskName || ''
}

/* 待阅分组：未读/已读计数（当前页口径，2026-12-21 对齐 flow-cc-v1） */
const ccGlabels = computed(() => {
  if (mode.value !== 'todo' || tabState.value !== 'cc') return null
  const unread = rows.value.filter((row) => taskRow(row).readFlag !== '1').length
  const read = rows.value.length - unread
  return rows.value.length ? { unreadCount: unread, readCount: read } : null
})

function isCcUnread(row: FlowRow) {
  return rowBizType(row) === 'cc' && taskRow(row).readFlag !== '1'
}

function headTag(row: FlowRow): { label: string; tone: Tone } {  if (mode.value === 'todo') {
    const biz = rowBizType(row)
    if (biz === 'draft') return { label: '草稿', tone: 'neutral' }
    if (biz === 'cc') {
      return taskRow(row).readFlag === '1'
        ? { label: '已读', tone: 'neutral' }
        : { label: '待阅', tone: 'warning' }
    }
    return taskRow(row).returned
      ? { label: '退回', tone: 'danger' }
      : { label: '待办', tone: 'warning' }
  }
  if (mode.value === 'done') {
    return dictOf(doneOutcomeMap, taskRow(row).outcome)
  }
  return dictOf(instanceStatusMap, instanceRow(row).status)
}

function tagStyle(meta: { tone: Tone }) {
  return { color: tonePalette[meta.tone].color, background: tonePalette[meta.tone].bg }
}

function changeType(key: string) {
  if (processKey.value === key) return
  processKey.value = key
  reload()
}

/** 点击行：待办→办理详情；退回→只读详情（移动端不处理）；草稿→直接进发起页续填（省去草稿详情中转）；待阅→标记已读+流程详情（对齐 PC handleTitleClick） */
function openDetail(row: FlowRow) {
  if (mode.value !== 'todo') {
    // 已办行带 canRecall 标记传入详情，供详情页展示「收回」入口（与 PC 已办同口径）
    const done = taskRow(row)
    router.push({
      path: `/flow/instance/${instanceRow(row).instanceId}`,
      query: done.canRecall ? { canRecall: '1', currentTaskName: done.currentTaskName || '' } : {}
    })
    return
  }

  const biz = rowBizType(row)
  const task = taskRow(row)

  if (biz === 'draft') {
    // 有流程标识时直接跳发起页续填（与原草稿详情「编辑草稿」同参数）；缺标识时进详情页兜底提示
    if (task.processKey) {
      router.push({
        path: '/flow/launch/create',
        query: { key: task.processKey, name: task.processName || '', draftId: String(task.draftId) }
      })
    } else {
      router.push(`/flow/draft/${task.draftId}`)
    }
    return
  }
  if (biz === 'cc') {
    openCcDetail(task)
    return
  }
  // 退回待办与普通待办同口径进办理页（可同意/驳回，与 PC 一致）
  router.push({ path: `/flow/task/${task.taskId}`, query: { instanceId: task.instanceId } })
}

/** 待阅：未读先标记已读再进详情（对齐 PC handleCcView）；缺实例时不进空页 */
function openCcDetail(row: FlowTaskRow) {
  if (!row.instanceId) {
    showToast('该待阅缺少流程实例，请前往 PC 端查看')
    return
  }
  const go = () => router.push(`/flow/instance/${row.instanceId}`)
  if (row.readFlag === '1' || !row.ccId) {
    go()
    return
  }
  readCcTask(row.ccId)
    .catch(() => {})
    .finally(go)
}

function currentScope() {
  if (mode.value === 'done') return 'done'
  if (mode.value === 'mine') return 'my'
  // 树口径跟随页签（与 PC treeScope 一致）
  return tabState.value
}

async function loadTree() {
  treeFailed.value = false
  const scope = currentScope()
  try {
    const res = await getFlowProcessTree(scope)
    if (mode.value === 'todo' && scope !== tabState.value) return
    const list: TypeOption[] = []
    for (const category of res.data || []) {
      collectLeaves(category, list)
    }
    treeOptions.value = list
    if (processKey.value && !list.some((item) => item.key === processKey.value)) {
      processKey.value = ''
      reload()
    }
  } catch {
    treeOptions.value = []
    treeFailed.value = true
  }
}

function collectLeaves(category: FlowTreeCategory, out: TypeOption[]) {
  for (const child of category.children || []) {
    if (child?.key) {
      out.push({
        key: child.key,
        label: child.label || child.key,
        count: child.count ?? 0
      })
    }
  }
}

function resetAndLoad() {
  processKey.value = ''
  showFilter.value = false
  treeOptions.value = []
  tabState.value = resolveTab()
  reload()
  loadTree()
}

watch(mode, () => resetAndLoad())
// 首页等入口带 tab 跳转时跟随切换
watch(
  () => route.query.tab,
  () => {
    if (mode.value !== 'todo') return
    const next = resolveTab()
    if (next === tabState.value) return
    tabState.value = next
    processKey.value = ''
    reload()
    loadTree()
  }
)

onMounted(() => {
  reload()
  loadTree()
})
</script>

<style scoped lang="scss">
.flow-tabs {
  display: flex;
  gap: 8px;
  overflow-x: auto;
  padding: 2px 0 10px;
  -webkit-overflow-scrolling: touch;
}

.flow-tab {
  display: inline-flex;
  flex: none;
  align-items: center;
  gap: 5px;
  padding: 6px 12px;
  font-family: inherit;
  font-size: var(--edop-font-size-12);
  color: var(--edop-text-on-dark-3);
  background: rgba(255, 255, 255, 0.04);
  border: 1px solid var(--edop-dark-border);
  border-radius: 999px;
  transition: color var(--edop-duration-150) var(--edop-ease-standard),
    background var(--edop-duration-150) var(--edop-ease-standard);
}

.flow-tab .tab-dot {
  width: 5px;
  height: 5px;
  background: currentcolor;
  border-radius: 50%;
  opacity: 0.7;
}

.flow-tab .tab-num {
  font-size: 11px;
  font-variant-numeric: tabular-nums;
}

.flow-tab.active {
  color: #fff;
  background: rgba(110, 159, 232, 0.16);
  border-color: rgba(110, 159, 232, 0.35);
}

.flow-tab.tab-danger.active {
  color: var(--edop-color-danger);
  background: rgba(228, 131, 117, 0.14);
  border-color: rgba(228, 131, 117, 0.35);
}

.filter-label {
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

/* 草稿提示条：info 样式（primary-soft 底 / primary-lift 图标 / 12px / inner 圆角 / 弱边框） */
.draft-tip {
  display: flex;
  align-items: center;
  gap: 6px;
  margin-bottom: var(--edop-card-gap);
  padding: 8px 10px;
  font-size: var(--edop-font-sm);
  line-height: 1.4;
  color: var(--edop-text-2);
  background: var(--edop-color-primary-soft);
  border: 1px solid rgba(110, 159, 232, 0.14);
  border-radius: var(--edop-radius-inner);
}

.draft-tip :deep(.van-icon) {
  flex: none;
  color: var(--edop-color-primary-lift);
}

.filter-retry {
  align-self: flex-start;
  padding: 0;
  font-family: inherit;
  font-size: 10px;
  color: var(--edop-color-primary-lift);
  background: none;
  border: none;
}

.flow-card {
  display: flex;
  flex-direction: column;
  width: 100%;
  padding: var(--edop-card-pad);
  font-family: inherit;
  text-align: left;
  background: linear-gradient(180deg, rgba(255, 255, 255, 0.05) 0%, rgba(255, 255, 255, 0.022) 100%);
  border: 1px solid var(--edop-dark-border);
  border-radius: var(--edop-radius-12);
}

.flow-card:active {
  background: var(--edop-dark-surface-strong);
}

.flow-tags {
  display: flex;
  flex-wrap: wrap;
  gap: 5px;
  margin-top: 8px;
}

.flow-tags:empty {
  display: none;
}

/* 退回流程标题醒目提示：红色标题 + 右侧「退回」红标 + 「退回自 xx」说明 */
.wms-card-title.title-returned {
  color: var(--edop-color-danger);
}

.flow-node {
  margin-top: 8px;
  overflow: hidden;
  font-size: var(--edop-font-size-12);
  color: var(--edop-text-on-dark-2);
  white-space: nowrap;
  text-overflow: ellipsis;
}

/* ========== 设计基线 V1 对齐（flow-mine-v1 / flow-cc-v1） ========== */
.flow-card {
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-card);
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);
  transition: background var(--edop-duration) var(--edop-ease);
}

.flow-card:active {
  background: var(--edop-surface-2);
}

.wms-card-head {
  gap: var(--edop-card-gap);
}

.wms-card-title {
  font-size: var(--edop-font-base);
  font-weight: 500;
  line-height: 1.32;
}

.flow-node {
  margin-top: var(--edop-card-gap);
  padding: 5px 7px;
  font-size: var(--edop-font-xs);
  color: var(--edop-text-3);
  background: rgba(255, 255, 255, 0.04);
  border-radius: 9px;
}

.wms-card-foot {
  margin-top: 7px;
  padding-top: var(--edop-card-gap);
  border-top: 1px solid rgba(255, 255, 255, 0.06);
  font-size: var(--edop-font-xs);
  color: var(--edop-text-3);
}

/* 标签：17 高 / 5px 圆角 / 10px 字号 */
.wms-tag {
  height: 17px;
  padding: 0 5px;
  font-size: 10px;
  font-weight: 400;
  line-height: 17px;
  border-radius: 5px;
}

/* 页签：设计基线 chip 形态 */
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
}

.flow-tab .tab-dot {
  width: 4px;
  height: 4px;
  opacity: 0.9;
}

.flow-tab .tab-num {
  font-weight: 600;
  opacity: 0.58;
  font-size: var(--edop-font-sm);
}

.flow-tab.active {
  color: #fff;
  background: rgba(110, 159, 232, 0.16);
  border-color: rgba(110, 159, 232, 0.34);
}

.flow-tab.tab-danger.active {
  color: #fff;
  background: rgba(228, 131, 117, 0.14);
  border-color: rgba(228, 131, 117, 0.35);
}

/* 待阅分组标签（设计稿 flow-cc-v1 .glabel） */
.flow-glabel {
  display: flex;
  align-items: center;
  gap: 5px;
  margin: 10px 2px 0;
  font-size: var(--edop-font-xs);
  color: var(--edop-text-3);
  line-height: 1.2;
}

.flow-glabel b {
  font-weight: 600;
  color: rgba(255, 255, 255, 0.66);
  font-variant-numeric: tabular-nums;
}

.flow-glabel .ln {
  flex: 1;
  height: 1px;
  background: rgba(255, 255, 255, 0.06);
}

.flow-glabel .dot {
  flex: none;
  width: 4px;
  height: 4px;
  border-radius: 50%;
  background: var(--edop-color-warning);
}

.flow-glabel .dot--muted {
  background: rgba(255, 255, 255, 0.26);
}

.flow-glabel .gl-note {
  flex: none;
  font-size: 9.5px;
  color: rgba(255, 255, 255, 0.34);
  letter-spacing: 0.2px;
}

/* 未读待阅卡：左侧警示竖条（对齐设计稿 .card.unread::before） */
.flow-card.is-unread {
  position: relative;
}

.flow-card.is-unread::before {
  content: '';
  position: absolute;
  left: 0;
  top: 9px;
  bottom: 9px;
  width: 2.5px;
  border-radius: 0 2px 2px 0;
  background: var(--edop-color-warning);
}
</style>
