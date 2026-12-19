<template>
  <div class="mc" :class="{ 'is-active': active }">
    <!-- ───────── 左侧：分类 ───────── -->
    <aside class="mc-side">
      <div class="side-head">
        <div class="side-title">分类</div>
        <div class="side-search">
          <svg class="s-ico" viewBox="0 0 24 24" width="13" height="13" fill="none" stroke="currentColor" stroke-width="2">
            <circle cx="11" cy="11" r="7" /><line x1="21" y1="21" x2="16.5" y2="16.5" />
          </svg>
          <input v-model="keyword" placeholder="搜索消息标题" @keyup.enter="onSearch" />
          <button v-if="keyword" class="s-clear" @click="clearKeyword">✕</button>
        </div>
      </div>

      <div class="cat-list">
        <button v-for="cat in categories" :key="cat.key"
          class="cat" :class="{ on: catKey === cat.key }" @click="selectCat(cat.key)">
          <span class="cat-ico" :style="{ background: cat.color }">
            <svg viewBox="0 0 24 24" width="13" height="13" fill="none" stroke="#fff" stroke-width="2"
              stroke-linecap="round" stroke-linejoin="round">
              <path :d="cat.icon" />
            </svg>
          </span>
          <span class="cat-name">{{ cat.label }}</span>
          <span v-if="cat.count" class="cat-count" :class="{ hot: catKey === cat.key }">{{ cat.count > 99 ? '99+' : cat.count }}</span>
        </button>

        <div class="cat-divider"></div>

        <button class="cat" :class="{ on: catKey === 'read' }" @click="selectCat('read')">
          <span class="cat-ico" style="background:#98a2b3">
            <svg viewBox="0 0 24 24" width="13" height="13" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <path d="M4 5h9l3 3v11H4z" /><path d="M8 12l2.5 2.5L16 9" />
            </svg>
          </span>
          <span class="cat-name">已读消息</span>
        </button>
      </div>

      <div class="side-foot">
        <button class="side-btn" @click="openSettings">
          <svg viewBox="0 0 24 24" width="14" height="14" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
            <circle cx="12" cy="12" r="3" />
            <path d="M19.4 15a1.7 1.7 0 0 0 .3 1.9l.1.1a2 2 0 1 1-2.8 2.8l-.1-.1a1.7 1.7 0 0 0-1.9-.3 1.7 1.7 0 0 0-1 1.5V21a2 2 0 1 1-4 0v-.1A1.7 1.7 0 0 0 8.9 19a1.7 1.7 0 0 0-1.9.3l-.1.1a2 2 0 1 1-2.8-2.8l.1-.1a1.7 1.7 0 0 0 .3-1.9 1.7 1.7 0 0 0-1.5-1H3a2 2 0 1 1 0-4h.1A1.7 1.7 0 0 0 5 8.9a1.7 1.7 0 0 0-.3-1.9l-.1-.1a2 2 0 1 1 2.8-2.8l.1.1a1.7 1.7 0 0 0 1.9.3H9.5A1.7 1.7 0 0 0 10.5 3V3a2 2 0 1 1 4 0v.1a1.7 1.7 0 0 0 1 1.5 1.7 1.7 0 0 0 1.9-.3l.1-.1a2 2 0 1 1 2.8 2.8l-.1.1a1.7 1.7 0 0 0-.3 1.9v.1a1.7 1.7 0 0 0 1.5 1H21a2 2 0 1 1 0 4h-.1a1.7 1.7 0 0 0-1.5 1z" />
          </svg>
          通知设置
        </button>
      </div>
    </aside>

    <!-- ───────── 右侧：列表 ───────── -->
    <section class="mc-main">
      <header class="mc-toolbar">
        <div class="seg">
          <button :class="{ on: activeStatus === '0' }" @click="switchStatus('0')">
            未读 <span class="seg-n" :class="{ hot: activeStatus === '0' && unreadAll > 0 }">{{ statusCounts['0'] || 0 }}</span>
          </button>
          <button :class="{ on: activeStatus === '1' }" @click="switchStatus('1')">
            已读 <span class="seg-n">{{ statusCounts['1'] || 0 }}</span>
          </button>
        </div>

        <div class="toolbar-actions">
          <button class="tbtn" :disabled="!hasUnreadInPage || batchReading" @click="markPageRead">
            <svg viewBox="0 0 24 24" width="13" height="13" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="20 6 9 17 4 12" /></svg>
            标记已读
          </button>
          <button class="tbtn" :class="{ on: showFilter }" @click="showFilter = !showFilter">
            <svg viewBox="0 0 24 24" width="13" height="13" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><line x1="4" y1="6" x2="20" y2="6" /><line x1="7" y1="12" x2="17" y2="12" /><line x1="10" y1="18" x2="14" y2="18" /></svg>
            筛选<span v-if="filterCount" class="tbtn-dot">{{ filterCount }}</span>
          </button>
          <button class="tbtn icon-only" :title="'刷新'" @click="refreshAll">
            <svg viewBox="0 0 24 24" width="14" height="14" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" :class="{ spin: loading }">
              <path d="M23 4v6h-6" /><path d="M1 20v-6h6" />
              <path d="M3.5 9a9 9 0 0 1 14.9-3.4L23 10" /><path d="M1 14l4.6 4.4A9 9 0 0 0 20.5 15" />
            </svg>
          </button>
        </div>
      </header>

      <!-- 筛选面板 -->
      <div class="mc-filter" v-show="showFilter">
        <label class="fld">
          <span>业务来源</span>
          <select v-model="filter.bizSource">
            <option value="">全部</option>
            <option v-for="d in dicts.bizSource" :key="d.value" :value="d.value">{{ d.label }}</option>
          </select>
        </label>
        <label class="fld">
          <span>消息类型</span>
          <select v-model="filter.messageType">
            <option value="">全部</option>
            <option v-for="d in dicts.messageType" :key="d.value" :value="d.value">{{ d.label }}</option>
          </select>
        </label>
        <label class="fld">
          <span>消息级别</span>
          <select v-model="filter.messageLevel">
            <option value="">全部</option>
            <option v-for="d in dicts.messageLevel" :key="d.value" :value="d.value">{{ d.label }}</option>
          </select>
        </label>
        <label class="fld">
          <span>通知时间</span>
          <span class="fld-range">
            <input type="date" v-model="filter.beginTime" />
            <i>—</i>
            <input type="date" v-model="filter.endTime" />
          </span>
        </label>
        <div class="filter-btns">
          <button class="fbtn ghost" @click="resetFilter">重置</button>
          <button class="fbtn primary" @click="applyFilter">搜索</button>
        </div>
      </div>

      <!-- 列表 -->
      <div class="mc-list">
        <div v-if="loading && !list.length" class="mc-empty"><div class="loader"></div><span>加载中…</span></div>
        <div v-else-if="!list.length" class="mc-empty">
          <svg viewBox="0 0 24 24" width="46" height="46" fill="none" stroke="#c9cfd8" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round">
            <path d="M3 7.5A1.5 1.5 0 0 1 4.5 6h15A1.5 1.5 0 0 1 21 7.5v9A1.5 1.5 0 0 1 19.5 18h-15A1.5 1.5 0 0 1 3 16.5z" />
            <path d="M3 8l9 6 9-6" />
          </svg>
          <div class="e-title">暂无消息</div>
          <div class="e-hint">当前分类下没有消息记录</div>
        </div>

        <article v-for="m in list" :key="m.messageId"
          class="item" :class="{ unread: isUnread(m) }" @click="openDetail(m)">
          <span class="item-bar" :style="{ background: typeColor(m.messageType) }"></span>
          <span class="item-ico" :style="{ background: typeColor(m.messageType) + '1a', color: typeColor(m.messageType) }">
            <svg viewBox="0 0 24 24" width="15" height="15" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
              <path :d="typeIcon(m.messageType)" />
            </svg>
          </span>

          <div class="item-body">
            <div class="item-meta">
              <span class="tag" :style="{ background: typeColor(m.messageType) + '14', color: typeColor(m.messageType) }">{{ typeLabel(m.messageType) }}</span>
              <span v-if="m.bizSource" class="meta-txt">{{ bizLabel(m.bizSource) }}</span>
              <span v-if="m.bizId" class="meta-txt">单据 #{{ m.bizId }}</span>
              <span v-if="m.bizEntryName" class="meta-txt">{{ m.bizEntryName }}</span>
            </div>
            <div class="item-title">{{ m.messageTitle }}</div>
            <div class="item-desc">
              <span v-if="isHandled(m)" class="handled">已处理</span>
              <span v-if="m.messageContent" class="desc-txt" v-html="highlight(m.messageContent)"></span>
              <span class="lvl" :class="'lvl-' + (m.messageLevel || 1)">{{ levelLabel(m.messageLevel) }}</span>
            </div>
          </div>

          <div class="item-right">
            <span class="item-time">{{ formatTime(m.createTime) }}</span>
            <div class="item-btns">
              <button class="ib" :class="{ primary: !!m.redirectUrl }" @click.stop="openDetail(m)">
                <svg viewBox="0 0 24 24" width="12" height="12" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                  <path d="M1.5 12S5 5.5 12 5.5 22.5 12 22.5 12 19 18.5 12 18.5 1.5 12 1.5 12z" /><circle cx="12" cy="12" r="2.6" />
                </svg>
                {{ m.redirectUrl ? '查看' : '详情' }}
              </button>
              <button v-if="isUnread(m)" class="ib ghost" title="标为已读" @click.stop="markOne(m)">
                <svg viewBox="0 0 24 24" width="12" height="12" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="20 6 9 17 4 12" /></svg>
              </button>
            </div>
          </div>
        </article>
      </div>

      <!-- 分页 -->
      <footer class="mc-pager" v-show="total > 0">
        <span class="p-total">共 {{ total }} 条</span>
        <select class="p-size" v-model.number="pageSize" @change="onSizeChange">
          <option :value="10">10 条/页</option>
          <option :value="20">20 条/页</option>
          <option :value="50">50 条/页</option>
        </select>
        <div class="p-btns">
          <button class="p-btn" :disabled="pageNum <= 1" @click="goPage(pageNum - 1)">上一页</button>
          <button v-for="p in pageList" :key="p" class="p-btn num" :class="{ on: p === pageNum }" @click="goPage(p)">{{ p }}</button>
          <button class="p-btn" :disabled="pageNum >= pageCount" @click="goPage(pageNum + 1)">下一页</button>
        </div>
      </footer>
    </section>

    <!-- ───────── 详情弹窗 ───────── -->
    <div v-if="detailVisible" class="mc-mask" @click.self="closeDetail">
      <div class="mc-dialog detail">
        <header class="dlg-head">
          <span class="dlg-ico" :style="{ background: typeColor(detail?.messageType) }">
            <svg viewBox="0 0 24 24" width="15" height="15" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <path :d="typeIcon(detail?.messageType)" />
            </svg>
          </span>
          <div class="dlg-title-wrap">
            <div class="dlg-title">{{ detail?.messageTitle || '消息详情' }}</div>
            <div class="dlg-sub">
              <span class="tag" :style="{ background: typeColor(detail?.messageType) + '14', color: typeColor(detail?.messageType) }">{{ typeLabel(detail?.messageType) }}</span>
              <span class="lvl" :class="'lvl-' + (detail?.messageLevel || 1)">{{ levelLabel(detail?.messageLevel) }}</span>
              <span class="sub-txt">{{ formatDateTime(detail?.createTime) }}</span>
            </div>
          </div>
          <button class="dlg-close" @click="closeDetail">✕</button>
        </header>

        <div class="dlg-body">
          <div v-if="detailLoading" class="mc-empty small"><div class="loader"></div><span>加载中…</span></div>
          <template v-else>
            <div class="kv-grid">
              <div class="kv"><label>业务来源</label><div>{{ detail?.bizSource ? bizLabel(detail.bizSource) : '—' }}</div></div>
              <div class="kv"><label>关联单据</label><div>{{ detail?.bizId ? '#' + detail.bizId : '—' }}</div></div>
              <div class="kv"><label>处理入口</label><div>{{ detail?.bizEntryName || '—' }}</div></div>
              <div class="kv"><label>阅读状态</label><div><span :class="['st', detail?.isRead ? 'read' : 'unread']">{{ detail?.isRead ? '已读' : '未读' }}</span><span v-if="isHandled(detail)" class="handled ml6">已处理</span></div></div>
            </div>
            <div class="content-box" v-html="contentHtml"></div>
          </template>
        </div>

        <footer class="dlg-foot">
          <button class="fbtn ghost" @click="closeDetail">关闭</button>
          <button v-if="detail?.redirectUrl" class="fbtn primary" @click="gotoHandle">{{ handleBtnText }}</button>
        </footer>
      </div>
    </div>

    <!-- ───────── 通知设置 ───────── -->
    <div v-if="settingsVisible" class="mc-mask" @click.self="settingsVisible = false">
      <div class="mc-dialog settings">
        <header class="dlg-head">
          <span class="dlg-ico" style="background:#1677ff">
            <svg viewBox="0 0 24 24" width="15" height="15" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M18 8a6 6 0 1 0-12 0c0 7-3 8-3 8h18s-3-1-3-8" /><path d="M13.7 21a2 2 0 0 1-3.4 0" /></svg>
          </span>
          <div class="dlg-title-wrap">
            <div class="dlg-title">通知设置</div>
            <div class="dlg-sub plain">关闭后该类消息不再出现在消息中心与顶部提醒（历史记录不删除）</div>
          </div>
          <button class="dlg-close" @click="settingsVisible = false">✕</button>
        </header>
        <div class="dlg-body">
          <div class="set-row" v-for="it in settingItems" :key="it.key">
            <span class="set-ico" :style="{ background: it.color }">
              <svg viewBox="0 0 24 24" width="14" height="14" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path :d="it.icon" /></svg>
            </span>
            <div class="set-info">
              <div class="set-name">{{ it.name }}<span v-if="it.count" class="set-count">{{ it.count }} 条未读</span></div>
              <div class="set-desc">{{ it.desc }}</div>
            </div>
            <button class="switch" :class="{ on: it.enabled }" @click="it.enabled = !it.enabled">
              <span class="knob"></span>
            </button>
          </div>
        </div>
        <footer class="dlg-foot">
          <button class="fbtn ghost" @click="settingsVisible = false">取消</button>
          <button class="fbtn primary" :disabled="settingsSaving" @click="saveSettings">{{ settingsSaving ? '保存中…' : '保存' }}</button>
        </footer>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, reactive, computed, onMounted, onBeforeUnmount, watch } from 'vue'
