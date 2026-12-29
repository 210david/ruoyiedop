<template>
  <div class="workbench edop-dark-page">
    <!-- Hero 卡片：问候头部 + 数据概览一体化（对齐参考稿顶部渐变卡片版式） -->
    <section class="hero-card">
      <span class="hero-glow" aria-hidden="true"></span>
      <header class="wb-head">
        <div class="wb-user">
          <div class="avatar">
            <img v-if="userStore.avatar" :src="userStore.avatar" alt="用户头像" />
            <span v-else>{{ avatarText }}</span>
          </div>
          <div class="wb-user-text">
            <p class="wb-greeting">{{ greeting }}</p>
            <h1 class="wb-name">{{ displayName }}</h1>
            <p class="wb-date">{{ dateText }}</p>
          </div>
        </div>
        <button type="button" class="bell-btn edop-icon-btn edop-icon-btn--lg" aria-label="消息中心" @click="router.push('/messages')">
          <van-icon name="bell" size="20" />
          <span v-if="notice.unreadCount" class="bell-badge">
            {{ notice.unreadCount > 99 ? '99+' : notice.unreadCount }}
          </span>
        </button>
      </header>

      <div class="hero-divider" aria-hidden="true"></div>

      <section class="overview">
        <AppState v-if="statsLoading" type="loading" text="加载统计数据" />
        <AppState v-else-if="statsFailed" type="error" :text="statsErrorText" @retry="loadOverview" />
        <template v-else>
          <!-- 四项指标一行均分（卡片渐变底保留） -->
          <div class="hero-stats">
            <div
              v-for="(stat, index) in overviewStats"
              :key="stat.key"
              class="stat-item"
              :class="{ divided: index > 0, 'is-alert': stat.key === 'alarm' }"
            >
              <span class="stat-value">{{ stat.value }}</span>
              <span class="stat-label">{{ stat.label }}</span>
            </div>
          </div>
          <p v-if="statsPartial" class="stats-partial">部分统计加载失败</p>
        </template>
      </section>
    </section>

    <!-- 双页签：待办提醒 / 常用应用（页签与内容一体化单卡） -->
    <section class="section">
      <div class="home-panel edop-panel">
        <header class="edop-panel-head home-panel-head">
          <div class="home-tabs">
            <button
              type="button"
              class="home-tab"
              :class="{ active: homeTab === 'alerts' }"
              @click="homeTab = 'alerts'"
            >
              待办提醒
            </button>
            <button
              type="button"
              class="home-tab"
              :class="{ active: homeTab === 'apps' }"
              @click="homeTab = 'apps'"
            >
              常用应用
            </button>
          </div>
          <button
            v-if="homeTab === 'alerts'"
            type="button"
            class="section-more"
            @click="openEditor"
          >
            <van-icon name="edit" size="12" />
            编辑
          </button>
          <button
            v-else
            type="button"
            class="section-more"
            @click="router.push('/apps/settings')"
          >
            <van-icon name="setting-o" size="12" />
            设置
          </button>
        </header>

        <!-- 待办提醒角标格 -->
        <div v-show="homeTab === 'alerts'" class="alert-grid">
          <AppState v-if="statsLoading" type="loading" text="加载待办统计" />
          <template v-else>
            <button
              v-for="card in alertCards"
              :key="card.id"
              type="button"
              class="alert-tile"
              :class="{ zero: !card.count }"
              @click="router.push(card.target)"
            >
              <span class="tile-ico">
                <TileIcon :name="card.icon" />
                <span v-if="card.count" class="alert-badge">
                  {{ card.count > 99 ? '99+' : card.count }}
                </span>
              </span>
              <span class="alert-name">{{ card.label }}</span>
            </button>
          </template>
        </div>

        <!-- 常用应用（按收藏 + 频次个性化） -->
        <div v-show="homeTab === 'apps'" class="alert-grid">
          <button
            v-for="app in favoriteApps"
            :key="app.key"
            type="button"
            class="alert-tile"
            @click="visitApp(app)"
          >
            <span class="tile-ico">
              <TileIcon :name="app.icon" />
            </span>
            <span class="alert-name">{{ app.name }}</span>
          </button>
          <div v-if="!favoriteApps.length" class="fav-empty">
            <van-icon name="star-o" size="22" />
            <p>还没有常用应用</p>
            <button type="button" class="fav-empty-btn edop-btn edop-btn--xs edop-btn--tonal" @click="router.push('/apps/settings')">
              去添加
            </button>
          </div>
        </div>
      </div>
    </section>

    <!-- 待办流程预览（标题与操作入卡；流程模块未启用时整块隐藏） -->
    <section v-if="appModulesStore.isGroupEnabled('flow')" class="section">
      <div class="todo-panel edop-panel">
        <header class="edop-panel-head">
          <h2 class="section-title">待办流程</h2>
          <button
            v-if="flowStore.todoCount"
            type="button"
            class="section-more"
            @click="router.push('/workflow')"
          >
            全部 {{ flowStore.todoCount }} 条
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
            <span class="todo-ico">
              <van-icon name="todo-list-o" size="17" />
            </span>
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
          <button
            v-if="flowStore.todoCount > todoRows.length"
            type="button"
            class="todo-more"
            @click="router.push('/workflow')"
          >
            还有 {{ flowStore.todoCount - todoRows.length }} 条待办，点击查看全部
            <van-icon name="arrow" size="11" />
          </button>
        </template>
        <button v-else-if="todoFailed" type="button" class="todo-failed" @click="loadTodoPreview">
          待办加载失败，点击重试
        </button>
        <div v-else class="todo-empty">
          <van-icon name="passed" size="22" />
          <p>暂无待办</p>
        </div>
      </div>
    </section>

    <van-popup v-model:show="editOpen" position="bottom" round class="wms-sheet-popup">
      <div class="wms-sheet">
        <div class="sheet-head">
          <span class="sheet-title">编辑待办提醒</span>
          <span class="sheet-count">{{ draftIds.length }}/{{ ALERT_CANDIDATES.length }}</span>
        </div>
        <p class="edit-tip">长按图标拖动排序，勾选展示在首页，配置保存在本机</p>
        <div ref="editGridRef" class="edit-grid">
          <button
            v-for="candidate in draftCandidates"
            :key="candidate.id"
            type="button"
            class="edit-cell"
            :class="{ checked: draftIds.includes(candidate.id) }"
            @click="toggleDraft(candidate.id)"
          >
            <span
              class="alert-icon"
              :style="{
                color: tonePalette[candidate.tone].color,
                background: tonePalette[candidate.tone].bg
              }"
            >
              <van-icon :name="candidate.icon" size="22" />
            </span>
            <span class="alert-name">{{ candidate.label }}</span>
            <span class="check-mark">
              <van-icon name="success" size="12" />
            </span>
          </button>
        </div>
        <div class="edit-actions">
          <button type="button" class="edit-btn edop-btn edop-btn--md edop-btn--ghost" @click="resetDraft">恢复默认</button>
          <button type="button" class="edit-btn edop-btn edop-btn--md edop-btn--primary" @click="saveDraft">完成</button>
        </div>
      </div>
    </van-popup>
  </div>
