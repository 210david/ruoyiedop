<template>
  <div class="module-center">
    <!-- 顶部工具栏 -->
    <div class="mc-toolbar">
      <div class="mc-toolbar-left">
        <div class="mc-search">
          <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="11" cy="11" r="8"/><line x1="21" y1="21" x2="16.65" y2="16.65"/></svg>
          <input v-model="keyword" placeholder="搜索模块名称 / 代码..." />
          <button v-if="keyword" class="mc-search-clear" @click="keyword=''">✕</button>
        </div>
        <div class="mc-select">
          <select v-model="statusFilter">
            <option value="all">全部状态</option>
            <option value="on">运行中</option>
            <option value="off">已停用</option>
          </select>
          <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="6 9 12 15 18 9"/></svg>
        </div>
      </div>
      <div class="mc-toolbar-right">
        <button class="mc-btn-restore" @click="restoreAll" :disabled="offApps.length === 0">
          <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 12a9 9 0 1 0 9-9 9.75 9.75 0 0 0-6.74 2.74L3 8"/><path d="M3 3v5h5"/></svg>
          一键恢复全部
        </button>
      </div>
    </div>

    <!-- 提示条 -->
    <div class="mc-alert" v-if="keyword || statusFilter !== 'all'">
      <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="12" y1="16" x2="12" y2="12"/><line x1="12" y1="8" x2="12.01" y2="8"/></svg>
      切换筛选会影响卡片列表 · 共 {{ filteredApps.length }} / {{ apps.length }} 个模块
    </div>

    <!-- 模块卡片网格 -->
    <div class="mc-grid">
      <div
        v-for="app in filteredApps" :key="app.key"
        :class="['mc-card', app._permitted ? 'on' : 'off']"
      >
        <!-- 顶部: 图标 + 名称 + 开关 -->
        <div class="mc-card-head">
          <div class="mc-icon-circle" :style="{ background: app.color + '18' }">
            <span class="mc-icon-emoji">{{ app.emoji }}</span>
          </div>
          <div class="mc-head-info">
            <div class="mc-head-row">
              <span class="mc-name">{{ app.name }}</span>
              <span v-if="isCore(app)" class="mc-chip core">核心</span>
              <span v-else class="mc-chip">扩展</span>
            </div>
            <div class="mc-head-row2">
              <span class="mc-code">{{ app.menuKey || app.key }}</span>
            </div>
          </div>
          <!-- 右上角开关 (toggle) -->
          <div
            :class="['mc-switch', app._permitted ? 'on' : 'off']"
            @click.stop="togglePermit(app)"
            title="点击切换权限可见性"
          >
            <div class="mc-switch-thumb"></div>
          </div>
        </div>

        <!-- 分割线 -->
        <div class="mc-divider"></div>

        <!-- 底部: 角色/任务 + 状态 -->
        <div class="mc-card-foot">
          <div class="mc-foot-stats">
            <span>{{ app._permitted ? randomRoles(app) : 0 }} 角色</span>
            <span class="mc-dot">·</span>
            <span>{{ 0 }} 任务</span>
          </div>
          <div :class="['mc-status', app._permitted ? 'on' : 'off']">
            <span class="mc-dot-indicator"></span>
            {{ app._permitted ? '运行中' : '已停用' }}
          </div>
        </div>
      </div>
    </div>

    <!-- 空态 -->
    <div v-if="filteredApps.length === 0" class="mc-empty">
      <div class="mc-empty-icon">📭</div>
      <div>没有找到匹配的模块</div>
      <div class="mc-empty-tip">试试清空搜索或改筛选条件</div>
    </div>
  </div>
</template>

<script setup>
import { ref, computed, onMounted } from 'vue'
import request from '@/utils/request'
import { ALL_APPS } from '@/constants/modules'
import { overrides, resolvePermitted, loadFromStorage, setCurrentUser } from '@/utils/moduleToggles'

const keyword = ref('')
const statusFilter = ref('all')

/**
 * 权限集合 — 从 /getRouters 拿后端权限
 * 本地 toggle 覆盖存在共享的 overrides (moduleToggles.js), 
 * Workbench.vue 也读同一个对象, 改了自动同步.
 */
const permittedMenuKeys = ref(new Set())

/** 是否核心模块 (前 6 个算核心) */
function isCore(app) {
  const coreKeys = ['flow', 'system', 'wms', 'hr', 'mk', 'oa']
  return coreKeys.includes(app.menuKey)
}

/** 模拟角色数 (让卡片不那么空 — 真实应从 /system/role 接口取) */
function randomRoles(app) {
  const h = (app.key.charCodeAt(0) + app.key.length * 7 + app.menuKey?.length * 13) % 6
  return 2 + h
}

