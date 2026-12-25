<template>
  <div class="app-container goods-view-page">
    <el-row :gutter="12">
      <!-- 左侧：商品分类树（可折叠） -->
      <el-col :span="treeCollapsed ? 1 : 5">
        <el-card shadow="never" class="tree-card" :class="{ 'is-collapsed': treeCollapsed }">
          <template #header>
            <div class="tree-header" :class="{ 'is-collapsed': treeCollapsed }">
              <template v-if="!treeCollapsed">
                <div class="tree-title"><span class="glyph"></span>商品分类</div>
                <div class="tree-header-actions">
                  <el-tooltip content="展开/折叠" placement="top">
                    <el-button link type="primary" icon="Sort" @click="toggleTreeExpand" />
                  </el-tooltip>
                  <el-button link type="primary" @click="handleRefreshTree">刷新</el-button>
                  <el-tooltip content="新增顶级分类" placement="top">
                    <el-button link type="primary" icon="Plus" @click="handleAddCategory(null)" v-hasPermi="['wms:goodsCategory:add']" />
                  </el-tooltip>
                  <el-tooltip content="收起商品分类" placement="top">
                    <el-button link type="primary" icon="Fold" @click="toggleTree" />
                  </el-tooltip>
                </div>
              </template>
              <el-tooltip v-else content="展开商品分类" placement="right">
                <el-button link type="primary" icon="Expand" @click="toggleTree" />
              </el-tooltip>
            </div>
          </template>
          <div v-show="!treeCollapsed">
            <el-input v-model="categoryFilterText" placeholder="搜索分类" clearable style="margin-bottom:8px">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
            <el-tree
              ref="treeRef"
              class="goods-tree"
              :data="categoryTree"
              :props="{ label: 'categoryName', children: 'children' }"
              :filter-node-method="filterNode"
              node-key="categoryId"
              highlight-current
              :expand-on-click-node="false"
              default-expand-all
              @node-click="handleNodeClick">
              <template #default="{ data }">
                <span class="tree-node">
                  <span class="tree-icon" :class="data.parentId === 0 ? 'lv1' : 'lv2'">
                    <el-icon><FolderOpened v-if="data.children && data.children.length" /><Folder v-else /></el-icon>
                  </span>
                  <span class="tree-node-name" :class="{ 'is-disabled': data.status === '1' }">{{ data.categoryName }}</span>
                  <span class="tree-ops">
                    <el-button link type="primary" icon="Plus" title="新增子分类" @click.stop="handleAddCategory(data)" v-hasPermi="['wms:goodsCategory:add']" />
                    <el-button link type="primary" icon="Edit" title="修改分类" @click.stop="handleUpdateCategory(data)" v-hasPermi="['wms:goodsCategory:edit']" />
                    <el-button link type="danger" icon="Delete" title="删除分类" @click.stop="handleDeleteCategory(data)" v-hasPermi="['wms:goodsCategory:remove']" />
                  </span>
                </span>
              </template>
            </el-tree>
          </div>
          <div v-show="treeCollapsed" class="collapsed-tree-label" @click="toggleTree">商品分类</div>
        </el-card>
      </el-col>

      <!-- 右侧：商品明细 -->
      <el-col :span="treeCollapsed ? 23 : 19">
        <el-card shadow="never">
          <template #header>
            <div class="tree-header">
              <span>商品明细{{ currentCategoryName ? '（' + currentCategoryName + '）' : '（全部）' }}</span>
              <div class="header-actions">
                <span class="total-tag">共 {{ total }} 条</span>
                <el-button type="primary" plain icon="PriceTag" size="small" :disabled="!selectedIds.length" @click="openAssignDialog()" v-hasPermi="['wms:material:edit']">
                  批量设置分类{{ selectedIds.length ? '（' + selectedIds.length + '）' : '' }}
                </el-button>
                <el-button type="success" plain icon="Download" size="small" @click="handleExport" v-hasPermi="['wms:material:export']">导出</el-button>
              </div>
            </div>
          </template>

          <div class="filter-bar">
            <el-input v-model="queryParams.materialCode" placeholder="商品编码" clearable style="width:160px" @keyup.enter="handleQuery" />
            <el-input v-model="queryParams.materialName" placeholder="商品名称" clearable style="width:180px" @keyup.enter="handleQuery" />
            <el-input v-model="queryParams.barcode" placeholder="基本条码" clearable style="width:160px" @keyup.enter="handleQuery" />
            <el-select v-model="queryParams.status" placeholder="状态" clearable style="width:110px" @change="handleQuery">
              <el-option label="正常" value="0" />
              <el-option label="停用" value="1" />
            </el-select>
            <el-button type="primary" icon="Search" @click="handleQuery">搜索</el-button>
            <el-button icon="Refresh" @click="resetQuery">重置</el-button>
          </div>

          <el-table v-loading="loading" :data="goodsList" border stripe class="goods-table" ref="tableRef" @header-dragend="onHeaderDragEnd" @selection-change="handleSelectionChange">
            <el-table-column type="selection" width="46" align="center" />
            <el-table-column type="index" label="序号" width="60" align="center" />
            <el-table-column prop="materialCode" label="商品编码" :min-width="colWidth('materialCode', 140)" resizable>
              <template #default="scope"><span class="mono">{{ scope.row.materialCode }}</span></template>
            </el-table-column>
            <el-table-column prop="materialName" label="商品名称" :min-width="colWidth('materialName', 200)" show-overflow-tooltip resizable />
            <el-table-column prop="specModel" label="规格" :min-width="colWidth('specModel', 110)" show-overflow-tooltip resizable />
            <el-table-column prop="unit" label="单位" :width="colWidth('unit', 70)" align="center" resizable>
              <template #default="scope">{{ unitLabel(scope.row.unit) }}</template>
            </el-table-column>
            <el-table-column prop="auxUnit" label="辅助单位" :min-width="colWidth('auxUnit', 130)" align="center" show-overflow-tooltip resizable>
              <template #default="scope">{{ scope.row.auxUnit ? (scope.row.auxUnit + (scope.row.auxRate ? `（×${scope.row.auxRate}）` : '')) : '-' }}</template>
            </el-table-column>
            <el-table-column prop="barcode" label="基本条码" :min-width="colWidth('barcode', 140)" align="center" show-overflow-tooltip resizable>
              <template #default="scope"><span class="mono">{{ scope.row.barcode || '-' }}</span></template>
            </el-table-column>
            <el-table-column prop="goodsCategoryName" label="商品分类" :width="colWidth('goodsCategoryName', 120)" align="center" show-overflow-tooltip resizable>
              <template #default="scope">{{ scope.row.goodsCategoryName || '-' }}</template>
            </el-table-column>
            <el-table-column prop="costPrice" label="最新进价" :width="colWidth('costPrice', 100)" align="right" resizable>
              <template #default="scope">{{ fmtPrice(scope.row.costPrice) }}</template>
            </el-table-column>
            <el-table-column prop="salePrice" label="默认售价" :width="colWidth('salePrice', 100)" align="right" resizable>
              <template #default="scope">{{ fmtPrice(scope.row.salePrice) }}</template>
            </el-table-column>
            <el-table-column prop="status" label="状态" :width="colWidth('status', 80)" align="center" resizable>
              <template #default="scope">
                <el-tag :type="scope.row.status === '0' ? 'success' : 'info'" size="small">{{ scope.row.status === '0' ? '正常' : '停用' }}</el-tag>
              </template>
            </el-table-column>
            <el-table-column prop="isBatchManage" label="批次管理" :width="colWidth('isBatchManage', 90)" align="center" resizable>
              <template #default="scope">{{ scope.row.isBatchManage === '1' ? '是' : '否' }}</template>
            </el-table-column>
            <el-table-column prop="createTime" label="创建时间" :min-width="colWidth('createTime', 170)" align="center" resizable />
            <el-table-column label="操作" :width="colWidth('操作', 110)" align="center" fixed="right" resizable>
              <template #default="scope">
                <el-button link type="primary" icon="PriceTag" @click="openAssignDialog(scope.row)" v-hasPermi="['wms:material:edit']">设置分类</el-button>
              </template>
            </el-table-column>
          </el-table>

          <pagination v-show="total > 0" :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
        </el-card>
      </el-col>
    </el-row>

    <!-- 设置商品分类（仅分类可改，其余商品信息只读） -->
    <el-dialog v-model="assignOpen" title="设置商品分类" width="520px" append-to-body>
      <el-form label-width="90px">
        <el-form-item label="商品">
          <span class="assign-target">{{ assignTargetLabel }}</span>
        </el-form-item>
        <el-form-item label="商品分类">
          <el-tree-select
            v-model="assignCategoryId"
            :data="assignOptions"
            :props="{ value: 'categoryId', label: 'categoryName', children: 'children' }"
            value-key="categoryId"
            node-key="categoryId"
            check-strictly
            clearable
            filterable
            :render-after-expand="false"
            placeholder="不选择则清空分类"
            style="width: 100%" />
        </el-form-item>
        <el-alert type="info" :closable="false" show-icon title="只修改商品所属分类；商品编码、名称、规格、单位、价格、状态等其他信息均保持不变。" />
      </el-form>
      <template #footer>
        <div class="dialog-footer">
          <el-button type="primary" :loading="assignSaving" @click="submitAssign">确 定</el-button>
          <el-button @click="assignOpen = false">取 消</el-button>
        </div>
      </template>
    </el-dialog>

    <!-- 新增/修改商品分类 -->
    <el-dialog v-model="categoryOpen" :title="categoryTitle" width="500px" append-to-body>
      <el-form ref="categoryFormRef" :model="categoryForm" :rules="categoryRules" label-width="90px">
        <el-form-item label="上级分类" prop="parentId">
          <el-tree-select
            v-model="categoryForm.parentId"
            :data="categoryOptions"
            :props="{ value: 'categoryId', label: 'categoryName', children: 'children' }"
            value-key="categoryId"
            node-key="categoryId"
            check-strictly
            :render-after-expand="false"
            style="width: 100%"
            placeholder="不选则为顶级分类" />
        </el-form-item>
        <el-form-item label="分类名称" prop="categoryName">
          <el-input v-model="categoryForm.categoryName" placeholder="请输入分类名称" />
        </el-form-item>
        <el-form-item label="显示排序" prop="orderNum">
          <el-input-number v-model="categoryForm.orderNum" :min="0" controls-position="right" />
        </el-form-item>
        <el-form-item label="状态" prop="status">
          <el-radio-group v-model="categoryForm.status">
            <el-radio value="0">正常</el-radio>
            <el-radio value="1">停用</el-radio>
          </el-radio-group>
        </el-form-item>
      </el-form>
      <template #footer>
        <div class="dialog-footer">
          <el-button type="primary" @click="submitCategoryForm">确 定</el-button>
          <el-button @click="categoryOpen = false">取 消</el-button>
        </div>
      </template>
    </el-dialog>
  </div>
