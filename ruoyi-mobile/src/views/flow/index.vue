<template>
  <div class="wms-page flow-home edop-dark-page">
    <PageHeader title="工作流" subtitle="待办 · 已办 · 我发起的" hide-back />

    <div class="wms-content">
      <van-pull-refresh v-model="refreshing" @refresh="refreshHome">
        <AppState v-if="loading" type="loading" text="加载流程数据" />
        <AppState v-else-if="failedAll" type="error" :text="errorText" @retry="loadHome" />

        <template v-else>
          <div v-if="partialError" class="load-error">
            <van-icon name="warning-o" size="13" />
            <span>部分数据加载失败</span>
            <button type="button" @click="loadHome">重试</button>
          </div>

          <!-- 提示文案：设计稿位置在页头正下方、三格概览上方（flow-v1.html .tip） -->
          <!-- 发起申请入口见下方「其他入口」，移动端可直接发起流程 -->

          <!-- 三格概览：surface-1 卡片包裹（对齐 flow-v1.html .card > .kpi3） -->
          <section class="overview-card edop-panel">
            <div class="overview">
              <button
                v-for="(stat, index) in stats"
                :key="stat.key"
                type="button"
                class="stat-item"
                :class="{ divided: index > 0 }"
                @click="router.push(stat.route)"
              >
                <span
                  class="stat-icon"
                  :style="{ color: tonePalette[stat.tone].color, background: tonePalette[stat.tone].bg }"
                >
                  <van-icon :name="stat.icon" size="18" />
                </span>
                <span class="stat-value" :class="{ 't-warning': stat.tone === 'warning' }">{{ stat.count }}</span>
                <span class="stat-label">{{ stat.label }}</span>
              </button>
            </div>
          </section>

          <section class="section">
            <div class="todo-panel edop-panel">
              <header class="edop-panel-head">
                <h2 class="section-title">待办流程</h2>
                <button
                  v-if="todoCount"
                  type="button"
                  class="section-more"
                  @click="router.push('/flow/todo')"
                >
                  全部 {{ todoCount }} 条
                  <van-icon name="arrow" size="11" />
                </button>
              </header>
              <template v-if="todoRows.length">
                <button
                  v-for="row in todoRows"
                  :key="row.taskId || row.instanceId"
                  type="button"
                  class="todo-row"
                  @click="openTask(row)"
                >
                  <span class="todo-main">
                    <span class="todo-title-row">
                      <span class="todo-title">{{ row.title || '未命名流程' }}</span>
                      <span
                        v-if="row.urgency === '2' || row.urgency === '3'"
                        class="wms-tag"
                        :style="tagStyle(dictOf(urgencyMap, row.urgency))"
                      >
                        {{ dictOf(urgencyMap, row.urgency).label }}
                      </span>
                      <span v-if="row.returned" class="wms-tag" :style="tagStyle({ tone: 'danger' })">
                        退回
                      </span>
                    </span>
                    <span class="todo-meta">
                      {{ row.processDefinitionName || '未知流程' }}
                      <template v-if="row.currentTaskName || row.taskName">
                        · {{ row.currentTaskName || row.taskName }}
                      </template>
                    </span>
                  </span>
                  <span class="todo-side">
                    <span class="todo-time">{{ formatFlowTime(row.createTime) }}</span>
                    <span class="todo-user">{{ row.startUserName || '—' }}</span>
                  </span>
                </button>

                <button v-if="todoCount > todoRows.length" type="button" class="todo-more" @click="router.push('/flow/todo')">
                  还有 {{ todoCount - todoRows.length }} 条待办，点击查看全部
                  <van-icon name="arrow" size="11" />
                </button>
              </template>

              <button v-else-if="todoFailed" type="button" class="todo-failed" @click="loadTodo">
                待办加载失败，点击重试
              </button>
              <div v-else class="todo-empty">
                <van-icon name="passed" size="22" />
                <p>暂无待办</p>
              </div>
            </div>
          </section>

          <section class="section">
            <div class="entry-panel edop-panel">
              <header class="edop-panel-head">
                <h2 class="section-title">其他入口</h2>
              </header>
              <button type="button" class="entry-row" @click="router.push('/flow/launch')">
                <span class="entry-icon" :style="{ color: tonePalette.success.color, background: tonePalette.success.bg }">
                  <van-icon name="edit" size="18" />
                </span>
                <span class="entry-main">
                  <span class="entry-title">发起申请</span>
                  <span class="entry-desc">选择流程模板填写提交</span>
                </span>
                <van-icon name="arrow" size="13" class="entry-arrow" />
              </button>
              <button type="button" class="entry-row" @click="router.push('/flow/done')">
                <span class="entry-icon" :style="{ color: tonePalette.success.color, background: tonePalette.success.bg }">
                  <van-icon name="passed" size="18" />
                </span>
                <span class="entry-main">
                  <span class="entry-title">已办流程</span>
                  <span class="entry-desc">我办理过的流程</span>
                </span>
                <span class="entry-count">{{ doneCount }}</span>
                <van-icon name="arrow" size="13" class="entry-arrow" />
              </button>
              <button type="button" class="entry-row" @click="router.push('/flow/mine')">
                <span class="entry-icon" :style="{ color: tonePalette.primary.color, background: tonePalette.primary.bg }">
                  <van-icon name="records-o" size="18" />
                </span>
                <span class="entry-main">
                  <span class="entry-title">我发起的</span>
                  <span class="entry-desc">我提交的流程</span>
                </span>
                <span class="entry-count">{{ mineCount }}</span>
                <van-icon name="arrow" size="13" class="entry-arrow" />
              </button>
              <button type="button" class="entry-row" @click="router.push('/flow/todo?tab=cc')">
                <span class="entry-icon" :style="{ color: tonePalette.warning.color, background: tonePalette.warning.bg }">
                  <van-icon name="eye-o" size="18" />
                </span>
                <span class="entry-main">
                  <span class="entry-title">待阅</span>
                  <span class="entry-desc">抄送给我查阅的流程</span>
                </span>
                <span class="entry-count">{{ ccCount }}</span>
                <van-icon name="arrow" size="13" class="entry-arrow" />
              </button>
              <button type="button" class="entry-row" @click="router.push('/flow/todo?tab=draft')">
                <span class="entry-icon" :style="{ color: tonePalette.neutral.color, background: tonePalette.neutral.bg }">
                  <van-icon name="notes-o" size="18" />
                </span>
                <span class="entry-main">
                  <span class="entry-title">草稿箱</span>
                  <span class="entry-desc">我保存未提交的流程</span>
                </span>
                <span class="entry-count">{{ draftCount }}</span>
                <van-icon name="arrow" size="13" class="entry-arrow" />
              </button>
            </div>
          </section>
        </template>
      </van-pull-refresh>
    </div>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { useRouter } from 'vue-router'