/** 给 ALL_APPS 标记权限状态 (通过共享 resolvePermitted) */
const apps = computed(() => {
  return ALL_APPS.map(a => ({
    ...a,
    _permitted: resolvePermitted(a.menuKey, permittedMenuKeys.value.has(a.menuKey))
  }))
})

/** 当前"已停用"列表 (一键恢复用) */
const offApps = computed(() => apps.value.filter(a => !a._permitted))

/** 当前过滤后的列表 */
const filteredApps = computed(() => {
  let list = apps.value
  if (statusFilter.value === 'on') list = list.filter(a => a._permitted)
  if (statusFilter.value === 'off') list = list.filter(a => !a._permitted)
  if (keyword.value.trim()) {
    const kw = keyword.value.trim().toLowerCase()
    list = list.filter(a =>
      a.name.toLowerCase().includes(kw) ||
      (a.menuKey || '').toLowerCase().includes(kw) ||
      (a.key || '').toLowerCase().includes(kw)
    )
  }
  return list
})

/** toggle 开关 — 改共享 overrides, watch 自动写 localStorage, Workbench 自动响应 */
function togglePermit(app) {
  const key = app.menuKey
  // 切换: 如果 toggle 过就翻转; 没 toggle 过就从当前状态翻转
  if (overrides[key] !== undefined) {
    overrides[key] = !overrides[key]
  } else {
    overrides[key] = !app._permitted
  }
}

/** 一键恢复 (清掉所有本地覆盖, 回到后端权限) */
function restoreAll() {
  Object.keys(overrides).forEach(k => delete overrides[k])
}

/** 加载权限 */
async function loadPermission() {
  // 先读 auth store 用户名 → 设置到共享模块 → 从 localStorage 读回 overrides
  try {
    const { useAuthStore } = await import('@/stores/auth')
    const auth = useAuthStore()
    setCurrentUser(auth.username || '')
  } catch {}
  loadFromStorage()

  try {
    const r = await request.get('/getRouters')
    const paths = new Set()
    ;(r?.data || []).forEach(topRoute => {
      const topPath = (topRoute.path || '').replace(/^\/+/, '').trim().toLowerCase()
      if (topPath && topPath !== '/') paths.add(topPath)
    })
    permittedMenuKeys.value = paths
  } catch {
    permittedMenuKeys.value = new Set(ALL_APPS.map(a => a.menuKey))
  }
}

onMounted(() => loadPermission())
</script>

<style scoped>
/* ========== 整体 ========== */
.module-center {
  padding: 20px 24px;
  height: 100%;
  overflow-y: auto;
  background: #f5f6fa;
  font-family: -apple-system, BlinkMacSystemFont, "PingFang SC", "Microsoft YaHei", sans-serif;
}

/* ========== 工具栏 ========== */
.mc-toolbar {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 14px;
  flex-wrap: wrap;
  gap: 12px;
}
.mc-toolbar-left {
  display: flex; gap: 10px; align-items: center;
}

