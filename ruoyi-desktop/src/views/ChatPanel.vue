<template>
  <div class="chat-panel"
       @dragover.prevent="dragging = true"
       @dragleave="onDragLeave"
       @drop.prevent="onDrop">
    <!-- ========== 左侧: 会话 / 通讯录 ========== -->
    <aside class="ct-left">
      <div class="ct-tabs">
        <div :class="['ct-tab', tab === 'sessions' ? 'on' : '']" @click="tab = 'sessions'">
          消息
          <span v-if="msgStore.unreadChat" class="ct-badge">{{ msgStore.unreadChat > 99 ? '99+' : msgStore.unreadChat }}</span>
        </div>
        <div :class="['ct-tab', tab === 'contacts' ? 'on' : '']" @click="tab = 'contacts'">通讯录</div>
      </div>

      <div class="ct-list">
        <!-- 会话列表 -->
        <template v-if="tab === 'sessions'">
          <div v-if="!filteredSessions.length" class="ct-empty">
            {{ keyword ? '没有匹配的会话' : '暂无会话，去通讯录发起聊天' }}
          </div>
          <div v-for="s in filteredSessions" :key="s.sessionId"
               :class="['ct-item', activeSid === s.sessionId ? 'on' : '']"
               @click="openSession(s)">
            <div class="ct-ava">
              <img v-if="avatarUrlOf(partnerIdOf(s))" :src="avatarUrlOf(partnerIdOf(s))" alt="" />
              <span v-else>{{ initialOf(s.partnerName) }}</span>
            </div>
            <div class="ct-info">
              <div class="ct-name-row">
                <span class="ct-name">{{ s.partnerName || '未知用户' }}</span>
                <span class="ct-time">{{ fmtListTime(s.lastMsgTime) }}</span>
              </div>
              <div class="ct-preview">{{ previewOf(s.lastMsgContent) }}</div>
            </div>
            <span v-if="sessionUnread(s)" class="ct-dot">{{ sessionUnread(s) > 99 ? '99+' : sessionUnread(s) }}</span>
          </div>
        </template>

        <!-- 通讯录 -->
        <template v-else>
          <div v-if="loadingContacts" class="ct-empty">加载中…</div>
          <div v-else-if="!filteredContacts.length" class="ct-empty">
            {{ keyword ? '没有匹配的联系人' : '暂无可聊用户' }}
          </div>
          <div v-for="c in filteredContacts" :key="c.userId"
               :class="['ct-item', activePartnerId === c.userId ? 'on' : '']"
               @click="openWithContact(c)">
            <div class="ct-ava">
              <img v-if="avatarUrlOf(c.userId)" :src="avatarUrlOf(c.userId)" alt="" />
              <span v-else>{{ initialOf(c.nickName || c.userName) }}</span>
            </div>
            <div class="ct-info">
              <div class="ct-name-row"><span class="ct-name">{{ c.nickName || c.userName }}</span></div>
              <div class="ct-preview">{{ c.deptName || '' }}</div>
            </div>
            <span class="ct-online" :class="{ on: isOnline(c.userId) }" :title="isOnline(c.userId) ? '在线' : '离线'"></span>
          </div>
        </template>
      </div>
    </aside>

    <!-- ========== 右侧: 聊天窗口 ========== -->
    <main class="ct-main">
      <template v-if="activePartnerId">
        <header class="ct-head">
          <div class="ct-head-left">
            <div class="ct-ava ct-head-ava">
              <img v-if="avatarUrlOf(activePartnerId)" :src="avatarUrlOf(activePartnerId)" alt="" />
              <span v-else>{{ initialOf(currentPartnerName) }}</span>
            </div>
            <div class="ct-head-info">
              <div class="ct-head-name">{{ currentPartnerName }}</div>
              <div class="ct-head-status">
                <span class="ct-head-dot" :class="onlineStatus ? 'on' : 'off'"></span>
                {{ onlineStatus ? '在线' : '离线' }}
              </div>
            </div>
          </div>
        </header>

        <!-- 消息流 -->
        <div ref="msgBoxRef" class="ct-msg" @scroll="onScroll">
          <div ref="msgInnerRef" class="ct-msg-inner">
            <div v-if="loadingHistory" class="ct-empty">加载中…</div>

            <div v-else-if="!history.length" class="ct-empty-big">
              <div class="ct-empty-ico">
                <svg width="46" height="46" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.4"
                     stroke-linecap="round" stroke-linejoin="round">
                  <path d="M21 11.5a8.38 8.38 0 0 1-.9 3.8 8.5 8.5 0 0 1-7.6 4.7 8.38 8.38 0 0 1-3.8-.9L3 21l1.9-5.7a8.38 8.38 0 0 1-.9-3.8 8.5 8.5 0 0 1 4.7-7.6 8.38 8.38 0 0 1 3.8-.9h.5a8.48 8.48 0 0 1 8 8v.5z"/>
                </svg>
              </div>
              <div class="ct-empty-txt">还没有消息，发一条打个招呼吧</div>
            </div>

            <template v-else>
              <template v-for="it in renderList" :key="it.key">
                <div v-if="it.kind === 'day'" class="ct-day"><span>{{ it.label }}</span></div>

                <div v-else :class="['ct-row', isMine(it.m) ? 'mine' : 'his']">
                  <div v-if="!isMine(it.m)" class="ct-ava ct-row-ava">
                    <img v-if="avatarUrlOf(activePartnerId)" :src="avatarUrlOf(activePartnerId)" alt="" />
                    <span v-else>{{ initialOf(currentPartnerName) }}</span>
                  </div>
                  <div class="ct-body">
                    <div :class="bubbleClass(it.m)">
                      <MsgRender :msg="it.m" @preview="previewUrl = $event" />
                    </div>
                    <div class="ct-time">{{ fmtBubbleTime(it.m) }}</div>
                  </div>
                  <div v-if="isMine(it.m)" class="ct-ava ct-row-ava mine-ava">
                    <img v-if="avatarUrlOf(userId)" :src="avatarUrlOf(userId)" alt="" />
                    <span v-else>{{ initialOf(auth.user?.nickName || auth.username || '我') }}</span>
                  </div>
                </div>
              </template>
            </template>
          </div>
        </div>

        <div v-if="!atBottom" class="ct-tonew" @click="scrollToBottom(true)" title="回到最新">
          <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"
               stroke-linecap="round" stroke-linejoin="round"><path d="M12 5v14"/><path d="m19 12-7 7-7-7"/></svg>
        </div>

        <!-- 输入区 -->
        <footer class="ct-input">
          <div v-if="dragging" class="ct-drop-mask">松开即可发送文件</div>

          <textarea ref="textInputRef" v-model="input" rows="2"
                    placeholder="输入消息，Enter 发送，Shift + Enter 换行"
                    @keydown="onInputKey"
                    @paste="onPaste"
                    @input="autoGrow"></textarea>

          <div class="ct-toolbar-row">
            <div class="ct-tb-left">
              <span class="ct-tb-btn" :class="{ on: showEmoji }" title="表情" @click="showEmoji = !showEmoji">
                <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"
                     stroke-linecap="round"><circle cx="12" cy="12" r="9"/><path d="M8.5 14.5a4.5 4.5 0 0 0 7 0"/><path d="M9 9.5h.01M15 9.5h.01"/></svg>
              </span>
              <span class="ct-tb-btn" title="发送图片" @click="triggerImage">
                <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"
                     stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="16" rx="2"/><circle cx="8.5" cy="9.5" r="1.6"/><path d="m4 17 5-5 3.5 3.5L16 12l4 4"/></svg>
              </span>
              <span class="ct-tb-btn" title="发送文件" @click="triggerFile">
                <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"
                     stroke-linecap="round" stroke-linejoin="round"><path d="M21.4 11.05 12.25 20.2a5.5 5.5 0 0 1-7.78-7.78l9.2-9.19a3.5 3.5 0 0 1 4.95 4.95l-9.2 9.19a1.5 1.5 0 0 1-2.12-2.12l8.49-8.49"/></svg>
              </span>
              <span class="ct-tb-div"></span>
              <span class="ct-tb-tip">支持粘贴截图、拖入文件</span>
            </div>
            <div class="ct-tb-right">
              <span v-if="uploading" class="ct-uploading">{{ uploadingText }}</span>
              <button class="ct-send" :disabled="!canSend" @click="send">发送</button>
            </div>
          </div>

          <div v-if="tip" class="ct-tip">{{ tip }}</div>

          <!-- 表情面板 -->
          <div v-if="showEmoji" class="ct-emoji">
            <span v-for="e in EMOJIS" :key="e" class="ct-em-item" @click="insertEmoji(e)">{{ e }}</span>
          </div>

          <input ref="imgInputRef" type="file" accept="image/*" multiple style="display:none" @change="onImagePick" />
          <input ref="fileInputRef" type="file" multiple style="display:none" @change="onFilePick" />
        </footer>
      </template>

      <!-- 空态 -->
      <div v-else class="ct-no-sel">
        <div class="ct-empty-ico">
          <svg width="52" height="52" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.3"
               stroke-linecap="round" stroke-linejoin="round">
            <path d="M21 11.5a8.38 8.38 0 0 1-.9 3.8 8.5 8.5 0 0 1-7.6 4.7 8.38 8.38 0 0 1-3.8-.9L3 21l1.9-5.7a8.38 8.38 0 0 1-.9-3.8 8.5 8.5 0 0 1 4.7-7.6 8.38 8.38 0 0 1 3.8-.9h.5a8.48 8.48 0 0 1 8 8v.5z"/>
          </svg>
        </div>
        <div class="ct-empty-txt">从左侧选择一个会话或联系人开始聊天</div>
      </div>

      <!-- 图片预览 -->
      <div v-if="previewUrl" class="ct-lightbox" @click="previewUrl = ''">
        <img :src="previewUrl" alt="预览" @click.stop />
        <span class="ct-lb-close">✕</span>
      </div>
    </main>
  </div>
