<template>
  <div class="app-container mk-list-page">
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
        <div class="field">
          <label>项目编号</label>
          <div class="control">
            <el-input v-model="queryParams.projectNo" placeholder="请输入" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <label>项目名称</label>
          <div class="control">
            <el-input v-model="queryParams.projectName" placeholder="请输入" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <label>项目状态</label>
          <div class="control is-select">
            <el-select v-model="queryParams.projectStatus" placeholder="全部" clearable @change="handleQuery">
              <template #prefix><el-icon><Filter /></el-icon></template>
              <el-option v-for="d in mk_project_status" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field">
          <label>项目类型</label>
          <div class="control is-select">
            <el-select v-model="queryParams.projectType" placeholder="全部" clearable @change="handleQuery">
              <template #prefix><el-icon><Filter /></el-icon></template>
              <el-option v-for="d in mk_project_type" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>优先级</label>
          <div class="control is-select">
            <el-select v-model="queryParams.priority" placeholder="全部" clearable @change="handleQuery">
              <template #prefix><el-icon><Filter /></el-icon></template>
              <el-option v-for="d in mk_project_priority" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>客户名称</label>
          <div class="control">
            <el-input v-model="queryParams.customerName" placeholder="请输入" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>负责人</label>
          <div class="control">
            <el-input v-model="queryParams.userName" placeholder="请输入" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>开始日期</label>
          <div class="control">
            <el-date-picker v-model="dateRange" type="daterange" range-separator="-" start-placeholder="开始日期" end-placeholder="结束日期" value-format="YYYY-MM-DD" style="width: 100%" />
          </div>
        </div>
      </div>
      <div class="filter-actions">
        <div class="filter-info">
          <el-icon><Filter /></el-icon> 已选 {{ activeFilterCount }} 个条件，支持回车快速搜索
        </div>
        <div class="filter-buttons">
          <el-button icon="RefreshLeft" @click="resetQuery">重置</el-button>
          <el-button type="primary" icon="Search" @click="handleQuery">搜索</el-button>
        </div>
      </div>
    </div>

    <!-- ===== Table Section ===== -->
    <div class="surface list-surface">
      <!-- Toolbar -->
      <div class="toolbar">
        <div class="left">
          <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['marketing:project:add']">新增</el-button>
          <el-button type="warning" plain icon="Edit" :disabled="single" @click="handleUpdate" v-hasPermi="['marketing:project:edit']">修改</el-button>
          <el-button type="danger" plain icon="Delete" :disabled="multiple" @click="handleDelete" v-hasPermi="['marketing:project:remove']">删除</el-button>
          <el-button type="info" plain icon="Upload" @click="handleExport" v-hasPermi="['marketing:project:export']">导出</el-button>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="mk_project_columns" />
        </div>
      </div>

      <el-table v-loading="loading" :data="projectList" @selection-change="handleSelectionChange" ref="tableRef" @header-dragend="onHeaderDragEnd" border stripe>
        <el-table-column type="selection" width="55" align="center" />
        <el-table-column type="index" label="序号" key="序号" width="85" resizable align="center" />
        <el-table-column label="项目编号" prop="projectNo" key="projectNo" :width="colWidth('projectNo', 150)" resizable align="center" v-if="columns.projectNo.visible" />
        <el-table-column label="项目名称" prop="projectName" key="projectName" :min-width="colWidth('projectName', 180)" resizable show-overflow-tooltip align="center" v-if="columns.projectName.visible">
          <template #default="scope">
            <a class="link-text" @click="handleView(scope.row)">{{ scope.row.projectName }}</a>
          </template>
        </el-table-column>
        <el-table-column label="客户名称" prop="customerName" key="customerName" :min-width="colWidth('customerName', 150)" resizable show-overflow-tooltip align="center" v-if="columns.customerName.visible" />
        <el-table-column label="项目类型" prop="projectType" key="projectType" :width="colWidth('projectType', 110)" resizable align="center" v-if="columns.projectType.visible">
          <template #default="scope"><span class="badge violet">{{ typeLabel(scope.row.projectType) }}</span></template>
        </el-table-column>
        <el-table-column label="优先级" prop="priority" key="priority" :width="colWidth('priority', 90)" resizable align="center" v-if="columns.priority.visible">
          <template #default="scope"><span class="badge blue">{{ priorityLabel(scope.row.priority) }}</span></template>
        </el-table-column>
        <el-table-column label="项目预算" prop="budgetAmount" key="budgetAmount" :width="colWidth('budgetAmount', 130)" resizable align="center" v-if="columns.budgetAmount.visible">
          <template #default="scope"><span>{{ scope.row.budgetAmount != null ? '￥' + formatAmount(scope.row.budgetAmount) : '-' }}</span></template>
        </el-table-column>
        <el-table-column label="开始日期" prop="beginDate" key="beginDate" :width="colWidth('beginDate', 110)" resizable align="center" v-if="columns.beginDate.visible" />
        <el-table-column label="结束日期" prop="endDate" key="endDate" :width="colWidth('endDate', 110)" resizable align="center" v-if="columns.endDate.visible" />
        <el-table-column label="负责人" prop="userName" key="userName" :width="colWidth('userName', 100)" resizable align="center" v-if="columns.userName.visible" />
        <el-table-column label="项目状态" prop="projectStatus" key="projectStatus" :width="colWidth('projectStatus', 100)" resizable align="center" v-if="columns.projectStatus.visible">
          <template #default="scope"><span class="badge" :class="statusBadgeClass(scope.row.projectStatus)"><span class="dot"></span>{{ statusLabel(scope.row.projectStatus) }}</span></template>
        </el-table-column>
        <el-table-column label="操作" width="140" align="center" fixed="right" class-name="col-action">
          <template #default="scope">
            <div class="action-btn-row">
              <el-button link type="primary" icon="View" @click="handleView(scope.row)" v-hasPermi="['marketing:project:query']">详情</el-button>
              <el-button link type="primary" icon="Edit" @click="handleUpdate(scope.row)" v-hasPermi="['marketing:project:edit']">修改</el-button>
            </div>
          </template>
        </el-table-column>
      </el-table>

      <pagination :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
    </div>

    <!-- 新增/修改弹窗 -->
    <el-dialog v-model="open" width="850px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><circle cx="12" cy="12" r="6"/><circle cx="12" cy="12" r="2"/></svg></div>
          <span class="rd-detail-header-title">{{ title }}</span>
        </div>
      </template>
      <el-form ref="projectRef" :model="form" :rules="rules" label-width="110px">
        <div class="rd-page">
          <section class="rd-card">
            <div class="rd-card-header">
              <div class="rd-card-title">
                <span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg></span>
                基本信息
              </div>
            </div>
            <div class="rd-card-body">
              <el-row>
                <el-col :span="12"><el-form-item label="项目编号" prop="projectNo"><el-input v-model="form.projectNo" placeholder="保存后自动生成" disabled /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="项目名称" prop="projectName"><el-input v-model="form.projectName" placeholder="请输入项目名称" /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="所属客户" prop="customerId">
                  <el-input v-model="form.customerName" readonly placeholder="请选择客户" style="width: 100%" @click="openCustomerPicker">
                    <template v-if="form.customerName" #append>
                      <el-button icon="CircleClose" @click.stop="clearCustomer" />
                    </template>
                    <template v-else #append>
                      <el-button icon="Search" @click="openCustomerPicker" />
                    </template>
                  </el-input>
                </el-form-item></el-col>
                <el-col :span="12"><el-form-item label="项目类型" prop="projectType">
                  <el-select v-model="form.projectType" placeholder="请选择" style="width: 100%"><el-option v-for="d in mk_project_type" :key="d.value" :label="d.label" :value="d.value" /></el-select>
                </el-form-item></el-col>
                <el-col :span="12"><el-form-item label="优先级" prop="priority">
                  <el-select v-model="form.priority" placeholder="请选择" style="width: 100%"><el-option v-for="d in mk_project_priority" :key="d.value" :label="d.label" :value="d.value" /></el-select>
                </el-form-item></el-col>
              </el-row>
            </div>
          </section>
          <section class="rd-card">
            <div class="rd-card-header">
              <div class="rd-card-title">
                <span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="12" y1="1" x2="12" y2="23"/><path d="M17 5H9.5a3.5 3.5 0 0 0 0 7h5a3.5 3.5 0 0 1 0 7H6"/></svg></span>
                计划与预算
              </div>
            </div>
            <div class="rd-card-body">
              <el-row>
                <el-col :span="12"><el-form-item label="项目预算" prop="budgetAmount"><el-input-number v-model="form.budgetAmount" :min="0" :precision="2" controls-position="right" style="width: 100%" /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="项目状态" prop="projectStatus">
                  <el-select v-model="form.projectStatus" placeholder="请选择" style="width: 100%"><el-option v-for="d in mk_project_status" :key="d.value" :label="d.label" :value="d.value" /></el-select>
                </el-form-item></el-col>
                <el-col :span="12"><el-form-item label="开始日期" prop="beginDate"><el-date-picker v-model="form.beginDate" type="date" value-format="YYYY-MM-DD" placeholder="选择日期" style="width: 100%" /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="结束日期" prop="endDate"><el-date-picker v-model="form.endDate" type="date" value-format="YYYY-MM-DD" placeholder="选择日期" style="width: 100%" /></el-form-item></el-col>
                <el-col :span="24"><el-form-item label="项目目标" prop="goal"><el-input v-model="form.goal" type="textarea" :rows="2" placeholder="请输入项目目标" /></el-form-item></el-col>
                <el-col :span="24"><el-form-item label="项目内容" prop="content"><el-input v-model="form.content" type="textarea" :rows="3" placeholder="请输入项目内容" /></el-form-item></el-col>
              </el-row>
            </div>
          </section>
          <section class="rd-card">
            <div class="rd-card-header">
              <div class="rd-card-title">
                <span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/></svg></span>
                负责信息
              </div>
            </div>
            <div class="rd-card-body">
              <el-row>
                <el-col :span="12"><el-form-item label="负责人" prop="userId">
                  <UserPicker v-model="form.userId" :multiple="false" placeholder="请选择负责人" @change="onUserChange" />
                </el-form-item></el-col>
                <el-col :span="12"><el-form-item label="所属部门" prop="deptId">
                  <DeptPicker v-model="form.deptId" :multiple="false" placeholder="请选择部门" />
                </el-form-item></el-col>
                <el-col :span="24"><el-form-item label="备注" prop="remark"><el-input v-model="form.remark" type="textarea" :rows="2" placeholder="请输入备注" /></el-form-item></el-col>
              </el-row>
            </div>
          </section>
        </div>
      </el-form>
      <template #footer>
        <div class="dialog-footer">
          <el-button type="primary" @click="submitForm">确 定</el-button>
          <el-button @click="cancel">取 消</el-button>
        </div>
      </template>
    </el-dialog>

    <!-- 详情弹窗 -->
    <el-dialog v-model="viewOpen" width="900px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"/><circle cx="12" cy="12" r="3"/></svg></div>
          <span class="rd-detail-header-title">项目详情</span>
        </div>
      </template>
      <div class="rd-page">
        <section class="rd-card">
          <div class="rd-card-header">
            <div class="rd-card-title">
              <span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/></svg></span>
              基本信息
            </div>
          </div>
          <div class="rd-card-body">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">项目编号</span><div class="rd-value">{{ viewForm.projectNo }}</div></div>
              <div class="rd-item"><span class="rd-label">项目名称</span><div class="rd-value">{{ viewForm.projectName }}</div></div>
              <div class="rd-item"><span class="rd-label">客户名称</span><div class="rd-value">{{ viewForm.customerName || '暂无' }}</div></div>
              <div class="rd-item"><span class="rd-label">项目类型</span><div class="rd-value"><dict-tag :options="mk_project_type" :value="viewForm.projectType" /></div></div>
              <div class="rd-item"><span class="rd-label">优先级</span><div class="rd-value"><dict-tag :options="mk_project_priority" :value="viewForm.priority" /></div></div>
              <div class="rd-item"><span class="rd-label">项目状态</span><div class="rd-value"><dict-tag :options="mk_project_status" :value="viewForm.projectStatus" /></div></div>
              <div class="rd-item"><span class="rd-label">项目预算</span><div class="rd-value rd-value--large">{{ viewForm.budgetAmount != null ? '￥' + formatAmount(viewForm.budgetAmount) : '暂无' }}</div></div>
              <div class="rd-item"><span class="rd-label">开始日期</span><div class="rd-value">{{ viewForm.beginDate || '暂无' }}</div></div>
              <div class="rd-item"><span class="rd-label">结束日期</span><div class="rd-value">{{ viewForm.endDate || '暂无' }}</div></div>
              <div class="rd-item rd-item--full"><span class="rd-label">项目目标</span><div class="rd-value" :class="{ 'rd-value--muted': !viewForm.goal }">{{ viewForm.goal || '暂无' }}</div></div>
              <div class="rd-item rd-item--full"><span class="rd-label">项目内容</span><div class="rd-value" :class="{ 'rd-value--muted': !viewForm.content }">{{ viewForm.content || '暂无' }}</div></div>
            </div>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header">
            <div class="rd-card-title">
              <span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/></svg></span>
              负责与其他信息
            </div>
          </div>
          <div class="rd-card-body">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">负责人</span><div class="rd-value">{{ viewForm.userName || '暂无' }}</div></div>
              <div class="rd-item"><span class="rd-label">所属部门</span><div class="rd-value">{{ viewForm.deptName || '暂无' }}</div></div>
              <div class="rd-item"><span class="rd-label">创建时间</span><div class="rd-value">{{ viewForm.createTime }}</div></div>
              <div class="rd-item rd-item--full"><span class="rd-label">备注</span><div class="rd-value" :class="{ 'rd-value--muted': !viewForm.remark }">{{ viewForm.remark || '暂无' }}</div></div>
            </div>
          </div>
        </section>
      </div>
      <template #footer>
        <div class="dialog-footer">
          <el-button @click="viewOpen = false">关 闭</el-button>
        </div>
      </template>
    </el-dialog>

    <!-- 客户选择弹窗 -->
    <CustomerPicker ref="customerPickerRef" @select="onCustomerSelect" />
  </div>