/* 搜索框 */
.mc-search {
  display: flex; align-items: center; gap: 8px;
  background: #fff;
  border: 1px solid #e4e7ed;
  border-radius: 4px;
  padding: 0 12px;
  height: 32px;
  width: 240px;
  transition: border-color .2s;
}
.mc-search:focus-within { border-color: #409eff; }
.mc-search svg { color: #c0c4cc; flex-shrink: 0; }
.mc-search input {
  flex: 1; border: 0; outline: 0;
  font-size: 13px; color: #303133;
  background: transparent;
  height: 100%;
}
.mc-search input::placeholder { color: #c0c4cc; }
.mc-search-clear {
  border: 0; background: transparent; color: #c0c4cc;
  cursor: pointer; font-size: 11px; padding: 0 2px;
}
.mc-search-clear:hover { color: #f56c6c; }

/* 下拉 */
.mc-select {
  position: relative;
  background: #fff;
  border: 1px solid #e4e7ed;
  border-radius: 4px;
  height: 32px;
  display: flex; align-items: center;
  transition: border-color .2s;
}
.mc-select:focus-within { border-color: #409eff; }
.mc-select select {
  border: 0; outline: 0; background: transparent;
  height: 100%; font-size: 13px; color: #606266;
  padding: 0 24px 0 10px;
  appearance: none; cursor: pointer;
}
.mc-select svg {
  position: absolute; right: 8px; top: 50%;
  transform: translateY(-50%);
  color: #c0c4cc; pointer-events: none;
}

/* 一键恢复按钮 */
.mc-btn-restore {
  display: inline-flex; align-items: center; gap: 5px;
  height: 32px; padding: 0 14px;
  background: #fff;
  border: 1px solid #e4e7ed;
  border-radius: 4px;
  font-size: 13px; color: #606266;
  cursor: pointer;
  transition: all .2s;
}
.mc-btn-restore:hover:not(:disabled) {
  color: #409eff; border-color: #409eff;
}
.mc-btn-restore:disabled {
  color: #c0c4cc; cursor: not-allowed;
}

/* 提示条 */
.mc-alert {
  display: flex; align-items: center; gap: 6px;
  padding: 8px 14px;
  background: #f4f4f5;
  border-left: 3px solid #909399;
  border-radius: 3px;
  font-size: 12px; color: #909399;
  margin-bottom: 14px;
}

/* ========== 卡片网格 ========== */
.mc-grid {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(270px, 1fr));
  gap: 14px;
}

/* 卡片本体 */
.mc-card {
  background: #fff;
  border: 1px solid #e4e7ed;
  border-radius: 6px;
  padding: 16px 18px;
  cursor: default;
  transition: all .2s;
  display: flex; flex-direction: column; gap: 12px;
  /* 默认: 运行中 (on) */
  opacity: 1;
}
.mc-card:hover {
  box-shadow: 0 4px 12px rgba(0,0,0,.06);
}
/* 已停用卡片 */
.mc-card.off {
  opacity: .6;
  background: #fafafa;
}
.mc-card.off:hover {
  opacity: .85;
}

/* 卡片顶部 */
.mc-card-head {
  display: flex; align-items: flex-start; gap: 12px;
}
.mc-icon-circle {
  width: 40px; height: 40px; flex-shrink: 0;
  border-radius: 6px;
  display: flex; align-items: center; justify-content: center;
}
.mc-icon-emoji { font-size: 20px; }

.mc-head-info { flex: 1; min-width: 0; }
.mc-head-row {
  display: flex; align-items: center; gap: 6px;
}
.mc-name {
  font-size: 14px; font-weight: 600; color: #303133;
  white-space: nowrap; overflow: hidden; text-overflow: ellipsis;
}
.mc-chip {
  font-size: 10px; padding: 1px 6px; border-radius: 2px;
  background: #f4f4f5; color: #909399; font-weight: normal;
  line-height: 1.4;
}
.mc-chip.core {
  background: #ecf5ff; color: #409eff;
}
.mc-head-row2 { margin-top: 4px; }
.mc-code {
  font-size: 11px; color: #c0c4cc;
  font-family: "SF Mono", Consolas, monospace;
  text-transform: lowercase;
}

/* 开关 toggle */
.mc-switch {
  width: 40px; height: 20px;
  border-radius: 20px;
  background: #dcdfe6;
  position: relative;
  flex-shrink: 0;
  transition: background-color .25s;
  cursor: pointer;
}
.mc-switch.on {
  background: #67c23a;
}
.mc-switch.off {
  background: #dcdfe6;
}
.mc-switch-thumb {
  width: 16px; height: 16px;
  background: #fff;
  border-radius: 50%;
  position: absolute; top: 2px; left: 2px;
  box-shadow: 0 1px 3px rgba(0,0,0,.2);
  transition: transform .25s;
}
.mc-switch.on .mc-switch-thumb {
  transform: translateX(20px);
}
.mc-switch.off .mc-switch-thumb {
  transform: translateX(0);
}

/* 分割线 */
.mc-divider {
  height: 1px;
  background: #f0f0f0;
}

/* 卡片底部 */
.mc-card-foot {
  display: flex; justify-content: space-between; align-items: center;
  font-size: 12px;
}
.mc-foot-stats {
  color: #909399;
  display: flex; gap: 4px; align-items: center;
}
.mc-dot { opacity: .5; }

.mc-status {
  display: inline-flex; align-items: center; gap: 4px;
  font-size: 12px;
}
.mc-status.on { color: #67c23a; }
.mc-status.off { color: #c0c4cc; }
.mc-dot-indicator {
  width: 6px; height: 6px; border-radius: 50%;
  background: currentColor;
}

/* ========== 空态 ========== */
.mc-empty {
  text-align: center;
  padding: 80px 20px;
  color: #909399;
}
.mc-empty-icon { font-size: 56px; margin-bottom: 12px; }
.mc-empty-tip { font-size: 12px; margin-top: 6px; opacity: .8; }

/* 响应式 */
@media (max-width: 760px) {
  .mc-toolbar { flex-direction: column; align-items: stretch; }
  .mc-search { width: 100%; }
  .mc-grid { grid-template-columns: 1fr; }
}
</style>