</template>

<script setup name="WmsGoodsView">
import { listMaterial, updateMaterialCategory } from '@/api/wms/material'
import { goodsCategoryTree, addGoodsCategory, updateGoodsCategory, delGoodsCategory } from '@/api/wms/goodsCategory'
import { dictValueByLabel } from '@/utils/dict'
import { Search, Refresh, Download, Folder, FolderOpened } from '@element-plus/icons-vue'
import { useColumnResize } from '@/composables/useColumnResize'
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('wms_goodsView_index')


const { proxy } = getCurrentInstance()
const { wms_unit, wms_material_type } = proxy.useDict('wms_unit', 'wms_material_type')
function unitLabel(unit) {
  if (unit == null || unit === '') return '-'
  const item = wms_unit.value.find(d => d.value == unit) || wms_unit.value.find(d => d.label == unit)
  if (item) return item.label
  return String(unit).trim() === '' ? '-' : unit
}

const treeCollapsed = ref(false)
function toggleTree() { treeCollapsed.value = !treeCollapsed.value }

const categoryTree = ref([])
const currentCategoryId = ref(undefined)
const currentCategoryName = ref('')
const categoryFilterText = ref('')
const treeRef = ref(null)

const goodsList = ref([])
const loading = ref(false)
const total = ref(0)

