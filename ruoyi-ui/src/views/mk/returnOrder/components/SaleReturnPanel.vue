<template>
  <div class="sale-return-panel">
    <el-card shadow="never">
      <template #header>
        <div class="panel-header"><span>销售退货单（录单即入库）</span>
          <span class="tip">选客户、收货仓库，添加商品行或费用行（运费等），保存即入成品库</span></div>
      </template>

      <el-form ref="formRef" :model="form" :rules="rules" label-width="90px" inline>
        <el-form-item label="客户" prop="customerId">
          <el-select v-model="form.customerId" filterable remote reserve-keyword :remote-method="searchCustomers"
            :loading="custLoading" placeholder="搜索客户" style="width:240px">
            <el-option v-for="c in customerOptions" :key="c.customerId" :label="c.customerName" :value="c.customerId" />
          </el-select>
        </el-form-item>
        <el-form-item label="收货仓库" prop="warehouseId">
          <el-select v-model="form.warehouseId" placeholder="成品库" style="width:180px">
            <el-option v-for="w in warehouseOptions" :key="w.warehouseId" :label="w.warehouseName" :value="w.warehouseId" />
          </el-select>
        </el-form-item>
        <el-form-item label="结算">
          <el-select v-model="form.settleStatus" style="width:150px">
            <el-option label="待结算" value="0" /><el-option label="已现结" value="1" /><el-option label="已冲抵往来" value="2" />
          </el-select>
        </el-form-item>
        <el-form-item label="退货原因">
          <el-input v-model="form.returnReason" placeholder="如：销售退货【商品名】" style="width:240px" />
        </el-form-item>
      </el-form>

      <div class="add-row">
        <el-button type="primary" plain icon="Plus" size="small" @click="addGoodsRow">添加商品行</el-button>
        <el-button plain icon="Plus" size="small" @click="addFeeRow">添加费用行（运费）</el-button>
      </div>

      <el-table :data="form.items" border show-summary :summary-method="getSummary" style="margin-top:10px">
        <el-table-column type="index" label="序号" width="60" align="center" />
        <el-table-column label="类型" width="80" align="center">
          <template #default="scope">{{ scope.row.isFee === '1' ? '费用行' : '商品行' }}</template>
        </el-table-column>
        <el-table-column label="商品/费用名称" min-width="220">
          <template #default="scope">
            <el-select v-if="scope.row.isFee !== '1'" v-model="scope.row.materialId" filterable remote
              :remote-method="searchGoods" :loading="goodsLoading" placeholder="搜索商品" style="width:100%"
              @change="m => onMaterialChange(scope.row, m)">
              <el-option v-for="g in goodsOptions" :key="g.materialId" :label="g.materialName" :value="g.materialId" />
            </el-select>
            <el-input v-else v-model="scope.row.feeName" placeholder="如：运费" />
          </template>
        </el-table-column>
        <el-table-column prop="unit" label="单位" width="70" align="center">
          <template #default="scope">{{ unitLabel(scope.row.unit) }}</template>
        </el-table-column>
        <el-table-column label="数量" width="140" align="center">
          <template #default="scope">
            <el-input-number v-if="scope.row.isFee !== '1'" v-model="scope.row.quantity" :min="1" :precision="0" controls-position="right" size="small" style="width:100px" @change="recalc(scope.row)" />
            <span v-else>-</span>
          </template>
        </el-table-column>
        <el-table-column label="单价" width="150" align="center">
          <template #default="scope">
            <el-input-number v-model="scope.row.unitPrice" :min="0" :precision="2" :controls="false" size="small" style="width:110px" @change="recalc(scope.row)" />
          </template>
        </el-table-column>
        <el-table-column prop="subtotal" label="金额" width="110" align="right">
          <template #default="scope">{{ fmt(scope.row.subtotal) }}</template>
        </el-table-column>
        <el-table-column label="操作" width="70" align="center">
          <template #default="scope"><el-button link type="danger" @click="form.items.splice(scope.$index, 1)">删除</el-button></template>
        </el-table-column>
      </el-table>

      <div style="margin-top:14px">
        <el-button type="primary" :loading="submitting" @click="handleSubmit">保存退货单（即入库）</el-button>
        <el-button @click="resetForm">重开一单</el-button>
      </div>
      <el-result v-if="lastResult" icon="success" :title="'退货成功：' + lastResult.returnNo"
        :sub-title="'货已入库 · 退货金额 ¥' + fmt(lastResult.returnAmount)" style="margin-top:8px" />
    </el-card>
  </div>
