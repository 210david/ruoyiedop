<template>
  <div class="wms-page msgs-page edop-dark-page">
    <PageHeader title="消息" :subtitle="subtitle" fallback="/home">
      <template #extra>
        <button
          type="button"
          class="read-all-btn edop-btn edop-btn--xs edop-btn--ghost"
          aria-label="通知设置"
          @click="openSettings"
        >
          <van-icon name="setting-o" size="13" />
          设置
        </button>
        <button
          type="button"
          class="read-all-btn edop-btn edop-btn--xs edop-btn--tonal"
          :disabled="!counts.total || markingAll"
          @click="markAllRead"
        >
          全部已读
        </button>
      </template>
    </PageHeader>

    <div class="wms-content">
      <!-- 标题搜索（PC 左侧导航搜索框同口径） -->
      <van-search
        :model-value="searchInput"
        placeholder="搜索消息标题"
        class="msg-search"
        @update:model-value="onSearchInput"
        @search="onSearchSubmit"
      />

      <!-- 分类导航（PC 左侧分类同口径：全部/四类/已读消息） -->
      <div class="cat-scroll">
        <button
          v-for="cat in categories"
          :key="cat.key"
          type="button"
          class="cat-chip"
          :class="{ active: category === cat.key, hot: cat.hot }"
          @click="switchCategory(cat.key)"
        >
          <span v-if="cat.hot" class="cat-dot" />
          {{ cat.label }}
          <span class="cat-count">{{ cat.count }}</span>
        </button>
      </div>

      <!-- 已读/未读页签 + 筛选入口 -->
      <div class="toolbar">
        <div class="seg">
          <button
            type="button"
            class="seg-btn"
            :class="{ active: readStatus === '0' }"
            @click="switchReadStatus('0')"
          >
            未读 <span class="seg-count" :class="{ unread: counts.unread > 0 }">{{ counts.unread }}</span>
          </button>
          <button
            type="button"
            class="seg-btn"
            :class="{ active: readStatus === '1' }"
            @click="switchReadStatus('1')"
          >
            已读 <span class="seg-count">{{ counts.read }}</span>
          </button>
        </div>
        <button type="button" class="filter-toggle edop-btn edop-btn--xs edop-btn--ghost" :class="{ on: activeFilterCount > 0 }" @click="filterOpen = !filterOpen">
          <TileIcon name="i-filter" class="filter-ico" />
          筛选<span v-if="activeFilterCount > 0"> {{ activeFilterCount }}</span>
        </button>
      </div>

      <!-- 筛选面板（PC 筛选面板同口径：级别/业务来源/时间范围） -->
      <div v-show="filterOpen" class="filter-panel">
        <button type="button" class="filter-field" @click="levelSheet = true">
          <span class="filter-label">消息级别</span>
          <span class="filter-value" :class="{ placeholder: !queryLevel }">
            {{ dictLabel(levelDict, queryLevel, '全部级别') }}
          </span>
          <TileIcon name="i-down" class="filter-caret" />
        </button>
        <button type="button" class="filter-field" @click="sourceSheet = true">
          <span class="filter-label">业务来源</span>
          <span class="filter-value" :class="{ placeholder: !querySource }">
            {{ dictLabel(sourceDict, querySource, '全部来源') }}
          </span>
          <TileIcon name="i-down" class="filter-caret" />
        </button>
        <button type="button" class="filter-field" @click="calendarShow = true">
          <span class="filter-label">通知时间</span>
          <span class="filter-value" :class="{ placeholder: !dateRangeText }">
            {{ dateRangeText || '全部时间' }}
          </span>
          <TileIcon name="i-down" class="filter-caret" />
        </button>
        <button type="button" class="filter-reset" @click="resetFilter">重置</button>
      </div>

      <!-- 列表组标签（对齐设计稿 .glabel：组名 + 当前条数 + 倒序说明） -->
      <div class="glabel">
        <span>消息列表</span>
        <b>{{ list.rows.value.length }}</b>
        <span class="glabel-ln" aria-hidden="true"></span>
        <span class="glabel-note">按通知时间倒序</span>
      </div>

      <van-pull-refresh v-model="list.refreshing.value" @refresh="list.refresh">
        <van-list
          v-model:loading="list.loading.value"
          :finished="list.finished.value"
          finished-text="没有更多了"
          :immediate-check="false"
          @load="list.load"
        >
          <AppState v-if="!list.rows.value.length && list.loaded.value && !list.error.value" type="empty" text="当前分类下没有消息记录" />
          <AppState
            v-if="!list.rows.value.length && list.error.value && list.loaded.value"
            type="error"
            :text="list.errorText.value"
            @retry="list.retry"
          />
          <div class="msg-list">
            <button
              v-for="item in list.rows.value"
              :key="item.messageId"
              type="button"
              class="msg-card"
              :class="[kindClassOf(item), { unread: isUnread(item) }]"
              @click="openMessage(item)"
            >
              <span class="accent" />
              <span class="msg-icon">
                <TileIcon :name="kindIconOf(item)" class="msg-ico" />
              </span>
              <span class="msg-body">
                <span class="msg-meta">
                  <span class="type-tag">{{ dictLabel(typeDict, item.messageType, '消息') }}</span>
                  <span v-if="item.bizSource" class="biz-source">{{ dictLabel(sourceDict, item.bizSource, item.bizSource) }}</span>
                  <span v-if="item.bizId" class="biz-id">#{{ item.bizId }}</span>
                  <span v-if="item.bizEntryName" class="biz-entry">{{ item.bizEntryName }}</span>
                </span>
                <span class="msg-title" :class="{ handled: isHandled(item) }">{{ item.messageTitle || '未命名消息' }}</span>
                <span class="msg-desc">
                  <span v-if="isHandled(item)" class="handled-tag">已处理</span>
                  <span class="desc-text">{{ item.messageContent || '无正文内容' }}</span>
                  <span class="level-badge" :class="levelClassOf(item)">{{ levelLabelOf(item) }}</span>
                </span>
              </span>
              <span class="msg-side">
                <span class="msg-time">{{ formatTime(item.createTime) }}</span>
                <span v-if="isUnread(item)" class="unread-dot" />
              </span>
            </button>
          </div>
        </van-list>
      </van-pull-refresh>
    </div>

    <!-- 消息详情：独立路由页（/messages/:messageId） -->
    <OptionSheet
      v-model="levelSheet"
      title="消息级别"
      :options="levelOptions"
      :selected-id="queryLevel || null"
      @select="(opt) => selectLevel(opt)"
    />
    <OptionSheet
      v-model="sourceSheet"
      title="业务来源"
      :options="sourceOptions"
      :selected-id="querySource || null"
      @select="(opt) => selectSource(opt)"
    />
    <van-calendar
      v-model:show="calendarShow"
      type="range"
      title="通知时间范围"
      :min-date="calendarMin"
      :max-date="calendarMax"
      @confirm="onDateRangeConfirm"
    />

    <!-- 通知设置（PC 设置弹窗同口径：四类消息开关，落库后铃铛与列表即时生效） -->
    <van-popup
      v-model:show="settingsOpen"
      position="bottom"
      round
      class="wms-sheet-popup"
      :style="{ maxHeight: '70vh' }"
    >
      <div class="settings-sheet">
        <div class="sheet-head">
          <div>
            <h3 class="sheet-title">通知设置</h3>
            <p class="settings-sub">关闭的类型不再提醒，消息中心同步隐藏</p>
          </div>
          <button type="button" class="sheet-close" @click="settingsOpen = false">
            <van-icon name="cross" size="16" />
          </button>
        </div>
        <div class="settings-body">
          <div v-for="item in settingItems" :key="item.key" class="setting-row">
            <span class="setting-main">
              <span class="setting-name">{{ item.name }}</span>
              <span class="setting-desc">{{ item.desc }}</span>
            </span>
            <van-switch v-model="item.enabled" size="22px" :disabled="settingsSaving" />
          </div>
        </div>
        <!-- 系统级推送（App 未打开也能收到）：支持浏览器展示开关，不支持则提示环境限制 -->
        <div class="push-block">
          <div class="push-head">系统通知推送</div>
          <div v-if="pushSupported" class="setting-row">
            <span class="setting-main">
              <span class="setting-name">未打开 App 时推送</span>
              <span class="setting-desc">{{ pushEnabled ? '已开启：新消息将推送到系统通知' : '关闭：仅在打开 App 时提醒' }}</span>
            </span>
            <van-switch
              :model-value="pushEnabled"
              size="22px"
              :disabled="pushLoading"
              @update:model-value="togglePush"
            />
          </div>
          <div v-else class="push-unsupported">
            当前浏览器不支持系统推送（微信/内置浏览器受限），请用手机浏览器打开并「添加到主屏幕」后使用
          </div>
        </div>
        <div class="sheet-foot">
          <button type="button" class="settings-cancel" @click="settingsOpen = false">取消</button>
          <button type="button" class="settings-save" :disabled="settingsSaving" @click="saveSettings">
            {{ settingsSaving ? '保存中...' : '保存' }}
          </button>
        </div>
      </div>
    </van-popup>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { showToast } from 'vant'
