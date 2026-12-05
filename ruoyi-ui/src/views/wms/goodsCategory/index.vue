<template>
  <div class="app-container category-page">
    <el-card shadow="never" class="mb8">
      <div class="page-header">
        <div class="page-title">商品分类维护</div>
        <div class="header-actions">
          <el-button type="primary" icon="Plus" @click="handleAdd()" v-hasPermi="['wms:goodsCategory:add']">新增分类</el-button>
          <el-button type="danger" plain icon="Delete" :disabled="!checkedIds.length" @click="handleBatchDelete()" v-hasPermi="['wms:goodsCategory:remove']">
            批量删除{{ checkedIds.length ? '（' + checkedIds.length + '）' : '' }}
          </el-button>
          <el-button icon="Sort" @click="toggleExpandAll">{{ isExpandAll ? '全部折叠' : '全部展开' }}</el-button>
        </div>
      </div>
    </el-card>

    <el-card shadow="never" class="tree-card">
      <div class="tree-toolbar">
        <div class="tree-stat"><el-icon><Histogram /></el-icon>共 {{ totalCount }} 个分类</div>
        <div class="tree-tip">
          <el-icon><InfoFilled /></el-icon>
          <span>拖拽节点可调整层级与排序（拖到节点上为子分类，拖到节点前/后为同级排序）</span>
        </div>
      </div>
      <el-tree
        ref="categoryTreeRef"
        v-if="refreshTable"
        v-loading="loading"
        class="category-tree"
        :data="categoryList"
        :props="{ label: 'categoryName', children: 'children' }"
        node-key="categoryId"
        :default-expand-all="isExpandAll"
        show-checkbox
        @check="onCheck"
        :check-on-click-node="false"
        draggable
        :allow-drop="allowDrop"
        @node-drop="handleDrop"
        highlight-current>
        <template #default="{ data }">
          <div class="tree-node">
            <el-icon class="node-icon" :class="{ 'is-root': data.parentId === 0 }">
              <FolderOpened v-if="data.children && data.children.length" />
              <Folder v-else />
            </el-icon>
            <span class="node-name" :class="{ 'is-root': data.parentId === 0, 'is-disabled': data.status === '1' }">{{ data.categoryName }}</span>
            <el-tag v-if="data.status === '1'" size="small" type="info" effect="plain">停用</el-tag>
            <span class="node-sort">排序 {{ data.orderNum }}</span>
            <span class="node-ops">
              <el-button link type="primary" icon="Plus" @click.stop="handleAdd(data)" v-hasPermi="['wms:goodsCategory:add']">新增</el-button>
              <el-button link type="primary" icon="Edit" @click.stop="handleUpdate(data)" v-hasPermi="['wms:goodsCategory:edit']">修改</el-button>
              <el-button link type="danger" icon="Delete" @click.stop="handleDelete(data)" v-hasPermi="['wms:goodsCategory:remove']">删除</el-button>
            </span>
          </div>
        </template>
      </el-tree>
    </el-card>

    <!-- 添加/修改对话框 -->
    <el-dialog v-model="open" :title="title" width="500px" append-to-body>
      <el-form ref="categoryRef" :model="form" :rules="rules" label-width="90px">
        <el-form-item label="上级分类" prop="parentId">
          <el-tree-select
            v-model="form.parentId"
            :data="categoryOptions"
            :props="{ value: 'categoryId', label: 'categoryName', children: 'children' }"
            value-key="categoryId" node-key="categoryId" check-strictly
            :render-after-expand="false" style="width:100%" placeholder="不选则为顶级分类" />
        </el-form-item>
        <el-form-item label="分类名称" prop="categoryName">
          <el-input v-model="form.categoryName" placeholder="请输入分类名称" />
        </el-form-item>
        <el-form-item label="显示排序" prop="orderNum">
          <el-input-number v-model="form.orderNum" :min="0" controls-position="right" />
        </el-form-item>
        <el-form-item label="状态" prop="status">
          <el-radio-group v-model="form.status">
            <el-radio value="0">正常</el-radio>
            <el-radio value="1">停用</el-radio>
          </el-radio-group>
        </el-form-item>
        <el-form-item label="备注" prop="remark">
          <el-input v-model="form.remark" type="textarea" placeholder="请输入备注" />
        </el-form-item>
      </el-form>
      <template #footer>
        <div class="dialog-footer">
          <el-button type="primary" @click="submitForm">确 定</el-button>
          <el-button @click="cancel">取 消</el-button>
        </div>
      </template>
    </el-dialog>
  </div>
</template>