</template>

<script setup>
import { ref, computed, nextTick, onMounted, onBeforeUnmount, watch } from 'vue'
import { useAuthStore } from '@/stores/auth'
import { useMessageStore } from '@/stores/message'
import { useWs } from '@/utils/ws'
import {
  fetchChatSessions, fetchChatContacts, fetchChatHistory,
  sendChatMessage, markChatRead, fetchOnlineUsers, uploadFile
} from '@/api'
import { buildFileUrl } from '@/utils/fileUrl'
import MsgRender from './MsgRender.vue'

const props = defineProps({
  active: { type: Boolean, default: false },
  /**
   * 顶部通栏的搜索词 —— 聊天页不再自带搜索框（会和顶部那条重复），
   * 由顶部通栏直接把关键词灌进来过滤左侧会话/通讯录
   */
  filterKw: { type: String, default: '' }
})

const auth = useAuthStore()
const msgStore = useMessageStore()
const ws = useWs()

const EMOJIS = [
  '😀', '😃', '😄', '😁', '😆', '😅', '😂', '🤣', '😊', '😇',
  '🙂', '😉', '😌', '😍', '🥰', '😘', '😋', '😜', '🤔', '🤗',
  '😐', '😑', '😶', '😏', '😒', '🙄', '😬', '😮', '😲', '😴',
  '👍', '👎', '👌', '✌️', '🤝', '👏', '🙏', '💪', '🙌', '👋',
  '❤️', '💔', '🔥', '🎉', '🎊', '⭐', '✨', '✅', '❌', '❓'
]