import PageHeader from '@/components/base/PageHeader.vue'
import AppState from '@/components/base/AppState.vue'
import TileIcon from '@/components/base/TileIcon.vue'
import OptionSheet from '@/views/wms/components/OptionSheet.vue'
import { usePagedList } from '@/composables/usePagedList'
import useNoticeStore from '@/store/modules/notice'
import {
  getNotifySetting,
  listMyMessages,
  markMessagesReadAll,
  saveNotifySetting,
  type SysMessageItem
} from '@/api/message'
import { getDicts, dictLabel, type DictItem } from '@/api/dict'
import type { PageQuery } from '@/api/wms'
import type { SheetOption } from '@/views/wms/dict'
import { useRouter } from 'vue-router'
import {
  isPushSupported,
  notificationPermission,
  subscribePush,
  unsubscribePush
} from '@/utils/webPush'

const notice = useNoticeStore()
const router = useRouter()

/* ===== 分类（PC 左侧导航同口径） ===== */
type CategoryKey = 'all' | '1' | '2' | '3' | '4' | 'read'

const category = ref<CategoryKey>('all')
const readStatus = ref<'0' | '1'>('0')
const counts = ref({ total: 0, '1': 0, '2': 0, '3': 0, '4': 0, unread: 0, read: 0 })

