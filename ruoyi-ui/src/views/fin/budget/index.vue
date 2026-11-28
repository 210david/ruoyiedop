<template>
  <div class="app-container fin-budget-page">
    <!-- ===== 预算总览（stat-card，对齐财务模块其他页面） ===== -->
    <el-row :gutter="12" class="mb8">
      <el-col :span="6">
        <div class="stat-card">
          <div class="stat-label">{{ period ? formatPeriod(period) : '全部期间' }} 预算总额（元）</div>
          <div class="stat-value">{{ fmt(sum.budget) }}</div>
        </div>
      </el-col>
      <el-col :span="6">
        <div class="stat-card stat-danger">
          <div class="stat-label">已执行合计（元）</div>
          <div class="stat-value">{{ fmt(sum.used) }}</div>
        </div>
      </el-col>
      <el-col :span="6">
        <div class="stat-card stat-success">
          <div class="stat-label">预算条目数</div>
          <div class="stat-value">{{ list.length || 0 }}<span class="stat-unit">条</span></div>
        </div>
      </el-col>
      <el-col :span="6">
        <div class="stat-card" :class="overallRate > 100 ? 'stat-warning' : 'stat-warning'">
          <div class="stat-label">综合执行率</div>
          <div class="stat-value">{{ overallRate }}<span v-if="overallRate !== '—'" class="stat-unit">%</span></div>
        </div>
      </el-col>
    </el-row>

    <!-- ===== 筛选条件卡片 ===== -->
    <div class="surface filter-card" v-show="showSearch">
      <div class="filter-head">
        <div class="filter-title"><span class="glyph"></span>筛选条件</div>
      </div>
      <div class="filter-bar">
        <div class="field">
          <label>会计期间</label>
          <div class="control">
            <el-select v-model="period" placeholder="全部" clearable filterable @change="handleQuery">
              <template #prefix><el-icon><Filter /></el-icon></template>
              <el-option v-for="p in periodOptions" :key="p" :label="formatPeriod(p)" :value="p" />
            </el-select>
          </div>
        </div>
        <div class="field">
          <label>科目编码</label>
          <div class="control">
            <el-input v-model="queryParams.subjectCode" placeholder="支持前缀匹配（含下级科目）" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <label>科目名称</label>
          <div class="control">
            <el-input v-model="queryParams.subjectName" placeholder="请输入科目名称" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
      </div>
      <div class="filter-actions">
        <div class="filter-info">
          <el-icon><Filter /></el-icon> 执行数实时汇总自已审核/已记账凭证，支持回车快速搜索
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
          <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['fin:budget:add']">新增预算</el-button>
          <el-button icon="Download" @click="handleExport" v-hasPermi="['fin:budget:export']">导出</el-button>
          <span class="form-tip">执行率 = 已执行金额 ÷ 预算金额；超额显示红色提示</span>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="fin_budget_index" />
        </div>
      </div>

      <div class="table-wrap">
        <el-table ref="tableRef" v-loading="loading" :data="list" border @header-dragend="onHeaderDragEnd" class="app-table">
          <el-table-column type="index" label="序号" key="序号" :width="colWidth('序号', 85)" resizable align="center" />
          <el-table-column label="会计期间" prop="period" key="period" :width="colWidth('period', 110)" resizable align="center" v-if="columns.period.visible">
            <template #default="scope">{{ formatPeriod(scope.row.period) }}</template>
          </el-table-column>
          <el-table-column label="科目编码" prop="subjectCode" key="subjectCode" :width="colWidth('subjectCode', 120)" resizable align="center" v-if="columns.subjectCode.visible" />
          <el-table-column label="科目名称" prop="subjectName" key="subjectName" :min-width="colWidth('subjectName', 160)" resizable align="center" show-overflow-tooltip v-if="columns.subjectName.visible" />
          <el-table-column label="预算金额" prop="budgetAmount" key="budgetAmount" :width="colWidth('budgetAmount', 140)" resizable align="center" class-name="col-num" v-if="columns.budgetAmount.visible">
            <template #default="scope">
              <span class="amount-cell">{{ fmt(scope.row.budgetAmount) }}</span>
            </template>
          </el-table-column>
          <el-table-column label="已执行金额" prop="usedAmount" key="usedAmount" :width="colWidth('usedAmount', 140)" resizable align="center" class-name="col-num" v-if="columns.usedAmount.visible">
            <template #default="scope">
              <span class="amount-cell" :class="{ 'text-danger': Number(scope.row.usedAmount) > Number(scope.row.budgetAmount) }">{{ fmt(scope.row.usedAmount) }}</span>
            </template>
          </el-table-column>
          <el-table-column label="执行率" prop="rate" key="rate" :width="colWidth('rate', 150)" resizable align="center" class-name="col-num" v-if="columns.rate.visible">
            <template #default="scope">
              <el-progress
                :percentage="ratePct(scope.row)"
                :color="rateColor(scope.row)"
                :stroke-width="10"
                :show-text="false" />
              <span class="rate-text">{{ rateText(scope.row) }}</span>
            </template>
            <template #header>
              <span>执行率</span>
            </template>
          </el-table-column>
          <el-table-column label="执行状态" key="execStatus" :width="colWidth('execStatus', 110)" resizable align="center" v-if="columns.execStatus.visible">
            <template #default="scope">
              <span class="badge" :class="badgeClass(scope.row)">
                <span class="dot"></span>{{ badgeText(scope.row) }}
              </span>
            </template>
          </el-table-column>
          <el-table-column label="备注" prop="remark" key="remark" :min-width="colWidth('remark', 140)" resizable align="center" show-overflow-tooltip v-if="columns.remark.visible">
            <template #default="scope">{{ scope.row.remark || '—' }}</template>
          </el-table-column>
          <el-table-column label="操作" width="140" align="center" fixed="right" class-name="col-action">
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="primary" icon="Edit" @click="handleUpdate(scope.row)" v-hasPermi="['fin:budget:edit']">修改</el-button>
                <el-button link type="danger" icon="Delete" @click="handleDelete(scope.row)" v-hasPermi="['fin:budget:remove']">删除</el-button>
              </div>
            </template>
          </el-table-column>
        </el-table>
      </div>

      <div class="pagination-container">
        <pagination :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
      </div>
    </div>

    <!-- ===== 新增/修改预算弹窗 ===== -->
    <el-dialog :title="form.budgetId ? '修改预算' : '新增预算'" v-model="visible" width="520px" append-to-body draggable class="rd-dialog">
      <el-form ref="formRef" :model="form" :rules="rules" label-width="92px">
        <el-form-item label="会计期间" prop="period">
          <el-select v-model="form.period" placeholder="请选择会计期间" filterable style="width: 100%">
            <el-option v-for="p in periodOptions" :key="p" :label="formatPeriod(p)" :value="p" />
          </el-select>
        </el-form-item>
        <el-form-item label="预算科目" prop="subjectCode">
          <el-select v-model="form.subjectCode" placeholder="请选择预算科目" filterable style="width: 100%">
            <el-option
              v-for="s in subjectOptions"
              :key="s.subjectCode"
              :label="s.subjectCode + ' ' + s.subjectName"
              :value="s.subjectCode" />
          </el-select>
          <div class="form-tip">建议选择损益类费用科目；执行数按科目编码前缀汇总，含下级科目</div>
        </el-form-item>
        <el-form-item label="预算金额" prop="budgetAmount">
          <el-input-number v-model="form.budgetAmount" :min="0.01" :precision="2" :step="1000" style="width: 100%" />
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