</template>

<script setup lang="ts">
import { computed, nextTick, onBeforeUnmount, onMounted, ref, watch } from 'vue'
import { useRouter } from 'vue-router'
import { showToast } from 'vant'
import type Sortable from 'sortablejs'
import AppState from '@/components/base/AppState.vue'
import TileIcon from '@/components/base/TileIcon.vue'
import useUserStore from '@/store/modules/user'
import useNoticeStore from '@/store/modules/notice'
import useFlowStore from '@/store/modules/flow'
import useFavoritesStore from '@/store/modules/favorites'
import useAppModulesStore from '@/store/modules/appModules'
import type { Tone } from '@/mock/workbench'
import { tonePalette } from '@/utils/tone'
import { findApp, type AppConfig } from '@/config/apps'
import {
  listInbound,
  listOutbound,
  listMoveOrders,
  listStockTakes,
  getStockAlertSummary
} from '@/api/wms'
import { countInspectionStatus, countWorkOrderStatus, listPmPlans } from '@/api/dms'
import { listTodoTasks, type FlowTaskRow } from '@/api/flow'
import { dictOf, formatFlowTime, urgencyMap } from '@/views/flow/dict'
import { describeRequestError } from '@/utils/request'

interface StatItem {
  key: string
  label: string
  value: number
  tone: Tone
}

const router = useRouter()
const userStore = useUserStore()
const notice = useNoticeStore()
const flowStore = useFlowStore()
const favoritesStore = useFavoritesStore()
const appModulesStore = useAppModulesStore()

const statsLoading = ref(true)
const statsFailed = ref(false)
const statsPartial = ref(false)
const statsErrorText = ref('统计数据加载失败，请稍后重试')
const statValues = ref<Record<string, number>>({})

/* ==================== 双页签 ==================== */

const homeTab = ref<'alerts' | 'apps'>('alerts')

/** 常用应用：按收藏 + 频次排序；未启用模块（客户差异）不展示 */
const favoriteApps = computed<AppConfig[]>(() =>
  favoritesStore.sortedFavoriteKeys
    .map((key) => findApp(key))
    .filter((app): app is AppConfig => !!app)
    .filter((app) => appModulesStore.isAppEnabled(app.key))
)

function visitApp(app: AppConfig) {
  favoritesStore.recordVisit(app.key)
  router.push(app.path)
}

/* ==================== 待办提醒 ==================== */

interface AlertCandidate {
  id: string
  label: string
  icon: string
  tone: Tone
  /** statValues 中的计数字段 */
  stat: string
  target: string
}

/** 候选待办入口：仅保留能取到真实统计的项 */
const ALERT_CANDIDATES: AlertCandidate[] = [
  { id: 'receive', label: '待收货', icon: 'logistics', tone: 'warning', stat: 'receive', target: '/wms/inbound?status=1' },
  { id: 'shelf', label: '待上架', icon: 'bars', tone: 'primary', stat: 'shelf', target: '/wms/inbound?status=2' },
  { id: 'pick', label: '待拣货', icon: 'bag-o', tone: 'warning', stat: 'pick', target: '/wms/outbound?status=1' },
  { id: 'stocktake', label: '待盘点', icon: 'records', tone: 'warning', stat: 'stocktake', target: '/wms/stocktake?status=0' },
  { id: 'move', label: '待调拨审批', icon: 'exchange', tone: 'warning', stat: 'move', target: '/wms/move?status=0' },
  { id: 'check', label: '待点检', icon: 'calendar-o', tone: 'primary', stat: 'inspect', target: '/dms/inspection' },
  { id: 'pm', label: '待保养', icon: 'clock-o', tone: 'warning', stat: 'pm', target: '/dms/pm' },
  { id: 'repair', label: '待维修', icon: 'setting-o', tone: 'danger', stat: 'repairNew', target: '/dms/workorder?status=0' },
  { id: 'flow', label: '待审批', icon: 'guide-o', tone: 'success', stat: 'flow', target: '/workflow' }
]