const categories = computed(() => [
  { key: 'all' as CategoryKey, label: '全部消息', count: counts.value.total, hot: counts.value.total > 0 },
  { key: '1' as CategoryKey, label: '系统通知', count: counts.value['1'], hot: counts.value['1'] > 0 },
  { key: '2' as CategoryKey, label: '业务预警', count: counts.value['2'], hot: counts.value['2'] > 0 },
  { key: '3' as CategoryKey, label: '审批消息', count: counts.value['3'], hot: counts.value['3'] > 0 },
  { key: '4' as CategoryKey, label: '待办事项', count: counts.value['4'], hot: counts.value['4'] > 0 },
  { key: 'read' as CategoryKey, label: '已读消息', count: counts.value.read, hot: false }
])

/* ===== 筛选（PC 筛选面板同口径：级别/业务来源/时间；类型由分类承担） ===== */
const searchTitle = ref('')
const searchInput = ref('')
const queryLevel = ref('')
const querySource = ref('')
const dateRange = ref<[string, string] | null>(null)
const filterOpen = ref(false)
const levelSheet = ref(false)
const sourceSheet = ref(false)
const calendarShow = ref(false)

const typeDict = ref<DictItem[]>([])
const levelDict = ref<DictItem[]>([])
const sourceDict = ref<DictItem[]>([])

const levelOptions = computed<SheetOption[]>(() =>
  levelDict.value.map((item) => ({ id: item.dictValue, title: item.dictLabel }))
)
const sourceOptions = computed<SheetOption[]>(() =>
  sourceDict.value.map((item) => ({ id: item.dictValue, title: item.dictLabel }))
)

const dateRangeText = computed(() =>
  dateRange.value ? `${dateRange.value[0].slice(5)} ~ ${dateRange.value[1].slice(5)}` : ''
)

const activeFilterCount = computed(() => {
  let n = 0
  if (searchTitle.value) n += 1
  if (queryLevel.value) n += 1
  if (querySource.value) n += 1
  if (dateRange.value) n += 1
  return n
})

// 日历可选范围：近一年至今天
const calendarMax = new Date()
const calendarMin = new Date(calendarMax.getTime() - 365 * 86400000)

const subtitle = computed(() => {
  if (!counts.value.total) return '消息已全部阅读'
  // 对齐设计稿 pg-sub：未读/已读双计数
  return `${counts.value.unread} 条未读 · ${counts.value.read} 条已读`
})

const markingAll = ref(false)

/* ===== 通知设置（PC 设置弹窗同口径） ===== */
const settingsOpen = ref(false)
const settingsSaving = ref(false)
const settingItems = ref([
  { key: 'notifySystem', type: '1', name: '系统通知', desc: '系统升级、维护等重要通知', enabled: true },
  { key: 'notifyAlert', type: '2', name: '业务预警', desc: '库存不足、订单异常等预警消息', enabled: true },
  { key: 'notifyAudit', type: '3', name: '审批消息', desc: '待审批、审批结果等消息提醒', enabled: true },
  { key: 'notifyTodo', type: '4', name: '待办事项', desc: '任务分配、到期提醒等待办消息', enabled: true }
])

