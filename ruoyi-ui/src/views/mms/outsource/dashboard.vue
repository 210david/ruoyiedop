<template>
  <div class="app-container">
    <!-- 顶部操作栏 -->
    <div class="dash-header">
      <div>
        <span class="dash-header__title">委外统计分析</span>
        <span class="dash-header__desc">监控委外发出、回厂、损耗与结算全流程</span>
      </div>
      <div class="dash-header__right">
        <span class="text-muted" v-if="lastUpdate">最后更新：{{ lastUpdate }}</span>
        <el-button type="primary" icon="Refresh" size="small" @click="loadData" :loading="loading">刷新数据</el-button>
      </div>
    </div>

    <div v-loading="loading">
      <!-- KPI 概览卡片 -->
      <el-row :gutter="16" class="kpi-row">
        <el-col :xs="12" :sm="8" :md="4" :lg="4">
          <div class="kpi-card kpi-card--blue">
            <div class="kpi-card__icon"><el-icon size="28"><Document /></el-icon></div>
            <div class="kpi-card__body">
              <div class="kpi-card__value">{{ overview.total || 0 }}</div>
              <div class="kpi-card__label">委外单总数</div>
            </div>
          </div>
        </el-col>
        <el-col :xs="12" :sm="8" :md="4" :lg="4">
          <div class="kpi-card kpi-card--cyan">
            <div class="kpi-card__icon"><el-icon size="28"><Upload /></el-icon></div>
            <div class="kpi-card__body">
              <div class="kpi-card__value">{{ formatQty(overview.totalOutQty) }}</div>
              <div class="kpi-card__label">委外总数量</div>
            </div>
          </div>
        </el-col>
        <el-col :xs="12" :sm="8" :md="4" :lg="4">
          <div class="kpi-card kpi-card--green">
            <div class="kpi-card__icon"><el-icon size="28"><Download /></el-icon></div>
            <div class="kpi-card__body">
              <div class="kpi-card__value">{{ formatQty(overview.totalBackQty) }}</div>
              <div class="kpi-card__label">已回厂数量</div>
            </div>
          </div>
        </el-col>
        <el-col :xs="12" :sm="8" :md="4" :lg="4">
          <div class="kpi-card kpi-card--orange">
            <div class="kpi-card__icon"><el-icon size="28"><Van /></el-icon></div>
            <div class="kpi-card__body">
              <div class="kpi-card__value">{{ formatQty(overview.inTransitQty) }}</div>
              <div class="kpi-card__label">在途数量</div>
            </div>
          </div>
        </el-col>
        <el-col :xs="12" :sm="8" :md="4" :lg="4">
          <div class="kpi-card kpi-card--purple">
            <div class="kpi-card__icon"><el-icon size="28"><Coin /></el-icon></div>
            <div class="kpi-card__body">
              <div class="kpi-card__value">{{ formatQty(overview.totalSettledAmount) }}</div>
              <div class="kpi-card__label">已结算金额</div>
            </div>
          </div>
        </el-col>
        <el-col :xs="12" :sm="8" :md="4" :lg="4">
          <div class="kpi-card kpi-card--red">
            <div class="kpi-card__icon"><el-icon size="28"><AlarmClock /></el-icon></div>
            <div class="kpi-card__body">
              <div class="kpi-card__value">{{ overview.overdueCount || 0 }}</div>
              <div class="kpi-card__label">逾期未回厂</div>
            </div>
          </div>
        </el-col>
      </el-row>

      <!-- 比率统计卡片 -->
      <el-row :gutter="16" class="kpi-row">
        <el-col :xs="12" :sm="8" :md="6" :lg="6">
          <div class="amount-card amount-card--blue">
            <div class="amount-card__label">回厂率</div>
            <div class="amount-card__value">{{ overview.backRate || 0 }}%</div>
          </div>
        </el-col>
        <el-col :xs="12" :sm="8" :md="6" :lg="6">
          <div class="amount-card amount-card--orange">
            <div class="amount-card__label">平均逾期天数</div>
            <div class="amount-card__value">{{ overview.avgOverdueDays || 0 }} 天</div>
          </div>
        </el-col>
        <el-col :xs="12" :sm="8" :md="6" :lg="6">
          <div class="amount-card amount-card--cyan">
            <div class="amount-card__label">损耗总数量</div>
            <div class="amount-card__value">{{ formatQty(overview.totalLossQty) }}</div>
          </div>
        </el-col>
        <el-col :xs="12" :sm="8" :md="6" :lg="6">
          <div class="amount-card amount-card--green">
            <div class="amount-card__label">已结算单数</div>
            <div class="amount-card__value">{{ overview.settledAmountCount || 0 }} / {{ overview.total || 0 }}</div>
          </div>
        </el-col>
      </el-row>

      <!-- 图表区域 第一行 -->
      <el-row :gutter="16" class="chart-row">
        <el-col :xs="24" :lg="12">
          <div class="chart-panel">
            <div class="chart-panel__head">
              <span class="chart-panel__title">委外状态分布</span>
              <span class="chart-panel__desc">已外协 / 已回厂 / 已结算</span>
            </div>
            <div ref="statusChart" class="chart-panel__body"></div>
          </div>
        </el-col>
        <el-col :xs="24" :lg="12">
          <div class="chart-panel">
            <div class="chart-panel__head">
              <span class="chart-panel__title">委外月度趋势</span>
              <span class="chart-panel__desc">按月统计委外单数与数量</span>
            </div>
            <div ref="trendChart" class="chart-panel__body"></div>
          </div>
        </el-col>
      </el-row>

      <!-- 图表区域 第二行 -->
      <el-row :gutter="16" class="chart-row">
        <el-col :xs="24" :lg="12">
          <div class="chart-panel">
            <div class="chart-panel__head">
              <span class="chart-panel__title">供应商委外 TOP10</span>
              <span class="chart-panel__desc">按委外数量排名</span>
            </div>
            <div ref="supplierChart" class="chart-panel__body"></div>
          </div>
        </el-col>
        <el-col :xs="24" :lg="12">
          <div class="chart-panel">
            <div class="chart-panel__head">
              <span class="chart-panel__title">产品委外 TOP10</span>
              <span class="chart-panel__desc">按委外数量排名</span>
            </div>
            <div ref="productChart" class="chart-panel__body"></div>
          </div>
        </el-col>
      </el-row>

      <!-- 逾期未回厂列表 -->
      <el-row :gutter="16" class="chart-row">
        <el-col :span="24">
          <div class="chart-panel">
            <div class="chart-panel__head">
              <span class="chart-panel__title">逾期未回厂明细</span>
              <span class="chart-panel__desc">按逾期天数降序，最多显示10条</span>
            </div>
            <div class="chart-panel__body" style="padding: 0; height: auto;">
              <el-table :data="overview.overdueList || []" border stripe size="small" ref="tableRef" @header-dragend="onHeaderDragEnd">
                <el-table-column type="index" label="序号" width="70" align="center" />
                <el-table-column label="外协单号" align="center" prop="outsourceNo" :min-width="colWidth('outsourceNo', 150)" resizable />
                <el-table-column label="工单编号" align="center" prop="workOrderNo" :min-width="colWidth('workOrderNo', 140)" resizable />
                <el-table-column label="产品名称" align="center" prop="productName" :min-width="colWidth('productName', 120)" show-overflow-tooltip resizable />
                <el-table-column label="供应商" align="center" prop="supplierName" :min-width="colWidth('supplierName', 120)" show-overflow-tooltip resizable />
                <el-table-column label="委外数量" align="center" prop="outQty" :width="colWidth('outQty', 100)" resizable />
                <el-table-column label="计划回厂日期" align="center" prop="planBackDate" :width="colWidth('planBackDate', 120)" resizable />
                <el-table-column label="逾期天数" align="center" prop="overdueDays" :width="colWidth('overdueDays', 100)" resizable>
                  <template #default="scope">
                    <el-tag type="danger" size="small">{{ scope.row.overdueDays }} 天</el-tag>
                  </template>
                </el-table-column>
              </el-table>
            </div>
          </div>
        </el-col>
      </el-row>
    </div>
  </div>
