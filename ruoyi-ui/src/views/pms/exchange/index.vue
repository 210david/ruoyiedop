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
          <label>换货编号</label>
          <div class="control">
            <el-input v-model="queryParams.exchangeNo" placeholder="请输入" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <label>采购订单编号</label>
          <div class="control">
            <el-input v-model="queryParams.orderNo" placeholder="请输入" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <label>供应商名称</label>
          <div class="control">
            <el-input v-model="queryParams.supplierName" placeholder="请输入" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <label>换货状态</label>
          <div class="control is-select">
            <el-select v-model="queryParams.exchangeStatus" placeholder="全部" clearable @change="handleQuery">
              <template #prefix><el-icon><Filter /></el-icon></template>
              <el-option v-for="d in pms_exchange_status" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>审批人</label>
          <div class="control">
            <el-input v-model="queryParams.approveBy" placeholder="请输入" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>创建时间</label>
          <div class="control">
            <el-date-picker v-model="dateRange" type="daterange" range-separator="-" start-placeholder="开始日期" end-placeholder="结束日期" value-format="YYYY-MM-DD" style="width: 100%" />
          </div>
        </div>
      </div>
      <div class="filter-actions">
        <div class="filter-info"><el-icon><Filter /></el-icon> 已选 {{ activeFilterCount }} 个条件，支持回车快速搜索</div>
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
          <button v-for="s in pms_exchange_status" :key="s.value"
            class="status-tab" :class="[statusTabClass(s.value), { 'is-active': activeStatusTab === s.value }]"
            @click="handleStatusTabClick(s.value)">
            <span class="dot"></span><span>{{ s.label }}</span><span class="count">{{ statusCounts[s.value] || 0 }}</span>
          </button>
        </div>
      </div>

      <div class="toolbar">
        <div class="left">
          <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['pms:exchange:add']">新增</el-button>
          <el-button type="danger" plain icon="Delete" :disabled="multiple" @click="handleDelete" v-hasPermi="['pms:exchange:remove']">删除</el-button>
          <el-button type="info" plain icon="Upload" @click="handleExport" v-hasPermi="['pms:exchange:export']">导出</el-button>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="pms_exchange_columns" />
        </div>
      </div>

      <el-table ref="tableRef" border stripe v-loading="loading" :data="exchangeList" @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd">
        <el-table-column type="selection" width="55" align="center" />
        <el-table-column type="index" label="序号" width="85" align="center" />
        <el-table-column label="换货编号" prop="exchangeNo" key="exchangeNo" :width="colWidth('exchangeNo', 160)" resizable align="center" v-if="columns.exchangeNo.visible" />
        <el-table-column label="采购订单编号" prop="orderNo" key="orderNo" :width="colWidth('orderNo', 160)" resizable align="center" v-if="columns.orderNo.visible" />
        <el-table-column label="供应商名称" prop="supplierName" key="supplierName" :min-width="colWidth('supplierName', 150)" resizable show-overflow-tooltip align="center" v-if="columns.supplierName.visible" />
        <el-table-column label="换货总数量" prop="totalQty" key="totalQty" :width="colWidth('totalQty', 110)" resizable align="center" v-if="columns.totalQty.visible" />
        <el-table-column label="换货原因" prop="exchangeReason" key="exchangeReason" :min-width="colWidth('exchangeReason', 160)" resizable show-overflow-tooltip align="center" v-if="columns.exchangeReason.visible" />
        <el-table-column label="换货状态" prop="exchangeStatus" key="exchangeStatus" :width="colWidth('exchangeStatus', 100)" resizable align="center" v-if="columns.exchangeStatus.visible">
          <template #default="scope">
            <span class="badge" :class="statusBadgeClass(scope.row.exchangeStatus)"><span class="dot"></span>{{ statusLabel(scope.row.exchangeStatus) }}</span>
          </template>
        </el-table-column>
        <el-table-column label="完成日期" prop="finishDate" key="finishDate" :width="colWidth('finishDate', 110)" resizable align="center" v-if="columns.finishDate.visible" />
        <el-table-column label="审批人" prop="approveBy" key="approveBy" :width="colWidth('approveBy', 100)" resizable align="center" v-if="columns.approveBy.visible" />
        <el-table-column label="创建时间" prop="createTime" key="createTime" :width="colWidth('createTime', 160)" resizable align="center" v-if="columns.createTime.visible" />
        <el-table-column label="操作" width="140" align="center" fixed="right" class-name="col-action">
          <template #default="scope">
            <div class="action-btn-row">
              <el-button link type="primary" icon="View" @click="handleView(scope.row)" v-hasPermi="['pms:exchange:query']">详情</el-button>
              <el-button v-if="scope.row.exchangeStatus === '0'" link type="warning" icon="Check" @click="handleApprove(scope.row)" v-hasPermi="['pms:exchange:edit']">审批</el-button>
              <el-button v-if="scope.row.exchangeStatus === '1'" link type="success" icon="CircleCheck" @click="handleFinish(scope.row)" v-hasPermi="['pms:exchange:edit']">完成</el-button>
            </div>
          </template>
        </el-table-column>
      </el-table>

      <pagination v-show="total > 0" :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
    </div>

    <!-- 新增/修改弹窗 -->
    <el-dialog v-model="open" width="850px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M17 1l4 4-4 4"/><path d="M3 11V9a4 4 0 0 1 4-4h14"/><path d="M7 23l-4-4 4-4"/><path d="M21 13v2a4 4 0 0 1-4 4H3"/></svg></div>
          <span class="rd-detail-header-title">{{ title }}</span>
        </div>
      </template>
      <el-form ref="exchangeRef" :model="form" :rules="rules" label-width="110px">
        <div class="rd-page">
          <section class="rd-card">
            <div class="rd-card-header">
              <div class="rd-card-title">
                <span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/></svg></span>
                基本信息
              </div>
            </div>
            <div class="rd-card-body">
              <el-row>
                <el-col :span="12"><el-form-item label="换货编号" prop="exchangeNo"><el-input v-model="form.exchangeNo" placeholder="保存后自动生成" disabled /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="采购订单编号" prop="orderNo"><el-input v-model="form.orderNo" placeholder="请输入关联采购订单编号" /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="供应商名称" prop="supplierName"><el-input v-model="form.supplierName" placeholder="请输入供应商名称" /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="换货原因" prop="exchangeReason"><el-input v-model="form.exchangeReason" placeholder="请输入换货原因" /></el-form-item></el-col>
                <el-col :span="24"><el-form-item label="备注" prop="remark"><el-input v-model="form.remark" type="textarea" :rows="2" placeholder="请输入备注" /></el-form-item></el-col>
              </el-row>
            </div>
          </section>
          <section class="rd-card">
            <div class="rd-card-header">
              <div class="rd-card-title">
                <span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="1" y="3" width="15" height="13"/><polygon points="16 8 20 8 23 11 23 16 16 16 16 8"/><circle cx="5.5" cy="18.5" r="2.5"/><circle cx="18.5" cy="18.5" r="2.5"/></svg></span>
                换货明细
              </div>
              <el-button type="primary" size="small" plain icon="Plus" @click="addDetailRow">添加明细</el-button>
            </div>
            <div class="rd-card-body">
              <el-table :data="form.detailList" border size="small">
                <el-table-column label="序号" type="index" width="55" align="center" />
                <el-table-column label="物料编码" min-width="130">
                  <template #default="scope"><el-input v-model="scope.row.materialCode" placeholder="物料编码" /></template>
                </el-table-column>
                <el-table-column label="物料名称" min-width="160">
                  <template #default="scope"><el-input v-model="scope.row.materialName" placeholder="物料名称" /></template>
                </el-table-column>
                <el-table-column label="规格型号" min-width="130">
                  <template #default="scope"><el-input v-model="scope.row.specModel" placeholder="规格型号" /></template>
                </el-table-column>
                <el-table-column label="单位" width="90">
                  <template #default="scope"><el-input v-model="scope.row.unit" placeholder="单位" /></template>
                </el-table-column>
                <el-table-column label="换货数量" width="140">
                  <template #default="scope"><el-input-number v-model="scope.row.exchangeQty" :min="0" :precision="2" controls-position="right" style="width: 100%" /></template>
                </el-table-column>
                <el-table-column label="换货原因" min-width="150">
                  <template #default="scope"><el-input v-model="scope.row.exchangeReason" placeholder="换货原因" /></template>
                </el-table-column>
                <el-table-column label="操作" width="70" align="center">
                  <template #default="scope">
                    <el-button link type="danger" icon="Delete" @click="form.detailList.splice(scope.$index, 1)" />
                  </template>
                </el-table-column>
              </el-table>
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
          <span class="rd-detail-header-title">换货详情</span>
        </div>
      </template>
      <div class="rd-page">
        <section class="rd-card">
          <div class="rd-card-header"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/></svg></span>基本信息</div></div>
          <div class="rd-card-body">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">换货编号</span><div class="rd-value">{{ viewForm.exchangeNo }}</div></div>
              <div class="rd-item"><span class="rd-label">采购订单编号</span><div class="rd-value">{{ viewForm.orderNo || '暂无' }}</div></div>
              <div class="rd-item"><span class="rd-label">供应商名称</span><div class="rd-value">{{ viewForm.supplierName || '暂无' }}</div></div>
              <div class="rd-item"><span class="rd-label">换货状态</span><div class="rd-value"><dict-tag :options="pms_exchange_status" :value="viewForm.exchangeStatus" /></div></div>
              <div class="rd-item"><span class="rd-label">换货总数量</span><div class="rd-value">{{ viewForm.totalQty }}</div></div>
              <div class="rd-item"><span class="rd-label">完成日期</span><div class="rd-value">{{ viewForm.finishDate || '暂无' }}</div></div>
              <div class="rd-item rd-item--full"><span class="rd-label">换货原因</span><div class="rd-value">{{ viewForm.exchangeReason || '暂无' }}</div></div>
              <div class="rd-item rd-item--full" v-if="viewForm.approveOpinion"><span class="rd-label">审批意见</span><div class="rd-value">{{ viewForm.approveOpinion }}（{{ viewForm.approveBy }}）</div></div>
              <div class="rd-item rd-item--full"><span class="rd-label">备注</span><div class="rd-value" :class="{ 'rd-value--muted': !viewForm.remark }">{{ viewForm.remark || '暂无' }}</div></div>
            </div>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect x="1" y="3" width="15" height="13"/><polygon points="16 8 20 8 23 11 23 16 16 16 16 8"/></svg></span>换货明细</div></div>
          <div class="rd-card-body">
            <el-table :data="viewForm.detailList || []" border size="small">
              <el-table-column label="物料编码" prop="materialCode" min-width="120" />
              <el-table-column label="物料名称" prop="materialName" min-width="150" />
              <el-table-column label="规格型号" prop="specModel" min-width="120" />
              <el-table-column label="单位" prop="unit" width="80" align="center" />
              <el-table-column label="换货数量" prop="exchangeQty" width="100" align="right" />
              <el-table-column label="换货原因" prop="exchangeReason" min-width="140" />
            </el-table>
          </div>
        </section>
      </div>
      <template #footer>
        <div class="dialog-footer"><el-button @click="viewOpen = false">关 闭</el-button></div>
      </template>
    </el-dialog>

    <!-- 审批弹窗 -->
    <el-dialog v-model="approveOpen" width="620px" append-to-body draggable class="rd-dialog" :title="'换货审批 - ' + approveForm.exchangeNo">
      <el-form ref="approveRef" :model="approveForm" label-width="100px">
        <el-form-item label="审批结果">
          <el-radio-group v-model="approveForm.exchangeStatus">
            <el-radio value="1">批准</el-radio>
            <el-radio value="2">驳回</el-radio>
          </el-radio-group>
        </el-form-item>
        <el-form-item label="审批意见">
          <el-input v-model="approveForm.approveOpinion" type="textarea" :rows="3" placeholder="请输入审批意见" />
        </el-form-item>
      </el-form>
      <template #footer>
        <div class="dialog-footer">
          <el-button type="primary" @click="submitApprove">确 定</el-button>
          <el-button @click="approveOpen = false">取 消</el-button>
        </div>
      </template>
    </el-dialog>
  </div>