<script setup name="FinBudget">
import { listBudget, getBudget, addBudget, updateBudget, delBudget } from '@/api/fin/budget'
import { listAllEnabledSubject } from '@/api/fin/subject'
import { useColumnResize } from '@/composables/useColumnResize'

const { proxy } = getCurrentInstance()
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('fin_budget_index')

const loading = ref(false)
const list = ref([])
const total = ref(0)
const visible = ref(false)
const showSearch = ref(true)
const subjectOptions = ref([])
const period = ref('')
const queryParams = ref({
  period: '', subjectCode: '', subjectName: '', pageNum: 1, pageSize: 10
})
const form = ref({})
const rules = {
  period: [{ required: true, message: '请选择会计期间', trigger: 'change' }],
  subjectCode: [{ required: true, message: '请选择预算科目', trigger: 'change' }],
  budgetAmount: [{ required: true, message: '请输入预算金额', trigger: 'blur' }]
}

const defaultColumns = {
  period: { label: '会计期间', visible: true },
  subjectCode: { label: '科目编码', visible: true },
  subjectName: { label: '科目名称', visible: true },
  budgetAmount: { label: '预算金额', visible: true },
  usedAmount: { label: '已执行金额', visible: true },
  rate: { label: '执行率', visible: true },
  execStatus: { label: '执行状态', visible: true },
  remark: { label: '备注', visible: true }
}