import {
  fetchMessageList, fetchMessageDetail, markMessageRead, markMessageReadAll,
  fetchNotifySetting, saveNotifySetting, fetchDictType
} from '@/api'
import { useMessageStore } from '@/stores/message'

const props = defineProps({
  /** 当前 tab 是否是消息页（用于控制自动刷新，避免后台无谓轮询） */
  active: { type: Boolean, default: false }
})
const emit = defineEmits(['open'])

const msgStore = useMessageStore()

/* ───────── 图标 / 配色（与网页端消息类型一致） ───────── */
const TYPE_COLOR = { '1': '#f04438', '2': '#f79009', '3': '#12b76a', '4': '#1677ff' }
const TYPE_ICON = {
  '1': 'M18 8a6 6 0 1 0-12 0c0 7-3 8-3 8h18s-3-1-3-8M13.7 21a2 2 0 0 1-3.4 0',
  '2': 'M10.3 3.9 2.2 18a2 2 0 0 0 1.7 3h16.2a2 2 0 0 0 1.7-3L13.7 3.9a2 2 0 0 0-3.4 0zM12 9v4M12 17h.01',
  '3': 'M5 4h9l5 5v11H5zM14 4v5h5M9 13h6M9 17h4',
  '4': 'M4 7a2 2 0 0 1 2-2h12a2 2 0 0 1 2 2v3H4zM4 10h16v7a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2zM8 14h5'
}
const typeColor = t => TYPE_COLOR[t] || '#667085'
const typeIcon = t => TYPE_ICON[t] || TYPE_ICON['3']

