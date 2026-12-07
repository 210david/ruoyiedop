<template>
  <div class="app-container price-page">
    <el-row :gutter="12">
      <!-- 左：客户分类树 + 客户选择 -->
      <el-col :span="5">
        <el-card shadow="never" class="tree-card">
          <template #header><div class="panel-header"><span>客户分类</span></div></template>
          <el-tree
            :data="custCategoryTree"
            :props="{ label: 'categoryName', children: 'children' }"
            node-key="categoryId" highlight-current default-expand-all @node-click="handleCatNodeClick" />
        </el-card>
        <el-card shadow="never" class="tree-card" style="margin-top:12px">
          <template #header><div class="panel-header"><span>客户列表</span></div></template>
          <el-input v-model="custKeyword" placeholder="搜索客户" clearable size="small" style="margin-bottom:8px" @input="filterCustomers" />
          <div class="cust-list">
            <div v-for="c in filteredCustomers" :key="c.customerId"
                 class="cust-item" :class="{ active: currentCustomer && c.customerId === currentCustomer.customerId }"
                 @click="selectCustomer(c)">
              {{ c.customerName }}
            </div>
            <div v-if="filteredCustomers.length === 0" class="empty-tip">暂无客户</div>
          </div>
        </el-card>
      </el-col>

      <!-- 右：该客户商品价格维护 -->
      <el-col :span="19">
        <el-card shadow="never">
          <template #header>
            <div class="panel-header">
              <span>商品默认价维护{{ currentCustomer ? ' —— ' + currentCustomer.customerName : '' }}</span>
              <span style="display:flex;gap:8px;">
                <el-button type="primary" size="small" :disabled="!currentCustomer" @click="handleSave" v-hasPermi="['mk:customerPrice:edit']">保存全部</el-button>
                <el-button type="success" size="small" plain @click="handleImport" v-hasPermi="['mk:customerPrice:import']">导入价格</el-button>
                <el-button type="warning" size="small" plain @click="openAuthDialog" v-hasPermi="['mk:customerPrice:auth']">价格授权</el-button>
                <el-button size="small" @click="loadPrices" :disabled="!currentCustomer">刷新</el-button>
              </span>
            </div>
          </template>

          <div v-if="!currentCustomer" class="empty-tip" style="padding:60px 0;text-align:center;color:#999;">
            请先从左侧选择一个客户，再维护该客户的商品默认价
          </div>
          <template v-else>
            <div class="filter-bar">
              <el-input v-model="goodsFilter" placeholder="搜索商品名称/编号" clearable style="width:220px" @input="filterGoods" />
              <span class="tip">价格留空的商品表示尚未设置默认价；保存后开单自动带出；改价将自动回写（价格锁定的除外）</span>
            </div>
            <el-table v-loading="priceLoading" :data="filteredGoods" border stripe max-height="560" ref="tableRef" @header-dragend="onHeaderDragEnd">
              <el-table-column type="index" label="序号" width="60" align="center" />
              <el-table-column prop="materialCode" label="商品编码" :min-width="colWidth('materialCode', 140)" resizable>
                <template #default="scope"><span class="mono">{{ scope.row.materialCode }}</span></template>
              </el-table-column>
              <el-table-column prop="materialName" label="商品名称" :min-width="colWidth('materialName', 200)" show-overflow-tooltip resizable />
              <el-table-column prop="specModel" label="规格" :min-width="colWidth('specModel', 110)" show-overflow-tooltip resizable />
              <el-table-column prop="unit" label="单位" :width="colWidth('unit', 70)" align="center" resizable>
                <template #default="scope">{{ unitLabel(scope.row.unit) }}</template>
              </el-table-column>
              <el-table-column prop="costPrice" label="最新进价" :width="colWidth('costPrice', 100)" align="right" resizable>
                <template #default="scope">{{ scope.row.costPrice != null ? scope.row.costPrice : '-' }}</template>
              </el-table-column>
              <el-table-column label="默认售价" :min-width="colWidth('默认售价', 160)" align="center" resizable>
                <template #default="scope">
                  <el-input-number v-model="scope.row.defaultPrice" :min="0" :precision="2" :controls="false" size="small" style="width:120px" />
                </template>
              </el-table-column>
              <el-table-column label="价格锁定" :width="colWidth('价格锁定', 90)" align="center" resizable>
                <template #default="scope">
                  <el-switch v-model="scope.row.priceLocked" active-value="1" inactive-value="0" />
                </template>
              </el-table-column>
              <el-table-column prop="effectiveDate" label="当前生效价" :width="colWidth('effectiveDate', 110)" align="center" resizable>
                <template #default="scope">{{ scope.row.currentPrice != null ? scope.row.currentPrice : '未设价' }}</template>
              </el-table-column>
            </el-table>
          </template>
        </el-card>
      </el-col>
    </el-row>

    <!-- ===== Excel 导入对话框 ===== -->
    <excel-import-dialog
      ref="importRef"
      title="客户商品价格导入"
      action="/mk/customerPrice/importData"
      :tips="importTips"
      :column-labels="{ materialCode: '商品编码', materialName: '商品名称', materialType: '商品类型' }"
      @success="currentCustomer && loadPrices()"
    />

    <!-- ===== 价格授权对话框（按客户分类节点授权角色） ===== -->
    <el-dialog v-model="authOpen" title="价格授权（按客户分类节点）" width="520px" append-to-body>
      <el-form label-width="90px">
        <el-form-item label="角色">
          <el-select v-model="authRoleId" placeholder="请选择角色" style="width:100%" @change="loadAuthTree">
            <el-option v-for="r in roleOptions" :key="r.roleId" :label="r.roleName" :value="r.roleId" />
          </el-select>
        </el-form-item>
        <el-form-item label="可见客户">
          <div class="auth-tree-box">
            <el-tree
              ref="authTreeRef"
              :data="custCategoryTree"
              :props="{ label: 'categoryName', children: 'children' }"
              node-key="categoryId" show-checkbox default-expand-all
              check-strictly />
            <div class="tip" style="margin-top:6px;">勾选分类节点后，该角色可见该节点（含子节点）下所有客户的价格与变更轨迹；管理员角色无需授权默认全部可见。</div>
          </div>
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="authOpen = false">取消</el-button>
        <el-button type="primary" :disabled="!authRoleId" @click="submitAuth">保存授权</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup name="MkCustomerPrice">
