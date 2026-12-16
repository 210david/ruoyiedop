<template>
  <div class="workbench">
    <!-- 顶部欢迎横幅 -->
    <div class="welcome">
      <div class="welcome-left">
        <div class="greeting">{{ greeting }}，{{ auth.username || '同事' }} 👋</div>
        <div class="sub">
          <span>{{ today }}</span>
          <span class="dot-sep">·</span>
          <span>您有 <b>{{ stats.todoCount }}</b> 个待办，<b>{{ stats.msgCount }}</b> 条新消息</span>
        </div>
      </div>
      <div class="welcome-right">
        <div class="weather-chip">
          <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="12" cy="12" r="5"/><line x1="12" y1="1" x2="12" y2="3"/><line x1="12" y1="21" x2="12" y2="23"/><line x1="4.22" y1="4.22" x2="5.64" y2="5.64"/><line x1="18.36" y1="18.36" x2="19.78" y2="19.78"/><line x1="1" y1="12" x2="3" y2="12"/><line x1="21" y1="12" x2="23" y2="12"/><line x1="4.22" y1="19.78" x2="5.64" y2="18.36"/><line x1="18.36" y1="5.64" x2="19.78" y2="4.22"/></svg>
          晴 18°C · 上海
        </div>
      </div>
    </div>

    <!-- 数据卡片 -->
    <div class="stat-cards">
      <div class="stat-card c-blue">
        <div class="stat-icon">
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="16" rx="2"/><path d="M3 9h18"/><path d="M8 14h6"/></svg>
        </div>
        <div class="stat-info">
          <div class="stat-val">{{ stats.todoCount }}</div>
          <div class="stat-label">待办事项</div>
        </div>
        <div class="stat-trend up">+{{ stats.todayDone }} 今日已办</div>
      </div>
      <div class="stat-card c-green">
        <div class="stat-icon">
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 11l3 3L22 4"/><path d="M21 12v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11"/></svg>
        </div>
        <div class="stat-info">
          <div class="stat-val">{{ stats.doneCount }}</div>
          <div class="stat-label">本月已办</div>
        </div>
        <div class="stat-trend">流程处理效率 98%</div>
      </div>
      <div class="stat-card c-orange">
        <div class="stat-icon">
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="2" y1="12" x2="22" y2="12"/><path d="M12 2a15.3 15.3 0 0 1 4 10 15.3 15.3 0 0 1-4 10 15.3 15.3 0 0 1-4-10 15.3 15.3 0 0 1 4-10z"/></svg>
        </div>
        <div class="stat-info">
          <div class="stat-val">{{ stats.msgCount }}</div>
          <div class="stat-label">未读消息</div>
        </div>
        <div class="stat-trend">点击进入消息中心</div>
      </div>
      <div class="stat-card c-purple">
        <div class="stat-icon">
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"/></svg>
        </div>
        <div class="stat-info">
          <div class="stat-val">{{ stats.chatCount }}</div>
          <div class="stat-label">聊天会话</div>
        </div>
        <div class="stat-trend">3 个活跃会话</div>
      </div>
    </div>

    <!-- 主体: 业务模块宫格 (全宽) -->
    <div class="main-grid">
      <!-- 快捷入口宫格 -->
      <div class="apps-section">
        <div class="section-head">
          <h3>业务模块</h3>
          <span class="sub">点击跳转 ruoyi-ui 网页版</span>
        </div>
        <div class="apps-grid-wrap">
          <!-- 首帧占位: 等 getRouters 回来再渲染, 彻底消除空→满的抖动 -->
          <div v-if="!loaded" class="apps-grid-loading">
            <div v-for="i in 10" :key="i" class="skeleton-card">
              <div class="skeleton-icon"></div>
              <div class="skeleton-text"></div>
            </div>
          </div>
          <div v-else class="apps-grid">
            <div v-for="app in apps" :key="app.key" class="app-card" :style="{ '--c': app.color }" @click="openApp(app)">
              <div class="app-icon" :style="{ background: app.color }">
                <svg v-if="app.iconSvg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" v-html="app.iconSvg"></svg>
                <span v-else>{{ app.emoji }}</span>
              </div>
              <div class="app-name">{{ app.name }}</div>
            </div>
          </div>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, reactive, computed, onMounted } from 'vue'
