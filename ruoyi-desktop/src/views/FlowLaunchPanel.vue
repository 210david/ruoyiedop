<!--
  FlowLaunchPanel — 工作台「发起流程」Tab
  
  数据源: GET /flowable/definition/list (返回已部署最新版本流程定义)
  点击某流程 → emit('launch', { name, path, color, desc }) → Home.vue 嵌 iframe 到 ruoyi-ui launch 独立页
  
  ruoyi-ui launch 页: /flow/launch/create?key={modelKey}&name={modelName}
  Home.vue 自动追加 ssoToken + embedded=1 参数
-->
<template>
  <div class="flow-launch">
    <!-- 顶部横幅 -->
    <header class="fl-header">
      <div class="fl-hero">
        <div class="fl-hero-icon">
          <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 2v4"/><path d="M12 18v4"/><path d="M4.93 4.93l2.83 2.83"/><path d="M16.24 16.24l2.83 2.83"/><path d="M2 12h4"/><path d="M18 12h4"/><path d="M4.93 19.07l2.83-2.83"/><path d="M16.24 7.76l2.83-2.83"/><circle cx="12" cy="12" r="4"/></svg>
        </div>
        <div class="fl-hero-text">
          <div class="fl-title">发起流程</div>
          <div class="fl-sub">选择一个流程快速发起申请</div>
        </div>
      </div>
      <div class="fl-search">
        <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="11" cy="11" r="8"/><line x1="21" y1="21" x2="16.65" y2="16.65"/></svg>
        <input v-model="keyword" placeholder="搜索流程名称..." />
      </div>
    </header>

    <!-- 加载态 -->
    <div v-if="loading" class="fl-loading">
      <div class="loader"></div>
      <div>加载可发起流程...</div>
    </div>

    <!-- 空态 -->
    <div v-else-if="filteredDefs.length === 0" class="fl-empty">
      <svg width="48" height="48" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="16" rx="2"/><path d="M3 9h18"/><circle cx="8" cy="15" r="1"/><path d="M10 15h8"/></svg>
      <div>{{ keyword ? '没有匹配的流程' : '暂无可发起流程' }}</div>
    </div>

    <!-- 流程卡片宫格 -->
    <div v-else class="fl-grid">
      <div
        v-for="d in filteredDefs"
        :key="d.modelKey + '-' + d.version"
        class="fl-card"
        @click="handleLaunch(d)"
      >
        <div class="fl-card-icon" :style="{ background: pickColor(d.modelKey) }">
          <span>{{ emojiFor(d.modelKey) }}</span>
        </div>
        <div class="fl-card-info">
          <div class="fl-card-name">{{ d.modelName || d.modelKey }}</div>
          <div class="fl-card-meta">
            <span>v{{ d.version }}</span>
            <span v-if="d.category" class="fl-card-cat">{{ d.category }}</span>
          </div>
        </div>
        <div class="fl-card-arrow">
          <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 18l6-6-6-6"/></svg>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, computed, onMounted } from 'vue'
import request from '@/utils/request'

const emit = defineEmits(['launch'])

const loading = ref(true)
const keyword = ref('')
const defs = ref([]) // FlowModel 列表

const filteredDefs = computed(() => {
  if (!keyword.value) return defs.value
  const kw = keyword.value.toLowerCase()
  return defs.value.filter(d =>
    (d.modelName || '').toLowerCase().includes(kw) ||
    (d.modelKey || '').toLowerCase().includes(kw)
  )
})

onMounted(() => { loadDefs() })

/** 加载已部署的最新版本流程定义 */
function loadDefs() {
  loading.value = true
  request({ url: '/flowable/definition/list', method: 'get', params: { pageNum: 1, pageSize: 200 } })
    .then(res => {
      // TableDataInfo: { code: 200, rows: [...], total: N }
      defs.value = res.rows || []
    })
    .catch(() => {
      defs.value = []
    })
    .finally(() => {
      loading.value = false
    })
}

/** 点某流程 → emit 给 Home.vue 嵌 iframe 到 ruoyi-ui launch 独立页 */
function handleLaunch(d) {
  const key = d.modelKey
  const name = d.modelName || key
  // ruoyi-ui 独立页 URL (Home.vue 会自动追加 ssoToken + embedded=1)
  const launchPath = `/flow/launch/create?key=${encodeURIComponent(key)}&name=${encodeURIComponent(name)}&version=${d.version || ''}`
  emit('launch', {
    name: name,
    path: launchPath,
    color: pickColor(key),
    desc: `v${d.version || 1} · 点击发起申请`
  })
}

