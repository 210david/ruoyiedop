<template>
  <div class="home">
    <aside class="side">
      <div class="brand">
        <div class="logo">
          <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 12l2-2 4 4 8-8 4 4"/><path d="M3 18h18"/></svg>
        </div>
        <div class="brand-info">
          <div class="title">EDOP 工作台</div>
          <div class="user">{{ auth.username || '用户' }}</div>
        </div>
      </div>
      <nav class="nav">
        <div :class="['nav-item', active==='home'?'on':'']" @click="active='home'" title="工作台">
          <span class="icon-svg"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="7" height="7"/><rect x="14" y="3" width="7" height="7"/><rect x="3" y="14" width="7" height="7"/><rect x="14" y="14" width="7" height="7"/></svg></span>
          <span class="nav-text">工作台</span>
        </div>
        <!-- 流程：待办 + 已办 合并为一个入口（钉钉式，内部再分待我处理/我已处理/我创建的…） -->
        <div :class="['nav-item', active==='flow'?'on':'']" @click="active='flow'" title="流程">
          <span class="icon-svg"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="16" rx="2"/><path d="M3 9h18"/><path d="M8 14h6"/><path d="M15.5 16.5 18 14"/></svg></span>
          <span class="nav-text">流程</span>
          <span v-if="msgStore.unreadTodo" class="badge">{{ msgStore.unreadTodo }}</span>
        </div>
        <div :class="['nav-item', active==='msg'?'on':'']" @click="active='msg'" title="消息">
          <span class="icon-svg"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9"/><path d="M13.73 21a2 2 0 0 1-3.46 0"/></svg></span>
          <span class="nav-text">消息</span>
          <span v-if="msgStore.unreadMessage" class="badge">{{ msgStore.unreadMessage }}</span>
        </div>
        <div :class="['nav-item', active==='chat'?'on':'']" @click="active='chat'" title="聊天">
          <span class="icon-svg"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"/></svg></span>
          <span class="nav-text">聊天</span>
          <span v-if="msgStore.unreadChat" class="badge">{{ msgStore.unreadChat }}</span>
        </div>
        <div :class="['nav-item', active==='launch'?'on':'']" @click="active='launch'" title="发起流程">
          <span class="icon-svg"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><path d="M12 8v8"/><path d="M8 12h8"/></svg></span>
          <span class="nav-text">发起</span>
        </div>
        <div :class="['nav-item', active==='mc'?'on':'']" @click="active='mc'" title="模块中心">
          <span class="icon-svg"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="7" height="7"/><rect x="14" y="3" width="7" height="7"/><rect x="3" y="14" width="7" height="7"/><rect x="14" y="14" width="7" height="7"/></svg></span>
          <span class="nav-text">模块</span>
        </div>
      </nav>
      <!-- 打开网页端 (渐变卡片,视觉重点) -->
      <div class="web-card" @click="openWebHome" title="在新窗口打开网页端完整控制台">
        <div class="web-card-bg"></div>
        <div class="web-card-icon">
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><path d="M2 12h20"/><path d="M12 2a15.3 15.3 0 0 1 4 10 15.3 15.3 0 0 1-4 10 15.3 15.3 0 0 1-4-10 15.3 15.3 0 0 1 4-10z"/></svg>
        </div>
        <div class="web-card-body">
          <div class="web-card-title">打开网页端</div>
          <div class="web-card-sub">完整管理后台 · 新窗口</div>
        </div>
        <div class="web-card-arrow">
          <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M7 17L17 7"/><path d="M7 7h10v10"/></svg>
        </div>
      </div>
      <!-- Electron 客户端里隐藏"下载桌面端"按钮 (已在客户端里无需再下载) -->
      <div v-if="!isElectron" class="download-entry" @click="goDownload" title="下载 PC 客户端">
        <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><polyline points="7 10 12 15 17 10"/><line x1="12" y1="15" x2="12" y2="3"/></svg>
        下载桌面端
      </div>
      <div class="foot">
        <span :class="['dot', wsConnected?'ok':'bad']"></span>
        <span :class="['ws-text', wsConnected?'':'off']">{{ wsConnected ? '实时连接' : '连接中' }}</span>
        <span class="foot-right">
          <span
            v-if="canSwitch"
            class="srv-entry"
            :title="'当前服务器：' + currentBase + '（点击切换）'"
            @click="askSwitchServer"
          >服务器</span>
          <span v-if="isElectron" class="tray-entry" @click="hideToTray" title="关闭窗口时也会自动收进系统托盘">收进托盘</span>
          <span class="logout" @click="doLogout">退出</span>
        </span>
      </div>
    </aside>

    <div class="work">
      <!-- ===== 顶部通栏（钉钉式）：搜索 + 快捷入口，右侧让位原生窗口按钮 ===== -->
      <header :class="['topbar', { win: isElectron }]">
        <div class="tb-search">
          <svg class="tb-ico" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><circle cx="11" cy="11" r="7"/><path d="M20 20l-3.5-3.5"/></svg>
          <input
            ref="searchInput"
            v-model="searchKw"
            class="tb-input"
            :placeholder="searchPlaceholder"
            @focus="searchOpen = true"
            @input="onSearchInput"
            @keydown.down.prevent="moveCursor(1)"
            @keydown.up.prevent="moveCursor(-1)"
            @keydown.enter.prevent="pickCursor"
            @keydown.esc="closeSearch"
          />
          <kbd v-if="!searchKw" class="tb-kbd">Ctrl K</kbd>
          <button v-else class="tb-clear" title="清空" @click="clearSearch">✕</button>
        </div>

        <div class="tb-actions">
          <button class="tb-btn" title="打开网页端（新窗口）" @click="openWebHome">
            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><path d="M2 12h20"/><path d="M12 2a15.3 15.3 0 0 1 4 10 15.3 15.3 0 0 1-4 10 15.3 15.3 0 0 1-4-10 15.3 15.3 0 0 1 4-10z"/></svg>
          </button>
          <button v-if="isElectron" class="tb-btn" title="收进系统托盘（继续收消息）" @click="hideToTray">
            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 4v10"/><path d="M8 11l4 4 4-4"/><path d="M4 20h16"/></svg>
          </button>
        </div>

        <!-- 搜索结果（浮层） -->
        <div v-if="searchOpen && !onChatTab" class="tb-panel" @mousedown.prevent>
          <div v-if="!searchKw.trim()" class="tb-tip">输入关键词：找同事聊天、找会话、找待办、找模块</div>
          <div v-else-if="searching" class="tb-tip">搜索中…</div>
          <template v-else>
            <div v-for="g in searchGroups" :key="g.key" class="tb-group">
              <div class="tb-group-h">{{ g.label }}<span class="tb-group-n">{{ g.items.length }}</span></div>
              <div
                v-for="(it, i) in g.items"
                :key="g.key + i"
                :class="['tb-item', { cur: cursorKey === g.key + i }]"
                @mouseenter="cursorKey = g.key + i"
                @click="pickResult(g.key, it)"
              >
                <span class="tb-item-ico">{{ g.emoji }}</span>
                <span class="tb-item-t">{{ it.title }}</span>
                <span class="tb-item-s">{{ it.sub }}</span>
                <span class="tb-item-go">↵</span>
              </div>
            </div>
            <div v-if="!searchGroups.length" class="tb-tip">没有匹配「{{ searchKw }}」的同事 / 会话 / 待办 / 模块</div>
          </template>
        </div>
      </header>

      <main class="main">
      <!-- v-show 让 Panel 常驻内存,切走再切回来状态不丢 -->
      <Workbench v-show="active==='home'" @gotoApp="openInIframe" />
      <!-- 流程中心：待办/已办合并，左侧再分待我处理/我已处理/我创建的/抄送我的/草稿箱 -->
      <FlowCenter v-show="active==='flow'" :active="active==='flow'" @open="openInIframe" />
      <!-- 消息 Tab: 客户端原生消息中心（与网页端同一套 /system/message 接口，双向同步） -->
      <MessageCenter v-show="active==='msg'" :active="active==='msg'" @open="openInIframe" />
      <ChatPanel  v-show="active==='chat'" :active="active==='chat'" :filter-kw="active==='chat' ? searchKw : ''" ref="chatRef" />
      <FlowLaunchPanel v-show="active==='launch'" @launch="openInIframe" />
      <ModuleCenter v-show="active==='mc'" />

      <!-- iframe 嵌入 ruoyi-ui 业务模块 (钉钉 PC 客户端风格) -->
      <section v-show="active==='app'" class="app-embed">
        <header class="app-embed-header">
          <div class="app-embed-title">
            <span class="dot-color" :style="{ background: currentApp?.color }"></span>
            <span class="app-name">{{ currentApp?.name || '业务模块' }}</span>
            <span class="app-desc">{{ currentApp?.desc }}</span>
          </div>
          <div class="app-embed-actions">
            <button class="btn-open" @click="openInNewTab" title="新窗口打开">
              <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M18 13v6a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h6"/><polyline points="15 3 21 3 21 9"/><line x1="10" y1="14" x2="21" y2="3"/></svg>
              新窗口
            </button>
            <button class="btn-close" @click="active=prevActive" title="返回上一页面">
              <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="18" y1="6" x2="6" y2="18"/><line x1="6" y1="6" x2="18" y2="18"/></svg>
              关闭
            </button>
          </div>
        </header>
        <div class="app-embed-body">
          <iframe
            ref="appIframe"
            :src="iframeSrc"
            frameborder="0"
            allow="clipboard-read; clipboard-write"
            @load="iframeLoading=false"
          ></iframe>
          <div v-if="iframeLoading" class="app-embed-loading">
            <div class="loader"></div>
            <div>加载 {{ currentApp?.name }} 中...</div>
          </div>
        </div>
      </section>
      </main>
    </div>
  </div>
