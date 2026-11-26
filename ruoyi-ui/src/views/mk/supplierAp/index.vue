<template>
  <div class="app-container">
    <el-card shadow="never">
      <template #header>
        <div class="panel-header">
          <span>供应商应付台账（实时汇总）</span>
          <el-button type="primary" size="small" @click="payOpen = true" v-hasPermi="['mk:supplierAp:pay']">付款登记</el-button>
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

    <!-- 付款登记 -->
    <el-dialog v-model="payOpen" title="供应商付款登记" width="860px" append-to-body>
      <el-form label-width="90px" inline>
        <el-form-item label="供应商">
          <el-select v-model="payForm.supplierId" filterable placeholder="选择供应商" style="width:240px" @change="loadUnpaid">
            <el-option v-for="s in balanceList" :key="s.supplierId" :label="s.supplierName" :value="s.supplierId" />
          </el-select>
        </el-form-item>
        <el-form-item label="付款账户">
          <el-input v-model="payForm.payAccount" placeholder="如：工行×××" style="width:180px" />
        </el-form-item>
        <el-form-item label="付款金额">
          <el-input-number v-model="payForm.payAmount" :min="0" :precision="2" :controls="false" style="width:150px" />
        </el-form-item>
      </el-form>
      <div v-if="payForm.supplierId">
        <div class="tip" style="margin-bottom:6px">勾选要核销的进货单并填写本次核销金额，核销合计必须等于付款金额</div>
        <el-table :data="unpaidRows" border size="small" max-height="320" @selection-change="onUnpaidSelect">
          <el-table-column type="selection" width="45" align="center" />
          <el-table-column prop="refNo" label="进货单号" width="180"><template #default="s"><span class="mono">{{ s.row.refNo }}</span></template></el-table-column>
          <el-table-column prop="amount" label="单据金额" width="110" align="right"><template #default="s">{{ fmt(s.row.amount) }}</template></el-table-column>
          <el-table-column prop="unpaidAmount" label="未付金额" width="110" align="right"><template #default="s">{{ fmt(s.row.unpaidAmount) }}</template></el-table-column>
          <el-table-column label="本次核销" width="150" align="center">
            <template #default="s">
              <el-input-number v-model="s.row.writeOffAmt" :min="0" :max="Number(s.row.unpaidAmount)" :precision="2" :controls="false" size="small" style="width:120px" />
            </template>
          </el-table-column>
        </el-table>
        <div class="diff-line">已选核销合计：<b>{{ fmt(writeOffTotal) }}</b>　付款金额：<b>{{ fmt(payForm.payAmount) }}</b>
          <span v-if="writeOffDiff !== 0" style="color:#c0392b">（差额 {{ fmt(writeOffDiff) }}，核销合计必须等于付款金额）</span>
        </div>
      </div>
      <template #footer>
        <el-button type="primary" :loading="paySubmitting" @click="submitPay">确认付款</el-button>
        <el-button @click="payOpen = false">取 消</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup name="MkSupplierAp">
import { apBalance, apDetail, unpaidPurchases, paymentList, registerPayment } from '@/api/mk/supplierAp'

const { proxy } = getCurrentInstance()
const loading = ref(false)
const balanceList = ref([])
const supFilter = ref('')
const currentSupplier = ref(null)
const detailOpen = ref(false); const detailRows = ref([])
const payListOpen = ref(false); const payRows = ref([])
const payOpen = ref(false)
const payForm = reactive({ supplierId: undefined, payAmount: null, payAccount: undefined })
const unpaidRows = ref([])
const selectedUnpaid = ref([])
const paySubmitting = ref(false)

const writeOffTotal = computed(() => selectedUnpaid.value.reduce((s, r) => s + (r.writeOffAmt || 0), 0))
const writeOffDiff = computed(() => (payForm.payAmount || 0) - writeOffTotal.value)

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

function loadUnpaid() {
  payForm.payAmount = null
  unpaidPurchases(payForm.supplierId).then(res => {
    unpaidRows.value = (res.data || []).map(r => ({ ...r, writeOffAmt: Number(r.unpaidAmount) }))
  })
}

function onUnpaidSelect(sel) {
  selectedUnpaid.value = sel
}

function submitPay() {
  if (!payForm.payAmount || payForm.payAmount <= 0) { proxy.$modal.msgWarning('请填写付款金额'); return }
  const items = selectedUnpaid.value.filter(r => r.writeOffAmt > 0).map(r => ({ apId: r.apId, writeOffAmt: r.writeOffAmt }))
  if (items.length === 0) { proxy.$modal.msgWarning('请勾选并填写核销金额'); return }
  if (writeOffDiff.value !== 0) { proxy.$modal.msgWarning('核销合计必须等于付款金额'); return }
  paySubmitting.value = true
  registerPayment({
    supplierId: payForm.supplierId, payAmount: payForm.payAmount, payAccount: payForm.payAccount, items
  }).then(res => {
    proxy.$modal.msgSuccess(res.data.message + '（' + res.data.paymentNo + '）')
    paySubmitting.value = false
    payOpen.value = false
    loadBalance()
  }).catch(() => paySubmitting.value = false)
}

loadBalance()
</script>

<style scoped>
.panel-header { display: flex; justify-content: space-between; align-items: center; font-weight: bold; color: #1f4e79; }
.mono { font-family: Consolas, monospace; }
.tip { font-size: 12px; color: #999; }
.diff-line { margin-top: 10px; font-size: 14px; }
</style>
