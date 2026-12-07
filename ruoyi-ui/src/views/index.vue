<template>
  <div class="app-container home-portal">
    <!-- ========== 1. 项目管理统计分析（卡片 + 图表） ========== -->
    <section class="pjm-overview" v-if="pjmStats">
      <div class="pjm-overview__head">
        <div class="pjm-overview__heading">
          <span class="pjm-overview__dot"></span>
          <h2 class="pjm-overview__title">项目管理统计分析</h2>
          <span class="pjm-overview__tag">实时</span>
        </div>
        <div class="pjm-overview__meta">
          <span class="pjm-overview__range">覆盖 {{ pjmStats.projectTotal || 0 }} 个在册项目</span>
          <button type="button" class="pjm-overview__link" @click="goPath(pjmDashboardPath)">
            项目看板
            <el-icon><ArrowRight /></el-icon>
          </button>
        </div>
      </div>

      <div class="pjm-kpi-ribbon">
        <div
          class="pjm-kpi"
          v-for="(card, idx) in pjmCards"
          :key="card.key"
          :style="{ '--pjm-accent': card.color, '--pjm-bg': card.bgColor, 'animation-delay': `${0.1 + idx * 0.06}s` }"
          @click="goPath(card.path)"
        >
          <div class="pjm-kpi__top">
            <div class="pjm-kpi__icon">
              <svg-icon :icon-class="card.icon" :style="{ color: card.color }" />
            </div>
            <div class="pjm-kpi__content">
              <p class="pjm-kpi__label">{{ card.label }}</p>
              <p class="pjm-kpi__value">
                {{ card.value }}
                <span class="pjm-kpi__unit" v-if="card.unit">{{ card.unit }}</span>
              </p>
            </div>
          </div>
          <div class="pjm-kpi__foot">
            <span class="pjm-kpi__sub">{{ card.sub }}</span>
            <span class="pjm-kpi__hint">{{ card.subText }}</span>
          </div>
        </div>
      </div>

      <div class="pjm-chart-row">
        <div class="pjm-chart-panel">
          <div class="pjm-chart-panel__head">
            <div>
              <p class="pjm-chart-panel__title">项目状态分布</p>
              <p class="pjm-chart-panel__desc">全量在册项目按立项状态统计</p>
            </div>
            <span class="pjm-chart-panel__extra">共 {{ pjmStats.projectTotal || 0 }} 个</span>
          </div>
          <div ref="statusChartRef" class="pjm-chart-panel__body"></div>
        </div>
        <div class="pjm-chart-panel">
          <div class="pjm-chart-panel__head">
            <div>
              <p class="pjm-chart-panel__title">近 6 个月立项趋势</p>
              <p class="pjm-chart-panel__desc">新立项数量与合同金额（万元）</p>
            </div>
            <span class="pjm-chart-panel__extra">新增 {{ pjmStats.recentProjectCount || 0 }} 个</span>
          </div>
          <div ref="trendChartRef" class="pjm-chart-panel__body"></div>
        </div>
      </div>
    </section>

    <!-- ========== 2. 新手上路 + 常用功能 ========== -->
    <OnboardCard
      v-if="!loading"
      :menus="flatMenus"
      :tasks="onboard.tasks"
      :role-name="onboard.roleName"
      :enabled="onboardVisible"
      @close="setOnboardEnabled(false)"
    />
    <ShortcutBar
      v-if="!loading"
      :menus="flatMenus"
      :limit="8"
      :disabled-modules="offModuleList"
      :onboard-enabled="onboard.userEnabled"
      :onboard-global-enabled="onboard.globalEnabled"
      @toggle-onboard="setOnboardEnabled"
    />

    <!-- ========== 3. 待办事项 + 最近动态 ========== -->
    <section class="bottom-section" v-if="allSystemList.length > 0">
      <!-- 待办事项 -->
      <div class="todo-panel">
        <div class="panel-header">
          <h3 class="panel-header__title">
            <span class="panel-header__icon panel-header__icon--todo">
              <svg-icon icon-class="list" />
            </span>
            重要待办事项
          </h3>
          <span class="panel-header__badge" v-if="todoItems.length > 0">{{ todoItems.length }} 项</span>
        </div>
        <div class="panel-body">
          <ul class="todo-list" v-if="todoItems.length > 0">
            <li class="todo-item" v-for="(todo, idx) in todoItems" :key="idx" :class="`todo-item--${todo.priority}`">
              <span class="todo-item__priority" :class="`priority--${todo.priority}`">
                {{ todo.priorityLabel }}
              </span>
              <span class="todo-item__text" @click="goPath(todo.path)">{{ todo.text }}</span>
              <div class="todo-item__right">
                <span class="todo-item__date">
                  <el-icon><Calendar /></el-icon>
                  {{ todo.date }}
                </span>
                <button class="todo-item__btn" @click="goPath(todo.path)" title="前往处理">
                  <el-icon><Right /></el-icon>
                </button>
              </div>
            </li>
          </ul>
          <el-empty v-else description="暂无待办事项" :image-size="60" />
        </div>
      </div>

      <!-- 最近动态 -->
      <div class="activity-panel">
        <div class="panel-header">
          <h3 class="panel-header__title">
            <span class="panel-header__icon panel-header__icon--act">
              <svg-icon icon-class="dashboard" />
            </span>
            最近动态
          </h3>
        </div>
        <div class="panel-body">
          <ul class="activity-list" v-if="activityItems.length > 0">
            <li
              class="activity-item"
              v-for="(act, idx) in activityItems"
              :key="idx"
              :class="{ 'is-clickable': !!act.path }"
              @click="goPath(act.path)"
            >
              <div class="activity-item__icon" :style="{ background: act.bgColor }">
                <svg-icon :icon-class="act.icon" :style="{ color: act.color }" />
              </div>
              <div class="activity-item__content">
                <p class="activity-item__text">{{ act.text }}</p>
                <p class="activity-item__time">{{ act.time }}</p>
              </div>
              <el-icon v-if="act.path" class="activity-item__arrow"><ArrowRight /></el-icon>
            </li>
          </ul>
          <el-empty v-else description="暂无动态" :image-size="60" />
        </div>
      </div>
    </section>

    <!-- ========== 空状态 ========== -->
    <el-empty
      v-if="allSystemList.length === 0 && !loading"
      description="暂无可访问的系统，请联系管理员分配权限"
      :image-size="120"
      style="padding: 80px 0"
    />
  </div>
