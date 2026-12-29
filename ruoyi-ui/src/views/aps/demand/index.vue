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
            <el-input v-model="queryParams.demandNo" placeholder="需求单号" clearable @keyup.enter="handleQuery">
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
            <el-select v-model="queryParams.isExport" placeholder="出口订单" clearable style="width: 100%">
              <el-option label="出口订单" value="1" /><el-option label="国内订单" value="0" />
            </el-select>
          </div>
        </div>
      </div>
      <div class="filter-actions">
        <div class="filter-info">
          <el-icon><Filter /></el-icon> 支持回车快速搜索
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
          <button v-for="d in aps_demand_status" :key="d.value" class="status-tab" :class="[statusTabClass(d.value), { 'is-active': activeStatusTab === d.value }]" @click="handleStatusTabClick(d.value)">
            <span class="dot"></span><span>{{ d.label }}</span><span class="count">{{ statusCounts[d.value] || 0 }}</span>
          </button>
        </div>
        <button class="tip-pill" @click="showStatusHelp = true"><el-icon><QuestionFilled /></el-icon><span>业务操作说明</span></button>
      </div>
      <div class="toolbar">
        <div class="left">
          <el-button type="primary" plain icon="Refresh" @click="handleSync" v-hasPermi="['aps:demand:sync']">同步销售订单</el-button>
          <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['aps:demand:add']">手工新增</el-button>
          <el-button type="success" plain icon="DocumentAdd" :disabled="multiple || !canToPlan" @click="handleToPlan" v-hasPermi="['aps:demand:toplan']">转生产计划</el-button>
          <button type="button" class="btn-soft is-danger-outline" :disabled="multiple" @click="handleDelete" v-hasPermi="['aps:demand:remove']">
            <el-icon><Delete /></el-icon> 删除
          </button>
          <div class="toolbar-divider"></div>
          <button type="button" class="btn-soft is-outline" @click="handleExport" v-hasPermi="['aps:demand:export']">
            <el-icon><Download /></el-icon> 导出
          </button>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="aps_demand_columns" />
        </div>
      </div>

      <div class="table-wrap">
        <el-table ref="tableRef" v-loading="loading" :data="demandList" border @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd" class="app-table">
          <el-table-column type="selection" width="55" align="center" />
          <el-table-column type="index" label="序号" key="序号" :width="colWidth('序号', 85)" resizable align="center" />
          <el-table-column label="需求单号" prop="demandNo" key="demandNo" :width="colWidth('demandNo', 170)" resizable v-if="columns.demandNo.visible">
            <template #default="scope"><span class="col-mono">{{ scope.row.demandNo }}</span></template>
          </el-table-column>
          <el-table-column label="订单号" prop="orderNo" key="orderNo" :width="colWidth('orderNo', 150)" resizable v-if="columns.orderNo.visible">
            <template #default="scope"><span class="col-mono">{{ scope.row.orderNo || '手工' }}</span></template>
          </el-table-column>
          <el-table-column label="客户名称" prop="customerName" key="customerName" :min-width="colWidth('customerName', 150)" resizable show-overflow-tooltip v-if="columns.customerName.visible" />
          <el-table-column label="产品编码" prop="productCode" key="productCode" :width="colWidth('productCode', 130)" resizable v-if="columns.productCode.visible">
            <template #default="scope"><span class="col-mono">{{ scope.row.productCode }}</span></template>
          </el-table-column>
          <el-table-column label="产品名称" prop="productName" key="productName" :min-width="colWidth('productName', 160)" resizable show-overflow-tooltip v-if="columns.productName.visible" />
          <el-table-column label="订单数量" prop="demandQty" key="demandQty" :width="colWidth('demandQty', 100)" resizable align="right" v-if="columns.demandQty.visible" />
          <el-table-column label="已转计划" prop="planedQty" key="planedQty" :width="colWidth('planedQty', 100)" resizable align="right" v-if="columns.planedQty.visible" />
          <el-table-column label="交货日期" prop="demandDate" key="demandDate" :width="colWidth('demandDate', 110)" resizable align="center" v-if="columns.demandDate.visible">
            <template #default="scope">{{ (scope.row.demandDate || '-').substring(0, 10) }}</template>
          </el-table-column>
          <el-table-column label="出口" prop="isExport" key="isExport" :width="colWidth('出口', 70)" resizable align="center" v-if="columns.isExport.visible">
            <template #default="scope">
              <span v-if="scope.row.isExport === '1'" class="badge amber"><span class="dot"></span>出口</span>
              <span v-else class="text-muted">-</span>
            </template>
          </el-table-column>
          <el-table-column label="需求状态" prop="demandStatus" key="demandStatus" :width="colWidth('demandStatus', 100)" resizable align="center" v-if="columns.demandStatus.visible">
            <template #default="scope">
              <span class="badge" :class="statusBadgeClass(scope.row.demandStatus)">
                <span class="dot"></span>{{ statusLabel(scope.row.demandStatus) }}
              </span>
            </template>
          </el-table-column>
          <el-table-column label="创建时间" prop="createTime" key="createTime" :width="colWidth('createTime', 160)" resizable align="center" v-if="columns.createTime.visible" />
          <el-table-column label="操作" :width="colWidth('操作', 150)" align="center" fixed="right" class-name="col-action">
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="primary" icon="DocumentAdd" @click="handleToPlanRow(scope.row)" v-if="scope.row.demandStatus !== '2' && remainingQty(scope.row) > 0" v-hasPermi="['aps:demand:toplan']">转计划</el-button>
                <el-button link type="primary" icon="Edit" @click="handleUpdate(scope.row)" v-if="scope.row.demandStatus === '0'" v-hasPermi="['aps:demand:edit']">修改</el-button>
                <el-button link type="danger" icon="Delete" @click="handleDelete(scope.row)" v-if="scope.row.demandStatus !== '1'" v-hasPermi="['aps:demand:remove']">删除</el-button>
              </div>
            </template>
          </el-table-column>
        </el-table>
      </div>

      <pagination v-show="total > 0" :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
    </div>

    <!-- 手工新增/修改对话框 -->
    <el-dialog v-model="open" width="720px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg></div>
          <span class="rd-detail-header-title">{{ title }}</span>
        </div>
      </template>
      <el-form ref="demandRef" :model="form" :rules="rules" label-width="100px">
        <el-row :gutter="20">
          <el-col :span="12"><el-form-item label="产品名称" prop="productName"><el-input v-model="form.productName" placeholder="请输入产品名称" /></el-form-item></el-col>
          <el-col :span="12"><el-form-item label="产品编码" prop="productCode"><el-input v-model="form.productCode" placeholder="请输入产品编码" /></el-form-item></el-col>
        </el-row>
        <el-row :gutter="20">
          <el-col :span="12"><el-form-item label="客户名称" prop="customerName"><el-input v-model="form.customerName" placeholder="请输入客户名称" /></el-form-item></el-col>
          <el-col :span="12"><el-form-item label="订单数量" prop="demandQty"><el-input-number v-model="form.demandQty" :min="0.01" :precision="2" style="width: 100%" /></el-form-item></el-col>
        </el-row>
        <el-row :gutter="20">
          <el-col :span="12"><el-form-item label="交货日期" prop="demandDate"><el-date-picker v-model="form.demandDate" type="date" value-format="YYYY-MM-DD" style="width: 100%" /></el-form-item></el-col>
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

    <!-- 转生产计划对话框 -->
    <el-dialog v-model="toPlanOpen" width="720px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 11H3a2 2 0 0 0-2 2v7a2 2 0 0 0 2 2h6a2 2 0 0 0 2-2v-7a2 2 0 0 0-2-2z"/><path d="M22 11h-6a2 2 0 0 0-2 2v7a2 2 0 0 0 2 2h6a2 2 0 0 0 2-2v-7a2 2 0 0 0-2-2z"/></svg></div>
          <span class="rd-detail-header-title">转生产计划</span>
        </div>
      </template>
      <el-form ref="toPlanRef" :model="toPlanForm" :rules="toPlanRules" label-width="100px">
        <el-alert type="info" :closable="false" show-icon style="margin-bottom: 16px"
          :title="`来源：${toPlanForm.sourceName}｜订单数量 ${toPlanForm.demandQty}，已转 ${toPlanForm.planedQty}`" />
        <el-row :gutter="20">
          <el-col :span="12"><el-form-item label="计划数量" prop="planQty"><el-input-number v-model="toPlanForm.planQty" :min="0.01" :max="toPlanForm.maxQty" :precision="2" style="width: 100%" /></el-form-item></el-col>
          <el-col :span="12"><el-form-item label="优先级" prop="priority">
            <el-select v-model="toPlanForm.priority" style="width: 100%">
              <el-option v-for="d in aps_priority" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </el-form-item></el-col>
        </el-row>
        <el-row :gutter="20">
          <el-col :span="12"><el-form-item label="计划开始" prop="planStart"><el-date-picker v-model="toPlanForm.planStart" type="date" value-format="YYYY-MM-DD" style="width: 100%" /></el-form-item></el-col>
          <el-col :span="12"><el-form-item label="计划完工" prop="planFinish"><el-date-picker v-model="toPlanForm.planFinish" type="date" value-format="YYYY-MM-DD" style="width: 100%" /></el-form-item></el-col>
        </el-row>
        <el-form-item label="备注" prop="remark"><el-input v-model="toPlanForm.remark" type="textarea" placeholder="计划说明（可选）" /></el-form-item>
      </el-form>
      <template #footer>
        <el-button type="primary" @click="submitToPlan">生成计划</el-button>
        <el-button @click="toPlanOpen = false">取 消</el-button>
      </template>
    </el-dialog>

    <!-- ===== 业务操作说明对话框 ===== -->
    <el-dialog v-model="showStatusHelp" title="待排产需求业务操作说明" width="820px" append-to-body>
      <div class="status-help-content">
        <!-- 一、业务释义 -->
        <h4>一、业务释义</h4>
        <div class="highlight-card highlight-primary">
          <div class="highlight-card-title">什么是待排产需求？</div>
          <div class="highlight-card-body">
            <strong>待排产需求</strong>是计划排程的入口单据：营销模块销售订单发货/完成后，系统按订单明细自动生成待排产需求；线下急单也可手工录入。每条需求记录客户、产品、订单数量、交货日期与出口标记，经「转生产计划」进入排产流程。<br/><br/>
            需求以<strong>订单明细行</strong>为粒度、以 order_item_id 幂等去重，同一明细不会重复生成；这是制造业「以销定产」的第一环，保障排产数量与销售承诺一致。
          </div>
        </div>

        <!-- 二、状态流转图 -->
        <h4>二、状态流转图</h4>
        <div class="status-flow">
          <div class="flow-item">
            <el-tag type="warning">待排产</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
            <el-tag size="small" type="primary">点击「转计划」</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
          </div>
          <div class="flow-item">
            <el-tag type="success">已转计划</el-tag>
          </div>
        </div>
        <div class="status-flow" style="margin-top: 8px;">
          <div class="flow-item">
            <el-tag type="warning">待排产</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
            <el-tag size="small" type="primary">点击「删除」</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
            <el-tag type="danger">已删除</el-tag>
            <el-tag size="small" type="info">异常终止</el-tag>
          </div>
        </div>

        <!-- 三、各状态说明 -->
        <h4>三、各状态说明</h4>
        <el-descriptions :column="1" border>
          <el-descriptions-item label="待排产">需求创建后的初始状态（含销售订单同步与手工新增）。可修改、删除；剩余未转数量大于 0 时可点「转计划」分批生成生产计划</el-descriptions-item>
          <el-descriptions-item label="已转计划">累计转计划数量已达订单数量，系统自动置为此状态。单据保留用于追溯，不允许再转计划，也不允许删除</el-descriptions-item>
        </el-descriptions>

        <!-- 四、新增/修改表单填写指南 -->
        <h4>四、新增/修改表单填写指南</h4>
        <div class="highlight-card highlight-warning">
          <div class="highlight-card-title">手工新增/修改表单</div>
          <div class="highlight-card-body">
            <p>• <strong>产品名称：</strong>线下急单的产品名称，用于工单与工艺匹配<span style="color: #f56c6c;">*必填</span></p>
            <p>• <strong>产品编码：</strong>须与工艺档案的产品编码一致，下发工单时按此引用生效工艺</p>
            <p>• <strong>客户名称：</strong>需求来源客户，便于按客户跟踪交付</p>
            <p>• <strong>订单数量：</strong>本需求的生产总量，转计划数量不能超过它<span style="color: #f56c6c;">*必填</span></p>
            <p>• <strong>交货日期：</strong>客户要求的交付日期，作为排产与逾期预警依据</p>
            <p>• <strong>出口订单：</strong>开关打开后需求标记为出口单，看板可按订单类型筛选</p>
          </div>
        </div>
        <div class="highlight-card highlight-warning" style="margin-top: 12px;">
          <div class="highlight-card-title">转生产计划弹窗</div>
          <div class="highlight-card-body">
            <p>• <strong>计划数量：</strong>默认带出剩余未转数量，可改小实现分批转计划，不能超过剩余量<span style="color: #f56c6c;">*必填</span></p>
            <p>• <strong>优先级：</strong>普通/加急/特急，影响下发与执行顺序</p>
            <p>• <strong>计划开始/计划完工：</strong>计划起止日期，默认完工日期带出需求交货日期</p>
          </div>
        </div>

        <!-- 五、核心业务规则 -->
        <h4>五、核心业务规则</h4>
        <div class="highlight-card highlight-primary">
          <div class="highlight-card-title">同步与转计划规则</div>
          <div class="highlight-card-body">
            <p>• <strong>同步口径：</strong>仅拉取营销模块「已发货/已完成」的审核通过订单明细；同一订单明细以明细行ID幂等去重，已同步的自动跳过</p>
            <p>• <strong>剩余量校验：</strong>转计划数量不得超过「订单数量 − 已转计划」；后端再次校验，防止超转</p>
            <p>• <strong>自动累计：</strong>转计划成功后自动累计已转数量，转满自动置「已转计划」</p>
            <p>• <strong>删除保护：</strong>已转计划的需求不允许删除，保障计划源头可追溯</p>
          </div>
        </div>
        <div class="highlight-card highlight-danger" style="margin-top: 12px;">
          <div class="highlight-card-title">重要提醒</div>
          <div class="highlight-card-body">
            <p>产品编码是工单引用工艺的唯一纽带：编码填写错误会导致下发工单时<strong>引用不到生效工艺</strong>，请与工艺档案保持一致。</p>
          </div>
        </div>

        <!-- 六、管控说明 -->
        <h4>六、管控说明</h4>
        <div class="highlight-card highlight-success">
          <div class="highlight-card-title">数据权限与流程衔接</div>
          <div class="highlight-card-body">
            <p>• 需求列表按<strong>部门数据权限</strong>过滤，仅可见本部门（含授权范围）的需求</p>
            <p>• 「同步销售订单」「手工新增」「转计划」「删除」「导出」按钮均按菜单权限（aps:demand:*）控制显隐</p>
            <p>• 需求转出的计划在「生产计划」页面维护；计划下发后生成生产工单并自动引用生效工艺</p>
          </div>
        </div>

        <!-- 七、业务操作流程 -->
        <h4>七、业务操作流程</h4>
        <el-timeline>
          <el-timeline-item type="primary" :hollow="true">
            <strong>同步/录入需求：</strong>点击「同步销售订单」批量拉取已发货订单明细，或「手工新增」录入线下急单，需求单号自动生成
          </el-timeline-item>
          <el-timeline-item type="warning" :hollow="true">
            <strong>核对需求：</strong>检查产品编码与交货日期，必要时修改或删除错误需求
          </el-timeline-item>
          <el-timeline-item type="success" :hollow="true">
            <strong>转生产计划：</strong>选择需求行点「转计划」，确认计划数量与起止日期后生成计划；数量转满自动置「已转计划」
          </el-timeline-item>
          <el-timeline-item type="info" :hollow="true">
            <strong>后续跟踪：</strong>到「生产计划」页面评审下发；工单执行进度在「生产进度看板」可视化跟踪
          </el-timeline-item>
        </el-timeline>
      </div>
      <template #footer><el-button type="primary" @click="showStatusHelp = false">我知道了</el-button></template>
    </el-dialog>
  </div>