<script setup name="WmsGoodsCategory">
import { computed } from 'vue'
import { Folder, FolderOpened, Histogram, InfoFilled } from '@element-plus/icons-vue'
import { goodsCategoryTree, addGoodsCategory, updateGoodsCategory, delGoodsCategory, delGoodsCategoryBatch } from '@/api/wms/goodsCategory'

const { proxy } = getCurrentInstance()

const categoryTreeRef = ref(null)
const categoryList = ref([])
const categoryOptions = ref([])
/** 分类总数（含所有层级），用于顶部统计 */
const totalCount = computed(() => {
  const count = nodes => (nodes || []).reduce((sum, item) => sum + 1 + count(item.children), 0)
  return count(categoryList.value)
})
const open = ref(false)
const loading = ref(true)
const showSearch = ref(true)
const title = ref('')
const isExpandAll = ref(true)
const refreshTable = ref(true)
/** 勾选待批量删除的分类ID */
const checkedIds = ref([])

const data = reactive({
  form: {},
  queryParams: { status: undefined },
  rules: {
    categoryName: [{ required: true, message: '分类名称不能为空', trigger: 'blur' }]
  }
})
const { queryParams, form, rules } = toRefs(data)

/** 按 orderNum（其次 categoryId）递归排序，保证展示顺序与排序号一致 */
function sortCategories(nodes) {
  if (!Array.isArray(nodes)) return []
  return nodes
    .slice()
    .sort((a, b) => (a.orderNum ?? 0) - (b.orderNum ?? 0) || (a.categoryId || 0) - (b.categoryId || 0))
    .map(n => ({ ...n, children: sortCategories(n.children) }))
}

function getList() {
  loading.value = true
  checkedIds.value = []
  categoryTreeRef.value && categoryTreeRef.value.setCheckedKeys([])
  goodsCategoryTree(queryParams.value).then(res => {
    categoryList.value = sortCategories(res.data || [])
    loading.value = false
  })
}

/** 勾选变化（含父子联动的半选节点不参与批量删除） */
function onCheck() {
  checkedIds.value = categoryTreeRef.value ? categoryTreeRef.value.getCheckedKeys(false) : []
}

/** 批量删除：父子同时勾选可一并删除，被物料引用的分类会提示 */
function handleBatchDelete() {
  const ids = checkedIds.value.slice()
  if (!ids.length) {
    proxy.$modal.msgWarning('请先勾选要删除的分类')
    return
  }
  const names = []
  const walk = nodes => (nodes || []).forEach(n => {
    if (ids.includes(n.categoryId)) names.push('「' + n.categoryName + '」')
    walk(n.children)
  })
  walk(categoryList.value)
  proxy.$modal.confirm('是否确认删除已勾选的 ' + ids.length + ' 个分类' + (names.length ? '：' + names.join('、') : '') + '？被商品引用的分类将无法删除。').then(() => {
    return delGoodsCategoryBatch(ids)
  }).then(() => {
    getList()
    proxy.$modal.msgSuccess('批量删除成功')
  }).catch(() => {})
}

function toggleExpandAll() {
  refreshTable.value = false
  isExpandAll.value = !isExpandAll.value
  nextTick(() => { refreshTable.value = true })
}

/** 选择树（排除自身，避免把自己挂到自己下面） */
function getTreeselect(excludeId) {
  goodsCategoryTree({}).then(res => {
    const list = res.data || []
    categoryOptions.value = excludeId ? list.filter(n => n.categoryId !== excludeId) : list
  })
}

function reset() {
  form.value = { categoryId: undefined, parentId: 0, categoryName: undefined, orderNum: 0, status: '0', remark: undefined }
  proxy.resetForm('categoryRef')
}

function handleAdd(row) {
  reset()
  getTreeselect()
  if (row && row.categoryId) {
    form.value.parentId = row.categoryId
  }
  open.value = true
  title.value = '新增商品分类'
}

function handleUpdate(row) {
  reset()
  getTreeselect(row.categoryId)
  form.value = { ...row }
  open.value = true
  title.value = '修改商品分类'
}

function submitForm() {
  proxy.$refs['categoryRef'].validate(valid => {
    if (valid) {
      if (form.value.categoryId != undefined) {
        updateGoodsCategory(form.value).then(() => { proxy.$modal.msgSuccess('修改成功'); open.value = false; getList() })
      } else {
        addGoodsCategory(form.value).then(() => { proxy.$modal.msgSuccess('新增成功'); open.value = false; getList() })
      }
    }
  })
}

/** 取消按钮：关闭对话框并重置表单与校验状态 */
function cancel() {
  open.value = false
  reset()
}