const queryParams = ref({
  pageNum: 1,
  pageSize: 20,
  materialCode: undefined,
  materialName: undefined,
  barcode: undefined,
  materialType: undefined, // 成品过滤值由字典标签解析后赋值
  goodsCategoryId: undefined,
  status: undefined
})

/** 成品类型值（按字典标签解析，禁止硬编码） */
const finishedTypeValue = computed(() => dictValueByLabel(wms_material_type, '成品'))

/** 只读视图：仅展示正常与停用的成品，含停用分类下的商品 */
function loadTree() {
  goodsCategoryTree({}).then(res => {
    categoryTree.value = res.data || []
  })
}

function filterNode(value, data) {
  if (!value) return true
  return data.categoryName && data.categoryName.indexOf(value) !== -1
}

watch(categoryFilterText, val => {
  treeRef.value && treeRef.value.filter(val)
})

function handleNodeClick(node) {
  // 再次点击已选节点 = 取消过滤，查看全部
  if (currentCategoryId.value === node.categoryId) {
    currentCategoryId.value = undefined
    currentCategoryName.value = ''
    queryParams.value.goodsCategoryId = undefined
  } else {
    currentCategoryId.value = node.categoryId
    currentCategoryName.value = node.categoryName
    queryParams.value.goodsCategoryId = node.categoryId
  }
  handleQuery()
}