import { listCustomer } from '@/api/mk/customer'
import { customerCategoryTree, goodsCategoryTree } from '@/api/wms/goodsCategory'
import { listProductMaterials, listPriceByCustomer, batchSavePrices, getPriceAuth, savePriceAuth } from '@/api/mk/customerPrice'
import { listRole } from '@/api/system/role'
import { dictValueByLabel } from '@/utils/dict'
import ExcelImportDialog from '@/components/ExcelImportDialog'
import { useColumnResize } from '@/composables/useColumnResize'
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('mk_customerPrice_index')


const { proxy } = getCurrentInstance()
const { wms_unit, wms_material_type } = proxy.useDict('wms_unit', 'wms_material_type')
/** 成品类型值：按字典标签解析（4类=1 / 6类=2），禁止硬编码数字 */
const finishedTypeValue = computed(() => dictValueByLabel(wms_material_type, '成品'))
function unitLabel(unit) {
  if (unit == null || unit === '') return '-'
  const item = wms_unit.value.find(d => d.value == unit) || wms_unit.value.find(d => d.label == unit)
  if (item) return item.label
  return String(unit).trim() === '' ? '-' : unit
}

const importRef = ref(null)
const importTips = 'Excel 列：客户名称（必填，与客户档案名称一致）、商品编码（必填，与商品档案编码一致）、默认单价（必填）、生效日期（可选）、价格锁定（可选，填"锁定"或"1"）、备注（可选）。已存在的客户×商品价格将被更新。'

const custCategoryTree = ref([])
const customerList = ref([])
const filteredCustomers = ref([])
const custKeyword = ref('')
const currentCustomer = ref(null)
const currentCatId = ref(undefined)

const goodsCategoryTreeData = ref([])
const priceLoading = ref(false)
const goodsRows = ref([])
const filteredGoods = ref([])
const goodsFilter = ref('')

/** 加载客户分类树与客户列表 */
function loadCustomers() {
  listCustomer({ pageNum: 1, pageSize: 999 }).then(res => {
    customerList.value = res.rows || []
    filterCustomers()
  })
}

function filterCustomers() {
  let list = customerList.value
  if (currentCatId.value != null) {
    // 简化：按客户分类精确匹配（树节点含子节点的批量过滤由后端 categoryId 查询支持）
    list = list.filter(c => c.categoryId === currentCatId.value)
  }
  if (custKeyword.value) {
    const kw = custKeyword.value.toLowerCase()
    list = list.filter(c => (c.customerName || '').toLowerCase().indexOf(kw) !== -1 || (c.customerNo || '').toLowerCase().indexOf(kw) !== -1)
  }
  filteredCustomers.value = list
}