</template>

<script setup name="ApsDemand">
import { listDemand, getDemand, syncDemand, addDemand, updateDemand, delDemand, addPlan } from '@/api/aps/index'
import { fetchAllPages, downloadXlsx } from '@/utils/csvExport'
import { useColumnResize } from '@/composables/useColumnResize'
import { ArrowDown, ArrowRight, Delete, Download, QuestionFilled, RefreshLeft, Search, Filter } from '@element-plus/icons-vue'

const { proxy } = getCurrentInstance()
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('aps_demand_index')
const { aps_demand_status, aps_priority } = proxy.useDict('aps_demand_status', 'aps_priority')

const demandList = ref([])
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
const toPlanOpen = ref(false)
const toPlanForm = ref({})

const defaultColumns = {
  demandNo: { label: '需求单号', visible: true },
  orderNo: { label: '订单号', visible: true },
  customerName: { label: '客户名称', visible: true },
  productCode: { label: '产品编码', visible: true },
  productName: { label: '产品名称', visible: true },
  demandQty: { label: '订单数量', visible: true },
  planedQty: { label: '已转计划', visible: true },
  demandDate: { label: '交货日期', visible: true },
  isExport: { label: '出口', visible: true },
  demandStatus: { label: '需求状态', visible: true },
  createTime: { label: '创建时间', visible: true }
}
function loadColumnVisibility() {
  try {
    const saved = localStorage.getItem('aps_demand_columns')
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
  queryParams: { pageNum: 1, pageSize: 10, demandNo: undefined, orderNo: undefined, productName: undefined, demandStatus: undefined, isExport: undefined, params: {} },
  rules: {
    productName: [{ required: true, message: '请输入产品名称', trigger: 'blur' }],
    demandQty: [{ required: true, message: '请输入订单数量', trigger: 'blur' }]
  }
})
const { queryParams, form, rules } = toRefs(data)