</template>

<script setup name="Index">
import { ArrowRight, Calendar, Right } from '@element-plus/icons-vue'
import * as echarts from 'echarts'
import { useRouter } from 'vue-router'
import usePermissionStore from '@/store/modules/permission'
import { getNormalPath } from '@/utils/ruoyi'
import { isExternal } from '@/utils/validate'
import { ElMessage } from 'element-plus'
import { getDashboard, getOnboardTasks, saveOnboardSetting } from '@/api/home'
import { getPjmOverview } from '@/api/pjm/dashboard'
import { getDisabledModules } from '@/api/system/module'
import OnboardCard from './components/OnboardCard.vue'
import ShortcutBar from './components/ShortcutBar.vue'

const router = useRouter()
const permissionStore = usePermissionStore()

const loading = ref(true)
const dashData = ref({})

/**
 * 后台「模块开关」中已停用的模块标识。
 * null 表示未取到（接口异常），此时不做过滤，避免把正常模块误隐藏。
 */
const disabledModuleKeys = ref(null)

/** 系统样式映射 — 各业务子系统主题色 */
const systemStyles = {
  '/wms':    { color: '#4f46e5', icon: 'shopping' },   // 仓库管理 - 靛蓝
  '/dms':    { color: '#0891b2', icon: 'server' },     // 设备管理 - 青色
  '/pms':    { color: '#2563eb', icon: 'money' },      // 采购管理 - 蓝色
  '/mk':     { color: '#0ea5e9', icon: 'peoples' },    // 营销管理 - 天蓝
  '/mms':    { color: '#722ed1', icon: 'build' },     // 生产管控 - 紫色
  '/qms':    { color: '#e8900f', icon: 'shield' },    // 质量管理 - 琥珀
  '/safety': { color: '#e9423a', icon: 'warning' },   // 安全生产 - 红色
  '/hr':     { color: '#eb2f96', icon: 'education' }, // 人力资源 - 玫红
}
const defaultStyle = { color: '#64748b', icon: 'system' }

/** 各模块业务概览跳转配置：菜单标题（用于精确匹配） / 兜底路径 */
const moduleMenuConfig = {
  wms:    { targetTitles: ['物料管理', '库存查询'],         fallback: '/wms/base/material' },
  dms:    { targetTitles: ['设备台账', '设备管理'],           fallback: '/dms/base/equipment' },
  pms:    { targetTitles: ['采购申请'],                     fallback: '/pms/demand/request' },
  mk:     { targetTitles: ['客户管理', '客户列表'],           fallback: '/mk/customer/list' },
  mms:    { targetTitles: ['工单管理', '生产工单'],           fallback: '/mms/workorder-group/workorder' },
  qms:    { targetTitles: ['NCR台账'],                       fallback: '/qms/ncr/ncrlist' },
  safety: { targetTitles: ['隐患管理', '隐患排查'],          fallback: '/safety/dualcontrol/hazard' },
  hr:     { targetTitles: ['员工档案', '员工管理'],           fallback: '/hr/org/employee' },
}

/** 每个系统要排除的不常用功能菜单 */
const excludedMenus = {
  '/wms': ['编号规则', '库存流水'],
  '/dms': ['编号规则', '库存流水报表', 'AI配置'],
  '/pms': ['编号规则', '企业查询配置'],
  '/mk': ['编号规则', '销售人员分析'],
}

/** 路径拼接 */
function resolvePath(parentPath, childPath) {
  if (isExternal(childPath)) return childPath
  if (isExternal(parentPath)) return parentPath
  if (childPath.startsWith('/')) return childPath
  return getNormalPath(parentPath + '/' + childPath)
}

/** 递归收集叶子菜单 */
function collectLeafMenus(parentPath, route) {
  const fullPath = resolvePath(parentPath, route.path)
  const visibleChildren = (route.children || []).filter(c => !c.hidden)

  if (visibleChildren.length === 0) {
    return [{
      path: fullPath,
      title: route.meta?.title || '',
      icon: route.meta?.icon || ''
    }]
  }

  return visibleChildren.flatMap(child => collectLeafMenus(fullPath, child))
}