const userId = computed(() => auth.userId)
const allSessions = computed(() => msgStore.sessions || [])

const tab = ref('sessions')
const keyword = ref('')
/* 顶部通栏搜索词 → 本地过滤条件（聊天页只有这一个搜索入口） */
watch(() => props.filterKw, v => { keyword.value = v || '' })
const activeSid = ref(null)
const activePartnerId = ref(null)
const activePartnerName = ref('')
const history = ref([])
const input = ref('')
const loadingHistory = ref(false)
const loadingContacts = ref(false)
const sending = ref(false)
const uploading = ref(false)
const uploadingText = ref('')
const showEmoji = ref(false)
const atBottom = ref(true)
const dragging = ref(false)
const previewUrl = ref('')
const tip = ref('')
const onlineUsers = ref([])
const contacts = ref([])

const msgBoxRef = ref(null)
const msgInnerRef = ref(null)
const textInputRef = ref(null)
const imgInputRef = ref(null)
const fileInputRef = ref(null)

const seenIds = new Set()
let onlineTimer = null
let tipTimer = null
let dropDepth = 0
let resizeObs = null

/* ===================== 列表数据 ===================== */
const filteredSessions = computed(() => {
  const k = keyword.value.trim().toLowerCase()
  if (!k) return allSessions.value
  return allSessions.value.filter(s =>
    String(s.partnerName || '').toLowerCase().includes(k) ||
    String(s.lastMsgContent || '').toLowerCase().includes(k)
  )
})

const filteredContacts = computed(() => {
  const k = keyword.value.trim().toLowerCase()
  const list = contacts.value.filter(c => c.userId !== userId.value)
  if (!k) return list
  return list.filter(c =>
    String(c.nickName || '').toLowerCase().includes(k) ||
    String(c.userName || '').toLowerCase().includes(k) ||
    String(c.deptName || '').toLowerCase().includes(k)
  )
})

const contactMap = computed(() => {
  const m = {}
  contacts.value.forEach(c => { m[c.userId] = c })
  return m
})

function avatarUrlOf(uid) {
  const a = contactMap.value[uid]?.avatar
  return a ? buildFileUrl(a) : ''
}

/* ===================== 当前会话 ===================== */
const currentPartnerName = computed(() => {
  if (activePartnerName.value) return activePartnerName.value
  const s = allSessions.value.find(x => x.sessionId === activeSid.value)
  return s?.partnerName || '聊天'
})
const onlineStatus = computed(() => isOnline(activePartnerId.value))
const canSend = computed(() => !!input.value.trim() && !!activePartnerId.value && !sending.value && !uploading.value)

function isOnline(uid) { return !!uid && (onlineUsers.value || []).includes(uid) }
function partnerIdOf(s) { return s.user1Id === userId.value ? s.user2Id : s.user1Id }
function sessionUnread(s) {
  const n = s.user1Id === userId.value ? s.user1Unread : s.user2Unread
  return n || 0
}
function initialOf(name) { return String(name || '?').trim().charAt(0) || '?' }
function isMine(m) { return m.fromUser === userId.value }