/** 勾选行是否都可转计划 */
const canToPlan = computed(() => selectedRows.value.length > 0 && selectedRows.value.every(r => r.demandStatus !== '2' && remainingQty(r) > 0))

function remainingQty(row) {
  const d = Number(row.demandQty || 0), p = Number(row.planedQty || 0)
  return Math.max(0, d - p)
}

function getList() {
  loading.value = true
  listDemand(queryParams.value).then(response => {
    demandList.value = response.rows
    total.value = response.total
    loading.value = false
    applySavedWidths()
  })
}

function statusLabel(status) { const item = aps_demand_status.value.find(d => d.value == status); return item ? item.label : '-' }
function statusBadgeClass(status) { const item = aps_demand_status.value.find(d => d.value == status); const map = { 'info': 'gray', 'success': 'green', 'danger': 'red', 'warning': 'amber', 'primary': 'blue' }; return map[item ? item.listClass : ''] || 'gray' }
function statusTabClass(value) { return value === '0' ? 'tab-draft' : (value === '1' ? 'tab-final' : 'tab-stopped') }

function handleQuery() { showAdvanced.value = false; queryParams.value.pageNum = 1; getList(); loadStatusCounts() }

function resetQuery() {
  queryParams.value.demandNo = undefined
  queryParams.value.orderNo = undefined
  queryParams.value.productName = undefined
  queryParams.value.demandStatus = undefined
  queryParams.value.isExport = undefined
  activeStatusTab.value = 'all'
  handleQuery()
}