function getList() {
  loading.value = true
  // 只在字典解析出成品类型时过滤，避免误查成其他类型
  const params = { ...queryParams.value }
  if (!params.materialType && finishedTypeValue.value) {
    params.materialType = finishedTypeValue.value
  }
  listMaterial(params).then(res => {
    goodsList.value = res.rows
    total.value = res.total
    loading.value = false
    applySavedWidths()
  }).catch(() => { loading.value = false })
}

// ==================== 商品分类维护 ====================

/** 表格勾选（批量设置分类用） */
const selectedIds = ref([])
function handleSelectionChange(rows) {
  selectedIds.value = (rows || []).map(r => r.materialId)
}

/** 设置分类弹窗：单条或批量，只提交商品ID与分类ID */
const assignOpen = ref(false)
const assignSaving = ref(false)
const assignRows = ref([])
const assignCategoryId = ref(null)
const assignOptions = ref([])
const assignTargetLabel = computed(() => {
  const rows = assignRows.value
  if (!rows.length) return '-'
  if (rows.length === 1) return `${rows[0].materialCode} ${rows[0].materialName}`
  return `已勾选 ${rows.length} 个商品：` + rows.slice(0, 5).map(r => r.materialName).join('、') + (rows.length > 5 ? ' 等' : '')
})

/** 可选分类：仅启用分类（与物料新增/修改表单口径一致） */
function loadAssignOptions() {
  goodsCategoryTree({ status: '0' }).then(res => {
    assignOptions.value = res.data || []
  }).catch(() => { assignOptions.value = [] })
}

function openAssignDialog(row) {
  const rows = row ? [row] : goodsList.value.filter(r => selectedIds.value.includes(r.materialId))
  if (!rows.length) {
    proxy.$modal.msgWarning('请先勾选要设置分类的商品')
    return
  }
  assignRows.value = rows
  // 单条时带出当前分类，批量时留空由用户选择
  assignCategoryId.value = rows.length === 1 ? (rows[0].goodsCategoryId ?? null) : null
  loadAssignOptions()
  assignOpen.value = true
}

