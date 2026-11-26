<template>
  <div class="app-container">
    <el-card shadow="never">
      <template #header>
        <div class="panel-header"><span>进货单（开单即入库）</span>
          <span class="tip">选供应商、收货仓库，保存即入库并回写商品最新进价</span></div>
      </template>

      <el-form ref="formRef" :model="form" :rules="rules" label-width="90px" inline>
        <el-form-item label="供货单位" prop="supplierId">
          <el-select v-model="form.supplierId" filterable remote reserve-keyword :remote-method="searchSuppliers"
            :loading="supLoading" placeholder="搜索供应商" style="width:240px" @change="onSupplierChange">
            <el-option v-for="s in supplierOptions" :key="s.supplierId" :label="s.supplierName" :value="s.supplierId" />
          </el-select>
        </el-form-item>
        <el-form-item label="收货仓库" prop="warehouseId">
          <el-select v-model="form.warehouseId" style="width:180px">
            <el-option v-for="w in warehouseOptions" :key="w.warehouseId" :label="w.warehouseName" :value="w.warehouseId" />
          </el-select>
        </el-form-item>
        <el-form-item label="付款账户">
          <el-input v-model="form.payAccount" placeholder="如：工行×××" style="width:170px" />
        </el-form-item>
        <el-form-item label="付款金额">
          <el-input-number v-model="form.payAmount" :min="0" :precision="2" :controls="false" style="width:150px" />
        </el-form-item>
        <el-form-item label="优惠金额">
          <el-input-number v-model="form.discountAmount" :min="0" :precision="2" :controls="false" style="width:150px" />
        </el-form-item>
        <el-form-item label="摘要">
          <el-input v-model="form.summary" placeholder="如：原料进货" style="width:180px" />
        </el-form-item>
      </el-form>

      <div class="add-row">
        <el-select v-model="pickMaterialId" filterable remote :remote-method="searchGoods" :loading="goodsLoading"
          placeholder="搜索物料加入明细" style="width:400px" @change="addDetail">
          <el-option v-for="g in goodsOptions" :key="g.materialId" :label="g.materialName + (g.specModel ? ' / ' + g.specModel : '')" :value="g.materialId" />
        </el-select>
        <span class="tip">单价默认带出商品最新进价，可修改；保存后实际进价回写为最新进价</span>
      </div>

      <el-table :data="form.items" border show-summary :summary-method="getSummary" style="margin-top:10px">
        <el-table-column type="index" label="序号" width="60" align="center" />
        <el-table-column prop="materialCode" label="物料编号" width="140"><template #default="scope"><span class="mono">{{ scope.row.materialCode }}</span></template></el-table-column>
        <el-table-column prop="materialName" label="物料名称" min-width="200" show-overflow-tooltip />
        <el-table-column prop="specModel" label="规格" min-width="110" show-overflow-tooltip />
        <el-table-column prop="unit" label="单位" width="70" align="center">
          <template #default="scope">{{ unitLabel(scope.row.unit) }}</template>
        </el-table-column>
        <el-table-column label="数量" width="140" align="center">
          <template #default="scope"><el-input-number v-model="scope.row.quantity" :min="1" :precision="0" controls-position="right" size="small" style="width:100px" @change="recalc(scope.row)" /></template>
        </el-table-column>
        <el-table-column label="单价" width="150" align="center">
          <template #default="scope"><el-input-number v-model="scope.row.unitPrice" :min="0" :precision="2" :controls="false" size="small" style="width:110px" @change="recalc(scope.row)" /></template>
        </el-table-column>
        <el-table-column prop="subtotal" label="金额" width="110" align="right"><template #default="scope">{{ fmt(scope.row.subtotal) }}</template></el-table-column>
        <el-table-column label="操作" width="70" align="center">
          <template #default="scope"><el-button link type="danger" @click="form.items.splice(scope.$index, 1)">删除</el-button></template>
        </el-table-column>
      </el-table>

      <div style="margin-top:14px">
        <el-button type="primary" :loading="submitting" @click="handleSubmit">保存进货单（即入库）</el-button>
        <el-button @click="resetForm">重开一单</el-button>
      </div>
      <el-result v-if="lastResult" icon="success" :title="'进货成功：' + lastResult.billNo"
        :sub-title="'货已入库 · 总金额 ¥' + fmt(lastResult.totalAmount) + ' · 最新进价已更新'" style="margin-top:8px" />
    </el-card>
  </div>
