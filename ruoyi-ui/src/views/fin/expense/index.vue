<template>
  <div class="app-container fin-expense-page">
    <!-- ===== 费用总览（stat-card，对齐财务模块其他页面） ===== -->
    <el-row :gutter="12" class="mb8">
      <el-col :span="6">
        <div class="stat-card">
          <div class="stat-label">筛选范围费用合计（元）</div>
          <div class="stat-value">{{ fmt(summary.totalAmount) }}</div>
        </div>
      </el-col>
      <el-col :span="6">
        <div class="stat-card stat-warning">
          <div class="stat-label">待审核单据</div>
          <div class="stat-value">{{ stats.draft || 0 }}<span class="stat-unit">单</span></div>
        </div>
      </el-col>
      <el-col :span="6">
        <div class="stat-card stat-success">
          <div class="stat-label">已审核单据</div>
          <div class="stat-value">{{ stats.audited || 0 }}<span class="stat-unit">单</span></div>
        </div>
      </el-col>
      <el-col :span="6">
        <div class="stat-card stat-danger">
          <div class="stat-label">已作废单据</div>
          <div class="stat-value">{{ stats.voided || 0 }}<span class="stat-unit">单</span></div>
        </div>
      </el-col>
    </el-row>

    <!-- ===== 筛选条件卡片 ===== -->
    <div class="surface filter-card" v-show="showSearch">
      <div class="filter-head">
        <div class="filter-title"><span class="glyph"></span>筛选条件</div>
        <a class="adv-link" :class="{ 'is-open': showAdvanced }" @click.prevent="showAdvanced = !showAdvanced">
          <span>{{ showAdvanced ? '收起' : '高级筛选' }}</span>
          <el-icon class="chev"><ArrowDown /></el-icon>
        </a>
      </div>
      <div class="filter-bar">
        <div class="field">
          <label>单据编号</label>
          <div class="control">
            <el-input v-model="queryParams.expenseNo" placeholder="请输入单据编号" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <label>费用类型</label>
          <div class="control">
            <el-select v-model="queryParams.expenseType" placeholder="全部" clearable filterable @change="handleQuery">
              <template #prefix><el-icon><Filter /></el-icon></template>
              <el-option v-for="t in expenseTypes" :key="t" :label="t" :value="t" />
            </el-select>
          </div>
        </div>
        <div class="field">
          <label>状态</label>
          <div class="control">
            <el-select v-model="queryParams.status" placeholder="全部" clearable @change="handleQuery">
              <el-option label="草稿" value="0" />
              <el-option label="已审核" value="1" />
              <el-option label="已作废" value="2" />
            </el-select>
          </div>
        </div>
        <div class="field">
          <label>费用摘要</label>
          <div class="control">
            <el-input v-model="queryParams.title" placeholder="请输入摘要关键字" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>费用日期</label>
          <div class="control">
            <el-date-picker v-model="dateRange" type="daterange" range-separator="-" start-placeholder="开始" end-placeholder="结束"
              value-format="YYYY-MM-DD" style="width: 100%" @change="handleQuery" />
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>会计期间</label>
          <div class="control">
            <el-input v-model="queryParams.period" placeholder="如 2026-11" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
      </div>
      <div class="filter-actions">
        <div class="filter-info">
          <el-icon><Filter /></el-icon> 单据编号自动生成（FY+日期+流水），会计期间按费用日期自动归集
        </div>
        <div class="filter-buttons">
          <el-button icon="RefreshLeft" @click="resetQuery">重置</el-button>
          <el-button type="primary" icon="Search" @click="handleQuery">搜索</el-button>
        </div>
      </div>
    </div>

    <!-- ===== 数据列表卡片 ===== -->
    <div class="surface list-surface">
      <div class="toolbar">
        <div class="left">
          <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['fin:expense:add']">新增费用</el-button>
          <el-button icon="Download" @click="handleExport" v-hasPermi="['fin:expense:export']">导出</el-button>
          <span class="form-tip">审核通过后的费用单不可修改、不可删除</span>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="fin_expense_index" />
        </div>
      </div>

      <div class="table-wrap">
        <el-table ref="tableRef" v-loading="loading" :data="list" border @header-dragend="onHeaderDragEnd" class="app-table">
          <el-table-column type="index" label="序号" key="序号" :width="colWidth('序号', 85)" resizable align="center" />
          <el-table-column label="单据编号" prop="expenseNo" key="expenseNo" :width="colWidth('expenseNo', 150)" resizable align="center" v-if="columns.expenseNo.visible" />
          <el-table-column label="费用类型" prop="expenseType" key="expenseType" :width="colWidth('expenseType', 110)" resizable align="center" v-if="columns.expenseType.visible" />
          <el-table-column label="费用摘要" prop="title" key="title" :min-width="colWidth('title', 160)" resizable align="center" show-overflow-tooltip v-if="columns.title.visible">
            <template #default="scope">{{ scope.row.title || '—' }}</template>
          </el-table-column>
          <el-table-column label="金额" prop="amount" key="amount" :width="colWidth('amount', 130)" resizable align="center" class-name="col-num" v-if="columns.amount.visible">
            <template #default="scope"><span class="amount-cell">{{ fmt(scope.row.amount) }}</span></template>
          </el-table-column>
          <el-table-column label="费用日期" prop="expenseDate" key="expenseDate" :width="colWidth('expenseDate', 110)" resizable align="center" v-if="columns.expenseDate.visible" />
          <el-table-column label="会计期间" prop="period" key="period" :width="colWidth('period', 100)" resizable align="center" v-if="columns.period.visible">
            <template #default="scope">{{ formatPeriod(scope.row.period) }}</template>
          </el-table-column>
          <el-table-column label="状态" key="status" :width="colWidth('status', 100)" resizable align="center" v-if="columns.status.visible">
            <template #default="scope">
              <span class="badge" :class="statusBadge(scope.row.status)"><span class="dot"></span>{{ statusText(scope.row.status) }}</span>
            </template>
          </el-table-column>
          <el-table-column label="审核信息" key="auditInfo" :min-width="colWidth('auditInfo', 150)" resizable align="center" show-overflow-tooltip v-if="columns.auditInfo.visible">
            <template #default="scope">
              <span v-if="scope.row.auditBy">{{ scope.row.auditBy }} {{ (scope.row.auditTime || '').slice(0, 10) }}</span>
              <span v-else>—</span>
            </template>
          </el-table-column>
          <el-table-column label="备注" prop="remark" key="remark" :min-width="colWidth('remark', 120)" resizable align="center" show-overflow-tooltip v-if="columns.remark.visible">
            <template #default="scope">{{ scope.row.remark || '—' }}</template>
          </el-table-column>
          <el-table-column label="操作" width="140" align="center" fixed="right" class-name="col-action">
            <template #default="scope">
              <div class="action-btn-row">
                <el-button v-if="scope.row.status === '0'" link type="primary" icon="Edit" @click="handleUpdate(scope.row)" v-hasPermi="['fin:expense:edit']">修改</el-button>
                <el-button v-if="scope.row.status === '0'" link type="success" icon="CircleCheck" @click="handleAudit(scope.row, '1')" v-hasPermi="['fin:expense:audit']">通过</el-button>
                <el-button v-if="scope.row.status === '0'" link type="warning" icon="CircleClose" @click="handleAudit(scope.row, '0')" v-hasPermi="['fin:expense:audit']">驳回</el-button>
                <el-button v-if="scope.row.status !== '2'" link type="danger" icon="Delete" @click="handleVoidOrDelete(scope.row)" v-hasPermi="['fin:expense:remove']">{{ scope.row.status === '1' ? '作废' : '删除' }}</el-button>
              </div>
            </template>
          </el-table-column>
        </el-table>
      </div>

      <div class="pagination-container">
        <pagination :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
      </div>
    </div>

    <!-- ===== 新增/修改费用弹窗 ===== -->
    <el-dialog :title="form.expenseId ? '修改费用单' : '新增费用单'" v-model="visible" width="520px" append-to-body draggable class="rd-dialog">
      <el-form ref="formRef" :model="form" :rules="rules" label-width="92px">
        <el-form-item label="费用类型" prop="expenseType">
          <el-select v-model="form.expenseType" placeholder="请选择费用类型" filterable style="width: 100%">
            <el-option v-for="t in expenseTypes" :key="t" :label="t" :value="t" />
          </el-select>
        </el-form-item>
        <el-form-item label="费用摘要" prop="title">
          <el-input v-model="form.title" placeholder="选填，如：华东区客户拜访差旅" maxlength="200" />
        </el-form-item>
        <el-form-item label="金额" prop="amount">
          <el-input-number v-model="form.amount" :min="0.01" :precision="2" :step="100" style="width: 100%" />
        </el-form-item>
        <el-form-item label="费用日期" prop="expenseDate">
          <el-date-picker v-model="form.expenseDate" type="date" value-format="YYYY-MM-DD" placeholder="请选择费用日期" style="width: 100%" />
        </el-form-item>
        <el-form-item label="备注" prop="remark">
          <el-input v-model="form.remark" type="textarea" :rows="2" placeholder="选填" />
        </el-form-item>
      </el-form>
      <template #footer>
        <div class="dialog-footer">
          <el-button type="primary" @click="submitForm">确 定</el-button>
          <el-button @click="visible = false">取 消</el-button>
        </div>
      </template>
    </el-dialog>
  </div>