import { useAuthStore } from '@/stores/auth'
import { useMessageStore } from '@/stores/message'
import request from '@/utils/request'
import { ALL_APPS, PREFERRED_PATHS } from '@/constants/modules'
import { resolvePermitted, loadFromStorage, setCurrentUser } from '@/utils/moduleToggles'

const emit = defineEmits(['goto', 'gotoApp'])
const auth = useAuthStore()
const msgStore = useMessageStore()

const webBase = 'http://localhost:8082'

/* ========== 统计数据 ========== */
const stats = reactive({
  todoCount: msgStore.unreadTodo || 0,
  doneCount: 0,
  msgCount: msgStore.unreadMessage || 0,
  chatCount: 0,
  todayDone: 0
})

/* ========== 业务模块快捷入口 ========== */
/**
 * 动态权限过滤:
 *   登录后调 /getRouters 拿当前用户顶级菜单 path 列表
 *   桌面端 apps 数组按此过滤,没权限的不显示
 *   保证桌面端和 ruoyi-ui 侧边栏菜单完全一致
 */
/** 首帧加载状态, 等 getRouters 回来再渲染宫格, 消除空→满抖动 */
const loaded = ref(false)

/** 用户有权的顶级菜单 path 集合(从 /getRouters 拿) */
const permittedMenuKeys = ref(new Set())
/** 过滤后的 apps — 同时看后端权限 + 本地 toggle 覆盖 (resolvePermitted 是共享的) */
const apps = computed(() => {
  if (permittedMenuKeys.value.size === 0) return []  // 还没加载权限, 骨架屏顶上
  return ALL_APPS.filter(a => resolvePermitted(a.menuKey, permittedMenuKeys.value.has(a.menuKey)))
})

/* ========== 最新待办(模拟数据,后续接 API) ========== */
const todoList = ref([
  { id:1, title:'费用报销审批',      type:'审批', assignee:'张三',   time:'2 分钟前' },
  { id:2, title:'采购订单-原料A001', type:'待签', assignee:'李总',   time:'15 分钟前' },
  { id:3, title:'车辆调度申请',      type:'调度', assignee:'王师傅', time:'1 小时前' },
])

/* ========== 公司动态(模拟) ========== */
const news = [
  { title:'系统将于今晚 22:00-23:00 进行维护升级', tag:'系统',   time:'10 分钟前' },
  { title:'2026 年度 Q1 销售目标已发布',           tag:'公告',   time:'2 小时前' },
  { title:'张三发起了"差旅费报销"流程',             tag:'动态',   time:'3 小时前' },
]

/* ========== 时间问候 ========== */
const greeting = computed(() => {
  const h = new Date().getHours()
  if (h < 6) return '凌晨好'
  if (h < 12) return '早上好'
  if (h < 14) return '中午好'
  if (h < 18) return '下午好'
  return '晚上好'
})
const today = computed(() => {
  const d = new Date()
  const wk = ['周日','周一','周二','周三','周四','周五','周六']
  return `${d.getMonth()+1}月${d.getDate()}日 ${wk[d.getDay()]}`
})

/* ========== 跳转 ruoyi-ui (带 ssoToken 单点登录 + 全屏独立窗口) ========== */
/**
 * ruoyi-ui 用 history 模式,路径格式就是普通 URL:
 *   ruoyi-ui 完整 URL = webBase + path + ? + ssoToken
 *   例: http://localhost:8082/wms/inbound?ssoToken=eyJ...
 */
function openApp(app) {
  // _dynamicPath 是 getRouters 动态算出来的 (按用户权限), 没有就用硬编码 path
  const effectivePath = app._dynamicPath || app.path
  emit('gotoApp', { ...app, path: effectivePath })
}
function openTask(t) {
  // 待办列表 → 流程中心, 也嵌 iframe
  emit('gotoApp', {
    key: 'flow-todo',
    name: '待办审批',
    path: '/flow/task/todoList',
    color: '#ef4444',
    desc: '流程待办/审批'
  })
}

