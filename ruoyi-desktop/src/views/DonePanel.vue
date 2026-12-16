<template>
  <div class="fl-page">
    <!-- 工具栏：全部 / 未结束 / 已结束 + 搜索 + 筛选 + 刷新 -->
    <header class="fl-bar">
      <div class="fl-seg">
        <button :class="{ on: scope === 'all' }" @click="switchScope('all')">
          <span>全部</span><span class="fl-seg-n">{{ allCount || 0 }}</span>
        </button>
        <button :class="{ on: scope === 'running' }" @click="switchScope('running')">
          <span>未结束</span><span class="fl-seg-n">{{ runningCount || 0 }}</span>
        </button>
        <button :class="{ on: scope === 'finished' }" @click="switchScope('finished')">
          <span>已结束</span><span class="fl-seg-n">{{ finishedCount || 0 }}</span>
        </button>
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

    <!-- 筛选面板 -->
    <div class="fl-filter" v-show="showFilter">
      <label class="fl-fld">
        <span>创建人</span>
        <input v-model="filter.startUserName" placeholder="发起人姓名" @keyup.enter="applySearch" />
      </label>
      <label class="fl-fld">
        <span>办理环节</span>
        <input v-model="filter.taskName" placeholder="环节名称" @keyup.enter="applySearch" />
      </label>
      <label class="fl-fld">
        <span>办理时间</span>
        <span class="fl-range">
          <input type="date" v-model="filter.beginTime" />
          <i>—</i>
          <input type="date" v-model="filter.endTime" />
        </span>
      </label>
      <div class="fl-fbtns">
        <button class="fl-fbtn ghost" @click="resetFilter">重置</button>
        <button class="fl-fbtn primary" @click="applySearch">搜索</button>
      </div>
    </div>

    <!-- 列表 -->
    <div class="fl-list">
      <div v-if="loading && !list.length" class="fl-empty"><div class="fl-loader"></div><span>加载中…</span></div>
      <div v-else-if="!list.length" class="fl-empty">
        <svg viewBox="0 0 24 24" width="46" height="46" fill="none" stroke="#c9cfd8" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round">
          <path d="M9 11l3 3L22 4" /><path d="M21 12v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11" />
        </svg>
        <div class="e-title">{{ emptyTitle }}</div>
        <div class="e-hint">{{ keyword || filterCount ? '没有匹配的结果，试试调整筛选条件' : '与网页端同一数据源，办理完成后自动同步' }}</div>
      </div>

      <article v-for="r in list" :key="r.instanceId || r.taskId || r.title" class="fl-item" @click="openDetail(r)">
        <span class="fl-strip" :style="{ background: barColor(r) }"></span>
        <div class="fl-body">
          <div class="fl-title">
            <span class="fl-txt">{{ r.title || r.processDefinitionName || '未命名流程' }}</span>
            <span v-if="r.returned" class="fl-tag is-red">退回</span>
            <span v-if="r.urgency === '3' || r.urgency === 3" class="fl-tag is-red">特急</span>
            <span v-else-if="r.urgency === '2' || r.urgency === 2" class="fl-tag is-amber">紧急</span>
            <span class="fl-tag" :class="statusCls(r.status)">{{ statusLabel(r.status) }}</span>
          </div>
          <div class="fl-meta">
            <span v-if="r.taskName">{{ r.taskName }}</span>
            <span v-if="r.status === 'running' && r.currentTaskName">· 当前 {{ r.currentTaskName }}</span>
            <span v-if="r.startUserName">· {{ r.startUserName }} 发起</span>
            <span v-if="r.endTime">· {{ r.endTime }}</span>
            <span v-else-if="r.createTime">· {{ r.createTime }}</span>
          </div>
        </div>
        <div class="fl-acts">
          <button v-if="r.canRecall" class="fl-act" @click.stop="doRecall(r)">收回</button>
          <button class="fl-act primary" @click.stop="openDetail(r)">查看详情</button>
        </div>
      </article>
    </div>

    <!-- 分页 -->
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
import { fetchDoneList, recallTask } from '@/api'
import { useAuthStore } from '@/stores/auth'
import { syncSsoCookie } from '@/utils/sso'

const props = defineProps({
  active: { type: Boolean, default: true },
  allCount: { type: Number, default: 0 },
  runningCount: { type: Number, default: 0 },
  finishedCount: { type: Number, default: 0 }
})
const emit = defineEmits(['open', 'changed'])

const auth = useAuthStore()

const scope = ref('all')
const list = ref([])
const total = ref(0)
const loading = ref(false)
const keyword = ref('')
const showFilter = ref(false)
const pageNum = ref(1)
const pageSize = ref(10)
const filter = reactive({ startUserName: '', taskName: '', beginTime: '', endTime: '' })

const filterCount = computed(() => {
  let n = 0
  if (filter.startUserName) n++
  if (filter.taskName) n++
  if (filter.beginTime || filter.endTime) n++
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
const emptyTitle = computed(() => {
  const map = { all: '还没有已办事项', running: '暂未流转完的流程', finished: '没有已结束的流程' }
  return map[scope.value] || '暂无数据'
})

const STATUS_MAP = {
  running: { text: '办理中', cls: 'is-blue' },
  completed: { text: '已办结', cls: 'is-green' },
  canceled: { text: '已撤销', cls: 'is-gray' }
}
function statusLabel(v) { return (STATUS_MAP[v] || { text: '—' }).text }
function statusCls(v) { return (STATUS_MAP[v] || { cls: 'is-gray' }).cls }

function barColor(r) {
  if (r.returned) return '#f04438'
  if (r.status === 'running') return '#1677ff'
  if (r.status === 'canceled') return '#98a2b3'
  return '#12b76a'
}

function buildParams() {
  const p = { pageNum: pageNum.value, pageSize: pageSize.value, statusScope: scope.value }
  const kw = keyword.value.trim()
  if (kw) p.title = kw
  if (filter.startUserName.trim()) p.startUserName = filter.startUserName.trim()
  if (filter.taskName.trim()) p.taskName = filter.taskName.trim()
  if (filter.beginTime) p['params[beginTime]'] = filter.beginTime
  if (filter.endTime) p['params[endTime]'] = filter.endTime
  return p
}

async function load() {
  loading.value = true
  try {
    const res = await fetchDoneList(buildParams())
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

function switchScope(key) {
  if (scope.value === key) return
  scope.value = key
  pageNum.value = 1
  list.value = []
  load()
}
function applySearch() { pageNum.value = 1; load() }
function clearKeyword() { keyword.value = ''; applySearch() }
function resetFilter() {
  filter.startUserName = ''
  filter.taskName = ''
  filter.beginTime = ''
  filter.endTime = ''
  keyword.value = ''
  applySearch()
}
function goPage(p) {
  if (p < 1 || p > pageCount.value) return
  pageNum.value = p
  load()
}
function onSizeChange() { pageNum.value = 1; load() }

/** 流程详情独立页（与网页端 handleView 参数一致） */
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

/** 收回：下一节点办理前把流程收回本节点重新办理 */
async function doRecall(r) {
  if (!r.instanceId) return
  if (!window.confirm(`确认收回流程「${r.title || r.processDefinitionName || ''}」？收回后流程回到「${r.taskName || '上一环节'}」，由您重新办理。`)) return
  try {
    const res = await recallTask(r.instanceId)
    window.alert((res && res.msg) || '已收回')
    refresh()
  } catch (e) {
    window.alert(e.message || '收回失败')
  }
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