</template>

<script setup name="MkPurchaseBilling">
import { createPurchaseBilling, listProductMaterials, listWarehouses, listSuppliers } from '@/api/mk/tradeBilling'

const { proxy } = getCurrentInstance()
const { wms_unit } = proxy.useDict('wms_unit')
function unitLabel(unit) {
  if (unit == null || unit === '') return '-'
  const item = wms_unit.value.find(d => d.value == unit) || wms_unit.value.find(d => d.label == unit)
  if (item) return item.label
  return String(unit).trim() === '' ? '-' : unit
}
const form = reactive({ supplierId: undefined, warehouseId: undefined, payAccount: undefined, payAmount: 0, discountAmount: 0, summary: undefined, items: [] })
const rules = {
  warehouseId: [{ required: true, message: '请选择收货仓库', trigger: 'change' }]
}
const supplierOptions = ref([]); const supLoading = ref(false)
const warehouseOptions = ref([]); const goodsOptions = ref([]); const goodsLoading = ref(false)
const pickMaterialId = ref(undefined); const submitting = ref(false); const lastResult = ref(null)

function searchSuppliers(kw) { if (!kw) return; supLoading.value = true; listSuppliers({ pageNum: 1, pageSize: 20, supplierName: kw }).then(r => { supplierOptions.value = r.rows || []; supLoading.value = false }).catch(() => supLoading.value = false) }
function onSupplierChange(id) { const s = supplierOptions.value.find(x => x.supplierId === id); }
function searchGoods(kw) { if (!kw) return; goodsLoading.value = true; listProductMaterials({ pageNum: 1, pageSize: 20, materialName: kw, status: '0' }).then(r => { goodsOptions.value = r.rows || []; goodsLoading.value = false }).catch(() => goodsLoading.value = false) }
function addDetail(materialId) {
  if (!materialId) return
  if (form.items.some(i => i.materialId === materialId)) { proxy.$modal.msgWarning('该物料已在明细中'); pickMaterialId.value = undefined; return }
  const g = goodsOptions.value.find(x => x.materialId === materialId)
  if (!g) return
  form.items.push({ materialId, materialCode: g.materialCode, materialName: g.materialName, specModel: g.specModel, unit: g.unit, quantity: 1, unitPrice: g.costPrice != null ? Number(g.costPrice) : 0, subtotal: 0 })
  recalc(form.items[form.items.length - 1]); pickMaterialId.value = undefined
}
function recalc(row) { row.subtotal = (row.unitPrice || 0) * (row.quantity || 0) }
function getSummary({ columns, data }) { return columns.map((c, i) => i === 0 ? '合计' : (c.property === 'subtotal' ? fmt(data.reduce((s, r) => s + (r.subtotal || 0), 0)) : '')) }
function fmt(v) { return v != null ? Number(v).toFixed(2) : '0.00' }

function handleSubmit() {
  proxy.$refs['formRef'].validate(valid => {
    if (!valid) return
    if (form.items.length === 0) { proxy.$modal.msgWarning('请添加物料明细'); return }
    submitting.value = true
    createPurchaseBilling({
      supplierId: form.supplierId, warehouseId: form.warehouseId, payAccount: form.payAccount,
      payAmount: form.payAmount, discountAmount: form.discountAmount, summary: form.summary,
      items: form.items.map(i => ({ materialId: i.materialId, quantity: i.quantity, unitPrice: i.unitPrice }))
    }).then(res => { lastResult.value = res.data; submitting.value = false }).catch(() => submitting.value = false)
  })
}
function resetForm() { form.supplierId = undefined; form.items = []; lastResult.value = null }
listWarehouses({ pageNum: 1, pageSize: 99, status: '0' }).then(r => { warehouseOptions.value = r.rows || r.data || [] })
</script>

<style scoped>
.panel-header { display: flex; justify-content: space-between; align-items: center; }
.tip { font-size: 12px; color: #999; font-weight: normal; }
.add-row { display: flex; align-items: center; gap: 12px; margin-top: 4px; }
.mono { font-family: Consolas, monospace; }
</style>