/* ───────── 字典（与网页端同一份后端字典） ───────── */
const dicts = reactive({ messageType: [], messageLevel: [], bizSource: [] })
const FALLBACK = {
  messageType: [{ value: '1', label: '系统通知' }, { value: '2', label: '业务预警' }, { value: '3', label: '审批消息' }, { value: '4', label: '待办事项' }],
  messageLevel: [{ value: '1', label: '普通' }, { value: '2', label: '重要' }, { value: '3', label: '紧急' }],
  bizSource: []
}
async function loadDicts() {
  const map = { messageType: 'sys_message_type', messageLevel: 'sys_message_level', bizSource: 'sys_message_biz_source' }
  await Promise.all(Object.keys(map).map(async k => {
    try {
      const res = await fetchDictType(map[k])
      const arr = (res.data || []).map(d => ({ value: String(d.dictValue), label: d.dictLabel }))
      dicts[k] = arr.length ? arr : FALLBACK[k]
    } catch { dicts[k] = FALLBACK[k] }
  }))
}
const typeLabel = v => (dicts.messageType.find(d => d.value == v) || {}).label || '消息'
const levelLabel = v => (dicts.messageLevel.find(d => d.value == v) || {}).label || '普通'
const bizLabel = v => (dicts.bizSource.find(d => d.value == v) || {}).label || v || '—'

/* ───────── 状态 ───────── */
const list = ref([])
const total = ref(0)
const loading = ref(false)
const batchReading = ref(false)
const catKey = ref('all')
const activeStatus = ref('0')
const keyword = ref('')
const showFilter = ref(false)
const pageNum = ref(1)
const pageSize = ref(10)
const unreadAll = ref(0)
const statusCounts = ref({ '0': 0, '1': 0 })
const catCounts = ref({ total: 0, '1': 0, '2': 0, '3': 0, '4': 0 })
const notifyTypes = ref(['1', '2', '3', '4'])

const filter = reactive({ bizSource: '', messageType: '', messageLevel: '', beginTime: '', endTime: '' })

