<template>
  <el-dialog v-model="visible" width="780px" append-to-body draggable class="rd-dialog" @open="onOpen">
    <template #header>
      <div class="rd-detail-header">
        <div class="rd-detail-header-icon">
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
            <path d="M21 16V8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16z"/>
            <polyline points="3.27 6.96 12 12.01 20.73 6.96"/>
            <line x1="12" y1="22.08" x2="12" y2="12"/>
          </svg>
        </div>
        <span class="rd-detail-header-title">{{ title }}</span>
      </div>
    </template>
    <div class="material-picker">
      <!-- 搜索栏 -->
      <div class="material-picker-search">
        <el-input v-model="queryParams.materialCode" :placeholder="term + '编码'" clearable size="small" style="width: 180px" @keyup.enter="handleQuery">
          <template #prefix><el-icon><Search /></el-icon></template>
        </el-input>
        <el-input v-model="queryParams.materialName" :placeholder="term + '名称'" clearable size="small" style="width: 180px; margin-left: 8px" @keyup.enter="handleQuery" />
        <el-tree-select
          v-if="categoryMode"
          v-model="queryParams.goodsCategoryId"
          :data="categoryOptions"
          :props="{ value: 'categoryId', label: 'categoryName', children: 'children' }"
          value-key="categoryId"
          node-key="categoryId"
          check-strictly
          clearable
          filterable
          :render-after-expand="false"
          placeholder="商品分类"
          size="small"
          style="width: 160px; margin-left: 8px"
          @change="handleQuery" />
        <el-select v-else v-model="queryParams.materialType" :placeholder="term + '类型'" clearable size="small" style="width: 130px; margin-left: 8px" @change="handleQuery">
          <el-option v-for="item in availableMaterialTypes" :key="item.value" :label="item.label" :value="item.value" />
        </el-select>
        <el-button type="primary" plain icon="Search" size="small" style="margin-left: 8px" @click="handleQuery">查询</el-button>
        <el-button icon="RefreshLeft" size="small" @click="resetQuery">重置</el-button>
      </div>

      <!-- 物料表格 -->
      <div class="material-picker-table">
        <el-table
          ref="tableRef"
          v-loading="loading"
          :data="list"
          highlight-current-row
          @row-click="onRowClick"
          @row-dblclick="onRowDblClick"
          height="360"
          size="small"
        >
          <el-table-column width="45" align="center">
            <template #default="{ row }">
              <el-radio :model-value="selectedId" :value="row.materialId" @click.stop="onRowClick(row)"><span /></el-radio>
            </template>
          </el-table-column>
          <el-table-column :label="term + '编码'" prop="materialCode" width="140" show-overflow-tooltip />
          <el-table-column :label="term + '名称'" prop="materialName" min-width="160" show-overflow-tooltip />
          <el-table-column v-if="categoryMode" label="商品分类" prop="goodsCategoryName" width="120" align="center" show-overflow-tooltip>
            <template #default="scope">{{ scope.row.goodsCategoryName || '-' }}</template>
          </el-table-column>
          <el-table-column v-else :label="term + '类型'" prop="materialType" width="90" align="center">
            <template #default="scope"><span class="badge" :class="materialTypeBadgeClass(scope.row.materialType)">{{ materialTypeLabel(scope.row.materialType) }}</span></template>
          </el-table-column>
          <el-table-column label="规格型号" prop="specModel" width="130" show-overflow-tooltip />
          <el-table-column label="单位" prop="unit" width="70" align="center">
            <template #default="scope"><span class="badge blue">{{ unitLabel(scope.row.unit) }}</span></template>
          </el-table-column>
        </el-table>
      </div>

      <!-- 分页 -->
      <div class="material-picker-pager">
        <el-pagination
          v-model:current-page="queryParams.pageNum"
          v-model:page-size="queryParams.pageSize"
          :total="total"
          layout="total, prev, pager, next"
          small
          @current-change="getList"
        />
      </div>
    </div>
    <template #footer>
      <el-button @click="visible = false">取 消</el-button>
      <el-button type="primary" @click="handleConfirm" :disabled="!selectedId">确 定</el-button>
    </template>
  </el-dialog>
</template>

<script setup>
import { listMaterial, getMaterial } from '@/api/wms/material'
import { goodsCategoryTree } from '@/api/wms/goodsCategory'

const { proxy } = getCurrentInstance()
const { wms_unit, wms_material_type } = proxy.useDict('wms_unit', 'wms_material_type')

const props = defineProps({
  title: {
    type: String,
    default: '选择物料'
  },
  /** 业务称谓：营销模块传「商品」，默认「物料」（仅影响弹窗内的文案，不改变取值） */
  term: {
    type: String,
    default: '物料'
  },
  /** 物料类型列表（用于过滤，如 ['1','2'] 表示半成品+成品） */
  materialTypes: {
    type: Array,
    default: () => []
  },
  /** 物料类型标签列表（按字典标签过滤，兼容 4 类/6 类两套物料类型口径，优先于 materialTypes） */
  materialTypeLabels: {
    type: Array,
    default: () => []
  },
  /** 置顶物料类型（如销售开单传 '1' 成品：该类型排最前，其余按原排序） */
  typeFirst: {
    type: String,
    default: ''
  },
  /** 分类模式：营销模块选择商品时，用「商品分类」替代无意义的「商品类型」筛选与列 */
  categoryMode: {
    type: Boolean,
    default: false
  }
})

const emit = defineEmits(['confirm'])

const visible = ref(false)
const loading = ref(false)
const list = ref([])
const total = ref(0)
const selectedId = ref(null)
const selectedRow = ref(null)
const tableRef = ref()
/** 打开弹窗时待回显的物料ID（弹窗 open 事件后再定位） */
const pendingId = ref(null)