// 默认展示全部待办入口，按每排 5 个排成两排
const DEFAULT_ALERT_IDS = ['receive', 'shelf', 'pick', 'stocktake', 'move', 'check', 'pm', 'repair', 'flow']
// 旧版默认仅 5 项（单排），用于老配置自动升级为两排默认
const LEGACY_DEFAULT_ALERT_IDS = ['receive', 'pick', 'stocktake', 'repair', 'flow']
const ALERT_CONFIG_KEY = 'edop-home-alert-cards'

interface AlertConfig {
  /** 全部候选的展示顺序（编辑弹层可拖拽排序） */
  order: string[]
  /** 勾选展示在首页的候选 id */
  selected: string[]
}

const ALL_ALERT_IDS = ALERT_CANDIDATES.map((item) => item.id)

function normalizeSelected(selected: string[]): string[] {
  if (!selected.length) return [...DEFAULT_ALERT_IDS]
  // 未自定义过的旧版默认 5 项自动升级为全部 9 项（两排）
  if (
    selected.length === LEGACY_DEFAULT_ALERT_IDS.length &&
    LEGACY_DEFAULT_ALERT_IDS.every((id) => selected.includes(id))
  ) {
    return [...DEFAULT_ALERT_IDS]
  }
  return selected
}

function loadAlertConfig(): AlertConfig {
  const defaultOrder = [...ALL_ALERT_IDS]
  try {
    const raw = localStorage.getItem(ALERT_CONFIG_KEY)
    if (!raw) return { order: defaultOrder, selected: [...DEFAULT_ALERT_IDS] }
    const parsed = JSON.parse(raw)
    // 旧版格式：仅存勾选列表
    if (Array.isArray(parsed)) {
      const selected = normalizeSelected([
        ...new Set(parsed.filter((id) => ALL_ALERT_IDS.includes(id)))
      ])
      return {
        order: defaultOrder,
        selected
      }
    }
    const order: string[] = (parsed?.order || []).filter((id: string) =>
      ALL_ALERT_IDS.includes(id)
    )
    const selected: string[] = normalizeSelected(
      (parsed?.selected || []).filter((id: string) => ALL_ALERT_IDS.includes(id))
    )
    return {
      // 新增候选兜底补齐
      order: [...order, ...defaultOrder.filter((id) => !order.includes(id))],
      selected
    }
  } catch {
    return { order: defaultOrder, selected: [...DEFAULT_ALERT_IDS] }
  }
}

const initialAlertConfig = loadAlertConfig()
const currentAlertOrder = ref<string[]>([...initialAlertConfig.order])
const selectedIds = ref<string[]>(
  currentAlertOrder.value.filter((id) => initialAlertConfig.selected.includes(id))
)
const editOpen = ref(false)

// 编辑弹层草稿：order 为全部候选展示顺序（拖拽排序），draftIds 为勾选集合
const draftOrder = ref<string[]>([])
const draftIds = ref<string[]>([])

const draftCandidates = computed(() =>
  draftOrder.value
    .map((id) => ALERT_CANDIDATES.find((item) => item.id === id))
    .filter((item): item is AlertCandidate => !!item)
    .filter((item) => isCandidateEnabled(item.target))
)

const editGridRef = ref<HTMLElement | null>(null)
let sortableInstance: Sortable | null = null

async function setupSortable() {
  if (!editGridRef.value) return
  // 按需加载拖拽库，避免增大首页首屏体积
  const SortableCtor = (await import('sortablejs')).default
  sortableInstance?.destroy()
  sortableInstance = SortableCtor.create(editGridRef.value, {
    animation: 160,
    // 触摸长按 250ms 进入拖动，鼠标按下移动即拖（纯点击不受影响）
    delay: 250,
    delayOnTouchOnly: true,
    // 长按等待期的抖动容差（Sortable 默认 = devicePixelRatio ≈ 2px，真机手指微抖即取消，
    // 表现为「有时完全拖不动」）：8px 内不取消，快速滑动（滚动意图）仍正常让路
    touchStartThreshold: 8,
    // 拖动启动后的移动阈值（混合输入保护）
    fallbackTolerance: 6,
    // 统一使用 fallback 拖拽，触摸与鼠标行为一致
    forceFallback: true,
    fallbackClass: 'drag-clone',
    chosenClass: 'drag-chosen',
    ghostClass: 'drag-ghost',
    onEnd(evt) {
      const { oldIndex, newIndex, item, from } = evt
      if (oldIndex === undefined || newIndex === undefined || oldIndex === newIndex) return
      // 先把 DOM 恢复到拖动前顺序，再由 Vue 按数组重渲染，避免与 diff 冲突
      from.removeChild(item)
      const refNode = from.children[oldIndex]
      from.insertBefore(item, refNode ?? null)
      const moved = draftOrder.value.splice(oldIndex, 1)[0]
      draftOrder.value.splice(newIndex, 0, moved)
    }
  })
}

function teardownSortable() {
  sortableInstance?.destroy()
  sortableInstance = null
}

watch(editOpen, (open) => {
  if (open) nextTick(setupSortable)
  else teardownSortable()
})

onBeforeUnmount(teardownSortable)

function openEditor() {
  draftOrder.value = [...currentAlertOrder.value]
  draftIds.value = [...selectedIds.value]
  editOpen.value = true
}

