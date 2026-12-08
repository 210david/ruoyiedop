﻿﻿﻿<template>
  <div class="app-container">
    <el-card shadow="never">
      <template #header>
        <div class="panel-header"><span>收款流水统计（客户应收汇总）</span>
          <span class="panel-tip">收款数据来自【营销管理 → 收款管理】登记并确认的收款记录；点行内按钮下钻应收明细/收款流水</span></div>
      </template>

      <!-- 筛选 -->
      <div class="filter-bar">
        <el-input v-model="cusFilter" placeholder="客户名称" clearable style="width:240px" @keyup.enter="handleQuery" />
        <el-button type="primary" icon="Search" @click="handleQuery">搜索</el-button>
        <el-button icon="Refresh" @click="resetQuery">重置</el-button>
        <el-button type="warning" plain icon="Download" @click="handleExport">导出</el-button>
      </div>

      <!-- 应收余额表 -->
      <el-table v-loading="loading" :data="balanceList" border stripe max-height="560" :default-sort="{ prop: 'balance', order: 'descending' }" @selection-change="handleSelectionChange" @sort-change="handleSortChange" ref="tableRef" @header-dragend="onHeaderDragEnd">
        <el-table-column type="selection" width="55" align="center" />
        <el-table-column type="index" :index="indexMethod" label="序号" width="60" align="center" />
        <el-table-column prop="customerName" label="客户" :min-width="colWidth('customerName', 220)" sortable="custom" resizable />
        <el-table-column prop="totalReceivable" label="累计应收" :min-width="colWidth('totalReceivable', 130)" align="right" sortable="custom" resizable>
          <template #default="scope">{{ fmt(scope.row.totalReceivable) }}</template>
        </el-table-column>
        <el-table-column prop="totalReceived" label="累计已收" :min-width="colWidth('totalReceived', 130)" align="right" sortable="custom" resizable>
          <template #default="scope">{{ fmt(scope.row.totalReceived) }}</template>
        </el-table-column>
        <el-table-column prop="balance" label="当前剩余应收" :min-width="colWidth('balance', 140)" align="right" sortable="custom" resizable>
          <template #default="scope">
            <b :style="{ color: Number(scope.row.balance) > 0.001 ? '#c0392b' : '#2e8b57' }">{{ fmt(scope.row.balance) }}</b>
          </template>
        </el-table-column>
        <el-table-column label="操作" width="180" align="center">
          <template #default="scope">
            <el-button link type="primary" @click="showDetail(scope.row)">应收明细</el-button>
            <el-button link type="primary" @click="showReceipts(scope.row)">收款流水</el-button>
          </template>
        </el-table-column>
      </el-table>
      <pagination v-show="total > 0" :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="loadBalance" />
    </el-card>

    <!-- 应收明细下钻 -->
    <el-dialog v-model="detailOpen" width="960px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><path d="M14 2v6h6"/><path d="M16 13H8"/><path d="M16 17H8"/><path d="M10 9H8"/>
            </svg>
          </div>
          <span class="rd-detail-header-title">应收明细</span>
          <div class="rd-detail-header-sub">
            <span class="rd-detail-header-divider"></span>
            <span class="rd-detail-header-no">{{ currentCustomer ? currentCustomer.customerName : '' }}</span>
          </div>
        </div>
      </template>
      <div class="rd-card">
        <div class="rd-card-header">
          <div class="rd-card-title"><span class="rd-card-title-bar"></span>逐笔应收（收款计划）</div>
          <div class="rd-card-actions"><span class="rd-count-tip">共 {{ detailRows.length }} 笔应收，含账龄与未收金额</span></div>
        </div>
        <div class="rd-card-body">
          <el-table :data="detailRows" border size="small" max-height="420">
            <el-table-column type="index" label="序号" width="60" align="center" />
            <el-table-column prop="refNo" label="单据编号" width="180"><template #default="s"><span class="mono">{{ s.row.refNo || '—' }}</span></template></el-table-column>
            <el-table-column label="来源" width="90" align="center"><template #default="s">{{ sourceLabel(s.row.sourceType) }}</template></el-table-column>
            <el-table-column prop="amount" label="应收金额" width="110" align="right"><template #default="s">{{ fmt(s.row.amount) }}</template></el-table-column>
            <el-table-column prop="receivedAmount" label="已收金额" width="110" align="right"><template #default="s">{{ fmt(s.row.receivedAmount) }}</template></el-table-column>
            <el-table-column label="未收金额" width="110" align="right">
              <template #default="s"><b :style="{ color: Number(s.row.unpaidAmount) > 0.001 ? '#c0392b' : '#2e8b57' }">{{ fmt(s.row.unpaidAmount) }}</b></template>
            </el-table-column>
            <el-table-column prop="agingDays" label="账龄(天)" width="90" align="center"><template #default="s">{{ s.row.agingDays }}天</template></el-table-column>
            <el-table-column prop="planDate" label="应收日期" width="160" align="center"><template #default="s">{{ parseTime(s.row.planDate, '{y}-{m}-{d}') || '-' }}</template></el-table-column>
          </el-table>
          <div class="rd-empty" v-if="detailRows.length === 0">
            <svg class="rd-empty-icon" width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="12" y1="8" x2="12" y2="12"/><line x1="12" y1="16" x2="12.01" y2="16"/></svg>
            <p class="rd-empty-text">暂无应收明细</p>
          </div>
        </div>
      </div>
      <template #footer>
        <el-button @click="detailOpen = false">关 闭</el-button>
      </template>
    </el-dialog>

    <!-- 收款流水 -->
    <el-dialog v-model="receiptOpen" width="980px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <line x1="12" y1="1" x2="12" y2="23"/><path d="M17 5H9.5a3.5 3.5 0 0 0 0 7h5a3.5 3.5 0 0 1 0 7H6"/>
            </svg>
          </div>
          <span class="rd-detail-header-title">收款流水</span>
          <div class="rd-detail-header-sub">
            <span class="rd-detail-header-divider"></span>
            <span class="rd-detail-header-no">{{ currentCustomer ? currentCustomer.customerName : '' }}</span>
          </div>
        </div>
      </template>
      <div class="rd-card">
        <div class="rd-card-header">
          <div class="rd-card-title"><span class="rd-card-title-bar"></span>收款记录（收款管理已登记）</div>
          <div class="rd-card-actions"><span class="rd-count-tip">共 {{ receiptRows.length }} 笔收款记录，来源【收款管理】收款登记</span></div>
        </div>
        <div class="rd-card-body">
          <el-table :data="receiptRows" border size="small" max-height="420">
            <el-table-column type="index" label="序号" width="60" align="center" />
            <el-table-column prop="orderNo" label="销售单号" width="180"><template #default="s"><span class="mono">{{ s.row.orderNo || '—' }}</span></template></el-table-column>
            <el-table-column prop="payAmount" label="收款金额" width="120" align="right"><template #default="s">{{ fmt(s.row.payAmount) }}</template></el-table-column>
            <el-table-column prop="paymentMethod" label="收款方式" width="110" align="center"><template #default="s">{{ payMethodLabel(s.row.paymentMethod) }}</template></el-table-column>
            <el-table-column prop="payAccount" label="收款账户" min-width="140" show-overflow-tooltip />
            <el-table-column label="确认状态" width="100" align="center">
              <template #default="s"><el-tag :type="confirmTagType(s.row.confirmStatus)" size="small">{{ confirmLabel(s.row.confirmStatus) }}</el-tag></template>
            </el-table-column>
            <el-table-column prop="payDate" label="收款日期" width="110" align="center"><template #default="s">{{ parseTime(s.row.payDate, '{y}-{m}-{d}') || '-' }}</template></el-table-column>
            <el-table-column prop="createBy" label="操作人" width="100" align="center" />
            <el-table-column prop="remark" label="备注" min-width="120" show-overflow-tooltip />
          </el-table>
          <div class="rd-empty" v-if="receiptRows.length === 0">
            <svg class="rd-empty-icon" width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="12" y1="8" x2="12" y2="12"/><line x1="12" y1="16" x2="12.01" y2="16"/></svg>
            <p class="rd-empty-text">暂无收款记录，请到【营销管理 → 收款管理】登记收款</p>
          </div>
        </div>
      </div>
      <template #footer>
        <el-button @click="receiptOpen = false">关 闭</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup name="MkCustomerAr">
