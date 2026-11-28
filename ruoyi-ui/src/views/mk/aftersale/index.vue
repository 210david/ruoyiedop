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
          <label>售后编号</label>
          <div class="control">
            <el-input v-model="queryParams.aftersaleNo" placeholder="请输入" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <label>客户</label>
          <div class="control">
            <el-input v-model="queryParams.customerName" placeholder="请输入" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
        <div class="field">
          <label>售后类型</label>
          <div class="control is-select">
            <el-select v-model="queryParams.aftersaleType" placeholder="全部" clearable @change="handleQuery">
              <el-option v-for="d in marketing_aftersale_type" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field">
          <label>状态</label>
          <div class="control is-select">
            <el-select v-model="queryParams.aftersaleStatus" placeholder="全部" clearable @change="handleQuery">
              <el-option v-for="d in marketing_aftersale_status" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>严重程度</label>
          <div class="control is-select">
            <el-select v-model="queryParams.severity" placeholder="全部" clearable @change="handleQuery">
              <el-option v-for="d in marketing_aftersale_severity" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>物料名称</label>
          <div class="control">
            <el-input v-model="queryParams.materialName" placeholder="请输入" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
      </div>
      <div class="filter-actions">
        <div class="filter-info"><el-icon><Filter /></el-icon> 已选 {{ activeFilterCount }} 个条件</div>
        <div class="filter-buttons">
          <el-button icon="RefreshLeft" @click="resetQuery">重置</el-button>
          <el-button type="primary" icon="Search" @click="handleQuery">搜索</el-button>
        </div>
      </div>
    </div>

    <!-- ===== Table Section ===== -->
    <div class="surface list-surface">
      <div class="status-tabs">
        <div class="tabs-track">
          <button class="status-tab" :class="{ 'is-active': activeStatusTab === 'all' }" @click="handleStatusTabClick('all')">
            <span class="dot"></span><span>全部</span><span class="count">{{ statusCounts.all }}</span>
          </button>
          <button v-for="s in marketing_aftersale_status" :key="s.value"
            class="status-tab" :class="[statusTabClass(s.value), { 'is-active': activeStatusTab === s.value }]"
            @click="handleStatusTabClick(s.value)">
            <span class="dot"></span><span>{{ s.label }}</span><span class="count">{{ statusCounts[s.value] || 0 }}</span>
          </button>
        </div>
      </div>

      <div class="toolbar">
        <div class="left">
          <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['marketing:aftersale:add']">新增</el-button>
          <el-button type="danger" plain icon="Delete" :disabled="multiple" @click="handleDelete" v-hasPermi="['marketing:aftersale:remove']">删除</el-button>
          <el-button type="info" plain icon="Upload" @click="handleExport" v-hasPermi="['marketing:aftersale:export']">导出</el-button>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="mk_aftersale_columns" />
        </div>
      </div>

      <el-table ref="tableRef" border stripe v-loading="loading" :data="aftersaleList" @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd">
        <el-table-column type="selection" width="55" align="center" />
        <el-table-column type="index" label="序号" key="序号" width="85" resizable align="center" />
        <el-table-column label="售后编号" prop="aftersaleNo" key="aftersaleNo" :width="colWidth('aftersaleNo', 160)" resizable align="center" v-if="columns.aftersaleNo.visible" />
        <el-table-column label="客户" prop="customerName" key="customerName" :min-width="colWidth('customerName', 140)" resizable show-overflow-tooltip align="center" v-if="columns.customerName.visible" />
        <el-table-column label="关联订单" prop="orderNo" key="orderNo" :width="colWidth('orderNo', 150)" resizable align="center" v-if="columns.orderNo.visible" />
        <el-table-column label="物料名称" prop="materialName" key="materialName" :min-width="colWidth('materialName', 130)" resizable show-overflow-tooltip align="center" v-if="columns.materialName.visible" />
        <el-table-column label="批次号" prop="batchNo" key="batchNo" :width="colWidth('batchNo', 110)" resizable align="center" v-if="columns.batchNo.visible" />
        <el-table-column label="售后日期" prop="aftersaleDate" key="aftersaleDate" :width="colWidth('aftersaleDate', 110)" resizable align="center" v-if="columns.aftersaleDate.visible" />
        <el-table-column label="类型" prop="aftersaleType" key="aftersaleType" :width="colWidth('aftersaleType', 100)" resizable align="center" v-if="columns.aftersaleType.visible">
          <template #default="scope"><span class="badge violet">{{ aftersaleTypeLabel(scope.row.aftersaleType) }}</span></template>
        </el-table-column>
        <el-table-column label="严重程度" prop="severity" key="severity" :width="colWidth('severity', 90)" resizable align="center" v-if="columns.severity.visible">
          <template #default="scope"><span class="badge blue">{{ severityLabel(scope.row.severity) }}</span></template>
        </el-table-column>
        <el-table-column label="索赔金额" prop="claimAmt" key="claimAmt" :width="colWidth('claimAmt', 110)" resizable align="center" v-if="columns.claimAmt.visible">
          <template #default="scope"><span>{{ scope.row.claimAmt != null ? '￥' + scope.row.claimAmt : '-' }}</span></template>
        </el-table-column>
        <el-table-column label="状态" prop="aftersaleStatus" key="aftersaleStatus" :width="colWidth('aftersaleStatus', 90)" resizable align="center" v-if="columns.aftersaleStatus.visible">
          <template #default="scope"><span class="badge" :class="statusBadgeClass(scope.row.aftersaleStatus)"><span class="dot"></span>{{ statusLabel(scope.row.aftersaleStatus) }}</span></template>
        </el-table-column>
        <el-table-column label="操作" width="140" align="center" fixed="right" class-name="col-action">
          <template #default="scope">
            <div class="action-btn-row">
              <el-button link type="primary" icon="View" @click="handleView(scope.row)" v-hasPermi="['marketing:aftersale:query']">详情</el-button>
              <el-button v-if="scope.row.aftersaleStatus === '0'" link type="warning" icon="Promotion" @click="handleAccept(scope.row)" v-hasPermi="['marketing:aftersale:edit']">受理</el-button>
              <el-button v-if="scope.row.aftersaleStatus === '1'" link type="success" icon="EditPen" @click="handleComplete(scope.row)" v-hasPermi="['marketing:aftersale:edit']">完成处理</el-button>
              <el-button v-if="scope.row.aftersaleStatus === '2'" link type="danger" icon="CircleCheck" @click="handleClose(scope.row)" v-hasPermi="['marketing:aftersale:close']">关闭</el-button>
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
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/></svg></div>
          <span class="rd-detail-header-title">{{ title }}</span>
        </div>
      </template>
      <el-form ref="aftersaleRef" :model="form" :rules="rules" label-width="110px">
        <div class="rd-page">
          <section class="rd-card">
            <div class="rd-card-header"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/></svg></span>基本信息</div></div>
            <div class="rd-card-body">
              <el-row>
                <el-col :span="12"><el-form-item label="售后编号" prop="aftersaleNo"><el-input v-model="form.aftersaleNo" placeholder="保存后自动生成" disabled /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="客户名称" prop="customerName"><el-input v-model="form.customerName" placeholder="请输入客户名称" /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="关联订单" prop="orderNo"><el-input v-model="form.orderNo" placeholder="请输入销售订单编号" /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="售后日期" prop="aftersaleDate"><el-date-picker v-model="form.aftersaleDate" type="date" value-format="YYYY-MM-DD" placeholder="选择日期" style="width: 100%" /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="物料名称" prop="materialName"><el-input v-model="form.materialName" placeholder="请输入涉事物料名称" /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="物料编码" prop="materialCode"><el-input v-model="form.materialCode" placeholder="请输入物料编码" /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="批次号" prop="batchNo"><el-input v-model="form.batchNo" placeholder="请输入批次号" /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="售后类型" prop="aftersaleType">
                  <el-select v-model="form.aftersaleType" placeholder="请选择" style="width: 100%"><el-option v-for="d in marketing_aftersale_type" :key="d.value" :label="d.label" :value="d.value" /></el-select>
                </el-form-item></el-col>
                <el-col :span="12"><el-form-item label="严重程度" prop="severity">
                  <el-select v-model="form.severity" placeholder="请选择" style="width: 100%"><el-option v-for="d in marketing_aftersale_severity" :key="d.value" :label="d.label" :value="d.value" /></el-select>
                </el-form-item></el-col>
                <el-col :span="24"><el-form-item label="问题描述" prop="defectDesc"><el-input v-model="form.defectDesc" type="textarea" :rows="3" placeholder="请输入问题描述" /></el-form-item></el-col>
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

    <!-- 完成处理弹窗 -->
    <el-dialog v-model="completeOpen" width="680px" append-to-body draggable class="rd-dialog" :title="'完成处理 - ' + completeForm.aftersaleNo">
      <el-form ref="completeRef" :model="completeForm" label-width="110px">
        <el-form-item label="处理结果" prop="handleResult">
          <el-select v-model="completeForm.handleResult" placeholder="请选择" style="width: 100%">
            <el-option v-for="d in marketing_aftersale_result" :key="d.value" :label="d.label" :value="d.value" />
          </el-select>
        </el-form-item>
        <el-form-item label="退货数量"><el-input-number v-model="completeForm.returnQty" :min="0" :precision="2" controls-position="right" style="width: 100%" /></el-form-item>
        <el-form-item label="退货金额"><el-input-number v-model="completeForm.returnAmt" :min="0" :precision="2" controls-position="right" style="width: 100%" /></el-form-item>
        <el-form-item label="索赔金额"><el-input-number v-model="completeForm.claimAmt" :min="0" :precision="2" controls-position="right" style="width: 100%" /></el-form-item>
        <el-form-item label="处理描述"><el-input v-model="completeForm.handleDesc" type="textarea" :rows="3" placeholder="请输入处理描述" /></el-form-item>
      </el-form>
      <template #footer>
        <div class="dialog-footer">
          <el-button type="primary" @click="submitComplete">确 定</el-button>
          <el-button @click="completeOpen = false">取 消</el-button>
        </div>
      </template>
    </el-dialog>

    <!-- 详情弹窗 -->
    <el-dialog v-model="viewOpen" width="900px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"/><circle cx="12" cy="12" r="3"/></svg></div>
          <span class="rd-detail-header-title">售后详情</span>
        </div>
      </template>
      <div class="rd-page">
        <section class="rd-card">
          <div class="rd-card-header"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/></svg></span>基本信息</div></div>
          <div class="rd-card-body">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">售后编号</span><div class="rd-value">{{ viewForm.aftersaleNo }}</div></div>
              <div class="rd-item"><span class="rd-label">客户</span><div class="rd-value">{{ viewForm.customerName || '暂无' }}</div></div>
              <div class="rd-item"><span class="rd-label">关联订单</span><div class="rd-value">{{ viewForm.orderNo || '暂无' }}</div></div>
              <div class="rd-item"><span class="rd-label">售后日期</span><div class="rd-value">{{ viewForm.aftersaleDate || '暂无' }}</div></div>
              <div class="rd-item"><span class="rd-label">物料名称</span><div class="rd-value">{{ viewForm.materialName || '暂无' }}</div></div>
              <div class="rd-item"><span class="rd-label">物料编码</span><div class="rd-value">{{ viewForm.materialCode || '暂无' }}</div></div>
              <div class="rd-item"><span class="rd-label">批次号</span><div class="rd-value">{{ viewForm.batchNo || '暂无' }}</div></div>
              <div class="rd-item"><span class="rd-label">售后类型</span><div class="rd-value"><dict-tag :options="marketing_aftersale_type" :value="viewForm.aftersaleType" /></div></div>
              <div class="rd-item"><span class="rd-label">严重程度</span><div class="rd-value"><dict-tag :options="marketing_aftersale_severity" :value="viewForm.severity" /></div></div>
              <div class="rd-item"><span class="rd-label">状态</span><div class="rd-value"><dict-tag :options="marketing_aftersale_status" :value="viewForm.aftersaleStatus" /></div></div>
              <div class="rd-item rd-item--full"><span class="rd-label">问题描述</span><div class="rd-value" :class="{ 'rd-value--muted': !viewForm.defectDesc }">{{ viewForm.defectDesc || '暂无' }}</div></div>
            </div>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M9 11l3 3L22 4"/><path d="M21 12v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11"/></svg></span>处理信息</div></div>
          <div class="rd-card-body">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">处理结果</span><div class="rd-value"><dict-tag v-if="viewForm.handleResult" :options="marketing_aftersale_result" :value="viewForm.handleResult" /><span v-else class="rd-value--muted">暂无</span></div></div>
              <div class="rd-item"><span class="rd-label">退货数量</span><div class="rd-value">{{ viewForm.returnQty != null ? viewForm.returnQty : '暂无' }}</div></div>
              <div class="rd-item"><span class="rd-label">退货金额</span><div class="rd-value">{{ viewForm.returnAmt != null ? '￥' + viewForm.returnAmt : '暂无' }}</div></div>
              <div class="rd-item"><span class="rd-label">索赔金额</span><div class="rd-value">{{ viewForm.claimAmt != null ? '￥' + viewForm.claimAmt : '暂无' }}</div></div>
              <div class="rd-item rd-item--full"><span class="rd-label">处理描述</span><div class="rd-value" :class="{ 'rd-value--muted': !viewForm.handleDesc }">{{ viewForm.handleDesc || '暂无' }}</div></div>
              <div class="rd-item rd-item--full" v-if="viewForm.closeTime"><span class="rd-label">关闭时间</span><div class="rd-value">{{ viewForm.closeTime }}</div></div>
              <div class="rd-item rd-item--full"><span class="rd-label">备注</span><div class="rd-value" :class="{ 'rd-value--muted': !viewForm.remark }">{{ viewForm.remark || '暂无' }}</div></div>
            </div>
          </div>
        </section>
      </div>
      <template #footer><div class="dialog-footer"><el-button @click="viewOpen = false">关 闭</el-button></div></template>
    </el-dialog>
  </div>