function toggleDraft(id: string) {
  const index = draftIds.value.indexOf(id)
  if (index >= 0) {
    if (draftIds.value.length <= 1) {
      showToast('至少保留 1 个待办入口')
      return
    }
    draftIds.value.splice(index, 1)
  } else {
    if (draftIds.value.length >= ALERT_CANDIDATES.length) return
    draftIds.value.push(id)
  }
}

function saveDraft() {
  // 勾选结果按拖拽后的候选顺序排列
  currentAlertOrder.value = [...draftOrder.value]
  selectedIds.value = currentAlertOrder.value.filter((id) => draftIds.value.includes(id))
  const config: AlertConfig = { order: currentAlertOrder.value, selected: selectedIds.value }
  localStorage.setItem(ALERT_CONFIG_KEY, JSON.stringify(config))
  editOpen.value = false
}

function resetDraft() {
  draftOrder.value = [...ALL_ALERT_IDS]
  draftIds.value = [...DEFAULT_ALERT_IDS]
}

const alertCards = computed(() =>
  selectedIds.value
    .map((id) => ALERT_CANDIDATES.find((item) => item.id === id))
    .filter((item): item is AlertCandidate => !!item)
    .filter((item) => isCandidateEnabled(item.target))
    .map((item) => ({ ...item, count: statValues.value[item.stat] ?? 0 }))
)

/** 待办入口按所属模块开关过滤（未启用模块的入口不展示） */
function isCandidateEnabled(target: string): boolean {
  const moduleKey = appModulesStore.moduleKeyOfPath(target)
  return !moduleKey || appModulesStore.isGroupEnabled(moduleKey)
}

/* ==================== 用户信息 ==================== */

const displayName = computed(() => userStore.nickName || userStore.name || 'EDOP 用户')
const avatarText = computed(() =>
  (userStore.nickName || userStore.name || 'E').slice(0, 1).toUpperCase()
)

const greeting = computed(() => {
  const hour = new Date().getHours()
  if (hour < 6) return '夜深了'
  if (hour < 12) return '上午好'
  if (hour < 18) return '下午好'
  return '晚上好'
})

const dateText = computed(() => {
  const now = new Date()
  const weeks = ['日', '一', '二', '三', '四', '五', '六']
  const month = String(now.getMonth() + 1).padStart(2, '0')
  const day = String(now.getDate()).padStart(2, '0')
  return `${now.getFullYear()}.${month}.${day} 星期${weeks[now.getDay()]}`
})

/* ==================== 数据概览 ==================== */

const overviewStats = computed<StatItem[]>(() => [
  { key: 'pending', label: '待处理', value: statValues.value.pending ?? 0, tone: 'primary' },
  { key: 'doing', label: '进行中', value: statValues.value.doing ?? 0, tone: 'warning' },
  { key: 'done', label: '已完成', value: statValues.value.done ?? 0, tone: 'success' },
  { key: 'alarm', label: '预警', value: statValues.value.alarm ?? 0, tone: 'danger' }
])

function num(value: unknown) {
  const parsed = Number(value)
  return Number.isFinite(parsed) ? parsed : 0
}

function today() {
  const now = new Date()
  const month = String(now.getMonth() + 1).padStart(2, '0')
  const day = String(now.getDate()).padStart(2, '0')
  return `${now.getFullYear()}-${month}-${day}`
}