</template>

<script setup>
import { ref, computed, onMounted, onBeforeUnmount, watch, nextTick } from 'vue'
import { useRouter } from 'vue-router'
import { useAuthStore } from '@/stores/auth'
import { useMessageStore } from '@/stores/message'
import { useWs } from '@/utils/ws'
import { getServerUrl, hasConfig } from '@/utils/serverConfig'
import { syncSsoCookie, clearSsoCookie } from '@/utils/sso'
import { fetchChatSessions, fetchChatContacts, fetchTodoList } from '@/api'
import { ALL_APPS } from '@/constants/modules'
import FlowCenter from './FlowCenter.vue'
import MessageCenter from './MessageCenter.vue'
import ChatPanel from './ChatPanel.vue'
import Workbench from './Workbench.vue'
import FlowLaunchPanel from './FlowLaunchPanel.vue'
import ModuleCenter from './ModuleCenter.vue'

const router = useRouter()
const auth = useAuthStore()
const msgStore = useMessageStore()

/** 是否在 Electron 客户端里 (preload 会暴露 electronAPI) */
const isElectron = !!(window.electronAPI && window.electronAPI.setBadge)

// ========== 切换服务器 ==========
const serverInfo = ref(null)
const currentBase = computed(() => serverInfo.value?.base || location.origin)
// 未被管理员固定（env / locked 预置）时才允许在客户端内切换
const canSwitch = computed(() => isElectron && !!window.electronAPI?.switchServer && !serverInfo.value?.locked)