/** 给流程按 key 分配固定颜色（视觉区分） */
function pickColor(key) {
  const palette = [
    '#ef4444', '#f97316', '#f59e0b', '#10b981',
    '#06b6d4', '#0ea5e9', '#3b82f6', '#6366f1',
    '#8b5cf6', '#a855f7', '#ec4899', '#14b8a6'
  ]
  let h = 0
  for (let i = 0; i < (key || '').length; i++) h = (h * 31 + (key.charCodeAt(i) || 0)) >>> 0
  return palette[h % palette.length]
}

/** 给流程按 key 分配 emoji（视觉区分） */
function emojiFor(key) {
  const map = {
    leave: '📋', overtime: '⏰', expense: '💰',
    purchase: '🛒', contract: '📝', invoice: '🧾',
    quality: '✅', safety: '🛡️', repair: '🔧',
    production: '🏭', dispatch: '📦', material: '📦',
    personnel: '👥', hr: '👥', travel: '✈️',
    seal: '🔒', vehicle: '🚗', storage: '📦',
    approval: '✅', reimbursement: '💳', payment: '💳',
    change: '🔄', emergency: '🚨', inspect: '🔍',
    training: '📚', exam: '📝', drill: '🎯',
  }
  const k = (key || '').toLowerCase()
  for (const [mk, emoji] of Object.entries(map)) {
    if (k.includes(mk)) return emoji
  }
  return '📝'
}
</script>

<style scoped>
.flow-launch {
  height: 100%;
  padding: 20px 24px;
  overflow: auto;
  background: #f6f7fb;
}

/* 顶部横幅 */
.fl-header {
  background: linear-gradient(135deg, #1e3a8a 0%, #3b82f6 100%);
  border-radius: 14px;
  padding: 22px 26px;
  margin-bottom: 20px;
  display: flex;
  justify-content: space-between;
  align-items: center;
  box-shadow: 0 4px 16px rgba(59,130,246,.18);
}
.fl-hero { display: flex; align-items: center; gap: 16px; color: #fff; }
.fl-hero-icon {
  width: 44px; height: 44px; border-radius: 12px;
  background: rgba(255,255,255,.18);
  display: flex; align-items: center; justify-content: center;
}
.fl-title { font-size: 20px; font-weight: 700; letter-spacing: .5px; }
.fl-sub { font-size: 13px; opacity: .85; margin-top: 3px; }
.fl-search {
  display: flex; align-items: center; gap: 8px;
  background: rgba(255,255,255,.18);
  border-radius: 22px; padding: 7px 14px; min-width: 240px;
  color: #fff;
}
.fl-search input {
  background: transparent; border: 0; outline: none;
  color: #fff; font-size: 13px; width: 100%;
}
.fl-search input::placeholder { color: rgba(255,255,255,.7); }

/* 加载 */
.fl-loading, .fl-empty {
  display: flex; flex-direction: column; align-items: center; justify-content: center;
  gap: 14px; color: #9ca3af; font-size: 13px;
  padding: 60px 0;
}
.fl-loading .loader {
  width: 30px; height: 30px; border-radius: 50%;
  border: 3px solid #e5e7eb; border-top-color: #3b82f6;
  animation: spin 1s linear infinite;
}
@keyframes spin { to { transform: rotate(360deg) } }
.fl-empty svg { color: #d1d5db; }

/* 流程卡片 */
.fl-grid {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(280px, 1fr));
  gap: 14px;
}
.fl-card {
  display: flex; align-items: center; gap: 14px;
  background: #fff; border-radius: 12px;
  padding: 16px 18px;
  cursor: pointer;
  border: 1px solid #eef0f5;
  transition: all .2s;
}
.fl-card:hover {
  border-color: #3b82f6;
  box-shadow: 0 4px 14px rgba(59,130,246,.12);
  transform: translateY(-2px);
}
.fl-card-icon {
  width: 42px; height: 42px; border-radius: 10px;
  display: flex; align-items: center; justify-content: center;
  font-size: 20px; color: #fff; flex-shrink: 0;
}
.fl-card-info { flex: 1; min-width: 0; }
.fl-card-name {
  font-size: 14px; font-weight: 600; color: #1f2937;
  white-space: nowrap; overflow: hidden; text-overflow: ellipsis;
}
.fl-card-meta {
  margin-top: 4px; display: flex; gap: 8px; align-items: center;
  font-size: 12px; color: #9ca3af;
}
.fl-card-cat {
  background: #f3f4f6; padding: 1px 8px; border-radius: 10px;
}
.fl-card-arrow {
  color: #cbd5e1; transition: color .2s, transform .2s;
}
.fl-card:hover .fl-card-arrow {
  color: #3b82f6; transform: translateX(3px);
}
</style>