</template>

<script setup name="MmsOutsourceDashboard">
import * as echarts from 'echarts'
import { Document, Upload, Download, Van, Coin, AlarmClock } from '@element-plus/icons-vue'
import { getOutsourceOverview, getOutsourceStatusDist, getOutsourceTrend, getOutsourceSupplierTop10, getOutsourceProductTop10 } from '@/api/mms/outsource'
import { useColumnResize } from '@/composables/useColumnResize'
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('mms_outsource_dashboard_index')


const loading = ref(true)
const lastUpdate = ref('')
const overview = ref({})

// 图表引用
const statusChart = ref(null)
const trendChart = ref(null)
const supplierChart = ref(null)
const productChart = ref(null)

// 图表实例
let statusInstance = null
let trendInstance = null
let supplierInstance = null
let productInstance = null

// 主题色
const isDark = computed(() => document.documentElement.classList.contains('dark'))
const chartTextColor = computed(() => isDark.value ? '#d0d0d0' : '#606266')
const chartSplitColor = computed(() => isDark.value ? '#434343' : '#eee')

/** 数量格式化 */
function formatQty(val) {
  if (!val) return '0'
  return Number(val).toLocaleString('zh-CN', { maximumFractionDigits: 2 })
}

/** 委外状态分布饼图 */
function renderStatus(data) {
  if (!statusChart.value) return
  const chartData = data.map(d => ({ name: d.name, value: d.count || 0 }))
  const colors = ['#409eff', '#67c23a', '#e6a23c']

  if (statusInstance) statusInstance.dispose()
  statusInstance = echarts.init(statusChart.value)
  statusInstance.setOption({
    tooltip: { trigger: 'item', formatter: '{b}: {c} ({d}%)' },
    legend: { bottom: 0, icon: 'circle', itemWidth: 8, itemHeight: 8, textStyle: { fontSize: 12, color: chartTextColor.value } },
    color: colors,
    series: [{
      type: 'pie',
      radius: ['40%', '65%'],
      center: ['50%', '42%'],
      avoidLabelOverlap: true,
      itemStyle: { borderRadius: 6, borderColor: '#fff', borderWidth: 2 },
      label: { show: false },
      emphasis: { label: { show: true, fontSize: 14, fontWeight: 'bold' } },
      data: chartData.length > 0 ? chartData : [{ name: '暂无数据', value: 1, itemStyle: { color: '#e0e0e0' } }]
    }]
  })
}