import PageHeader from '@/components/base/PageHeader.vue'
import AppState from '@/components/base/AppState.vue'
import useFlowStore from '@/store/modules/flow'
import { countDoneTasks, countTodoStats, getCcUnreadCount, listDrafts, listMyProcesses, listTodoTasks, type FlowTaskRow } from '@/api/flow'
import { describeRequestError } from '@/utils/request'
import { tonePalette } from '@/utils/tone'
import type { Tone } from '@/mock/workbench'
import { dictOf, formatFlowTime, urgencyMap } from './dict'

interface StatItem {
  key: string
  label: string
  count: number
  icon: string
  tone: Tone
  route: string
}

const TODO_PREVIEW_COUNT = 5

const router = useRouter()
const flowStore = useFlowStore()

const loading = ref(true)
const refreshing = ref(false)
const failedAll = ref(false)
const partialError = ref(false)
const errorText = ref('流程数据加载失败，请稍后重试')

const todoCount = ref(0)
const doneCount = ref(0)
const mineCount = ref(0)
/** 待阅未读数 / 草稿数（与 PC 待阅、草稿页签计数同口径） */
const ccCount = ref(0)
const draftCount = ref(0)
const todoRows = ref<FlowTaskRow[]>([])
const todoFailed = ref(false)

function numberValue(value: unknown) {
  const num = Number(value)
  return Number.isFinite(num) ? num : 0
}