async function openSettings() {
  settingsOpen.value = true
  refreshPushState()
  try {
    const res = await getNotifySetting()
    const d = res.data || {}
    settingItems.value.forEach((item) => {
      item.enabled = (d[item.key] ?? '1') !== '0'
    })
  } catch {
    // 加载失败保持默认全开
  }
}

async function saveSettings() {
  settingsSaving.value = true
  const body: Record<string, string> = {}
  settingItems.value.forEach((item) => {
    body[item.key] = item.enabled ? '1' : '0'
  })
  try {
    await saveNotifySetting(body)
    showToast('通知设置已保存')
    settingsOpen.value = false
    // 关闭的分类若正在浏览则回到全部（与 PC loadNotifySetting 同口径）
    const allowed = settingItems.value.filter((item) => item.enabled).map((item) => item.type)
    if (
      category.value !== 'all' &&
      category.value !== 'read' &&
      !allowed.includes(category.value)
    ) {
      category.value = 'all'
      readStatus.value = '0'
    }
    reloadAll()
    notice.refreshUnread()
  } catch {
    // 请求层已统一提示
  } finally {
    settingsSaving.value = false
  }
}

/* ===== 系统级推送（Web Push，App 未打开也能收到） ===== */
const pushSupported = isPushSupported()
const pushEnabled = ref(false)
const pushLoading = ref(false)

async function refreshPushState() {
  if (!pushSupported) return
  try {
    const reg = await navigator.serviceWorker.getRegistration('/sw.js')
    const sub = await reg?.pushManager.getSubscription()
    pushEnabled.value = !!sub && notificationPermission() === 'granted'
  } catch {
    pushEnabled.value = false
  }
}

/** 开：申请权限并订阅（用户手势内触发）；关：退订 */
async function togglePush(enabled: boolean | string | number) {
  if (pushLoading.value) return
  pushLoading.value = true
  try {
    if (enabled === true) {
      const result = await subscribePush()
      if (result === 'denied') {
        showToast('请在浏览器设置中允许通知后重试')
        return
      }
      if (result === 'unsupported') {
        showToast('当前环境不支持系统推送')
        return
      }
      pushEnabled.value = true
      showToast('系统推送已开启')
    } else {
      await unsubscribePush()
      pushEnabled.value = false
      showToast('系统推送已关闭')
    }
  } catch {
    showToast('推送设置失败，请稍后重试')
  } finally {
    pushLoading.value = false
  }
}

const list = usePagedList<SysMessageItem>({
  fetch: async (query: PageQuery) =>
    listMyMessages({
      ...query,
      messageType: category.value !== 'all' && category.value !== 'read' ? category.value : undefined,
      readStatus: category.value === 'read' ? '1' : readStatus.value,
      messageLevel: queryLevel.value || undefined,
      bizSource: querySource.value || undefined,
      messageTitle: searchTitle.value || undefined,
      params: dateRange.value
        ? { beginTime: dateRange.value[0], endTime: dateRange.value[1] }
        : undefined
    }),
  pageSize: 10,
  errorFallback: '消息加载失败，请稍后重试'
})

/* ===== 展示口径（对齐设计稿 k1-k4 分类图标映射） ===== */
const kindMap: Record<string, { icon: string }> = {
  // 系统通知 i-bell / 业务预警 i-alert / 审批消息 i-audit / 待办事项 i-todo（i-bell/i-alert/i-audit 待主控合并进 TileIcon）
  '1': { icon: 'i-bell' },
  '2': { icon: 'i-alert' },
  '3': { icon: 'i-audit' },
  '4': { icon: 'i-todo' }
}

function kindIconOf(item: SysMessageItem) {
  return kindMap[item.messageType || '1']?.icon ?? 'i-bell'
}
function kindClassOf(item: SysMessageItem) {
  return `kind-${item.messageType || '1'}`
}
function levelLabelOf(item: SysMessageItem) {
  return dictLabel(levelDict.value, item.messageLevel, '普通')
}
function levelClassOf(item: SysMessageItem) {
  const map: Record<string, string> = { '1': 'normal', '2': 'important', '3': 'urgent' }
  return `level-${map[item.messageLevel || '1'] || 'normal'}`
}
function isHandled(item: SysMessageItem) {
  return item.bizHandled === '1' || (item.bizHandled as unknown as boolean) === true
}
function isUnread(item: SysMessageItem) {
  return !item.isRead && !isHandled(item)
}

