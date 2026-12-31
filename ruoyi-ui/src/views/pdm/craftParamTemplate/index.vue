<template>
  <div class="app-container pdm-craft-page">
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
            <el-input v-model="queryParams.templateName" placeholder="模板名称" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field"><div class="control">
            <el-select v-model="queryParams.productLine" placeholder="产品线" clearable style="width: 100%">
              <el-option v-for="line in productLines" :key="line" :label="line" :value="line" />
            </el-select>
          </div>
        </div>
        <div class="field"><div class="control is-select">
            <el-select v-model="queryParams.paramKey" placeholder="参数名称" clearable filterable allow-create @change="handleQuery">
              <template #prefix><el-icon><Filter /></el-icon></template>
              <el-option v-for="k in paramKeyOptions" :key="k" :label="k" :value="k" />
            </el-select>
          </div>
        </div>
        <div class="field"><div class="control">
            <el-input v-model="queryParams.processName" placeholder="工序名称" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field" v-show="showAdvanced"><div class="control">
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
      <div class="toolbar">
        <div class="left">
          <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['pdm:ptpl:add']">新增</el-button>
          <button type="button" class="btn-soft is-danger-outline" :disabled="multiple" @click="handleDelete" v-hasPermi="['pdm:ptpl:remove']">
            <el-icon><Delete /></el-icon> 删除
          </button>
          <div class="toolbar-divider"></div>
          <button type="button" class="btn-soft is-outline" @click="handleExport" v-hasPermi="['pdm:ptpl:export']">
            <el-icon><Download /></el-icon> 导出
          </button>
        </div>
        <div class="right">
          <button type="button" class="tip-pill" @click="showStatusHelp = true"><el-icon><QuestionFilled /></el-icon><span>业务操作说明</span></button>
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="pdm_ptpl_columns" />
        </div>
      </div>

      <div class="table-wrap">
        <el-table ref="tableRef" v-loading="loading" :data="templateList" border @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd" class="app-table">
          <el-table-column type="selection" width="55" align="center" />
          <el-table-column type="index" label="序号" key="序号" :width="colWidth('序号', 85)" resizable align="center" />
          <el-table-column label="模板编号" prop="templateNo" key="templateNo" :width="colWidth('templateNo', 160)" resizable v-if="columns.templateNo.visible">
            <template #default="scope"><span class="col-mono">{{ scope.row.templateNo }}</span></template>
          </el-table-column>
          <el-table-column label="模板名称" prop="templateName" key="templateName" :min-width="colWidth('templateName', 180)" resizable show-overflow-tooltip v-if="columns.templateName.visible" />
          <el-table-column label="产品线" prop="productLine" key="productLine" :width="colWidth('productLine', 100)" resizable align="center" v-if="columns.productLine.visible">
            <template #default="scope"><span class="badge blue">{{ scope.row.productLine || '-' }}</span></template>
          </el-table-column>
          <el-table-column label="工序名称" prop="processName" key="processName" :width="colWidth('processName', 110)" resizable align="center" v-if="columns.processName.visible" />
          <el-table-column label="参数名称" prop="paramKey" key="paramKey" :width="colWidth('paramKey', 120)" resizable v-if="columns.paramKey.visible" />
          <el-table-column label="默认值" prop="paramValue" key="paramValue" :width="colWidth('paramValue', 100)" resizable align="center" v-if="columns.paramValue.visible" />
          <el-table-column label="单位" prop="unit" key="unit" :width="colWidth('unit', 70)" resizable align="center" v-if="columns.unit.visible" />
          <el-table-column label="允差" prop="tolerance" key="tolerance" :width="colWidth('tolerance', 90)" resizable align="center" v-if="columns.tolerance.visible" />
          <el-table-column label="必填" prop="isRequired" key="isRequired" :width="colWidth('isRequired', 70)" resizable align="center" v-if="columns.isRequired.visible">
            <template #default="scope"><span class="badge" :class="scope.row.isRequired === '1' ? 'amber' : 'gray'">{{ scope.row.isRequired === '1' ? '是' : '否' }}</span></template>
          </el-table-column>
          <el-table-column label="操作" :width="colWidth('操作', 170)" align="center" fixed="right" class-name="col-action">
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="primary" icon="View" @click="handleView(scope.row)">详情</el-button>
                <el-button link type="primary" icon="Edit" @click="handleUpdate(scope.row)" v-hasPermi="['pdm:ptpl:edit']">修改</el-button>
                <el-button link type="danger" icon="Delete" @click="handleDelete(scope.row)" v-hasPermi="['pdm:ptpl:remove']">删除</el-button>
              </div>
            </template>
          </el-table-column>
        </el-table>
      </div>

      <pagination v-show="total > 0" :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
    </div>

    <!-- 添加/修改对话框 -->
    <el-dialog v-model="open" width="720px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="7" height="7"/><rect x="14" y="3" width="7" height="7"/><rect x="14" y="14" width="7" height="7"/><rect x="3" y="14" width="7" height="7"/></svg></div>
          <span class="rd-detail-header-title">{{ title }}</span>
        </div>
      </template>
      <el-form ref="templateRef" :model="form" :rules="rules" label-width="100px">
        <div class="rd-page">
          <section class="rd-card">
            <div class="rd-card-header">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg></span>基本信息</div>
            </div>
            <div class="rd-card-body">
              <el-row :gutter="20">
                <el-col :span="12"><el-form-item label="模板名称" prop="templateName"><el-input v-model="form.templateName" placeholder="如 姜粉线烘干参数模板" /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="产品线" prop="productLine"><el-select v-model="form.productLine" placeholder="请选择" style="width: 100%"><el-option v-for="line in productLines" :key="line" :label="line" :value="line" /></el-select></el-form-item></el-col>
              </el-row>
              <el-row :gutter="20">
                <el-col :span="12"><el-form-item label="工序名称" prop="processName"><el-input v-model="form.processName" placeholder="如 烘干" /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="参数名称" prop="paramKey"><el-input v-model="form.paramKey" placeholder="如 温度" /></el-form-item></el-col>
              </el-row>
              <el-form-item label="备注" prop="remark"><el-input v-model="form.remark" type="textarea" placeholder="请输入内容" /></el-form-item>
            </div>
          </section>
          <section class="rd-card">
            <div class="rd-card-header">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="12" y1="6" x2="12" y2="12"/><line x1="12" y1="16" x2="12.01" y2="16"/></svg></span>参数定义</div>
            </div>
            <div class="rd-card-body">
              <el-row :gutter="20">
                <el-col :span="12"><el-form-item label="默认值" prop="paramValue"><el-input v-model="form.paramValue" placeholder="如 65" /></el-form-item></el-col>
                <el-col :span="6"><el-form-item label="单位" prop="unit"><el-input v-model="form.unit" placeholder="℃" /></el-form-item></el-col>
                <el-col :span="6"><el-form-item label="允差" prop="tolerance"><el-input v-model="form.tolerance" placeholder="±2" /></el-form-item></el-col>
              </el-row>
              <el-row :gutter="20">
                <el-col :span="12"><el-form-item label="是否必填" prop="isRequired"><el-switch v-model="form.isRequired" active-value="1" inactive-value="0" /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="排序号" prop="sortNum"><el-input-number v-model="form.sortNum" :min="0" style="width: 100%" /></el-form-item></el-col>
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

    <!-- 详情对话框 -->
    <el-dialog v-model="viewOpen" width="720px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"/><circle cx="12" cy="12" r="3"/></svg></div>
          <span class="rd-detail-header-title">参数模板详情</span>
          <div class="rd-detail-header-sub" v-if="viewData.templateNo">
            <div class="rd-detail-header-divider"></div>
            <span class="rd-detail-header-no">{{ viewData.templateNo }}</span>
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
              <div class="rd-item"><span class="rd-label">模板编号</span><div class="rd-value col-mono">{{ viewData.templateNo || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">模板名称</span><div class="rd-value">{{ viewData.templateName || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">产品线</span><div class="rd-value"><span class="badge blue">{{ viewData.productLine || '-' }}</span></div></div>
              <div class="rd-item"><span class="rd-label">工序名称</span><div class="rd-value">{{ viewData.processName || '-' }}</div></div>
              <div class="rd-item rd-item--full"><span class="rd-label">备注</span><div class="rd-value">{{ viewData.remark || '-' }}</div></div>
            </div>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="12" y1="6" x2="12" y2="12"/><line x1="12" y1="16" x2="12.01" y2="16"/></svg></span>参数定义</div>
          </div>
          <div class="rd-card-body">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">参数名称</span><div class="rd-value">{{ viewData.paramKey || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">默认值</span><div class="rd-value">{{ viewData.paramValue || '-' }}{{ viewData.unit ? ' ' + viewData.unit : '' }}</div></div>
              <div class="rd-item"><span class="rd-label">允差</span><div class="rd-value">{{ viewData.tolerance || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">是否必填</span><div class="rd-value"><span class="badge" :class="viewData.isRequired === '1' ? 'amber' : 'gray'">{{ viewData.isRequired === '1' ? '是' : '否' }}</span></div></div>
              <div class="rd-item"><span class="rd-label">排序号</span><div class="rd-value">{{ viewData.sortNum ?? '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">创建时间</span><div class="rd-value">{{ viewData.createTime || '-' }}</div></div>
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

    <!-- ===== 业务操作说明对话框 ===== -->
    <el-dialog v-model="showStatusHelp" title="工艺参数模板业务操作说明" width="820px" append-to-body>
      <div class="status-help-content">
        <h4>一、业务释义</h4>
        <div class="highlight-card highlight-primary">
          <div class="highlight-card-title">什么是工艺参数模板？</div>
          <div class="highlight-card-body">
            <strong>工艺参数模板</strong>按产品线沉淀标准参数取值（温度/时间/转速/配比等），编制工艺档案加工参数时可直接套用，保证四条产品线工艺口径一致。
          </div>
        </div>
        <h4>二、使用方式</h4>
        <div class="status-flow">
          <div class="flow-item">
            <el-tag type="primary">维护模板</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
            <el-tag size="small" type="primary">编制工艺档案时套用</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
            <el-tag type="success">按产品线生成参数行</el-tag>
          </div>
        </div>
        <h4>三、表单填写指南</h4>
        <div class="highlight-card highlight-warning">
          <div class="highlight-card-body">
            <p>• <strong>模板名称/工序名称/参数名称：</strong>必填<span style="color: #f56c6c;">*必填</span></p>
            <p>• <strong>默认值/单位/允差：</strong>标准取值与波动范围（如 65 / ℃ / ±2）</p>
            <p>• <strong>是否必填：</strong>标记编制档案时该参数不可留空</p>
          </div>
        </div>
        <h4>四、业务操作流程</h4>
        <el-timeline>
          <el-timeline-item type="primary" :hollow="true"><strong>维护模板：</strong>按产品线逐工序录入标准参数</el-timeline-item>
          <el-timeline-item type="success" :hollow="true"><strong>编制引用：</strong>工艺档案维护加工参数时参照模板取值</el-timeline-item>
        </el-timeline>
      </div>
      <template #footer><el-button type="primary" @click="showStatusHelp = false">我知道了</el-button></template>
    </el-dialog>
  </div>
</template>

<script setup name="PdmCraftParamTemplate">
import { listParamTemplate, getParamTemplate, addParamTemplate, updateParamTemplate, delParamTemplate } from '@/api/pdm/craftRouting'
import { getCategoryTree } from '@/api/pdm/category'
import { fetchAllPages, downloadXlsx } from '@/utils/csvExport'
import { useColumnResize } from '@/composables/useColumnResize'
import { Search, Delete, Download, QuestionFilled, ArrowRight, ArrowDown, Filter } from '@element-plus/icons-vue'

const { proxy } = getCurrentInstance()
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('pdm_ptpl_index')

const templateList = ref([])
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
/** 产品线选项：产品分类树（与产品档案的 categoryName 同源，方案 A） */
const categoryOptions = ref([])
function loadCategoryTree() {
  getCategoryTree().then(response => {
    categoryOptions.value = response.data || []
  })
}
const productLines = computed(() => {
  const names = []
  const walk = nodes => (nodes || []).forEach(n => { names.push(n.categoryName); walk(n.children) })
  walk(categoryOptions.value)
  return names
})
const showAdvanced = ref(false)
const dateRange = ref([])
const paramKeyOptions = ref([])

const defaultColumns = {
  templateNo: { label: '模板编号', visible: true },
  templateName: { label: '模板名称', visible: true },
  productLine: { label: '产品线', visible: true },
  processName: { label: '工序名称', visible: true },
  paramKey: { label: '参数名称', visible: true },
  paramValue: { label: '默认值', visible: true },
  unit: { label: '单位', visible: true },
  tolerance: { label: '允差', visible: true },
  isRequired: { label: '必填', visible: true }
}
function loadColumnVisibility() {
  try {
    const saved = localStorage.getItem('pdm_ptpl_columns')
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
  queryParams: { pageNum: 1, pageSize: 10, templateName: undefined, productLine: undefined, processName: undefined, params: {} },
  rules: {
    templateName: [{ required: true, message: '请输入模板名称', trigger: 'blur' }],
    processName: [{ required: true, message: '请输入工序名称', trigger: 'blur' }],
    paramKey: [{ required: true, message: '请输入参数名称', trigger: 'blur' }]
  }
})
const { queryParams, form, rules } = toRefs(data)

function getList() {
  loading.value = true
  listParamTemplate(proxy.addDateRange(queryParams.value, dateRange.value)).then(response => {
    templateList.value = response.rows
    total.value = response.total
    loading.value = false
    applySavedWidths()
  })
}

function handleQuery() { queryParams.value.pageNum = 1; getList() }

loadCategoryTree()

function resetQuery() {
  queryParams.value.templateName = undefined
  queryParams.value.productLine = undefined
  queryParams.value.processName = undefined
  queryParams.value.paramKey = undefined
  queryParams.value.params = {}
  dateRange.value = []
  handleQuery()
}

const activeFilterCount = computed(() => {
  let count = 0
  if (queryParams.value.templateName) count++
  if (queryParams.value.productLine) count++
  if (queryParams.value.paramKey) count++
  if (queryParams.value.processName) count++
  if (dateRange.value && dateRange.value.length > 0) count++
  return count
})

function loadParamKeyOptions() {
  fetchAllPages(listParamTemplate, {}).then(rows => {
    paramKeyOptions.value = [...new Set(rows.map(i => i.paramKey).filter(Boolean))].sort()
  }).catch(() => {})
}

function handleSelectionChange(selection) {
  ids.value = selection.map(item => item.templateId)
  multiple.value = !selection.length
}

function reset() {
  form.value = { templateId: undefined, templateName: undefined, productLine: undefined, processName: undefined, paramKey: undefined, paramValue: undefined, unit: undefined, tolerance: undefined, isRequired: '0', sortNum: 0, remark: undefined }
  proxy.resetForm('templateRef')
}

function handleAdd() { reset(); open.value = true; title.value = '添加参数模板' }

function handleView(row) {
  getParamTemplate(row.templateId).then(response => {
    viewData.value = response.data || row
    viewOpen.value = true
  })
}

function handleUpdate(row) {
  reset()
  getParamTemplate(row.templateId).then(response => { form.value = response.data; open.value = true; title.value = '修改参数模板' })
}

function submitForm() {
  proxy.$refs['templateRef'].validate(valid => {
    if (valid) {
      if (form.value.templateId != undefined) {
        updateParamTemplate(form.value).then(() => { proxy.$modal.msgSuccess('修改成功'); open.value = false; getList() })
      } else {
        addParamTemplate(form.value).then(() => { proxy.$modal.msgSuccess('新增成功'); open.value = false; getList() })
      }
    }
  })
}

function handleDelete(row) {
  const templateIds = row.templateId || ids.value
  proxy.$modal.confirm('是否确认删除选中的参数模板？').then(() => {
    return delParamTemplate(templateIds)
  }).then(() => { getList(); proxy.$modal.msgSuccess('删除成功') }).catch(() => {})
}

async function handleExport() {
  let rows = await fetchAllPages(listParamTemplate, proxy.addDateRange(queryParams.value, dateRange.value))
  if (ids.value && ids.value.length) { rows = rows.filter(i => ids.value.includes(i.templateId)) }
  if (!rows.length) { proxy.$modal.msgWarning('当前筛选下无数据可导出'); return }
  const headers = ['模板编号', '模板名称', '产品线', '工序名称', '参数名称', '默认值', '单位', '允差', '是否必填']
  downloadXlsx(`pdm_ptpl_${new Date().getTime()}`, headers, rows.map(i => [
    i.templateNo || '', i.templateName || '', i.productLine || '', i.processName || '', i.paramKey || '', i.paramValue || '', i.unit || '', i.tolerance || '', i.isRequired === '1' ? '是' : '否'
  ]))
}

function cancel() { open.value = false; reset() }

getList()
loadParamKeyOptions()
</script>

<style src="@/composables/mms-list-styles.scss" lang="scss" scoped></style>
<style scoped>
@import '@/views/pdm/style-craft.css';
</style>
