<template>
  <div class="app-container aps-page">
    <!-- ===== Filter Card ===== -->
    <div class="surface filter-card" v-show="showSearch">
      <div class="filter-head">
        <div class="filter-title"><span class="glyph"></span> 筛选条件</div>
      </div>
      <div class="filter-bar">
        <div class="field"><div class="control">
            <el-input v-model="queryParams.woNo" placeholder="工单号" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field"><div class="control">
            <el-input v-model="queryParams.materialCode" placeholder="物料编码" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field"><div class="control">
            <el-select v-model="queryParams.requireStatus" placeholder="状态" clearable style="width: 100%">
              <el-option v-for="d in aps_material_status" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field"><div class="control">
            <el-button type="primary" icon="Search" @click="handleQuery" style="width:100%">查询</el-button>
          </div>
        </div>
      </div>
    </div>

    <!-- ===== Table Section ===== -->
    <div class="surface">
      <div class="toolbar">
        <div class="left">
          <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['aps:material:add']">手工补充</el-button>
          <button type="button" class="btn-soft is-danger-outline" :disabled="multiple" @click="handleDelete" v-hasPermi="['aps:material:remove']">
            <el-icon><Delete /></el-icon> 删除
          </button>
          <div class="toolbar-divider"></div>
          <button type="button" class="btn-soft is-outline" @click="handleExport" v-hasPermi="['aps:material:export']">
            <el-icon><Download /></el-icon> 导出
          </button>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="aps_material_columns" />
        </div>
      </div>

      <div class="table-wrap">
        <el-table ref="tableRef" v-loading="loading" :data="materialList" border @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd" class="app-table">
          <el-table-column type="selection" width="55" align="center" />
          <el-table-column type="index" label="序号" :width="colWidth('序号', 85)" resizable align="center" />
          <el-table-column label="工单号" prop="woNo" :width="colWidth('woNo', 160)" resizable v-if="columns.woNo.visible">
            <template #default="scope"><span class="col-mono">{{ scope.row.woNo }}</span></template>
          </el-table-column>
          <el-table-column label="物料编码" prop="materialCode" :width="colWidth('materialCode', 140)" resizable v-if="columns.materialCode.visible">
            <template #default="scope"><span class="col-mono">{{ scope.row.materialCode }}</span></template>
          </el-table-column>
          <el-table-column label="物料名称" prop="materialName" :min-width="colWidth('materialName', 150)" resizable show-overflow-tooltip v-if="columns.materialName.visible" />
          <el-table-column label="规格型号" prop="specModel" :width="colWidth('specModel', 110)" resizable show-overflow-tooltip v-if="columns.specModel.visible" />
          <el-table-column label="需求数量" prop="requireQty" :width="colWidth('requireQty', 100)" resizable align="right" v-if="columns.requireQty.visible" />
          <el-table-column label="已领数量" prop="issuedQty" :width="colWidth('issuedQty', 100)" resizable align="right" v-if="columns.issuedQty.visible" />
          <el-table-column label="进度" :width="colWidth('进度', 170)" resizable v-if="columns.progress.visible">
            <template #default="scope">
              <div class="progress-cell">
                <el-progress :percentage="issueRate(scope.row)" :stroke-width="8" :show-text="false" />
                <span class="progress-num">{{ issueRate(scope.row) }}%</span>
              </div>
            </template>
          </el-table-column>
          <el-table-column label="状态" prop="requireStatus" :width="colWidth('requireStatus', 100)" resizable align="center" v-if="columns.requireStatus.visible">
            <template #default="scope">
              <span class="badge" :class="statusBadgeClass(scope.row.requireStatus)">
                <span class="dot"></span>{{ statusLabel(scope.row.requireStatus) }}
              </span>
            </template>
          </el-table-column>
          <el-table-column label="来源" prop="sourceType" :width="colWidth('sourceType', 110)" resizable align="center" v-if="columns.sourceType.visible">
            <template #default="scope">{{ scope.row.sourceType === '2' ? '手工补充' : '工单展开' }}</template>
          </el-table-column>
          <el-table-column label="备注" prop="remark" :min-width="colWidth('备注', 140)" resizable show-overflow-tooltip v-if="columns.remark.visible" />
          <el-table-column label="操作" :width="colWidth('操作', 160)" align="center" fixed="right" class-name="col-action">
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="primary" icon="Download" @click="openIssue(scope.row)" v-if="scope.row.requireStatus !== '2'" v-hasPermi="['aps:material:issue']">领料回写</el-button>
                <el-button link type="danger" icon="Delete" @click="handleDelete(scope.row)" v-if="scope.row.sourceType === '2'" v-hasPermi="['aps:material:remove']">删除</el-button>
              </div>
            </template>
          </el-table-column>
        </el-table>
      </div>

      <pagination v-show="total > 0" :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
    </div>

    <!-- 手工补充对话框 -->
    <el-dialog v-model="open" width="720px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg></div>
          <span class="rd-detail-header-title">手工补充物料需求</span>
        </div>
      </template>
      <el-form ref="materialRef" :model="form" :rules="rules" label-width="100px">
        <el-row :gutter="20">
          <el-col :span="12"><el-form-item label="工单号" prop="woNo"><el-input v-model="form.woNo" placeholder="关联工单号" /></el-form-item></el-col>
          <el-col :span="12"><el-form-item label="物料编码" prop="materialCode"><el-input v-model="form.materialCode" placeholder="物料编码" /></el-form-item></el-col>
        </el-row>
        <el-row :gutter="20">
          <el-col :span="12"><el-form-item label="物料名称" prop="materialName"><el-input v-model="form.materialName" /></el-form-item></el-col>
          <el-col :span="12"><el-form-item label="需求数量" prop="requireQty"><el-input-number v-model="form.requireQty" :min="0.01" :precision="2" style="width: 100%" /></el-form-item></el-col>
        </el-row>
        <el-form-item label="备注" prop="remark"><el-input v-model="form.remark" type="textarea" placeholder="补充原因" /></el-form-item>
      </el-form>
      <template #footer>
        <el-button type="primary" @click="submitForm">确 定</el-button>
        <el-button @click="open = false">取 消</el-button>
      </template>
    </el-dialog>

    <!-- 领料回写对话框 -->
    <el-dialog v-model="issueOpen" width="520px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <span class="rd-detail-header-title">领料回写</span>
        </div>
      </template>
      <el-form label-width="110px">
        <el-alert type="info" :closable="false" show-icon style="margin-bottom: 16px"
          :title="`物料 ${issueForm.materialCode || ''}｜需求 ${issueForm.requireQty ?? ''}，已领 ${issueForm.issuedQty ?? 0}`" />
        <el-form-item label="本次领料数量">
          <el-input-number v-model="issueForm.qty" :min="0.01" :precision="2" style="width: 100%" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button type="primary" @click="submitIssue">确认回写</el-button>
        <el-button @click="issueOpen = false">取 消</el-button>
      </template>
    </el-dialog>

    <!-- ===== 业务操作说明对话框 ===== -->
    <el-dialog v-model="showStatusHelp" title="工单物料需求业务操作说明" width="820px" append-to-body>
      <div class="status-help-content">
        <h4>一、业务释义</h4>
        <div class="highlight-card highlight-primary">
          <div class="highlight-card-body">
            <strong>工单物料需求</strong>在计划下发生成工单时自动展开（当前按产品单耗1，后续可扩展 BOM 展开），是排程→仓储→采购数据闭环的起点：仓储按需求领料回写，未领齐部分自动生成<strong>采购缺口线索</strong>。
          </div>
        </div>
        <h4>二、状态流转图</h4>
        <div class="status-flow">
          <div class="flow-item">
            <el-tag type="info">待领料</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
            <el-tag size="small" type="primary">领料回写</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
            <el-tag type="warning">部分领料</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
            <el-tag type="success">已领齐</el-tag>
          </div>
        </div>
        <div class="status-flow" style="margin-top: 8px;">
          <div class="flow-item">
            <el-tag type="warning">部分领料</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
            <el-tag size="small" type="danger">回写不足</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
            <el-tag type="danger">缺口预警（推送采购线索待办）</el-tag>
          </div>
        </div>
        <h4>三、各状态说明</h4>
        <el-descriptions :column="1" border>
          <el-descriptions-item label="待领料">工单下发自动生成后的初始状态，等待仓储领料出库</el-descriptions-item>
          <el-descriptions-item label="部分领料">已领数量不足需求，可继续领料回写</el-descriptions-item>
          <el-descriptions-item label="已领齐">累计已领数量达到需求数量，闭环完成</el-descriptions-item>
          <el-descriptions-item label="缺口预警">回写数量不足以覆盖需求时置此状态，系统推送采购缺口线索待办</el-descriptions-item>
        </el-descriptions>
        <h4>四、操作指南</h4>
        <div class="highlight-card highlight-warning">
          <div class="highlight-card-body">
            <p>• <strong>领料回写：</strong>点「领料回写」录入本次出库数量，系统累计并刷新状态<span style="color: #f56c6c;">*必填</span></p>
            <p>• <strong>手工补充：</strong>工单外临时物料需求可手工录入并关联工单号</p>
            <p>• <strong>删除限制：</strong>工单自动展开的需求不允许删除；手工补充的可删除</p>
          </div>
        </div>
        <h4>七、业务操作流程</h4>
        <el-timeline>
          <el-timeline-item type="primary" :hollow="true"><strong>需求生成：</strong>生产计划下发 → 工单自动展开物料需求 → 仓储收到领料待办</el-timeline-item>
          <el-timeline-item type="warning" :hollow="true"><strong>领料回写：</strong>仓储按实际出库逐次回写数量</el-timeline-item>
          <el-timeline-item type="success" :hollow="true"><strong>闭环：</strong>领齐自动闭环；缺口自动预警并推送采购线索</el-timeline-item>
        </el-timeline>
      </div>
      <template #footer><el-button type="primary" @click="showStatusHelp = false">我知道了</el-button></template>
    </el-dialog>
  </div>