</template>

<script setup name="SaleReturnPanel">
import { createSaleReturn, listProductMaterials, listWarehouses } from '@/api/mk/tradeBilling'
import { listCustomer } from '@/api/mk/customer'

const { proxy } = getCurrentInstance()
const { wms_unit } = proxy.useDict('wms_unit')
function unitLabel(unit) {
  if (unit == null || unit === '') return '-'
  const item = wms_unit.value.find(d => d.value == unit) || wms_unit.value.find(d => d.label == unit)
  if (item) return item.label
  return String(unit).trim() === '' ? '-' : unit
}
const form = reactive({ customerId: undefined, warehouseId: undefined, settleStatus: '0', returnReason: undefined, items: [] })
const rules = {
  customerId: [{ required: true, message: '请选择客户', trigger: 'change' }],
  warehouseId: [{ required: true, message: '请选择收货仓库', trigger: 'change' }]
}
const customerOptions = ref([]); const custLoading = ref(false)
const warehouseOptions = ref([]); const goodsOptions = ref([]); const goodsLoading = ref(false)
const submitting = ref(false); const lastResult = ref(null)

function searchCustomers(kw) { if (!kw) return; custLoading.value = true; listCustomer({ pageNum: 1, pageSize: 20, customerName: kw }).then(r => { customerOptions.value = r.rows || []; custLoading.value = false }).catch(() => custLoading.value = false) }
function searchGoods(kw) { if (!kw) return; goodsLoading.value = true; listProductMaterials({ pageNum: 1, pageSize: 20, materialName: kw, materialType: '2', status: '0' }).then(r => { goodsOptions.value = r.rows || []; goodsLoading.value = false }).catch(() => goodsLoading.value = false) }
function onMaterialChange(row, materialId) { const g = goodsOptions.value.find(x => x.materialId === materialId); if (g) { row.unit = g.unit; row.materialName = g.materialName } recalc(row) }
function addGoodsRow() { form.items.push({ isFee: '0', materialId: undefined, quantity: 1, unitPrice: 0, subtotal: 0, unit: '' }) }
function addFeeRow() { form.items.push({ isFee: '1', feeName: '运费', quantity: 1, unitPrice: 0, subtotal: 0 }) }
function recalc(row) { row.subtotal = (row.unitPrice || 0) * (row.quantity && row.quantity > 0 ? row.quantity : 1) }
function getSummary({ columns, data }) { return columns.map((c, i) => i === 0 ? '合计' : (c.property === 'subtotal' ? fmt(data.reduce((s, r) => s + (r.subtotal || 0), 0)) : '')) }
function fmt(v) { return v != null ? Number(v).toFixed(2) : '0.00' }

function handleSubmit() {
  proxy.$refs['formRef'].validate(valid => {
    if (!valid) return
    if (form.items.length === 0) { proxy.$modal.msgWarning('请添加明细'); return }
    for (const it of form.items) {
      if (it.isFee !== '1' && (!it.materialId || !it.quantity)) { proxy.$modal.msgWarning('明细行的商品与数量必须有效'); return }
    }
    submitting.value = true
    createSaleReturn({
      customerId: form.customerId, warehouseId: form.warehouseId, settleStatus: form.settleStatus, returnReason: form.returnReason,
      items: form.items.map(i => ({ materialId: i.materialId, quantity: i.quantity || 1, unitPrice: i.unitPrice, isFee: i.isFee, feeName: i.feeName }))
    }).then(res => { lastResult.value = res.data; submitting.value = false }).catch(() => submitting.value = false)
  })
}
function resetForm() { form.customerId = undefined; form.items = []; lastResult.value = null }
listWarehouses({ pageNum: 1, pageSize: 99, status: '0' }).then(r => { warehouseOptions.value = r.rows || r.data || [] })
</script>

<style scoped>
.panel-header { display: flex; justify-content: space-between; align-items: center; }
.tip { font-size: 12px; color: #999; font-weight: normal; }
.add-row { display: flex; gap: 10px; margin-top: 4px; }
</style>