</template>

<script setup name="PmsExchange">
import { ArrowDown } from '@element-plus/icons-vue'
import { listExchange, getExchange, addExchange, updateExchange, delExchange, approveExchange, finishExchange } from '@/api/pms/exchange'
import { useColumnResize } from '@/composables/useColumnResize'

const { proxy } = getCurrentInstance()
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('pms_exchange_index')
const { pms_exchange_status } = proxy.useDict('pms_exchange_status')

const exchangeList = ref([])
const open = ref(false)
const viewOpen = ref(false)
const approveOpen = ref(false)
const loading = ref(true)
const showSearch = ref(true)
const showAdvanced = ref(false)
const dateRange = ref([])
const ids = ref([])
const multiple = ref(true)
const total = ref(0)
const title = ref('')
const viewForm = ref({})
const approveForm = ref({})

const data = reactive({
  form: {},
  queryParams: {
    pageNum: 1,
    pageSize: 10,
    exchangeNo: undefined,
    orderNo: undefined,
    supplierName: undefined,
    exchangeStatus: undefined
  },
  rules: {
    orderNo: [{ required: true, message: '采购订单编号不能为空', trigger: 'blur' }],
    exchangeReason: [{ required: true, message: '换货原因不能为空', trigger: 'blur' }]
  }
})