/** 相对时间（PC formatTime 同口径） */
function formatTime(time?: string) {
  if (!time) return ''
  const date = new Date(time)
  const diff = Date.now() - date.getTime()
  const minutes = Math.floor(diff / 60000)
  const hours = Math.floor(diff / 3600000)
  const days = Math.floor(diff / 86400000)
  if (minutes < 1) return '刚刚'
  if (minutes < 60) return `${minutes} 分钟前`
  if (hours < 24) return `${hours} 小时前`
  if (days < 7) return `${days} 天前`
  const m = String(date.getMonth() + 1).padStart(2, '0')
  const d = String(date.getDate()).padStart(2, '0')
  return `${date.getFullYear()}-${m}-${d}`
}

/* ===== 交互 ===== */
function switchCategory(key: CategoryKey) {
  if (category.value === key) return
  category.value = key
  // 与 PC handleCategoryClick 同口径：切分类重置为未读；已读分类除外
  readStatus.value = key === 'read' ? '1' : '0'
  reloadAll()
}

function switchReadStatus(status: '0' | '1') {
  if (readStatus.value === status) return
  readStatus.value = status
  // 已读页签在普通分类下使用时，分类回到全部口径避免矛盾（PC 页签独立于分类，此处保持分类仅 read 态生效）
  if (category.value === 'read' && status === '0') {
    category.value = 'all'
  }
  reloadAll()
}

function selectLevel(opt: SheetOption) {
  queryLevel.value = String(opt.id)
  reloadAll()
}

function selectSource(opt: SheetOption) {
  querySource.value = String(opt.id)
  reloadAll()
}

function onDateRangeConfirm(values: [Date, Date]) {
  const fmt = (d: Date) =>
    `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`
  dateRange.value = [fmt(values[0]), fmt(values[1])]
  calendarShow.value = false
  reloadAll()
}

function resetFilter() {
  queryLevel.value = ''
  querySource.value = ''
  dateRange.value = null
  searchTitle.value = ''
  searchInput.value = ''
  reloadAll()
}

let searchTimer: number | undefined
function onSearchInput(value: string) {
  searchInput.value = value
  window.clearTimeout(searchTimer)
  // 与 PC 一致为回车/搜索触发；这里补 500ms 防抖方便手机即时搜索
  searchTimer = window.setTimeout(() => {
    searchTitle.value = searchInput.value.trim()
    reloadAll()
  }, 500)
}

function onSearchSubmit() {
  window.clearTimeout(searchTimer)
  searchTitle.value = searchInput.value.trim()
  reloadAll()
}

function reloadAll() {
  list.reload()
  loadCounts()
}

/** 分类未读计数（PC loadStatusCounts 同口径：全局各类型 + 当前分类已读/未读） */
async function loadCounts() {
  const base: Record<string, unknown> = {}
  if (searchTitle.value) base.messageTitle = searchTitle.value
  if (queryLevel.value) base.messageLevel = queryLevel.value
  if (querySource.value) base.bizSource = querySource.value
  if (dateRange.value) base.params = { beginTime: dateRange.value[0], endTime: dateRange.value[1] }
  const pageNum = { pageNum: 1, pageSize: 1 }
  const typeQuery = (type: string) =>
    listMyMessages({ ...pageNum, ...base, messageType: type, readStatus: '0' })
  const currentType =
    category.value !== 'all' && category.value !== 'read' ? category.value : undefined
  try {
    const [t1, t2, t3, t4, cu, cr] = await Promise.all([
      typeQuery('1'),
      typeQuery('2'),
      typeQuery('3'),
      typeQuery('4'),
      listMyMessages({ ...pageNum, ...base, messageType: currentType, readStatus: '0' }),
      listMyMessages({ ...pageNum, ...base, messageType: currentType, readStatus: '1' })
    ])
    counts.value = {
      '1': Number(t1.total) || 0,
      '2': Number(t2.total) || 0,
      '3': Number(t3.total) || 0,
      '4': Number(t4.total) || 0,
      // 全部 = 四类未读之和（后端已按个人通知设置放行过滤）
      total:
        (Number(t1.total) || 0) +
        (Number(t2.total) || 0) +
        (Number(t3.total) || 0) +
        (Number(t4.total) || 0),
      unread: Number(cu.total) || 0,
      read: Number(cr.total) || 0
    }
  } catch {
    // 计数失败不影响列表浏览
  }
}

async function openMessage(item: SysMessageItem) {
  // 详情改为独立路由页；打开即标记已读由详情页负责
  await router.push(`/messages/${item.messageId}`)
}