import { arBalance, arDetail, receiptList } from '@/api/mk/customerAr'
import { download } from '@/utils/request'
import { parseTime } from '@/utils/ruoyi'
import { useColumnResize } from '@/composables/useColumnResize'
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('mk_customerAr_index')


const { proxy } = getCurrentInstance()
const loading = ref(false)
const balanceList = ref([])
const cusFilter = ref('')
const currentCustomer = ref(null)
const detailOpen = ref(false); const detailRows = ref([])
const receiptOpen = ref(false); const receiptRows = ref([])
const ids = ref([])
const total = ref(0)
const queryParams = ref({ pageNum: 1, pageSize: 10, sortField: undefined, sortOrder: undefined })

function fmt(v) { return v != null ? Number(v).toFixed(2) : '0.00' }

function loadBalance() {
  loading.value = true
  arBalance({ ...queryParams.value, customerName: cusFilter.value || undefined }).then(res => {
    balanceList.value = res.rows || []
    total.value = res.total || 0
    loading.value = false
    applySavedWidths()
  }).catch(() => loading.value = false)
}

function handleQuery() { queryParams.value.pageNum = 1; loadBalance() }
function resetQuery() { cusFilter.value = ''; queryParams.value.pageNum = 1; loadBalance() }

/** 列头排序（后端白名单字段） */
function handleSortChange({ prop, order }) {
  queryParams.value.sortField = order ? prop : undefined
  queryParams.value.sortOrder = order === 'ascending' ? 'asc' : (order === 'descending' ? 'desc' : undefined)
  queryParams.value.pageNum = 1
  loadBalance()
}