function loadColumnVisibility() {
  try {
    const saved = localStorage.getItem('fin_budget_columns')
    if (saved) {
      const parsed = JSON.parse(saved)
      const result = {}
      Object.keys(defaultColumns).forEach(key => {
        result[key] = {
          label: defaultColumns[key].label,
          visible: parsed[key] !== undefined ? parsed[key] : defaultColumns[key].visible
        }
      })
      return result
    }
  } catch (e) {}
  return { ...defaultColumns }
}

const columns = ref(loadColumnVisibility())

/** 近 24 个月期间选项 */
const periodOptions = computed(() => {
  const now = new Date()
  const arr = []
  for (let i = 0; i < 24; i++) {
    const d = new Date(now.getFullYear(), now.getMonth() - i, 1)
    arr.push(`${d.getFullYear()}${String(d.getMonth() + 1).padStart(2, '0')}`)
  }
  return arr
})

/** 总览统计（基于当前页合计，口径与列表一致） */
const sum = computed(() => {
  let budget = 0, used = 0
  list.value.forEach(row => {
    budget += Number(row.budgetAmount || 0)
    used += Number(row.usedAmount || 0)
  })
  return { budget, used }
})

const overallRate = computed(() => {
  if (!sum.value.budget) return '—'
  return ((sum.value.used / sum.value.budget) * 100).toFixed(2).replace(/\.00$/, '')
})

function fmt(v, digits = 2) {
  return Number(v || 0).toLocaleString('zh-CN',
    { minimumFractionDigits: digits, maximumFractionDigits: digits })
}

function formatPeriod(p) {
  if (!p || p.length !== 6) return p || ''
  return `${p.slice(0, 4)}年${p.slice(4)}月`
}

function rateOf(row) {
  if (!Number(row.budgetAmount)) return null
  return Number(row.usedAmount || 0) / Number(row.budgetAmount)
}

function ratePct(row) {
  const r = rateOf(row)
  if (r === null) return 0
  return Math.min(Math.round(r * 10000) / 100, 100)
}

function rateText(row) {
  const r = rateOf(row)
  if (r === null) return '—'
  return (r * 100).toFixed(2).replace(/\.00$/, '') + '%'
}

function rateColor(row) {
  const r = rateOf(row)
  if (r === null) return '#dcdfe6'
  if (r > 1) return '#f56c6c'
  if (r > 0.9) return '#e6a23c'
  return '#67c23a'
}

function badgeClass(row) {
  const r = rateOf(row)
  if (r === null) return 'badge-gray'
  if (r > 1) return 'badge-red'
  if (r > 0.9) return 'badge-orange'
  return 'badge-green'
}

function badgeText(row) {
  const r = rateOf(row)
  if (r === null) return '无执行'
  if (r > 1) return '已超支'
  if (r > 0.9) return '接近上限'
  return '执行中'
}

function getList() {
  loading.value = true
  listBudget({ ...queryParams.value, period: period.value || undefined }).then(res => {
    list.value = res.rows
    total.value = res.total
  }).finally(() => {
    loading.value = false
  })
}

function loadSubjects() {
  listAllEnabledSubject().then(res => {
    subjectOptions.value = res.data || []
  })
}

function handleQuery() {
  queryParams.value.pageNum = 1
  getList()
}

function resetQuery() {
  period.value = ''
  queryParams.value = { period: '', subjectCode: '', subjectName: '', pageNum: 1, pageSize: 10 }
  handleQuery()
}

function reset() {
  form.value = { budgetId: null, period: '', subjectCode: '', budgetAmount: null, remark: '' }
}

function handleAdd() {
  reset()
  visible.value = true
}

function handleUpdate(row) {
  getBudget(row.budgetId).then(res => {
    form.value = res.data
    visible.value = true
  })
}

function submitForm() {
  proxy.$refs['formRef'].validate(valid => {
    if (!valid) return
    const req = form.value.budgetId ? updateBudget : addBudget
    req(form.value).then(res => {
      proxy.$modal.msgSuccess(form.value.budgetId ? '修改成功' : '新增成功')
      visible.value = false
      getList()
    })
  })
}

function handleDelete(row) {
  proxy.$modal.confirm(`确认删除 ${formatPeriod(row.period)} 科目「${row.subjectName}」的预算吗？`).then(() => {
    return delBudget(row.budgetId)
  }).then(() => {
    getList()
    proxy.$modal.msgSuccess('删除成功')
  }).catch(() => {})
}

