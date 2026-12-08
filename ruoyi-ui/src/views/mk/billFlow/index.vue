<template>
  <div class="app-container">
    <el-card shadow="never">
      <template #header>
        <div class="panel-header"><span>经营流水报表</span>
          <span class="tip">进销过程流水时间轴查看；点单据编号打开原单，点客户/供应商名下钻往来对账</span></div>
      </template>

      <!-- 筛选 -->
      <div class="filter-bar">
        <el-date-picker v-model="dateRange" type="daterange" range-separator="-" start-placeholder="日期起" end-placeholder="日期止" value-format="YYYY-MM-DD" style="width:280px" @change="reload" />
        <el-select v-model="queryParams.billType" placeholder="单据类型" clearable style="width:140px" @change="reload">
          <el-option label="销货清单" value="sale" /><el-option label="销售退货" value="sale_return" />
          <el-option label="销售换货" value="sale_exchange" />
          <el-option label="冲红" value="reverse" />
        </el-select>
        <el-input v-model="queryParams.keyword" placeholder="单据编号/往来单位" clearable style="width:200px" @keyup.enter="reload" />
        <el-input v-model="queryParams.goods" placeholder="商品名称" clearable style="width:180px" @keyup.enter="reload" />
        <el-radio-group v-model="redFilter" size="small" @change="reload">
          <el-radio-button value="all">含冲红</el-radio-button>
          <el-radio-button value="normal">仅正常</el-radio-button>
          <el-radio-button value="reverse">仅冲红</el-radio-button>
        </el-radio-group>
        <el-button type="primary" icon="Search" @click="reload">查询</el-button>
        <el-button icon="Refresh" @click="resetQuery">重置</el-button>
        <el-button type="warning" plain icon="Download" :title="selectedNos.length ? `导出已勾选的 ${selectedNos.length} 条` : '未勾选时导出全部筛选结果'" @click="handleExport">导出{{ selectedNos.length ? '选中(' + selectedNos.length + ')' : '' }}</el-button>
      </div>

      <!-- 第一层：流水总览 -->
      <el-table ref="flowTable" v-loading="loading" :data="flowRows" border stripe max-height="520" :default-sort="{ prop: 'billDate', order: 'descending' }" @selection-change="handleSelectionChange" @sort-change="handleSortChange" @header-dragend="onHeaderDragEnd">
        <el-table-column type="selection" width="50" align="center" />
        <el-table-column type="index" label="序号" width="60" align="center" :index="indexMethod" />
        <el-table-column prop="billDate" label="日期" :min-width="colWidth('billDate', 160)" align="center" sortable="custom" resizable>
          <template #default="s">{{ fmtDate(s.row.billDate) }}</template>
        </el-table-column>
        <el-table-column prop="billType" label="单据类型" :min-width="colWidth('billType', 130)" align="center" sortable="custom" resizable>
          <template #default="scope">
            <el-tag :type="typeTag(scope.row)" size="small">{{ scope.row.billType }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="billNo" label="单据编号" :min-width="colWidth('billNo', 190)" sortable="custom" resizable>
          <template #default="s">
            <el-button v-if="billRoute(s.row)" link type="primary" class="drill-link" :title="'查看原单：' + s.row.targetNo" @click="drillBill(s.row)">
              <span class="mono">{{ s.row.billNo }}</span>
            </el-button>
            <span v-else class="mono">{{ s.row.billNo }}</span>
          </template>
        </el-table-column>
        <el-table-column prop="partnerName" label="往来单位" :min-width="colWidth('partnerName', 200)" sortable="custom" resizable>
          <template #default="s">
            <el-button v-if="s.row.partnerId" link type="primary" class="drill-link" title="查看该客户期间对账单" @click="drillCustomer(s.row)">{{ s.row.partnerName }}</el-button>
            <span v-else>{{ s.row.partnerName }}</span>
          </template>
        </el-table-column>
        <el-table-column prop="goods" label="商品" :min-width="colWidth('goods', 260)" show-overflow-tooltip sortable="custom" resizable>
          <template #default="s">{{ s.row.goods || '-' }}</template>
        </el-table-column>
        <el-table-column prop="amount" label="金额" :min-width="colWidth('amount', 130)" align="right" sortable="custom" resizable>
          <template #default="s">
            <b :style="{ color: Number(s.row.amount) < 0 ? '#c0392b' : '#1a1a2e' }">{{ fmt(s.row.amount) }}</b>
          </template>
        </el-table-column>
        <el-table-column prop="operName" label="制单人" :width="colWidth('operName', 100)" align="center" sortable="custom" resizable />
      </el-table>

      <el-pagination
        v-model:current-page="queryParams.pageNum"
        v-model:page-size="queryParams.pageSize"
        :total="total"
        :page-sizes="[10, 20, 50, 100]"
        layout="total, sizes, prev, pager, next, jumper"
        @size-change="handleSizeChange"
        @current-change="loadFlow"
        style="margin-top: 12px; justify-content: flex-end" />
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
            <span class="rd-detail-header-divider"></span>
            <span class="rd-detail-header-no">{{ drillPeriod }}</span>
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
              <div class="stat-label">换货差额</div>
              <div class="stat-value" :class="Number(custSummary.exchangeAmount || 0) < 0 ? 'stat-danger' : 'stat-warn'">￥{{ fmt(custSummary.exchangeAmount) }}</div>
              <div class="stat-sub">正数应收 · 负数应退</div>
            </div>
            <div class="stat-item">
              <div class="stat-label">净销售额</div>
              <div class="stat-value stat-success">￥{{ fmt(Number(custSummary.salesAmount || 0) - Number(custSummary.returnAmount || 0) + Number(custSummary.exchangeAmount || 0)) }}</div>
            </div>
            <div class="stat-item">
              <div class="stat-label">单据笔数</div>
              <div class="stat-value">{{ custSummary.billCount }}<span class="stat-sub-inline">其中换货 {{ custSummary.exchangeCount }} 笔</span></div>
            </div>
          </div>
        </div>
      </div>
      <div class="rd-card">
        <div class="rd-card-header">
          <div class="rd-card-title"><span class="rd-card-title-bar"></span>流水明细</div>
          <div class="rd-card-actions"><span class="rd-count-tip">该客户在此期间共 {{ custFlowRows.length }} 笔往来</span></div>
        </div>
        <div class="rd-card-body">
          <el-table :data="custFlowRows" border max-height="420" class="app-table" :row-class-name="custRowClass">
            <el-table-column label="日期" min-width="160" align="center">
              <template #default="s">{{ fmtDate(s.row.billDate) }}</template>
            </el-table-column>
            <el-table-column prop="billType" label="类型" min-width="110" align="center" />
            <el-table-column prop="billNo" label="单据编号" min-width="200">
              <template #default="s">
                <el-button v-if="billRoute(s.row)" link type="primary" class="drill-link" @click="drillBill(s.row)">
                  <span class="mono">{{ s.row.billNo }}</span>
                </el-button>
                <span v-else class="mono">{{ s.row.billNo }}</span>
              </template>
            </el-table-column>
            <el-table-column label="商品" min-width="220" show-overflow-tooltip>
              <template #default="s">{{ s.row.goods || '-' }}</template>
            </el-table-column>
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
import { download } from '@/utils/request'
import { parseTime } from '@/utils/ruoyi'
import { useColumnResize } from '@/composables/useColumnResize'
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('mk_billFlow_index')


const router = useRouter()
const route = useRoute()

const loading = ref(false)
const flowRows = ref([])
const total = ref(0)
const flowTable = ref()
const selectedNos = ref([])
const dateRange = ref([])
const redFilter = ref('all')
const queryParams = reactive({ billType: undefined, keyword: undefined, goods: undefined, sortField: undefined, sortOrder: undefined, pageNum: 1, pageSize: 10 })

const custOpen = ref(false); const custFlowRows = ref([]); const custSummary = ref(null)
const drillName = ref(''); const drillCustomerId = ref(null)
const drillPeriod = ref(''); const drillBillNo = ref('')

// 单据下钻目标页面（按 No 查询并自动打开详情）
const BILL_ROUTE = {
  order: { path: '/mk/order-execution/order', key: 'orderNo' },
  return: { path: '/mk/order-execution/return', key: 'returnNo' },
  exchange: { path: '/mk/order-execution/saleExchangeBilling', key: 'exchangeNo' },
  outbound: { path: '/wms/outbound/order', key: 'orderNo' }
}
function billRoute(row) {
  const cfg = BILL_ROUTE[row.targetType]
  return cfg && row.targetNo ? cfg : null
}
function drillBill(row) {
  const cfg = billRoute(row)
  if (!cfg) { return }
  router.push({ path: cfg.path, query: { [cfg.key]: row.targetNo } })
}
function custRowClass({ row }) {
  return drillBillNo.value && row.billNo === drillBillNo.value ? 'row-source' : ''
}

function fmt(v) { return v != null ? Number(v).toFixed(2) : '0.00' }
/** 序号跨页连续 */
function indexMethod(i) { return (queryParams.pageNum - 1) * queryParams.pageSize + i + 1 }function fmtDate(v) { return parseTime(v) || '-' }
function typeTag(row) {
  const map = { 'sale': 'success', 'sale_return': 'warning', 'sale_exchange': 'primary', 'reverse': 'danger' }
  return map[row.bizGroup] || 'info'
}

function buildQuery() {
  const q = {
    billType: queryParams.billType,
    keyword: queryParams.keyword,
    goods: queryParams.goods,
    sortField: queryParams.sortField,
    sortOrder: queryParams.sortOrder,
    pageNum: queryParams.pageNum,
    pageSize: queryParams.pageSize
  }
  if (redFilter.value && redFilter.value !== 'all') { q.redFilter = redFilter.value }
  if (dateRange.value && dateRange.value.length === 2) { q.beginDate = dateRange.value[0]; q.endDate = dateRange.value[1] }
  return q
}

function loadFlow() {
  loading.value = true
  flowList(buildQuery()).then(res => {
    flowRows.value = res.rows || []
    total.value = res.total || 0
    loading.value = false
    applySavedWidths()
  }).catch(() => loading.value = false)
}

/** 筛选条件变化：回到第一页查询 */
function reload() {
  queryParams.pageNum = 1
  loadFlow()
}

function handleSizeChange() {
  queryParams.pageNum = 1
  loadFlow()
}

/** 列头排序（后端白名单字段） */
function handleSortChange({ prop, order }) {
  queryParams.sortField = order ? prop : undefined
  queryParams.sortOrder = order === 'ascending' ? 'asc' : (order === 'descending' ? 'desc' : undefined)
  queryParams.pageNum = 1
  loadFlow()
}

function handleSelectionChange(rows) {
  selectedNos.value = rows.map(r => r.billNo)
}

function handleExport() {
  const { pageNum, pageSize, ...q } = buildQuery()
  if (selectedNos.value.length) { q.billNos = selectedNos.value.join(',') }
  download('/mk/billFlow/export', q, `经营流水_${new Date().getTime()}.xlsx`)
}

function drillCustomer(row) {
  if (!row.partnerId) { return }
  drillName.value = row.partnerName
  drillCustomerId.value = row.partnerId
  drillBillNo.value = row.billNo
  drillPeriod.value = (dateRange.value && dateRange.value.length === 2)
    ? dateRange.value[0] + ' 至 ' + dateRange.value[1]
    : '全部期间'
  const q = {}
  if (dateRange.value && dateRange.value.length === 2) { q.beginDate = dateRange.value[0]; q.endDate = dateRange.value[1] }
  customerFlow(row.partnerId, q).then(res => {
    custFlowRows.value = (res.data.flow || [])
    custSummary.value = res.data.summary
    custOpen.value = true
  }).catch(() => {})
}

function printStatement() {
  const rows = custFlowRows.value.map(r =>
    '<tr><td>' + fmtDate(r.billDate) + '</td><td>' + r.billType + '</td><td>' + r.billNo + '</td><td style="text-align:right">' + fmt(r.amount) + '</td></tr>').join('')
  const s = custSummary.value || {}
  const w = window.open('', '_blank')
  w.document.write('<html><head><title>客户对账单</title><style>body{font-family:"Microsoft YaHei",sans-serif;padding:24px}h2{text-align:center}.sum{font-size:14px;margin-bottom:12px}table{width:100%;border-collapse:collapse;font-size:13px}th,td{border:1px solid #444;padding:5px 8px}th{background:#f0f0f0}</style></head><body><h2>客户对账单 —— ' + drillName.value + '</h2><div class="sum">期间销售额：¥' + fmt(s.salesAmount) + '　退货额：¥' + fmt(s.returnAmount) + '　换货差额：¥' + fmt(s.exchangeAmount) + '（正数应收、负数应退）　净销售额：¥' + fmt(Number(s.salesAmount || 0) - Number(s.returnAmount || 0) + Number(s.exchangeAmount || 0)) + '　单据笔数：' + (s.billCount || 0) + '（含换货 ' + (s.exchangeCount || 0) + ' 笔）</div><table><tr><th>日期</th><th>类型</th><th>单据编号</th><th>金额</th></tr>' + rows + '</table></body></html>')
  w.document.close()
  w.print()
}

function resetQuery() { queryParams.billType = undefined; queryParams.keyword = undefined; queryParams.goods = undefined; queryParams.pageNum = 1; dateRange.value = []; loadFlow() }

// 支持从库存流水/其他页面按单号跳转：自动带入关键字查询
const incomingNo = route.query.reverseNo || route.query.billNo
if (incomingNo) { queryParams.keyword = String(incomingNo) }

loadFlow()
</script>

<style scoped>
.panel-header { display: flex; justify-content: space-between; align-items: center; font-weight: bold; color: #1f4e79; }
.tip { font-size: 12px; color: #999; font-weight: normal; }
.filter-bar { display: flex; gap: 8px; margin-bottom: 12px; flex-wrap: wrap; }
.mono { font-family: Consolas, monospace; }
.drill-link { text-decoration: underline; text-underline-offset: 3px; text-decoration-thickness: 1px; }
:deep(.row-source) td { background: #fff7e6 !important; }

/* 弹窗汇总统计卡片 */
.stat-row { display: flex; gap: 12px; flex-wrap: wrap; }
.stat-item { flex: 1; min-width: 160px; background: linear-gradient(135deg, #f8fafc, #f1f5f9); border: 1px solid #e5e7eb; border-radius: 10px; padding: 14px 18px; }
.stat-label { font-size: 13px; color: #6b7280; margin-bottom: 6px; }
.stat-value { font-size: 20px; font-weight: 700; color: #1f4e79; font-family: Consolas, monospace; }
.stat-danger { color: #c0392b; }
.stat-success { color: #2e8b57; }
.stat-warn { color: #d97706; }
.stat-sub { font-size: 11px; color: #9ca3af; margin-top: 4px; }
.stat-sub-inline { font-size: 12px; font-weight: 400; color: #6b7280; margin-left: 6px; }

/* 弹窗卡片标题竖条与底部按钮 */
.rd-card-title-bar { display: inline-block; width: 4px; height: 16px; border-radius: 2px; background: #1f4e79; }
.rd-count-tip { font-size: 12px; color: #999; }
.dialog-footer { text-align: right; }
</style>
