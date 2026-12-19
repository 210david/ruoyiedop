<template>
  <div class="panel">
    <div class="panel-header">
      <h2>消息中心</h2>
      <div>
        <button v-if="unread > 0" class="btn-sm ghost" @click="markAll">全部已读</button>
        <button class="btn-sm" @click="refresh">刷新</button>
      </div>
    </div>

    <!-- ============ Tab 分类过滤 ============ -->
    <div class="filter-tabs">
      <div
        v-for="tab in tabs" :key="tab.key"
        :class="['ft', activeTab===tab.key?'on':'']"
        @click="activeTab = tab.key"
      >
        <span class="ft-icon">{{ tab.icon }}</span>
        <span class="ft-text">{{ tab.label }}</span>
        <span v-if="tab.unread" class="ft-count">{{ tab.unread }}</span>
      </div>
    </div>

    <div v-if="loading" class="empty">加载中…</div>
    <div v-else-if="filteredGroups.length === 0" class="empty">
      <div class="empty-emoji">📭</div>
      暂无{{ activeTabLabel }}消息
    </div>

    <!-- ============ 分组列表 ============ -->
    <div v-else>
      <template v-for="(group, gi) in filteredGroups" :key="group.key">
        <div class="group-head">
          <span class="group-bar" :style="{background: group.color}"></span>
          <span class="group-title">{{ group.icon }} {{ group.label }}</span>
          <span class="group-count">{{ group.unread ? `· ${group.unread} 条未读` : '' }}</span>
        </div>

        <ul class="msg-list">
          <li
            v-for="m in group.items" :key="m.messageId"
            :class="[
              'msg-item',
              m.isRead ? '' : 'unread',
              m.messageLevel === '3' && !m.isRead ? 'urgent' : '',
              canOpen(m) ? 'clickable' : ''
            ]"
            @click="canOpen(m) && openUrl(m)"
          >
            <!-- 优先级彩色条 -->
            <div class="msg-level" :class="levelCls(m.messageLevel)"></div>

            <div class="msg-body">
              <div class="msg-title">
                <span class="title-text">{{ m.messageTitle }}</span>
                <!-- 紧急标签 -->
                <span v-if="m.messageLevel==='3'" class="urgent-tag">🚨 紧急</span>
                <span v-else-if="m.messageLevel==='2'" class="warn-tag">⚠️ 重要</span>
                <!-- 业务标签 -->
                <span v-if="m.bizSource && m.bizSource!=='system'" class="biz-tag">{{ bizLabel(m.bizSource) }}</span>
                <span class="title-spacer"></span>
                <span class="title-time">{{ m.createTime }}</span>
              </div>

              <div class="msg-content">{{ m.messageContent || '—' }}</div>

              <div class="msg-meta">
                <span>{{ typeLabel(m.messageType) }}</span>
                <span v-if="!m.isRead" class="dot-unread">· 未读</span>
                <span v-else class="dot-read">· 已读</span>
              </div>
            </div>

            <div class="msg-right">
              <button v-if="!m.isRead" class="btn-sm mini" @click.stop="markOne(m)">已读</button>
              <button v-if="canOpen(m)" class="btn-sm mini ghost" @click.stop="openUrl(m)">办理→</button>
            </div>
          </li>
        </ul>
      </template>
    </div>
  </div>
</template>

<script setup>
import { ref, computed, onMounted } from 'vue'
import { useMessageStore } from '@/stores/message'
import { useAuthStore } from '@/stores/auth'
import { fetchDesktopMessages, markDesktopMessageRead, markDesktopMessageReadAll } from '@/api'

const msgStore = useMessageStore()
const auth = useAuthStore()
const activeTab = ref('all')
const loading = ref(false)

/* ============ Tab 定义 ============
   消息 Tab 只显示 type=1 系统通知 + type=2 业务预警
   type=3 审批 / type=4 待办 → 由侧边栏「待办」Tab 单独承载,这里不混
*/
const TABS = [
  { key: 'all',      label: '全部',      icon: '📋', types: ['1', '2'] },   // 全部 = 系统 + 预警
  { key: 'system',   label: '系统通知',   icon: '🔔', types: ['1'] },        // 系统
  { key: 'warn',     label: '业务预警',   icon: '⚠️', types: ['2'] },        // 业务预警
]

const tabs = computed(() => {
  return TABS.map(t => ({
    ...t,
    unread: countByTypes(t.types, true),
  }))
})

const activeTabLabel = computed(() => TABS.find(t => t.key === activeTab.value)?.label || '')

/* ============ 分组计算(仅算一次) ============ */
function countByTypes(types, onlyUnread) {
  let arr = msgStore.messages
  if (onlyUnread) arr = arr.filter(m => !m.isRead)
  if (types === null) return arr.length
  return arr.filter(m => types.includes(String(m.messageType))).length
}