function submitAssign() {
  const ids = assignRows.value.map(r => r.materialId)
  const goodsCategoryId = assignCategoryId.value ?? null
  const doSave = () => {
    assignSaving.value = true
    updateMaterialCategory({ materialIds: ids, goodsCategoryId: goodsCategoryId }).then(res => {
      assignSaving.value = false
      assignOpen.value = false
      proxy.$modal.msgSuccess(res.msg || '设置成功')
      selectedIds.value = []
      getList()
      loadTree()
    }).catch(() => { assignSaving.value = false })
  }
  if (goodsCategoryId == null) {
    proxy.$modal.confirm(`未选择分类，确认清空这 ${ids.length} 个商品的分类？`).then(doSave).catch(() => {})
    return
  }
  doSave()
}

/** 分类新增/修改弹窗 */
const categoryOpen = ref(false)
const categoryTitle = ref('')
const categoryFormRef = ref(null)
const categoryOptions = ref([])
const categoryForm = ref({})
const categoryRules = {
  categoryName: [{ required: true, message: '分类名称不能为空', trigger: 'blur' }]
}

/** 分类选择树（修改时排除自身，避免层级成环） */
function loadCategoryOptions(excludeId) {
  goodsCategoryTree({}).then(res => {
    const list = res.data || []
    categoryOptions.value = excludeId ? list.filter(n => n.categoryId !== excludeId) : list
  }).catch(() => { categoryOptions.value = [] })
}

function handleAddCategory(parent) {
  categoryForm.value = {
    categoryId: undefined,
    parentId: parent && parent.categoryId ? parent.categoryId : 0,
    categoryName: undefined,
    orderNum: 0,
    status: '0'
  }
  loadCategoryOptions()
  categoryTitle.value = parent && parent.categoryId ? `新增「${parent.categoryName}」子分类` : '新增商品分类'
  categoryOpen.value = true
}

function handleUpdateCategory(row) {
  categoryForm.value = {
    categoryId: row.categoryId,
    parentId: row.parentId ?? 0,
    categoryName: row.categoryName,
    orderNum: row.orderNum ?? 0,
    status: row.status || '0'
  }
  loadCategoryOptions(row.categoryId)
  categoryTitle.value = '修改商品分类'
  categoryOpen.value = true
}

function submitCategoryForm() {
  categoryFormRef.value.validate(valid => {
    if (!valid) return
    const payload = { ...categoryForm.value, parentId: categoryForm.value.parentId || 0 }
    const isEdit = payload.categoryId != null
    const req = isEdit ? updateGoodsCategory(payload) : addGoodsCategory(payload)
    req.then(() => {
      proxy.$modal.msgSuccess(isEdit ? '修改成功' : '新增成功')
      categoryOpen.value = false
      loadTree()
      getList()
    })
  })
}

function handleDeleteCategory(row) {
  proxy.$modal.confirm('是否确认删除分类「' + row.categoryName + '」？分类下存在商品或子分类时不允许删除。').then(() => {
    return delGoodsCategory(row.categoryId)
  }).then(() => {
    proxy.$modal.msgSuccess('删除成功')
    loadTree()
    getList()
  }).catch(() => {})
}

function handleQuery() {
  queryParams.value.pageNum = 1
  getList()
}

function resetQuery() {
  queryParams.value.materialCode = undefined
  queryParams.value.materialName = undefined
  queryParams.value.barcode = undefined
  queryParams.value.status = undefined
  handleQuery()
}

function handleRefreshTree() {
  loadTree()
}

/** 全部展开/折叠分类树（参考仓库管理页） */
function toggleTreeExpand() {
  const nodes = treeRef.value?.store?.nodesMap || {}
  const first = Object.values(nodes)[0]
  const expand = first ? !first.expanded : false
  Object.values(nodes).forEach(n => { n.expanded = expand })
}