const stats = computed<StatItem[]>(() => [
  {
    key: 'todo',
    label: '待办',
    count: todoCount.value,
    icon: 'todo-list-o',
    tone: 'warning',
    route: '/flow/todo'
  },
  {
    key: 'done',
    label: '已办',
    count: doneCount.value,
    icon: 'passed',
    tone: 'success',
    route: '/flow/done'
  },
  {
    key: 'mine',
    label: '我发起的',
    count: mineCount.value,
    icon: 'records-o',
    tone: 'primary',
    route: '/flow/mine'
  }
])

function tagStyle(meta: { tone: Tone }) {
  return { color: tonePalette[meta.tone].color, background: tonePalette[meta.tone].bg }
}

function openTask(row: FlowTaskRow) {
  router.push({
    path: `/flow/task/${row.taskId}`,
    query: { instanceId: row.instanceId }
  })
}

/** 首页待办预览：只取前几条，计数统一走 countTodoStats（待办+退回，与 PC 页签口径一致） */
async function loadTodo() {
  todoFailed.value = false
  try {
    const result = await listTodoTasks({ pageNum: 1, pageSize: TODO_PREVIEW_COUNT })
    todoRows.value = result.rows || []
    if (!todoCount.value) {
      todoCount.value = todoRows.value.length
    }
  } catch (err) {
    todoFailed.value = true
    throw err
  }
}

async function loadHome() {
  loading.value = true
  failedAll.value = false
  partialError.value = false

  const results = await Promise.allSettled([
    loadTodo(),
    countTodoStats(),
    countDoneTasks(),
    listMyProcesses({ pageNum: 1, pageSize: 1 }),
    getCcUnreadCount(),
    listDrafts({ pageNum: 1, pageSize: 1 })
  ])

  let failed = 0
  let firstError: unknown = null

  if (results[0].status === 'fulfilled') {
    // 待办预览已由 loadTodo 写入
  } else {
    failed += 1
    firstError = firstError || results[0].reason
  }

  if (results[1].status === 'fulfilled') {
    todoCount.value = numberValue(results[1].value.data?.all)
    flowStore.todoCount = todoCount.value
  } else {
    failed += 1
    firstError = firstError || results[1].reason
  }

  if (results[2].status === 'fulfilled') {
    doneCount.value = numberValue(results[2].value.data?.all)
  } else {
    failed += 1
    firstError = firstError || results[2].reason
  }

  if (results[3].status === 'fulfilled') {
    mineCount.value = numberValue(results[3].value.total)
  } else {
    failed += 1
    firstError = firstError || results[3].reason
  }

  if (results[4].status === 'fulfilled') {
    ccCount.value = numberValue(results[4].value.count)
  } else {
    failed += 1
    firstError = firstError || results[4].reason
  }

  if (results[5].status === 'fulfilled') {
    draftCount.value = numberValue(results[5].value.total)
  } else {
    failed += 1
    firstError = firstError || results[5].reason
  }

  if (failed === results.length) {
    failedAll.value = true
    errorText.value = describeRequestError(firstError, '流程数据加载失败，请稍后重试').text
  } else if (failed > 0) {
    partialError.value = true
  }
  loading.value = false
}

async function refreshHome() {
  refreshing.value = true
  await loadHome()
  refreshing.value = false
}

onMounted(loadHome)
</script>