function handleExport() {
  proxy.download('/fin/budget/export', { ...queryParams.value, period: period.value || undefined }, `budget_${new Date().getTime()}.xlsx`)
}

onMounted(() => {
  getList()
  loadSubjects()
  applySavedWidths()
})
</script>

<style scoped>
/* ===== Design Tokens（对齐 fin/ar、fin/provision 页面） ===== */
.fin-budget-page {
  padding-top: 10px;
  --brand-50:#eef2ff; --brand-100:#e0e7ff; --brand-200:#c7d2fe; --brand-500:#6366f1; --brand-600:#4f46e5; --brand-700:#4338ca;
  --ink-900:#0f172a; --ink-700:#334155; --ink-500:#64748b; --ink-400:#94a3b8; --ink-300:#cbd5e1; --ink-200:#e2e8f0; --ink-100:#f1f5f9; --ink-50:#f8fafc;
  --amber-50:#fffbeb; --amber-500:#f59e0b; --amber-700:#b45309;
  --blue-50:#eff6ff; --blue-500:#3b82f6; --blue-700:#1d4ed8;
  --green-50:#ecfdf5; --green-500:#10b981; --green-700:#047857;
  --red-50:#fef2f2; --red-500:#ef4444; --red-700:#b91c1c;
  --r-sm:6px; --r-md:10px; --r-lg:14px;
  --shadow-card:0 1px 0 rgba(15,23,42,.04), 0 1px 2px rgba(15,23,42,.04);
  --ease-out:cubic-bezier(.16,.84,.44,1);
  font-feature-settings:"tnum" 1;
  color: var(--ink-900);
}