/** 导出商品（按当前筛选条件，含分类树/成品类型/条码/状态），不分页 */
function handleExport() {
  const { pageNum, pageSize, ...filters } = queryParams.value
  const categorySuffix = currentCategoryName.value ? '_' + currentCategoryName.value : ''
  proxy.download('wms/material/export', filters, `goods${categorySuffix}_${new Date().getTime()}.xlsx`)
}

function fmtPrice(v) {
  return v != null ? '¥ ' + v : '-'
}

loadTree()
// 首屏：等「成品」字典值就绪后再查询，避免字典未加载完先查出全部物料（263 条）再跳变
let listInited = false
function initList() {
  if (listInited) return
  listInited = true
  getList()
}
watch(finishedTypeValue, val => { if (val) initList() }, { immediate: true })
// 字典异常时兜底，保持页面可用（此时不过滤物料类型，与旧行为一致）
setTimeout(initList, 2000)
</script>

<style scoped>
.tree-card { height: 100%; }
.tree-header { display: flex; justify-content: space-between; align-items: center; }
.tree-title { display: flex; align-items: center; gap: 8px; font-size: 14px; font-weight: 600; color: #1f4e79; }
.tree-title .glyph { width: 4px; height: 14px; background: #d97706; border-radius: 2px; }
.tree-header-actions { display: flex; align-items: center; gap: 4px; }
.tree-header.is-collapsed { justify-content: center; }
.tree-card.is-collapsed :deep(.el-card__body) { padding: 8px 2px; }
.collapsed-tree-label { writing-mode: vertical-rl; text-align: center; margin: 0 auto; font-size: 13px; font-weight: bold; color: #1f4e79; letter-spacing: 4px; cursor: pointer; padding: 12px 0; }
.collapsed-tree-label:hover { color: #409eff; }
.total-tag { font-size: 12px; color: #5a6b7d; font-weight: normal; }
.header-actions { display: flex; align-items: center; gap: 10px; }
.filter-bar { display: flex; gap: 8px; margin-bottom: 12px; flex-wrap: wrap; }
.mono { font-family: Consolas, monospace; }

/* 分类树：徽标图标 + 名称（参考仓库管理页） */
.goods-tree :deep(.el-tree-node__content) { height: 34px; margin: 2px 0; border-radius: 6px; transition: background-color .15s ease; }
.goods-tree :deep(.el-tree-node__content:hover) { background-color: #f0f7ff; }
.goods-tree :deep(.el-tree-node.is-current > .el-tree-node__content) { background-color: #e6f1ff; }
.goods-tree :deep(.el-tree-node__expand-icon) { color: #a0aec0; font-size: 13px; }
.goods-tree :deep(.el-tree-node__expand-icon.is-leaf) { color: transparent; }
.tree-node { display: inline-flex; align-items: center; gap: 7px; flex: 1; min-width: 0; overflow: hidden; }
.tree-icon { display: inline-flex; align-items: center; justify-content: center; width: 22px; height: 22px; border-radius: 6px; flex-shrink: 0; font-size: 13px; }
.tree-icon.lv1 { background: #fff7ed; color: #ea580c; border: 1px solid #fed7aa; }
.tree-icon.lv2 { background: #eff6ff; color: #2563eb; border: 1px solid #bfdbfe; }
.tree-node-name { flex: 1; min-width: 0; font-size: 13px; color: #303133; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
.tree-node-name.is-disabled { color: #c0392b; }
.tree-ops { display: none; flex: none; align-items: center; }
.tree-node:hover .tree-ops { display: inline-flex; }
.tree-ops :deep(.el-button) { margin-left: 0; padding: 0 2px; font-size: 12px; }
.assign-target { font-size: 13px; color: #303133; line-height: 1.6; }
</style>