/* ============ 过滤 + 分组 + 优先级排序 ============ */
const filteredGroups = computed(() => {
  let arr = [...msgStore.messages]

  // 按 Tab 过滤
  const curTab = TABS.find(t => t.key === activeTab.value)
  if (curTab && curTab.types) {
    arr = arr.filter(m => curTab.types.includes(String(m.messageType)))
  }

  // 按 messageType 分组(消息 Tab 只管 type=1 系统 + type=2 预警)
  // type=3 审批 / type=4 待办 由侧边栏「待办」Tab 单独承载,这里彻底不渲染
  const groupDefs = [
    { key: 'warn',    label: '业务预警',   icon: '⚠️', types: ['2'],      color: 'linear-gradient(180deg,#f59e0b,#d97706)' },
    { key: 'system',  label: '系统通知',   icon: '🔔', types: ['1'],      color: 'linear-gradient(180deg,#64748b,#475569)' },
  ]

  const groups = []
  for (const g of groupDefs) {
    // 当前 Tab 不是 all 且不是这个组 → 跳过
    if (curTab && curTab.types && !curTab.types.some(t => g.types.includes(t))) continue

    let items = arr.filter(m => g.types.includes(String(m.messageType)))
    if (items.length === 0) continue

    // 优先级排序: 未读在上 > 紧急(3) > 重要(2) > 普通(1) > 时间倒序
    items.sort((a, b) => {
      // 未读优先
      if (!!a.isRead !== !!b.isRead) return a.isRead ? 1 : -1
      // 紧急优先
      const la = Number(a.messageLevel || 1), lb = Number(b.messageLevel || 1)
      if (la !== lb) return lb - la
      // 时间倒序
      return new Date(b.createTime || 0) - new Date(a.createTime || 0)
    })

    groups.push({
      ...g,
      items,
      unread: items.filter(m => !m.isRead).length,
    })
  }

  return groups
})

/* ============ 业务跳转 ============ */
function canOpen(m) {
  return (m.messageType === '3' || m.messageType === '4') && m.redirectUrl
}
function openUrl(m) {
  let url = m.redirectUrl
  if (!url) return

  // 相对路径 → 拼 ruoyi-ui 绝对地址(开发 8082 / 生产同源)
  if (!/^https?:\/\//i.test(url)) {
    const base = import.meta.env.DEV ? 'http://localhost:8082' : ''
    url = base + (url.startsWith('/') ? url : '/' + url)
  }

  // SSO: 追加 ssoToken
  try {
    const u = new URL(url)
    if (auth.token && !u.searchParams.has('ssoToken')) {
      u.searchParams.set('ssoToken', auth.token)
    }
    url = u.toString()
  } catch {
    const sep = url.includes('?') ? '&' : '?'
    url = `${url}${sep}ssoToken=${encodeURIComponent(auth.token || '')}`
  }
  if (window.electronAPI) window.electronAPI.openExternal(url)
  else window.open(url, '_blank')
  // 标记已读
  markOne(m)
}

/* ============ 操作 ============ */
async function refresh() {
  loading.value = true
  try {
    const r = await fetchDesktopMessages()
    if (r.code === 200) {
      msgStore.setMessages(r.data || [], r.totalUnread || 0)
    }
  } catch {} finally { loading.value = false }
}

async function markOne(m) {
  try { await markDesktopMessageRead(m.messageId) } catch {}
  msgStore.markMessageRead(m.messageId)
}

async function markAll() {
  const ids = filteredGroups.value.flatMap(g => g.items).filter(x => !x.isRead).map(x => x.messageId).join(',')
  try { await markDesktopMessageReadAll(ids) } catch {}
  msgStore.markAllMessageRead()
}

/* ============ label 辅助 ============ */
function levelCls(l) { return { '1':'lv-info', '2':'lv-warn', '3':'lv-urgent' }[String(l)] || 'lv-info' }
function levelLabel(l) { return { '1':'普通', '2':'重要', '3':'紧急' }[String(l)] || '' }
function typeLabel(t) { return { '1':'系统通知', '2':'业务预警', '3':'审批消息', '4':'待办事项' }[String(t)] || '消息' }
function bizLabel(s) {
  const map = { flow: '流程', wms: '仓储', crm: '客户', hr: '人事', finance: '财务', system: '系统' }
  return map[s] || s || ''
}

onMounted(refresh)
</script>