/** 全部系统列表 - 从权限路由动态生成 */
const allSystemList = computed(() => {
  const routes = permissionStore.sidebarRouters || []
  return routes
    .filter(route => {
      if (route.hidden) return false
      if (route.path === '' || route.path === '/index' || route.path === '/user') return false
      if (route.path === '/system' || route.path === '/monitor' || route.path === '/tool') return false
      // 业务全景图本身是导航页，不参与"业务子系统"统计，避免出现在自己的模块列表里
      if (route.path === '/business-map') return false
      // 后台「模块开关」已关闭的模块，其功能不进入工作台与「自定义常用功能」弹窗
      const moduleCode = route.path.replace(/^\//, '')
      if (disabledModuleKeys.value && disabledModuleKeys.value.has(moduleCode)) return false
      if (!route.meta || !route.meta.title) return false
      const visibleChildren = (route.children || []).filter(c => !c.hidden)
      return visibleChildren.length > 0
    })
    .map(route => {
      const style = systemStyles[route.path] || defaultStyle
      const visibleChildren = (route.children || []).filter(c => !c.hidden)
      const allMenus = visibleChildren.flatMap(child => collectLeafMenus(route.path, child))
      const excluded = excludedMenus[route.path] || []
      const fullMenus = allMenus.filter(menu => !excluded.includes(menu.title))
      return {
        path: route.path,
        title: route.meta.title,
        icon: route.meta.icon || style.icon,
        color: style.color,
        menus: fullMenus.slice(0, 8),
        fullMenus
      }
    })
    .filter(sys => sys.menus.length > 0)
})

/** 全量叶子菜单扁平化 — 供「常用功能」与「新手上路」使用 */
const flatMenus = computed(() => {
  const arr = []
  allSystemList.value.forEach(sys => {
    const moduleCode = sys.path.replace('/', '')
    sys.fullMenus.forEach(menu => {
      if (!menu.path || !menu.title) return
      arr.push({
        path: menu.path,
        title: menu.title,
        icon: menu.icon || '',
        module: moduleCode,
        moduleTitle: sys.title
      })
    })
  })
  return arr
})

/** 菜单标题 → 路径 映射（用于待办事项跳转，基于完整菜单列表） */
const menuPathByTitle = computed(() => {
  const map = {}
  allSystemList.value.forEach(sys => {
    sys.fullMenus.forEach(menu => {
      if (menu.title && !map[menu.title]) map[menu.title] = menu.path
    })
  })
  return map
})

/** 按菜单标题查找跳转路径，找不到则使用兜底路径 */
function findMenuPath(titles, fallback) {
  for (const t of titles) {
    if (menuPathByTitle.value[t]) return menuPathByTitle.value[t]
  }
  return fallback
}

/** 已停用模块标识列表（传给常用功能栏，过滤掉指向已关模块的固定项） */
const offModuleList = computed(() => (disabledModuleKeys.value ? Array.from(disabledModuleKeys.value) : []))

/** 十六进制色值转 rgba */
function hexToRgba(hex, alpha) {
  if (!hex || hex[0] !== '#') return `rgba(100, 116, 139, ${alpha})`
  const r = parseInt(hex.slice(1, 3), 16)
  const g = parseInt(hex.slice(3, 5), 16)
  const b = parseInt(hex.slice(5, 7), 16)
  return `rgba(${r}, ${g}, ${b}, ${alpha})`
}

/* ========== 项目管理统计分析（顶部卡片 + 图表） ========== */
const pjmStats = ref(null)
const statusChartRef = ref(null)
const trendChartRef = ref(null)
let statusChart = null
let trendChart = null

/** 金额（元）→ 万元，保留 1 位小数 */
function formatWan(value) {
  const wan = Number(value || 0) / 10000
  return wan.toLocaleString('zh-CN', { minimumFractionDigits: 1, maximumFractionDigits: 1 })
}

/** 项目看板路由（按实际菜单标题解析，兼容 /project/dashboard 等不同一级路径） */
const pjmDashboardPath = computed(() => findMenuPath(['项目看板'], '/project/dashboard'))

/** 顶部项目统计卡片 */
const pjmCards = computed(() => {
  const s = pjmStats.value || {}
  const projectPath = findMenuPath(['项目立项'], '/project/project')
  return [
    {
      key: 'running',
      label: '在管项目',
      value: s.runningProjects || 0,
      unit: '个',
      icon: 'plan',
      color: '#0d9488',
      bgColor: 'rgba(13, 148, 136, 0.1)',
      sub: `执行中 ${s.executingProjects || 0} · 暂停 ${s.pausedProjects || 0}`,
      subText: '已立项未终结',
      path: projectPath
    },
    {
      key: 'pending',
      label: '待审批项目',
      value: s.pendingProjects || 0,
      unit: '个',
      icon: 'clipboard',
      color: '#2563eb',
      bgColor: 'rgba(37, 99, 235, 0.1)',
      sub: `草稿 ${s.draftProjects || 0} 个`,
      subText: '待提交 / 待审核',
      path: projectPath
    },
    {
      key: 'overdue',
      label: '逾期项目',
      value: s.overdueProjects || 0,
      unit: '个',
      icon: 'warning',
      color: '#e9423a',
      bgColor: 'rgba(233, 66, 58, 0.1)',
      sub: `任务延期 ${s.taskDelayed || 0} 项`,
      subText: '计划结束日已过',
      path: projectPath
    },
    {
      key: 'risk',
      label: '未闭环风险',
      value: s.riskOpen || 0,
      unit: '项',
      icon: 'bug',
      color: '#e8900f',
      bgColor: 'rgba(232, 144, 15, 0.1)',
      sub: `高风险 ${s.riskHighOpen || 0} 项`,
      subText: `共 ${s.riskTotal || 0} 条登记`,
      path: pjmDashboardPath.value
    },
    {
      key: 'contract',
      label: '合同总额',
      value: formatWan(s.contractAmount),
      unit: '万元',
      icon: 'money',
      color: '#0ea5e9',
      bgColor: 'rgba(14, 165, 233, 0.1)',
      sub: `已回款 ${formatWan(s.receivedAmount)} 万元`,
      subText: '全部在册项目',
      path: projectPath
    }
  ]
})

/** 项目状态分布环形图 */
function renderStatusChart() {
  if (!statusChartRef.value) return
  const dist = (pjmStats.value?.statusDistribution || []).filter(d => Number(d.count) > 0)
  if (!statusChart) statusChart = echarts.init(statusChartRef.value)
  const total = dist.reduce((sum, d) => sum + Number(d.count || 0), 0)
  statusChart.setOption({
    color: dist.map(d => d.color),
    tooltip: { trigger: 'item', formatter: '{b}<br/>{c} 个（{d}%）' },
    legend: {
      type: 'scroll',
      bottom: 0,
      left: 'center',
      itemWidth: 10,
      itemHeight: 10,
      itemGap: 10,
      textStyle: { color: '#5c6477', fontSize: 11 }
    },
    series: [
      {
        type: 'pie',
        radius: ['48%', '68%'],
        center: ['50%', '43%'],
        avoidLabelOverlap: true,
        itemStyle: { borderColor: '#fff', borderWidth: 2, borderRadius: 4 },
        label: { show: false },
        emphasis: {
          scale: true,
          scaleSize: 4,
          label: { show: true, fontSize: 12, fontWeight: 700, formatter: '{b}\n{c} 个' }
        },
        data: dist.map(d => ({ name: d.name, value: Number(d.count || 0) }))
      }
    ],
    graphic: [
      {
        type: 'text', left: 'center', top: '35%', silent: true,
        style: { text: String(total), fontSize: 22, fontWeight: 800, fill: '#0d111f', textAlign: 'center' }
      },
      {
        type: 'text', left: 'center', top: '45%', silent: true,
        style: { text: '项目总数', fontSize: 11, fill: '#8a92a6', textAlign: 'center' }
      }
    ]
  }, true)
}

/** 近 6 个月立项趋势（柱状 + 折线双轴） */
function renderTrendChart() {
  if (!trendChartRef.value) return
  const trend = pjmStats.value?.monthlyTrend || []
  if (!trendChart) trendChart = echarts.init(trendChartRef.value)
  const months = trend.map(t => `${Number(String(t.month).slice(5))}月`)
  const counts = trend.map(t => Number(t.count || 0))
  const amounts = trend.map(t => Number((Number(t.amount || 0) / 10000).toFixed(1)))
  trendChart.setOption({
    tooltip: {
      trigger: 'axis',
      axisPointer: { type: 'shadow' },
      formatter(params) {
        const list = Array.isArray(params) ? params : [params]
        const title = list[0]?.axisValueLabel || list[0]?.name || ''
        return title + '<br/>' + list.map(p =>
          `${p.marker}${p.seriesName}：${p.value}${p.seriesName.includes('金额') ? ' 万元' : ' 个'}`
        ).join('<br/>')
      }
    },
    legend: {
      data: ['立项数量', '合同金额'],
      bottom: 0,
      itemWidth: 10,
      itemHeight: 10,
      textStyle: { color: '#5c6477', fontSize: 11 }
    },
    grid: { left: 8, right: 8, top: 22, bottom: 34, containLabel: true },
    xAxis: {
      type: 'category',
      data: months,
      axisTick: { show: false },
      axisLine: { lineStyle: { color: '#e4e7f1' } },
      axisLabel: { color: '#8a92a6', fontSize: 11 }
    },
    yAxis: [
      {
        type: 'value',
        name: '个',
        nameTextStyle: { color: '#8a92a6', fontSize: 11 },
        axisLabel: { color: '#8a92a6', fontSize: 11 },
        splitLine: { lineStyle: { color: '#eef0f6', type: 'dashed' } }
      },
      {
        type: 'value',
        name: '万元',
        nameTextStyle: { color: '#8a92a6', fontSize: 11 },
        axisLabel: { color: '#8a92a6', fontSize: 11 },
        splitLine: { show: false }
      }
    ],
    series: [
      {
        name: '立项数量',
        type: 'bar',
        barWidth: 18,
        data: counts,
        itemStyle: {
          borderRadius: [6, 6, 0, 0],
          color: new echarts.graphic.LinearGradient(0, 0, 0, 1, [
            { offset: 0, color: '#4f46e5' },
            { offset: 1, color: '#a5b4fc' }
          ])
        }
      },
      {
        name: '合同金额',
        type: 'line',
        yAxisIndex: 1,
        smooth: true,
        symbol: 'circle',
        symbolSize: 6,
        data: amounts,
        lineStyle: { width: 2.5, color: '#0ea5e9' },
        itemStyle: { color: '#0ea5e9' },
        areaStyle: {
          color: new echarts.graphic.LinearGradient(0, 0, 0, 1, [
            { offset: 0, color: 'rgba(14, 165, 233, 0.22)' },
            { offset: 1, color: 'rgba(14, 165, 233, 0)' }
          ])
        }
      }
    ]
  }, true)
}

function renderPjmCharts() {
  if (!pjmStats.value) return
  nextTick(() => {
    renderStatusChart()
    renderTrendChart()
  })
}

function resizePjmCharts() {
  statusChart && statusChart.resize()
  trendChart && trendChart.resize()
}

/** 加载项目管理统计（接口异常时隐藏顶部区域，不影响工作台其它区块） */
function loadPjmOverview() {
  getPjmOverview().then(res => {
    const stats = res.data || {}
    stats.recentProjectCount = (stats.monthlyTrend || [])
      .reduce((sum, t) => sum + Number(t.count || 0), 0)
    pjmStats.value = stats
    renderPjmCharts()
  }).catch(() => {
    pjmStats.value = null
  })
}

/** 模块是否启用：后台「模块开关」关闭后，其待办与动态一律不展示（接口异常时按启用处理） */
function isModuleOn(code) {
  if (!code) return true
  return !(disabledModuleKeys.value && disabledModuleKeys.value.has(code))
}

/** 待办事项列表 — 覆盖全模块 */
const todoItems = computed(() => {
  const todos = dashData.value?.todos || {}
  const alerts = dashData.value?.alerts || {}

  const items = []

  /** 待办定义：模块路径 / 取数字段 / 文案 / 优先级 / 菜单标题匹配 / 兜底路径 */
  const definitions = [
    // 流程中心待办置顶：有则排第一，无则不占位（流转到我这里的审批最需要先处理）
    { module: '/flow',  count: todos.flowTodo,           text: c => `流程待办 ${c} 条待我审批`,         priority: 'high',   titles: ['待办流程'], fallback: '/flow/todo' },
    { module: '/pjm',   count: todos.warrantyDue,        text: c => `质保金到期 ${c} 个项目待收回`,      priority: 'high',   titles: ['项目回款', '项目付款'], fallback: '/project/payment' },
    { module: '/safety', count: todos.safetyHazards,    text: c => `安全隐患 ${c} 项待整改闭环`,       priority: 'high',   titles: ['隐患管理', '隐患排查', '隐患排查治理'], fallback: '/safety/dualcontrol/hazard' },
    { module: '/qms',    count: todos.qmsNcrs,           text: c => `质量NCR ${c} 项未闭环`,            priority: 'high',   titles: ['NCR台账'], fallback: '/qms/ncr/ncrlist' },
    { module: '/dms',    count: todos.workOrders,         text: c => `待处理设备工单 ${c} 张`,           priority: 'high',   titles: ['工单列表'], fallback: '/dms/workorder/list' },
    { module: '/wms',   count: todos.stockAlerts,        text: c => `库存预警 ${c} 项需处理`,           priority: 'high',   titles: ['库存预警'], fallback: '/wms/inv/alert' },
    { module: '/pms',   count: todos.purchaseRequests,   text: c => `采购申请 ${c} 单待审批`,            priority: 'medium', titles: ['采购申请'], fallback: '/pms/demand/request' },
    { module: '/pms',   count: todos.purchaseOrders,     text: c => `采购订单 ${c} 单待审批`,            priority: 'medium', titles: ['采购订单'], fallback: '/pms/contract/order' },
    { module: '/dms',   count: todos.partAlerts,         text: c => `备件预警 ${c} 项低于安全库存`,       priority: 'medium', titles: ['备件预警'], fallback: '/dms/sparepart/partalert' },
    { module: '/dms',   count: alerts.dms?.faultEquipment, text: c => `故障设备 ${c} 台待维修`,         priority: 'high',   titles: ['设备台账', '设备管理'], fallback: '/dms/base/equipment' },
    { module: '/mms',   count: todos.mmsWorkOrders,      text: c => `生产工单 ${c} 张执行中`,            priority: 'low',    titles: ['工单管理', '生产工单'], fallback: '/mms/workorder-group/workorder' },
    { module: '/mk',    count: todos.mkLeads,            text: c => `营销线索 ${c} 条待跟进`,            priority: 'low',    titles: ['线索列表'], fallback: '/mk/lead/list' },
  ]

  definitions.forEach(def => {
    if (!def.count || def.count <= 0) return
    // 模块已关闭：不展示该模块的待办
    if (!isModuleOn(def.module.replace(/^\//, ''))) return
    items.push({
      text: def.text(def.count),
      priority: def.priority,
      priorityLabel: def.priority === 'high' ? '高' : def.priority === 'medium' ? '中' : '低',
      date: '今天',
      path: findMenuPath(def.titles, def.fallback),
    })
  })

  return items.slice(0, 8)
})

/** 最近动态列表 — 各启用模块的关键业务概览（点击可跳转对应模块） */
const activityItems = computed(() => {
  const items = []
  const modules = dashData.value?.modules || []
  const todos = dashData.value?.todos || {}

  // 置顶预警类动态（模块关闭后不再推送该类提醒）
  if (todos.safetyHazards > 0 && isModuleOn('safety')) {
    items.push({ text: `安全生产：${todos.safetyHazards} 项隐患治理进行中`, time: '实时', icon: 'warning', color: '#e9423a', bgColor: 'rgba(233, 66, 58, 0.1)', path: findMenuPath(['隐患管理', '隐患排查'], '/safety/dualcontrol/hazard') })
  }
  if (todos.qmsNcrs > 0 && isModuleOn('qms')) {
    items.push({ text: `质量管理：${todos.qmsNcrs} 项NCR处置流程中`, time: '实时', icon: 'shield', color: '#e8900f', bgColor: 'rgba(232, 144, 15, 0.1)', path: findMenuPath(['NCR台账'], '/qms/ncr/ncrlist') })
  }
  if (todos.stockAlerts > 0 && isModuleOn('wms')) {
    items.push({ text: `仓库管理：${todos.stockAlerts} 项物料库存预警`, time: '实时', icon: 'shopping', color: '#4f46e5', bgColor: 'rgba(79, 70, 229, 0.1)', path: findMenuPath(['库存预警'], '/wms/inv/alert') })
  }
  if (todos.workOrders > 0 && isModuleOn('dms')) {
    items.push({ text: `设备管理：${todos.workOrders} 张工单待处理`, time: '实时', icon: 'clipboard', color: '#2c8af5', bgColor: 'rgba(44, 138, 245, 0.1)', path: findMenuPath(['工单列表'], '/dms/workorder/list') })
  }
  if (todos.warrantyDue > 0 && isModuleOn('pjm')) {
    items.push({ text: `项目管理：${todos.warrantyDue} 个项目质保金即将到期`, time: '实时', icon: 'money', color: '#0ea5e9', bgColor: 'rgba(14, 165, 233, 0.1)', path: findMenuPath(['项目回款', '项目付款'], '/project/payment') })
  }

  // 各模块业务概览动态（仅展示有数据的模块，全 0 模块不推送动态）
  modules.forEach(mod => {
    if (items.length >= 8) return
    if (!isModuleOn(mod.code)) return
    if (mod.status !== 'active' || !Array.isArray(mod.metrics) || mod.metrics.length === 0) return
    const hasData = mod.metrics.some(m => parseFloat(m.value) > 0)
    if (!hasData) return
    const summary = mod.metrics.slice(0, 2)
      .map(m => `${m.label} ${m.value}${m.unit || ''}`)
      .join('，')
    // 跳转到与该模块指标最相关的业务页面
    const conf = moduleMenuConfig[mod.code]
    const modPath = conf ? findMenuPath(conf.targetTitles, conf.fallback || '') : ''
    items.push({
      text: `${mod.name}：${summary}`,
      time: '实时',
      icon: mod.icon,
      color: mod.color,
      bgColor: hexToRgba(mod.color, 0.1),
      path: modPath,
    })
  })

  return items.slice(0, 8)
})

/** 跳转到指定路径 */
function goPath(path) {
  if (!path) return
  if (isExternal(path)) {
    window.open(path, '_blank')
  } else {
    router.push(path)
  }
}

/** 加载首页数据 */
function loadDashboard() {
  loading.value = true
  getDashboard().then(res => {
    dashData.value = res.data || {}
    loading.value = false
  }).catch(() => {
    loading.value = false
  })
}

/** 新手上路：任务列表 + 双层开关状态 */
const onboard = ref({
  tasks: [],
  roleName: '',
  globalEnabled: true,
  userEnabled: true
})

/** 系统级与用户级开关同时开启时才展示 */
const onboardVisible = computed(() => onboard.value.globalEnabled && onboard.value.userEnabled)

function loadOnboard() {
  getOnboardTasks().then(res => {
    const data = res.data || {}
    onboard.value = {
      tasks: Array.isArray(data.tasks) ? data.tasks : [],
      roleName: data.roleName || '',
      globalEnabled: data.globalEnabled !== false,
      userEnabled: data.userEnabled !== false
    }
  }).catch(() => {
    // 接口异常时静默降级，不打扰用户
  })
}

/** 保存用户级开关（关闭后可在「常用功能 → 自定义」里重新开启） */
function setOnboardEnabled(enabled) {
  const next = !!enabled
  saveOnboardSetting(next).then(() => {
    onboard.value = { ...onboard.value, userEnabled: next }
    if (next) {
      ElMessage.success('已开启新手上路')
    } else {
      ElMessage.success('已关闭新手上路，可在「常用功能 → 自定义」里重新开启')
    }
  }).catch(() => {
    ElMessage.error('操作失败，请稍后重试')
  })
}

/** 加载后台已停用模块（工作台按模块开关过滤功能入口） */
function loadDisabledModules() {
  getDisabledModules().then(res => {
    disabledModuleKeys.value = Array.isArray(res.data) ? new Set(res.data) : null
  }).catch(() => {
    // 接口异常时不阻塞页面，按不过滤处理
    disabledModuleKeys.value = null
  })
}

onMounted(() => {
  loadDashboard()
  loadOnboard()
  loadDisabledModules()
  loadPjmOverview()
  window.addEventListener('resize', resizePjmCharts)
})

onBeforeUnmount(() => {
  window.removeEventListener('resize', resizePjmCharts)
  if (statusChart) {
    statusChart.dispose()
    statusChart = null
  }
  if (trendChart) {
    trendChart.dispose()
    trendChart = null
  }
})

// 从菜单页返回时（keep-alive 缓存），刷新任务完成状态：刚走完的步骤应立刻打勾
onActivated(() => {
  loadOnboard()
})
</script>

<style scoped lang="scss">
/* ========== Design Tokens ========== */
.home-portal {
  --hp-bg: #f6f7fb;
  --hp-card: #ffffff;
  --hp-foreground: #0d111f;
  --hp-muted-fg: #5c6477;
  --hp-border: #e4e7f1;
  --hp-primary: #4f46e5;
  --hp-radius-lg: 20px;
  --hp-shadow-1: 0 1px 2px rgb(15 23 42 / 0.04), 0 1px 1px rgb(15 23 42 / 0.02);
  --hp-shadow-2: 0 10px 30px -10px rgb(15 23 42 / 0.14);
  --hp-shadow-3: 0 24px 60px -20px rgb(15 23 42 / 0.22);

  background: var(--hp-bg);
  min-height: calc(100vh - 120px);
  padding: 20px;
  display: flex;
  flex-direction: column;
  gap: 5px;
}

/* ========== 入场动画 ========== */
@keyframes fadeUp {
  from { opacity: 0; transform: translateY(18px); }
  to { opacity: 1; transform: translateY(0); }
}

/* ========== 1. 项目管理统计分析 ========== */
.pjm-overview {
  display: flex;
  flex-direction: column;
  gap: 10px;
  animation: fadeUp 0.6s cubic-bezier(0.22, 1, 0.36, 1) both;
}

.pjm-overview__head {
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 12px;
  flex-wrap: wrap;
}

.pjm-overview__heading {
  display: flex;
  align-items: center;
  gap: 8px;
}

.pjm-overview__dot {
  width: 8px;
  height: 8px;
  border-radius: 3px;
  background: linear-gradient(135deg, #4f46e5, #0ea5e9);
  box-shadow: 0 0 0 4px rgb(79 70 229 / 0.1);
}

.pjm-overview__title {
  margin: 0;
  font-size: 15px;
  font-weight: 700;
  color: var(--hp-foreground);
}

.pjm-overview__tag {
  font-size: 11px;
  font-weight: 700;
  color: #12a65c;
  background: #e6f7ee;
  padding: 1px 7px;
  border-radius: 999px;
}

.pjm-overview__meta {
  display: flex;
  align-items: center;
  gap: 14px;
}

.pjm-overview__range {
  font-size: 12px;
  color: var(--hp-muted-fg);
}

.pjm-overview__link {
  display: inline-flex;
  align-items: center;
  gap: 3px;
  padding: 2px 0;
  border: none;
  background: transparent;
  cursor: pointer;
  font-size: 12.5px;
  font-weight: 600;
  color: var(--hp-primary);

  &:hover {
    text-decoration: underline;
  }
}

.pjm-kpi-ribbon {
  display: grid;
  grid-template-columns: repeat(5, minmax(0, 1fr));
  gap: 10px;
}

.pjm-kpi {
  position: relative;
  overflow: hidden;
  padding: 14px 16px;
  background: var(--hp-card);
  border: 1px solid var(--hp-border);
  border-radius: 15px;
  cursor: pointer;
  box-shadow: var(--hp-shadow-1);
  animation: fadeUp 0.55s cubic-bezier(0.22, 1, 0.36, 1) both;
  transition: transform 0.28s cubic-bezier(0.22, 1, 0.36, 1), box-shadow 0.28s, border-color 0.28s;

  &::before {
    content: '';
    position: absolute;
    top: 0;
    left: 0;
    right: 0;
    height: 3px;
    background: linear-gradient(90deg, var(--pjm-accent), transparent 78%);
  }

  &:hover {
    transform: translateY(-3px);
    box-shadow: var(--hp-shadow-2);
    border-color: color-mix(in srgb, var(--pjm-accent) 38%, var(--hp-border));
  }
}

.pjm-kpi__top {
  display: flex;
  align-items: center;
  gap: 11px;
}

.pjm-kpi__icon {
  width: 36px;
  height: 36px;
  border-radius: 10px;
  display: flex;
  align-items: center;
  justify-content: center;
  font-size: 17px;
  flex-shrink: 0;
  background: var(--pjm-bg);
  box-shadow: inset 0 0 0 1px color-mix(in srgb, var(--pjm-accent) 14%, transparent);
}

.pjm-kpi__content {
  min-width: 0;
}

.pjm-kpi__label {
  margin: 0 0 4px;
  font-size: 12.5px;
  font-weight: 600;
  color: var(--hp-muted-fg);
}

.pjm-kpi__value {
  margin: 0;
  font-size: 24px;
  font-weight: 800;
  line-height: 1;
  color: var(--hp-foreground);
  font-variant-numeric: tabular-nums;
  letter-spacing: -0.01em;

  .pjm-kpi__unit {
    margin-left: 2px;
    font-size: 11.5px;
    font-weight: 600;
    color: var(--hp-muted-fg);
  }
}

.pjm-kpi__foot {
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 8px;
  margin-top: 10px;
  padding-top: 8px;
  border-top: 1px dashed var(--hp-border);
}

.pjm-kpi__sub {
  min-width: 0;
  font-size: 11.5px;
  font-weight: 600;
  color: #2b3245;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}

.pjm-kpi__hint {
  flex-shrink: 0;
  font-size: 11px;
  color: #8a92a6;
  white-space: nowrap;
}

.pjm-chart-row {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 10px;
}

.pjm-chart-panel {
  padding: 14px 18px 8px;
  background: var(--hp-card);
  border: 1px solid var(--hp-border);
  border-radius: 16px;
  box-shadow: var(--hp-shadow-1);
}

.pjm-chart-panel__head {
  display: flex;
  justify-content: space-between;
  align-items: flex-start;
  gap: 10px;
}

.pjm-chart-panel__title {
  margin: 0 0 2px;
  font-size: 13.5px;
  font-weight: 700;
  color: var(--hp-foreground);
}

.pjm-chart-panel__desc {
  margin: 0;
  font-size: 11.5px;
  color: #8a92a6;
}

.pjm-chart-panel__extra {
  padding: 2px 8px;
  border-radius: 999px;
  font-size: 11.5px;
  font-weight: 700;
  color: var(--hp-primary);
  background: rgb(79 70 229 / 0.08);
  white-space: nowrap;
}

.pjm-chart-panel__body {
  width: 100%;
  height: 210px;
}

/* ========== 4. 待办 + 动态 ========== */
.bottom-section {
  display: grid;
  grid-template-columns: 3fr 2fr;
  gap: 5px;
  flex: 1;
  min-height: 0;
  animation: fadeUp 0.6s 0.35s cubic-bezier(0.22, 1, 0.36, 1) both;
}

.todo-panel,
.activity-panel {
  background: var(--hp-card);
  border: 1px solid var(--hp-border);
  border-radius: 16px;
  box-shadow: var(--hp-shadow-1);
  overflow: hidden;
}

.panel-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 16px 20px;
  border-bottom: 1px solid var(--hp-border);

  &__title {
    display: flex;
    align-items: center;
    gap: 10px;
    font-size: 14.5px;
    font-weight: 700;
    color: var(--hp-foreground);
    margin: 0;
  }

  &__icon {
    display: flex;
    align-items: center;
    justify-content: center;
    width: 30px;
    height: 30px;
    border-radius: 9px;
    font-size: 15px;

    &--todo { color: #e8900f; background: #fdf3e3; }
    &--act { color: #0891b2; background: #e0f5f9; }
  }

  &__badge {
    font-size: 12px;
    font-weight: 700;
    color: #e9423a;
    background: #fdecec;
    padding: 2px 10px;
    border-radius: 999px;
  }
}

.panel-body {
  padding: 14px 20px 18px;
}

/* 待办列表 */
.todo-list {
  list-style: none;
  margin: 0;
  padding: 0;
  display: flex;
  flex-direction: column;
  gap: 8px;
}

.todo-item {
  position: relative;
  display: flex;
  align-items: center;
  gap: 12px;
  padding: 11px 14px 11px 16px;
  border-radius: 11px;
  background: #f8f9fc;
  border: 1px solid transparent;
  transition: all 0.25s;

  &::before {
    content: '';
    position: absolute;
    left: 0;
    top: 18%;
    bottom: 18%;
    width: 3px;
    border-radius: 2px;
    background: #d3d8e6;
    transition: background 0.25s;
  }

  &--high::before { background: #e9423a; }
  &--medium::before { background: #e8900f; }

  &:hover {
    background: #fff;
    border-color: var(--hp-border);
    box-shadow: var(--hp-shadow-1);
    transform: translateX(3px);
  }

  .todo-item__priority {
    flex-shrink: 0;
    font-size: 11px;
    font-weight: 700;
    padding: 2px 8px;
    border-radius: 6px;

    &.priority--high { color: #e9423a; background: #fdecec; }
    &.priority--medium { color: #e8900f; background: #fdf3e3; }
    &.priority--low { color: #2c8af5; background: #e7f1fe; }
  }

  .todo-item__text {
    flex: 1;
    min-width: 0;
    font-size: 13.5px;
    color: #2b3245;
    cursor: pointer;
    white-space: nowrap;
    overflow: hidden;
    text-overflow: ellipsis;

    &:hover { color: var(--hp-primary); }
  }

  .todo-item__right {
    display: flex;
    align-items: center;
    gap: 10px;
    flex-shrink: 0;
  }

  .todo-item__date {
    display: inline-flex;
    align-items: center;
    gap: 4px;
    font-size: 12px;
    color: var(--hp-muted-fg);
  }

  .todo-item__btn {
    display: flex;
    align-items: center;
    justify-content: center;
    width: 26px;
    height: 26px;
    border-radius: 50%;
    font-size: 12px;
    color: var(--hp-muted-fg);
    background: #eef0f6;
    border: none;
    cursor: pointer;
    transition: all 0.25s;

    &:hover {
      background: var(--hp-primary);
      color: #fff;
      transform: translateX(2px);
    }
  }
}

/* 动态列表 */
.activity-list {
  list-style: none;
  margin: 0;
  padding: 2px 0 0 6px;
  display: flex;
  flex-direction: column;
  position: relative;

  &::before {
    content: '';
    position: absolute;
    left: 21px;
    top: 22px;
    bottom: 22px;
    width: 1px;
    background: linear-gradient(180deg, var(--hp-border), transparent);
  }
}

.activity-item {
  position: relative;
  display: flex;
  align-items: flex-start;
  gap: 12px;
  padding: 8px 6px;
  border-radius: 10px;
  transition: background 0.22s;

  &.is-clickable {
    cursor: pointer;

    &:hover {
      background: #f4f6fb;

      .activity-item__text { color: var(--hp-primary); }
      .activity-item__arrow { opacity: 1; transform: translateX(0); }
    }
  }

  &__icon {
    position: relative;
    z-index: 1;
    display: flex;
    align-items: center;
    justify-content: center;
    width: 32px;
    height: 32px;
    border-radius: 10px;
    font-size: 15px;
    flex-shrink: 0;
  }

  &__content { min-width: 0; flex: 1; }

  &__text {
    margin: 0 0 3px;
    font-size: 13px;
    color: #2b3245;
    line-height: 1.45;
  }

  &__time {
    margin: 0;
    font-size: 12px;
    color: var(--hp-muted-fg);
  }

  &__arrow {
    align-self: center;
    font-size: 13px;
    color: var(--hp-primary);
    opacity: 0;
    transform: translateX(-6px);
    transition: all 0.25s;
  }
}

/* ========== 响应式 ========== */
@media (max-width: 1366px) {
  .pjm-kpi-ribbon { grid-template-columns: repeat(3, minmax(0, 1fr)); }
}

@media (max-width: 1200px) {
  .pjm-chart-row { grid-template-columns: 1fr; }
  .bottom-section { grid-template-columns: 1fr; }
}

@media (max-width: 900px) {
  .pjm-kpi-ribbon { grid-template-columns: repeat(2, minmax(0, 1fr)); }
}

@media (max-width: 640px) {
  .pjm-kpi-ribbon { grid-template-columns: 1fr; }
}
</style>

<style lang="scss">
/* 自定义模块弹窗（append-to-body，需全局样式） */
.home-layout-dialog {
  .layout-tip {
    display: flex;
    align-items: flex-start;
    gap: 8px;
    padding: 10px 14px;
    margin-bottom: 16px;
    border-radius: 10px;
    font-size: 13px;
    line-height: 1.6;
    color: #4f46e5;
    background: rgba(79, 70, 229, 0.07);
    border: 1px solid rgba(79, 70, 229, 0.18);

    .el-icon {
      flex-shrink: 0;
      margin-top: 3px;
      font-size: 15px;
    }
  }

  .layout-grid {
    display: grid;
    grid-template-columns: repeat(2, 1fr);
    gap: 10px;
  }

  .layout-item {
    display: flex;
    align-items: center;
    height: auto !important;
    margin-right: 0 !important;
    padding: 12px 14px;
    border: 1px solid #e4e7f1;
    border-radius: 12px;
    background: #f8f9fc;
    transition: all 0.22s;

    &:hover {
      border-color: #c7cdf5;
      background: #f3f4fe;
    }

    .el-checkbox__label {
      display: inline-flex;
      align-items: center;
      gap: 8px;
      font-size: 13.5px;
      color: #2b3245;
    }

    .layout-item__dot {
      width: 9px;
      height: 9px;
      border-radius: 3px;
      flex-shrink: 0;
    }

    .layout-item__count {
      font-size: 11.5px;
      color: #8a92a6;
    }
  }

  .layout-actions {
    display: flex;
    justify-content: flex-end;
    gap: 4px;
    margin-top: 12px;
  }
}
</style>
