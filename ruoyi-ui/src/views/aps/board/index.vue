<template>
  <div class="app-container aps-board-page">
    <!-- 顶部标题栏 -->
    <div class="dash-header">
      <div>
        <span class="dash-header__title">生产进度看板</span>
        <span class="dash-header__desc">计划排程全流程可视化：需求 → 计划 → 工单 → 完工</span>
      </div>
      <div class="dash-header__right">
        <span class="text-muted" v-if="lastUpdate">最后更新：{{ lastUpdate }}</span>
        <el-button type="primary" icon="Refresh" size="small" @click="loadBoard" :loading="loading">刷新数据</el-button>
      </div>
    </div>

    <div v-loading="loading">
      <!-- KPI 概览卡片 -->
      <el-row :gutter="12" class="kpi-row">
        <el-col v-for="card in statCards" :key="card.label" :xs="12" :sm="8" :md="4" :lg="4">
          <div class="kpi-card" :class="card.cls">
            <div class="kpi-card__icon"><el-icon size="26"><component :is="card.icon" /></el-icon></div>
            <div class="kpi-card__body">
              <div class="kpi-card__value">{{ card.value }}</div>
              <div class="kpi-card__label">{{ card.label }}</div>
            </div>
          </div>
        </el-col>
      </el-row>

      <!-- 图表区：漏斗 + 产品完成率 -->
      <el-row :gutter="12" class="chart-row">
        <el-col :xs="24" :md="8">
          <div class="surface chart-card">
            <div class="chart-card__title"><span class="glyph"></span>生产流转漏斗</div>
            <div ref="funnelChart" class="chart-box"></div>
          </div>
        </el-col>
        <el-col :xs="24" :md="8">
          <div class="surface chart-card">
            <div class="chart-card__title"><span class="glyph"></span>产品完成率 Top5</div>
            <div ref="productChart" class="chart-box"></div>
          </div>
        </el-col>
        <el-col :xs="24" :md="8">
          <div class="surface chart-card">
            <div class="chart-card__title"><span class="glyph"></span>工单状态分布</div>
            <div ref="statusChart" class="chart-box"></div>
          </div>
        </el-col>
      </el-row>

      <!-- 计划时间轴（甘特） + 预警 -->
      <el-row :gutter="12" class="chart-row">
        <el-col :xs="24" :md="16">
          <div class="surface chart-card">
            <div class="chart-card__title"><span class="glyph"></span>工单计划时间轴
              <el-tag v-if="chartData.gantt && chartData.gantt.length" size="small" type="info" effect="plain" style="margin-left:8px">{{ chartData.gantt.length }} 条</el-tag>
            </div>
            <div ref="ganttChart" class="chart-box chart-box--gantt" v-show="chartData.gantt && chartData.gantt.length"></div>
            <el-empty v-if="chartData.gantt && !chartData.gantt.length" description="暂无已排期工单" :image-size="60" />
          </div>
        </el-col>
        <el-col :xs="24" :md="8">
          <div class="surface chart-card">
            <div class="chart-card__title"><span class="glyph"></span>风险预警</div>
            <div class="alarm-list" v-if="chartData.alarms && chartData.alarms.length">
              <div v-for="(a, i) in chartData.alarms" :key="i" class="alarm-item" :class="'alarm-item--' + a.level">
                <el-icon><component :is="a.level === 'danger' ? 'WarningFilled' : 'Bell'" /></el-icon>
                <div class="alarm-item__body">
                  <div class="alarm-item__title">{{ a.title }}</div>
                  <div class="alarm-item__detail">{{ a.detail }}</div>
                </div>
              </div>
            </div>
            <el-empty v-else description="暂无风险预警" :image-size="60" />
          </div>
        </el-col>
      </el-row>

      <!-- 计划进度表 -->
      <div class="surface">
        <div class="table-head">
          <div class="chart-card__title"><span class="glyph"></span>计划进度（订单/计划维度）</div>
        </div>
        <div class="filter-bar">
          <div class="field"><div class="control">
              <el-input v-model="query.planNo" placeholder="计划编号" clearable @keyup.enter="loadBoard">
                <template #prefix><el-icon><Search /></el-icon></template>
              </el-input>
            </div>
          </div>
          <div class="field"><div class="control">
              <el-input v-model="query.orderNo" placeholder="订单号" clearable @keyup.enter="loadBoard">
                <template #prefix><el-icon><Search /></el-icon></template>
              </el-input>
            </div>
          </div>
          <div class="field"><div class="control">
              <el-select v-model="query.isExport" placeholder="订单类型" clearable style="width: 100%" @change="loadBoard">
                <el-option label="出口订单" value="1" /><el-option label="国内订单" value="0" />
              </el-select>
            </div>
          </div>
        </div>
        <div class="filter-actions">
          <div class="filter-info"><el-icon><Filter /></el-icon> 支持回车快速搜索</div>
          <div class="filter-buttons">
            <el-button icon="RefreshLeft" @click="resetQuery">重置</el-button>
            <el-button type="primary" icon="Search" @click="loadBoard">查询</el-button>
          </div>
        </div>
        <div class="table-wrap">
          <el-table v-loading="loading" :data="planRows" border class="app-table">
            <el-table-column type="index" label="序号" width="60" align="center" />
            <el-table-column label="计划编号" prop="plan_no" width="170">
              <template #default="scope"><span class="col-mono">{{ scope.row.plan_no }}</span></template>
            </el-table-column>
            <el-table-column label="订单号" prop="order_no" width="150">
              <template #default="scope"><span class="col-mono">{{ scope.row.order_no || '-' }}</span><el-tag v-if="scope.row.is_export === '1'" size="small" type="warning" style="margin-left:4px">出口</el-tag></template>
            </el-table-column>
            <el-table-column label="产品" min-width="160" show-overflow-tooltip>
              <template #default="scope">{{ scope.row.product_name }}（{{ scope.row.product_code }}）</template>
            </el-table-column>
            <el-table-column label="计划数量" prop="plan_qty" width="95" align="right" />
            <el-table-column label="工单数" prop="woCount" width="80" align="center" />
            <el-table-column label="已完成" prop="finishQty" width="95" align="right" />
            <el-table-column label="完成进度" width="200">
              <template #default="scope">
                <div class="progress-cell">
                  <el-progress :percentage="Number(scope.row.progressRate) || 0" :stroke-width="8" :show-text="false" />
                  <span class="progress-num">{{ scope.row.progressRate }}%</span>
                </div>
              </template>
            </el-table-column>
            <el-table-column label="计划完工" width="110" align="center">
              <template #default="scope">{{ (scope.row.plan_finish || '-').substring(0, 10) }}</template>
            </el-table-column>
            <el-table-column label="计划状态" width="100" align="center">
              <template #default="scope">
                <span class="badge" :class="planBadge(scope.row.plan_status)"><span class="dot"></span>{{ planStatusLabel(scope.row.plan_status) }}</span>
              </template>
            </el-table-column>
          </el-table>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup name="ApsBoard">