function handleDelete(row) {
  proxy.$modal.confirm('是否确认删除分类「' + row.categoryName + '」？被商品引用的分类将无法删除。').then(() => {
    return delGoodsCategory(row.categoryId)
  }).then(() => {
    getList()
    proxy.$modal.msgSuccess('删除成功')
  }).catch(() => {})
}

// ==================== 拖拽调层级/排序 ====================

/** 收集节点全部后代ID */
function collectDescendantIds(nodeData, acc) {
  (nodeData.children || []).forEach(c => {
    acc.add(c.categoryId)
    collectDescendantIds(c, acc)
  })
  return acc
}

/** 拖拽合法性：目标位置不能是自己或自己的后代（防环） */
function allowDrop(draggingNode, dropNode, type) {
  const invalid = collectDescendantIds(draggingNode.data, new Set())
  invalid.add(draggingNode.data.categoryId)
  if (type === 'inner') {
    return !invalid.has(dropNode.data.categoryId)
  }
  return !invalid.has(dropNode.data.categoryId)
}

/** 拖拽落库：更新 parentId 与 orderNum */
function handleDrop(draggingNode, dropNode, dropType) {
  const dragging = draggingNode.data
  let parentId
  let orderNum
  if (dropType === 'inner') {
    parentId = dropNode.data.categoryId
    const siblings = (dropNode.data.children || []).filter(s => s.categoryId !== dragging.categoryId)
    orderNum = siblings.length + 1
  } else {
    parentId = dropNode.data.parentId == null ? 0 : dropNode.data.parentId
    orderNum = Number(dropNode.data.orderNum || 0) + (dropType === 'after' ? 1 : 0)
  }
  updateGoodsCategory({ categoryId: dragging.categoryId, parentId: parentId, orderNum: orderNum }).then(() => {
    proxy.$modal.msgSuccess('已调整「' + dragging.categoryName + '」')
    getList()
  })
}

getList()
</script>

<style scoped>
.page-header { display: flex; justify-content: space-between; align-items: center; }
.page-title { position: relative; padding-left: 12px; font-size: 17px; font-weight: 600; line-height: 22px; color: #1f4e79; }
.page-title::before { content: ''; position: absolute; left: 0; top: 3px; width: 4px; height: 16px; border-radius: 2px; background: #2b6cb0; }
.header-actions { display: flex; gap: 8px; }

.tree-card { min-height: 320px; }
.tree-toolbar { display: flex; align-items: center; flex-wrap: wrap; gap: 8px 20px; padding: 2px 4px 12px; margin-bottom: 6px; border-bottom: 1px solid #eef0f3; }
.tree-stat { display: flex; align-items: center; gap: 6px; font-size: 13px; font-weight: 500; color: #5a6b7d; white-space: nowrap; }
.tree-stat .el-icon { color: #2b6cb0; font-size: 16px; }
.tree-tip { display: flex; align-items: center; gap: 6px; font-size: 12px; color: #909399; }
.tree-tip .el-icon { color: #409eff; font-size: 15px; }

.category-tree :deep(.el-tree-node__content) { height: 42px; margin: 3px 0; border-radius: 6px; transition: background-color .18s ease; }
.category-tree :deep(.el-tree-node__content:hover) { background-color: #f0f7ff; }
.category-tree :deep(.el-tree-node.is-current > .el-tree-node__content) { background-color: #e6f1ff; }
.category-tree :deep(.el-tree-node__expand-icon) { color: #a0aec0; font-size: 14px; }
.category-tree :deep(.el-tree-node__expand-icon.is-leaf) { color: transparent; }

.tree-node { display: flex; align-items: center; gap: 8px; flex: 1; min-width: 0; height: 100%; padding-right: 12px; }
.node-icon { flex: none; font-size: 16px; color: #a0aec0; }
.node-icon.is-root { color: #2b6cb0; }
.node-name { flex: 1; min-width: 0; font-size: 14px; color: #303133; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.node-name.is-root { font-weight: 600; color: #1f4e79; }
.node-name.is-disabled { color: #c0392b; }
.node-sort { flex: none; padding: 2px 9px; border-radius: 10px; background: #f4f6f9; color: #909399; font-size: 12px; line-height: 18px; white-space: nowrap; }
.node-ops { flex: none; margin-left: auto; display: flex; gap: 2px; opacity: 0; pointer-events: none; transition: opacity .15s ease; }
.tree-node:hover .node-ops { opacity: 1; pointer-events: auto; }
.node-ops :deep(.el-button) { padding: 4px 6px; font-size: 12px; }
</style>