/** 数据概览 + 待办提醒统计：对接各模块统计/分页接口（未启用模块的请求直接跳过） */
async function loadOverview() {
  statsLoading.value = true
  statsFailed.value = false
  statsPartial.value = false
  // 先确保模块清单就绪（有缓存，通常瞬时返回）
  await appModulesStore.ensureLoaded()

  // 统计类接口失败静默降级：不弹全局错误，卡片显示占位值 + 局部提示
  const QUIET = { suppressError: true } as const
  const wmsOn = appModulesStore.isGroupEnabled('wms')
  const dmsOn = appModulesStore.isGroupEnabled('dms')
  const flowOn = appModulesStore.isGroupEnabled('flow')
  if (flowOn) flowStore.refreshTodoCount()

  interface StatTask {
    keys: string[]
    promise: Promise<unknown> | null
    apply(value: unknown, values: Record<string, number>): void
  }
  const tasks: StatTask[] = [
    {
      keys: ['receive'],
      promise: wmsOn ? listInbound({ pageNum: 1, pageSize: 1, status: '1' }, QUIET) : null,
      apply: (res, values) => {
        const r = res as PromiseSettledResult<{ total?: number }>
        if (r.status === 'fulfilled') values.receive = num(r.value.total)
      }
    },
    {
      keys: ['pick'],
      promise: wmsOn ? listOutbound({ pageNum: 1, pageSize: 1, status: '1' }, QUIET) : null,
      apply: (res, values) => {
        const r = res as PromiseSettledResult<{ total?: number }>
        if (r.status === 'fulfilled') values.pick = num(r.value.total)
      }
    },
    {
      keys: ['inspect'],
      promise: dmsOn ? countInspectionStatus(QUIET) : null,
      apply: (res, values) => {
        const r = res as PromiseSettledResult<{ data?: Record<string, unknown> }>
        if (r.status === 'fulfilled') {
          const map = r.value.data || {}
          values.inspect = num(map['0']) + num(map['1'])
        }
      }
    },
    {
      keys: ['pm'],
      promise: dmsOn
        ? listPmPlans(
            {
              pageNum: 1,
              pageSize: 1,
              status: '0',
              params: { endNextExecuteTime: today() }
            },
            QUIET
          )
        : null,
      apply: (res, values) => {
        const r = res as PromiseSettledResult<{ total?: number }>
        if (r.status === 'fulfilled') values.pm = num(r.value.total)
      }
    },
    {
      keys: ['repairNew', 'doing', 'done'],
      promise: dmsOn ? countWorkOrderStatus(QUIET) : null,
      apply: (res, values) => {
        const r = res as PromiseSettledResult<{ data?: Record<string, unknown> }>
        if (r.status === 'fulfilled') {
          const map = r.value.data || {}
          values.repairNew = num(map['0'])
          values.doing = num(map['1']) + num(map['2']) + num(map['3']) + num(map['7'])
          values.done = num(map['4']) + num(map['5'])
        }
      }
    },
    {
      keys: ['alarm'],
      promise: wmsOn ? getStockAlertSummary(QUIET) : null,
      apply: (res, values) => {
        const r = res as PromiseSettledResult<{ data?: { alertType: string; count: number }[] }>
        if (r.status === 'fulfilled') {
          const summary = (r.value.data || []) as { alertType: string; count: number }[]
          values.alarm = (Array.isArray(summary) ? summary : []).reduce(
            (sum, item) => sum + num(item.count),
            0
          )
        }
      }
    },
    {
      keys: ['shelf'],
      promise: wmsOn ? listInbound({ pageNum: 1, pageSize: 1, status: '2' }, QUIET) : null,
      apply: (res, values) => {
        const r = res as PromiseSettledResult<{ total?: number }>
        if (r.status === 'fulfilled') values.shelf = num(r.value.total)
      }
    },
    {
      keys: ['stocktake'],
      promise: wmsOn ? listStockTakes({ pageNum: 1, pageSize: 1, status: '0' }, QUIET) : null,
      apply: (res, values) => {
        const r = res as PromiseSettledResult<{ total?: number }>
        if (r.status === 'fulfilled') values.stocktake = num(r.value.total)
      }
    },
    {
      keys: ['move'],
      promise: wmsOn ? listMoveOrders({ pageNum: 1, pageSize: 1, status: '0' }, QUIET) : null,
      apply: (res, values) => {
        const r = res as PromiseSettledResult<{ total?: number }>
        if (r.status === 'fulfilled') values.move = num(r.value.total)
      }
    }
  ]

  const executed = tasks.filter((task) => task.promise !== null)
  const results = await Promise.allSettled(executed.map((task) => task.promise as Promise<unknown>))

  const values: Record<string, number> = {}
  let failed = 0

  executed.forEach((task, index) => {
    const result = results[index]
    if (result.status === 'fulfilled') {
      task.apply(result, values)
    } else {
      failed += 1
    }
  })

  values.pending =
    (values.receive || 0) + (values.pick || 0) + (values.inspect || 0) + (values.pm || 0) + (values.repairNew || 0)
  values.flow = flowOn ? flowStore.todoCount : 0

  statValues.value = values
  if (executed.length > 0 && failed === executed.length) {
    statsFailed.value = true
    statsErrorText.value = describeRequestError(
      results.find((item) => item.status === 'rejected')?.reason,
      '统计数据加载失败，请稍后重试'
    ).text
  } else if (failed > 0) {
    statsPartial.value = true
  }
  statsLoading.value = false
}

/* ==================== 待办流程预览 ==================== */

const TODO_PREVIEW_COUNT = 3

const todoRows = ref<FlowTaskRow[]>([])
const todoFailed = ref(false)

function tagStyle(meta: { tone: Tone }) {
  return { color: tonePalette[meta.tone].color, background: tonePalette[meta.tone].bg }
}

function openTask(row: FlowTaskRow) {
  // 退回待办与普通待办同口径进办理页（可同意/驳回，与 PC 一致）
  router.push({
    path: `/flow/task/${row.taskId}`,
    query: { instanceId: row.instanceId }
  })
}

async function loadTodoPreview() {
  // 流程模块未启用时不请求待办列表
  if (!appModulesStore.isGroupEnabled('flow')) {
    todoRows.value = []
    return
  }
  todoFailed.value = false
  try {
    const result = await listTodoTasks({ pageNum: 1, pageSize: TODO_PREVIEW_COUNT })
    todoRows.value = result.rows || []
  } catch {
    todoFailed.value = true
  }
}

onMounted(async () => {
  // 先取模块清单（缓存后瞬时），再按开关加载各区块
  await appModulesStore.ensureLoaded()
  loadOverview()
  loadTodoPreview()
  notice.refreshUnread()
})
</script>

<style scoped lang="scss">
.workbench {
  padding: calc(var(--edop-safe-area-top) + 4px) var(--edop-page-x)
    calc(var(--edop-safe-area-bottom) + 64px);
}

/* ==================== Hero 卡片（问候 + 数据概览一体化） ==================== */

.hero-card {
  position: relative;
  margin-top: 0;
  padding: var(--edop-space-10) var(--edop-space-12) var(--edop-space-6);
  overflow: hidden;
  /* 整卡柔光：品牌色径向光晕 + 表面实色（对齐曜石设计稿 .hero-card） */
  background:
    radial-gradient(130% 120% at 6% -8%, rgba(110, 159, 232, 0.2) 0%, rgba(110, 159, 232, 0) 58%),
    var(--edop-surface-1);
  border: 1px solid rgba(110, 159, 232, 0.22);
  border-radius: var(--edop-radius-card);
  box-shadow: 0 10px 28px rgba(4, 10, 24, 0.45);
}