/** 图片/文件消息不需要气泡底色，直接展示卡片 */
function isMedia(m) {
  if (m.msgType === 2 || m.msgType === 3) return true
  const c = String(m.content || '').trim()
  return c.startsWith('{') || /\.(png|jpe?g|gif|webp|bmp)(\?.*)?$/i.test(c)
}

function bubbleClass(m) {
  const cls = ['ct-bubble', isMine(m) ? 'mine-bubble' : 'his-bubble']
  if (isMedia(m)) cls.push('ct-bubble-plain')
  return cls
}

function previewOf(content) {
  if (!content) return '暂无消息'
  const c = String(content).trim()
  if (c.startsWith('{')) {
    try {
      const j = JSON.parse(c)
      return `[文件] ${j.name || '附件'}`
    } catch {}
  }
  if (/^https?:\/\/.+\.(png|jpe?g|gif|webp|bmp)(\?.*)?$/i.test(c)) return '[图片]'
  return c.replace(/\s+/g, ' ')
}

/* ===================== 时间格式 ===================== */
function todayStr() {
  const d = new Date()
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`
}
function yesterdayStr() {
  const d = new Date(Date.now() - 86400000)
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`
}

function fmtListTime(t) {
  if (!t) return ''
  const s = String(t)
  const day = s.slice(0, 10)
  if (day === todayStr()) return s.slice(11, 16)
  if (day === yesterdayStr()) return '昨天'
  if (day.slice(0, 4) === String(new Date().getFullYear())) return day.slice(5)
  return day
}

function fmtBubbleTime(m) {
  const s = String(m.createTime || '')
  return s.length >= 16 ? s.slice(11, 16) : s
}

function dayLabel(day) {
  if (day === todayStr()) return '今天'
  if (day === yesterdayStr()) return '昨天'
  const parts = day.split('-')
  const y = parts[0]
  const mo = Number(parts[1])
  const d = Number(parts[2])
  return Number(y) === new Date().getFullYear() ? `${mo}月${d}日` : `${y}年${mo}月${d}日`
}

const renderList = computed(() => {
  const out = []
  let lastDay = ''
  history.value.forEach((m, i) => {
    const day = String(m.createTime || '').slice(0, 10)
    if (day && day !== lastDay) {
      out.push({ kind: 'day', key: `day-${day}-${i}`, label: dayLabel(day) })
      lastDay = day
    }
    out.push({ kind: 'msg', key: `msg-${m.msgId ?? 't' + i}`, m })
  })
  return out
})

/* ===================== 数据加载 ===================== */
async function loadSessions() {
  try {
    const r = await fetchChatSessions()
    if (r.code === 200) msgStore.setSessions(r.data || [], r.totalUnread || 0)
  } catch {}
}

async function loadContacts(force = false) {
  if (!force && contacts.value.length) return
  loadingContacts.value = true
  try {
    const r = await fetchChatContacts()
    if (r.code === 200) contacts.value = (r.data || []).filter(c => c.userId !== userId.value)
  } catch {}
  loadingContacts.value = false
}

async function loadOnline() {
  try {
    const r = await fetchOnlineUsers()
    if (r.code === 200) onlineUsers.value = r.data || []
  } catch {}
}

async function loadHistory() {
  if (!activePartnerId.value) return
  loadingHistory.value = true
  try {
    const r = await fetchChatHistory(activePartnerId.value, null, 200)
    const list = (r.data || r.rows || []).slice()
    list.sort((a, b) => String(a.createTime || '').localeCompare(String(b.createTime || '')) || (a.msgId - b.msgId))
    history.value = list
    list.forEach(m => { if (m.msgId != null) seenIds.add(m.msgId) })
  } catch {
    history.value = []
  }
  // 先关 loading, 等 DOM 真正渲染出消息后再滚到底 (否则滚动发生在空列表上, 会停在顶部)
  loadingHistory.value = false
  await nextTick()
  scrollToBottom(true)
  // 图片异步加载会撑高内容, 再补一次
  setTimeout(() => { if (atBottom.value) scrollToBottom(true) }, 120)
}

async function markReadNow() {
  if (!activePartnerId.value) return
  let sid = activeSid.value
  if (!sid) {
    await loadSessions()
    const found = allSessions.value.find(s => partnerIdOf(s) === activePartnerId.value)
    sid = found?.sessionId
  }
  if (!sid) return
  activeSid.value = sid
  try { await markChatRead(sid) } catch {}
  await loadSessions()
}

/* ===================== 打开会话 ===================== */
async function openSession(s) {
  activeSid.value = s.sessionId
  activePartnerId.value = partnerIdOf(s)
  activePartnerName.value = s.partnerName || '聊天'
  await loadHistory()
  await markReadNow()
}

async function openWithContact(c) {
  activePartnerName.value = c.nickName || c.userName
  activePartnerId.value = c.userId
  const existing = allSessions.value.find(s => partnerIdOf(s) === c.userId)
  if (existing) {
    await openSession(existing)
  } else {
    activeSid.value = null
    history.value = []
    await nextTick()
    textInputRef.value?.focus()
  }
}