/** 切换服务器：确认 → 退出登录（清 token/WS/消息）→ 主进程清本地存储并回配置页 */
async function askSwitchServer() {
  const ok = window.confirm(`当前服务器：${currentBase.value}\n\n切换服务器将退出当前登录，并需要在新服务器重新登录。\n是否继续？`)
  if (!ok) return
  try { ws.disconnect() } catch (e) { /* ignore */ }
  clearSsoCookie()
  auth.logout()
  msgStore.$reset()
  const r = await window.electronAPI.switchServer()
  if (r && r.ok === false) {
    window.alert(r.error || '切换服务器失败')
    router.replace('/login')
  }
}

const active = ref('home')
const prevActive = ref('home')   // 记住从哪个 Tab 跳去 iframe 的, 关闭时回去
const wsConnected = ref(false)
const ws = useWs()

/** iframe 嵌入业务模块状态 */
const currentApp = ref(null)   // { name, path, color, desc }
const iframeSrc  = ref('')     // ruoyi-ui URL + ssoToken
const iframeLoading = ref(false)
/**
 * 管理端(ruoyi-ui)站点地址
 *   - 开发: vite proxy 之外直连 8082
 *   - 生产: 客户端页面本身由服务器下发, 用当前 origin(或已配置的服务器地址去掉 /prod-api)
 *   ⚠️ 不能写死 localhost:8082 —— 装到用户机器上 localhost 是用户本机, iframe 全部打不开
 */
const webBase = (() => {
  if (import.meta.env.DEV) return 'http://localhost:8082'
  try {
    const cfg = hasConfig() ? getServerUrl() : ''
    const base = cfg ? cfg.replace(/\/prod-api\/?$/i, '') : ''
    if (base) return base
  } catch (e) { /* ignore */ }
  return window.location.origin
})()

/** 消息 Tab 已改为客户端原生页面 MessageCenter.vue（不再嵌 iframe），这里只保留 webBase */

/** Workbench/FlowLaunchPanel emit → Home 接收 → 切到 active='app' 并嵌 iframe */
function openInIframe(app) {
  prevActive.value = active.value  // 记住从哪个 Tab 来的
  currentApp.value = app
  iframeLoading.value = true
  // 同源关键一步：把客户端 token 写成管理端读取的 Admin-Token Cookie，
  // iframe 内管理端守卫直接判定已登录，不再弹登录页
  const sso = syncSsoCookie(auth.token)
  // path 可能带 query (如 /flow/launch/create?key=leave)，用 URL 构造器正确合并
  const u = new URL(app.path, webBase)
  if (sso) u.searchParams.set('ssoToken', sso)
  u.searchParams.set('embedded', '1')
  u.searchParams.set('_t', String(Date.now()))
  iframeSrc.value = u.toString()
  active.value = 'app'
}

/** 侧边栏「网页端」按钮 → 新窗口打开 ruoyi-ui 首页 (完整管理后台) */
function openWebHome() {
  const sso = syncSsoCookie(auth.token)
  const u = new URL('/', webBase)
  if (sso) u.searchParams.set('ssoToken', sso)
  u.searchParams.set('_t', String(Date.now()))
  window.open(u.toString(), '_blank', 'noopener,noreferrer')
}

/** 新窗口打开 (用户主动点时用) */
function openInNewTab() {
  if (!currentApp.value) return
  const sso = syncSsoCookie(auth.token)
  const u = new URL(currentApp.value.path, webBase)
  if (sso) u.searchParams.set('ssoToken', sso)
  window.open(u.toString(), '_blank', 'width=' + screen.availWidth + ',height=' + screen.availHeight + ',menubar=no,toolbar=no,location=no')
}

/** 切出 iframe 时 (比如点侧边栏其他 tab) → 停止加载,省内存 */
watch(active, (val) => {
  // 换页就清掉搜索词，免得「聊天页的过滤词」带到别的页、或别页的结果留在输入框里
  searchKw.value = ''
  todoHits.value = []
  closeSearch()
  if (val !== 'app') {
    // 不销毁 iframe DOM (v-show), 但可以清空 src 让浏览器停止请求
    // 这里保留 src 让用户再点回来时状态还在
  }
})

/** ============ 顶部通栏搜索（全局：同事 / 会话 / 待办 / 模块） ============ */
const searchKw = ref('')
const searchOpen = ref(false)
const searching = ref(false)
const cursorKey = ref('')
const searchInput = ref(null)
const chatRef = ref(null)

/** 数据源缓存（60 秒内不重复拉，避免每敲一个字都打接口） */
const srcCache = { sessions: [], contacts: [], at: 0 }
let searchTimer = null
let todoSeq = 0

/** 聊天页只有「一个」搜索框：顶部这条直接过滤左侧会话/通讯录，不再弹浮层 */
const onChatTab = computed(() => active.value === 'chat')
const searchPlaceholder = computed(() => onChatTab.value ? '搜索会话或联系人' : '搜索同事、会话、待办、模块')