const queryParams = reactive({
  pageNum: 1,
  pageSize: 10,
  materialCode: undefined,
  materialName: undefined,
  materialType: undefined,
  materialTypes: [],
  goodsCategoryId: undefined,
  status: '0',
  params: {}
})

/** 商品分类树（分类模式下作为筛选条件） */
const categoryOptions = ref([])
function loadCategoryOptions() {
  if (!props.categoryMode || categoryOptions.value.length) return
  goodsCategoryTree({ status: '0' }).then(res => {
    categoryOptions.value = res.data || []
  }).catch(() => { categoryOptions.value = [] })
}

/** 按标签解析出的类型值（兼容 4 类/6 类两种字典口径） */
const resolvedTypeValues = computed(() => {
  if (props.materialTypeLabels.length > 0) {
    return (wms_material_type.value || [])
      .filter(d => props.materialTypeLabels.includes(d.label))
      .map(d => d.value)
  }
  return props.materialTypes
})

/** 可选的物料类型（受 props.materialTypes / materialTypeLabels 限制） */
const availableMaterialTypes = computed(() => {
  const vals = resolvedTypeValues.value
  if (vals.length > 0) {
    return wms_material_type.value.filter(d => vals.includes(d.value))
  }
  return wms_material_type.value
})

/** 弹窗打开时初始化（并回显当前已选物料） */
function onOpen() {
  queryParams.materialCode = undefined
  queryParams.materialName = undefined
  queryParams.materialType = undefined
  queryParams.goodsCategoryId = undefined
  queryParams.materialTypes = resolvedTypeValues.value.length > 0 ? [...resolvedTypeValues.value] : []
  loadCategoryOptions()
  queryParams.pageNum = 1
  selectedId.value = pendingId.value
  selectedRow.value = null
  if (pendingId.value) {
    // 按ID加载已选物料：定位到该物料所在页，保证弹窗内可见且"确定"按钮可用
    getMaterial(pendingId.value).then(res => {
      const material = res.data
      if (material) {
        selectedRow.value = material
        queryParams.materialCode = material.materialCode
      }
      getList()
    }).catch(() => getList())
  } else {
    getList()
  }
}

/** 加载物料列表 */
function getList() {
  loading.value = true
  // 置顶类型（如成品）由后端排序：params.typeFirst 透传
  queryParams.params = props.typeFirst ? { typeFirst: props.typeFirst } : {}
  listMaterial(queryParams).then(res => {
    list.value = res.rows
    total.value = res.total
    loading.value = false
    // 回显选中行
    if (selectedId.value) {
      const current = list.value.find(r => r.materialId === selectedId.value)
      if (current) {
        selectedRow.value = current
      }
      nextTick(() => {
        if (tableRef.value && current) {
          tableRef.value.setCurrentRow(current)
        }
      })
    }
  })
}

/** 查询 */
function handleQuery() {
  queryParams.pageNum = 1
  getList()
}

/** 重置 */
function resetQuery() {
  queryParams.materialCode = undefined
  queryParams.materialName = undefined
  queryParams.materialType = undefined
  queryParams.goodsCategoryId = undefined
  handleQuery()
}

/** 行点击 - 选中 */
function onRowClick(row) {
  selectedId.value = row.materialId
  selectedRow.value = row
}

/** 行双击 - 确认 */
function onRowDblClick(row) {
  selectedId.value = row.materialId
  selectedRow.value = row
  handleConfirm()
}

/** 确认选择 */
function handleConfirm() {
  if (!selectedId.value) return
  emit('confirm', {
    materialId: selectedRow.value.materialId,
    materialCode: selectedRow.value.materialCode,
    materialName: selectedRow.value.materialName,
    materialType: selectedRow.value.materialType,
    costPrice: selectedRow.value.costPrice,
    salePrice: selectedRow.value.salePrice,
    specModel: selectedRow.value.specModel,
    unit: selectedRow.value.unit,
    isBatchManage: selectedRow.value.isBatchManage || '0',
    isExpiryManage: selectedRow.value.isExpiryManage || '0'
  })
  visible.value = false
}

/** 打开弹窗
 * @param {number|string} [currentMaterialId] 当前已选物料ID，传入后打开时自动回显
 */
function open(currentMaterialId) {
  pendingId.value = currentMaterialId || null
  visible.value = true
}

/** 单位标签 */
function unitLabel(unit) {
  const item = wms_unit.value.find(d => d.value == unit)
  return item ? item.label : '-'
}

/** 物料类型标签 */
function materialTypeLabel(type) {
  const item = wms_material_type.value.find(d => d.value == type)
  return item ? item.label : '-'
}

/** 物料类型徽章样式 */
function materialTypeBadgeClass(type) {
  const item = wms_material_type.value.find(d => d.value == type)
  const listClass = item ? item.listClass : ''
  const map = { 'primary': 'blue', 'info': 'gray', 'success': 'green', 'warning': 'amber', 'danger': 'red' }
  return map[listClass] || 'gray'
}

defineExpose({ open })
</script>

<style scoped lang="scss">
.material-picker {
  display: flex;
  flex-direction: column;
}

.material-picker-search {
  display: flex;
  align-items: center;
  margin-bottom: 12px;
}

.material-picker-table {
  border: 1px solid #ebeef5;
  border-radius: 8px;
  overflow: hidden;

  :deep(.el-table__row) {
    cursor: pointer;

    &:hover > td {
      background: #f0f7ff;
    }
  }

  :deep(.el-table__row.is-current > td) {
    background: #e6f0fd;
  }
}

.material-picker-pager {
  margin-top: 8px;
  display: flex;
  justify-content: flex-end;
}
</style>
