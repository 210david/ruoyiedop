<template>
  <div class="fl-page">
    <header class="fl-bar">
      <div class="fl-seg">
        <button :class="{ on: status === '' }" @click="switchStatus('')"><span>全部</span></button>
        <button :class="{ on: status === 'running' }" @click="switchStatus('running')"><span>进行中</span></button>
        <button :class="{ on: status === 'completed' }" @click="switchStatus('completed')"><span>已完成</span></button>
        <button :class="{ on: status === 'canceled' }" @click="switchStatus('canceled')"><span>已撤销</span></button>
      </div>

      <div class="fl-tools">
        <div class="fl-kw">
          <svg viewBox="0 0 24 24" width="13" height="13" fill="none" stroke="currentColor" stroke-width="2">
            <circle cx="11" cy="11" r="7" /><line x1="21" y1="21" x2="16.5" y2="16.5" />
          </svg>
          <input v-model="keyword" placeholder="搜索流程标题" @keyup.enter="applySearch" />
          <button v-if="keyword" class="fl-kw-x" @click="clearKeyword">✕</button>
        </div>
        <button class="fl-btn" :class="{ on: showFilter }" @click="showFilter = !showFilter">
          <svg viewBox="0 0 24 24" width="13" height="13" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round">
            <line x1="4" y1="6" x2="20" y2="6" /><line x1="7" y1="12" x2="17" y2="12" /><line x1="10" y1="18" x2="14" y2="18" />
          </svg>
          筛选<span v-if="filterCount" class="fl-btn-dot">{{ filterCount }}</span>
        </button>
        <button class="fl-btn icon-only" title="刷新" @click="refresh">
          <svg viewBox="0 0 24 24" width="14" height="14" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" :class="{ 'fl-spin': loading }">
            <path d="M23 4v6h-6" /><path d="M1 20v-6h6" />
            <path d="M3.5 9a9 9 0 0 1 14.9-3.4L23 10" /><path d="M1 14l4.6 4.4A9 9 0 0 0 20.5 15" />
          </svg>
        </button>
      </div>
    </header>

    <div class="fl-filter" v-show="showFilter">
      <label class="fl-fld">
        <span>所属流程</span>
        <input v-model="filter.processDefinitionName" placeholder="流程名称" @keyup.enter="applySearch" />
      </label>
      <label class="fl-fld">
        <span>当前节点</span>
        <input v-model="filter.currentActivityName" placeholder="节点名称" @keyup.enter="applySearch" />
      </label>
      <div class="fl-fbtns">
        <button class="fl-fbtn ghost" @click="resetFilter">重置</button>
        <button class="fl-fbtn primary" @click="applySearch">搜索</button>
      </div>
    </div>

    <div class="fl-list">
      <div v-if="loading && !list.length" class="fl-empty"><div class="fl-loader"></div><span>加载中…</span></div>
      <div v-else-if="!list.length" class="fl-empty">
        <svg viewBox="0 0 24 24" width="46" height="46" fill="none" stroke="#c9cfd8" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round">
          <path d="M22 2 11 13M22 2l-7 20-4-9-9-4z" />
        </svg>
        <div class="e-title">还没有发起过流程</div>
        <div class="e-hint">与网页端「我的请求」同一数据源</div>
      </div>

      <article v-for="r in list" :key="r.instanceId" class="fl-item" @click="openDetail(r)">
        <span class="fl-strip" :style="{ background: barColor(r) }"></span>
        <div class="fl-body">
          <div class="fl-title">
            <span class="fl-txt">{{ r.title || r.processDefinitionName || '未命名流程' }}</span>
            <span class="fl-tag" :class="statusCls(r.status)">{{ statusLabel(r.status) }}</span>
            <span v-if="r.processNo" class="fl-tag is-gray">{{ r.processNo }}</span>
          </div>
          <div class="fl-meta">
            <span v-if="r.processDefinitionName">{{ r.processDefinitionName }}</span>
            <span v-if="r.currentActivityName">· {{ r.currentActivityName }}</span>
            <span v-else-if="r.status === 'completed'">· 流程结束</span>
            <span v-if="r.startTime">· {{ r.startTime }}</span>
          </div>
        </div>
        <div class="fl-acts">
          <button class="fl-act primary" @click.stop="openDetail(r)">查看详情</button>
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
import { ref, reactive, computed, onMounted, onBeforeUnmount, watch } from 'vue'
import { fetchMyProcessList } from '@/api'
import { useAuthStore } from '@/stores/auth'
import { syncSsoCookie } from '@/utils/sso'

const props = defineProps({
  active: { type: Boolean, default: true }
})
const emit = defineEmits(['open', 'changed'])

const auth = useAuthStore()

const status = ref('')
const list = ref([])
const total = ref(0)
const loading = ref(false)
const keyword = ref('')
const showFilter = ref(false)
const pageNum = ref(1)
const pageSize = ref(10)
const filter = reactive({ processDefinitionName: '', currentActivityName: '' })

const filterCount = computed(() => {
  let n = 0
  if (filter.processDefinitionName) n++
  if (filter.currentActivityName) n++
  return n
})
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

const STATUS_MAP = {
  running: { text: '进行中', cls: 'is-blue' },
  completed: { text: '已完成', cls: 'is-green' },
  canceled: { text: '已撤销', cls: 'is-gray' }
}
function statusLabel(v) { return (STATUS_MAP[v] || { text: '—' }).text }
function statusCls(v) { return (STATUS_MAP[v] || { cls: 'is-gray' }).cls }

function barColor(r) {
  if (r.status === 'running') return '#1677ff'
  if (r.status === 'canceled') return '#98a2b3'
  return '#12b76a'
}

function buildParams() {
  const p = { pageNum: pageNum.value, pageSize: pageSize.value }
  if (status.value) p.status = status.value
  const kw = keyword.value.trim()
  if (kw) p.title = kw
  if (filter.processDefinitionName.trim()) p.processDefinitionName = filter.processDefinitionName.trim()
  if (filter.currentActivityName.trim()) p.currentActivityName = filter.currentActivityName.trim()
  return p
}

async function load() {
  loading.value = true
  try {
    const res = await fetchMyProcessList(buildParams())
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

function switchStatus(s) {
  if (status.value === s) return
  status.value = s
  pageNum.value = 1
  list.value = []
  load()
}
function applySearch() { pageNum.value = 1; load() }
function clearKeyword() { keyword.value = ''; applySearch() }
function resetFilter() {
  filter.processDefinitionName = ''
  filter.currentActivityName = ''
  keyword.value = ''
  applySearch()
}
function goPage(p) {
  if (p < 1 || p > pageCount.value) return
  pageNum.value = p
  load()
}
function onSizeChange() { pageNum.value = 1; load() }

function openDetail(r) {
  syncSsoCookie(auth.token)
  const q = new URLSearchParams()
  q.set('instanceId', r.instanceId || '')
  q.set('defName', r.processDefinitionName || r.title || '')
  emit('open', {
    name: '流程详情',
    path: '/flow/detail/create?' + q.toString(),
    color: '#12b76a',
    desc: r.processDefinitionName || r.title || ''
  })
}

let timer = null
function startTimer() {
  stopTimer()
  timer = setInterval(() => { if (props.active && !document.hidden) load() }, 60000)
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