/** 委外月度趋势图 */
function renderTrend(data) {
  if (!trendChart.value) return
  const chartData = data.map(d => ({ date: d.date, count: d.orderCount || 0, qty: Number(d.outQty || 0) }))

  if (trendInstance) trendInstance.dispose()
  trendInstance = echarts.init(trendChart.value)
  trendInstance.setOption({
    tooltip: { trigger: 'axis' },
    legend: { data: ['委外单数', '委外数量'], bottom: 0, textStyle: { color: chartTextColor.value } },
    grid: { left: '3%', right: '4%', bottom: '12%', top: '5%', containLabel: true },
    xAxis: { type: 'category', data: chartData.map(d => d.date), axisLabel: { color: chartTextColor.value } },
    yAxis: { type: 'value', splitLine: { lineStyle: { color: chartSplitColor.value } }, axisLabel: { color: chartTextColor.value } },
    series: [
      { name: '委外单数', type: 'bar', barWidth: '35%', data: chartData.map(d => d.count), itemStyle: { color: '#409eff', borderRadius: [4, 4, 0, 0] } },
      { name: '委外数量', type: 'line', smooth: true, data: chartData.map(d => d.qty), itemStyle: { color: '#67c23a' }, lineStyle: { width: 3 }, areaStyle: { color: new echarts.graphic.LinearGradient(0, 0, 0, 1, [{ offset: 0, color: 'rgba(103,194,58,0.3)' }, { offset: 1, color: 'rgba(103,194,58,0.02)' }]) } }
    ]
  })
}