async function loadSearchSource() {
  if (srcCache.at && Date.now() - srcCache.at < 60000) return
  const [ss, cs] = await Promise.all([
    fetchChatSessions().catch(() => null),
    fetchChatContacts().catch(() => null)
  ])
  // 接口统一返回 { code, data }（会话/通讯录都在 data 里）
  const pick = (r) => Array.isArray(r) ? r : (Array.isArray(r?.data) ? r.data : [])
  srcCache.sessions = pick(ss)
  srcCache.contacts = pick(cs)
  srcCache.at = Date.now()
}

/** 待办走后端 title 过滤（和网页端同一个参数），只取前 5 条 */
const todoHits = ref([])
async function searchTodos(kw) {
  const seq = ++todoSeq
  try {
    const res = await fetchTodoList({ pageNum: 1, pageSize: 5, title: kw })
    if (seq !== todoSeq) return          // 已经被更新的输入作废
    todoHits.value = res?.rows || []
  } catch (e) {
    if (seq === todoSeq) todoHits.value = []
  }
}

const searchGroups = computed(() => {
  const kw = searchKw.value.trim().toLowerCase()
  if (!kw) return []
  const hit = (s) => String(s || '').toLowerCase().includes(kw)
  const groups = []

  if (todoHits.value.length) {
    groups.push({
      key: 'todo', label: '待办', emoji: '📋',
      items: todoHits.value.map(t => ({
        title: t.taskName || t.name || '待办任务',
        sub: [t.processName || t.procDefName, t.startUserName].filter(Boolean).join(' · '),
        raw: t
      }))
    })
  }

  const sess = srcCache.sessions.filter(s => hit(s.partnerName)).slice(0, 5)
  if (sess.length) {
    groups.push({
      key: 'chat', label: '会话', emoji: '💬',
      items: sess.map(s => ({ title: s.partnerName || '未知用户', sub: s.lastContent || '', raw: s }))
    })
  }

  const cts = srcCache.contacts
    .filter(c => hit(c.nickName || c.userName) || hit(c.deptName))
    .slice(0, 5)
  if (cts.length) {
    groups.push({
      key: 'ct', label: '同事', emoji: '👤',
      items: cts.map(c => ({ title: c.nickName || c.userName, sub: c.deptName || '', raw: c }))
    })
  }

  const apps = ALL_APPS
    .filter(a => hit(a.name) || hit(a.desc) || (a.tags || []).some(hit))
    .slice(0, 5)
  if (apps.length) {
    groups.push({
      key: 'app', label: '模块', emoji: '🧩',
      items: apps.map(a => ({ title: a.name, sub: a.desc || '', raw: a }))
    })
  }
  return groups
})

/** 光标在「扁平化结果」里的下标，只用于上下键 */
const flat = computed(() => searchGroups.value.flatMap(g => g.items.map((it, i) => ({ groupKey: g.key, item: it, id: g.key + i }))))

function onSearchInput() {
  searchOpen.value = true
  cursorKey.value = ''
  const kw = searchKw.value.trim()
  if (!kw) { todoHits.value = []; searching.value = false; return }
  // 聊天页：关键词只用来过滤会话/通讯录，不用查待办、不弹浮层
  if (onChatTab.value) { todoHits.value = []; searching.value = false; return }
  searching.value = !srcCache.at
  if (searchTimer) clearTimeout(searchTimer)
  searchTimer = setTimeout(async () => {
    await loadSearchSource()
    if (kw) await searchTodos(kw)
    searching.value = false
  }, 220)
}

function moveCursor(step) {
  if (!flat.value.length) return
  const idx = flat.value.findIndex(x => x.id === cursorKey.value)
  let next = idx + step
  if (next < 0) next = flat.value.length - 1
  if (next >= flat.value.length) next = 0
  cursorKey.value = flat.value[next].id
}

function pickCursor() {
  const cur = flat.value.find(x => x.id === cursorKey.value) || flat.value[0]
  if (cur) pickResult(cur.groupKey, cur.item)
}

function closeSearch() {
  searchOpen.value = false
  cursorKey.value = ''
}

function clearSearch() {
  searchKw.value = ''
  todoHits.value = []
  searchInput.value?.focus()
}

/** 选中一条结果 → 跳到对应页面并带上上下文 */
function pickResult(groupKey, it) {
  const kw = searchKw.value.trim()
  closeSearch()
  if (groupKey === 'todo') {
    active.value = 'flow'
    nextTick(() => {
      // FlowCenter 收到后切到「待我处理」并按标题过滤，省得用户再找一遍
      window.dispatchEvent(new CustomEvent('edop:flow-search', { detail: it.title }))
    })
  } else if (groupKey === 'chat') {
    active.value = 'chat'
    nextTick(() => chatRef.value?.openSession?.(it.raw))
  } else if (groupKey === 'ct') {
    active.value = 'chat'
    nextTick(() => chatRef.value?.openWithContact?.(it.raw))
  } else if (groupKey === 'app') {
    openInIframe(it.raw)
  }
  if (kw) searchKw.value = ''
}

/** Ctrl+K / ⌘K 聚焦搜索；点空白处收起 */
function onGlobalKey(e) {
  if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'k') {
    e.preventDefault()
    searchOpen.value = true
    searchInput.value?.focus()
  }
}
function onDocClick(e) {
  if (!searchOpen.value) return
  const bar = e.target?.closest?.('.topbar')
  if (!bar) closeSearch()
}

/** 总未读数 — computed 只读 store,Home.vue 永远不写入! */
const totalUnread = computed(() =>
  msgStore.unreadTodo + msgStore.unreadMessage + msgStore.unreadChat
)