/* 顶部通栏全局搜索 → 直接定位到某个会话 / 某位同事 */
defineExpose({ openSession, openWithContact })

/* ===================== 发送 ===================== */
function showTip(text) {
  tip.value = text
  if (tipTimer) clearTimeout(tipTimer)
  tipTimer = setTimeout(() => { tip.value = '' }, 2600)
}

function appendLocal(msg) {
  if (!msg || msg.msgId == null) return
  if (seenIds.has(msg.msgId)) return
  seenIds.add(msg.msgId)
  history.value.push(msg)
  nextTick(() => { if (atBottom.value) scrollToBottom(true) })
}

async function ensureSession() {
  if (activeSid.value) return
  await loadSessions()
  const s = allSessions.value.find(x => partnerIdOf(x) === activePartnerId.value)
  if (s) activeSid.value = s.sessionId
}

function onInputKey(e) {
  if (e.key === 'Enter' && !e.shiftKey) {
    e.preventDefault()
    send()
  }
}

async function send() {
  const text = input.value.trim()
  if (!text || !activePartnerId.value || sending.value) return
  sending.value = true
  input.value = ''
  autoGrow()
  try {
    const r = await sendChatMessage({ toUser: activePartnerId.value, content: text, msgType: 1 })
    if (r.code === 200) {
      appendLocal(r.data)
      await ensureSession()
      await loadSessions()
    } else {
      input.value = text
      showTip(r.msg || '发送失败')
    }
  } catch {
    input.value = text
    showTip('发送失败，请检查网络后重试')
  }
  sending.value = false
  autoGrow()
  scrollToBottom(true)
}

async function uploadAndSend(file, msgType) {
  if (!activePartnerId.value) return
  if (uploading.value) { showTip('还有文件正在上传，请稍候'); return }

  const isImg = msgType === 2
  if (isImg && file.size > 20 * 1024 * 1024) { showTip('图片不能超过 20MB'); return }
  if (!isImg && file.size > 100 * 1024 * 1024) { showTip('文件不能超过 100MB'); return }

  uploading.value = true
  uploadingText.value = `正在发送「${file.name}」…`
  try {
    const r = await uploadFile(file)
    const url = r.url || r.data?.url || r.fileName
    if (!url) throw new Error('上传未返回地址')
    let content = url
    if (!isImg) content = JSON.stringify({ url, name: file.name, size: file.size })
    const res = await sendChatMessage({ toUser: activePartnerId.value, content, msgType })
    if (res.code !== 200) throw new Error(res.msg || '发送失败')
    appendLocal(res.data)
    await ensureSession()
    await loadSessions()
  } catch (e) {
    showTip(`${isImg ? '图片' : '文件'}发送失败：${e?.message || '请重试'}`)
  }
  uploading.value = false
  uploadingText.value = ''
  scrollToBottom(true)
}

function triggerImage() { imgInputRef.value?.click() }
function triggerFile() { fileInputRef.value?.click() }

function onImagePick(e) {
  const files = Array.from(e.target.files || [])
  e.target.value = ''
  files.forEach(f => uploadAndSend(f, 2))
}

function onFilePick(e) {
  const files = Array.from(e.target.files || [])
  e.target.value = ''
  files.forEach(f => uploadAndSend(f, 3))
}