</template>

<script setup name="MkProject">
import { CircleClose, ArrowDown } from '@element-plus/icons-vue'
import { listProject, getProject, addProject, updateProject, delProject } from '@/api/mk/project'
import UserPicker from '@/components/UserPicker/index.vue'
import DeptPicker from '@/components/DeptPicker/index.vue'
import CustomerPicker from '@/components/CustomerPicker/index.vue'
import { useColumnResize } from '@/composables/useColumnResize'

const { proxy } = getCurrentInstance()
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('mk_project_index')
const { mk_project_type, mk_project_status, mk_project_priority } = proxy.useDict('mk_project_type', 'mk_project_status', 'mk_project_priority')

const projectList = ref([])
const open = ref(false)
const viewOpen = ref(false)
const loading = ref(true)
const showSearch = ref(true)
const showAdvanced = ref(false)
const ids = ref([])
const single = ref(true)
const multiple = ref(true)
const total = ref(0)
const title = ref('')
const dateRange = ref([])
const viewForm = ref({})
const customerPickerRef = ref(null)

const data = reactive({
  form: {},
  queryParams: {
    pageNum: 1,
    pageSize: 10,
    projectNo: undefined,
    projectName: undefined,
    customerId: undefined,
    customerName: undefined,
    projectType: undefined,
    projectStatus: undefined,
    priority: undefined,
    userId: undefined,
    userName: undefined
  },
  rules: {
    projectName: [{ required: true, message: '项目名称不能为空', trigger: 'blur' }],
    projectType: [{ required: true, message: '项目类型不能为空', trigger: 'change' }],
    projectStatus: [{ required: true, message: '项目状态不能为空', trigger: 'change' }]
  }
})