async function markAllRead() {
  const unreadIds = list.rows.value
    .filter((item) => isUnread(item))
    .map((item) => item.messageId)
  if (!unreadIds.length) return
  markingAll.value = true
  try {
    await markMessagesReadAll(unreadIds.join(','))
    list.rows.value.forEach((item) => {
      item.isRead = true
    })
    notice.refreshUnread()
    loadCounts()
  } catch {
    // 失败静默，用户可重试
  } finally {
    markingAll.value = false
  }
}

onMounted(async () => {
  list.reload()
  loadCounts()
  notice.refreshUnread()
  try {
    const [t, l, s] = await Promise.all([
      getDicts('sys_message_type'),
      getDicts('sys_message_level'),
      getDicts('sys_message_biz_source')
    ])
    typeDict.value = t.data || []
    levelDict.value = l.data || []
    sourceDict.value = s.data || []
  } catch {
    // 字典加载失败时按原值展示
  }
})
</script>

<style scoped lang="scss">
.msgs-page {
  /* 曜石主题包：页面底为纯色 --edop-dark-bg */
  background: var(--edop-dark-bg);
  padding-bottom: calc(var(--edop-safe-area-bottom) + 64px);
}

/* 页头按钮样式由公共类 edop-btn--sm/-tonal 提供（禁用态统一 opacity 0.5） */

.settings-sheet {
  display: flex;
  flex-direction: column;
  max-height: 70vh;
  color: var(--edop-text-on-dark);
}

.settings-sub {
  margin: 3px 0 0;
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
}

.settings-body {
  flex: 1;
  padding: 0 var(--edop-page-x) var(--edop-card-gap);
  overflow-y: auto;
}

.setting-row {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: var(--edop-card-gap);
  padding: 12px 0;
  border-bottom: 1px solid var(--edop-dark-border-weak);
}

.setting-row:last-child {
  border-bottom: none;
}

.setting-main {
  display: flex;
  flex: 1;
  flex-direction: column;
  gap: 3px;
  min-width: 0;
}

.setting-name {
  font-size: var(--edop-font-size-14);
  font-weight: 500;
  color: var(--edop-text-on-dark);
}

.setting-desc {
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
}

/* ===== 系统级推送块 ===== */
.push-block {
  margin-top: 10px;
  padding: 0 var(--edop-page-x) var(--edop-card-gap);
}

.push-head {
  margin-bottom: 2px;
  font-size: 11px;
  font-weight: 500;
  color: var(--edop-text-on-dark-2);
}

.push-unsupported {
  padding: 10px 0;
  font-size: 11px;
  line-height: 1.6;
  color: var(--edop-text-on-dark-3);
}

.sheet-foot {
  display: flex;
  flex: none;
  justify-content: center;
  gap: var(--edop-space-12);
  padding: 10px var(--edop-space-16) calc(var(--edop-safe-area-bottom) + 10px);
  background: var(--edop-dark-bg-2);
  border-top: 1px solid var(--edop-dark-border-weak);
}

.settings-cancel {
  flex: 1;
  height: 40px;
  font-family: inherit;
  font-size: var(--edop-font-size-14);
  color: var(--edop-text-on-dark-2);
  background: rgba(255, 255, 255, 0.06);
  border: 1px solid var(--edop-dark-border);
  border-radius: var(--edop-radius-8);
}

.settings-save {
  flex: 1;
  height: 40px;
  font-family: inherit;
  font-size: var(--edop-font-size-14);
  font-weight: 600;
  color: #fff;
  background: var(--edop-color-primary);
  border: none;
  border-radius: var(--edop-radius-8);
}

.settings-sheet .sheet-close {
  display: flex;
  flex: none;
  align-items: center;
  justify-content: center;
  width: 28px;
  height: 28px;
  padding: 0;
  color: var(--edop-text-on-dark-2);
  background: var(--edop-dark-surface);
  border: 1px solid var(--edop-dark-border);
  border-radius: var(--edop-radius-circle);
}

.msg-search {
  padding: 0 0 8px;
  background: transparent;
}

.msg-search :deep(.van-search__content) {
  height: 32px;
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: 10px;
}

/* 分类导航（对齐设计稿 .chips/.chip） */
.cat-scroll {
  display: flex;
  gap: 5px;
  padding-bottom: 4px;
  overflow-x: auto;
  scrollbar-width: none;
}

.cat-scroll::-webkit-scrollbar {
  display: none;
}

.cat-chip {
  position: relative;
  display: inline-flex;
  flex: none;
  align-items: center;
  gap: 4px;
  height: 26px;
  padding: 0 9px;
  font-family: inherit;
  font-size: var(--edop-font-sm);
  line-height: 1;
  color: var(--edop-text-2);
  background: rgba(255, 255, 255, 0.05);
  border: 1px solid rgba(255, 255, 255, 0.07);
  border-radius: 9px;
}