const CAT_DEF = [
  { key: 'all', label: '全部消息', color: '#667085', icon: 'M4 5h7l2 2h7v12H4z' },
  { key: '1', label: '系统通知', color: TYPE_COLOR['1'], icon: TYPE_ICON['1'] },
  { key: '2', label: '业务预警', color: TYPE_COLOR['2'], icon: TYPE_ICON['2'] },
  { key: '3', label: '审批消息', color: TYPE_COLOR['3'], icon: TYPE_ICON['3'] },
  { key: '4', label: '待办事项', color: TYPE_COLOR['4'], icon: TYPE_ICON['4'] }
]
const categories = computed(() => CAT_DEF
  .filter(c => c.key === 'all' || notifyTypes.value.includes(c.key))
  .map(c => ({ ...c, count: c.key === 'all' ? (catCounts.value.total || 0) : (catCounts.value[c.key] || 0) })))

const hasUnreadInPage = computed(() => list.value.some(m => isUnread(m)))
const filterCount = computed(() => [filter.bizSource, filter.messageType, filter.messageLevel, filter.beginTime, filter.endTime].filter(Boolean).length)
const pageCount = computed(() => Math.max(1, Math.ceil(total.value / pageSize.value)))
const pageList = computed(() => {
  const n = pageCount.value, cur = pageNum.value, out = []
  let start = Math.max(1, cur - 2), end = Math.min(n, start + 4)
  start = Math.max(1, end - 4)
  for (let i = start; i <= end; i++) out.push(i)
  return out
})

/* ───────── 展示辅助 ───────── */
const isUnread = m => !!m && !m.isRead && String(m.bizHandled || '0') !== '1'
const isHandled = m => String(m?.bizHandled || '0') === '1'

function formatTime(t) {
  if (!t) return ''
  const d = new Date(String(t).replace(/-/g, '/'))
  if (isNaN(d.getTime())) return String(t).slice(0, 16)
  const diff = Date.now() - d.getTime()
  const min = Math.floor(diff / 60000)
  const hour = Math.floor(diff / 3600000)
  const day = Math.floor(diff / 86400000)
  if (min < 1) return '刚刚'
  if (min < 60) return `${min} 分钟前`
  if (hour < 24) return `${hour} 小时前`
  if (day < 7) return `${day} 天前`
  const p = n => String(n).padStart(2, '0')
  return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())}`
}
function formatDateTime(t) {
  if (!t) return ''
  const d = new Date(String(t).replace(/-/g, '/'))
  if (isNaN(d.getTime())) return String(t).slice(0, 19)
  const p = n => String(n).padStart(2, '0')
  return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())} ${p(d.getHours())}:${p(d.getMinutes())}`
}

/** 内容高亮（与网页端同一套规则：单号 / 日期 / 金额 / 「」 / 关键字段） */
function highlight(text) {
  if (!text) return ''
  return String(text)
    .replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
    .replace(/\b([A-Z]{2,}-?[A-Z0-9][A-Z0-9-]{3,})\b/g, '<span class="hl-mono">$1</span>')
    .replace(/\d{4}[-/]\d{1,2}[-/]\d{1,2}(\s+\d{1,2}:\d{2}(:\d{2})?)?/g, '<span class="hl-em">$&</span>')
    .replace(/(¥|￥)?\d[\d,]*(\.\d{1,2})?(元|万元)/g, '<span class="hl-em">$&</span>')
    .replace(/「([^」]{2,30})」/g, '「<span class="hl-em">$1</span>」')
    .replace(/(设备|故障类型|优先级|客户|订单号|工单号|批次号|规格|型号|数量|状态|原因|类型|等级)[:：]\s*([^，。、；\s]{2,20})/g, '$1: <span class="hl-em">$2</span>')
}
const contentHtml = computed(() => {
  const t = detail.value?.messageContent
  return t ? highlight(t).replace(/\n/g, '<br/>') : '<span class="muted">（无正文内容）</span>'
})
/** 与网页端同一口径：已办理的流程任务只能看流程详情 */
const handleBtnText = computed(() => {
  const d = detail.value
  if (!d) return '前往处理'
  if (d.bizSource === 'flow' && isHandled(d)) return '查看流程详情'
  return '前往' + (d.bizEntryName || '处理')
})

/* ───────── 数据加载 ───────── */
function baseParams() {
  const p = { pageNum: pageNum.value, pageSize: pageSize.value }
  if (keyword.value.trim()) p.messageTitle = keyword.value.trim()
  const type = filter.messageType || (catKey.value !== 'all' && catKey.value !== 'read' ? catKey.value : '')
  if (type) p.messageType = type
  if (filter.messageLevel) p.messageLevel = filter.messageLevel
  if (filter.bizSource) p.bizSource = filter.bizSource
  p.readStatus = activeStatus.value
  if (filter.beginTime || filter.endTime) {
    p.params = { beginTime: filter.beginTime ? filter.beginTime + ' 00:00:00' : undefined, endTime: filter.endTime ? filter.endTime + ' 23:59:59' : undefined }
  }
  if (notifyTypes.value.length < 4) p.messageTypes = notifyTypes.value.join(',')
  return p
}

async function getList() {
  loading.value = true
  try {
    const res = await fetchMessageList(baseParams())
    list.value = res.rows || []
    total.value = res.total || 0
  } catch (e) {
    list.value = []
    total.value = 0
  } finally {
    loading.value = false
    loadCounts()
  }
}