function handleCatNodeClick(node) {
  currentCatId.value = currentCatId.value === node.categoryId ? undefined : node.categoryId
  filterCustomers()
}

function selectCustomer(c) {
  currentCustomer.value = c
  loadPrices()
}

/** 该客户的商品价目：成品全集 + 已设价合并 */
function loadPrices() {
  priceLoading.value = true
  Promise.all([
    listProductMaterials({ pageNum: 1, pageSize: 999, materialType: finishedTypeValue.value }),
    listPriceByCustomer(currentCustomer.value.customerId)
  ]).then(([mRes, pRes]) => {
    const priceMap = {}
    ;(pRes.data || []).forEach(p => { priceMap[p.materialId] = p })
    goodsRows.value = (mRes.rows || []).map(m => {
      const p = priceMap[m.materialId]
      return {
        materialId: m.materialId,
        materialCode: m.materialCode,
        materialName: m.materialName,
        specModel: m.specModel,
        unit: m.unit,
        costPrice: m.costPrice,
        defaultPrice: p ? p.defaultPrice : undefined,
        currentPrice: p ? p.defaultPrice : null,
        priceLocked: p ? p.priceLocked : '0',
        priceId: p ? p.priceId : null
      }
    })
    filterGoods()
    priceLoading.value = false
  }).catch(() => { priceLoading.value = false })
}

function filterGoods() {
  if (!goodsFilter.value) {
    filteredGoods.value = goodsRows.value
    return
  }
  const kw = goodsFilter.value.toLowerCase()
  filteredGoods.value = goodsRows.value.filter(g =>
    (g.materialName || '').toLowerCase().indexOf(kw) !== -1 || (g.materialCode || '').toLowerCase().indexOf(kw) !== -1)
}

/** 批量保存（有价或改动的行才提交） */
function handleSave() {
  const rows = goodsRows.value.filter(g => g.defaultPrice != null)
  if (rows.length === 0) {
    proxy.$modal.msgWarning('请先填写商品默认售价')
    return
  }
  batchSavePrices(currentCustomer.value.customerId, rows.map(g => ({
    materialId: g.materialId,
    defaultPrice: g.defaultPrice,
    effectiveDate: null,
    priceLocked: g.priceLocked || '0'
  }))).then(() => {
    proxy.$modal.msgSuccess('保存成功')
    loadPrices()
  })
}

/** 打开 Excel 导入对话框 */
function handleImport() {
  importRef.value && importRef.value.open()
}

// ==================== 价格授权 ====================
const authOpen = ref(false)
const authRoleId = ref(null)
const authTreeRef = ref(null)
const roleOptions = ref([])

function openAuthDialog() {
  if (roleOptions.value.length === 0) {
    listRole({ pageNum: 1, pageSize: 100 }).then(res => { roleOptions.value = res.rows || [] })
  }
  authOpen.value = true
}

/** 切换角色后加载该角色已授权分类 */
function loadAuthTree(roleId) {
  authTreeRef.value && authTreeRef.value.setCheckedKeys([])
  if (!roleId) return
  getPriceAuth(roleId).then(res => {
    const keys = (res.data || []).map(id => Number(id))
    authTreeRef.value && authTreeRef.value.setCheckedKeys(keys)
  })
}

function submitAuth() {
  const ids = authTreeRef.value ? authTreeRef.value.getCheckedKeys() : []
  savePriceAuth(authRoleId.value, ids).then(() => {
    proxy.$modal.msgSuccess('授权已保存')
    authOpen.value = false
  })
}

customerCategoryTree({}).then(res => { custCategoryTree.value = res.data || [] })
loadCustomers()
</script>

<style scoped>
.panel-header { display: flex; justify-content: space-between; align-items: center; font-weight: bold; color: #1f4e79; }
.tree-card :deep(.el-card__body) { padding: 10px; }
.cust-list { max-height: 360px; overflow-y: auto; }
.cust-item { padding: 7px 10px; cursor: pointer; border-radius: 6px; font-size: 13.5px; }
.cust-item:hover { background: #eef4fa; }
.cust-item.active { background: #1f4e79; color: #fff; }
.empty-tip { font-size: 13px; color: #999; padding: 8px; }
.filter-bar { display: flex; align-items: center; gap: 12px; margin-bottom: 10px; }
.tip { font-size: 12px; color: #999; }
.mono { font-family: Consolas, monospace; }
</style>