import * as echarts from 'echarts'
import { boardOverview, planProgress, boardChartData } from '@/api/aps/index'
import { Search, Filter, Tickets, Calendar, Clock, CircleCheck, WarningFilled, Bell, Box, TrendCharts } from '@element-plus/icons-vue'

const { proxy } = getCurrentInstance()
const { aps_plan_status } = proxy.useDict('aps_plan_status')

const loading = ref(false)
const overview = ref({})
const chartData = ref({})
const planRows = ref([])
const query = ref({ planNo: undefined, orderNo: undefined, isExport: undefined })
const lastUpdate = ref('')

const funnelChart = ref(null)
const productChart = ref(null)
const statusChart = ref(null)
const ganttChart = ref(null)
let funnelInstance = null
let productInstance = null
let statusInstance = null
let ganttInstance = null

const statCards = computed(() => [
  { label: '待排产需求', value: overview.value.pendingDemandCount ?? 0, cls: 'kpi-card--orange', icon: Box },
  { label: '工单总数', value: overview.value.woTotal ?? 0, cls: 'kpi-card--blue', icon: Tickets },
  { label: '执行中', value: overview.value.woStatusCount?.['1'] ?? 0, cls: 'kpi-card--cyan', icon: Clock },
  { label: '已完成', value: overview.value.woStatusCount?.['2'] ?? 0, cls: 'kpi-card--green', icon: CircleCheck },
  { label: '逾期未完', value: overview.value.woOverdue ?? 0, cls: 'kpi-card--red', icon: WarningFilled },
  { label: '累计完成/计划', value: `${overview.value.woFinishQty ?? 0} / ${overview.value.woPlanQty ?? 0}`, cls: 'kpi-card--purple', icon: TrendCharts }
])