.cat-chip.active {
  color: var(--edop-text-1);
  background: rgba(110, 159, 232, 0.16);
  border-color: rgba(110, 159, 232, 0.34);
}

.cat-dot {
  flex: none;
  width: 4px;
  height: 4px;
  background: #e48375;
  border-radius: var(--edop-radius-circle);
}

.cat-count {
  font-weight: 600;
  opacity: 0.58;
  font-variant-numeric: tabular-nums;
}

.cat-chip.active .cat-count {
  opacity: 0.58;
}

/* 工具行：未读/已读页签 + 筛选（对齐设计稿 .seg/.filter-btn） */
.toolbar {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 10px;
  margin: 4px 2px 0;
  padding-bottom: 4px;
}

.seg {
  display: inline-flex;
  padding: 3px;
  background: rgba(255, 255, 255, 0.06);
  border-radius: 9px;
}

.seg-btn {
  display: inline-flex;
  align-items: center;
  gap: 4px;
  height: 26px;
  padding: 0 12px;
  font-family: inherit;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
  background: transparent;
  border: none;
  border-radius: 6px;
}

.seg-btn.active {
  font-weight: 600;
  color: var(--edop-text-1);
  background: var(--edop-surface-2);
}

.seg-count {
  font-size: 10px;
  font-variant-numeric: tabular-nums;
}

.seg-count.unread {
  color: var(--edop-color-danger);
}

.filter-toggle {
  height: 28px;
  padding: 0 9px;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-2);
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: 8px;
}

.filter-toggle .filter-ico {
  width: 12px;
  height: 12px;
}

.filter-toggle.on {
  color: var(--edop-color-primary-lift);
  border-color: rgba(110, 159, 232, 0.34);
  background: var(--edop-color-primary-soft);
}

/* 筛选面板（对齐设计稿 .filter-panel） */
.filter-panel {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 6px;
  margin: 4px 0 0;
  padding: 8px;
  background: rgba(255, 255, 255, 0.04);
  border: 1px solid var(--edop-border-weak);
  border-radius: 12px;
}

.filter-field {
  display: flex;
  align-items: center;
  gap: 5px;
  min-width: 0;
  height: 32px;
  padding: 0 8px;
  font-family: inherit;
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: 8px;
}

.filter-caret {
  flex: none;
  width: 10px;
  height: 10px;
  color: var(--edop-text-4);
}

.filter-label {
  flex: none;
  font-size: 10px;
  color: var(--edop-text-4);
}