/** 供应商委外TOP10横向柱状图 */
function renderSupplier(data) {
  if (!supplierChart.value) return
  const chartData = data.slice().reverse().map(d => ({
    name: d.supplierName,
    qty: Number(d.outQty || 0),
    amount: Number(d.totalAmount || 0),
    count: d.orderCount || 0
  }))

  if (supplierInstance) supplierInstance.dispose()
  supplierInstance = echarts.init(supplierChart.value)
  supplierInstance.setOption({
    tooltip: { trigger: 'axis', axisPointer: { type: 'shadow' }, formatter: function(params) {
      const p = params[0]
      const item = chartData[p.dataIndex]
      return `${item.name}<br/>委外数量: ${formatQty(item.qty)}<br/>委外金额: ${formatQty(item.amount)}<br/>委外单数: ${item.count}`
    }},
    grid: { left: '3%', right: '8%', bottom: '3%', top: '5%', containLabel: true },
    xAxis: { type: 'value', axisLabel: { color: chartTextColor.value }, splitLine: { lineStyle: { type: 'dashed', color: chartSplitColor.value } } },
    yAxis: { type: 'category', data: chartData.map(d => d.name), axisLine: { show: false }, axisTick: { show: false }, axisLabel: { color: chartTextColor.value, width: 120, overflow: 'truncate' } },
    series: [{
      type: 'bar',
      barWidth: '55%',
      data: chartData.map(d => ({
        value: d.qty,
        itemStyle: {
          color: new echarts.graphic.LinearGradient(0, 0, 1, 0, [
            { offset: 0, color: '#13c2c2cc' },
            { offset: 1, color: '#13c2c2' }
          ]),
          borderRadius: [0, 6, 6, 0]
        }
      })),
      label: { show: true, position: 'right', formatter: function(p) { return formatQty(p.value) }, fontSize: 12, color: chartTextColor.value }
    }]
  })
}

/** 产品委外TOP10横向柱状图 */
function renderProduct(data) {
  if (!productChart.value) return
  const chartData = data.slice().reverse().map(d => ({
    name: d.productName || d.productCode,
    code: d.productCode,
    qty: Number(d.outQty || 0)
  }))

  if (productInstance) productInstance.dispose()
  productInstance = echarts.init(productChart.value)
  productInstance.setOption({
    tooltip: { trigger: 'axis', axisPointer: { type: 'shadow' }, formatter: function(params) {
      const p = params[0]
      const item = chartData[p.dataIndex]
      return `${item.name}<br/>委外数量: ${formatQty(item.qty)}`
    }},
    grid: { left: '3%', right: '8%', bottom: '3%', top: '5%', containLabel: true },
    xAxis: { type: 'value', axisLabel: { color: chartTextColor.value }, splitLine: { lineStyle: { type: 'dashed', color: chartSplitColor.value } } },
    yAxis: { type: 'category', data: chartData.map(d => d.name), axisLine: { show: false }, axisTick: { show: false }, axisLabel: { color: chartTextColor.value, width: 120, overflow: 'truncate' } },
    series: [{
      type: 'bar',
      barWidth: '55%',
      data: chartData.map(d => ({
        value: d.qty,
        itemStyle: {
          color: new echarts.graphic.LinearGradient(0, 0, 1, 0, [
            { offset: 0, color: '#409effcc' },
            { offset: 1, color: '#409eff' }
          ]),
          borderRadius: [0, 6, 6, 0]
        }
      })),
      label: { show: true, position: 'right', formatter: function(p) { return formatQty(p.value) }, fontSize: 12, color: chartTextColor.value }
    }]
  })
}

/** 窗口自适应 */
function handleResize() {
  statusInstance && statusInstance.resize()
  trendInstance && trendInstance.resize()
  supplierInstance && supplierInstance.resize()
  productInstance && productInstance.resize()
}

/** 加载所有数据 */
function loadData() {
  loading.value = true
  Promise.all([
    getOutsourceOverview(),
    getOutsourceStatusDist(),
    getOutsourceTrend(),
    getOutsourceSupplierTop10(),
    getOutsourceProductTop10()
  ]).then(([ovRes, statusRes, trendRes, supplierRes, productRes]) => {
    overview.value = ovRes.data || {}
    loading.value = false
    applySavedWidths()
    lastUpdate.value = new Date().toLocaleTimeString('zh-CN', { hour: '2-digit', minute: '2-digit', second: '2-digit' })
    nextTick(() => {
      renderStatus(statusRes.data || [])
      renderTrend(trendRes.data || [])
      renderSupplier(supplierRes.data || [])
      renderProduct(productRes.data || [])
    })
  }).catch(() => {
    loading.value = false
    applySavedWidths()
  })
}

/** 监听暗色模式切换 */
watch(isDark, () => {
  if (!loading.value) {
    nextTick(() => {
      getOutsourceStatusDist().then(res => renderStatus(res.data || []))
      getOutsourceTrend().then(res => renderTrend(res.data || []))
      getOutsourceSupplierTop10().then(res => renderSupplier(res.data || []))
      getOutsourceProductTop10().then(res => renderProduct(res.data || []))
    })
  }
})