/** 状态页签 / 左侧分类计数 */
async function loadCounts() {
  const global = { pageNum: 1, pageSize: 1 }
  if (keyword.value.trim()) global.messageTitle = keyword.value.trim()
  if (filter.messageLevel) global.messageLevel = filter.messageLevel
  if (filter.bizSource) global.bizSource = filter.bizSource
  if (filter.beginTime || filter.endTime) {
    global.params = { beginTime: filter.beginTime ? filter.beginTime + ' 00:00:00' : undefined, endTime: filter.endTime ? filter.endTime + ' 23:59:59' : undefined }
  }
  if (notifyTypes.value.length < 4) global.messageTypes = notifyTypes.value.join(',')

  const cur = { ...global }
  if (catKey.value !== 'all' && catKey.value !== 'read') cur.messageType = catKey.value
  if (filter.messageType) cur.messageType = filter.messageType

  try {
    const [unread, read, ...types] = await Promise.all([
      fetchMessageList({ ...cur, readStatus: '0' }),
      fetchMessageList({ ...cur, readStatus: '1' }),
      ...['1', '2', '3', '4'].map(t => fetchMessageList({ ...global, messageType: t, readStatus: '0' }))
    ])
    statusCounts.value = { '0': unread.total || 0, '1': read.total || 0 }
    const c = { '1': types[0].total || 0, '2': types[1].total || 0, '3': types[2].total || 0, '4': types[3].total || 0 }
    catCounts.value = { ...c, total: notifyTypes.value.reduce((s, t) => s + (c[t] || 0), 0) }
    unreadAll.value = catCounts.value.total
    // 左侧「消息」角标与网页端同一份未读数
    msgStore.unreadMessage = catCounts.value.total
    // ⚠️ 不要在这里直接 setBadge：托盘/任务栏角标由 Home.vue 汇总
    // (待办 + 消息 + 聊天) 后统一推送，这里写会把聊天/待办未读挤掉、把托盘闪烁停掉
  } catch { /* 静默 */ }
}

/** 通知设置：决定哪些类型参与列表与计数（与网页端同逻辑） */
async function loadNotifyTypes() {
  try {
    const res = await fetchNotifySetting()
    const d = res.data || {}
    const types = []
    if ((d.notifySystem ?? '1') !== '0') types.push('1')
    if ((d.notifyAlert ?? '1') !== '0') types.push('2')
    if ((d.notifyAudit ?? '1') !== '0') types.push('3')
    if ((d.notifyTodo ?? '1') !== '0') types.push('4')
    notifyTypes.value = types
    if (catKey.value !== 'all' && catKey.value !== 'read' && !types.includes(catKey.value)) catKey.value = 'all'
  } catch { /* 用默认全放行 */ }
}

async function refreshAll() {
  if (loading.value) return
  await getList()
}

/* ───────── 交互 ───────── */
function selectCat(key) {
  catKey.value = key
  if (key === 'all') { activeStatus.value = '0' }
  else if (key === 'read') { activeStatus.value = '1' }
  else { activeStatus.value = '0' }
  pageNum.value = 1
  getList()
}
function switchStatus(v) {
  activeStatus.value = v
  if (v === '1' && catKey.value === 'all') catKey.value = 'all'
  pageNum.value = 1
  getList()
}
function onSearch() { pageNum.value = 1; getList() }
function clearKeyword() { keyword.value = ''; pageNum.value = 1; getList() }
function applyFilter() { showFilter.value = false; pageNum.value = 1; getList() }
function resetFilter() {
  Object.assign(filter, { bizSource: '', messageType: '', messageLevel: '', beginTime: '', endTime: '' })
  pageNum.value = 1
  getList()
}
function goPage(p) {
  const n = Math.min(Math.max(1, p), pageCount.value)
  if (n === pageNum.value) return
  pageNum.value = n
  getList()
}
function onSizeChange() { pageNum.value = 1; getList() }

async function markOne(row) {
  try {
    await markMessageRead(row.messageId)
    row.isRead = true
    loadCounts()
    // 让网页端下次加载时读到同一状态（数据在服务端，无需额外处理）
  } catch { /* 静默 */ }
}

async function markPageRead() {
  const ids = list.value.filter(m => isUnread(m)).map(m => m.messageId)
  if (!ids.length) return
  batchReading.value = true
  try {
    await markMessageReadAll(ids.join(','))
    list.value.forEach(m => { m.isRead = true })
    // 未读列表里已读的应移出（与网页端一致：批量标记后重新查询）
    if (activeStatus.value === '0') await getList()
    else loadCounts()
  } finally { batchReading.value = false }
}

/* ───────── 详情 ───────── */
const detailVisible = ref(false)
const detailLoading = ref(false)
const detail = ref(null)

async function openDetail(row) {
  if (!row?.messageId) return
  detailVisible.value = true
  detail.value = { ...row }
  detailLoading.value = true
  try {
    const res = await fetchMessageDetail(row.messageId)
    if (res?.data) detail.value = res.data
  } catch { /* 用列表数据兜底 */ }
  detailLoading.value = false
  // 与网页端一致：打开详情即标记已读
  if (isUnread(detail.value)) {
    try {
      await markMessageRead(detail.value.messageId)
      detail.value.isRead = true
      const item = list.value.find(m => m.messageId === detail.value.messageId)
      if (item) item.isRead = true
      loadCounts()
    } catch { /* 静默 */ }
  }
}
function closeDetail() { detailVisible.value = false; detail.value = null }

/** 前往处理：交给 Home 用当前窗口 iframe 打开（与模块中心一致，免二次登录） */
function gotoHandle() {
  const d = detail.value
  if (!d?.redirectUrl) return
  const [rawPath, qs] = String(d.redirectUrl).split('?')
  const query = {}
  if (qs) qs.split('&').forEach(kv => { const [k, v] = kv.split('='); if (k) query[decodeURIComponent(k)] = v ? decodeURIComponent(v) : '' })
  // 已办理的流程任务：办理页会提示任务不存在，改开流程详情（与网页端同一规则）
  if (rawPath === '/flow/task/handle' && isHandled(d) && query.instanceId) {
    emit('open', { name: '流程详情', path: `/flow/detail/create?instanceId=${encodeURIComponent(query.instanceId)}&defName=${encodeURIComponent(query.defName || query.title || '')}`, color: TYPE_COLOR['3'], desc: d.bizEntryName || '' })
    closeDetail()
    return
  }
  emit('open', {
    name: d.bizEntryName || '消息处理',
    path: d.redirectUrl,
    color: typeColor(d.messageType),
    desc: d.messageTitle || ''
  })
  closeDetail()
}