</template>

<script setup name="MkAftersale">
import { ArrowDown } from '@element-plus/icons-vue'
import { listAftersale, getAftersale, addAftersale, updateAftersale, delAftersale, acceptAftersale, completeAftersale, closeAftersale } from '@/api/mk/aftersale'
import { useColumnResize } from '@/composables/useColumnResize'

const { proxy } = getCurrentInstance()
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('mk_aftersale_index')
const { marketing_aftersale_type, marketing_aftersale_status, marketing_aftersale_severity, marketing_aftersale_result } = proxy.useDict('marketing_aftersale_type', 'marketing_aftersale_status', 'marketing_aftersale_severity', 'marketing_aftersale_result')

const aftersaleList = ref([])
const open = ref(false)
const viewOpen = ref(false)
const completeOpen = ref(false)
const loading = ref(true)
const showSearch = ref(true)
const showAdvanced = ref(false)
const ids = ref([])
const multiple = ref(true)
const total = ref(0)
const title = ref('')
const viewForm = ref({})
const completeForm = ref({})
const statusCounts = ref({ all: 0 })
const activeStatusTab = ref('all')

const data = reactive({
  form: {},
  queryParams: {
    pageNum: 1,
    pageSize: 10,
    aftersaleNo: undefined,
    customerName: undefined,
    aftersaleType: undefined,
    aftersaleStatus: undefined,
    severity: undefined,
    materialName: undefined
  },
  rules: {
    customerName: [{ required: true, message: '客户名称不能为空', trigger: 'blur' }],
    aftersaleType: [{ required: true, message: '售后类型不能为空', trigger: 'change' }],
    aftersaleDate: [{ required: true, message: '售后日期不能为空', trigger: 'change' }]
  }
})

