<template>
  <div class="fc">
    <!-- ───────── 左侧：流程分组导航（钉钉「待办」式） ───────── -->
    <aside class="fc-side">
      <div class="fc-side-title">流程</div>

      <button v-for="g in GROUPS" :key="g.key"
        class="fc-nav" :class="{ on: group === g.key }" @click="switchGroup(g.key)">
        <span class="fc-ico" :style="{ color: group === g.key ? '#fff' : g.color }">
          <svg viewBox="0 0 24 24" width="15" height="15" fill="none" stroke="currentColor"
            stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round">
            <path :d="g.icon" />
          </svg>
        </span>
        <span class="fc-name">{{ g.label }}</span>
        <span v-if="counts[g.key]" class="fc-n" :class="{ hot: g.hot && counts[g.key] > 0 }">
          {{ counts[g.key] > 99 ? '99+' : counts[g.key] }}
        </span>
      </button>

      <div class="fc-side-foot">
        <button class="fc-refresh" @click="refreshAll" title="刷新全部数量">
          <svg viewBox="0 0 24 24" width="12" height="12" fill="none" stroke="currentColor" stroke-width="2"
            stroke-linecap="round" stroke-linejoin="round" :class="{ spin: loadingCounts }">
            <path d="M23 4v6h-6" /><path d="M1 20v-6h6" />
            <path d="M3.5 9a9 9 0 0 1 14.9-3.4L23 10" /><path d="M1 14l4.6 4.4A9 9 0 0 0 20.5 15" />
          </svg>
          刷新
        </button>
      </div>
    </aside>

    <!-- ───────── 右侧：对应分组列表 ───────── -->
    <section class="fc-main">
      <TodoPanel v-show="group === 'todo'"
        ref="todoRef"
        :active="active && group === 'todo'"
        :todo-count="counts.todo" :returned-count="counts.returned"
        @open="onOpen" @changed="loadCounts" />

      <DonePanel v-show="group === 'done'"
        :active="active && group === 'done'"
        :all-count="counts.done" :running-count="counts.doneRunning" :finished-count="counts.doneFinished"
        @open="onOpen" @changed="loadCounts" />

      <InstancePanel v-show="group === 'created'"
        :active="active && group === 'created'"
        @open="onOpen" @changed="loadCounts" />

      <CcPanel v-show="group === 'cc'"
        :active="active && group === 'cc'"
        :count="counts.cc"
        @open="onOpen" @changed="loadCounts" />

      <DraftPanel v-show="group === 'draft'"
        :active="active && group === 'draft'"
        @open="onOpen" @changed="loadCounts" />
    </section>
  </div>
</template>

<script setup>
import { ref, reactive, onMounted, onBeforeUnmount, watch } from 'vue'
import {
  fetchTodoCounts, fetchDoneCount, fetchMyProcessList, fetchCcUnreadCount, fetchDraftList
} from '@/api'
import { useMessageStore } from '@/stores/message'
import TodoPanel from './TodoPanel.vue'
import DonePanel from './DonePanel.vue'
import InstancePanel from './InstancePanel.vue'
import CcPanel from './CcPanel.vue'
import DraftPanel from './DraftPanel.vue'
import '@/assets/flow-list.css'

const props = defineProps({
  /** 当前是否停留在流程页（控制自动刷新） */
  active: { type: Boolean, default: true }
})
const emit = defineEmits(['open'])

const msgStore = useMessageStore()

/* 分组：与网页端流程模块口径一致（我发起的=myList，抄送我的=cc，草稿箱=draft） */
const GROUPS = [
  { key: 'todo', label: '待我处理', color: '#1677ff', hot: true, icon: 'M4 5h16v14H4zM8 3v4M16 3v4M8 12h5M8 16h8' },
  { key: 'done', label: '我已处理', color: '#12b76a', hot: false, icon: 'M9 11l3 3L22 4M21 12v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11' },
  { key: 'created', label: '我创建的', color: '#7a5af8', hot: false, icon: 'M22 2 11 13M22 2l-7 20-4-9-9-4z' },
  { key: 'cc', label: '抄送我的', color: '#f79009', hot: true, icon: 'M4 5h16v14H4zM4 6l8 6 8-6' },
  { key: 'draft', label: '草稿箱', color: '#98a2b3', hot: false, icon: 'M6 3h9l4 4v14H6zM14 3v5h4M9 13h7M9 17h5' }
]

const group = ref('todo')
const loadingCounts = ref(false)
const counts = reactive({ todo: 0, returned: 0, done: 0, doneRunning: 0, doneFinished: 0, created: 0, cc: 0, draft: 0 })