/** 当总未读数变化时 → 更新 Electron 任务栏角标 */
watch(totalUnread, (n) => {
  if (window.electronAPI?.setBadge) {
    window.electronAPI.setBadge(n)
  }
  document.title = n ? `(${n}) EDOP 工作台` : 'EDOP 工作台'
})

/**
 * ⚠️ 单一数据源原则(SSOT):
 *   FlowCenter   onMounted → fetchTodoCounts     → msgStore.unreadTodo（待办角标）
 *   MessagePanel onMounted → fetchDesktopMessages → msgStore.setMessages()
 *   ChatPanel    onMounted → fetchChatSessions    → msgStore.setSessions()
 *
 * Home.vue 只读 store 展示角标,永远不做全量写入!
 * 唯一写入:WS 推送时做**增量** ++(不覆盖)
 *
 * 彻底杜绝"多个 async 写同字段"的竞态问题!
 */

/** 弹系统通知 */
function notify(title, body) {
  if (window.electronAPI?.notify) {
    window.electronAPI.notify({ title, body })
    return
  }
  if ('Notification' in window) {
    if (Notification.permission === 'granted') {
      new Notification(title, { body })
    } else if (Notification.permission !== 'denied') {
      Notification.requestPermission().then(p => {
        if (p === 'granted') new Notification(title, { body })
      })
    }
  }
}

function doLogout() {
  ws.disconnect()
  clearSsoCookie()
  auth.logout()
  msgStore.$reset()
  router.replace('/login')
}

/** 收进系统托盘（隐藏栏）；托盘图标有未读时会闪烁提醒 */
function hideToTray() {
  if (window.electronAPI?.hideToTray) window.electronAPI.hideToTray()
}

/** 跳转到下载页 */
function goDownload() {
  const host = window.location.hostname || 'localhost'
  const port = window.location.port === '5173' ? ':82' : (window.location.port ? ':' + window.location.port : '')
  window.open(`${window.location.protocol}//${host}${port}/desktop/`, '_blank')
}

// ============ WS 事件处理(只做增量 ++,不覆盖 store) ============
function onWsOpen() { wsConnected.value = true }
function onWsClose() { wsConnected.value = false }

function onWsMessage(data) {
  // type=3 审批 / type=4 待办 → 只点亮 Todo Tab,不推入 msg 数据源
  // (消息 Tab 只管 type=1/2, type=3/4 由流程中心单独承载)
  const t = String(data?.type || '')
  if (t === '3' || t === '4' || String(data?.bizSource) === 'flow') {
    msgStore.unreadTodo++
    notify('📋 新待办', (data?.content || data?.title || '您有一个新的待办任务').slice(0, 100))
  } else {
    // type=1 系统 / type=2 预警 → 正常进消息
    msgStore.pushMessage(data)
    msgStore.unreadMessage++
    notify(data?.messageTitle || data?.title || '系统消息', (data?.messageContent || data?.content || '').slice(0, 80))
  }
}

/**
 * 系统消息中心推送(MessageHelper → WS)
 * data: { messageId, type, level, bizSource, title, content, redirectUrl }
 * type: 1=系统通知 2=业务预警 3=审批消息 4=待办事项
 */
function onWsSystemMessage(data) {
  // 分流: type=1/2 → 消息 Tab; type=3/4 + bizSource=flow → 待办 Tab
  const t = String(data?.type || '')
  const biz = String(data?.bizSource || '')
  const isTodoType = (t === '3' || t === '4' || biz === 'flow')

  if (isTodoType) {
    msgStore.unreadTodo++
  } else {
    msgStore.unreadMessage++
  }

  // 桌面通知
  const icon = isTodoType ? '📋' : t === '2' ? '⚠️' : '🔔'
  notify(`${icon} ${data?.title || '新消息'}`, (data?.content || '').slice(0, 100))

  // 已在消息 Tab 且当前消息属于 type=1/2 → 刷新列表
  if (active.value === 'msg' && !isTodoType && typeof msgStore.fetchMessages === 'function') {
    msgStore.fetchMessages()
  }
}

function onWsTodo(data) {
  msgStore.unreadTodo++
  notify('📋 新待办', data?.taskName || data?.title || '您有一个新的待办任务')
}
function onWsChat(data) {
  msgStore.unreadChat++
  notify('💬 新聊天消息', data?.content || '您收到一条新消息')
}