<style scoped lang="scss">
.flow-home {
  padding-bottom: calc(var(--edop-safe-area-bottom) + 64px);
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

/* 概览卡：surface-1 卡片包裹（对齐 flow-v1.html .card > .kpi3） */
.overview-card {
  margin-top: var(--edop-section-gap);
}

.overview .stat-icon {
  display: none;
}

/* 待办数字用语义警示色（对齐 flow-v1.html .kpi-num.t-warning） */
.overview .stat-value.t-warning {
  color: var(--edop-color-warning);
}

.overview {
  display: flex;
  padding: var(--edop-space-8) 0;
}

.stat-item {
  display: flex;
  flex: 1;
  flex-direction: column;
  align-items: center;
  gap: 6px;
  min-width: 0;
  padding: 0 4px;
  font-family: inherit;
  background: none;
  border: none;
}

.stat-item:active {
  opacity: 0.86;
}

.stat-item.divided {
  border-left: 1px solid var(--edop-dark-border-weak);
}

.stat-icon {
  display: flex;
  align-items: center;
  justify-content: center;
  width: 36px;
  height: 36px;
  border-radius: var(--edop-radius-12);
}

.stat-value {
  font-size: 24px;
  font-weight: 600;
  line-height: 1.1;
  color: var(--edop-text-on-dark);
  font-variant-numeric: tabular-nums;
}

.stat-label {
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
}

.section {
  margin-top: var(--edop-section-gap);
}

.section-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-bottom: var(--edop-section-gap);
}

.section-title {
  margin: 0;
  font-size: var(--edop-font-size-16);
  font-weight: 600;
  color: var(--edop-text-on-dark);
}

.section-more {
  display: inline-flex;
  align-items: center;
  gap: 2px;
  padding: 0;
  font-family: inherit;
  font-size: var(--edop-font-size-12);
  color: var(--edop-text-on-dark-3);
  background: none;
  border: none;
}

.todo-panel {
  padding: 0 var(--edop-page-x) var(--edop-card-gap);
}

.todo-row {
  display: flex;
  align-items: center;
  gap: var(--edop-space-12);
  width: 100%;
  padding: 7px 0;
  font-family: inherit;
  text-align: left;
  background: none;
  border: none;
}

.todo-row + .todo-row {
  border-top: 1px solid var(--edop-dark-border-weak);
}

.todo-row:active {
  opacity: 0.85;
}

.todo-main {
  display: flex;
  flex: 1;
  flex-direction: column;
  gap: 5px;
  min-width: 0;
}

.todo-title-row {
  display: flex;
  align-items: center;
  gap: 6px;
  min-width: 0;
}