/* 右上角品牌光晕（对齐参考稿渐变卡片的氛围光） */
.hero-glow {
  position: absolute;
  top: -60px;
  right: -48px;
  width: 190px;
  height: 190px;
  pointer-events: none;
  background: radial-gradient(circle, rgba(110, 159, 232, 0.28) 0%, rgba(110, 159, 232, 0) 70%);
  border-radius: 50%;
}

.hero-divider {
  height: 1px;
  margin: var(--edop-space-10) calc(-1 * var(--edop-space-12)) var(--edop-space-8);
  background: linear-gradient(90deg, rgba(110, 159, 232, 0.05) 0%, rgba(110, 159, 232, 0.28) 50%, rgba(110, 159, 232, 0.05) 100%);
}

.wb-head {
  position: relative;
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: var(--edop-space-12);
}

.wb-user {
  display: flex;
  align-items: center;
  gap: var(--edop-space-12);
  min-width: 0;
}

.avatar {
  display: flex;
  flex: none;
  align-items: center;
  justify-content: center;
  width: 40px;
  height: 40px;
  overflow: hidden;
  font-size: 16px;
  font-weight: 600;
  color: var(--edop-color-primary-lift);
  background: linear-gradient(145deg, var(--edop-color-primary-lift) 0%, var(--edop-color-primary-dark-2) 100%);
  border: 1px solid rgba(255, 255, 255, 0.16);
  border-radius: var(--edop-radius-circle);
}

.avatar img {
  width: 100%;
  height: 100%;
  object-fit: cover;
}

.wb-user-text {
  min-width: 0;
}

.wb-greeting {
  margin: 0 0 2px;
  font-size: var(--edop-font-size-12);
  color: var(--edop-text-on-dark-3);
}

.wb-name {
  margin: 0;
  overflow: hidden;
  font-size: 20px;
  font-weight: 600;
  line-height: var(--edop-line-height-tight);
  color: var(--edop-text-1);
  letter-spacing: 0.2px;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.wb-date {
  margin: var(--edop-space-4) 0 0;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
  font-variant-numeric: tabular-nums;
}

.bell-btn {
  /* 尺寸与按压态由 edop-icon-btn--lg 提供；徽标需要相对定位 */
  position: relative;
}

.bell-badge {
  position: absolute;
  top: -6px;
  right: -6px;
  min-width: 18px;
  height: 18px;
  padding: 0 4px;
  font-size: var(--edop-font-xs);
  font-weight: 600;
  line-height: 1;
  display: grid;
  place-items: center;
  color: var(--edop-text-1);
  background: var(--edop-color-danger);
  border: 2px solid var(--edop-dark-bg);
  border-radius: 9px;
  font-variant-numeric: tabular-nums;
}

.overview {
  position: relative;
}

/* 指标行：四格均分 + 细分隔线 */
.hero-stats {
  display: flex;
  padding: var(--edop-space-4) 0 var(--edop-space-2);
}

.stat-item {
  display: flex;
  flex: 1;
  flex-direction: column;
  align-items: center;
  gap: 4px;
  min-width: 0;
}

.stat-item.divided {
  border-left: 1px solid var(--edop-dark-border-weak);
}

.stat-value {
  font-size: var(--edop-font-2xl);
  font-weight: 600;
  line-height: 1.15;
  color: var(--edop-text-1);
  font-variant-numeric: tabular-nums;
}

.stat-label {
  margin-top: 5px;
  font-size: var(--edop-font-sm);
  line-height: 1.2;
  color: var(--edop-text-3);
}

/* 预警项：数字与标签同用警示色（对齐设计稿 .kpi-item.is-alert） */
.stat-item.is-alert .stat-value {
  color: var(--edop-color-danger);
}

.stat-item.is-alert .stat-label {
  color: rgba(228, 131, 117, 0.82);
}

.stats-partial {
  /* 独占一行放在统计值下方，避免与「预警」数字重叠 */
  flex-basis: 100%;
  margin: 0;
  padding: 4px var(--edop-space-12) 0;
  text-align: right;
  font-size: 9px;
  color: var(--edop-color-warning);
  opacity: 0.8;
}

.section {
  margin-top: var(--edop-section-gap);
}

.section-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-bottom: var(--edop-space-8);
}

.section-title {
  margin: 0;
  font-size: var(--edop-font-size-15);
  font-weight: 600;
  color: var(--edop-text-on-dark);
}

.section-more {
  display: inline-flex;
  align-items: center;
  gap: 4px;
  padding: 6px 0 6px 8px;
  font-family: inherit;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-2);
  background: none;
  border: none;
  transition: color var(--edop-duration) var(--edop-ease);
}

.section-more:active {
  color: var(--edop-text-1);
}

/* 双页签：下划线式，与卡片内容一体化（对齐设计稿 .tabs/.tab） */
.home-tabs {
  display: flex;
  gap: 10px;
}

.home-tab {
  position: relative;
  padding: 2px 0 6px;
  font-family: inherit;
  font-size: var(--edop-font-base);
  font-weight: 400;
  line-height: 1.2;
  color: var(--edop-text-2);
  background: none;
  border: none;
  transition: color var(--edop-duration) var(--edop-ease);
}

.home-tab.active {
  font-size: var(--edop-font-md);
  font-weight: 600;
  color: var(--edop-text-1);
}

.home-tab.active::after {
  content: '';
  position: absolute;
  bottom: 0;
  left: 50%;
  width: 20px;
  height: 3px;
  border-radius: 2px;
  background: var(--edop-color-primary);
  transform: translateX(-50%);
}

.home-panel-head {
  padding: 0 var(--edop-page-x);
  border-bottom: 1px solid rgba(255, 255, 255, 0.1);
}