</template>

<script setup name="FinExpense">
import { listExpense, summaryExpense, getExpense, addExpense, updateExpense, auditExpense, voidExpense, delExpense } from '@/api/fin/expense'
import { useColumnResize } from '@/composables/useColumnResize'

const { proxy } = getCurrentInstance()
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('fin_expense_index')

const loading = ref(false)
const list = ref([])
const total = ref(0)
const visible = ref(false)
const showSearch = ref(true)
const showAdvanced = ref(false)
const dateRange = ref([])
const summary = ref({ totalAmount: 0 })
const stats = ref({ draft: 0, audited: 0, voided: 0 })
const expenseTypes = ['差旅费', '办公费', '业务招待费', '交通费', '通讯费', '培训费', '其他']
const queryParams = ref({
  expenseNo: '', expenseType: '', status: '', title: '', period: '', pageNum: 1, pageSize: 10
})
const form = ref({})
const rules = {
  expenseType: [{ required: true, message: '请选择费用类型', trigger: 'change' }],
  amount: [{ required: true, message: '请输入费用金额', trigger: 'blur' }],
  expenseDate: [{ required: true, message: '请选择费用日期', trigger: 'change' }]
}

const defaultColumns = {
  expenseNo: { label: '单据编号', visible: true },
  expenseType: { label: '费用类型', visible: true },
  title: { label: '费用摘要', visible: true },
  amount: { label: '金额', visible: true },
  expenseDate: { label: '费用日期', visible: true },
  period: { label: '会计期间', visible: true },
  status: { label: '状态', visible: true },
  auditInfo: { label: '审核信息', visible: true },
  remark: { label: '备注', visible: true }
}