/* ========== 加载真实数据 ========== */
async function loadRealData() {
  // 先同步共享 toggle 状态 (按当前用户隔离)
  setCurrentUser(auth.username || '')
  loadFromStorage()

  try {
    // ========== ① 权限过滤 + 动态落地页: /getRouters ==========
    try {
      const r = await request.get('/getRouters')
      const paths = new Set()
      // menuKey → 该顶级菜单下第一个有 component 的叶子路由 (跳过 ParentView)
      const menuFirstPath = {}
      ;(r?.data || []).forEach(topRoute => {
        // 清理顶级 path
        const topPath = (topRoute.path || '').replace(/^\/+/, '').trim().toLowerCase()
        if (!topPath || topPath === '/') return
        paths.add(topPath)
        // 递归找第一个有效叶子路由
        const first = findFirstLeaf(topPath, topRoute.children || [])
        if (first) menuFirstPath[topPath] = first
      })
      permittedMenuKeys.value = paths
      // 用动态找到的 path 覆盖 ALL_APPS 里的硬编码 path
      ALL_APPS.forEach(app => {
        const lookup = app.menuKey === 'flow' ? 'flow'
                    : app.menuKey === 'system' ? 'system'
                    : app.menuKey
        if (menuFirstPath[lookup]) {
          app._dynamicPath = menuFirstPath[lookup]
        }
      })
      // ========== 白名单: 每个模块固定跳到用户期望的核心页面 (数据源在 constants/modules.js) ==========
      ALL_APPS.forEach(app => {
        const lookup = app.menuKey === 'flow' ? 'flow'
                    : app.menuKey === 'system' ? 'system'
                    : app.menuKey
        if (PREFERRED_PATHS[lookup]) {
          // 白名单路径存在于 getRouters 里才用 (安全兜底)
          const prefPath = PREFERRED_PATHS[lookup]
          const topKey = prefPath.replace(/^\//, '').split('/')[0]
          if (paths.has(topKey)) {
            app._dynamicPath = prefPath
          }
        }
      })
      console.log('[Workbench] permitted:', [...paths])
      console.log('[Workbench] dynamic paths:', menuFirstPath)
    } catch (e) {
      permittedMenuKeys.value = new Set(ALL_APPS.map(a => a.menuKey))
    } finally {
      // 无论成功还是失败, 都放行渲染 —— 消除首帧空→满的抖动
      loaded.value = true
    }

    // ②-④ ... 后面不变
    const done = await request.get('/flowable/task/doneList', { params: { pageNum:1, pageSize:1 } }).catch(() => null)
    if (done?.total) stats.doneCount = done.total

    const ses = await request.get('/desktop/chat/sessions').catch(() => null)
    if (ses?.data) stats.chatCount = ses.data.length

    const todos = await request.get('/flowable/task/todoList', { params: { pageNum:1, pageSize:5 } }).catch(() => null)
    if (todos?.rows?.length) {
      todoList.value = todos.rows.map(r => ({
        id: r.id,
        title: r.currentTaskName + ' · ' + (r.processDefinitionName || ''),
        type: '流程',
        assignee: r.startUserName || '-',
        time: formatTime(r.createTime)
      }))
    }
  } catch {}
}

/** 递归找第一个有 component (非 ParentView) 的叶子路由, 返回完整路径如 /wms/inbound/order */
function findFirstLeaf(topPath, children) {
  for (const child of children) {
    const comp = child.component || ''
    const childPath = (child.path || '').replace(/^\/+/, '').trim()
    if (!childPath) continue
    if (comp && comp !== 'ParentView') {
      // 有真实 component → 这个就是叶子路由
      return '/' + topPath + '/' + childPath
    }
    if (child.children?.length) {
      const found = findFirstLeaf(topPath, child.children)
      if (found) return found
    }
  }
  return null
}
function formatTime(t) {
  if (!t) return ''
  const d = new Date(t)
  const diff = (Date.now() - d.getTime()) / 60000
  if (diff < 1) return '刚刚'
  if (diff < 60) return Math.floor(diff) + ' 分钟前'
  if (diff < 1440) return Math.floor(diff/60) + ' 小时前'
  return Math.floor(diff/1440) + ' 天前'
}

onMounted(() => { loadRealData() })
</script>

<style scoped>
.workbench {
  padding: 20px 24px;
  display: flex; flex-direction: column; gap: 16px;
  font-family: "PingFang SC", "Microsoft YaHei", system-ui, sans-serif;
  color: #1f2937;
  height: 100%;
  overflow: hidden;
  background: #f5f6f8;         /* ← 对齐 main 背景 */
}

/* ============ 欢迎横幅 ============ */
.welcome {
  flex-shrink: 0;              /* ← 固定不滚 */
  background: linear-gradient(135deg, #6366f1 0%, #8b5cf6 40%, #3b82f6 100%);
  color: #fff; padding: clamp(14px, 2vw, 22px) clamp(16px, 2.5vw, 28px);
  border-radius: 14px;
  display: flex; justify-content: space-between; align-items: center;
  gap: 14px; flex-wrap: wrap;
  box-shadow: 0 4px 16px rgba(99,102,241,.22), 0 1px 3px rgba(99,102,241,.15);
  position: relative; overflow: hidden;
}
.welcome::before {
  content: ''; position: absolute; right: -60px; top: -60px;
  width: 220px; height: 220px; border-radius: 50%;
  background: radial-gradient(circle, rgba(255,255,255,.15), transparent 70%);
}
.welcome::after {
  content: ''; position: absolute; left: -40px; bottom: -40px;
  width: 160px; height: 160px; border-radius: 50%;
  background: radial-gradient(circle, rgba(255,255,255,.08), transparent 70%);
}
.welcome-left { min-width: 0; flex: 1; position: relative; z-index: 1; }
.greeting { font-size: clamp(15px, 1.5vw, 20px); font-weight: 700; margin-bottom: 4px; letter-spacing: .3px; }
.sub { font-size: clamp(11px, 1.1vw, 13px); color: rgba(255,255,255,.82); }
.sub b { color: #fff; font-weight: 600; margin: 0 2px; opacity: .95; }
.dot-sep { margin: 0 6px; opacity: .5; }

.welcome-right { flex-shrink: 0; position: relative; z-index: 1; }

.weather-chip {
  display: flex; align-items: center; gap: 6px; padding: 6px 12px;
  background: rgba(255,255,255,.18); border-radius: 999px;
  font-size: 12px; color: rgba(255,255,255,.92);
  backdrop-filter: blur(6px);
}

/* ============ 统计卡片 ============ */
.stat-cards {
  flex-shrink: 0;              /* ← 固定不滚 */
  display: grid; grid-template-columns: repeat(4, 1fr); gap: 14px;
}
.stat-card {
  background: #fff; border-radius: 12px; padding: 16px 18px;
  display: flex; gap: 14px; align-items: center;
  box-shadow: 0 1px 3px rgba(0,0,0,.05);
  border: 1px solid rgba(0,0,0,.04);
  position: relative; overflow: hidden;
  transition: transform .15s, box-shadow .15s;
  cursor: pointer;
}
.stat-card:hover { transform: translateY(-2px); box-shadow: 0 8px 24px rgba(0,0,0,.08); }

.stat-icon {
  width: 46px; height: 46px; border-radius: 11px;
  display: flex; align-items: center; justify-content: center;
  color: #fff; flex-shrink: 0;
}
.stat-icon svg { width: 22px; height: 22px; }
.c-blue   .stat-icon { background: linear-gradient(135deg, #3b82f6, #2563eb); }
.c-green  .stat-icon { background: linear-gradient(135deg, #10b981, #059669); }
.c-orange .stat-icon { background: linear-gradient(135deg, #f59e0b, #d97706); }
.c-purple .stat-icon { background: linear-gradient(135deg, #8b5cf6, #7c3aed); }

.stat-info { flex: 1; }
.stat-val { font-size: 24px; font-weight: 700; line-height: 1.2; color: #1f2937; }
.stat-label { font-size: 12px; color: #6b7280; margin-top: 2px; }
.stat-trend {
  position: absolute; right: 12px; top: 12px;
  font-size: 11px; color: #9ca3af;
}
.stat-trend.up { color: #059669; font-weight: 500; }

/* ============ 主区: 业务模块全宽 (唯一滚动容器) ============ */
.main-grid {
  flex: 1;
  min-height: 0;              /* ← flex 子项要滚必须有这个 */
  overflow-y: auto;            /* ← 只有这里滚 */
  padding-right: 2px;          /* 给滚动条留点空间 */
}

/* 业务模块宫格 */
.apps-section {
  background: #fff; border-radius: 12px; padding: 18px;
  box-shadow: 0 1px 3px rgba(0,0,0,.05); border: 1px solid rgba(0,0,0,.04);
}
.section-head { display: flex; justify-content: space-between; align-items: baseline; margin-bottom: 14px; }
.section-head h3 { font-size: 16px; font-weight: 700; color: #1f2937; }
.section-head .sub { font-size: 12px; color: #9ca3af; }

.apps-grid-wrap {
  position: relative;
}

/* 骨架屏占位: 与真实卡片同宽同列数, 避免加载完后跳变 */
.apps-grid-loading {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(132px, 1fr));
  gap: 12px;
}
.skeleton-card {
  display: flex; flex-direction: column; align-items: center; gap: 10px;
  padding: 18px 8px; border-radius: 10px;
  background: #fafbfc;
}
.skeleton-icon {
  width: 46px; height: 46px; border-radius: 10px;
  background: linear-gradient(90deg, #e5e7eb 25%, #f3f4f6 50%, #e5e7eb 75%);
  background-size: 200% 100%;
  animation: shimmer 1.4s infinite;
}
.skeleton-text {
  width: 60%; height: 12px; border-radius: 4px;
  background: linear-gradient(90deg, #e5e7eb 25%, #f3f4f6 50%, #e5e7eb 75%);
  background-size: 200% 100%;
  animation: shimmer 1.4s infinite;
}
@keyframes shimmer {
  0% { background-position: 200% 0; }
  100% { background-position: -200% 0; }
}

/* 真实宫格: auto-fill 自适应列数, 窗口变化时平滑过渡, 图标不会因列数切换被挤压 */
.apps-grid {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(132px, 1fr));
  gap: 12px;
}
.app-card {
  display: flex; flex-direction: column; align-items: center; gap: 8px;
  padding: 18px 8px; border-radius: 10px;
  background: #fafbfc; cursor: pointer;
  border: 1px solid transparent;
  transition: all .18s;
  user-select: none;
  /* 卡片不被压缩, 保持一致高度 */
  min-height: 96px;
}
.app-card:hover {
  background: #fff;
  border-color: #e5e7eb;
  box-shadow: 0 6px 18px rgba(0,0,0,.06);
  transform: translateY(-3px);
}
.app-icon {
  width: 46px; height: 46px; border-radius: 10px;
  display: flex; align-items: center; justify-content: center;
  color: #fff; font-size: 20px;
  box-shadow: 0 4px 12px rgba(0,0,0,.1);
  /* 关键: 防止图标被 grid 压缩 */
  flex-shrink: 0;
}
.app-icon svg { width: 24px; height: 24px; }
.app-name {
  font-size: 13px; color: #374151; font-weight: 500;
  /* 关键: 防止文字换行撑高卡片, 导致视觉不齐 */
  white-space: nowrap;
}

/* 右侧面板 */
.right-col { display: flex; flex-direction: column; gap: 14px; }
.panel {
  background: #fff; border-radius: 12px; padding: 14px 16px;
  box-shadow: 0 1px 3px rgba(0,0,0,.05); border: 1px solid rgba(0,0,0,.04);
}
.panel-head { display: flex; justify-content: space-between; align-items: center; margin-bottom: 12px; }
.panel-head h4 { font-size: 14px; font-weight: 600; color: #1f2937; }
.panel-head .more { font-size: 12px; color: #8b2a2a; cursor: pointer; text-decoration: none; }
.panel-head .more:hover { text-decoration: underline; }

.panel-list { display: flex; flex-direction: column; }
.mini-item {
  padding: 10px 8px; border-radius: 8px; cursor: pointer;
  transition: background .12s;
}
.mini-item + .mini-item { border-top: 1px dashed #f3f4f6; }
.mini-item:hover { background: #fafbfc; }
.mini-title { font-size: 13px; color: #1f2937; font-weight: 500; margin-bottom: 4px; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.mini-meta { font-size: 11px; color: #9ca3af; display: flex; align-items: center; gap: 4px; }
.mini-meta .tag {
  padding: 1px 7px; border-radius: 4px; font-size: 10px;
  background: #fef3c7; color: #b45309; font-weight: 500;
}
.mini-meta .tag[style*="红色"],
.mini-meta .tag.red { background: #fee2e2; color: #b91c1c; }
.empty { text-align: center; padding: 20px; color: #9ca3af; font-size: 13px; }

/* 响应式 */
@media (max-width: 1200px) {
  .stat-cards { grid-template-columns: repeat(2, 1fr); }
}
@media (max-width: 760px) {
  .stat-cards { grid-template-columns: 1fr; }
}
</style>