function onOpen(app) { emit('open', app) }
function switchGroup(key) { group.value = key }

/** 左侧导航数量：全部来自与网页端相同的统计接口 */
async function loadCounts() {
  loadingCounts.value = true
  try {
    const r = await fetchTodoCounts()
    const d = r.data || {}
    counts.todo = Number(d.all || 0)
    counts.returned = Number(d.returned || 0)
    msgStore.unreadTodo = counts.todo
  } catch (e) { /* 无权限时不影响其它分组 */ }

  fetchDoneCount().then(r => {
    const d = r.data || {}
    counts.done = Number(d.all || 0)
    counts.doneRunning = Number(d.running || 0)
    counts.doneFinished = Number(d.finished || 0)
  }).catch(() => {})

  fetchMyProcessList({ pageNum: 1, pageSize: 1 }).then(r => { counts.created = r.total || 0 }).catch(() => {})
  fetchCcUnreadCount().then(r => { counts.cc = Number(r.count || 0) }).catch(() => {})
  fetchDraftList({ pageNum: 1, pageSize: 1 }).then(r => { counts.draft = r.total || 0 }).catch(() => {})

  loadingCounts.value = false
}

function refreshAll() { loadCounts() }

let timer = null
function startTimer() {
  stopTimer()
  timer = setInterval(() => { if (props.active && !document.hidden) loadCounts() }, 60000)
}
function stopTimer() { if (timer) { clearInterval(timer); timer = null } }

/** 顶部通栏搜到待办 → 切到「待我处理」并按标题过滤，用户不用再找一遍 */
const todoRef = ref(null)
function onGlobalSearch(e) {
  const kw = String(e?.detail || '').trim()
  if (!kw) return
  group.value = 'todo'
  setTimeout(() => todoRef.value?.setKeyword?.(kw), 0)
}

watch(() => props.active, (v) => { if (v) loadCounts() })

onMounted(() => {
  loadCounts()
  startTimer()
  window.addEventListener('edop:flow-search', onGlobalSearch)
})
onBeforeUnmount(() => {
  stopTimer()
  window.removeEventListener('edop:flow-search', onGlobalSearch)
})
</script>

<style scoped>
.fc { display: flex; height: 100%; min-height: 0; background: #f5f6f8; }

/* ===== 左侧分组导航 ===== */
.fc-side {
  width: 168px; flex-shrink: 0;
  background: #fff; border-right: 1px solid #eaecf0;
  display: flex; flex-direction: column;
  padding: 12px 8px 8px;
  box-sizing: border-box;
}
.fc-side-title {
  font-size: 12px; color: #98a2b3; font-weight: 600; letter-spacing: .5px;
  padding: 0 8px 8px;
}
.fc-nav {
  display: flex; align-items: center; gap: 8px;
  padding: 9px 10px; margin-bottom: 2px;
  border: none; background: transparent; border-radius: 7px;
  font-size: 13px; color: #344054; cursor: pointer; text-align: left;
  transition: background-color .15s, color .15s;
}
.fc-nav:hover { background: #f5f7fa; }
.fc-nav.on { background: #1677ff; color: #fff; font-weight: 500; }
.fc-ico { width: 18px; height: 18px; display: flex; align-items: center; justify-content: center; flex-shrink: 0; }
.fc-name { flex: 1; min-width: 0; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.fc-n {
  font-size: 11px; line-height: 16px; padding: 0 5px; border-radius: 8px;
  background: #f2f4f7; color: #667085; min-width: 16px; text-align: center;
}
.fc-n.hot { background: #fee4e2; color: #f04438; }
.fc-nav.on .fc-n { background: rgba(255,255,255,.24); color: #fff; }
.fc-nav.on .fc-n.hot { background: #fff; color: #f04438; }

.fc-side-foot { margin-top: auto; padding-top: 8px; border-top: 1px solid #f2f4f7; }
.fc-refresh {
  display: inline-flex; align-items: center; gap: 5px; width: 100%;
  justify-content: center; padding: 6px 0; border: none; background: transparent;
  color: #98a2b3; font-size: 12px; cursor: pointer; border-radius: 6px;
}
.fc-refresh:hover { background: #f5f7fa; color: #1677ff; }
.spin { animation: fc-spin 1s linear infinite; }
@keyframes fc-spin { to { transform: rotate(360deg); } }

/* ===== 右侧内容 ===== */
.fc-main { flex: 1; min-width: 0; display: flex; flex-direction: column; overflow: hidden; }
</style>