function planStatusLabel(v) { const item = aps_plan_status.value.find(d => d.value == v); return item ? item.label : '-' }
function planBadge(v) { const item = aps_plan_status.value.find(d => d.value == v); const map = { 'info': 'gray', 'success': 'green', 'danger': 'red', 'warning': 'amber', 'primary': 'blue' }; return map[item ? item.listClass : ''] || 'gray' }

function resetQuery() {
  query.value.planNo = undefined
  query.value.orderNo = undefined
  query.value.isExport = undefined
  loadBoard()
}

function loadBoard() {
  loading.value = true
  boardOverview().then(res => { overview.value = res.data || {} }).finally(() => {})
  boardChartData().then(res => {
    chartData.value = res.data || {}
    renderCharts()
  })
  planProgress(query.value).then(res => { planRows.value = res.data || [] })
  loading.value = false
  lastUpdate.value = new Date().toLocaleString('zh-CN', { hour12: false })
}

const WO_STATUS_MAP = { '0': { label: '已下发', color: '#3b82f6' }, '1': { label: '执行中', color: '#f59e0b' }, '2': { label: '已完成', color: '#10b981' }, '3': { label: '已关闭', color: '#64748b' }, '4': { label: '已作废', color: '#ef4444' } }

function renderCharts() {
  nextTick(() => { renderFunnel(); renderProduct(); renderStatus(); renderGantt() })
}

function renderFunnel() {
  if (!funnelChart.value) return
  funnelInstance = funnelInstance || echarts.init(funnelChart.value)
  const f = chartData.value.funnel || []
  funnelInstance.setOption({
    tooltip: { trigger: 'item', formatter: p => `${p.name}<br/>单据数：${p.data.count ?? '-'}<br/>数量：${p.data.qty ?? '-'}` },
    legend: { bottom: 0, itemWidth: 12, itemHeight: 8, textStyle: { fontSize: 12 } },
    series: [{
      type: 'funnel', left: '10%', width: '80%', top: 10, bottom: 40,
      sort: 'descending', gap: 4, minSize: '18%',
      label: { show: true, position: 'inside', formatter: '{b}' },
      itemStyle: { borderRadius: 4, borderColor: '#fff', borderWidth: 1 },
      data: f.map((s, i) => ({ name: s.name, value: Number(s.qty) || 0, count: s.count, qty: s.qty, itemStyle: { color: ['#f59e0b', '#3b82f6', '#8b5cf6', '#10b981'][i % 4] } }))
    }]
  }, true)
}