/* 拖拽上传 */
function onDragLeave() {
  dropDepth = Math.max(0, dropDepth - 1)
  if (!dropDepth) dragging.value = false
}
function onDrop(e) {
  dropDepth = 0
  dragging.value = false
  const files = Array.from(e.dataTransfer?.files || [])
  if (!files.length || !activePartnerId.value) return
  files.forEach(f => uploadAndSend(f, /^image\//.test(f.type) ? 2 : 3))
}

/* 粘贴截图 */
function onPaste(e) {
  const items = Array.from(e.clipboardData?.items || [])
  const img = items.find(it => it.type && it.type.startsWith('image/'))
  if (!img) return
  const file = img.getAsFile()
  if (!file) return
  e.preventDefault()
  uploadAndSend(file, 2)
}

/* ===================== 输入框辅助 ===================== */
function autoGrow() {
  const el = textInputRef.value
  if (!el) return
  el.style.height = 'auto'
  el.style.height = Math.min(120, Math.max(48, el.scrollHeight)) + 'px'
}

function insertEmoji(emoji) {
  const el = textInputRef.value
  if (!el) { input.value += emoji; return }
  const start = el.selectionStart ?? input.value.length
  const end = el.selectionEnd ?? input.value.length
  input.value = input.value.slice(0, start) + emoji + input.value.slice(end)
  nextTick(() => {
    el.focus()
    const pos = start + emoji.length
    el.selectionStart = el.selectionEnd = pos
    autoGrow()
  })
}

/* ===================== 滚动 ===================== */
function scrollToBottom(force = false) {
  const el = msgBoxRef.value
  if (!el) return
  if (!force && !atBottom.value) return
  el.scrollTop = el.scrollHeight
  atBottom.value = true
}

/** 图片加载完/新消息插入会改变高度, 停在底部时保持贴底 */
function watchContentResize() {
  if (!window.ResizeObserver || !msgInnerRef.value) return
  resizeObs = new ResizeObserver(() => {
    const el = msgBoxRef.value
    if (!el) return
    if (el.scrollHeight - el.scrollTop - el.clientHeight < 80) {
      el.scrollTop = el.scrollHeight
      atBottom.value = true
    }
  })
  resizeObs.observe(msgInnerRef.value)
}
function onScroll() {
  const el = msgBoxRef.value
  if (!el) return
  atBottom.value = el.scrollHeight - el.scrollTop - el.clientHeight < 60
}

/* ===================== 实时消息 ===================== */
async function onChat(data) {
  if (!data) return
  if (data.msgId != null) {
    if (seenIds.has(data.msgId)) return
    seenIds.add(data.msgId)
  }
  if (data.fromUser === activePartnerId.value) {
    history.value.push({
      msgId: data.msgId,
      sessionId: data.sessionId,
      fromUser: data.fromUser,
      content: data.content,
      msgType: data.msgType ?? 1,
      createTime: data.createTime || new Date().toLocaleString('zh-CN', { hour12: false })
    })
    nextTick(() => scrollToBottom())
    await markReadNow()
  }
  await loadSessions()
}

/* ===================== 生命周期 ===================== */
async function refresh() {
  await Promise.all([loadSessions(), loadContacts(), loadOnline()])
  if (activePartnerId.value) {
    await loadHistory()
    await markReadNow()
  }
}

watch(tab, v => {
  if (v === 'contacts') loadContacts()
  if (v === 'sessions') loadSessions()
})

watch(() => props.active, v => {
  if (v) refresh()
})

watch(showEmoji, v => { if (v) nextTick(autoGrow) })

function onDocClick(e) {
  if (showEmoji.value && !e.target.closest('.ct-input')) showEmoji.value = false
}
function onKeydownEsc(e) {
  if (e.key === 'Escape') {
    if (previewUrl.value) previewUrl.value = ''
    if (showEmoji.value) showEmoji.value = false
  }
}
function onDragEnter(e) {
  if (e.dataTransfer?.types?.includes('Files')) {
    dropDepth++
    dragging.value = true
  }
}

onMounted(async () => {
  document.addEventListener('click', onDocClick)
  document.addEventListener('keydown', onKeydownEsc)
  document.addEventListener('dragenter', onDragEnter)
  ws.on('CHAT', onChat)
  ws.on('OPEN', loadOnline)
  ws.on('CLOSE', loadOnline)
  onlineTimer = setInterval(loadOnline, 20000)
  await refresh()
  await nextTick()
  autoGrow()
  watchContentResize()
})

onBeforeUnmount(() => {
  document.removeEventListener('click', onDocClick)
  document.removeEventListener('keydown', onKeydownEsc)
  document.removeEventListener('dragenter', onDragEnter)
  ws.off('CHAT', onChat)
  ws.off('OPEN', loadOnline)
  ws.off('CLOSE', loadOnline)
  if (onlineTimer) clearInterval(onlineTimer)
  if (tipTimer) clearTimeout(tipTimer)
  if (resizeObs) { resizeObs.disconnect(); resizeObs = null }
})
</script>

<style scoped>
.chat-panel {
  height: 100%; display: flex;
  font-family: -apple-system, BlinkMacSystemFont, "PingFang SC", "Microsoft YaHei", sans-serif;
  background: #fff; position: relative;
}

/* ===================== 左侧 ===================== */
.ct-left {
  width: 264px; flex-shrink: 0; display: flex; flex-direction: column;
  background: #f7f8fa; border-right: 1px solid #e8eaed;
}
.ct-search { position: relative; display: flex; align-items: center; padding: 10px 12px 6px; color: #b0b4ba; }
.ct-search svg { position: absolute; left: 22px; pointer-events: none; }
.ct-search input {
  width: 100%; height: 30px; padding: 0 26px 0 30px;
  border: 1px solid #e8eaed; border-radius: 15px; background: #fff;
  font-size: 12.5px; color: #1f1f1f; outline: none; transition: border-color .15s, box-shadow .15s;
}
.ct-search input:focus { border-color: #1677ff; box-shadow: 0 0 0 2px rgba(22, 119, 255, .1); }
.ct-search input::placeholder { color: #b0b4ba; }
.ct-search-clear {
  position: absolute; right: 20px; width: 16px; height: 16px; line-height: 16px; text-align: center;
  border-radius: 50%; background: #d9dde2; color: #fff; font-size: 9px; cursor: pointer;
}
.ct-search-clear:hover { background: #b0b4ba; }

.ct-tabs { display: flex; padding: 0 12px; border-bottom: 1px solid #e8eaed; }
.ct-tab {
  flex: 1; text-align: center; padding: 7px 0 8px; font-size: 13px; color: #646a73;
  cursor: pointer; font-weight: 500; border-bottom: 2px solid transparent; transition: color .15s, border-color .15s;
}
.ct-tab:hover { color: #1677ff; }
.ct-tab.on { color: #1677ff; border-bottom-color: #1677ff; }
.ct-badge {
  display: inline-block; min-width: 15px; height: 15px; padding: 0 4px; margin-left: 3px;
  background: #f54a45; color: #fff; border-radius: 8px; font-size: 10px; line-height: 15px; font-weight: 400;
}

.ct-list { flex: 1; overflow-y: auto; padding: 4px 6px 8px; }
.ct-list::-webkit-scrollbar { width: 6px; }
.ct-list::-webkit-scrollbar-thumb { background: #dcdfe4; border-radius: 3px; }
.ct-empty { padding: 36px 16px; text-align: center; color: #b0b4ba; font-size: 12.5px; line-height: 1.7; }

.ct-item {
  display: flex; align-items: center; gap: 10px; padding: 8px; margin-bottom: 2px;
  border-radius: 6px; cursor: pointer; position: relative; transition: background-color .12s;
}
.ct-item:hover { background: #eef0f3; }
.ct-item.on { background: #e6f2ff; }

.ct-ava {
  width: 38px; height: 38px; flex-shrink: 0; border-radius: 6px; overflow: hidden;
  background: linear-gradient(135deg, #1677ff, #4d9bff); color: #fff;
  display: flex; align-items: center; justify-content: center; font-weight: 600; font-size: 14px;
}
.ct-ava img { width: 100%; height: 100%; object-fit: cover; display: block; }

.ct-info { flex: 1; min-width: 0; }
.ct-name-row { display: flex; align-items: center; justify-content: space-between; gap: 6px; }
.ct-name { font-size: 13.5px; font-weight: 500; color: #1f1f1f; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.ct-time { font-size: 11px; color: #b0b4ba; flex-shrink: 0; }
.ct-preview {
  margin-top: 3px; font-size: 12px; color: #8f959e;
  overflow: hidden; text-overflow: ellipsis; white-space: nowrap;
}
.ct-dot {
  position: absolute; right: 8px; bottom: 10px; min-width: 16px; height: 16px; padding: 0 4px;
  display: flex; align-items: center; justify-content: center;
  background: #f54a45; color: #fff; border-radius: 9px; font-size: 10px;
}
.ct-online { width: 7px; height: 7px; border-radius: 50%; background: #d0d3d8; flex-shrink: 0; }
.ct-online.on { background: #35c724; }

/* ===================== 右侧 ===================== */
.ct-main { flex: 1; min-width: 0; display: flex; flex-direction: column; background: #fff; position: relative; }

.ct-head {
  height: 58px; flex-shrink: 0; padding: 0 18px; border-bottom: 1px solid #eceef1;
  display: flex; align-items: center; justify-content: space-between;
}
.ct-head-left { display: flex; align-items: center; gap: 10px; }
.ct-head-ava { width: 36px; height: 36px; font-size: 14px; }
.ct-head-name { font-size: 14.5px; font-weight: 600; color: #1f1f1f; }
.ct-head-status { display: flex; align-items: center; gap: 5px; margin-top: 2px; font-size: 11.5px; color: #8f959e; }
.ct-head-dot { width: 6px; height: 6px; border-radius: 50%; }
.ct-head-dot.on { background: #35c724; }
.ct-head-dot.off { background: #d0d3d8; }

.ct-msg {
  flex: 1; overflow-y: auto; padding: 14px 18px 6px; background: #fff;
}
.ct-msg-inner { min-height: 100%; display: flex; flex-direction: column; }
.ct-msg::-webkit-scrollbar { width: 6px; }
.ct-msg::-webkit-scrollbar-thumb { background: #dcdfe4; border-radius: 3px; }

.ct-day { display: flex; justify-content: center; margin: 6px 0 12px; }
.ct-day span { font-size: 11px; color: #a2a8b0; background: #f4f5f7; padding: 2px 8px; border-radius: 9px; }

.ct-row { display: flex; align-items: flex-start; gap: 10px; margin-bottom: 14px; }
.ct-row.mine { justify-content: flex-end; }
.ct-row-ava { width: 34px; height: 34px; border-radius: 6px; font-size: 13px; }
.mine-ava { background: linear-gradient(135deg, #35c724, #6fd85f); }

.ct-body { max-width: 60%; display: flex; flex-direction: column; min-width: 0; }
.ct-row.mine .ct-body { align-items: flex-end; }

.ct-bubble {
  padding: 8px 12px; border-radius: 10px; font-size: 13.5px; line-height: 1.55;
  word-break: break-word; max-width: 100%; box-sizing: border-box;
}
.his-bubble { background: #f4f5f7; color: #1f1f1f; border-top-left-radius: 3px; }
.mine-bubble { background: #1677ff; color: #fff; border-top-right-radius: 3px; }
.ct-bubble-plain,
.ct-bubble-plain.mine-bubble,
.ct-bubble-plain.his-bubble {
  padding: 0; background: transparent; border-radius: 0;
}

.ct-time { margin-top: 4px; font-size: 10.5px; color: #b0b4ba; }

.ct-empty-big {
  flex: 1; display: flex; flex-direction: column; align-items: center; justify-content: center;
  color: #b0b4ba; gap: 10px; padding: 40px 0;
}
.ct-empty-ico { color: #d5d9df; }
.ct-empty-txt { font-size: 13px; }

.ct-tonew {
  position: absolute; right: 26px; bottom: 122px; z-index: 5;
  width: 30px; height: 30px; border-radius: 50%; background: #fff;
  border: 1px solid #e2e5ea; box-shadow: 0 2px 8px rgba(0, 0, 0, .1);
  display: flex; align-items: center; justify-content: center; color: #646a73; cursor: pointer;
}
.ct-tonew:hover { color: #1677ff; border-color: #1677ff; }

/* ===================== 输入区 ===================== */
.ct-input { flex-shrink: 0; padding: 8px 16px 10px; border-top: 1px solid #eceef1; background: #fff; position: relative; }
.ct-input textarea {
  width: 100%; min-height: 48px; max-height: 120px; padding: 8px 10px; box-sizing: border-box;
  border: 1px solid #e2e5ea; border-radius: 6px; background: #fafbfc;
  font-family: inherit; font-size: 13.5px; line-height: 1.6; color: #1f1f1f;
  outline: none; resize: none; transition: border-color .15s, background-color .15s;
}
.ct-input textarea:focus { border-color: #1677ff; background: #fff; }
.ct-input textarea::placeholder { color: #b0b4ba; }

.ct-toolbar-row { display: flex; align-items: center; justify-content: space-between; padding-top: 6px; }
.ct-tb-left { display: flex; align-items: center; gap: 2px; }
.ct-tb-btn {
  width: 28px; height: 28px; border-radius: 5px; color: #5f6670;
  display: inline-flex; align-items: center; justify-content: center; cursor: pointer;
  transition: background-color .12s, color .12s;
}
.ct-tb-btn:hover { background: #f1f3f5; color: #1677ff; }
.ct-tb-btn.on { background: #e6f2ff; color: #1677ff; }
.ct-tb-div { width: 1px; height: 13px; background: #e2e5ea; margin: 0 8px; }
.ct-tb-tip { font-size: 11px; color: #b0b4ba; user-select: none; }

.ct-tb-right { display: flex; align-items: center; gap: 10px; }
.ct-uploading { font-size: 11.5px; color: #1677ff; max-width: 220px; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.ct-send {
  height: 30px; padding: 0 20px; border: 0; border-radius: 5px;
  background: #1677ff; color: #fff; font-size: 13px; font-weight: 500; cursor: pointer;
  transition: background-color .12s;
}
.ct-send:hover:not(:disabled) { background: #0d63e0; }
.ct-send:disabled { background: #d8dce2; cursor: not-allowed; }

.ct-tip { margin-top: 6px; font-size: 11.5px; color: #f54a45; }

.ct-emoji {
  position: absolute; left: 16px; bottom: 74px; z-index: 20;
  width: 264px; max-height: 172px; overflow-y: auto; padding: 8px;
  background: #fff; border: 1px solid #e8eaed; border-radius: 8px;
  box-shadow: 0 6px 20px rgba(0, 0, 0, .1);
  display: flex; flex-wrap: wrap; gap: 2px;
}
.ct-em-item {
  width: 28px; height: 28px; font-size: 17px; border-radius: 4px;
  display: flex; align-items: center; justify-content: center; cursor: pointer;
}
.ct-em-item:hover { background: #f1f3f5; }

.ct-drop-mask {
  position: absolute; inset: 0; z-index: 30; display: flex; align-items: center; justify-content: center;
  background: rgba(22, 119, 255, .06); border: 1.5px dashed #1677ff; border-radius: 6px;
  color: #1677ff; font-size: 13px; pointer-events: none;
}

.ct-no-sel {
  flex: 1; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 12px;
  color: #b0b4ba;
}

.ct-lightbox {
  position: absolute; inset: 0; z-index: 50; background: rgba(0, 0, 0, .72);
  display: flex; align-items: center; justify-content: center; cursor: zoom-out;
}
.ct-lightbox img { max-width: 88%; max-height: 88%; border-radius: 4px; box-shadow: 0 8px 30px rgba(0, 0, 0, .4); }
.ct-lb-close {
  position: absolute; top: 18px; right: 22px; width: 30px; height: 30px; border-radius: 50%;
  background: rgba(255, 255, 255, .18); color: #fff; font-size: 13px;
  display: flex; align-items: center; justify-content: center;
}
</style>
