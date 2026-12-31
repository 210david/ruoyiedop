<template>
  <div class="app-container pdm-craft-page">
    <!-- ===== Filter Card ===== -->
    <div class="surface filter-card" v-show="showSearch">
      <div class="filter-head">
        <div class="filter-title"><span class="glyph"></span> 筛选条件</div>
      </div>
      <div class="filter-bar">
        <div class="field"><div class="control">
            <el-input v-model="queryParams.routingNo" placeholder="路线编号" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field"><div class="control">
            <el-input v-model="queryParams.routingName" placeholder="路线名称" clearable @keyup.enter="handleQuery">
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
        <div class="field"><div class="control">
            <el-date-picker v-model="dateRange" type="daterange" range-separator="-" start-placeholder="创建时间起" end-placeholder="创建时间止" value-format="YYYY-MM-DD" style="width: 100%" @change="handleQuery" />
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
    <div class="surface">
      <div class="status-tabs">
        <div class="tabs-track">
          <button class="status-tab" :class="{ 'is-active': activeStatusTab === 'all' }" @click="handleStatusTabClick('all')">
            <span class="dot"></span><span>全部</span><span class="count">{{ statusCounts.all || 0 }}</span>
          </button>
          <button v-for="d in pdm_routing_status" :key="d.value" class="status-tab" :class="[statusTabClass(d.value), { 'is-active': activeStatusTab === d.value }]" @click="handleStatusTabClick(d.value)">
            <span class="dot"></span><span>{{ d.label }}</span><span class="count">{{ statusCounts[d.value] || 0 }}</span>
          </button>
        </div>
        <button class="tip-pill" @click="showStatusHelp = true"><el-icon><QuestionFilled /></el-icon><span>业务操作说明</span></button>
      </div>
      <div class="toolbar">
        <div class="left">
          <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['pdm:routing:add']">新增</el-button>
          <button type="button" class="btn-soft is-danger-outline" :disabled="multiple" @click="handleDelete" v-hasPermi="['pdm:routing:remove']">
            <el-icon><Delete /></el-icon> 删除
          </button>
          <div class="toolbar-divider"></div>
          <button type="button" class="btn-soft is-outline" @click="handleExport" v-hasPermi="['pdm:routing:export']">
            <el-icon><Download /></el-icon> 导出
          </button>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="pdm_routing_columns" />
        </div>
      </div>

      <div class="table-wrap">
        <el-table ref="tableRef" v-loading="loading" :data="routingList" border @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd" class="app-table">
          <el-table-column type="selection" width="55" align="center" />
          <el-table-column type="index" label="序号" key="序号" :width="colWidth('序号', 85)" resizable align="center" />
          <el-table-column label="路线编号" prop="routingNo" key="routingNo" :width="colWidth('routingNo', 170)" resizable v-if="columns.routingNo.visible">
            <template #default="scope"><span class="col-mono">{{ scope.row.routingNo }}</span></template>
          </el-table-column>
          <el-table-column label="路线名称" prop="routingName" key="routingName" :min-width="colWidth('routingName', 180)" resizable show-overflow-tooltip v-if="columns.routingName.visible" />
          <el-table-column label="产品编码" prop="productCode" key="productCode" :width="colWidth('productCode', 140)" resizable v-if="columns.productCode.visible">
            <template #default="scope"><span class="col-mono">{{ scope.row.productCode || '-' }}</span></template>
          </el-table-column>
          <el-table-column label="产品名称" prop="productName" key="productName" :min-width="colWidth('productName', 150)" resizable show-overflow-tooltip v-if="columns.productName.visible" />
          <el-table-column label="版本" prop="versionNo" key="versionNo" :width="colWidth('versionNo', 80)" resizable align="center" v-if="columns.versionNo.visible" />
          <el-table-column label="状态" prop="routingStatus" key="routingStatus" :width="colWidth('routingStatus', 100)" resizable align="center" v-if="columns.routingStatus.visible">
            <template #default="scope">
              <span class="badge" :class="statusBadgeClass(scope.row.routingStatus)">
                <span class="dot"></span>{{ statusLabel(scope.row.routingStatus) }}
              </span>
            </template>
          </el-table-column>
          <el-table-column label="创建时间" prop="createTime" key="createTime" :width="colWidth('createTime', 160)" resizable align="center" v-if="columns.createTime.visible" />
          <el-table-column label="操作" :width="colWidth('操作', 240)" align="center" fixed="right" class-name="col-action">
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="primary" icon="View" @click="handleView(scope.row)">详情</el-button>
                <el-button link type="primary" icon="Stamp" @click="handlePublish(scope.row)" v-if="scope.row.routingStatus === '0'" v-hasPermi="['pdm:routing:publish']">发布</el-button>
                <el-button link type="primary" icon="Edit" @click="handleUpdate(scope.row)" v-if="scope.row.routingStatus !== '2'" v-hasPermi="['pdm:routing:edit']">修改</el-button>
                <el-button link type="danger" icon="Delete" @click="handleDelete(scope.row)" v-if="scope.row.routingStatus !== '1'" v-hasPermi="['pdm:routing:remove']">删除</el-button>
              </div>
            </template>
          </el-table-column>
        </el-table>
      </div>

      <pagination v-show="total > 0" :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
    </div>

    <!-- 添加/修改对话框 -->
    <el-dialog v-model="open" width="1032px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="22 12 18 12 15 21 9 3 6 12 2 12"/></svg></div>
          <span class="rd-detail-header-title">{{ title }}</span>
        </div>
      </template>
      <el-form ref="routingRef" :model="form" :rules="rules" label-width="100px">
        <div class="rd-page">
          <section class="rd-card">
            <div class="rd-card-header">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg></span>基本信息</div>
            </div>
            <div class="rd-card-body">
              <el-row :gutter="20">
                <el-col :span="12">
                  <el-form-item label="路线名称" prop="routingName">
                    <el-input v-model="form.routingName" placeholder="请输入路线名称" />
                  </el-form-item>
                </el-col>
                <el-col :span="6">
                  <el-form-item label="版本号" prop="versionNo">
                    <el-input v-model="form.versionNo" placeholder="V1.0" />
                  </el-form-item>
                </el-col>
                <el-col :span="6">
                  <el-form-item label="产品档案" prop="productId">
                    <el-input :model-value="form.productName" placeholder="请选择产品档案" readonly style="width: 100%" @click="openProductPicker">
                      <template #append>
                        <el-button icon="Search" @click="openProductPicker" />
                      </template>
                    </el-input>
                  </el-form-item>
                </el-col>
              </el-row>
              <el-form-item label="备注" prop="remark">
                <el-input v-model="form.remark" type="textarea" placeholder="请输入内容" />
              </el-form-item>
            </div>
          </section>
          <section class="rd-card">
            <div class="rd-card-header">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="12" y1="6" x2="12" y2="12"/><line x1="12" y1="16" x2="12.01" y2="16"/></svg></span>工序明细（按工序顺序）</div>
            </div>
            <div class="rd-card-body">
              <el-table :data="form.lineList" border size="small">
                <el-table-column label="顺序" width="90" align="center">
                  <template #default="scope"><el-input-number v-model="scope.row.opSeq" :min="1" :step="10" :controls="false" style="width: 100%" /></template>
                </el-table-column>
                <el-table-column label="工序名称" width="160">
                  <template #default="scope"><el-input v-model="scope.row.processName" placeholder="如 烘干" /></template>
                </el-table-column>
                <el-table-column label="标准工时(h/件)" width="130" align="center">
                  <template #default="scope"><el-input-number v-model="scope.row.standardHours" :min="0" :precision="2" :controls="false" style="width: 100%" /></template>
                </el-table-column>
                <el-table-column label="准备工时(h)" width="120" align="center">
                  <template #default="scope"><el-input-number v-model="scope.row.prepareHours" :min="0" :precision="2" :controls="false" style="width: 100%" /></template>
                </el-table-column>
                <el-table-column label="良率%" width="110" align="center">
                  <template #default="scope"><el-input-number v-model="scope.row.yieldRate" :min="0" :max="100" :precision="2" :controls="false" style="width: 100%" /></template>
                </el-table-column>
                <el-table-column label="工序说明" min-width="180">
                  <template #default="scope"><el-input v-model="scope.row.operationDesc" /></template>
                </el-table-column>
                <el-table-column label="操作" width="70" align="center">
                  <template #default="scope">
                    <el-button link type="danger" icon="Delete" @click="form.lineList.splice(scope.$index, 1)" />
                  </template>
                </el-table-column>
              </el-table>
              <el-button type="primary" plain icon="Plus" size="small" style="margin-top: 10px" @click="addLineRow">添加工序</el-button>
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

    <!-- 详情对话框 -->
    <el-dialog v-model="viewOpen" width="900px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"/><circle cx="12" cy="12" r="3"/></svg></div>
          <span class="rd-detail-header-title">工艺路线详情</span>
          <div class="rd-detail-header-sub" v-if="viewData.routingNo">
            <div class="rd-detail-header-divider"></div>
            <span class="rd-detail-header-no">{{ viewData.routingNo }}</span>
          </div>
        </div>
      </template>
      <div class="rd-page">
        <section class="rd-card">
          <div class="rd-card-header">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg></span>基本信息</div>
          </div>
          <div class="rd-card-body">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">路线编号</span><div class="rd-value col-mono">{{ viewData.routingNo || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">路线名称</span><div class="rd-value">{{ viewData.routingName || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">产品编码</span><div class="rd-value col-mono">{{ viewData.productCode || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">产品名称</span><div class="rd-value">{{ viewData.productName || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">版本</span><div class="rd-value">{{ viewData.versionNo || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">状态</span><div class="rd-value"><span class="badge" :class="statusBadgeClass(viewData.routingStatus)"><span class="dot"></span>{{ statusLabel(viewData.routingStatus) }}</span></div></div>
              <div class="rd-item"><span class="rd-label">创建时间</span><div class="rd-value">{{ viewData.createTime || '-' }}</div></div>
              <div class="rd-item rd-item--full"><span class="rd-label">备注</span><div class="rd-value">{{ viewData.remark || '-' }}</div></div>
            </div>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="12" y1="6" x2="12" y2="12"/><line x1="12" y1="16" x2="12.01" y2="16"/></svg></span>工序明细（按工序顺序）</div>
          </div>
          <div class="rd-card-body">
            <el-table :data="viewData.lineList || []" border size="small" empty-text="未维护工序">
              <el-table-column type="index" label="序号" width="55" align="center" />
              <el-table-column label="工序名称" prop="processName" width="150" />
              <el-table-column label="标准工时(h/件)" prop="standardHours" width="120" align="right" />
              <el-table-column label="准备工时(h)" prop="prepareHours" width="110" align="right" />
              <el-table-column label="良率%" prop="yieldRate" width="90" align="right" />
              <el-table-column label="工序说明" prop="operationDesc" min-width="200" show-overflow-tooltip />
            </el-table>
          </div>
        </section>
      </div>
      <template #footer>
        <div class="dialog-footer">
          <el-button @click="viewOpen = false">关 闭</el-button>
        </div>
      </template>
    </el-dialog>

    <!-- 产品档案选择器 -->
    <PdmProductPicker ref="productPickerRef" title="选择产品档案" @confirm="onProductConfirm" />

    <!-- ===== 业务操作说明对话框 ===== -->
    <el-dialog v-model="showStatusHelp" title="工艺路线业务操作说明" width="820px" append-to-body>
      <div class="status-help-content">
        <h4>一、业务释义</h4>
        <div class="highlight-card highlight-primary">
          <div class="highlight-card-title">什么是工艺路线？</div>
          <div class="highlight-card-body">
            <strong>工艺路线</strong>按产品维护工序序列（如 小黄姜清洗→切分→烘干→萃取→包装），定义每道工序的顺序、标准工时、准备工时与良率，覆盖姜粉、姜片、姜精油、日化四条产品线，是车间组织生产与排程展开的基础。
          </div>
        </div>
        <h4>二、状态流转图</h4>
        <div class="status-flow">
          <div class="flow-item">
            <el-tag type="info">编制中</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
            <el-tag size="small" type="primary">点击「发布」</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
            <el-tag type="success">已发布</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
            <el-tag size="small" type="primary">停用</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
            <el-tag type="danger">已停用</el-tag>
          </div>
        </div>
        <h4>三、各状态说明</h4>
        <el-descriptions :column="1" border>
          <el-descriptions-item label="编制中">路线创建后的初始状态，可维护工序明细，支持发布与删除</el-descriptions-item>
          <el-descriptions-item label="已发布">工序明细至少一条方可发布；发布后推送生产/计划岗位待办，车间可按工单调取</el-descriptions-item>
          <el-descriptions-item label="已停用">路线不再适用时停用保留追溯，已发布路线不允许直接删除</el-descriptions-item>
        </el-descriptions>
        <h4>四、表单填写指南</h4>
        <div class="highlight-card highlight-warning">
          <div class="highlight-card-title">工序明细</div>
          <div class="highlight-card-body">
            <p>• <strong>工序名称：</strong>每行一道工序，不能为空<span style="color: #f56c6c;">*必填</span></p>
            <p>• <strong>顺序：</strong>建议按 10/20/30… 递增，缺省按行号自动补齐</p>
            <p>• <strong>标准工时：</strong>单件加工时长（小时），排程展开依据</p>
            <p>• <strong>良率%：</strong>该工序良率，用于计划数量展开</p>
          </div>
        </div>
        <h4>七、业务操作流程</h4>
        <el-timeline>
          <el-timeline-item type="primary" :hollow="true"><strong>创建路线：</strong>点「新增」，选择产品档案，按顺序添加工序并填写工时/良率</el-timeline-item>
          <el-timeline-item type="success" :hollow="true"><strong>发布受控：</strong>点「发布」，工序校验通过后生效并推送岗位待办</el-timeline-item>
        </el-timeline>
      </div>
      <template #footer><el-button type="primary" @click="showStatusHelp = false">我知道了</el-button></template>
    </el-dialog>
  </div>
</template>

<script setup name="PdmCraftRouting">
import { listRouting, getRouting, addRouting, updateRouting, delRouting, publishRouting } from '@/api/pdm/craftRouting'
import { fetchAllPages, downloadXlsx } from '@/utils/csvExport'
import { useColumnResize } from '@/composables/useColumnResize'
import PdmProductPicker from '@/components/PdmProductPicker/index.vue'
import { Search, Delete, Download, QuestionFilled, ArrowRight, Filter } from '@element-plus/icons-vue'

const { proxy } = getCurrentInstance()
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('pdm_routing_index')
const { pdm_routing_status } = proxy.useDict('pdm_routing_status')

const routingList = ref([])
const open = ref(false)
const viewOpen = ref(false)
const viewData = ref({})
const loading = ref(true)
const showSearch = ref(true)
const showStatusHelp = ref(false)
const ids = ref([])
const multiple = ref(true)
const total = ref(0)
const title = ref('')
const activeStatusTab = ref('all')
const statusCounts = ref({ all: 0 })
const productPickerRef = ref()
const dateRange = ref([])

const defaultColumns = {
  routingNo: { label: '路线编号', visible: true },
  routingName: { label: '路线名称', visible: true },
  productCode: { label: '产品编码', visible: true },
  productName: { label: '产品名称', visible: true },
  versionNo: { label: '版本', visible: true },
  routingStatus: { label: '状态', visible: true },
  createTime: { label: '创建时间', visible: true }
}
function loadColumnVisibility() {
  try {
    const saved = localStorage.getItem('pdm_routing_columns')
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
  queryParams: { pageNum: 1, pageSize: 10, routingNo: undefined, routingName: undefined, productName: undefined, routingStatus: undefined, params: {} },
  rules: {
    routingName: [{ required: true, message: '请输入路线名称', trigger: 'blur' }],
    productId: [{ required: true, message: '请选择产品档案', trigger: 'change' }]
  }
})
const { queryParams, form, rules } = toRefs(data)

function getList() {
  loading.value = true
  listRouting(proxy.addDateRange(queryParams.value, dateRange.value)).then(response => {
    routingList.value = response.rows
    total.value = response.total
    loading.value = false
    applySavedWidths()
  })
}

function statusLabel(status) { const item = pdm_routing_status.value.find(d => d.value == status); return item ? item.label : '-' }
function statusBadgeClass(status) { const item = pdm_routing_status.value.find(d => d.value == status); const map = { 'info': 'gray', 'success': 'green', 'danger': 'red', 'warning': 'amber', 'primary': 'blue' }; return map[item ? item.listClass : ''] || 'gray' }
function statusTabClass(value) { return value === '0' ? 'tab-draft' : (value === '1' ? 'tab-final' : 'tab-stopped') }

function handleQuery() { queryParams.value.pageNum = 1; getList(); loadStatusCounts() }

function resetQuery() {
  queryParams.value.routingNo = undefined
  queryParams.value.routingName = undefined
  queryParams.value.productName = undefined
  queryParams.value.routingStatus = undefined
  queryParams.value.params = {}
  dateRange.value = []
  activeStatusTab.value = 'all'
  handleQuery()
}

const activeFilterCount = computed(() => {
  let count = 0
  if (queryParams.value.routingNo) count++
  if (queryParams.value.routingName) count++
  if (queryParams.value.productName) count++
  if (dateRange.value && dateRange.value.length > 0) count++
  return count
})

function handleStatusTabClick(status) {
  activeStatusTab.value = status
  queryParams.value.routingStatus = status === 'all' ? undefined : status
  handleQuery()
}

function loadStatusCounts() {
  listRouting({ pageNum: 1, pageSize: 999 }).then(res => {
    const counts = { all: res.total };
    (pdm_routing_status.value || []).forEach(d => { counts[d.value] = 0 });
    (res.rows || []).forEach(r => { if (counts[r.routingStatus] !== undefined) counts[r.routingStatus]++ })
    statusCounts.value = counts
  }).catch(() => {})
}

function handleSelectionChange(selection) {
  ids.value = selection.map(item => item.routingId)
  multiple.value = !selection.length
}

function reset() {
  form.value = { routingId: undefined, routingName: undefined, versionNo: 'V1.0', productId: undefined, productName: undefined, remark: undefined, lineList: [] }
  proxy.resetForm('routingRef')
}

function handleAdd() { reset(); open.value = true; title.value = '添加工艺路线' }

function handleUpdate(row) {
  reset()
  getRouting(row.routingId).then(response => {
    form.value = response.data
    if (!form.value.lineList) form.value.lineList = []
    open.value = true
    title.value = '修改工艺路线'
  })
}

function handleView(row) {
  getRouting(row.routingId).then(response => {
    viewData.value = response.data
    viewOpen.value = true
  })
}

function handlePublish(row) {
  proxy.$modal.confirm(`确定发布工艺路线【${row.routingNo}】？发布后推送生产/计划岗位待办，车间可按工单调取`).then(() => {
    return publishRouting(row.routingId)
  }).then(() => {
    getList(); loadStatusCounts()
    proxy.$modal.msgSuccess('发布成功')
  }).catch(() => {})
}

function openProductPicker() {
  productPickerRef.value.open(form.value.productId)
}

function onProductConfirm(product) {
  form.value.productId = product.productId
  form.value.productName = product.productName
  proxy.$refs['routingRef'].clearValidate(['productId'])
}

function addLineRow() {
  form.value.lineList.push({ opSeq: (form.value.lineList.length + 1) * 10, processName: undefined, standardHours: undefined, prepareHours: undefined, yieldRate: undefined, operationDesc: undefined })
}

function submitForm() {
  proxy.$refs['routingRef'].validate(valid => {
    if (valid) {
      if (form.value.routingId != undefined) {
        updateRouting(form.value).then(() => { proxy.$modal.msgSuccess('修改成功'); open.value = false; getList(); loadStatusCounts() })
      } else {
        addRouting(form.value).then(() => { proxy.$modal.msgSuccess('新增成功'); open.value = false; getList(); loadStatusCounts() })
      }
    }
  })
}

function handleDelete(row) {
  const routingIds = row.routingId || ids.value
  proxy.$modal.confirm('是否确认删除选中的工艺路线？已发布路线不允许删除。').then(() => {
    return delRouting(routingIds)
  }).then(() => { getList(); loadStatusCounts(); proxy.$modal.msgSuccess('删除成功') }).catch(() => {})
}

async function handleExport() {
  let rows = await fetchAllPages(listRouting, proxy.addDateRange(queryParams.value, dateRange.value))
  if (ids.value && ids.value.length) { rows = rows.filter(i => ids.value.includes(i.routingId)) }
  if (!rows.length) { proxy.$modal.msgWarning('当前筛选下无数据可导出'); return }
  const headers = ['路线编号', '路线名称', '产品编码', '产品名称', '版本', '状态', '创建时间']
  downloadXlsx(`pdm_routing_${new Date().getTime()}`, headers, rows.map(i => [
    i.routingNo || '', i.routingName || '', i.productCode || '', i.productName || '', i.versionNo || '', statusLabel(i.routingStatus), i.createTime || ''
  ]))
}

function cancel() { open.value = false; reset() }

getList()
loadStatusCounts()
</script>

<style src="@/composables/mms-list-styles.scss" lang="scss" scoped></style>
<style scoped>
@import '@/views/pdm/style-craft.css';
</style>