const { queryParams, form, rules } = toRefs(data)

// 列显隐配置 - 从 localStorage 恢复保存的设置
const defaultColumns = {
  projectNo: { label: '项目编号', visible: true },
  projectName: { label: '项目名称', visible: true },
  customerName: { label: '客户名称', visible: true },
  projectType: { label: '项目类型', visible: true },
  priority: { label: '优先级', visible: true },
  budgetAmount: { label: '项目预算', visible: true },
  beginDate: { label: '开始日期', visible: true },
  endDate: { label: '结束日期', visible: true },
  userName: { label: '负责人', visible: true },
  projectStatus: { label: '项目状态', visible: true }
}

function loadColumnVisibility() {
  try {
    const saved = localStorage.getItem('mk_project_columns')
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

const activeFilterCount = computed(() => {
  return ['projectNo', 'projectName', 'projectStatus', 'projectType', 'priority', 'customerName', 'userName'].filter(k => queryParams.value[k]).length + (dateRange.value && dateRange.value.length ? 1 : 0)
})

function formatAmount(val) {
  if (val == null || val === '') return '-'
  return Number(val).toLocaleString('zh-CN', { minimumFractionDigits: 2, maximumFractionDigits: 2 })
}

/** 字典徽章 label 函数 */
function typeLabel(v) { const item = mk_project_type.value.find(d => d.value == v); return item ? item.label : '-' }
function priorityLabel(v) { const item = mk_project_priority.value.find(d => d.value == v); return item ? item.label : '-' }
function statusLabel(v) { const item = mk_project_status.value.find(d => d.value == v); return item ? item.label : '-' }
function statusBadgeClass(v) { const map = { '0': 'amber', '1': 'blue', '2': 'green', '3': 'amber', '4': 'gray' }; return map[v] || 'gray' }

/** 查询销售项目列表 */
function getList() {
  loading.value = true
  const params = { ...queryParams.value }
  if (dateRange.value && dateRange.value.length === 2) {
    params.params = { beginBeginDate: dateRange.value[0], endEndDate: dateRange.value[1] }
  }
  listProject(params).then(response => {
    projectList.value = response.rows
    total.value = response.total
    loading.value = false
    applySavedWidths()
  })
}

/** 表单重置 */
function reset() {
  form.value = {
    projectId: undefined,
    projectNo: null,
    projectName: null,
    customerId: null,
    customerName: null,
    projectType: '0',
    projectStatus: '0',
    priority: '1',
    budgetAmount: null,
    beginDate: null,
    endDate: null,
    content: null,
    goal: null,
    userId: null,
    deptId: null,
    remark: null
  }
  proxy.resetForm('projectRef')
}

/** 搜索按钮操作 */
function handleQuery() {
  queryParams.value.pageNum = 1
  getList()
}

/** 重置按钮操作 */
function resetQuery() {
  queryParams.value = {
    pageNum: 1,
    pageSize: queryParams.value.pageSize,
    projectNo: undefined,
    projectName: undefined,
    customerId: undefined,
    customerName: undefined,
    projectType: undefined,
    projectStatus: undefined,
    priority: undefined,
    userId: undefined,
    userName: undefined,
    params: {}
  }
  dateRange.value = []
  handleQuery()
}

/** 多选框选中数据 */
function handleSelectionChange(selection) {
  ids.value = selection.map(item => item.projectId)
  single.value = selection.length !== 1
  multiple.value = !selection.length
}

/** 新增按钮操作 */
function handleAdd() {
  reset()
  open.value = true
  title.value = '新增销售项目'
}

/** 修改按钮操作 */
function handleUpdate(row) {
  reset()
  const projectId = row.projectId || ids.value[0]
  getProject(projectId).then(response => {
    form.value = response.data
    open.value = true
    title.value = '修改销售项目'
  })
}

/** 详情按钮操作 */
function handleView(row) {
  getProject(row.projectId).then(response => {
    viewForm.value = response.data
    viewOpen.value = true
  })
}

/** 提交按钮 */
function submitForm() {
  proxy.$refs['projectRef'].validate(valid => {
    if (valid) {
      if (form.value.projectId != null) {
        updateProject(form.value).then(() => {
          proxy.$modal.msgSuccess('修改成功')
          open.value = false
          getList()
        })
      } else {
        addProject(form.value).then(() => {
          proxy.$modal.msgSuccess('新增成功')
          open.value = false
          getList()
        })
      }
    }
  })
}

/** 删除按钮操作 */
function handleDelete(row) {
  const projectIds = row.projectId || ids.value
  proxy.$modal.confirm('是否确认删除项目编号为"' + projectIds + '"的数据项？').then(() => {
    return delProject(projectIds)
  }).then(() => {
    getList()
    proxy.$modal.msgSuccess('删除成功')
  }).catch(() => {})
}

/** 导出按钮操作 */
function handleExport() {
  proxy.download('mk/project/export', { ...queryParams.value }, `project_${new Date().getTime()}.xlsx`)
}

/** 客户选择 */
function openCustomerPicker() {
  customerPickerRef.value.open()
}
function onCustomerSelect(customer) {
  form.value.customerId = customer.customerId
  form.value.customerName = customer.customerName
}
function clearCustomer() {
  form.value.customerId = null
  form.value.customerName = null
}
function onUserChange(user) {
  if (user && user.deptId) {
    form.value.deptId = user.deptId
  }
}

/** 取消按钮 */
function cancel() {
  open.value = false
  reset()
}

getList()
</script>