function handleStatusTabClick(status) {
  activeStatusTab.value = status
  queryParams.value.demandStatus = status === 'all' ? undefined : status
  handleQuery()
}

function loadStatusCounts() {
  listDemand({ pageNum: 1, pageSize: 999 }).then(res => {
    const counts = { all: res.total };
    (aps_demand_status.value || []).forEach(d => { counts[d.value] = 0 });
    (res.rows || []).forEach(r => { if (counts[r.demandStatus] !== undefined) counts[r.demandStatus]++ })
    statusCounts.value = counts
  }).catch(() => {})
}

function handleSelectionChange(selection) {
  ids.value = selection.map(item => item.demandId)
  selectedRows.value = selection
  multiple.value = !selection.length
}

function reset() {
  form.value = { demandId: undefined, productName: undefined, productCode: undefined, customerName: undefined, demandQty: undefined, demandDate: undefined, isExport: '0', remark: undefined }
  proxy.resetForm('demandRef')
}

function handleAdd() { reset(); open.value = true; title.value = '手工新增待排产需求' }

function handleUpdate(row) {
  reset()
  getDemand(row.demandId).then(response => { form.value = response.data; open.value = true; title.value = '修改待排产需求' })
}

function handleSync() {
  proxy.$modal.confirm('将从营销模块同步已发货/已完成订单明细生成待排产需求（已同步明细自动跳过），是否继续？').then(() => {
    return syncDemand()
  }).then(res => {
    proxy.$modal.msgSuccess(res.msg || '同步完成')
    getList(); loadStatusCounts()
  }).catch(() => {})
}