.filter-value {
  overflow: hidden;
  flex: 1;
  font-size: var(--edop-font-xs);
  color: var(--edop-text-2);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.filter-value.placeholder {
  color: var(--edop-text-4);
}

.filter-reset {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  gap: 4px;
  height: 32px;
  padding: 0 9px;
  font-family: inherit;
  font-size: var(--edop-font-xs);
  color: var(--edop-text-3);
  background: none;
  border: 1px dashed var(--edop-border);
  border-radius: 8px;
}

/* 列表组标签（对齐设计稿 .glabel） */
.glabel {
  display: flex;
  align-items: center;
  gap: 5px;
  margin: 4px 2px 0;
  font-size: var(--edop-font-xs);
  line-height: 1.2;
  color: var(--edop-text-3);
}

.glabel b {
  font-weight: 600;
  color: rgba(255, 255, 255, 0.66);
  font-variant-numeric: tabular-nums;
}

.glabel-ln {
  flex: 1;
  height: 1px;
  background: rgba(255, 255, 255, 0.06);
}

.glabel-note {
  flex: none;
  font-size: 9.5px;
  color: rgba(255, 255, 255, 0.34);
}

/* 消息卡片（对齐设计稿 .msg：类型色 accent + 图标 + meta + 标题 + 描述 + 级别徽章） */
.msg-list {
  margin-top: 6px;
}

.msg-card {
  position: relative;
  display: flex;
  align-items: flex-start;
  gap: var(--edop-space-10);
  width: 100%;
  padding: 7px 0 7px 10px;
  font-family: inherit;
  text-align: left;
  background: none;
  border: none;
  border-bottom: 1px solid var(--edop-dark-border-weak);
}

.msg-card:active {
  opacity: 0.85;
}

.msg-card .accent {
  position: absolute;
  top: 7px;
  bottom: 7px;
  left: 0;
  width: 3px;
  background: var(--edop-dark-border-weak);
  border-radius: 2px;
}

.msg-card.kind-1 .accent {
  background: #5dbb8a;
}

.msg-card.kind-2 .accent {
  background: #e48375;
}

.msg-card.kind-3 .accent {
  background: #dda65c;
}

.msg-card.kind-4 .accent {
  background: var(--edop-color-primary);
}

.msg-card.unread .accent {
  width: 4px;
}

.msg-icon {
  display: flex;
  flex: none;
  align-items: center;
  justify-content: center;
  width: 30px;
  height: 30px;
  border-radius: 9px;
}

.msg-ico {
  width: 17px;
  height: 17px;
}

/* 曜石语义色图标底（对齐设计稿 .k1-.k4 .mi） */
.msg-card.kind-1 .msg-icon {
  color: #5dbb8a;
  background: rgba(93, 187, 138, 0.14);
}

.msg-card.kind-2 .msg-icon {
  color: #e48375;
  background: rgba(228, 131, 117, 0.14);
}

.msg-card.kind-3 .msg-icon {
  color: #dda65c;
  background: rgba(221, 166, 92, 0.14);
}

.msg-card.kind-4 .msg-icon {
  color: var(--edop-color-primary-lift);
  background: rgba(110, 159, 232, 0.14);
}

.msg-body {
  display: flex;
  flex: 1;
  flex-direction: column;
  gap: 3px;
  min-width: 0;
}

.msg-meta {
  display: flex;
  align-items: center;
  gap: 6px;
  overflow: hidden;
}

.type-tag {
  flex: none;
  padding: 1px 7px;
  font-size: 10px;
  font-weight: 600;
  color: var(--edop-text-on-dark-3);
  background: rgba(255, 255, 255, 0.07);
  border-radius: 999px;
}

.msg-card.kind-1 .type-tag {
  color: #5dbb8a;
  background: rgba(93, 187, 138, 0.14);
}

.msg-card.kind-2 .type-tag {
  color: #e48375;
  background: rgba(228, 131, 117, 0.14);
}

.msg-card.kind-3 .type-tag {
  color: #dda65c;
  background: rgba(221, 166, 92, 0.14);
}

.msg-card.kind-4 .type-tag {
  color: var(--edop-color-primary-lift);
  background: rgba(110, 159, 232, 0.14);
}

.biz-source {
  overflow: hidden;
  font-size: 10px;
  font-weight: 500;
  color: var(--edop-text-on-dark-2);
  white-space: nowrap;
}

.biz-id {
  flex: none;
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
  font-variant-numeric: tabular-nums;
}

.biz-entry {
  overflow: hidden;
  font-size: 10px;
  font-weight: 500;
  color: var(--edop-color-primary-lift);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.msg-title {
  overflow: hidden;
  font-size: var(--edop-font-base);
  line-height: 1.32;
  color: var(--edop-text-on-dark-2);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.msg-card.unread .msg-title {
  font-weight: 600;
  color: var(--edop-text-on-dark);
}

.msg-title.handled {
  color: var(--edop-text-on-dark-4);
  text-decoration: line-through;
}

.msg-desc {
  display: flex;
  align-items: center;
  gap: 6px;
}

.handled-tag {
  flex: none;
  padding: 1px 6px;
  font-size: 9px;
  font-weight: 600;
  color: var(--edop-text-on-dark-3);
  background: rgba(255, 255, 255, 0.08);
  border-radius: 4px;
}

.desc-text {
  overflow: hidden;
  flex: 1;
  font-size: 11px;
  line-height: 1.5;
  color: var(--edop-text-on-dark-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.level-badge {
  flex: none;
  padding: 1px 6px;
  font-size: 9px;
  font-weight: 600;
  border-radius: 4px;
}

.level-badge.level-normal {
  color: var(--edop-text-on-dark-3);
  background: rgba(255, 255, 255, 0.08);
}

.level-badge.level-important {
  color: var(--edop-color-warning);
  background: rgba(221, 166, 92, 0.14);
}

.level-badge.level-urgent {
  color: var(--edop-color-danger);
  background: rgba(228, 131, 117, 0.14);
}

.msg-side {
  display: flex;
  flex: none;
  flex-direction: column;
  align-items: flex-end;
  gap: 6px;
}

.msg-time {
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
  white-space: nowrap;
  font-variant-numeric: tabular-nums;
}

.unread-dot {
  flex: none;
  width: 6px;
  height: 6px;
  background: var(--edop-color-primary);
  border-radius: var(--edop-radius-circle);
}

</style>