function loadColumnVisibility() {
  try {
    const saved = localStorage.getItem('fin_expense_columns')
    if (saved) {
      const parsed = JSON.parse(saved)
      const result = {}
      Object.keys(defaultColumns).forEach(key => {
        result[key] = { label: defaultColumns[key].label, visible: parsed[key] !== undefined ? parsed[key] : defaultColumns[key].visible }
      })
      return result
    }
  } catch (e) {}
  return { ...defaultColumns }
}

const columns = ref(loadColumnVisibility())

function fmt(v, digits = 2) {
  return Number(v || 0).toLocaleString('zh-CN', { minimumFractionDigits: digits, maximumFractionDigits: digits })
}

function formatPeriod(p) {
  if (!p || p.length !== 6) return p || ''
  return `${p.slice(0, 4)}年${p.slice(4)}月`
}

function statusText(s) {
  return { '0': '草稿', '1': '已审核', '2': '已作废' }[s] || s
}

function statusBadge(s) {
  return { '0': 'badge-orange', '1': 'badge-green', '2': 'badge-gray' }[s] || 'badge-gray'
}

/** 组装查询条件（含日期区间） */
function buildQuery() {
  const q = { ...queryParams.value }
  if (dateRange.value && dateRange.value.length === 2) {
    q.params = { beginDate: dateRange.value[0], endDate: dateRange.value[1] }
  }
  return q
}