</template>

<script setup name="ApsMaterial">
import { listMaterial, addMaterial, delMaterial, issueMaterial } from '@/api/aps/material'
import { fetchAllPages, downloadXlsx } from '@/utils/csvExport'
import { useColumnResize } from '@/composables/useColumnResize'
import { Search, Delete, Download, QuestionFilled, ArrowRight } from '@element-plus/icons-vue'

const { proxy } = getCurrentInstance()
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('aps_material_index')
const { aps_material_status } = proxy.useDict('aps_material_status')

const materialList = ref([])
const open = ref(false)
const loading = ref(true)
const showSearch = ref(true)
const showStatusHelp = ref(false)
const ids = ref([])
const multiple = ref(true)
const total = ref(0)
const issueOpen = ref(false)
const issueForm = ref({})

const defaultColumns = {
  woNo: { label: '工单号', visible: true },
  materialCode: { label: '物料编码', visible: true },
  materialName: { label: '物料名称', visible: true },
  specModel: { label: '规格型号', visible: true },
  requireQty: { label: '需求数量', visible: true },
  issuedQty: { label: '已领数量', visible: true },
  progress: { label: '进度', visible: true },
  requireStatus: { label: '状态', visible: true },
  sourceType: { label: '来源', visible: true },
  remark: { label: '备注', visible: true }
}
function loadColumnVisibility() {
  try {
    const saved = localStorage.getItem('aps_material_columns')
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
  queryParams: { pageNum: 1, pageSize: 10, woNo: undefined, materialCode: undefined, requireStatus: undefined, params: {} },
  rules: {
    materialCode: [{ required: true, message: '请输入物料编码', trigger: 'blur' }],
    requireQty: [{ required: true, message: '请输入需求数量', trigger: 'blur' }]
  }
})
const { queryParams, form, rules } = toRefs(data)

