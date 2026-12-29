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
            <el-input v-model="queryParams.woNo" placeholder="工单号" clearable @keyup.enter="handleQuery">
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
            <el-input v-model="queryParams.planNo" placeholder="计划编号" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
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
          <button v-for="d in aps_wo_status" :key="d.value" class="status-tab" :class="[statusTabClass(d.value), { 'is-active': activeStatusTab === d.value }]" @click="handleStatusTabClick(d.value)">
            <span class="dot"></span><span>{{ d.label }}</span><span class="count">{{ statusCounts[d.value] || 0 }}</span>
          </button>
        </div>
        <button class="tip-pill" @click="showStatusHelp = true"><el-icon><WarningFilled /></el-icon><span>业务操作说明</span></button>
      </div>
      <div class="toolbar">
        <div class="left">
          <el-tag type="info" effect="plain">工单由计划下发自动生成，此处维护执行与进度</el-tag>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="aps_wo_columns" />
        </div>
      </div>

      <div class="table-wrap">
        <el-table ref="tableRef" v-loading="loading" :data="woList" border @header-dragend="onHeaderDragEnd" class="app-table">
          <el-table-column type="index" label="序号" :width="colWidth('序号', 70)" resizable align="center" />
          <el-table-column label="工单号" prop="woNo" :width="colWidth('woNo', 170)" resizable v-if="columns.woNo.visible">
            <template #default="scope"><span class="col-mono">{{ scope.row.woNo }}</span></template>
          </el-table-column>
          <el-table-column label="计划编号" prop="planNo" :width="colWidth('planNo', 170)" resizable v-if="columns.planNo.visible">
            <template #default="scope"><span class="col-mono">{{ scope.row.planNo || '-' }}</span></template>
          </el-table-column>
          <el-table-column label="订单号" prop="orderNo" :width="colWidth('orderNo', 150)" resizable v-if="columns.orderNo.visible">
            <template #default="scope"><span class="col-mono">{{ scope.row.orderNo || '-' }}</span></template>
          </el-table-column>
          <el-table-column label="产品名称" prop="productName" :min-width="colWidth('productName', 150)" resizable show-overflow-tooltip v-if="columns.productName.visible" />
          <el-table-column label="工单数量" prop="planQty" :width="colWidth('planQty', 95)" resizable align="right" v-if="columns.planQty.visible" />
          <el-table-column label="完成进度" :width="colWidth('完成进度', 180)" resizable v-if="columns.finishQty.visible">
            <template #default="scope">
              <div class="progress-cell">
                <el-progress :percentage="progressRate(scope.row)" :stroke-width="8" :show-text="false" />
                <span class="progress-num">{{ progressRate(scope.row) }}%</span>
              </div>
            </template>
          </el-table-column>
          <el-table-column label="工艺" prop="craftNo" :width="colWidth('craftNo', 160)" resizable v-if="columns.craftNo.visible">
            <template #default="scope">
              <span v-if="scope.row.craftNo" class="col-mono">{{ scope.row.craftNo }}<el-tag size="small" type="success" style="margin-left:4px">{{ scope.row.craftVersion }}</el-tag></span>
              <span v-else class="text-muted">未引用</span>
            </template>
          </el-table-column>
          <el-table-column label="计划完工" prop="planFinish" :width="colWidth('planFinish', 110)" resizable align="center" v-if="columns.planFinish.visible">
            <template #default="scope">
              <span :class="{ 'text-danger-overdue': isOverdue(scope.row) }">{{ (scope.row.planFinish || '-').substring(0, 10) }}</span>
            </template>
          </el-table-column>
          <el-table-column label="工单状态" prop="woStatus" :width="colWidth('woStatus', 100)" resizable align="center" v-if="columns.woStatus.visible">
            <template #default="scope">
              <span class="badge" :class="statusBadgeClass(scope.row.woStatus)">
                <span class="dot"></span>{{ statusLabel(scope.row.woStatus) }}
              </span>
            </template>
          </el-table-column>
          <el-table-column label="操作" :width="colWidth('操作', 230)" align="center" fixed="right" class-name="col-action">
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="primary" icon="EditPen" @click="openReport(scope.row)" v-if="scope.row.woStatus === '0' || scope.row.woStatus === '1'" v-hasPermi="['aps:wo:edit']">报工</el-button>
                <el-button link type="primary" icon="View" @click="handleView(scope.row)">详情</el-button>
                <el-button link type="primary" icon="Edit" @click="handleUpdate(scope.row)" v-if="scope.row.woStatus === '0' || scope.row.woStatus === '1'" v-hasPermi="['aps:wo:edit']">修改</el-button>
                <el-button link type="warning" icon="CircleClose" @click="handleClose(scope.row)" v-if="scope.row.woStatus === '0' || scope.row.woStatus === '1'" v-hasPermi="['aps:wo:close']">关闭</el-button>
                <el-button link type="danger" icon="Delete" @click="handleDelete(scope.row)" v-if="scope.row.woStatus === '0'" v-hasPermi="['aps:wo:remove']">删除</el-button>
              </div>
            </template>
          </el-table-column>
        </el-table>
      </div>

      <pagination v-show="total > 0" :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
    </div>

    <!-- 修改对话框 -->
    <el-dialog v-model="open" width="720px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg></div>
          <span class="rd-detail-header-title">修改工单</span>
        </div>
      </template>
      <el-form ref="woRef" :model="form" :rules="rules" label-width="100px">
        <el-row :gutter="20">
          <el-col :span="12"><el-form-item label="工单号"><el-input :model-value="form.woNo" disabled /></el-form-item></el-col>
          <el-col :span="12"><el-form-item label="工单数量" prop="planQty"><el-input-number v-model="form.planQty" :min="0.01" :precision="2" style="width: 100%" /></el-form-item></el-col>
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
        </el-row>
        <el-form-item label="备注" prop="remark"><el-input v-model="form.remark" type="textarea" placeholder="修改原因（留痕）" /></el-form-item>
      </el-form>
      <template #footer>
        <el-button type="primary" @click="submitForm">确 定</el-button>
        <el-button @click="open = false">取 消</el-button>
      </template>
    </el-dialog>

    <!-- 报工对话框 -->
    <el-dialog v-model="reportOpen" width="640px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 11l3 3 8-8"/><path d="M21 12v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11"/></svg></div>
          <span class="rd-detail-header-title">工单报工</span>
        </div>
      </template>
      <el-form ref="reportRef" :model="reportForm" :rules="reportRules" label-width="110px">
        <el-alert type="info" :closable="false" show-icon style="margin-bottom: 16px"
          :title="`工单 ${reportForm.woNo || ''}｜工单数量 ${reportForm.planQty ?? ''}，已报合格 ${reportForm.reported ?? 0}`" />
        <el-row :gutter="20">
          <el-col :span="12"><el-form-item label="工序名称" prop="processName"><el-input v-model="reportForm.processName" placeholder="如 烘干" /></el-form-item></el-col>
          <el-col :span="12"><el-form-item label="合格数量" prop="reportQty"><el-input-number v-model="reportForm.reportQty" :min="0.01" :precision="2" style="width: 100%" /></el-form-item></el-col>
        </el-row>
        <el-row :gutter="20">
          <el-col :span="12"><el-form-item label="不合格数量" prop="defectQty"><el-input-number v-model="reportForm.defectQty" :min="0" :precision="2" style="width: 100%" /></el-form-item></el-col>
          <el-col :span="12"><el-form-item label="报工人" prop="reportBy"><el-input v-model="reportForm.reportBy" placeholder="默认当前用户" /></el-form-item></el-col>
        </el-row>
        <el-form-item label="备注" prop="remark"><el-input v-model="reportForm.remark" type="textarea" placeholder="可选" /></el-form-item>
      </el-form>
      <template #footer>
        <el-button type="primary" @click="submitReport">提交报工</el-button>
        <el-button @click="reportOpen = false">取 消</el-button>
      </template>
    </el-dialog>

    <!-- 详情对话框 -->
    <el-dialog v-model="viewOpen" width="900px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 16V8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16z"/></svg></div>
          <span class="rd-detail-header-title">工单详情</span>
          <div class="rd-detail-header-sub" v-if="viewData.woNo">
            <div class="rd-detail-header-divider"></div>
            <span class="rd-detail-header-no">{{ viewData.woNo }}</span>
          </div>
        </div>
      </template>
      <div class="rd-page">
        <section class="rd-card">
          <div class="rd-card-header">
            <div class="rd-card-title">基本信息</div>
          </div>
          <div class="rd-card-body">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">工单号</span><div class="rd-value col-mono">{{ viewData.woNo || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">计划编号</span><div class="rd-value col-mono">{{ viewData.planNo || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">订单号</span><div class="rd-value col-mono">{{ viewData.orderNo || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">产品</span><div class="rd-value">{{ viewData.productName || '-' }}（{{ viewData.productCode || '-' }}）</div></div>
              <div class="rd-item"><span class="rd-label">工单数量</span><div class="rd-value">{{ viewData.planQty ?? '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">累计完成</span><div class="rd-value">{{ viewData.finishQty ?? 0 }} / 不合格 {{ viewData.defectQty ?? 0 }}</div></div>
              <div class="rd-item"><span class="rd-label">工艺引用</span><div class="rd-value col-mono">{{ viewData.craftNo || '未引用' }}{{ viewData.craftVersion ? '（' + viewData.craftVersion + '）' : '' }}</div></div>
              <div class="rd-item"><span class="rd-label">工单状态</span><div class="rd-value"><dict-tag :options="aps_wo_status" :value="viewData.woStatus" /></div></div>
              <div class="rd-item"><span class="rd-label">实际开工</span><div class="rd-value">{{ viewData.actualStart || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">实际完工</span><div class="rd-value">{{ viewData.actualFinish || '-' }}</div></div>
            </div>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header">
            <div class="rd-card-title">工序进度</div>
          </div>
          <div class="rd-card-body">
            <el-table :data="processRows" border size="small" empty-text="暂无报工记录">
              <el-table-column label="工序名称" prop="processName" width="160" />
              <el-table-column label="合格数量" prop="reportQty" width="110" align="right" />
              <el-table-column label="不合格" prop="defectQty" width="100" align="right" />
              <el-table-column label="最近报工时间" prop="lastReportTime" min-width="160" />
            </el-table>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header">
            <div class="rd-card-title">报工记录</div>
          </div>
          <div class="rd-card-body">
            <el-table :data="progressRows" border size="small" empty-text="暂无报工记录">
              <el-table-column label="工序名称" prop="processName" width="140" />
              <el-table-column label="合格" prop="reportQty" width="90" align="right" />
              <el-table-column label="不合格" prop="defectQty" width="90" align="right" />
              <el-table-column label="报工人" prop="reportBy" width="90" align="center" />
              <el-table-column label="报工时间" prop="reportTime" width="160" align="center" />
              <el-table-column label="来源" prop="source" width="90" align="center">
                <template #default="scope">{{ scope.row.source === 'openapi' ? '接口' : '手工' }}</template>
              </el-table-column>
              <el-table-column label="备注" prop="remark" min-width="120" />
            </el-table>
          </div>
        </section>
      </div>
      <template #footer>
        <el-button @click="viewOpen = false">关 闭</el-button>
      </template>
    </el-dialog>

    <!-- 关闭对话框 -->
    <el-dialog v-model="closeOpen" width="520px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <span class="rd-detail-header-title">工单关闭</span>
        </div>
      </template>
      <el-form ref="closeRef" :model="closeForm" :rules="{ reason: [{ required: true, message: '请填写关闭原因', trigger: 'blur' }] }" label-width="100px">
        <el-form-item label="关闭原因" prop="reason"><el-input v-model="closeForm.reason" type="textarea" :rows="2" placeholder="请输入关闭原因" /></el-form-item>
      </el-form>
      <template #footer>
        <el-button type="primary" @click="submitClose">确认关闭</el-button>
        <el-button @click="closeOpen = false">取 消</el-button>
      </template>
    </el-dialog>

    <!-- ===== 业务操作说明对话框 ===== -->
    <el-dialog v-model="showStatusHelp" title="生产工单业务操作说明" width="720px" append-to-body>
      <div class="status-help-content">
        <h4>一、状态流转图</h4>
        <div class="status-flow">
          <div class="flow-item"><el-tag type="primary">已下发</el-tag><el-icon class="flow-arrow"><ArrowRight /></el-icon></div>
          <div class="flow-item"><el-tag type="warning">执行中</el-tag><el-icon class="flow-arrow"><ArrowRight /></el-icon></div>
          <div class="flow-item"><el-tag type="success">已完成</el-tag></div>
        </div>
        <h4>二、业务规则</h4>
        <el-descriptions :column="1" border>
          <el-descriptions-item label="工单生成">工单由「生产计划」下发自动生成（AP 前缀），不提供手工建单入口</el-descriptions-item>
          <el-descriptions-item label="工艺引用">下发时按产品编码自动引用最新生效工艺并快照版本号；车间按工单调取该工艺执行</el-descriptions-item>
          <el-descriptions-item label="进度回传">报工累计完成量；首次报工写实际开工；累计数量达到工单数量自动完工并联动计划状态；累计报工不得超过工单数量</el-descriptions-item>
          <el-descriptions-item label="开放接口">生产执行侧可经 POST /open/aps/progress 回传进度（无需登录会话，按 API 鉴权）</el-descriptions-item>
        </el-descriptions>
      </div>
      <template #footer><el-button type="primary" @click="showStatusHelp = false">我知道了</el-button></template>
    </el-dialog>
  </div>
</template>

<script setup name="ApsWorkOrder">
import { listWo, getWo, updateWo, delWo, closeWo, reportProgress, listProgress, processProgress } from '@/api/aps/index'
import { useColumnResize } from '@/composables/useColumnResize'
import { ArrowDown, Delete, RefreshLeft, Search, Filter, WarningFilled } from '@element-plus/icons-vue'

const { proxy } = getCurrentInstance()
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('aps_wo_index')
const { aps_wo_status, aps_priority } = proxy.useDict('aps_wo_status', 'aps_priority')

const woList = ref([])
const open = ref(false)
const viewOpen = ref(false)
const viewData = ref({})
const processRows = ref([])
const progressRows = ref([])
const loading = ref(true)
const showSearch = ref(true)
const showStatusHelp = ref(false)
const showAdvanced = ref(false)
const total = ref(0)
const activeStatusTab = ref('all')
const statusCounts = ref({ all: 0 })
const reportOpen = ref(false)
const reportForm = ref({})
const closeOpen = ref(false)
const closeForm = ref({ woId: undefined, reason: undefined })

const defaultColumns = {
  woNo: { label: '工单号', visible: true },
  planNo: { label: '计划编号', visible: true },
  orderNo: { label: '订单号', visible: true },
  productName: { label: '产品名称', visible: true },
  planQty: { label: '工单数量', visible: true },
  finishQty: { label: '完成进度', visible: true },
  craftNo: { label: '工艺', visible: true },
  planFinish: { label: '计划完工', visible: true },
  woStatus: { label: '工单状态', visible: true }
}
function loadColumnVisibility() {
  try {
    const saved = localStorage.getItem('aps_wo_columns')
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
  queryParams: { pageNum: 1, pageSize: 10, woNo: undefined, orderNo: undefined, productName: undefined, planNo: undefined, woStatus: undefined, params: {} },
  rules: {
    planQty: [{ required: true, message: '请输入工单数量', trigger: 'blur' }]
  }
})
const { queryParams, form, rules } = toRefs(data)
const reportRules = {
  processName: [{ required: true, message: '请输入工序名称', trigger: 'blur' }],
  reportQty: [{ required: true, message: '请输入合格数量', trigger: 'blur' }]
}

function progressRate(row) {
  const plan = Number(row.planQty || 0)
  if (plan <= 0) return 0
  return Math.min(100, Math.round(Number(row.finishQty || 0) * 100 / plan * 10) / 10)
}

function isOverdue(row) {
  return row.woStatus === '1' && row.planFinish && new Date(row.planFinish) < new Date(new Date().toDateString())
}

function getList() {
  loading.value = true
  listWo(queryParams.value).then(response => {
    woList.value = response.rows
    total.value = response.total
    loading.value = false
    applySavedWidths()
  })
}

function statusLabel(status) { const item = aps_wo_status.value.find(d => d.value == status); return item ? item.label : '-' }
function statusBadgeClass(status) { const item = aps_wo_status.value.find(d => d.value == status); const map = { 'info': 'gray', 'success': 'green', 'danger': 'red', 'warning': 'amber', 'primary': 'blue' }; return map[item ? item.listClass : ''] || 'gray' }
function statusTabClass(value) { return { '0': 'tab-draft', '1': '', '2': 'tab-final', '3': 'tab-stopped', '4': 'tab-stopped' }[value] || '' }

function handleQuery() { queryParams.value.pageNum = 1; getList(); loadStatusCounts() }

function resetQuery() {
  queryParams.value.woNo = undefined
  queryParams.value.orderNo = undefined
  queryParams.value.productName = undefined
  queryParams.value.planNo = undefined
  queryParams.value.woStatus = undefined
  activeStatusTab.value = 'all'
  handleQuery()
}

function handleStatusTabClick(status) {
  activeStatusTab.value = status
  queryParams.value.woStatus = status === 'all' ? undefined : status
  handleQuery()
}

function loadStatusCounts() {
  listWo({ pageNum: 1, pageSize: 999 }).then(res => {
    const counts = { all: res.total };
    (aps_wo_status.value || []).forEach(d => { counts[d.value] = 0 });
    (res.rows || []).forEach(r => { if (counts[r.woStatus] !== undefined) counts[r.woStatus]++ })
    statusCounts.value = counts
  }).catch(() => {})
}

function handleUpdate(row) {
  getWo(row.woId).then(response => { form.value = response.data; open.value = true })
}

function openReport(row) {
  reportForm.value = { woId: row.woId, woNo: row.woNo, planQty: row.planQty, reported: row.finishQty || 0, processName: undefined, reportQty: undefined, defectQty: 0, reportBy: undefined, remark: undefined }
  reportOpen.value = true
}

function submitReport() {
  proxy.$refs['reportRef'].validate(valid => {
    if (valid) {
      reportProgress(reportForm.value).then(() => {
        proxy.$modal.msgSuccess('报工成功，进度已更新')
        reportOpen.value = false
        getList(); loadStatusCounts()
      })
    }
  })
}

function handleView(row) {
  getWo(row.woId).then(response => {
    viewData.value = response.data
    viewOpen.value = true
    processProgress(row.woId).then(res => { processRows.value = res.data || [] })
    listProgress(row.woId).then(res => { progressRows.value = res.data || [] })
  })
}

function handleClose(row) {
  closeForm.value = { woId: row.woId, reason: undefined }
  closeOpen.value = true
}

function submitClose() {
  proxy.$refs['closeRef'].validate(valid => {
    if (valid) {
      closeWo(closeForm.value.woId, closeForm.value.reason).then(() => {
        proxy.$modal.msgSuccess('工单已关闭')
        closeOpen.value = false
        getList(); loadStatusCounts()
      })
    }
  })
}

function submitForm() {
  proxy.$refs['woRef'].validate(valid => {
    if (valid) {
      updateWo(form.value).then(() => { proxy.$modal.msgSuccess('修改成功'); open.value = false; getList(); loadStatusCounts() })
    }
  })
}

function handleDelete(row) {
  proxy.$modal.confirm(`是否确认删除工单【${row.woNo}】？已开工工单不允许删除。`).then(function () {
    return delWo(row.woId)
  }).then(() => { getList(); loadStatusCounts(); proxy.$modal.msgSuccess('删除成功') }).catch(() => {})
}

getList()
loadStatusCounts()
</script>

<style src="@/composables/mms-list-styles.scss" lang="scss" scoped></style>
<style scoped>
@import '../aps-page.css';
.text-danger-overdue { color: var(--red-700); font-weight: 600; }
</style>