function getList() {
  loading.value = true
  listExpense(buildQuery()).then(res => {
    list.value = res.rows
    total.value = res.total
  }).finally(() => {
    loading.value = false
  })
  loadStats()
}

/** 统计：一次调用返回总金额与各状态单数 */
function loadStats() {
  const base = buildQuery()
  delete base.status
  delete base.pageNum
  delete base.pageSize
  summaryExpense(base).then(res => {
    summary.value = { totalAmount: res.data?.totalAmount || 0 }
    const map = {}
    ;(res.data?.stats || []).forEach(s => { map[s.status] = Number(s.cnt) })
    stats.value = { draft: map['0'] || 0, audited: map['1'] || 0, voided: map['2'] || 0 }
  })
}

function handleQuery() {
  showAdvanced.value = false
  queryParams.value.pageNum = 1
  getList()
}

function resetQuery() {
  dateRange.value = []
  queryParams.value = { expenseNo: '', expenseType: '', status: '', title: '', period: '', pageNum: 1, pageSize: 10 }
  handleQuery()
}

function reset() {
  form.value = { expenseId: null, expenseType: '', title: '', amount: null, expenseDate: '', remark: '' }
}

function handleAdd() {
  reset()
  visible.value = true
}

function handleUpdate(row) {
  getExpense(row.expenseId).then(res => {
    form.value = res.data
    visible.value = true
  })
}

function submitForm() {
  proxy.$refs['formRef'].validate(valid => {
    if (!valid) return
    const req = form.value.expenseId ? updateExpense : addExpense
    req(form.value).then(res => {
      proxy.$modal.msgSuccess(form.value.expenseId ? '修改成功' : '新增成功')
      visible.value = false
      getList()
    })
  })
}

/** 审核：1通过 0驳回 */
function handleAudit(row, auditStatus) {
  const action = auditStatus === '1' ? '通过' : '驳回'
  proxy.$modal.confirm(`确认${action}费用单「${row.expenseNo}」吗？`).then(() => {
    return auditExpense(row.expenseId, auditStatus, '')
  }).then(() => {
    getList()
    proxy.$modal.msgSuccess(`${action}成功`)
  }).catch(() => {})
}

/** 已审核单据作废，草稿单据删除 */
function handleVoidOrDelete(row) {
  if (row.status === '1') {
    proxy.$modal.confirm(`确认作废费用单「${row.expenseNo}」吗？作废后不可恢复。`).then(() => {
      return voidExpense(row.expenseId)
    }).then(() => {
      getList()
      proxy.$modal.msgSuccess('作废成功')
    }).catch(() => {})
  } else {
    proxy.$modal.confirm(`确认删除费用单「${row.expenseNo}」吗？`).then(() => {
      return delExpense(row.expenseId)
    }).then(() => {
      getList()
      proxy.$modal.msgSuccess('删除成功')
    }).catch(() => {})
  }
}