function renderProduct() {
  if (!productChart.value) return
  productInstance = productInstance || echarts.init(productChart.value)
  const rows = (chartData.value.productRates || []).slice().reverse()
  productInstance.setOption({
    tooltip: { trigger: 'axis', axisPointer: { type: 'shadow' }, formatter: p => { const d = p[0]; return `${d.name}<br/>完成率：<b>${d.value}%</b><br/>完成/计划：${d.data.finish}/${d.data.plan}` } },
    grid: { left: 8, right: 40, top: 12, bottom: 8, containLabel: true },
    xAxis: { type: 'value', max: 100, axisLabel: { formatter: '{value}%' } },
    yAxis: { type: 'category', data: rows.map(r => r.product), axisLabel: { width: 80, overflow: 'truncate' } },
    series: [{
      type: 'bar', barWidth: 14, label: { show: true, position: 'right', formatter: '{c}%' },
      itemStyle: { borderRadius: 7, color: new echarts.graphic.LinearGradient(0, 0, 1, 0, [{ offset: 0, color: '#3b82f6' }, { offset: 1, color: '#10b981' }]) },
      data: rows.map(r => ({ value: Number(r.rate) || 0, plan: r.planQty, finish: r.finishQty }))
    }]
  }, true)
}

function renderStatus() {
  if (!statusChart.value) return
  statusInstance = statusInstance || echarts.init(statusChart.value)
  const cnt = chartData.value.woStatusCount || {}
  const data = Object.keys(cnt).map(k => ({ name: (WO_STATUS_MAP[k] || { label: k }).label, value: cnt[k], itemStyle: { color: (WO_STATUS_MAP[k] || { color: '#94a3b8' }).color } }))
  statusInstance.setOption({
    tooltip: { trigger: 'item', formatter: '{b}：{c}（{d}%）' },
    legend: { bottom: 0, itemWidth: 12, itemHeight: 8, textStyle: { fontSize: 12 } },
    series: [{
      type: 'pie', radius: ['42%', '68%'], center: ['50%', '44%'],
      label: { show: true, formatter: '{b}\n{c}', fontSize: 11 },
      itemStyle: { borderRadius: 4, borderColor: '#fff', borderWidth: 2 },
      data
    }]
  }, true)
}

function renderGantt() {
  if (!ganttChart.value || !chartData.value.gantt || !chartData.value.gantt.length) return
  ganttInstance = ganttInstance || echarts.init(ganttChart.value)
  const bars = chartData.value.gantt
  const names = bars.map(b => b.name)
  const statusColor = { '0': '#94a3b8', '1': '#f59e0b', '2': '#10b981' }
  ganttInstance.setOption({
    tooltip: {
      formatter: p => {
        const b = bars[p.dataIndex]
        return `<b>${b.name}</b>（${b.product || ''}）<br/>所属计划：${b.planNo || '-'}<br/>排期：${b.start} ~ ${b.end}<br/>完成率：<b>${b.rate}%</b>${b.overdue ? '<br/><span style="color:#ef4444">⚠ 已逾期未完</span>' : ''}`
      }
    },
    grid: { left: 8, right: 30, top: 10, bottom: 30, containLabel: true },
    xAxis: { type: 'time', axisLabel: { formatter: '{MM}-{dd}' } },
    yAxis: { type: 'category', inverse: true, data: names, axisLabel: { fontSize: 11 }, axisTick: { show: false } },
    series: [{
      type: 'custom',
      renderItem: (params, api) => {
        const start = api.coord([bars[params.dataIndex].start, params.dataIndex])
        const end = api.coord([bars[params.dataIndex].end, params.dataIndex])
        const height = api.size([0, 1])[1] * 0.5
        const rectShape = echarts.graphic.clipRectByRect({
          x: start[0], y: start[1] - height / 2, width: Math.max(end[0] - start[0], 3), height
        }, { x: params.coordSys.x, y: params.coordSys.y, width: params.coordSys.width, height: params.coordSys.height })
        if (!rectShape) return null
        const b = bars[params.dataIndex]
        return {
          type: 'rect', shape: rectShape,
          style: { fill: b.overdue ? '#ef4444' : (statusColor[b.status] || '#94a3b8'), borderRadius: 3 }
        }
      },
      data: bars.map(b => [b.start, b.name])
    }]
  }, true)
}

onMounted(() => {
  window.addEventListener('resize', () => {
    funnelInstance && funnelInstance.resize()
    productInstance && productInstance.resize()
    statusInstance && statusInstance.resize()
    ganttInstance && ganttInstance.resize()
  })
})

