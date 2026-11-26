<template>
  <div class="app-container">
    <el-card shadow="never">
      <template #header>
        <div class="panel-header"><span>经营流水报表</span>
          <span class="tip">销售过程流水时间轴查看；点客户名下钻客户对账单</span></div>
      </template>

      <!-- 筛选 -->
      <div class="filter-bar">
        <el-date-picker v-model="dateRange" type="daterange" range-separator="-" start-placeholder="开始日期" end-placeholder="结束日期" value-format="YYYY-MM-DD" style="width:280px" @change="loadFlow" />
        <el-select v-model="queryParams.billType" placeholder="单据类型" clearable style="width:140px" @change="loadFlow">
          <el-option label="销货清单" value="sale" /><el-option label="销售退货" value="sale_return" />
          <el-option label="销售换货" value="sale_exchange" />
          <el-option label="冲红" value="reverse" />
        </el-select>
        <el-input v-model="queryParams.keyword" placeholder="单据编号/往来单位" clearable style="width:200px" @keyup.enter="loadFlow" />
        <el-radio-group v-model="redFilter" size="small" @change="loadFlow">
          <el-radio-button value="all">含冲红</el-radio-button>
          <el-radio-button value="normal">仅正常</el-radio-button>
          <el-radio-button value="reverse">仅冲红</el-radio-button>
        </el-radio-group>
        <el-button type="primary" icon="Search" @click="loadFlow">查询</el-button>
        <el-button icon="Refresh" @click="resetQuery">重置</el-button>
      </div>

      <!-- 第一层：流水总览 -->
      <el-table v-loading="loading" :data="flowRows" border stripe max-height="520">
        <el-table-column prop="billDate" label="日期" width="160" align="center" />
        <el-table-column label="单据类型" width="130" align="center">
          <template #default="scope">
            <el-tag :type="typeTag(scope.row)" size="small">{{ scope.row.billType }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="billNo" label="单据编号" width="190"><template #default="s"><span class="mono">{{ s.row.billNo }}</span></template></el-table-column>
        <el-table-column label="客户名称" min-width="200">
          <template #default="s">
            <el-button v-if="s.row.partnerId" link type="primary" @click="drillCustomer(s.row)">{{ s.row.partnerName }}</el-button>
            <span v-else>{{ s.row.partnerName }}</span>
          </template>
        </el-table-column>
        <el-table-column label="金额" width="130" align="right">
          <template #default="s">
            <b :style="{ color: Number(s.row.amount) < 0 ? '#c0392b' : '#1a1a2e' }">{{ fmt(s.row.amount) }}</b>
          </template>
        </el-table-column>
        <el-table-column prop="operName" label="制单人" width="100" align="center" />
      </el-table>
    </el-card>

    <!-- 第二层：客户对账单 -->
    <el-dialog v-model="custOpen" width="960px" append-to-body class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><path d="M14 2v6h6"/><path d="M16 13H8"/><path d="M16 17H8"/><path d="M10 9H8"/>
            </svg>
          </div>
          <span class="rd-detail-header-title">客户对账单</span>
          <div class="rd-detail-header-sub">
            <span class="rd-detail-header-divider"></span>
            <span class="rd-detail-header-no">{{ drillName }}</span>
          </div>
        </div>
      </template>
      <div class="rd-card">
        <div class="rd-card-header">
          <div class="rd-card-title"><span class="rd-card-title-bar"></span>期间汇总</div>
        </div>
        <div class="rd-card-body">
          <div class="stat-row" v-if="custSummary">
            <div class="stat-item">
              <div class="stat-label">期间销售额</div>
              <div class="stat-value">￥{{ fmt(custSummary.salesAmount) }}</div>
            </div>
            <div class="stat-item">
              <div class="stat-label">退货额</div>
              <div class="stat-value stat-danger">￥{{ fmt(custSummary.returnAmount) }}</div>
            </div>
            <div class="stat-item">
              <div class="stat-label">净销售额</div>
              <div class="stat-value stat-success">￥{{ fmt(Number(custSummary.salesAmount || 0) - Number(custSummary.returnAmount || 0)) }}</div>
            </div>
            <div class="stat-item">
              <div class="stat-label">销货笔数</div>
              <div class="stat-value">{{ custSummary.billCount }}</div>
            </div>
          </div>
        </div>
      </div>
      <div class="rd-card">
        <div class="rd-card-header">
          <div class="rd-card-title"><span class="rd-card-title-bar"></span>流水明细</div>
          <div class="rd-card-actions"><span class="rd-count-tip">共 {{ custFlowRows.length }} 笔</span></div>
        </div>
        <div class="rd-card-body">
          <el-table :data="custFlowRows" border max-height="420" class="app-table">
            <el-table-column prop="billDate" label="日期" min-width="160" align="center" />
            <el-table-column prop="billType" label="类型" min-width="110" align="center" />
            <el-table-column prop="billNo" label="单据编号" min-width="200"><template #default="s"><span class="mono">{{ s.row.billNo }}</span></template></el-table-column>
            <el-table-column label="金额" min-width="130" align="right">
              <template #default="s"><b :style="{ color: Number(s.row.amount) < 0 ? '#c0392b' : '#1a1a2e' }">{{ fmt(s.row.amount) }}</b></template>
            </el-table-column>
            <el-table-column prop="operName" label="制单人" min-width="100" align="center" />
          </el-table>
        </div>
      </div>
      <template #footer>
        <div class="dialog-footer">
          <el-button type="primary" icon="Printer" @click="printStatement">打印对账单</el-button>
          <el-button @click="custOpen = false">取 消</el-button>
        </div>
      </template>
    </el-dialog>
  </div>
</template>

<script setup name="MkBillFlow">
import { flowList, customerFlow } from '@/api/mk/billFlow'

const loading = ref(false)
const flowRows = ref([])
const dateRange = ref([])
const redFilter = ref('all')
const queryParams = reactive({ billType: undefined, keyword: undefined })

const custOpen = ref(false); const custFlowRows = ref([]); const custSummary = ref(null)
const drillName = ref(''); const drillCustomerId = ref(null)

function fmt(v) { return v != null ? Number(v).toFixed(2) : '0.00' }
function typeTag(row) {
  const map = { 'sale': 'success', 'sale_return': 'warning', 'sale_exchange': 'primary', 'reverse': 'danger' }
  return map[row.bizGroup] || 'info'
}

function loadFlow() {
  loading.value = true
  const q = { billType: queryParams.billType, keyword: queryParams.keyword }
  if (redFilter.value && redFilter.value !== 'all') { q.redFilter = redFilter.value }
  if (dateRange.value && dateRange.value.length === 2) { q.beginDate = dateRange.value[0]; q.endDate = dateRange.value[1] }
  flowList(q).then(res => { flowRows.value = res.data || []; loading.value = false }).catch(() => loading.value = false)
}

function drillCustomer(row) {
  if (!row.partnerId) { return }
  drillName.value = row.partnerName
  drillCustomerId.value = row.partnerId
  const q = {}
  if (dateRange.value && dateRange.value.length === 2) { q.beginDate = dateRange.value[0]; q.endDate = dateRange.value[1] }
  customerFlow(row.partnerId, q).then(res => {
    custFlowRows.value = (res.data.flow || [])
    custSummary.value = res.data.summary
    custOpen.value = true
  })
}

function printStatement() {
  const rows = custFlowRows.value.map(r =>
    '<tr><td>' + r.billDate + '</td><td>' + r.billType + '</td><td>' + r.billNo + '</td><td style="text-align:right">' + fmt(r.amount) + '</td></tr>').join('')
  const s = custSummary.value || {}
  const w = window.open('', '_blank')
  w.document.write('<html><head><title>客户对账单</title><style>body{font-family:"Microsoft YaHei",sans-serif;padding:24px}h2{text-align:center}.sum{font-size:14px;margin-bottom:12px}table{width:100%;border-collapse:collapse;font-size:13px}th,td{border:1px solid #444;padding:5px 8px}th{background:#f0f0f0}</style></head><body><h2>客户对账单 —— ' + drillName.value + '</h2><div class="sum">期间销售额：¥' + fmt(s.salesAmount) + '　退货额：¥' + fmt(s.returnAmount) + '　净销售额：¥' + fmt(Number(s.salesAmount || 0) - Number(s.returnAmount || 0)) + '</div><table><tr><th>日期</th><th>类型</th><th>单据编号</th><th>金额</th></tr>' + rows + '</table></body></html>')
  w.document.close()
  w.print()
}

function resetQuery() { queryParams.billType = undefined; queryParams.keyword = undefined; dateRange.value = []; loadFlow() }
loadFlow()
</script>

<style scoped>
.panel-header { display: flex; justify-content: space-between; align-items: center; font-weight: bold; color: #1f4e79; }
.tip { font-size: 12px; color: #999; font-weight: normal; }
.filter-bar { display: flex; gap: 8px; margin-bottom: 12px; flex-wrap: wrap; }
.mono { font-family: Consolas, monospace; }

/* 弹窗汇总统计卡片 */
.stat-row { display: flex; gap: 12px; flex-wrap: wrap; }
.stat-item { flex: 1; min-width: 160px; background: linear-gradient(135deg, #f8fafc, #f1f5f9); border: 1px solid #e5e7eb; border-radius: 10px; padding: 14px 18px; }
.stat-label { font-size: 13px; color: #6b7280; margin-bottom: 6px; }
.stat-value { font-size: 20px; font-weight: 700; color: #1f4e79; font-family: Consolas, monospace; }
.stat-danger { color: #c0392b; }
.stat-success { color: #2e8b57; }

/* 弹窗卡片标题竖条与底部按钮 */
.rd-card-title-bar { display: inline-block; width: 4px; height: 16px; border-radius: 2px; background: #1f4e79; }
.rd-count-tip { font-size: 12px; color: #999; }
.dialog-footer { text-align: right; }
</style>
