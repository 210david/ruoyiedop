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
                  <span class="tree-node-name">{{ data.categoryName }}</span>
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

          <el-table v-loading="loading" :data="goodsList" border stripe class="goods-table" ref="tableRef" @header-dragend="onHeaderDragEnd">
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
          </el-table>

          <pagination v-show="total > 0" :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
        </el-card>
      </el-col>
    </el-row>
  </div>
</template>

<script setup name="WmsGoodsView">
import { listMaterial } from '@/api/wms/material'
import { goodsCategoryTree } from '@/api/wms/goodsCategory'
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

/** 成品类型值（按字典标签解析，4类=1、6类=2，禁止硬编码） */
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
  // 只在字典解析出成品类型时过滤；字典未就绪则不过滤，避免误查成其他类型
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
getList()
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
</style>