function getList() {
  loading.value = true
  listMaterial(queryParams.value).then(response => {
    materialList.value = response.rows
    total.value = response.total
    loading.value = false
    applySavedWidths()
  })
}

function statusLabel(status) { const item = aps_material_status.value.find(d => d.value == status); return item ? item.label : '-' }
function statusBadgeClass(status) { const item = aps_material_status.value.find(d => d.value == status); const map = { 'info': 'gray', 'success': 'green', 'danger': 'red', 'warning': 'amber', 'primary': 'blue' }; return map[item ? item.listClass : ''] || 'gray' }

function issueRate(row) {
  const req = Number(row.requireQty || 0)
  if (req <= 0) return 0
  return Math.min(100, Math.round(Number(row.issuedQty || 0) / req * 100))
}

function handleQuery() { queryParams.value.pageNum = 1; getList() }

function handleSelectionChange(selection) {
  ids.value = selection.map(item => item.materialReqId)
  multiple.value = !selection.length
}

function handleAdd() {
  form.value = { woNo: undefined, materialCode: undefined, materialName: undefined, requireQty: undefined, remark: undefined }
  proxy.resetForm('materialRef')
  open.value = true
}

function openIssue(row) {
  issueForm.value = { ...row, qty: undefined }
  issueOpen.value = true
}

function submitIssue() {
  issueMaterial(issueForm.value.materialReqId, issueForm.value.qty).then(() => {
    proxy.$modal.msgSuccess('领料回写成功')
    issueOpen.value = false
    getList()
  })
}

function submitForm() {
  proxy.$refs['materialRef'].validate(valid => {
    if (valid) {
      addMaterial(form.value).then(() => {
        proxy.$modal.msgSuccess('补充成功')
        open.value = false
        getList()
      })
    }
  })
}

function handleDelete(row) {
  const materialReqIds = row.materialReqId || ids.value
  proxy.$modal.confirm('是否确认删除选中的物料需求？仅手工补充的需求可删除。').then(() => {
    return delMaterial(materialReqIds)
  }).then(() => { getList(); proxy.$modal.msgSuccess('删除成功') }).catch(() => {})
}

async function handleExport() {
  let rows = await fetchAllPages(listMaterial, queryParams.value)
  if (ids.value && ids.value.length) { rows = rows.filter(i => ids.value.includes(i.materialReqId)) }
  if (!rows.length) { proxy.$modal.msgWarning('当前筛选下无数据可导出'); return }
  const headers = ['工单号', '物料编码', '物料名称', '规格型号', '需求数量', '已领数量', '状态', '来源', '备注']
  downloadXlsx(`aps_material_${new Date().getTime()}`, headers, rows.map(i => [
    i.woNo || '', i.materialCode || '', i.materialName || '', i.specModel || '', i.requireQty, i.issuedQty, statusLabel(i.requireStatus), i.sourceType === '2' ? '手工补充' : '工单展开', i.remark || ''
  ]))
}

getList()
</script>

<style src="@/composables/mms-list-styles.scss" lang="scss" scoped></style>
<style scoped>
@import '../aps-page.css';
</style>
