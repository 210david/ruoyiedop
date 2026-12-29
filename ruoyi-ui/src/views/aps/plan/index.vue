<template>
  <div class="app-container aps-page">
    <!-- ===== Filter Card ===== -->
    <div class="surface filter-card" v-show="showSearch">
      <div class="filter-head">
        <div class="filter-title"><span class="glyph"></span> 筛选条件</div>
        <a class="adv-link" :class="{ 'is-open': showAdvanced }" @click.prevent="showAdvanced = !showAdvanced">
          <span>{{ showAdvanced ? '收起' : '高级筛选' }}</span>
          <el-icon class="chev"><ArrowDown /></el-icon>
        </a>
      </div>
      <div class="filter-bar">
        <div class="field"><div class="control">
            <el-input v-model="queryParams.planNo" placeholder="计划编号" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field"><div class="control">
            <el-input v-model="queryParams.orderNo" placeholder="订单号" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field"><div class="control">
            <el-input v-model="queryParams.productName" placeholder="产品名称" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field" v-show="showAdvanced"><div class="control">
            <el-select v-model="queryParams.priority" placeholder="优先级" clearable style="width: 100%">
              <el-option v-for="d in aps_priority" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
      </div>
      <div class="filter-actions">
        <div class="filter-info"><el-icon><Filter /></el-icon> 支持回车快速搜索</div>
        <div class="filter-buttons">
          <el-button icon="RefreshLeft" @click="resetQuery">重置</el-button>
          <el-button type="primary" icon="Search" @click="handleQuery">搜索</el-button>
        </div>
      </div>
    </div>

    <!-- ===== Table Section ===== -->
    <div class="surface">
      <div class="status-tabs">
        <div class="tabs-track">
          <button class="status-tab" :class="{ 'is-active': activeStatusTab === 'all' }" @click="handleStatusTabClick('all')">
            <span class="dot"></span><span>全部</span><span class="count">{{ statusCounts.all || 0 }}</span>
          </button>
          <button v-for="d in aps_plan_status" :key="d.value" class="status-tab" :class="[statusTabClass(d.value), { 'is-active': activeStatusTab === d.value }]" @click="handleStatusTabClick(d.value)">
            <span class="dot"></span><span>{{ d.label }}</span><span class="count">{{ statusCounts[d.value] || 0 }}</span>
          </button>
        </div>
        <button class="tip-pill" @click="showStatusHelp = true"><el-icon><WarningFilled /></el-icon><span>业务操作说明</span></button>
      </div>
      <div class="toolbar">
        <div class="left">
          <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['aps:plan:add']">手工新增</el-button>
          <el-button type="success" plain icon="Position" :disabled="multiple" @click="handleIssue(ids[0] && selectedRows[0])" v-hasPermi="['aps:plan:issue']">下发</el-button>
          <button type="button" class="btn-soft is-danger-outline" :disabled="multiple" @click="handleDelete" v-hasPermi="['aps:plan:remove']">
            <el-icon><Delete /></el-icon> 删除
          </button>
          <div class="toolbar-divider"></div>
          <button type="button" class="btn-soft is-outline" @click="handleExport" v-hasPermi="['aps:plan:export']">
            <el-icon><Download /></el-icon> 导出
          </button>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="aps_plan_columns" />
        </div>
      </div>

      <div class="table-wrap">
        <el-table ref="tableRef" v-loading="loading" :data="planList" border @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd" class="app-table">
          <el-table-column type="selection" width="55" align="center" />
          <el-table-column type="index" label="序号" :width="colWidth('序号', 70)" resizable align="center" />
          <el-table-column label="计划编号" prop="planNo" :width="colWidth('planNo', 170)" resizable v-if="columns.planNo.visible">
            <template #default="scope"><span class="col-mono">{{ scope.row.planNo }}</span></template>
          </el-table-column>
          <el-table-column label="订单号" prop="orderNo" :width="colWidth('orderNo', 150)" resizable v-if="columns.orderNo.visible">
            <template #default="scope"><span class="col-mono">{{ scope.row.orderNo || '手工' }}</span></template>
          </el-table-column>
          <el-table-column label="客户名称" prop="customerName" :min-width="colWidth('customerName', 140)" resizable show-overflow-tooltip v-if="columns.customerName.visible" />
          <el-table-column label="产品名称" prop="productName" :min-width="colWidth('productName', 160)" resizable show-overflow-tooltip v-if="columns.productName.visible" />
          <el-table-column label="计划数量" prop="planQty" :width="colWidth('planQty', 100)" resizable align="right" v-if="columns.planQty.visible" />
          <el-table-column label="计划开始" prop="planStart" :width="colWidth('planStart', 110)" resizable align="center" v-if="columns.planStart.visible">
            <template #default="scope">{{ (scope.row.planStart || '-').substring(0, 10) }}</template>
          </el-table-column>
          <el-table-column label="计划完工" prop="planFinish" :width="colWidth('planFinish', 110)" resizable align="center" v-if="columns.planFinish.visible">
            <template #default="scope">{{ (scope.row.planFinish || '-').substring(0, 10) }}</template>
          </el-table-column>
          <el-table-column label="优先级" prop="priority" :width="colWidth('优先级', 80)" resizable align="center" v-if="columns.priority.visible">
            <template #default="scope"><dict-tag :options="aps_priority" :value="scope.row.priority" /></template>
          </el-table-column>
          <el-table-column label="计划状态" prop="planStatus" :width="colWidth('planStatus', 100)" resizable align="center" v-if="columns.planStatus.visible">
            <template #default="scope">
              <span class="badge" :class="statusBadgeClass(scope.row.planStatus)">
                <span class="dot"></span>{{ statusLabel(scope.row.planStatus) }}
              </span>
            </template>
          </el-table-column>
          <el-table-column label="下发人" prop="issueBy" :width="colWidth('issueBy', 90)" resizable align="center" v-if="columns.issueBy.visible">
            <template #default="scope">{{ scope.row.issueBy || '-' }}</template>
          </el-table-column>
          <el-table-column label="创建时间" prop="createTime" :width="colWidth('createTime', 160)" resizable align="center" v-if="columns.createTime.visible" />
          <el-table-column label="操作" :width="colWidth('操作', 190)" align="center" fixed="right" class-name="col-action">
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="success" icon="Position" @click="handleIssue(scope.row)" v-if="scope.row.planStatus === '0'" v-hasPermi="['aps:plan:issue']">下发</el-button>
                <el-button link type="primary" icon="Edit" @click="handleUpdate(scope.row)" v-if="scope.row.planStatus === '0' || scope.row.planStatus === '1'" v-hasPermi="['aps:plan:edit']">修改</el-button>
                <el-button link type="warning" icon="CircleClose" @click="handleCancel(scope.row)" v-if="scope.row.planStatus === '0' || scope.row.planStatus === '1'" v-hasPermi="['aps:plan:cancel']">取消</el-button>
                <el-button link type="danger" icon="Delete" @click="handleDelete(scope.row)" v-if="scope.row.planStatus === '0' || scope.row.planStatus === '4'" v-hasPermi="['aps:plan:remove']">删除</el-button>
              </div>
            </template>
          </el-table-column>
        </el-table>
      </div>

      <pagination v-show="total > 0" :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
    </div>

    <!-- 手工新增/修改对话框 -->
    <el-dialog v-model="open" width="760px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg></div>
          <span class="rd-detail-header-title">{{ title }}</span>
        </div>
      </template>
      <el-form ref="planRef" :model="form" :rules="rules" label-width="100px">
        <el-row :gutter="20">
          <el-col :span="12"><el-form-item label="计划名称" prop="planName"><el-input v-model="form.planName" placeholder="请输入计划名称" /></el-form-item></el-col>
          <el-col :span="12"><el-form-item label="产品名称" prop="productName"><el-input v-model="form.productName" placeholder="请输入产品名称" /></el-form-item></el-col>
        </el-row>
        <el-row :gutter="20">
          <el-col :span="12"><el-form-item label="产品编码" prop="productCode"><el-input v-model="form.productCode" placeholder="与生效工艺匹配的产品编码" /></el-form-item></el-col>
          <el-col :span="12"><el-form-item label="计划数量" prop="planQty"><el-input-number v-model="form.planQty" :min="0.01" :precision="2" style="width: 100%" /></el-form-item></el-col>
        </el-row>
        <el-row :gutter="20">
          <el-col :span="12"><el-form-item label="计划开始" prop="planStart"><el-date-picker v-model="form.planStart" type="date" value-format="YYYY-MM-DD" style="width: 100%" /></el-form-item></el-col>
          <el-col :span="12"><el-form-item label="计划完工" prop="planFinish"><el-date-picker v-model="form.planFinish" type="date" value-format="YYYY-MM-DD" style="width: 100%" /></el-form-item></el-col>
        </el-row>
        <el-row :gutter="20">
          <el-col :span="12"><el-form-item label="优先级" prop="priority">
            <el-select v-model="form.priority" style="width: 100%">
              <el-option v-for="d in aps_priority" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </el-form-item></el-col>
          <el-col :span="12"><el-form-item label="出口订单" prop="isExport"><el-switch v-model="form.isExport" active-value="1" inactive-value="0" /></el-form-item></el-col>
        </el-row>
        <el-form-item label="备注" prop="remark"><el-input v-model="form.remark" type="textarea" placeholder="请输入内容" /></el-form-item>
      </el-form>
      <template #footer>
        <div class="dialog-footer">
          <el-button type="primary" @click="submitForm">确 定</el-button>
          <el-button @click="cancel">取 消</el-button>
        </div>
      </template>
    </el-dialog>

    <!-- 下发确认对话框 -->
    <el-dialog v-model="issueOpen" width="520px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M22 2 11 13"/><path d="M22 2 15 22l-4-9-9-4z"/></svg></div>
          <span class="rd-detail-header-title">计划下发</span>
        </div>
      </template>
      <el-alert type="info" :closable="false" show-icon style="margin-bottom: 16px"
        title="下发将一键生成 APS 生产工单（AP 前缀），工单按产品编码自动引用最新生效工艺并快照版本号；下发后计划不可再修改，如需调整请先修改计划再下发" />
      <el-descriptions :column="1" border v-if="issueRow">
        <el-descriptions-item label="计划编号">{{ issueRow.planNo }}</el-descriptions-item>
        <el-descriptions-item label="产品">{{ issueRow.productName }}（{{ issueRow.productCode }}）</el-descriptions-item>
        <el-descriptions-item label="计划数量">{{ issueRow.planQty }}</el-descriptions-item>
      </el-descriptions>
      <template #footer>
        <el-button type="primary" @click="submitIssue">确认下发</el-button>
        <el-button @click="issueOpen = false">取 消</el-button>
      </template>
    </el-dialog>

    <!-- 取消对话框 -->
    <el-dialog v-model="cancelOpen" width="520px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="15" y1="9" x2="9" y2="15"/><line x1="9" y1="9" x2="15" y2="15"/></svg></div>
          <span class="rd-detail-header-title">计划取消</span>
        </div>
      </template>
      <el-form ref="cancelRef" :model="cancelForm" :rules="{ reason: [{ required: true, message: '请填写取消原因', trigger: 'blur' }] }" label-width="100px">
        <el-alert type="warning" :closable="false" show-icon style="margin-bottom: 16px" title="已下发计划取消时将联动关闭未开工的工单；执行中/已完成工单不受影响" />
        <el-form-item label="取消原因" prop="reason"><el-input v-model="cancelForm.reason" type="textarea" :rows="2" placeholder="请输入取消原因" /></el-form-item>
      </el-form>
      <template #footer>
        <el-button type="primary" @click="submitCancel">确认取消</el-button>
        <el-button @click="cancelOpen = false">取 消</el-button>
      </template>
    </el-dialog>

    <!-- ===== 业务操作说明对话框 ===== -->
    <el-dialog v-model="showStatusHelp" title="生产计划业务操作说明" width="720px" append-to-body>
      <div class="status-help-content">
        <h4>一、状态流转图</h4>
        <div class="status-flow">
          <div class="flow-item"><el-tag type="primary">编制中</el-tag><el-icon class="flow-arrow"><ArrowRight /></el-icon></div>
          <div class="flow-item"><el-tag type="warning">已下发</el-tag><el-icon class="flow-arrow"><ArrowRight /></el-icon></div>
          <div class="flow-item"><el-tag>执行中</el-tag><el-icon class="flow-arrow"><ArrowRight /></el-icon></div>
          <div class="flow-item"><el-tag type="success">已完成</el-tag></div>
        </div>
        <h4>二、业务规则</h4>
        <el-descriptions :column="1" border>
          <el-descriptions-item label="来源">待排产需求「转计划」生成或手工新增；数量来源需求时自动累计已转数量</el-descriptions-item>
          <el-descriptions-item label="下发">一键生成生产工单，按产品编码自动引用最新生效工艺并快照版本号；下发后计划不可修改</el-descriptions-item>
          <el-descriptions-item label="修改/取消">编制中/已下发可修改（变更留痕）；取消时联动关闭未开工工单；完工日期必须晚于开始日期</el-descriptions-item>
        </el-descriptions>
      </div>
      <template #footer><el-button type="primary" @click="showStatusHelp = false">我知道了</el-button></template>
    </el-dialog>
  </div>