.home-panel-head .section-more {
  padding: 6px 0 6px 8px;
}

/* 待办提醒 / 常用应用：每排 5 格，两排展示，不满一行靠左不留洞（对齐设计稿 .grid/.tile） */
.alert-grid {
  display: flex;
  flex-wrap: wrap;
  justify-content: flex-start;
  padding: 8px var(--edop-page-x) 6px;
  row-gap: 10px;
}

.alert-tile {
  display: flex;
  width: 19.8%;
  flex-direction: column;
  align-items: center;
  gap: 5px;
  min-width: 0;
  padding: 2px 0;
  font-family: inherit;
  background: none;
  border: none;
  transition: transform var(--edop-duration) var(--edop-ease);
}

.alert-tile.zero {
  opacity: 0.38;
}

.alert-tile:active {
  transform: scale(0.94);
}

/* 彩色图标宫格（对齐设计稿 home-v1 .tile-ico：9 组专属配色 + inset 高光） */
.alert-grid {
  --ti1: #7fb0f0; --ti1-bg: rgba(127, 176, 240, 0.13); --ti1-bd: rgba(127, 176, 240, 0.26);
  --ti2: #63bdb4; --ti2-bg: rgba(99, 189, 180, 0.13); --ti2-bd: rgba(99, 189, 180, 0.26);
  --ti3: #b09be0; --ti3-bg: rgba(176, 155, 224, 0.13); --ti3-bd: rgba(176, 155, 224, 0.26);
  --ti4: #e3b06a; --ti4-bg: rgba(227, 176, 106, 0.13); --ti4-bd: rgba(227, 176, 106, 0.26);
  --ti5: #8aa6ec; --ti5-bg: rgba(138, 166, 236, 0.13); --ti5-bd: rgba(138, 166, 236, 0.26);
  --ti6: #69be92; --ti6-bg: rgba(105, 190, 146, 0.13); --ti6-bd: rgba(105, 190, 146, 0.26);
  --ti7: #de9a66; --ti7-bg: rgba(222, 154, 102, 0.13); --ti7-bd: rgba(222, 154, 102, 0.26);
  --ti8: #e58c80; --ti8-bg: rgba(229, 140, 128, 0.13); --ti8-bd: rgba(229, 140, 128, 0.26);
  --ti9: #9aaee8; --ti9-bg: rgba(154, 174, 232, 0.13); --ti9-bd: rgba(154, 174, 232, 0.26);
}

/* 图标槽：按位取专属配色，超出 9 格回退主色软底（对齐设计稿 .tile-ico） */
.tile-ico {
  position: relative;
  display: grid;
  place-items: center;
  width: 52px;
  height: 52px;
  color: var(--edop-color-primary-lift);
  background: var(--edop-color-primary-soft);
  border: 1px solid var(--edop-color-primary-line);
  border-radius: var(--edop-radius-inner);
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.05);
}

.alert-grid .alert-tile:nth-child(1) .tile-ico { color: var(--ti1); background: var(--ti1-bg); border-color: var(--ti1-bd); }
.alert-grid .alert-tile:nth-child(2) .tile-ico { color: var(--ti2); background: var(--ti2-bg); border-color: var(--ti2-bd); }
.alert-grid .alert-tile:nth-child(3) .tile-ico { color: var(--ti3); background: var(--ti3-bg); border-color: var(--ti3-bd); }
.alert-grid .alert-tile:nth-child(4) .tile-ico { color: var(--ti4); background: var(--ti4-bg); border-color: var(--ti4-bd); }
.alert-grid .alert-tile:nth-child(5) .tile-ico { color: var(--ti5); background: var(--ti5-bg); border-color: var(--ti5-bd); }
.alert-grid .alert-tile:nth-child(6) .tile-ico { color: var(--ti6); background: var(--ti6-bg); border-color: var(--ti6-bd); }
.alert-grid .alert-tile:nth-child(7) .tile-ico { color: var(--ti7); background: var(--ti7-bg); border-color: var(--ti7-bd); }
.alert-grid .alert-tile:nth-child(8) .tile-ico { color: var(--ti8); background: var(--ti8-bg); border-color: var(--ti8-bd); }
.alert-grid .alert-tile:nth-child(9) .tile-ico { color: var(--ti9); background: var(--ti9-bg); border-color: var(--ti9-bd); }

/* 定制线性图标：30px，比原 Vant 24px 更饱满 */
.tile-ico > svg {
  width: 30px;
  height: 30px;
}

/* 未收录名称回退 Vant 图标 */
.tile-ico :deep(.van-icon) {
  font-size: 28px;
}

.alert-badge {
  position: absolute;
  top: -5px;
  right: -6px;
  min-width: 17px;
  height: 17px;
  padding: 0 4px;
  display: grid;
  place-items: center;
  font-size: 10px;
  font-weight: 700;
  line-height: 1;
  color: #fff;
  background: var(--edop-color-danger);
  border: 2px solid var(--edop-surface-1);
  border-radius: 9px;
  font-variant-numeric: tabular-nums;
}