const { queryParams, form, rules } = toRefs(data)

// 列显隐配置 - 从 localStorage 恢复保存的设置
const defaultColumns = {
  aftersaleNo: { label: '售后编号', visible: true },
  customerName: { label: '客户', visible: true },
  orderNo: { label: '关联订单', visible: true },
  materialName: { label: '物料名称', visible: true },
  batchNo: { label: '批次号', visible: true },
  aftersaleDate: { label: '售后日期', visible: true },
  aftersaleType: { label: '类型', visible: true },
  severity: { label: '严重程度', visible: true },
  claimAmt: { label: '索赔金额', visible: true },
  aftersaleStatus: { label: '状态', visible: true }
}

function loadColumnVisibility() {
  try {
    const saved = localStorage.getItem('mk_aftersale_columns')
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
  return ['aftersaleNo', 'customerName', 'aftersaleType', 'aftersaleStatus', 'severity', 'materialName'].filter(k => queryParams.value[k]).length
})

function statusTabClass(value) { const map = { '0': 'tab-audit', '1': 'tab-audit', '2': 'tab-reject', '3': 'tab-done' }; return map[value] || 'tab-audit' }

/** 字典徽章 label 函数 */
function aftersaleTypeLabel(v) { const item = marketing_aftersale_type.value.find(d => d.value == v); return item ? item.label : '-' }
function severityLabel(v) { const item = marketing_aftersale_severity.value.find(d => d.value == v); return item ? item.label : '-' }
function statusLabel(v) { const item = marketing_aftersale_status.value.find(d => d.value == v); return item ? item.label : '-' }
function statusBadgeClass(v) { const map = { '0': 'amber', '1': 'blue', '2': 'blue', '3': 'green', '4': 'red', '5': 'gray' }; return map[v] || 'gray' }