function handleExport() {
  proxy.download('/fin/expense/export', buildQuery(), `expense_${new Date().getTime()}.xlsx`)
}

onMounted(() => {
  getList()
  applySavedWidths()
})
</script>

<style scoped>
/* ===== Design Tokens（对齐 fin/budget 页面） ===== */
.fin-expense-page {
  padding-top: 10px;
  --brand-50:#eef2ff; --brand-100:#e0e7ff; --brand-200:#c7d2fe; --brand-500:#6366f1; --brand-600:#4f46e5; --brand-700:#4338ca;
  --ink-900:#0f172a; --ink-700:#334155; --ink-500:#64748b; --ink-400:#94a3b8; --ink-300:#cbd5e1; --ink-200:#e2e8f0; --ink-100:#f1f5f9; --ink-50:#f8fafc;
  --amber-50:#fffbeb; --amber-500:#f59e0b; --amber-700:#b45309;
  --green-50:#ecfdf5; --green-500:#10b981; --green-700:#047857;
  --red-50:#fef2f2; --red-500:#ef4444; --red-700:#b91c1c;
  --r-sm:6px; --r-md:10px; --r-lg:14px;
  --shadow-card:0 1px 0 rgba(15,23,42,.04), 0 1px 2px rgba(15,23,42,.04);
  --ease-out:cubic-bezier(.16,.84,.44,1);
  font-feature-settings:"tnum" 1;
  color: var(--ink-900);
}

