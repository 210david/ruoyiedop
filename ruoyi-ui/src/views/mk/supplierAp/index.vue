<template>
  <div class="app-container">
    <el-card shadow="never">
      <template #header>
        <div class="panel-header">
          <span>付款流水统计（供应商应付汇总）</span>
          <span class="panel-tip">付款登记已移至【采购管理 → 采购订单执行 → 付款管理】</span>
        </div>
      </template>

      <!-- 应付余额表 -->
      <el-input v-model="supFilter" placeholder="搜索供应商" clearable style="width:240px;margin-bottom:10px" @input="loadBalance" />
      <el-table v-loading="loading" :data="balanceList" border stripe>
        <el-table-column prop="supplierName" label="供应商" min-width="220" />
        <el-table-column prop="totalPayable" label="累计应付" width="130" align="right">
          <template #default="scope">{{ fmt(scope.row.totalPayable) }}</template>
        </el-table-column>
        <el-table-column prop="totalPaid" label="累计已付" width="130" align="right">
          <template #default="scope">{{ fmt(scope.row.totalPaid) }}</template>
        </el-table-column>
        <el-table-column label="当前应付余额" width="140" align="right">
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
    </el-card>

    <!-- 应付明细下钻 -->
    <el-dialog v-model="detailOpen" :title="'应付明细 —— ' + (currentSupplier ? currentSupplier.supplierName : '')" width="900px" append-to-body>
      <el-table :data="detailRows" border size="small" max-height="420">
        <el-table-column prop="refNo" label="进货单号" width="180"><template #default="s"><span class="mono">{{ s.row.refNo || s.row.billNo }}</span></template></el-table-column>
        <el-table-column prop="amount" label="单据金额" width="110" align="right"><template #default="s">{{ fmt(s.row.amount) }}</template></el-table-column>
        <el-table-column prop="paidAmount" label="已付金额" width="110" align="right"><template #default="s">{{ fmt(s.row.paidAmount) }}</template></el-table-column>
        <el-table-column label="未付金额" width="110" align="right">
          <template #default="s"><b :style="{ color: Number(s.row.unpaidAmount) > 0.001 ? '#c0392b' : '#2e8b57' }">{{ fmt(s.row.unpaidAmount) }}</b></template>
        </el-table-column>
        <el-table-column prop="agingDays" label="账龄(天)" width="90" align="center"><template #default="s">{{ s.row.agingDays }}天</template></el-table-column>
        <el-table-column prop="createTime" label="发生时间" width="160" align="center" />
      </el-table>
    </el-dialog>

    <!-- 付款流水 -->
    <el-dialog v-model="payListOpen" :title="'付款流水 —— ' + (currentSupplier ? currentSupplier.supplierName : '')" width="820px" append-to-body>
      <el-table :data="payRows" border size="small" max-height="420">
        <el-table-column prop="paymentNo" label="付款单号" width="180"><template #default="s"><span class="mono">{{ s.row.paymentNo }}</span></template></el-table-column>
        <el-table-column prop="payAmount" label="付款金额" width="120" align="right"><template #default="s">{{ fmt(s.row.payAmount) }}</template></el-table-column>
        <el-table-column prop="payAccount" label="付款账户" min-width="140" />
        <el-table-column prop="createBy" label="操作人" width="100" align="center" />
        <el-table-column prop="createTime" label="付款时间" width="160" align="center" />
      </el-table>
    </el-dialog>
  </div>
</template>

<script setup name="MkSupplierAp">
import { apBalance, apDetail, paymentList } from '@/api/mk/supplierAp'

const { proxy } = getCurrentInstance()
const loading = ref(false)
const balanceList = ref([])
const supFilter = ref('')
const currentSupplier = ref(null)
const detailOpen = ref(false); const detailRows = ref([])
const payListOpen = ref(false); const payRows = ref([])

function fmt(v) { return v != null ? Number(v).toFixed(2) : '0.00' }

function loadBalance() {
  loading.value = true
  apBalance(supFilter.value || undefined).then(res => {
    balanceList.value = res.data || []
    loading.value = false
  }).catch(() => loading.value = false)
}

function showDetail(row) {
  currentSupplier.value = row
  apDetail(row.supplierId).then(res => { detailRows.value = res.data || []; detailOpen.value = true })
}

function showPayments(row) {
  currentSupplier.value = row
  paymentList(row.supplierId).then(res => { payRows.value = res.data || []; payListOpen.value = true })
}

loadBalance()
</script>

<style scoped>
.panel-header { display: flex; justify-content: space-between; align-items: center; font-weight: bold; color: #1f4e79; }
.panel-tip { font-size: 12px; font-weight: normal; color: #999; }
.mono { font-family: Consolas, monospace; }
</style>
