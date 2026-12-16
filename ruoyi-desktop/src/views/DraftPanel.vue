<template>
  <div class="fl-page">
    <header class="fl-bar">
      <div class="fl-seg">
        <button class="on"><span>草稿箱</span></button>
      </div>

      <div class="fl-tools">
        <div class="fl-kw">
          <svg viewBox="0 0 24 24" width="13" height="13" fill="none" stroke="currentColor" stroke-width="2">
            <circle cx="11" cy="11" r="7" /><line x1="21" y1="21" x2="16.5" y2="16.5" />
          </svg>
          <input v-model="keyword" placeholder="搜索草稿标题" @keyup.enter="applySearch" />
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
          <path d="M6 3h9l4 4v14H6zM14 3v5h4" />
        </svg>
        <div class="e-title">暂无草稿</div>
        <div class="e-hint">与网页端「草稿」同一数据源，续填后两端同步</div>
      </div>

      <article v-for="r in list" :key="r.draftId" class="fl-item" @click="continueDraft(r)">
        <span class="fl-strip" style="background:#98a2b3"></span>
        <div class="fl-body">
          <div class="fl-title">
            <span class="fl-txt">{{ r.title || r.processName || '未命名草稿' }}</span>
            <span class="fl-tag is-gray">草稿</span>
          </div>
          <div class="fl-meta">
            <span v-if="r.processName">{{ r.processName }}</span>
            <span v-if="r.updateTime || r.createTime">· {{ r.updateTime || r.createTime }}</span>
          </div>
        </div>
        <div class="fl-acts">
          <button class="fl-act danger" @click.stop="removeDraft(r)">删除</button>
          <button class="fl-act primary" @click.stop="continueDraft(r)">继续填写</button>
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
import { fetchDraftList, deleteDraft } from '@/api'
import { useAuthStore } from '@/stores/auth'
import { syncSsoCookie } from '@/utils/sso'

const props = defineProps({
  active: { type: Boolean, default: true }
})
const emit = defineEmits(['open', 'changed'])

const auth = useAuthStore()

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
  const kw = keyword.value.trim()
  if (kw) p.title = kw
  return p
}

async function load() {
  loading.value = true
  try {
    const res = await fetchDraftList(buildParams())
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

function applySearch() { pageNum.value = 1; load() }
function clearKeyword() { keyword.value = ''; applySearch() }
function goPage(p) {
  if (p < 1 || p > pageCount.value) return
  pageNum.value = p
  load()
}
function onSizeChange() { pageNum.value = 1; load() }

/** 草稿续填：回到发起页并回填草稿内容 */
function continueDraft(r) {
  syncSsoCookie(auth.token)
  const q = new URLSearchParams()
  q.set('key', r.processKey || '')
  q.set('draftId', r.draftId || '')
  emit('open', {
    name: '发起流程',
    path: '/flow/launch/create?' + q.toString(),
    color: '#7a5af8',
    desc: r.processName || r.title || '继续填写草稿'
  })
}

async function removeDraft(r) {
  if (!r.draftId) return
  if (!window.confirm(`确认删除草稿「${r.title || r.processName || ''}」？`)) return
  try {
    await deleteDraft(r.draftId)
    refresh()
  } catch (e) {
    window.alert(e.message || '删除失败')
  }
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