.fin-expense-page .surface { background:#fff; border:1px solid var(--ink-200); border-radius:var(--r-lg); box-shadow:var(--shadow-card); overflow:hidden; margin-bottom:8px; }

.fin-expense-page .stat-card {
  background:#fff; border:1px solid var(--ink-200); border-radius:var(--r-lg);
  box-shadow:var(--shadow-card); padding:16px 18px; text-align:center;
  transition:all .15s var(--ease-out);
}
.fin-expense-page .stat-card:hover { border-color:var(--brand-200); box-shadow:0 4px 12px -2px rgba(99,102,241,.12); }
.fin-expense-page .stat-card .stat-label { font-size:13px; color:var(--ink-500); margin-bottom:8px; }
.fin-expense-page .stat-card .stat-value { font-size:22px; font-weight:700; color:var(--ink-900); font-variant-numeric:tabular-nums; }
.fin-expense-page .stat-card.stat-success .stat-value { color:var(--green-500); }
.fin-expense-page .stat-card.stat-warning .stat-value { color:var(--amber-500); }
.fin-expense-page .stat-card.stat-danger .stat-value { color:var(--red-500); }

.fin-expense-page .filter-card { padding:14px 20px 16px; }
.fin-expense-page .filter-card .filter-head { display:flex; align-items:center; justify-content:space-between; margin-bottom:12px; }
.fin-expense-page .filter-card .filter-title { display:flex; align-items:center; gap:8px; font-size:14px; font-weight:600; color:var(--ink-700); }
.fin-expense-page .filter-card .filter-title .glyph { width:4px; height:14px; background:var(--brand-600); border-radius:2px; }
.fin-expense-page .filter-card .filter-bar { display:grid; grid-template-columns:repeat(4, minmax(0,1fr)); gap:12px 16px; }
.fin-expense-page .filter-card .filter-actions { display:flex; align-items:center; justify-content:space-between; margin-top:14px; padding-top:14px; border-top:1px dashed var(--ink-200); }
.fin-expense-page .filter-card .filter-info { font-size:13px; color:var(--ink-500); display:flex; align-items:center; gap:6px; }
.fin-expense-page .filter-card .filter-buttons { display:flex; gap:8px; }

.fin-expense-page .field { display:flex; flex-direction:column; gap:6px; }
.fin-expense-page .field label { font-size:14px; font-weight:500; color:var(--ink-700); }
.fin-expense-page .field .control { display:flex; align-items:center; height:36px; padding:0 12px; background:#fff; border:1px solid var(--ink-200); border-radius:var(--r-sm); transition:border-color .15s var(--ease-out), box-shadow .15s var(--ease-out); }
.fin-expense-page .field .control:focus-within { border-color:var(--brand-500); box-shadow:0 0 0 3px rgba(99,102,241,.15); }
.fin-expense-page .field .control :deep(.el-input__wrapper) { box-shadow:none !important; background:transparent !important; padding:0; height:34px; }
.fin-expense-page .field .control :deep(.el-input__inner) { border:0; background:transparent; font-size:14px; color:var(--ink-900); height:34px; line-height:34px; }
.fin-expense-page .field .control :deep(.el-select) { width:100%; }
.fin-expense-page .field .control :deep(.el-select .el-select__wrapper) { box-shadow:none !important; background:transparent !important; padding:0; min-height:34px; height:34px; }
.fin-expense-page .field .control :deep(.el-date-editor) { width:100%; }
.fin-expense-page .field .control :deep(.el-date-editor .el-input__wrapper) { box-shadow:none !important; background:transparent !important; padding:0; height:34px; }

.fin-expense-page .toolbar { display:flex; align-items:center; justify-content:space-between; padding:12px 20px; border-bottom:1px solid var(--ink-200); background:var(--ink-50); }
.fin-expense-page .toolbar .left { display:flex; gap:8px; align-items:center; flex-wrap:wrap; }
.fin-expense-page .toolbar .right { display:flex; gap:8px; align-items:center; }

.fin-expense-page .table-wrap { overflow-x:auto; }
.fin-expense-page .app-table { --el-table-bg-color:#fff; --el-table-header-bg-color:var(--ink-50); --el-table-row-hover-bg-color:#fafbff; --el-table-border-color:var(--ink-200); --el-table-text-color:var(--ink-700); --el-table-header-text-color:var(--ink-500); }
.fin-expense-page .el-table :deep(.el-table__header th) { background:var(--ink-50) !important; color:var(--ink-500); font-weight:600; font-size:14px; padding:12px 16px; border-bottom:1px solid var(--ink-200); }
.fin-expense-page .el-table :deep(.el-table__body td) { padding:14px 16px; border-bottom:1px solid var(--ink-100); color:var(--ink-700); }
.fin-expense-page .amount-cell { font-variant-numeric:tabular-nums; }

.fin-expense-page .badge { display:inline-flex; align-items:center; gap:5px; padding:3px 9px; border-radius:999px; font-size:13px; font-weight:600; line-height:1; border:1px solid transparent; }
.fin-expense-page .badge .dot { width:6px; height:6px; border-radius:50%; }
.fin-expense-page .badge.badge-green { background:var(--green-50); color:var(--green-700); border-color:#a7f3d0; }
.fin-expense-page .badge.badge-green .dot { background:var(--green-500); }
.fin-expense-page .badge.badge-orange { background:var(--amber-50); color:var(--amber-700); border-color:#fde68a; }
.fin-expense-page .badge.badge-orange .dot { background:var(--amber-500); }
.fin-expense-page .badge.badge-gray { background:var(--ink-100); color:var(--ink-500); border-color:var(--ink-200); }
.fin-expense-page .badge.badge-gray .dot { background:var(--ink-400); }

.fin-expense-page .pagination-container { display:flex; align-items:center; justify-content:flex-end; padding:14px 20px; background:#fff; }
.fin-expense-page .pagination-container :deep(.el-pagination) { justify-content:flex-end; }

@media (max-width:1100px) { .fin-expense-page .filter-card .filter-bar { grid-template-columns:repeat(2,1fr); } }
@media (max-width:720px) { .fin-expense-page .filter-card .filter-bar { grid-template-columns:1fr; } .fin-expense-page .toolbar { flex-wrap:wrap; gap:10px; } }
</style>