function handleSelectionChange(selection) { ids.value = selection.map(i => String(i.customerId)) }

function indexMethod(index) { return (queryParams.value.pageNum - 1) * queryParams.value.pageSize + index + 1 }

function handleExport() {
  const selected = ids.value && ids.value.length
  proxy.$modal.confirm(selected ? `已勾选 ${ids.value.length} 家客户，是否仅导出勾选的应收汇总？` : '未勾选数据，将导出全部客户应收汇总，是否继续？').then(() => {
    download('/mk/customerAr/export', { customerName: cusFilter.value || undefined, customerIds: selected ? ids.value.join(',') : undefined, sortField: queryParams.value.sortField, sortOrder: queryParams.value.sortOrder }, `客户应收汇总_${new Date().getTime()}.xlsx`)
  }).catch(e => { if (e !== 'cancel' && e !== 'close') proxy.$modal.msgError('导出失败：' + (e?.message || e)) })
}

function showDetail(row) {
  currentCustomer.value = row
  arDetail(row.customerId).then(res => { detailRows.value = res.data || []; detailOpen.value = true })
}

function showReceipts(row) {
  currentCustomer.value = row
  receiptList(row.customerId).then(res => { receiptRows.value = res.data || []; receiptOpen.value = true })
}

function sourceLabel(v) {
  const map = { order: '订单', exchange: '换货' }
  return map[v] || v || '订单'
}

function payMethodLabel(v) {
  const map = { '0': '银行转账', '1': '承兑汇票', '2': '现金', '3': '其他', transfer: '银行转账', cash: '现金', check: '支票', online: '线上支付', bill: '票据' }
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