function loadStatusCounts() {
  const query = { ...queryParams.value, pageNum: 1, pageSize: 9999, aftersaleStatus: undefined }
  listAftersale(query).then(res => {
    const counts = { all: 0 }
    marketing_aftersale_status.value.forEach(d => { counts[d.value] = 0 })
    const rows = res.rows || []
    rows.forEach(row => { const s = row.aftersaleStatus; if (counts[s] !== undefined) counts[s]++ })
    counts.all = rows.length
    statusCounts.value = counts
  }).catch(() => { statusCounts.value = { all: 0 } })
}

function handleStatusTabClick(status) { activeStatusTab.value = status; queryParams.value.aftersaleStatus = status === 'all' ? undefined : status; handleQuery() }

function getList() {
  loading.value = true
  listAftersale(queryParams.value).then(response => {
    aftersaleList.value = response.rows
    total.value = response.total
    loading.value = false
    applySavedWidths()
  })
  loadStatusCounts()
}

function reset() {
  form.value = {
    aftersaleId: undefined, aftersaleNo: null, customerName: null, orderNo: null,
    materialName: null, materialCode: null, batchNo: null, aftersaleDate: null,
    aftersaleType: 'quality', severity: '2', defectDesc: null
  }
  proxy.resetForm('aftersaleRef')
}

