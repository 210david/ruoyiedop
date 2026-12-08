<template>
  <div class="app-container">
    <el-card shadow="never">
      <template #header>
        <div class="panel-header"><span>付款流水统计（供应商应付汇总）</span>
          <span class="panel-tip">付款数据来自【采购管理 → 付款管理】登记并确认的付款记录；点行内按钮下钻应付明细/付款流水</span></div>
      </template>

      <!-- 筛选 -->
      <div class="filter-bar">
        <el-input v-model="supFilter" placeholder="供应商名称" clearable style="width:240px" @keyup.enter="handleQuery" />
        <el-button type="primary" icon="Search" @click="handleQuery">搜索</el-button>
        <el-button icon="Refresh" @click="resetQuery">重置</el-button>
        <el-button type="warning" plain icon="Download" @click="handleExport">导出</el-button>
      </div>

      <!-- 应付余额表 -->
      <el-table v-loading="loading" :data="balanceList" border stripe max-height="560" :default-sort="{ prop: 'balance', order: 'descending' }" @selection-change="handleSelectionChange" @sort-change="handleSortChange" ref="tableRef" @header-dragend="onHeaderDragEnd">
        <el-table-column type="selection" width="55" align="center" />
        <el-table-column type="index" :index="indexMethod" label="序号" width="60" align="center" />
        <el-table-column prop="supplierName" label="供应商" :min-width="colWidth('supplierName', 220)" sortable="custom" resizable />
        <el-table-column prop="totalPayable" label="累计应付" :min-width="colWidth('totalPayable', 130)" align="right" sortable="custom" resizable>
          <template #default="scope">{{ fmt(scope.row.totalPayable) }}</template>
        </el-table-column>
        <el-table-column prop="totalPaid" label="累计已付" :min-width="colWidth('totalPaid', 130)" align="right" sortable="custom" resizable>
          <template #default="scope">{{ fmt(scope.row.totalPaid) }}</template>
        </el-table-column>
        <el-table-column prop="balance" label="当前应付余额" :min-width="colWidth('balance', 140)" align="right" sortable="custom" resizable>
          <template #default="scope">
            <b :style="{ color: Number(scope.row.balance) > 0.001 ? '#c0392b' : '#2e8b57' }">{{ fmt(scope.row.balance) }}</b>
          </template>
        </el-table-column>
        <el-table-column label="操作" width="180" align="center">
          <template #default="scope">
            <el-button link type="primary" @click="showDetail(scope.row)">应付明细</el-button>
            <el-button link type="primary" @click="showPayments(scope.row)">付款流水</el-button>
          </template>
        </el-table-column>
      </el-table>
      <pagination v-show="total > 0" :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="loadBalance" />
    </el-card>

    <!-- 应付明细下钻 -->
    <el-dialog v-model="detailOpen" width="960px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><path d="M14 2v6h6"/><path d="M16 13H8"/><path d="M16 17H8"/><path d="M10 9H8"/>
            </svg>
          </div>
          <span class="rd-detail-header-title">应付明细</span>
          <div class="rd-detail-header-sub">
            <span class="rd-detail-header-divider"></span>
            <span class="rd-detail-header-no">{{ currentSupplier ? currentSupplier.supplierName : '' }}</span>
          </div>
        </div>
      </template>
      <div class="rd-card">
        <div class="rd-card-header">
          <div class="rd-card-title"><span class="rd-card-title-bar"></span>逐笔应付（进货单据）</div>
          <div class="rd-card-actions"><span class="rd-count-tip">共 {{ detailRows.length }} 笔应付，含账龄与未付金额</span></div>
        </div>
        <div class="rd-card-body">
          <el-table :data="detailRows" border size="small" max-height="420">
            <el-table-column type="index" label="序号" width="60" align="center" />
            <el-table-column prop="refNo" label="进货单号" width="180"><template #default="s"><span class="mono">{{ s.row.refNo || s.row.billNo }}</span></template></el-table-column>
            <el-table-column prop="amount" label="单据金额" width="110" align="right"><template #default="s">{{ fmt(s.row.amount) }}</template></el-table-column>
            <el-table-column prop="paidAmount" label="已付金额" width="110" align="right"><template #default="s">{{ fmt(s.row.paidAmount) }}</template></el-table-column>
            <el-table-column label="未付金额" width="110" align="right">
              <template #default="s"><b :style="{ color: Number(s.row.unpaidAmount) > 0.001 ? '#c0392b' : '#2e8b57' }">{{ fmt(s.row.unpaidAmount) }}</b></template>
            </el-table-column>
            <el-table-column prop="agingDays" label="账龄(天)" width="90" align="center"><template #default="s">{{ s.row.agingDays }}天</template></el-table-column>
            <el-table-column prop="createTime" label="发生时间" width="160" align="center"><template #default="s">{{ parseTime(s.row.createTime) || '-' }}</template></el-table-column>
          </el-table>
          <div class="rd-empty" v-if="detailRows.length === 0">
            <svg class="rd-empty-icon" width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="12" y1="8" x2="12" y2="12"/><line x1="12" y1="16" x2="12.01" y2="16"/></svg>
            <p class="rd-empty-text">暂无应付明细</p>
          </div>
        </div>
      </div>
      <template #footer>
        <el-button @click="detailOpen = false">关 闭</el-button>
      </template>
    </el-dialog>

    <!-- 付款流水 -->
    <el-dialog v-model="payListOpen" width="980px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <line x1="12" y1="1" x2="12" y2="23"/><path d="M17 5H9.5a3.5 3.5 0 0 0 0 7h5a3.5 3.5 0 0 1 0 7H6"/>
            </svg>
          </div>
          <span class="rd-detail-header-title">付款流水</span>
          <div class="rd-detail-header-sub">
            <span class="rd-detail-header-divider"></span>
            <span class="rd-detail-header-no">{{ currentSupplier ? currentSupplier.supplierName : '' }}</span>
          </div>
        </div>
      </template>
      <div class="rd-card">
        <div class="rd-card-header">
          <div class="rd-card-title"><span class="rd-card-title-bar"></span>付款记录（付款管理已登记）</div>
          <div class="rd-card-actions"><span class="rd-count-tip">共 {{ payRows.length }} 笔付款记录，来源【付款管理】付款登记</span></div>
        </div>
        <div class="rd-card-body">
          <el-table :data="payRows" border size="small" max-height="420">
            <el-table-column type="index" label="序号" width="60" align="center" />
            <el-table-column prop="orderNo" label="采购单号" width="180"><template #default="s"><span class="mono">{{ s.row.orderNo }}</span></template></el-table-column>
            <el-table-column prop="payAmount" label="付款金额" width="120" align="right"><template #default="s">{{ fmt(s.row.payAmount) }}</template></el-table-column>
            <el-table-column prop="paymentMethod" label="付款方式" width="110" align="center"><template #default="s">{{ payMethodLabel(s.row.paymentMethod) }}</template></el-table-column>
            <el-table-column prop="payAccount" label="付款账户" min-width="140" show-overflow-tooltip />
            <el-table-column label="确认状态" width="100" align="center">
              <template #default="s"><el-tag :type="confirmTagType(s.row.confirmStatus)" size="small">{{ confirmLabel(s.row.confirmStatus) }}</el-tag></template>
            </el-table-column>
            <el-table-column prop="payDate" label="付款日期" width="110" align="center"><template #default="s">{{ parseTime(s.row.payDate, '{y}-{m}-{d}') || '-' }}</template></el-table-column>
            <el-table-column prop="createBy" label="操作人" width="100" align="center" />
            <el-table-column prop="remark" label="备注" min-width="120" show-overflow-tooltip />
          </el-table>
          <div class="rd-empty" v-if="payRows.length === 0">
            <svg class="rd-empty-icon" width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="12" y1="8" x2="12" y2="12"/><line x1="12" y1="16" x2="12.01" y2="16"/></svg>
            <p class="rd-empty-text">暂无付款记录，请到【采购管理 → 付款管理】登记付款</p>
          </div>
        </div>
      </div>
      <template #footer>
        <el-button @click="payListOpen = false">关 闭</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup name="MkSupplierAp">