</template>

<script setup name="ApsPlan">
import { listPlan, getPlan, addPlan, updatePlan, delPlan, issuePlan, cancelPlan } from '@/api/aps/index'
import { fetchAllPages, downloadXlsx } from '@/utils/csvExport'
import { useColumnResize } from '@/composables/useColumnResize'
import { ArrowDown, ArrowRight, Delete, Download, RefreshLeft, Search, Filter, WarningFilled } from '@element-plus/icons-vue'

const { proxy } = getCurrentInstance()
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('aps_plan_index')
const { aps_plan_status, aps_priority } = proxy.useDict('aps_plan_status', 'aps_priority')

const planList = ref([])
const open = ref(false)
const loading = ref(true)
const showSearch = ref(true)
const showStatusHelp = ref(false)
const showAdvanced = ref(false)
const ids = ref([])
const selectedRows = ref([])
const multiple = ref(true)
const total = ref(0)
const title = ref('')
const activeStatusTab = ref('all')
const statusCounts = ref({ all: 0 })
const issueOpen = ref(false)
const issueRow = ref(null)
const cancelOpen = ref(false)
const cancelForm = ref({ planId: undefined, reason: undefined })

const defaultColumns = {
  planNo: { label: '计划编号', visible: true },
  orderNo: { label: '订单号', visible: true },
  customerName: { label: '客户名称', visible: true },
  productName: { label: '产品名称', visible: true },
  planQty: { label: '计划数量', visible: true },
  planStart: { label: '计划开始', visible: true },
  planFinish: { label: '计划完工', visible: true },
  priority: { label: '优先级', visible: true },
  planStatus: { label: '计划状态', visible: true },
  issueBy: { label: '下发人', visible: true },
  createTime: { label: '创建时间', visible: true }
}
function loadColumnVisibility() {
  try {
    const saved = localStorage.getItem('aps_plan_columns')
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

const data = reactive({
  form: {},
  queryParams: { pageNum: 1, pageSize: 10, planNo: undefined, orderNo: undefined, productName: undefined, planStatus: undefined, priority: undefined, params: {} },
  rules: {
    productName: [{ required: true, message: '请输入产品名称', trigger: 'blur' }],
    planQty: [{ required: true, message: '请输入计划数量', trigger: 'blur' }]
  }
})
const { queryParams, form, rules } = toRefs(data)

function getList() {
  loading.value = true
  listPlan(queryParams.value).then(response => {
    planList.value = response.rows
    total.value = response.total
    loading.value = false
    applySavedWidths()
  })
}

function statusLabel(status) { const item = aps_plan_status.value.find(d => d.value == status); return item ? item.label : '-' }
function statusBadgeClass(status) { const item = aps_plan_status.value.find(d => d.value == status); const map = { 'info': 'gray', 'success': 'green', 'danger': 'red', 'warning': 'amber', 'primary': 'blue' }; return map[item ? item.listClass : ''] || 'gray' }
function statusTabClass(value) { return { '0': 'tab-draft', '1': 'tab-final', '2': '', '3': 'tab-final', '4': 'tab-stopped' }[value] || '' }

function handleQuery() { queryParams.value.pageNum = 1; getList(); loadStatusCounts() }

function resetQuery() {
  queryParams.value.planNo = undefined
  queryParams.value.orderNo = undefined
  queryParams.value.productName = undefined
  queryParams.value.planStatus = undefined
  queryParams.value.priority = undefined
  activeStatusTab.value = 'all'
  handleQuery()
}

function handleStatusTabClick(status) {
  activeStatusTab.value = status
  queryParams.value.planStatus = status === 'all' ? undefined : status
  handleQuery()
}

function loadStatusCounts() {
  listPlan({ pageNum: 1, pageSize: 999 }).then(res => {
    const counts = { all: res.total };
    (aps_plan_status.value || []).forEach(d => { counts[d.value] = 0 });
    (res.rows || []).forEach(r => { if (counts[r.planStatus] !== undefined) counts[r.planStatus]++ })
    statusCounts.value = counts
  }).catch(() => {})
}

function handleSelectionChange(selection) {
  ids.value = selection.map(item => item.planId)
  selectedRows.value = selection
  multiple.value = !selection.length
}

function reset() {
  form.value = { planId: undefined, planName: undefined, productName: undefined, productCode: undefined, planQty: undefined, planStart: undefined, planFinish: undefined, priority: '0', isExport: '0', remark: undefined }
  proxy.resetForm('planRef')
}

function handleAdd() { reset(); open.value = true; title.value = '手工新增生产计划' }

function handleUpdate(row) {
  reset()
  getPlan(row.planId).then(response => { form.value = response.data; open.value = true; title.value = '修改生产计划' })
}

function handleIssue(row) {
  issueRow.value = row
  issueOpen.value = true
}

function submitIssue() {
  issuePlan(issueRow.value.planId).then(res => {
    const wo = res.data
    proxy.$modal.msgSuccess(wo && wo.woNo ? `下发成功，生成工单 ${wo.woNo}` : '下发成功')
    issueOpen.value = false
    getList(); loadStatusCounts()
  })
}

function handleCancel(row) {
  cancelForm.value = { planId: row.planId, reason: undefined }
  cancelOpen.value = true
}

function submitCancel() {
  proxy.$refs['cancelRef'].validate(valid => {
    if (valid) {
      cancelPlan(cancelForm.value.planId, cancelForm.value.reason).then(() => {
        proxy.$modal.msgSuccess('计划已取消')
        cancelOpen.value = false
        getList(); loadStatusCounts()
      })
    }
  })
}

function submitForm() {
  proxy.$refs['planRef'].validate(valid => {
    if (valid) {
      if (form.value.planId != undefined) {
        updatePlan(form.value).then(() => { proxy.$modal.msgSuccess('修改成功'); open.value = false; getList(); loadStatusCounts() })
      } else {
        addPlan(form.value).then(() => { proxy.$modal.msgSuccess('新增成功'); open.value = false; getList(); loadStatusCounts() })
      }
    }
  })
}

function handleDelete(row) {
  const planIds = row.planId || ids.value
  proxy.$modal.confirm('是否确认删除选中的生产计划？已下发/执行中/已完成计划不允许删除。').then(function () {
    return delPlan(planIds)
  }).then(() => { getList(); loadStatusCounts(); proxy.$modal.msgSuccess('删除成功') }).catch(() => {})
}

async function handleExport() {
  let rows = await fetchAllPages(listPlan, queryParams.value)
  if (ids.value && ids.value.length) { rows = rows.filter(i => ids.value.includes(i.planId)) }
  if (!rows.length) { proxy.$modal.msgWarning('当前筛选下无数据可导出'); return }
  const headers = ['计划编号', '订单号', '客户名称', '产品名称', '计划数量', '计划开始', '计划完工', '优先级', '计划状态', '下发人', '创建时间']
  downloadXlsx(`aps_plan_${new Date().getTime()}`, headers, rows.map(i => [
    i.planNo || '', i.orderNo || '', i.customerName || '', i.productName || '', i.planQty,
    (i.planStart || '').substring(0, 10), (i.planFinish || '').substring(0, 10), '', statusLabel(i.planStatus), i.issueBy || '', i.createTime || ''
  ]))
}

function cancel() { open.value = false; reset() }

getList()
loadStatusCounts()
</script>

<style src="@/composables/mms-list-styles.scss" lang="scss" scoped></style>
<style scoped>
@import '../aps-page.css';
</style>