.alert-name {
  overflow: hidden;
  max-width: 100%;
  font-size: var(--edop-font-sm);
  line-height: 1.2;
  color: var(--edop-text-1);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.fav-empty {
  display: flex;
  width: 100%;
  flex-direction: column;
  align-items: center;
  gap: 8px;
  padding: var(--edop-section-gap) 0;
  color: var(--edop-text-on-dark-4);
}

.fav-empty p {
  margin: 0;
  font-size: var(--edop-font-size-12);
}

/* 空态按钮样式由公共类 edop-btn--sm/-tonal 提供 */

/* 待办流程预览（对齐设计稿 .flow-row） */
.todo-panel {
  padding: 0 0 var(--edop-card-gap);
}

.todo-row {
  position: relative;
  display: flex;
  align-items: center;
  gap: 8px;
  width: 100%;
  padding: 7px var(--edop-page-x);
  font-family: inherit;
  text-align: left;
  background: none;
  border: none;
  transition: background var(--edop-duration) var(--edop-ease);
}

.todo-row + .todo-row::before {
  content: '';
  position: absolute;
  top: 0;
  left: var(--edop-page-x);
  right: var(--edop-page-x);
  height: 1px;
  background: var(--edop-dark-border-weak);
}

.todo-row:active {
  background: rgba(255, 255, 255, 0.035);
}

.todo-ico {
  display: grid;
  flex: none;
  place-items: center;
  width: 34px;
  height: 34px;
  color: var(--edop-color-primary-lift);
  background: var(--edop-color-primary-soft);
  border-radius: 10px;
}

.todo-main {
  display: flex;
  flex: 1;
  flex-direction: column;
  gap: 3px;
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
  font-size: var(--edop-font-base);
  font-weight: 500;
  line-height: 1.3;
  color: var(--edop-text-1);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.todo-meta {
  overflow: hidden;
  margin-top: 4px;
  font-size: var(--edop-font-sm);
  line-height: 1.3;
  color: var(--edop-text-2);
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
  font-size: var(--edop-font-sm);
  line-height: 1.3;
  color: var(--edop-text-3);
  font-variant-numeric: tabular-nums;
}

.todo-user {
  overflow: hidden;
  max-width: 76px;
  margin-top: 4px;
  font-size: var(--edop-font-sm);
  line-height: 1.3;
  color: var(--edop-text-2);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.todo-more {
  position: relative;
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 4px;
  width: 100%;
  height: 40px;
  font-family: inherit;
  font-size: 13px;
  color: var(--edop-color-primary-lift);
  background: none;
  border: none;
}

.todo-more::before {
  content: '';
  position: absolute;
  top: 0;
  left: var(--edop-page-x);
  right: var(--edop-page-x);
  height: 1px;
  background: var(--edop-dark-border-weak);
}

.todo-more:active {
  background: rgba(255, 255, 255, 0.035);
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

/* 待办提醒编辑弹层 */
.wms-sheet {
  display: flex;
  flex-direction: column;
  padding: 16px var(--edop-space-16) calc(var(--edop-safe-area-bottom) + 16px);
  color: var(--edop-text-on-dark);
}

/* 弹层内图标槽沿用格子软底风格 */
.alert-icon {
  position: relative;
  display: flex;
  align-items: center;
  justify-content: center;
  width: 44px;
  height: 44px;
  color: var(--edop-color-primary-lift);
  border-radius: 12px;
}

.sheet-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
}

.sheet-title {
  font-size: var(--edop-font-size-15);
  font-weight: 600;
  color: var(--edop-text-on-dark);
}

.sheet-count {
  font-size: var(--edop-font-size-12);
  color: var(--edop-text-on-dark-3);
  font-variant-numeric: tabular-nums;
}

.edit-tip {
  margin: 6px 0 var(--edop-space-12);
  font-size: 11px;
  color: var(--edop-text-on-dark-4);
}

.edit-grid {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: var(--edop-card-gap);
  max-height: 340px;
  overflow-y: auto;
}

.edit-cell {
  position: relative;
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 6px;
  min-width: 0;
  padding: 10px 0 8px;
  font-family: inherit;
  background: var(--edop-dark-surface);
  border: 1px solid var(--edop-dark-border);
  border-radius: var(--edop-radius-12);
  opacity: 0.55;
}

.edit-cell.checked {
  opacity: 1;
  background: rgba(110, 159, 232, 0.1);
  border-color: rgba(110, 159, 232, 0.45);
}

/* 拖拽排序反馈 */
.edit-cell {
  touch-action: manipulation;
  /* 长按拖动：抑制系统文本选择/长按菜单打断 */
  -webkit-user-select: none;
  user-select: none;
  -webkit-touch-callout: none;
}

.edit-cell.drag-chosen {
  transform: scale(1.05);
}

/* 拖动中跟随指针的克隆体（抬起态） */
.edit-cell.drag-clone {
  opacity: 0.95 !important;
  pointer-events: none;
  box-shadow: 0 10px 26px rgba(0, 0, 0, 0.55);
  border-color: rgba(110, 159, 232, 0.65) !important;
  transform: scale(1.08);
}

/* 原位置占位提示（落位位置） */
.edit-cell.drag-ghost {
  opacity: 0.4;
  background: rgba(110, 159, 232, 0.06);
  border-style: dashed;
  border-color: rgba(110, 159, 232, 0.55) !important;
  transform: scale(0.96);
}

.check-mark {
  position: absolute;
  top: 4px;
  right: 4px;
  display: none;
  align-items: center;
  justify-content: center;
  width: 15px;
  height: 15px;
  color: var(--edop-text-color-inverse);
  background: var(--edop-color-primary);
  border-radius: var(--edop-radius-circle);
}

.edit-cell.checked .check-mark {
  display: flex;
}

.edit-actions {
  display: flex;
  justify-content: flex-end;
  gap: var(--edop-space-12);
  margin-top: var(--edop-section-gap);
}

.edit-btn {
  width: 96px;
  min-width: 96px;
  padding: 0;
  white-space: nowrap;
}
</style>