.todo-title {
  overflow: hidden;
  flex: 1;
  font-size: var(--edop-font-size-13);
  font-weight: 500;
  color: var(--edop-text-on-dark);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.todo-meta {
  overflow: hidden;
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.todo-side {
  display: flex;
  flex: none;
  flex-direction: column;
  align-items: flex-end;
  gap: 4px;
}

.todo-time {
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
  font-variant-numeric: tabular-nums;
}

.todo-user {
  max-width: 76px;
  overflow: hidden;
  font-size: 11px;
  color: var(--edop-text-on-dark-2);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.todo-more {
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 3px;
  width: 100%;
  padding: 11px 0;
  font-family: inherit;
  font-size: var(--edop-font-size-12);
  color: var(--edop-color-primary-lift);
  background: none;
  border: none;
  border-top: 1px solid var(--edop-dark-border-weak);
}

.todo-more:active {
  opacity: 0.8;
}

.todo-empty {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 8px;
  padding: var(--edop-space-8) 0;
  color: var(--edop-text-on-dark-4);
}

.todo-empty p {
  margin: 0;
  font-size: var(--edop-font-size-12);
}

.todo-failed {
  width: 100%;
  padding: var(--edop-space-8) 0;
  font-family: inherit;
  font-size: var(--edop-font-size-12);
  color: var(--edop-color-warning);
  background: none;
  border: none;
}

.entry-panel {
  padding: 0 var(--edop-page-x) var(--edop-card-gap);
}

.entry-row {
  display: flex;
  align-items: center;
  gap: var(--edop-space-12);
  width: 100%;
  padding: 12px 0;
  font-family: inherit;
  text-align: left;
  background: none;
  border: none;
}

.entry-row + .entry-row {
  border-top: 1px solid var(--edop-dark-border-weak);
}

.entry-icon {
  display: flex;
  flex: none;
  align-items: center;
  justify-content: center;
  width: 36px;
  height: 36px;
  border-radius: var(--edop-radius-12);
}

.entry-main {
  display: flex;
  flex: 1;
  flex-direction: column;
  gap: 3px;
  min-width: 0;
}

.entry-title {
  font-size: var(--edop-font-size-13);
  font-weight: 500;
  color: var(--edop-text-on-dark);
}

.entry-desc {
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
}

.entry-count {
  font-size: 18px;
  font-weight: 600;
  color: var(--edop-text-on-dark);
  font-variant-numeric: tabular-nums;
}

.entry-arrow {
  flex: none;
  color: var(--edop-text-on-dark-4);
}

/* ========== 设计基线 V1 对齐（design-preview/flow-v1.html） ========== */
.flow-home .edop-panel {
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-card);
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);
  overflow: hidden;
}

.stat-item {
  gap: 3px;
  position: relative;
  transition: transform var(--edop-duration) var(--edop-ease);
}

.stat-item:active {
  transform: scale(0.96);
}

.stat-item.divided {
  border-left: none;
}

.stat-item.divided::before {
  content: '';
  position: absolute;
  top: 50%;
  left: 0;
  width: 1px;
  height: 28px;
  background: rgba(255, 255, 255, 0.1);
  transform: translateY(-50%);
}

.stat-value {
  font-size: var(--edop-font-2xl);
  line-height: 1.1;
}

.stat-label {
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
}

/* 面板头：g-bar + 标题 + 副标题 */
.edop-panel-head {
  gap: var(--edop-card-gap);
  padding: var(--edop-card-pad) var(--edop-card-pad);
  border-bottom: 1px solid rgba(255, 255, 255, 0.1);
}

.section-title {
  display: inline-flex;
  align-items: center;
  gap: var(--edop-card-gap);
  font-size: var(--edop-font-md);
  font-weight: 500;
  line-height: 1.2;
}

.section-title::before {
  content: '';
  flex: none;
  width: 3px;
  height: 14px;
  border-radius: 2px;
  background: var(--edop-color-success);
}

.entry-panel .section-title::before {
  background: var(--edop-color-primary);
}

.section-more {
  color: var(--edop-color-primary-lift);
}

/* 待办行 */
.todo-panel {
  padding: 0 var(--edop-card-pad) var(--edop-card-gap);
}

.todo-row {
  gap: var(--edop-space-8);
  padding: var(--edop-card-pad) 0;
  transition: background var(--edop-duration) var(--edop-ease);
}

.todo-row:active {
  background: rgba(255, 255, 255, 0.035);
}

.todo-title {
  font-size: var(--edop-font-base);
  line-height: 1.3;
}

.todo-meta {
  margin-top: 3px;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-2);
}

.todo-time {
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
}

.todo-user {
  margin-top: 3px;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-2);
}

.todo-more {
  height: 36px;
  padding: 0;
  font-size: var(--edop-font-sm);
  color: var(--edop-color-primary-lift);
}

/* 入口行 */
.entry-panel {
  padding: 0 var(--edop-card-pad) var(--edop-card-gap);
}

.entry-row {
  gap: var(--edop-space-8);
  padding: var(--edop-card-pad) 0;
  transition: background var(--edop-duration) var(--edop-ease);
}

.entry-row:active {
  background: rgba(255, 255, 255, 0.035);
}

.entry-row + .entry-row {
  border-top: 1px solid var(--edop-dark-border-weak);
}

.entry-icon {
  width: 32px;
  height: 32px;
  border-radius: 9px;
}

.entry-title {
  font-size: var(--edop-font-base);
  line-height: 1.3;
}

.entry-desc {
  margin-top: 2px;
  font-size: var(--edop-font-xs);
  color: var(--edop-text-3);
}

.entry-count {
  font-size: var(--edop-font-sm);
  font-weight: 400;
  color: var(--edop-text-2);
}

.entry-arrow {
  color: rgba(255, 255, 255, 0.25);
}
</style>