import { apBalance, apDetail, paymentList } from '@/api/mk/supplierAp'
import { download } from '@/utils/request'
import { parseTime } from '@/utils/ruoyi'
import { useColumnResize } from '@/composables/useColumnResize'
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('mk_supplierAp_index')


const { proxy } = getCurrentInstance()
const loading = ref(false)
const balanceList = ref([])
const supFilter = ref('')
const currentSupplier = ref(null)
const detailOpen = ref(false); const detailRows = ref([])
const payListOpen = ref(false); const payRows = ref([])
const ids = ref([])
const total = ref(0)
const queryParams = ref({ pageNum: 1, pageSize: 10, sortField: undefined, sortOrder: undefined })

function fmt(v) { return v != null ? Number(v).toFixed(2) : '0.00' }

function loadBalance() {
  loading.value = true
  apBalance({ ...queryParams.value, supplierName: supFilter.value || undefined }).then(res => {
    balanceList.value = res.rows || []
    total.value = res.total || 0
    loading.value = false
    applySavedWidths()
  }).catch(() => loading.value = false)
}

function handleQuery() { queryParams.value.pageNum = 1; loadBalance() }
function resetQuery() { supFilter.value = ''; queryParams.value.pageNum = 1; loadBalance() }

/** 列头排序（后端白名单字段） */
function handleSortChange({ prop, order }) {
  queryParams.value.sortField = order ? prop : undefined
  queryParams.value.sortOrder = order === 'ascending' ? 'asc' : (order === 'descending' ? 'desc' : undefined)
  queryParams.value.pageNum = 1
  loadBalance()
}