onMounted(() => {
  loadData()
  window.addEventListener('resize', handleResize)
})

onBeforeUnmount(() => {
  window.removeEventListener('resize', handleResize)
  statusInstance && statusInstance.dispose()
  trendInstance && trendInstance.dispose()
  supplierInstance && supplierInstance.dispose()
  productInstance && productInstance.dispose()
})
</script>

<style scoped>
.dash-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 20px;
}
.dash-header__title {
  font-size: 20px;
  font-weight: 700;
  color: #303133;
}
.dash-header__desc {
  font-size: 13px;
  color: #909399;
  margin-left: 12px;
}
.dash-header__right {
  display: flex;
  align-items: center;
  gap: 12px;
}
.text-muted {
  color: #909399;
  font-size: 13px;
}

.kpi-row {
  margin-bottom: 16px;
}
.kpi-card {
  display: flex;
  align-items: center;
  padding: 20px;
  border-radius: 10px;
  color: #fff;
  margin-bottom: 10px;
  box-shadow: 0 2px 8px rgba(0, 0, 0, 0.08);
}
.kpi-card--blue { background: linear-gradient(135deg, #409eff, #66b1ff); }
.kpi-card--green { background: linear-gradient(135deg, #67c23a, #85ce61); }
.kpi-card--orange { background: linear-gradient(135deg, #e6a23c, #f0c78a); }
.kpi-card--cyan { background: linear-gradient(135deg, #13c2c2, #5cdbd3); }
.kpi-card--purple { background: linear-gradient(135deg, #722ed1, #9254de); }
.kpi-card--red { background: linear-gradient(135deg, #f56c6c, #f89898); }
.kpi-card__icon {
  margin-right: 16px;
  opacity: 0.85;
}
.kpi-card__value {
  font-size: 28px;
  font-weight: 700;
  line-height: 1.2;
}
.kpi-card__label {
  font-size: 13px;
  opacity: 0.85;
  margin-top: 4px;
}

.amount-card {
  padding: 20px;
  border-radius: 10px;
  margin-bottom: 10px;
  border-left: 4px solid;
  background: #fff;
  box-shadow: 0 2px 8px rgba(0, 0, 0, 0.06);
}
.amount-card--blue { border-left-color: #409eff; }
.amount-card--green { border-left-color: #67c23a; }
.amount-card--orange { border-left-color: #e6a23c; }
.amount-card--cyan { border-left-color: #13c2c2; }
.amount-card__label {
  font-size: 14px;
  color: #909399;
  margin-bottom: 8px;
}
.amount-card__value {
  font-size: 24px;
  font-weight: 700;
  color: #303133;
}

.chart-row {
  margin-bottom: 16px;
}
.chart-panel {
  background: #fff;
  border-radius: 10px;
  padding: 16px;
  box-shadow: 0 2px 8px rgba(0, 0, 0, 0.06);
  margin-bottom: 10px;
}
.chart-panel__head {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 12px;
  padding-bottom: 8px;
  border-bottom: 1px solid #f0f0f0;
}
.chart-panel__title {
  font-size: 15px;
  font-weight: 600;
  color: #303133;
}
.chart-panel__desc {
  font-size: 12px;
  color: #909399;
}
.chart-panel__body {
  height: 320px;
  width: 100%;
}

/* 暗色模式 */
html.dark .amount-card {
  background: var(--el-bg-color-overlay);
  box-shadow: 0 2px 8px rgba(0, 0, 0, 0.3);
}
html.dark .amount-card__label {
  color: var(--el-text-color-secondary);
}
html.dark .amount-card__value {
  color: var(--el-text-color-primary);
}
html.dark .chart-panel {
  background: var(--el-bg-color-overlay);
  box-shadow: 0 2px 8px rgba(0, 0, 0, 0.3);
}
html.dark .chart-panel__title {
  color: var(--el-text-color-primary);
}
html.dark .dash-header__title {
  color: var(--el-text-color-primary);
}

/* 响应式 */
@media (max-width: 768px) {
  .dash-header {
    flex-direction: column;
    gap: 10px;
    align-items: flex-start;
  }
}
</style>