/* ───────── 通知设置 ───────── */
const settingsVisible = ref(false)
const settingsLoading = ref(false)
const settingsSaving = ref(false)
const settingItems = ref([
  { key: 'notifySystem', type: '1', name: '系统通知', desc: '系统升级、维护等重要通知', enabled: true, count: 0, color: TYPE_COLOR['1'], icon: TYPE_ICON['1'] },
  { key: 'notifyAlert', type: '2', name: '业务预警', desc: '库存不足、订单异常等预警消息', enabled: true, count: 0, color: TYPE_COLOR['2'], icon: TYPE_ICON['2'] },
  { key: 'notifyAudit', type: '3', name: '审批消息', desc: '待审批、审批结果等消息提醒', enabled: true, count: 0, color: TYPE_COLOR['3'], icon: TYPE_ICON['3'] },
  { key: 'notifyTodo', type: '4', name: '待办事项', desc: '任务分配、到期提醒等待办消息', enabled: true, count: 0, color: TYPE_COLOR['4'], icon: TYPE_ICON['4'] }
])

async function openSettings() {
  settingsVisible.value = true
  settingsLoading.value = true
  try {
    const [setting, ...counts] = await Promise.all([
      fetchNotifySetting(),
      ...settingItems.value.map(it => fetchMessageList({ pageNum: 1, pageSize: 1, readStatus: '0', messageType: it.type }))
    ])
    const d = setting.data || {}
    settingItems.value.forEach((it, i) => {
      it.enabled = (d[it.key] ?? '1') !== '0'
      it.count = counts[i].total || 0
    })
  } catch { /* 静默 */ }
  settingsLoading.value = false
}

async function saveSettings() {
  settingsSaving.value = true
  const body = {}
  settingItems.value.forEach(it => { body[it.key] = it.enabled ? '1' : '0' })
  try {
    await saveNotifySetting(body)
    settingsVisible.value = false
    await loadNotifyTypes()
    pageNum.value = 1
    await getList()
  } catch { /* 静默 */ }
  settingsSaving.value = false
}

/* ───────── 自动同步（网页端改了 / 别人发了新消息 → 这里自动刷新） ───────── */
let timer = null
function startPoll() {
  stopPoll()
  timer = setInterval(() => {
    if (!props.active || document.hidden) return
    if (!loading.value) getList()
  }, 30000)
}
function stopPoll() { if (timer) { clearInterval(timer); timer = null } }
function onFocus() { if (props.active) getList() }

watch(() => props.active, v => {
  if (v) getList()
})
watch(catKey, (n, o) => {
  // 已处理消息可能因业务状态变化从"未读"转为"已读"，切分类时顺手刷新计数
  if (n !== o) loadCounts()
})

onMounted(async () => {
  await Promise.all([loadDicts(), loadNotifyTypes()])
  await getList()
  startPoll()
  window.addEventListener('focus', onFocus)
})
onBeforeUnmount(() => {
  stopPoll()
  window.removeEventListener('focus', onFocus)
})
</script>

<style scoped>
.mc {
  height: 100%;
  display: flex;
  background: #f5f6f8;
  font-family: -apple-system, BlinkMacSystemFont, "PingFang SC", "Microsoft YaHei", sans-serif;
  color: #1f2329;
  font-size: 13px;
}

