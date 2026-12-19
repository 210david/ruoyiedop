<template>
  <div class="fl-page">
    <header class="fl-bar">
      <div class="fl-seg">
        <button :class="{ on: readFlag === '0' }" @click="switchFlag('0')">
          <span>未读</span><span class="fl-seg-n hot">{{ count || 0 }}</span>
        </button>
        <button :class="{ on: readFlag === '' }" @click="switchFlag('')">
          <span>全部</span>
        </button>
      </div>

      <div class="fl-tools">
        <div class="fl-kw">
          <svg viewBox="0 0 24 24" width="13" height="13" fill="none" stroke="currentColor" stroke-width="2">
            <circle cx="11" cy="11" r="7" /><line x1="21" y1="21" x2="16.5" y2="16.5" />
          </svg>
          <input v-model="keyword" placeholder="搜索抄送标题" @keyup.enter="applySearch" />
          <button v-if="keyword" class="fl-kw-x" @click="clearKeyword">✕</button>
        </div>
        <button class="fl-btn icon-only" title="刷新" @click="refresh">
          <svg viewBox="0 0 24 24" width="14" height="14" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" :class="{ 'fl-spin': loading }">
            <path d="M23 4v6h-6" /><path d="M1 20v-6h6" />
            <path d="M3.5 9a9 9 0 0 1 14.9-3.4L23 10" /><path d="M1 14l4.6 4.4A9 9 0 0 0 20.5 15" />
          </svg>
        </button>
      </div>
    </header>

    <div class="fl-list">
      <div v-if="loading && !list.length" class="fl-empty"><div class="fl-loader"></div><span>加载中…</span></div>
      <div v-else-if="!list.length" class="fl-empty">
        <svg viewBox="0 0 24 24" width="46" height="46" fill="none" stroke="#c9cfd8" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round">
          <path d="M4 5h16v14H4zM4 6l8 6 8-6" />
        </svg>
        <div class="e-title">{{ readFlag === '0' ? '暂无未读抄送' : '暂无抄送记录' }}</div>
        <div class="e-hint">与网页端「待阅」同一数据源，阅读后两端同步</div>
      </div>

      <article v-for="r in list" :key="r.ccId" class="fl-item" @click="openCc(r)">
        <span class="fl-strip" :style="{ background: r.readFlag === '1' ? '#98a2b3' : '#f79009' }"></span>
        <div class="fl-body">
          <div class="fl-title">
            <span class="fl-txt">{{ r.title || r.processName || '未命名流程' }}</span>
            <span class="fl-tag" :class="r.readFlag === '1' ? 'is-gray' : 'is-amber'">{{ r.readFlag === '1' ? '已读' : '待阅' }}</span>
          </div>
          <div class="fl-meta">
            <span v-if="r.processName">{{ r.processName }}</span>
            <span v-if="r.taskName">· {{ r.taskName }}</span>
            <span v-if="r.senderName">· {{ r.senderName }} 抄送</span>
            <span v-if="r.createTime">· {{ r.createTime }}</span>
          </div>
        </div>
        <div class="fl-acts">
          <button v-if="r.readFlag !== '1'" class="fl-act" @click.stop="markRead(r)">标为已读</button>
          <button class="fl-act primary" @click.stop="openCc(r)">查看</button>
        </div>
      </article>
    </div>

    <footer class="fl-pager" v-show="total > 0">
      <span>共 {{ total }} 条</span>
      <select class="fl-size" v-model.number="pageSize" @change="onSizeChange">
        <option :value="10">10 条/页</option>
        <option :value="20">20 条/页</option>
        <option :value="50">50 条/页</option>
      </select>
      <div class="fl-pbtns">
        <button class="fl-pbtn" :disabled="pageNum <= 1" @click="goPage(pageNum - 1)">上一页</button>
        <button v-for="p in pageList" :key="p" class="fl-pbtn" :class="{ on: p === pageNum }" @click="goPage(p)">{{ p }}</button>
        <button class="fl-pbtn" :disabled="pageNum >= pageCount" @click="goPage(pageNum + 1)">下一页</button>
      </div>
    </footer>
  </div>
</template>

<script setup>
import { ref, computed, onMounted, onBeforeUnmount, watch } from 'vue'
import { fetchCcList, markCcRead } from '@/api'
import { useAuthStore } from '@/stores/auth'
import { syncSsoCookie } from '@/utils/sso'

const props = defineProps({
  active: { type: Boolean, default: true },
  /** 未读抄送数（由流程中心统一统计） */
  count: { type: Number, default: 0 }
})
const emit = defineEmits(['open', 'changed'])

const auth = useAuthStore()

const readFlag = ref('0')
const list = ref([])
const total = ref(0)
const loading = ref(false)
const keyword = ref('')
const pageNum = ref(1)
const pageSize = ref(10)

const pageCount = computed(() => Math.max(1, Math.ceil(total.value / pageSize.value)))
const pageList = computed(() => {
  const arr = []
  const cur = pageNum.value
  const max = pageCount.value
  let start = Math.max(1, cur - 2)
  let end = Math.min(max, start + 4)
  start = Math.max(1, end - 4)
  for (let i = start; i <= end; i++) arr.push(i)
  return arr
})

function buildParams() {
  const p = { pageNum: pageNum.value, pageSize: pageSize.value }
  if (readFlag.value) p.readFlag = readFlag.value
  const kw = keyword.value.trim()
  if (kw) p.title = kw
  return p
}

async function load() {
  loading.value = true
  try {
    const res = await fetchCcList(buildParams())
    list.value = res.rows || []
    total.value = res.total || 0
  } catch (e) {
    list.value = []
    total.value = 0
  } finally {
    loading.value = false
  }
}

function refresh() { load(); emit('changed') }

function switchFlag(f) {
  if (readFlag.value === f) return
  readFlag.value = f
  pageNum.value = 1
  list.value = []
  load()
}
function applySearch() { pageNum.value = 1; load() }
function clearKeyword() { keyword.value = ''; applySearch() }
function goPage(p) {
  if (p < 1 || p > pageCount.value) return
  pageNum.value = p
  load()
}
function onSizeChange() { pageNum.value = 1; load() }

async function markRead(r) {
  if (!r.ccId) return
  try {
    await markCcRead(r.ccId)
    refresh()
  } catch (e) { /* 忽略 */ }
}

/** 查看流程：未读先标记已读，再打开详情（与网页端一致） */
async function openCc(r) {
  syncSsoCookie(auth.token)
  if (r.ccId && r.readFlag !== '1') {
    try { await markCcRead(r.ccId) } catch (e) { /* 标记失败也允许查看 */ }
    refresh()
  }
  const q = new URLSearchParams()
  q.set('instanceId', r.instanceId || '')
  q.set('defName', r.processName || r.title || '')
  emit('open', {
    name: '流程详情',
    path: '/flow/detail/create?' + q.toString(),
    color: '#f79009',
    desc: r.processName || r.title || ''
  })
}

let timer = null
function startTimer() {
  stopTimer()
  timer = setInterval(() => { if (props.active && !document.hidden) load() }, 30000)
}
function stopTimer() { if (timer) { clearInterval(timer); timer = null } }
function onVisible() { if (props.active && !document.hidden) refresh() }

watch(() => props.active, (v) => { if (v) refresh() })

onMounted(() => {
  if (props.active) load()
  startTimer()
  window.addEventListener('focus', onVisible)
  document.addEventListener('visibilitychange', onVisible)
})
onBeforeUnmount(() => {
  stopTimer()
  window.removeEventListener('focus', onVisible)
  document.removeEventListener('visibilitychange', onVisible)
})
</script>