const { queryParams, form, rules } = toRefs(data)

// 列显隐配置 - 从 localStorage 恢复保存的设置
const defaultColumns = {
  exchangeNo: { label: '换货编号', visible: true },
  orderNo: { label: '采购订单编号', visible: true },
  supplierName: { label: '供应商名称', visible: true },
  totalQty: { label: '换货总数量', visible: true },
  exchangeReason: { label: '换货原因', visible: true },
  exchangeStatus: { label: '换货状态', visible: true },
  finishDate: { label: '完成日期', visible: true },
  approveBy: { label: '审批人', visible: true },
  createTime: { label: '创建时间', visible: true }
}

function loadColumnVisibility() {
  try {
    const saved = localStorage.getItem('pms_exchange_columns')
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
  return ['exchangeNo', 'orderNo', 'supplierName', 'exchangeStatus', 'approveBy'].filter(k => queryParams.value[k]).length
})

function statusLabel(status) { const item = pms_exchange_status.value.find(d => d.value == status); return item ? item.label : '-' }

function statusBadgeClass(status) { const map = { '0': 'blue', '1': 'green', '2': 'red', '3': 'green' }; return map[status] || 'gray' }

function statusTabClass(value) { const map = { '0': 'tab-audit', '1': 'tab-done', '2': 'tab-reject', '3': 'tab-done' }; return map[value] || 'tab-audit' }