/** 工具栏批量转计划（仅支持单条来源，多选时取第一条） */
function handleToPlan() { if (selectedRows.value.length) openToPlan(selectedRows.value[0]) }

function handleToPlanRow(row) { openToPlan(row) }

function openToPlan(row) {
  toPlanForm.value = {
    demandId: row.demandId,
    sourceName: `${row.demandNo}（${row.orderNo || '手工'}）`,
    demandQty: row.demandQty,
    planedQty: row.planedQty || 0,
    maxQty: remainingQty(row),
    planQty: remainingQty(row),
    priority: '0',
    planStart: undefined,
    planFinish: row.demandDate,
    remark: undefined
  }
  toPlanOpen.value = true
}

function submitToPlan() {
  proxy.$refs['toPlanRef'].validate(valid => {
    if (valid) {
      const f = toPlanForm.value
      addPlan({
        demandId: f.demandId,
        planName: f.sourceName,
        planQty: f.planQty,
        planStart: f.planStart,
        planFinish: f.planFinish,
        priority: f.priority,
        remark: f.remark
      }).then(() => {
        proxy.$modal.msgSuccess('生产计划已生成，请到「生产计划」页面下发')
        toPlanOpen.value = false
        getList(); loadStatusCounts()
      })
    }
  })
}

function submitForm() {
  proxy.$refs['demandRef'].validate(valid => {
    if (valid) {
      if (form.value.demandId != undefined) {
        updateDemand(form.value).then(() => { proxy.$modal.msgSuccess('修改成功'); open.value = false; getList(); loadStatusCounts() })
      } else {
        addDemand(form.value).then(() => { proxy.$modal.msgSuccess('新增成功'); open.value = false; getList(); loadStatusCounts() })
      }
    }
  })
}

function handleDelete(row) {
  const demandIds = row.demandId || ids.value
  proxy.$modal.confirm('是否确认删除选中的待排产需求？已转计划需求不允许删除。').then(function () {
    return delDemand(demandIds)
  }).then(() => { getList(); loadStatusCounts(); proxy.$modal.msgSuccess('删除成功') }).catch(() => {})
}

async function handleExport() {
  let rows = await fetchAllPages(listDemand, queryParams.value)
  if (ids.value && ids.value.length) { rows = rows.filter(i => ids.value.includes(i.demandId)) }
  if (!rows.length) { proxy.$modal.msgWarning('当前筛选下无数据可导出'); return }
  const headers = ['需求单号', '订单号', '客户名称', '产品编码', '产品名称', '订单数量', '已转计划', '交货日期', '出口', '需求状态', '创建时间']
  downloadXlsx(`aps_demand_${new Date().getTime()}`, headers, rows.map(i => [
    i.demandNo || '', i.orderNo || '', i.customerName || '', i.productCode || '', i.productName || '',
    i.demandQty, i.planedQty, (i.demandDate || '').substring(0, 10), i.isExport === '1' ? '出口' : '国内', statusLabel(i.demandStatus), i.createTime || ''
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