function handleQuery() { queryParams.value.pageNum = 1; getList() }
function resetQuery() {
  queryParams.value = {
    pageNum: 1,
    pageSize: queryParams.value.pageSize,
    aftersaleNo: undefined,
    customerName: undefined,
    aftersaleType: undefined,
    aftersaleStatus: undefined,
    severity: undefined,
    materialName: undefined,
    params: {}
  }
  activeStatusTab.value = 'all'
  handleQuery()
}
function handleSelectionChange(selection) { ids.value = selection.map(item => item.aftersaleId); multiple.value = !selection.length }

function handleAdd() { reset(); open.value = true; title.value = '新增售后' }

function handleView(row) {
  getAftersale(row.aftersaleId).then(response => { viewForm.value = response.data; viewOpen.value = true })
}

function submitForm() {
  proxy.$refs['aftersaleRef'].validate(valid => {
    if (valid) {
      if (form.value.aftersaleId != null) {
        updateAftersale(form.value).then(() => { proxy.$modal.msgSuccess('修改成功'); open.value = false; getList() })
      } else {
        addAftersale(form.value).then(() => { proxy.$modal.msgSuccess('新增成功'); open.value = false; getList() })
      }
    }
  })
}

function handleDelete(row) {
  const aftersaleIds = row.aftersaleId || ids.value
  proxy.$modal.confirm('是否确认删除售后编号为"' + aftersaleIds + '"的数据项？').then(() => delAftersale(aftersaleIds)).then(() => { getList(); proxy.$modal.msgSuccess('删除成功') }).catch(() => {})
}

function handleExport() {
  proxy.download('mk/aftersale/export', { ...queryParams.value }, `aftersale_${new Date().getTime()}.xlsx`)
}

function handleAccept(row) {
  proxy.$modal.confirm('确认受理售后单"' + row.aftersaleNo + '"？').then(() => acceptAftersale(row.aftersaleId)).then(() => { proxy.$modal.msgSuccess('已受理'); getList() }).catch(() => {})
}

function handleComplete(row) {
  completeForm.value = { aftersaleId: row.aftersaleId, aftersaleNo: row.aftersaleNo, handleResult: 'close', returnQty: 0, returnAmt: 0, claimAmt: 0, handleDesc: '' }
  completeOpen.value = true
}
function submitComplete() {
  if (!completeForm.value.handleResult) { proxy.$modal.msgError('请选择处理结果'); return }
  completeAftersale(completeForm.value).then(() => { proxy.$modal.msgSuccess('处理完成'); completeOpen.value = false; getList() })
}

function handleClose(row) {
  proxy.$modal.confirm('确认关闭售后单"' + row.aftersaleNo + '"？').then(() => closeAftersale(row.aftersaleId)).then(() => { proxy.$modal.msgSuccess('已关闭'); getList() }).catch(() => {})
}

function cancel() { open.value = false; reset() }

getList()
</script>