onBeforeUnmount(() => {
  funnelInstance && funnelInstance.dispose()
  productInstance && productInstance.dispose()
  statusInstance && statusInstance.dispose()
  ganttInstance && ganttInstance.dispose()
})

loadBoard()
</script>

<style scoped>
@import '../aps-page.css';
/* ===== 大屏头部 ===== */
.dash-header { display: flex; align-items: center; justify-content: space-between; margin-bottom: 12px; }
.dash-header__title { font-size: 18px; font-weight: 700; color: var(--ink-900); margin-right: 10px; }
.dash-header__desc { font-size: 13px; color: var(--ink-500); }
.dash-header__right { display: flex; align-items: center; gap: 10px; }
.text-muted { font-size: 12px; color: var(--ink-400); }

/* ===== KPI 卡片（对齐生产运营看板风格） ===== */
.kpi-row { margin-bottom: 4px; }
.kpi-card { display: flex; align-items: center; padding: 16px 18px; border-radius: 10px; color: #fff; margin-bottom: 10px; box-shadow: 0 2px 8px rgba(0,0,0,.08); }
.kpi-card__icon { margin-right: 12px; opacity: .9; }
.kpi-card__value { font-size: 22px; font-weight: 700; line-height: 1.1; font-feature-settings: "tnum" 1; }
.kpi-card__label { font-size: 12px; opacity: .85; margin-top: 3px; }
.kpi-card--blue { background: linear-gradient(135deg, #3b82f6, #66b1ff); }
.kpi-card--green { background: linear-gradient(135deg, #10b981, #4ade80); }
.kpi-card--orange { background: linear-gradient(135deg, #f59e0b, #fbbf24); }
.kpi-card--cyan { background: linear-gradient(135deg, #13c2c2, #5cdbd3); }
.kpi-card--purple { background: linear-gradient(135deg, #722ed1, #9254de); }
.kpi-card--red { background: linear-gradient(135deg, #ef4444, #f87171); }

/* ===== 图表卡 ===== */
.chart-row { margin-bottom: 4px; }
.chart-card { padding: 14px 16px 10px; margin-bottom: 10px; }
.chart-card__title { display: flex; align-items: center; gap: 8px; font-size: 14px; font-weight: 600; color: var(--ink-700); margin-bottom: 8px; }
.chart-card__title .glyph { width: 4px; height: 14px; background: var(--brand-600); border-radius: 2px; }
.chart-box { height: 240px; }
.chart-box--gantt { height: 280px; }

/* ===== 预警列表 ===== */
.alarm-list { display: flex; flex-direction: column; gap: 8px; max-height: 280px; overflow-y: auto; }
.alarm-item { display: flex; align-items: flex-start; gap: 8px; padding: 10px 12px; border-radius: var(--r-md); border: 1px solid; }
.alarm-item--danger { background: var(--red-50); border-color: #fecaca; color: var(--red-700); }
.alarm-item--warning { background: var(--amber-50); border-color: #fde68a; color: #92400e; }
.alarm-item__body { flex: 1; min-width: 0; }
.alarm-item__title { font-size: 13px; font-weight: 600; }
.alarm-item__detail { font-size: 12px; opacity: .8; margin-top: 2px; }

/* ===== 计划进度表 ===== */
.table-head { padding: 14px 16px 0; }
.filter-bar { display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); gap: 12px 16px; padding: 10px 16px 0; }
.filter-actions { display: flex; align-items: center; justify-content: space-between; margin: 12px 16px; padding-top: 12px; border-top: 1px dashed var(--ink-200); }
.filter-info { font-size: 13px; color: var(--ink-500); display: flex; align-items: center; gap: 6px; }
.filter-buttons { display: flex; gap: 8px; }
@media (max-width: 1100px) { .filter-bar { grid-template-columns: repeat(2, 1fr); } }
</style>