function handleSelectionChange(selection) { ids.value = selection.map(i => String(i.supplierId)) }

function indexMethod(index) { return (queryParams.value.pageNum - 1) * queryParams.value.pageSize + index + 1 }

function handleExport() {
  const selected = ids.value && ids.value.length
  proxy.$modal.confirm(selected ? `已勾选 ${ids.value.length} 家供应商，是否仅导出勾选的应付汇总？` : '未勾选数据，将导出全部供应商应付汇总，是否继续？').then(() => {
    download('/mk/supplierAp/export', { supplierName: supFilter.value || undefined, supplierIds: selected ? ids.value.join(',') : undefined, sortField: queryParams.value.sortField, sortOrder: queryParams.value.sortOrder }, `供应商应付汇总_${new Date().getTime()}.xlsx`)
  }).catch(e => { if (e !== 'cancel' && e !== 'close') proxy.$modal.msgError('导出失败：' + (e?.message || e)) })
}

function showDetail(row) {
  currentSupplier.value = row
  apDetail(row.supplierId).then(res => { detailRows.value = res.data || []; detailOpen.value = true })
}

function showPayments(row) {
  currentSupplier.value = row
  paymentList(row.supplierId).then(res => { payRows.value = res.data || []; payListOpen.value = true })
}

function payMethodLabel(v) {
  const map = { transfer: '银行转账', cash: '现金', check: '支票', online: '线上支付', bill: '票据' }
  return map[v] || v || '—'
}
function confirmLabel(status) {
  return { '0': '待确认', '1': '已确认', '2': '已驳回' }[status] || '待确认'
}
function confirmTagType(status) {
  return { '0': 'warning', '1': 'success', '2': 'danger' }[status] || 'info'
}

loadBalance()
</script>

<style scoped>
.panel-header { display: flex; justify-content: space-between; align-items: center; font-weight: bold; color: #1f4e79; }
.panel-tip { font-size: 12px; font-weight: normal; color: #999; }
.filter-bar { display: flex; gap: 8px; margin-bottom: 12px; flex-wrap: wrap; }
.mono { font-family: Consolas, monospace; }

/* 弹窗卡片标题竖条 */
.rd-card-title-bar { display: inline-block; width: 4px; height: 16px; border-radius: 2px; background: #1f4e79; }
.rd-count-tip { font-size: 12px; color: #999; }
</style>