function loadStatusCounts() {
  const query = { ...queryParams.value, pageNum: 1, pageSize: 9999, exchangeStatus: undefined }
  listExchange(query).then(res => {
    const counts = { all: 0 }
    pms_exchange_status.value.forEach(d => { counts[d.value] = 0 })
    const rows = res.rows || []
    rows.forEach(row => { const s = row.exchangeStatus; if (counts[s] !== undefined) counts[s]++ })
    counts.all = rows.length
    statusCounts.value = counts
  }).catch(() => { statusCounts.value = { all: 0 } })
}
const statusCounts = ref({ all: 0 })

function handleStatusTabClick(status) { activeStatusTab.value = status; queryParams.value.exchangeStatus = status === 'all' ? undefined : status; handleQuery() }
const activeStatusTab = ref('all')

function getList() {
  loading.value = true
  listExchange(queryParams.value).then(response => {
    exchangeList.value = response.rows
    total.value = response.total
    loading.value = false
    applySavedWidths()
  })
  loadStatusCounts()
}

function reset() {
  form.value = {
    exchangeId: undefined, exchangeNo: null, orderNo: null, supplierName: null,
    exchangeReason: null, remark: null, detailList: []
  }
  proxy.resetForm('exchangeRef')
}

function handleQuery() { showAdvanced.value = false; proxy.addDateRange(queryParams.value, dateRange.value, 'CreateTime'); queryParams.value.pageNum = 1; getList() }
function resetQuery() {
  queryParams.value = { pageNum: 1, pageSize: queryParams.value.pageSize,
    exchangeNo: undefined, orderNo: undefined, supplierName: undefined,
    exchangeStatus: undefined, approveBy: undefined, params: {} }
  dateRange.value = []
  activeStatusTab.value = 'all'
  getList()
}
function handleSelectionChange(selection) { ids.value = selection.map(item => item.exchangeId); multiple.value = !selection.length }

function handleAdd() { reset(); open.value = true; title.value = '新增采购换货' }

function handleView(row) {
  getExchange(row.exchangeId).then(response => { viewForm.value = response.data; viewOpen.value = true })
}

function submitForm() {
  proxy.$refs['exchangeRef'].validate(valid => {
    if (valid) {
      if (form.value.exchangeId != null) {
        updateExchange(form.value).then(() => { proxy.$modal.msgSuccess('修改成功'); open.value = false; getList() })
      } else {
        addExchange(form.value).then(() => { proxy.$modal.msgSuccess('新增成功'); open.value = false; getList() })
      }
    }
  })
}

function handleDelete(row) {
  const exchangeIds = row.exchangeId || ids.value
  proxy.$modal.confirm('是否确认删除换货编号为"' + exchangeIds + '"的数据项？').then(() => delExchange(exchangeIds)).then(() => { getList(); proxy.$modal.msgSuccess('删除成功') }).catch(() => {})
}

function handleExport() {
  proxy.download('pms/exchange/export', { ...queryParams.value }, `pms_exchange_${new Date().getTime()}.xlsx`)
}

function handleApprove(row) {
  approveForm.value = { exchangeId: row.exchangeId, exchangeNo: row.exchangeNo, exchangeStatus: '1', approveOpinion: '' }
  approveOpen.value = true
}
function submitApprove() {
  approveExchange(approveForm.value.exchangeId, { exchangeStatus: approveForm.value.exchangeStatus, approveOpinion: approveForm.value.approveOpinion }).then(() => {
    proxy.$modal.msgSuccess('审批成功'); approveOpen.value = false; getList()
  })
}
function handleFinish(row) {
  proxy.$modal.confirm('确认完成换货单"' + row.exchangeNo + '"？').then(() => finishExchange(row.exchangeId)).then(() => { proxy.$modal.msgSuccess('已完成'); getList() }).catch(() => {})
}

function addDetailRow() {
  if (!form.value.detailList) form.value.detailList = []
  form.value.detailList.push({ materialId: null, materialCode: '', materialName: '', specModel: '', unit: '', exchangeQty: 1, exchangeReason: '' })
}

function cancel() { open.value = false; reset() }

getList()
</script>