/* ───── 左侧分类 ───── */
.mc-side {
  width: 208px; flex-shrink: 0;
  background: #fff;
  border-right: 1px solid #eef0f3;
  display: flex; flex-direction: column;
}
.side-head { padding: 14px 14px 10px; }
.side-title { font-size: 12px; font-weight: 600; color: #8a8f99; letter-spacing: .3px; margin-bottom: 9px; }
.side-search {
  position: relative; display: flex; align-items: center;
  background: #f5f6f8; border: 1px solid transparent; border-radius: 8px;
  padding: 0 8px; height: 30px; transition: border-color .18s, background .18s;
}
.side-search:focus-within { background: #fff; border-color: #1677ff; }
.s-ico { color: #a0a6b0; flex-shrink: 0; }
.side-search input {
  flex: 1; min-width: 0; border: 0; outline: 0; background: transparent;
  font-size: 12.5px; color: #1f2329; padding: 0 6px;
}
.side-search input::placeholder { color: #b4b9c2; }
.s-clear { border: 0; background: transparent; color: #b4b9c2; cursor: pointer; font-size: 11px; padding: 2px; }

.cat-list { flex: 1; overflow-y: auto; padding: 0 8px 8px; }
.cat {
  width: 100%; display: flex; align-items: center; gap: 9px;
  padding: 8px 8px; margin-bottom: 2px;
  border: 0; background: transparent; border-radius: 8px;
  cursor: pointer; text-align: left; font-size: 13px; color: #3f444d;
  transition: background .15s, color .15s;
}
.cat:hover { background: #f6f8fb; }
.cat.on { background: #eaf3ff; color: #1677ff; font-weight: 600; }
.cat-ico { width: 22px; height: 22px; border-radius: 6px; display: flex; align-items: center; justify-content: center; flex-shrink: 0; }
.cat-name { flex: 1; min-width: 0; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.cat-count {
  min-width: 18px; height: 17px; padding: 0 5px; border-radius: 9px;
  background: #f04438; color: #fff; font-size: 11px; font-weight: 600;
  display: inline-flex; align-items: center; justify-content: center;
}
.cat-count.hot { background: #1677ff; }
.cat-divider { height: 1px; background: #f0f2f5; margin: 6px 8px; }

.side-foot { padding: 8px; border-top: 1px solid #f0f2f5; }
.side-btn {
  width: 100%; display: flex; align-items: center; justify-content: center; gap: 6px;
  height: 32px; border: 1px solid #e6e8ec; border-radius: 8px;
  background: #fff; color: #5a616b; font-size: 12.5px; cursor: pointer;
  transition: all .15s;
}
.side-btn:hover { border-color: #1677ff; color: #1677ff; background: #f7fbff; }

/* ───── 右侧主区 ───── */
.mc-main { flex: 1; min-width: 0; display: flex; flex-direction: column; background: #f5f6f8; }

.mc-toolbar {
  display: flex; align-items: center; justify-content: space-between;
  gap: 12px; padding: 12px 16px 10px;
}
.seg { display: inline-flex; background: #eceef2; border-radius: 8px; padding: 3px; }
.seg button {
  border: 0; background: transparent; border-radius: 6px;
  padding: 5px 14px; font-size: 12.5px; color: #5a616b; cursor: pointer;
  display: inline-flex; align-items: center; gap: 6px; transition: all .15s;
}
.seg button.on { background: #fff; color: #1677ff; font-weight: 600; box-shadow: 0 1px 2px rgba(16,24,40,.08); }
.seg-n {
  min-width: 16px; height: 16px; padding: 0 4px; border-radius: 8px;
  background: #e4e7ec; color: #667085; font-size: 11px; font-weight: 600;
  display: inline-flex; align-items: center; justify-content: center;
}
.seg-n.hot { background: #f04438; color: #fff; }

.toolbar-actions { display: flex; align-items: center; gap: 8px; }
.tbtn {
  height: 30px; padding: 0 12px; border-radius: 8px;
  border: 1px solid #e6e8ec; background: #fff; color: #5a616b;
  font-size: 12.5px; cursor: pointer; display: inline-flex; align-items: center; gap: 5px;
  transition: all .15s;
}
.tbtn:hover:not(:disabled) { border-color: #1677ff; color: #1677ff; }
.tbtn:disabled { opacity: .5; cursor: not-allowed; }
.tbtn.on { border-color: #1677ff; color: #1677ff; background: #f7fbff; }
.tbtn.icon-only { padding: 0 9px; }
.tbtn-dot {
  min-width: 15px; height: 15px; padding: 0 4px; border-radius: 8px; background: #1677ff; color: #fff;
  font-size: 10.5px; display: inline-flex; align-items: center; justify-content: center;
}
.spin { animation: spin 1s linear infinite; transform-origin: center; }
@keyframes spin { to { transform: rotate(360deg); } }

/* 筛选 */
.mc-filter {
  margin: 0 16px 10px; padding: 12px;
  background: #fff; border: 1px solid #eef0f3; border-radius: 10px;
  display: flex; flex-wrap: wrap; gap: 10px 14px; align-items: flex-end;
}
.fld { display: flex; flex-direction: column; gap: 5px; font-size: 12px; color: #8a8f99; }
.fld select, .fld input {
  height: 30px; min-width: 132px; border: 1px solid #e6e8ec; border-radius: 7px;
  background: #fff; font-size: 12.5px; color: #1f2329; padding: 0 8px; outline: 0;
}
.fld select:focus, .fld input:focus { border-color: #1677ff; }
.fld-range { display: flex; align-items: center; gap: 6px; }
.fld-range input { min-width: 122px; }
.fld-range i { color: #c9cfd8; font-style: normal; }
.filter-btns { margin-left: auto; display: flex; gap: 8px; }
.fbtn {
  height: 30px; padding: 0 16px; border-radius: 7px; font-size: 12.5px; cursor: pointer;
  border: 1px solid #e6e8ec; background: #fff; color: #5a616b; transition: all .15s;
}
.fbtn.ghost:hover { border-color: #c9cfd8; background: #fafbfc; }
.fbtn.primary { background: #1677ff; border-color: #1677ff; color: #fff; }
.fbtn.primary:hover { background: #0f6ae0; }
.fbtn:disabled { opacity: .6; cursor: not-allowed; }

/* 列表 */
.mc-list { flex: 1; min-height: 0; overflow-y: auto; padding: 0 16px 8px; }

.item {
  position: relative; display: flex; gap: 11px; align-items: flex-start;
  background: #fff; border: 1px solid #eef0f3; border-radius: 10px;
  padding: 12px 14px 12px 16px; margin-bottom: 8px; cursor: pointer;
  transition: box-shadow .18s, border-color .18s, transform .18s;
}
.item:hover { border-color: #dbe4f0; box-shadow: 0 2px 10px rgba(16,24,40,.07); }
.item.unread { background: #fff; border-color: #e3eefc; }
.item-bar { position: absolute; left: 0; top: 12px; bottom: 12px; width: 3px; border-radius: 0 3px 3px 0; opacity: .35; }
.item.unread .item-bar { opacity: 1; }
.item-ico { width: 30px; height: 30px; border-radius: 8px; display: flex; align-items: center; justify-content: center; flex-shrink: 0; margin-top: 1px; }

.item-body { flex: 1; min-width: 0; }
.item-meta { display: flex; align-items: center; gap: 7px; flex-wrap: wrap; margin-bottom: 4px; }
.tag { height: 18px; padding: 0 7px; border-radius: 4px; font-size: 11.5px; font-weight: 600; display: inline-flex; align-items: center; }
.meta-txt { font-size: 11.5px; color: #98a2b3; }
.item-title { font-size: 13.5px; font-weight: 600; color: #1f2329; line-height: 1.45; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.item.unread .item-title { color: #101828; }
.item-desc {
  margin-top: 3px; font-size: 12.5px; color: #7a828d; line-height: 1.55;
  display: flex; align-items: baseline; gap: 6px; flex-wrap: wrap;
}
.desc-txt { overflow: hidden; display: -webkit-box; -webkit-line-clamp: 1; -webkit-box-orient: vertical; }
.handled { height: 17px; padding: 0 6px; border-radius: 4px; background: #f2f4f7; color: #98a2b3; font-size: 11px; display: inline-flex; align-items: center; }
.lvl { height: 17px; padding: 0 6px; border-radius: 4px; font-size: 11px; font-weight: 600; display: inline-flex; align-items: center; flex-shrink: 0; }
.lvl-1 { background: #f2f4f7; color: #667085; }
.lvl-2 { background: #fff7e8; color: #b54708; }
.lvl-3 { background: #fef3f2; color: #b42318; }

.item-right { display: flex; flex-direction: column; align-items: flex-end; gap: 8px; flex-shrink: 0; }
.item-time { font-size: 11.5px; color: #a6adba; white-space: nowrap; }
.item-btns { display: flex; gap: 6px; }
.ib {
  height: 25px; padding: 0 9px; border-radius: 6px; border: 1px solid #e6e8ec;
  background: #fff; color: #5a616b; font-size: 11.5px; cursor: pointer;
  display: inline-flex; align-items: center; gap: 4px; transition: all .15s;
}
.ib:hover { border-color: #1677ff; color: #1677ff; }
.ib.primary { border-color: #1677ff; color: #1677ff; background: #f5faff; }
.ib.ghost { padding: 0 7px; }

/* 空态 / 加载 */
.mc-empty {
  height: 100%; min-height: 220px;
  display: flex; flex-direction: column; align-items: center; justify-content: center;
  gap: 9px; color: #98a2b3; font-size: 12.5px;
}
.mc-empty.small { min-height: 120px; }
.e-title { font-size: 13.5px; color: #5a616b; font-weight: 600; margin-top: 2px; }
.e-hint { font-size: 12px; color: #a6adba; }
.loader {
  width: 26px; height: 26px; border-radius: 50%;
  border: 3px solid #e8eaee; border-top-color: #1677ff;
  animation: spin 1s linear infinite;
}

/* 分页 */
.mc-pager {
  display: flex; align-items: center; gap: 12px;
  padding: 10px 16px; border-top: 1px solid #eef0f3; background: #fff;
}
.p-total { font-size: 12px; color: #8a8f99; }
.p-size {
  height: 27px; border: 1px solid #e6e8ec; border-radius: 7px;
  background: #fff; font-size: 12px; color: #5a616b; padding: 0 6px; outline: 0;
}
.p-btns { margin-left: auto; display: flex; gap: 5px; }
.p-btn {
  min-width: 30px; height: 27px; padding: 0 8px; border-radius: 7px;
  border: 1px solid #e6e8ec; background: #fff; color: #5a616b;
  font-size: 12px; cursor: pointer; transition: all .15s;
}
.p-btn:hover:not(:disabled) { border-color: #1677ff; color: #1677ff; }
.p-btn:disabled { opacity: .45; cursor: not-allowed; }
.p-btn.on { background: #1677ff; border-color: #1677ff; color: #fff; font-weight: 600; }

/* ───── 弹窗 ───── */
.mc-mask {
  position: fixed; inset: 0; z-index: 100;
  background: rgba(15,23,42,.42);
  display: flex; align-items: center; justify-content: center;
  animation: fade .16s ease-out;
}
@keyframes fade { from { opacity: 0 } to { opacity: 1 } }
.mc-dialog {
  background: #fff; border-radius: 12px; overflow: hidden;
  box-shadow: 0 18px 48px -12px rgba(16,24,40,.3);
  display: flex; flex-direction: column;
  animation: pop .18s cubic-bezier(.16,.84,.44,1);
}
@keyframes pop { from { opacity: 0; transform: translateY(8px) scale(.98) } to { opacity: 1; transform: none } }
.mc-dialog.detail { width: 560px; max-height: 78vh; }
.mc-dialog.settings { width: 520px; max-height: 78vh; }

.dlg-head { display: flex; gap: 11px; align-items: flex-start; padding: 16px 16px 12px; border-bottom: 1px solid #f0f2f5; }
.dlg-ico { width: 30px; height: 30px; border-radius: 8px; display: flex; align-items: center; justify-content: center; flex-shrink: 0; }
.dlg-title-wrap { flex: 1; min-width: 0; }
.dlg-title { font-size: 15px; font-weight: 600; color: #101828; line-height: 1.4; }
.dlg-sub { display: flex; align-items: center; gap: 7px; margin-top: 5px; flex-wrap: wrap; }
.dlg-sub.plain { font-size: 12px; color: #98a2b3; }
.sub-txt { font-size: 11.5px; color: #a6adba; }
.dlg-close { border: 0; background: transparent; color: #a6adba; font-size: 14px; cursor: pointer; padding: 3px 5px; border-radius: 6px; }
.dlg-close:hover { background: #f2f4f7; color: #5a616b; }

.dlg-body { flex: 1; min-height: 0; overflow-y: auto; padding: 14px 16px; }
.kv-grid { display: grid; grid-template-columns: 1fr 1fr; gap: 10px 16px; padding-bottom: 12px; border-bottom: 1px dashed #f0f2f5; }
.kv label { display: block; font-size: 11.5px; color: #98a2b3; margin-bottom: 3px; }
.kv div { font-size: 12.5px; color: #3f444d; word-break: break-all; }
.st { height: 18px; padding: 0 7px; border-radius: 4px; font-size: 11px; display: inline-flex; align-items: center; }
.st.read { background: #f2f4f7; color: #667085; }
.st.unread { background: #eaf3ff; color: #1677ff; }
.ml6 { margin-left: 6px; }
.content-box { margin-top: 12px; font-size: 13px; line-height: 1.75; color: #3f444d; word-break: break-word; }
.muted { color: #a6adba; }
.content-box :deep(.hl-mono) { font-family: ui-monospace, Menlo, Consolas, monospace; background: #f2f4f7; padding: 1px 4px; border-radius: 4px; font-size: 12px; color: #475467; }
.content-box :deep(.hl-em) { color: #1677ff; font-weight: 600; }

.dlg-foot { display: flex; justify-content: flex-end; gap: 8px; padding: 12px 16px; border-top: 1px solid #f0f2f5; background: #fcfcfd; }

/* 设置项 */
.set-row { display: flex; align-items: center; gap: 11px; padding: 12px 0; border-bottom: 1px solid #f5f6f8; }
.set-row:last-child { border-bottom: 0; }
.set-ico { width: 28px; height: 28px; border-radius: 7px; display: flex; align-items: center; justify-content: center; flex-shrink: 0; }
.set-info { flex: 1; min-width: 0; }
.set-name { font-size: 13px; font-weight: 600; color: #1f2329; display: flex; align-items: center; gap: 7px; }
.set-count { height: 17px; padding: 0 6px; border-radius: 4px; background: #fef3f2; color: #b42318; font-size: 11px; font-weight: 600; display: inline-flex; align-items: center; }
.set-desc { font-size: 11.5px; color: #98a2b3; margin-top: 2px; }

.switch {
  width: 38px; height: 21px; border-radius: 11px; border: 0; background: #d5d9e0;
  position: relative; cursor: pointer; transition: background .18s; flex-shrink: 0; padding: 0;
}
.switch.on { background: #1677ff; }
.switch .knob {
  position: absolute; top: 2px; left: 2px; width: 17px; height: 17px;
  border-radius: 50%; background: #fff; box-shadow: 0 1px 2px rgba(16,24,40,.2);
  transition: transform .18s;
}
.switch.on .knob { transform: translateX(17px); }
</style>