/* ===== Surface Card ===== */
.fin-budget-page .surface { background:#fff; border:1px solid var(--ink-200); border-radius:var(--r-lg); box-shadow:var(--shadow-card); overflow:hidden; margin-bottom:8px; }

/* ===== stat-card（对齐应收/存货跌价页面） ===== */
.fin-budget-page .stat-card {
  background:#fff; border:1px solid var(--ink-200); border-radius:var(--r-lg);
  box-shadow:var(--shadow-card); padding:16px 18px; text-align:center;
  transition:all .15s var(--ease-out);
}
.fin-budget-page .stat-card:hover { border-color:var(--brand-200); box-shadow:0 4px 12px -2px rgba(99,102,241,.12); }
.fin-budget-page .stat-card .stat-label { font-size:13px; color:var(--ink-500); margin-bottom:8px; }
.fin-budget-page .stat-card .stat-value { font-size:22px; font-weight:700; color:var(--ink-900); font-variant-numeric:tabular-nums; }
.fin-budget-page .stat-card.stat-success .stat-value { color:var(--green-500); }
.fin-budget-page .stat-card.stat-warning .stat-value { color:var(--amber-500); }
.fin-budget-page .stat-card.stat-danger .stat-value { color:var(--red-500); }

/* ===== Filter Card ===== */
.fin-budget-page .filter-card { padding:14px 20px 16px; }
.fin-budget-page .filter-card .filter-head { display:flex; align-items:center; justify-content:space-between; margin-bottom:12px; }
.fin-budget-page .filter-card .filter-title { display:flex; align-items:center; gap:8px; font-size:14px; font-weight:600; color:var(--ink-700); }
.fin-budget-page .filter-card .filter-title .glyph { width:4px; height:14px; background:var(--brand-600); border-radius:2px; }
.fin-budget-page .filter-card .filter-bar { display:grid; grid-template-columns:repeat(4, minmax(0,1fr)); gap:12px 16px; }
.fin-budget-page .filter-card .filter-actions { display:flex; align-items:center; justify-content:space-between; margin-top:14px; padding-top:14px; border-top:1px dashed var(--ink-200); }
.fin-budget-page .filter-card .filter-info { font-size:13px; color:var(--ink-500); display:flex; align-items:center; gap:6px; }
.fin-budget-page .filter-card .filter-buttons { display:flex; gap:8px; }

/* ===== Form Field ===== */
.fin-budget-page .field { display:flex; flex-direction:column; gap:6px; }
.fin-budget-page .field label { font-size:14px; font-weight:500; color:var(--ink-700); }
.fin-budget-page .field .control { display:flex; align-items:center; height:36px; padding:0 12px; background:#fff; border:1px solid var(--ink-200); border-radius:var(--r-sm); transition:border-color .15s var(--ease-out), box-shadow .15s var(--ease-out); }
.fin-budget-page .field .control:focus-within { border-color:var(--brand-500); box-shadow:0 0 0 3px rgba(99,102,241,.15); }
.fin-budget-page .field .control :deep(.el-input__wrapper) { box-shadow:none !important; background:transparent !important; padding:0; height:34px; }
.fin-budget-page .field .control :deep(.el-input__inner) { border:0; background:transparent; font-size:14px; color:var(--ink-900); height:34px; line-height:34px; }
.fin-budget-page .field .control :deep(.el-select) { width:100%; }
.fin-budget-page .field .control :deep(.el-select .el-select__wrapper) { box-shadow:none !important; background:transparent !important; padding:0; min-height:34px; height:34px; }

/* ===== Toolbar ===== */
.fin-budget-page .toolbar { display:flex; align-items:center; justify-content:space-between; padding:12px 20px; border-bottom:1px solid var(--ink-200); background:var(--ink-50); }
.fin-budget-page .toolbar .left { display:flex; gap:8px; align-items:center; flex-wrap:wrap; }
.fin-budget-page .toolbar .right { display:flex; gap:8px; align-items:center; }

/* ===== Table ===== */
.fin-budget-page .table-wrap { overflow-x:auto; }
.fin-budget-page .app-table { --el-table-bg-color:#fff; --el-table-header-bg-color:var(--ink-50); --el-table-row-hover-bg-color:#fafbff; --el-table-border-color:var(--ink-200); --el-table-text-color:var(--ink-700); --el-table-header-text-color:var(--ink-500); }
.fin-budget-page .el-table :deep(.el-table__header th) { background:var(--ink-50) !important; color:var(--ink-500); font-weight:600; font-size:14px; padding:12px 16px; border-bottom:1px solid var(--ink-200); }
.fin-budget-page .el-table :deep(.el-table__body td) { padding:14px 16px; border-bottom:1px solid var(--ink-100); color:var(--ink-700); }
.fin-budget-page .amount-cell { font-variant-numeric:tabular-nums; }
.fin-budget-page .text-danger { color:var(--red-700); font-weight:600; }

/* ===== Badges ===== */
.fin-budget-page .badge { display:inline-flex; align-items:center; gap:5px; padding:3px 9px; border-radius:999px; font-size:13px; font-weight:600; line-height:1; border:1px solid transparent; }
.fin-budget-page .badge .dot { width:6px; height:6px; border-radius:50%; }
.fin-budget-page .badge.badge-green { background:var(--green-50); color:var(--green-700); border-color:#a7f3d0; }
.fin-budget-page .badge.badge-green .dot { background:var(--green-500); }
.fin-budget-page .badge.badge-orange { background:var(--amber-50); color:var(--amber-700); border-color:#fde68a; }
.fin-budget-page .badge.badge-orange .dot { background:var(--amber-500); }
.fin-budget-page .badge.badge-red { background:var(--red-50); color:var(--red-700); border-color:#fecaca; }
.fin-budget-page .badge.badge-red .dot { background:var(--red-500); }
.fin-budget-page .badge.badge-gray { background:var(--ink-100); color:var(--ink-500); border-color:var(--ink-200); }
.fin-budget-page .badge.badge-gray .dot { background:var(--ink-400); }

/* ===== Pagination ===== */
.fin-budget-page .pagination-container { display:flex; align-items:center; justify-content:flex-end; padding:14px 20px; background:#fff; }
.fin-budget-page .pagination-container :deep(.el-pagination) { justify-content:flex-end; }

/* ===== Form Tip ===== */
.fin-budget-page .form-tip { font-size:11px; color:var(--ink-400); line-height:1.4; margin-top:2px; }

/* ===== Responsive ===== */
@media (max-width:1100px) { .fin-budget-page .filter-card .filter-bar { grid-template-columns:repeat(2,1fr); } }
@media (max-width:720px) { .fin-budget-page .filter-card .filter-bar { grid-template-columns:1fr; } .fin-budget-page .toolbar { flex-wrap:wrap; gap:10px; } }

.rate-text {
  margin-left: 8px;
  font-size: 12px;
  color: #606266;
}
.stat-unit {
  margin-left: 4px;
  font-size: 12px;
  font-weight: normal;
  color: #909399;
}
</style>