/** 构造 wsUrl 模板(不带 token,token 动态拼) — 从用户配置读服务器地址 */
function buildWsUrl() {
  let host
  if (import.meta.env.DEV) {
    // 热部署：WS 直连本地后端 82（后端自带 /ws/push，无需 nginx）
    host = 'http://localhost:82'
  } else if (hasConfig()) {
    // 用户配置的完整 URL
    host = getServerUrl()
  } else {
    host = window.location.origin
  }
  // http→ws, https→wss
  const wsProto = host.startsWith('https') ? 'wss' : 'ws'
  // 配置里可能带 /prod-api 前缀; WS 走 nginx 的 /ws/ 独立代理, 需剥掉前缀
  const rest = host.replace(/^https?:\/\//, '').replace(/\/+$/, '').replace(/\/prod-api$/, '')
  return `${wsProto}://${rest}/ws/push`
}

/** Cookie 保活：管理端自身 401 会 removeToken 把 Admin-Token 删掉，
 *  这里定期 + 切回前台时自动补写，避免「跳一次要登录一次」 */
let ssoTimer = null
function keepSsoAlive() {
  if (auth.token) syncSsoCookie(auth.token)
}

onMounted(() => {
  // 进入工作台即同步一次登录态 Cookie，保证之后任何 iframe / 新标签打开管理端都免登录
  // 顶部右侧的系统窗口按钮底色 = 白色通栏
  window.electronAPI?.setTitleBar?.({ color: '#ffffff', symbolColor: '#4e5969' })
  if (isElectron && window.electronAPI?.getServerInfo) {
    window.electronAPI.getServerInfo().then(i => { serverInfo.value = i }).catch(() => {})
  }
  keepSsoAlive()
  ssoTimer = setInterval(keepSsoAlive, 60000)
  window.addEventListener('focus', keepSsoAlive)
  document.addEventListener('visibilitychange', keepSsoAlive)
  // 顶部通栏：Ctrl+K 唤起搜索 / 点空白收起
  window.addEventListener('keydown', onGlobalKey)
  document.addEventListener('mousedown', onDocClick)
  // 搜索用到的会话 / 通讯录先预热，用户一敲就出结果
  loadSearchSource()
  if ('Notification' in window && Notification.permission === 'default') {
    Notification.requestPermission()
  }
  // 1. 先注册所有 WS handler(必须在 connect 之前,避免 OPEN 事件丢失)
  ws.on('OPEN', onWsOpen)
  ws.on('CLOSE', onWsClose)
  ws.on('MESSAGE', onWsMessage)
  ws.on('SYSTEM_MESSAGE', onWsSystemMessage)
  ws.on('TODO', onWsTodo)
  ws.on('CHAT', onWsChat)
  // 2. token 存在时立刻 connect;watch 兜底 Pinia 恢复时序
  if (auth.token) {
    useWs(buildWsUrl() + '?token=' + auth.token).connect()
  }
})

/** 兜底:Pinia store 从 localStorage 恢复 token 后触发 connect(刷新页面时序问题) */
watch(() => auth.token, (t) => {
  if (t && ws.readyState !== 1) {
    useWs(buildWsUrl() + '?token=' + t).connect()
  }
})

onBeforeUnmount(() => {
  if (ssoTimer) { clearInterval(ssoTimer); ssoTimer = null }
  if (searchTimer) { clearTimeout(searchTimer); searchTimer = null }
  window.removeEventListener('focus', keepSsoAlive)
  document.removeEventListener('visibilitychange', keepSsoAlive)
  window.removeEventListener('keydown', onGlobalKey)
  document.removeEventListener('mousedown', onDocClick)
  ws.off('OPEN', onWsOpen)
  ws.off('CLOSE', onWsClose)
  ws.off('MESSAGE', onWsMessage)
  ws.off('SYSTEM_MESSAGE', onWsSystemMessage)
  ws.off('TODO', onWsTodo)
  ws.off('CHAT', onWsChat)
})
</script>

<style scoped>
/* ========== 钉钉风格: 整屏铺开, 无边距无悬浮 ========== */
.home {
  height: 100%;
  display: flex;
  box-sizing: border-box;
  background: #ffffff;     /* 整屏白, 不悬浮 */
  font-family: -apple-system, BlinkMacSystemFont, "PingFang SC", "Microsoft YaHei", "Helvetica Neue", sans-serif;
  color: #e9eaec;
}

/* ========== 侧边栏: 钉钉深灰 #2f3135 ========== */
.side {
  width: 200px;
  background: #2f3135;
  color: #b0b3b8;
  display: flex; flex-direction: column; flex-shrink: 0;
  border-right: 1px solid #2a2c30;
}

/* 品牌区: 与顶部通栏同高(52px)，两条底边对齐成一条干净的缝 */
.brand {
  height: 52px; box-sizing: border-box;
  padding: 0 14px; display: flex; align-items: center; gap: 10px;
  border-bottom: 1px solid #3a3d42;
}
.logo {
  width: 30px; height: 30px; flex-shrink: 0;
  background: linear-gradient(135deg, #1677ff 0%, #4096ff 100%);
  color: #fff; border-radius: 8px;
  display: flex; align-items: center; justify-content: center;
  font-weight: 700; font-size: 14px;
}
.brand-info { flex: 1; min-width: 0; }
.brand-info .title { font-size: 13px; font-weight: 600; color: #f5f6f7; }
.brand-info .user   { font-size: 11px; color: #8c8f95; margin-top: 1px; }

/* 网页端渐变卡片 */
.web-card {
  position: relative; overflow: hidden;
  margin: 12px 10px 8px; padding: 12px 12px;
  display: flex; align-items: center; gap: 10px;
  border-radius: 8px; cursor: pointer;
  background: linear-gradient(135deg, #1677ff 0%, #0958d9 100%);
  transition: opacity .2s ease;
}
.web-card:hover { opacity: .92; }
.web-card-bg {
  position: absolute; inset: 0; pointer-events: none;
  background: radial-gradient(circle at 85% 20%, rgba(255,255,255,.18) 0%, transparent 45%);
}
.web-card-icon {
  position: relative; z-index: 1;
  width: 32px; height: 32px; flex-shrink: 0;
  background: rgba(255,255,255,.18);
  border-radius: 7px;
  display: flex; align-items: center; justify-content: center;
  color: #fff;
}
.web-card-body { flex: 1; min-width: 0; position: relative; z-index: 1; color: #fff; }
.web-card-title { font-size: 13px; font-weight: 600; letter-spacing: .2px; }
.web-card-sub   { font-size: 11px; opacity: .8; margin-top: 2px; }
.web-card-arrow {
  position: relative; z-index: 1; color: rgba(255,255,255,.85);
}

/* ========== 导航菜单 ========== */
.nav { flex: 1; padding: 10px 8px; }
.nav-item {
  position: relative;
  padding: 9px 12px; margin: 2px 0;
  font-size: 13.5px; cursor: pointer;
  display: flex; align-items: center; gap: 11px;
  border-radius: 6px;
  transition: background-color .18s ease, color .18s ease;
  color: #b0b3b8;
}
.nav-item .icon-svg { width: 18px; height: 18px; flex-shrink: 0; }
.nav-item .nav-text { flex: 1; }
.nav-item:hover { background: #3a3d42; color: #f5f6f7; }

/* 激活态: 钉钉蓝底 + 无左侧竖条 (钉钉风格是整块高亮) */
.nav-item.on {
  background: #1677ff;
  color: #ffffff; font-weight: 500;
}
.nav-item.on .icon-svg { color: #ffffff; }
.nav-item.on:hover { background: #1677ff; color: #ffffff; }

/* 角标: 钉钉红色小圆点 */
.badge {
  background: #f5222d;
  color: #fff; border-radius: 10px;
  padding: 0 6px; font-size: 10.5px; min-width: 18px; height: 16px;
  display: inline-flex; align-items: center; justify-content: center;
  font-weight: 500;
}

/* 下载入口 */
.download-entry {
  margin: 8px 10px 4px; padding: 10px 12px;
  font-size: 12.5px; text-align: center;
  background: #3a3d42; color: #e9eaec;
  border-radius: 6px; cursor: pointer;
  display: flex; align-items: center; justify-content: center; gap: 6px;
  transition: background-color .18s;
}
.download-entry:hover { background: #44474d; }

/* 底部连接状态 */
.foot {
  padding: 10px 14px; border-top: 1px solid #3a3d42;
  font-size: 11.5px; display: flex; align-items: center; gap: 6px; color: #8c8f95;
  flex-wrap: wrap; row-gap: 5px;
}
.foot-right { margin-left: auto; display: flex; align-items: center; gap: 8px; }
.foot .ws-text { white-space: nowrap; }
.dot { width: 6px; height: 6px; border-radius: 50%; }
.dot.ok { background: #52c41a; }
.dot.bad { background: #5a5d63; }
.ws-text { color: #8c8f95; }
.ws-text.off { color: #5a5d63; }
.logout { cursor: pointer; color: #8c8f95; transition: color .15s; }
.logout:hover { color: #ff7875; }
.tray-entry { cursor: pointer; color: #8c8f95; padding: 0 2px; transition: color .15s; white-space: nowrap; }
.tray-entry:hover { color: #4dabf7; }
.srv-entry { cursor: pointer; color: #8c8f95; padding: 0 2px; transition: color .15s; white-space: nowrap; }
.srv-entry:hover { color: #e8b4a0; }

/* ========== 全局: 滚动条 ========== */
/* ========== 顶部通栏（钉钉式）：没有系统标题栏，这一条就是标题区 ========== */
.work { flex: 1; min-width: 0; display: flex; flex-direction: column; }
.main { min-height: 0; }

.topbar {
  position: relative; z-index: 30;
  height: 52px; flex-shrink: 0;
  display: flex; align-items: center; gap: 8px;
  padding: 0 10px 0 16px;
  background: #ffffff;
  border-bottom: 1px solid #eff1f4;
  /* 窗口拖动靠这条（无边框后系统不再提供拖动区） */
  -webkit-app-region: drag;
  app-region: drag;
}
/* 客户端里右侧让出系统 最小化/最大化/关闭 的位置 */
.topbar.win { padding-right: 150px; }

/* 搜索框 */
.tb-search {
  position: relative;
  flex: 0 1 520px; min-width: 180px;
  display: flex; align-items: center; gap: 7px;
  height: 32px; padding: 0 10px;
  border-radius: 8px;
  background: #f2f3f5;
  border: 1px solid transparent;
  transition: background-color .16s ease, border-color .16s ease;
  -webkit-app-region: no-drag;
  app-region: no-drag;
}
.tb-search:hover { background: #eceef1; }
.tb-search:focus-within { background: #fff; border-color: #1677ff; box-shadow: 0 0 0 3px rgba(22,119,255,.10); }
.tb-ico { color: #8a919c; flex-shrink: 0; }
.tb-input {
  flex: 1; min-width: 0; height: 100%;
  border: 0; outline: 0; background: transparent;
  font-size: 13px; color: #1f2329;
  font-family: inherit;
}
.tb-input::placeholder { color: #9096a2; }
.tb-kbd {
  flex-shrink: 0; font-size: 10.5px; color: #9aa0aa;
  padding: 1px 5px; border: 1px solid #dcdfe4; border-radius: 4px;
  background: #fff; font-family: inherit;
}
.tb-clear {
  flex-shrink: 0; width: 16px; height: 16px; border: 0; padding: 0;
  border-radius: 50%; background: #d3d6db; color: #fff;
  font-size: 9px; line-height: 16px; cursor: pointer;
}
.tb-clear:hover { background: #b8bcc4; }

/* 右侧快捷入口 */
.tb-actions { margin-left: auto; display: flex; align-items: center; gap: 2px; -webkit-app-region: no-drag; app-region: no-drag; }
.tb-btn {
  width: 30px; height: 30px; border: 0; border-radius: 7px;
  background: transparent; color: #6b7280;
  display: flex; align-items: center; justify-content: center;
  cursor: pointer; transition: background-color .15s ease, color .15s ease;
}
.tb-btn:hover { background: #f2f3f5; color: #1677ff; }

/* 搜索结果浮层 */
.tb-panel {
  position: absolute; left: 16px; top: 46px;
  width: 460px; max-height: 460px; overflow-y: auto;
  background: #fff; border: 1px solid #e9ebef; border-radius: 10px;
  box-shadow: 0 12px 32px rgba(15, 23, 42, .14);
  padding: 6px; box-sizing: border-box;
  -webkit-app-region: no-drag; app-region: no-drag;
}
.tb-group { padding: 2px 0; }
.tb-group + .tb-group { border-top: 1px solid #f2f3f5; margin-top: 2px; }
.tb-group-h {
  display: flex; align-items: center; gap: 6px;
  padding: 6px 8px 4px; font-size: 11px; color: #9aa0aa; font-weight: 600;
}
.tb-group-n { color: #c3c7cf; font-weight: 400; }
.tb-item {
  display: flex; align-items: center; gap: 8px;
  padding: 7px 8px; border-radius: 6px; cursor: pointer;
}
.tb-item.cur, .tb-item:hover { background: #f0f6ff; }
.tb-item-ico { width: 18px; text-align: center; flex-shrink: 0; font-size: 13px; }
.tb-item-t {
  font-size: 13px; color: #1f2329; flex-shrink: 0; max-width: 200px;
  overflow: hidden; text-overflow: ellipsis; white-space: nowrap;
}
.tb-item-s {
  flex: 1; min-width: 0; font-size: 11.5px; color: #9aa0aa;
  overflow: hidden; text-overflow: ellipsis; white-space: nowrap;
}
.tb-item-go { color: #c3c7cf; font-size: 11px; flex-shrink: 0; }
.tb-tip { padding: 14px 10px; font-size: 12.5px; color: #9aa0aa; text-align: center; }

/* 侧边栏品牌区 = 客户端左上的拖动把手 */
.brand { -webkit-app-region: drag; app-region: drag; }

.home :deep(::-webkit-scrollbar) { width: 5px; height: 5px; }
.home :deep(::-webkit-scrollbar-track) { background: transparent; }
.home :deep(::-webkit-scrollbar-thumb) { background: #d4d7dc; border-radius: 3px; }
.home :deep(::-webkit-scrollbar-thumb:hover) { background: #b7bbc3; }
.home :deep(*) { scrollbar-width: thin; scrollbar-color: #d4d7dc transparent; }

/* 侧边栏滚动条 (深色背景上用深灰) */
.home :deep(.side .nav)::-webkit-scrollbar-thumb { background: #4a4d53; border-radius: 3px; }
.home :deep(.side .nav)::-webkit-scrollbar-thumb:hover { background: #5a5d63; }

/* ========== 主内容区: 钉钉白色通栏, 无边框无悬浮 ========== */
.main {
  flex: 1;
  display: flex;
  flex-direction: column;
  overflow: hidden;
  background: #f5f6f8;
  position: relative;
}

.main > * {
  flex: 1;
  min-height: 0;
}

/* ========== 消息 Tab iframe ========== */
.msg-embed { position: relative; height: 100%; background: #fff; }
.msg-iframe { width: 100%; height: 100%; border: 0; display: block; }
.msg-loading {
  position: absolute; inset: 0;
  display: flex; flex-direction: column; align-items: center; justify-content: center;
  gap: 12px; color: #9ca3af; font-size: 13px; background: #fff;
}
.msg-loading .loader {
  width: 28px; height: 28px; border-radius: 50%;
  border: 3px solid #e5e7eb; border-top-color: #1677ff;
  animation: spin 1s linear infinite;
}
@keyframes spin { to { transform: rotate(360deg) } }

/* ========== iframe 嵌入业务模块 ========== */
.app-embed {
  height: 100%;
  display: flex;
  flex-direction: column;
  background: #f5f6f8;
}
.app-embed-header {
  display: flex; justify-content: space-between; align-items: center;
  padding: 10px 18px;
  border-bottom: 1px solid #e4e5e9;
  background: #fff;
  flex-shrink: 0;
}
.app-embed-title { display: flex; align-items: center; gap: 10px; }
.app-embed-title .dot-color { width: 8px; height: 8px; border-radius: 50%; }
.app-embed-title .app-name { font-size: 14px; font-weight: 600; color: #1f2937; }
.app-embed-title .app-desc { font-size: 12px; color: #9ca3af; margin-left: 6px; }
.app-embed-actions { display: flex; gap: 8px; }
.app-embed-actions button {
  display: inline-flex; align-items: center; gap: 5px;
  padding: 5px 12px; border-radius: 6px;
  border: 1px solid #e5e7eb; background: #fff; color: #4b5563;
  font-size: 12px; cursor: pointer;
  transition: all .15s;
}
.app-embed-actions button:hover { border-color: #1677ff; color: #1677ff; background: #e6f4ff; }
.app-embed-body { flex: 1; position: relative; background: #f5f6f8; overflow: hidden; }
.app-embed-body iframe { width: 100%; height: 100%; border: 0; display: block; }
.app-embed-loading {
  position: absolute; inset: 0;
  display: flex; flex-direction: column; align-items: center; justify-content: center;
  gap: 12px; color: #6b7280; font-size: 13px;
  background: rgba(245,246,248,.85);
}
.app-embed-loading .loader {
  width: 28px; height: 28px; border-radius: 50%;
  border: 3px solid #e5e7eb; border-top-color: #1677ff;
  animation: spin 1s linear infinite;
}
@keyframes spin { to { transform: rotate(360deg) } }
</style>