<style scoped>
.panel { padding: 28px 32px; max-width: 880px; margin: 0 auto; }
.panel-header {
  display: flex; justify-content: space-between; align-items: center;
  margin-bottom: 14px;
}
.panel-header h2 {
  font-size: 18px; font-weight: 600; color: #1f2937;
  display: flex; align-items: center; gap: 10px;
}
.panel-header h2::before {
  content: ''; width: 4px; height: 18px; border-radius: 2px;
  background: linear-gradient(180deg, #3b82f6, #6366f1);
}
.btn-sm {
  padding: 6px 16px; background: #fff; color: #475569;
  border: 1px solid #e2e8f0; border-radius: 8px;
  font-size: 12px; cursor: pointer; font-weight: 500;
  transition: all .15s;
}
.btn-sm:hover { background: #f8fafc; border-color: #cbd5e1; color: #1f2937; }
.btn-sm.ghost { background: transparent; color: #2563eb; border-color: #bfdbfe; }
.btn-sm.ghost:hover { background: #eff6ff; border-color: #93c5fd; }
.btn-sm.mini { padding: 4px 12px; font-size: 11px; border-radius: 6px; }

/* ============ Tab 过滤 ============ */
.filter-tabs { display: flex; gap: 10px; margin-bottom: 18px; flex-wrap: wrap; }
.ft {
  padding: 8px 18px; font-size: 13px; background: #fff; color: #64748b;
  border: 1px solid #e2e8f0; border-radius: 20px; cursor: pointer;
  display: flex; align-items: center; gap: 6px;
  transition: all .15s; font-weight: 500;
}
.ft:hover { background: #f8fafc; color: #1f2937; border-color: #cbd5e1; }
.ft.on {
  background: linear-gradient(135deg, #3b82f6, #6366f1);
  color: #fff; border-color: transparent;
  box-shadow: 0 3px 10px rgba(59,130,246,.3);
}
.ft-icon { font-size: 13px; }
.ft-count {
  background: rgba(255,255,255,.3); color: #fff;
  padding: 0 7px; border-radius: 10px; font-size: 11px; font-weight: 600;
}
.ft:not(.on) .ft-count { background: #fef2f2; color: #ef4444; }

/* ============ 分组标题 ============ */
.group-head {
  display: flex; align-items: center; gap: 10px;
  margin: 8px 0 12px; padding-left: 4px;
}
.group-bar {
  width: 4px; height: 16px; border-radius: 2px;
}
.group-title { font-size: 14px; font-weight: 600; color: #1f2937; }
.group-count { font-size: 12px; color: #94a3b8; font-weight: normal; }

.empty { text-align: center; padding: 80px; color: #94a3b8; }
.empty-emoji { font-size: 40px; margin-bottom: 12px; }

/* ============ 消息列表 ============ */
.msg-list { list-style: none; margin-bottom: 8px; }
.msg-item {
  display: flex; gap: 14px; background: #fff; padding: 16px 20px;
  border-radius: 12px; margin-bottom: 10px;
  align-items: flex-start;
  border: 1px solid #f1f5f9;
  box-shadow: 0 1px 2px rgba(15,23,42,.04);
  transition: all .2s ease;
  position: relative; overflow: hidden;
}
.msg-item:hover {
  box-shadow: 0 4px 14px rgba(15,23,42,.06);
  border-color: #e2e8f0;
}
.msg-item.clickable { cursor: pointer; }
.msg-item.clickable:hover { transform: translateX(2px); }

/* 未读 */
.msg-item.unread {
  border-left: 3px solid #3b82f6;
  background: linear-gradient(90deg, #fafbff 0%, #fff 20%);
}

/* 紧急呼吸灯 */
.msg-item.urgent {
  border-left-color: #ef4444;
  animation: urgentBreath 2.2s ease-in-out infinite;
}
@keyframes urgentBreath {
  0%, 100% { box-shadow: 0 1px 2px rgba(239,68,68,.15); }
  50%      { box-shadow: 0 0 0 3px rgba(239,68,68,.18), 0 4px 16px rgba(239,68,68,.12); }
}

/* 优先级彩色条 */
.msg-level { width: 4px; border-radius: 2px; margin-top: 4px; flex-shrink: 0; }
.lv-info   { background: #3b82f6; }
.lv-warn   { background: #f59e0b; }
.lv-urgent { background: #ef4444; }

.msg-body { flex: 1; min-width: 0; }
.msg-right { display: flex; flex-direction: column; gap: 6px; flex-shrink: 0; }

.msg-title { font-size: 14px; color: #374151; display: flex; gap: 6px; align-items: center; flex-wrap: wrap; }
.title-text { font-weight: 500; }
.msg-item.unread .title-text { font-weight: 600; color: #1f2937; }
.title-spacer { flex: 1; }
.title-time { font-size: 12px; color: #94a3b8; flex-shrink: 0; }

/* 标签 */
.urgent-tag {
  background: #fef2f2; color: #dc2626;
  padding: 1px 9px; border-radius: 10px; font-size: 11px; font-weight: 600;
  animation: urgentBreathTag 2.2s ease-in-out infinite;
}
@keyframes urgentBreathTag {
  0%, 100% { opacity: 1; }
  50%      { opacity: .6; }
}
.warn-tag {
  background: #fffbeb; color: #d97706;
  padding: 1px 9px; border-radius: 10px; font-size: 11px; font-weight: 600;
}
.biz-tag {
  background: #f1f5f9; color: #475569;
  padding: 1px 9px; border-radius: 10px; font-size: 11px;
}

.msg-content { font-size: 13px; color: #64748b; margin-top: 6px; overflow: hidden; text-overflow: ellipsis; }
.msg-meta { font-size: 12px; color: #94a3b8; margin-top: 8px; display: flex; gap: 8px; align-items: center; }
.dot-unread { color: #3b82f6; font-weight: 500; }
.dot-read { color: #cbd5e1; }
</style>
