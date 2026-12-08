<template>
  <div class="app-container billing-page">
    <el-card shadow="never">
      <template #header>
        <div class="panel-header">
          <span>销售开单（开单即出货）</span>
          <span class="tip">选客户 → 选商品填数量 → 保存 → 打印销货清单，货已出库</span>
        </div>
      </template>

      <el-form ref="formRef" :model="form" :rules="rules" label-width="90px">
        <el-row :gutter="16">
          <el-col :span="7">
            <el-form-item label="客户" prop="customerId">
              <el-select v-model="form.customerId" filterable remote reserve-keyword
                :remote-method="searchCustomers" :loading="custLoading"
                placeholder="输入名称/编号搜索客户" style="width:100%" @change="onCustomerChange">
                <el-option v-for="c in customerOptions" :key="c.customerId" :label="c.customerName" :value="c.customerId" />
              </el-select>
            </el-form-item>
          </el-col>
          <el-col :span="7">
            <el-form-item label="发货仓库" prop="warehouseId">
              <el-select v-model="form.warehouseId" placeholder="选择成品库" style="width:100%">
                <el-option v-for="w in warehouseOptions" :key="w.warehouseId" :label="w.warehouseName" :value="w.warehouseId" />
              </el-select>
            </el-form-item>
          </el-col>
          <el-col :span="6">
            <el-form-item label="结算方式">
              <el-select v-model="form.settleType" style="width:100%">
                <el-option label="现结" value="0" />
                <el-option label="账期" value="1" />
              </el-select>
            </el-form-item>
          </el-col>
          <el-col :span="4">
            <el-form-item label-width="0">
              <el-button type="primary" :loading="submitting" @click="handleSubmit">保存并出库</el-button>
              <el-button @click="resetForm">重开一单</el-button>
            </el-form-item>
          </el-col>
        </el-row>
      </el-form>

      <!-- 商品选择行 -->
      <div class="add-row" v-if="form.customerId">
        <el-select v-model="pickMaterialId" filterable remote :remote-method="searchGoods"
          :loading="goodsLoading" placeholder="搜索商品（编号/名称）加入明细" style="width:420px" @change="addDetail">
          <el-option v-for="g in goodsOptions" :key="g.materialId" :label="g.materialName + (g.specModel ? ' / ' + g.specModel : '')" :value="g.materialId" />
        </el-select>
        <span class="tip">选商品后自动按"客户×商品"带出默认价，可修改；改价保存后自动回写为该客户默认价；库存不足可先出货后补货（负库存）</span>
      </div>

      <!-- 明细表 -->
      <el-table :data="form.items" border show-summary :summary-method="getSummary" style="margin-top:12px" ref="tableRef" @header-dragend="onHeaderDragEnd">
        <el-table-column type="index" label="序号" width="60" align="center" />
        <el-table-column prop="materialCode" label="商品编码" :min-width="colWidth('materialCode', 140)" resizable>
          <template #default="scope"><span class="mono">{{ scope.row.materialCode }}</span></template>
        </el-table-column>
        <el-table-column prop="materialName" label="商品名称" :min-width="colWidth('materialName', 200)" show-overflow-tooltip resizable />
        <el-table-column prop="specModel" label="规格" :min-width="colWidth('specModel', 110)" show-overflow-tooltip resizable />
        <el-table-column prop="unit" label="单位" :width="colWidth('unit', 70)" align="center" resizable>
          <template #default="scope">{{ unitLabel(scope.row.unit) }}</template>
        </el-table-column>
        <el-table-column min-width="160" align="center">
          <template #header><span>数量<i class="req-mark">*</i></span></template>
          <template #default="scope">
            <el-input-number v-model="scope.row.quantity" :min="0" :precision="2" controls-position="right" size="small" style="width:110px" @change="onBaseQtyChange(scope.row)" />
            <div v-if="scope.row.auxUnit && scope.row.auxRate" style="margin-top:2px; display:flex; align-items:center; justify-content:center; gap:4px;">
              <span style="font-size:12px; color:#909399; white-space:nowrap;">按{{ unitLabel(scope.row.auxUnit) }}</span>
              <el-input-number v-model="scope.row.auxQuantity" :min="0" :precision="2" :controls="false" size="small" style="width:80px" @change="onAuxQtyChange(scope.row)" />
              <span style="font-size:12px; color:#909399; white-space:nowrap;">{{ unitLabel(scope.row.auxUnit) }}</span>
            </div>
          </template>
        </el-table-column>
        <el-table-column min-width="160" align="center">
          <template #header><span>单价<i class="req-mark">*</i></span></template>
          <template #default="scope">
            <el-input-number v-model="scope.row.unitPrice" :min="0" :precision="2" :controls="false" size="small" style="width:120px" @change="recalc(scope.row)" />
          </template>
        </el-table-column>
        <el-table-column prop="subtotal" label="金额" :width="colWidth('subtotal', 120)" align="right" resizable>
          <template #default="scope">{{ fmt(scope.row.subtotal) }}</template>
        </el-table-column>
        <el-table-column label="备注" :min-width="colWidth('备注', 150)" resizable>
          <template #default="scope">
            <el-input v-model="scope.row.remark" size="small" maxlength="200" placeholder="打印到清单备注列" />
          </template>
        </el-table-column>
        <el-table-column label="操作" width="80" align="center">
          <template #default="scope">
            <el-button link type="danger" @click="removeDetail(scope.$index)">删除</el-button>
          </template>
        </el-table-column>
      </el-table>

      <div v-if="lastResult" class="result-box">
        <el-result icon="success" :title="'开单成功：' + lastResult.orderNo"
          :sub-title="'出库单 ' + lastResult.outboundNo + ' · 货已出库 · 总金额 ¥' + fmt(lastResult.totalAmount) + (lastResult.writtenPriceCount > 0 ? ' · 已回写 ' + lastResult.writtenPriceCount + ' 条默认价' : '')">
          <template #extra>
            <el-button type="primary" @click="printBill">打印销货清单</el-button>
            <el-button @click="resetForm">再开一单</el-button>
          </template>
        </el-result>
      </div>
    </el-card>

    <!-- 销货清单打印 -->
    <el-dialog v-model="printOpen" :title="'销货清单 ' + (lastResult ? lastResult.orderNo : '')" :width="printDialogWidth" append-to-body>
      <div id="sale-bill-print" class="bill">
        <div class="bill-title">销 货 清 单</div>
        <div class="bill-meta-row">
          <span>单据编号：{{ printData.orderNo }}</span>
          <span>录单日期：{{ printData.date }}</span>
        </div>
        <div class="bill-meta-row">
          <span class="w40">客户名称：{{ printData.customerName }}</span>
          <span class="w30">联系人：{{ printData.contactName || '' }}</span>
          <span class="w30">联系电话：{{ printData.contactPhone || '' }}</span>
        </div>
        <table class="bill-table">
          <thead><tr><th>序号</th><th>商品名称</th><th>规格</th><th>单位</th><th>数量</th><th>单价</th><th>金额</th><th :style="{ width: remarkColWidth }">备注</th></tr></thead>
          <tbody>
            <tr v-for="(it, idx) in printData.items" :key="idx">
              <td style="text-align:center">{{ idx + 1 }}</td>
              <td>{{ it.materialName }}</td>
              <td>{{ it.specModel }}</td>
              <td style="text-align:center">{{ unitLabel(it.unit) }}</td>
              <td style="text-align:right">{{ it.quantity }}</td>
              <td style="text-align:right">{{ fmt(it.unitPrice) }}</td>
              <td style="text-align:right">{{ fmt(it.subtotal) }}</td>
              <td class="remark-cell">{{ it.remark }}</td>
            </tr>
          </tbody>
          <tfoot><tr><td colspan="8">小计：{{ fmt(printData.totalAmount) }}　　总计大写：{{ toChineseNumber(printData.totalAmount) }}</td></tr></tfoot>
        </table>
        <div class="bill-footer-row">
          <span>制单人：{{ printData.operName }}</span>
          <span>业务员：{{ printData.businessName || '—' }}</span>
          <span>收货人签字：{{ printData.receiverName ? printData.receiverName + '　' : '' }}＿＿＿＿＿＿</span>
          <span>打印日期：{{ printData.date }}</span>
        </div>
        <div class="bill-bank">
          <div class="bank-row">
            <span>公司地址：曲靖市陆良县青山工业园区</span>
            <span>公司电话：0874-6992723</span>
            <span>业务：赵治强 13988925569</span>
          </div>
          <div class="bank-lead">往来款项必须汇至以下全称银行账户：</div>
          <div class="bank-line"><span class="c1">中国工商银行陆良支行</span><span class="c2">云南滇味鲜调味品有限公司</span><span class="c3">250506400920006852</span></div>
          <div class="bank-line"><span class="c1">云南农村信用社（陆良县农村信用社）</span><span class="c2">赵树明</span><span class="c3">6231900022511384307</span></div>
        </div>
      </div>
      <template #footer>
        <el-button type="primary" @click="doPrint">打 印</el-button>
        <el-button @click="printOpen = false">关 闭</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup name="MkSaleBilling">
import { dictValueByLabel } from '@/utils/dict'
import { createBilling, getDefaultPrice, listProductMaterials, listWarehouses } from '@/api/mk/saleBilling'
import { listCustomer, getCustomerRelations } from '@/api/mk/customer'
import { listShipment } from '@/api/mk/shipment'
import { useColumnResize } from '@/composables/useColumnResize'
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('mk_saleBilling_index')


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

const form = reactive({ customerId: undefined, warehouseId: undefined, settleType: '0', items: [] })
const rules = {
  customerId: [{ required: true, message: '请选择客户', trigger: 'change' }],
  warehouseId: [{ required: true, message: '请选择发货仓库', trigger: 'change' }]
}

const customerOptions = ref([])
const custLoading = ref(false)
/** 当前客户的主要联系人（销货清单打印头部用） */
const customerContact = ref({ name: '', phone: '' })

/** 备注列宽自适应：无备注保持窄列，备注越长列越宽，超长自动换行 */
const remarkMaxLen = computed(() => (printData.value.items || []).reduce((m, i) => Math.max(m, (i.remark || '').length), 0))
const remarkColWidth = computed(() => {
  const n = remarkMaxLen.value
  if (!n) return '10%'
  if (n <= 8) return '14%'
  if (n <= 16) return '22%'
  if (n <= 30) return '28%'
  return '32%'
})
const printDialogWidth = computed(() => (remarkMaxLen.value > 8 ? '960px' : '800px'))
const warehouseOptions = ref([])
const goodsOptions = ref([])
const goodsLoading = ref(false)
const pickMaterialId = ref(undefined)
const submitting = ref(false)
const lastResult = ref(null)
const printOpen = ref(false)
const printData = ref({})

function searchCustomers(kw) {
  if (!kw) return
  custLoading.value = true
  listCustomer({ pageNum: 1, pageSize: 20, customerName: kw }).then(res => {
    customerOptions.value = res.rows || []
    custLoading.value = false
  }).catch(() => { custLoading.value = false })
}

/** 选客户后带出该客户的主要联系人及联系电话（销货清单打印用） */
function loadCustomerContact(customerId) {
  customerContact.value = { name: '', phone: '' }
  if (!customerId) return
  getCustomerRelations(customerId).then(res => {
    const contacts = (res.data && res.data.contacts) || []
    const c = contacts.find(x => x.isPrimary === '1') || contacts.find(x => x.isKey === '1') || contacts[0]
    if (c) {
      customerContact.value = { name: c.name || '', phone: c.phone || '' }
    } else {
      // 无联系人档案时回退客户档案手机号（个人客户）
      const cust = customerOptions.value.find(x => x.customerId === customerId)
      if (cust && cust.contactPhone) customerContact.value.phone = cust.contactPhone
    }
  }).catch(() => {})
}

function onCustomerChange(customerId) {
  // 切换客户后清空明细重新带价，避免带错价格
  form.items = []
  loadCustomerContact(customerId)
}

function searchGoods(kw) {
  if (!kw) return
  goodsLoading.value = true
  listProductMaterials({ pageNum: 1, pageSize: 20, materialName: kw, materialType: finishedTypeValue.value, status: '0' }).then(res => {
    goodsOptions.value = res.rows || []
    goodsLoading.value = false
  }).catch(() => { goodsLoading.value = false })
}

/** 选商品加入明细，自动带出该客户默认价 */
function addDetail(materialId) {
  if (!materialId) return
  if (form.items.some(i => i.materialId === materialId)) {
    proxy.$modal.msgWarning('该商品已在明细中')
    pickMaterialId.value = undefined
    return
  }
  const g = goodsOptions.value.find(x => x.materialId === materialId)
  if (!g) return
  getDefaultPrice(form.customerId, materialId).then(res => {
    const dp = res.data && res.data.defaultPrice != null ? Number(res.data.defaultPrice) : null
    form.items.push({
      materialId,
      materialCode: g.materialCode,
      materialName: g.materialName,
      specModel: g.specModel,
      unit: g.unit,
      auxUnit: g.auxUnit || null,
      auxRate: g.auxRate != null ? Number(g.auxRate) : null,
      auxQuantity: undefined,
      quantity: 1,
      // 取价链路：客户专属价 -> 商品默认售价 -> 成本价 -> 0
      unitPrice: dp != null ? dp : (g.salePrice != null ? Number(g.salePrice) : (g.costPrice != null ? Number(g.costPrice) : 0)),
      subtotal: 0
    })
    recalc(form.items[form.items.length - 1])
    pickMaterialId.value = undefined
  })
}

function recalc(row) {
  row.subtotal = (row.unitPrice || 0) * (row.quantity || 0)
}

/** 按基本单位数量修改时，联动回显辅助单位数量 */
function onBaseQtyChange(row) {
  if (row.auxUnit && row.auxRate) {
    row.auxQuantity = row.quantity != null ? Number((row.quantity / row.auxRate).toFixed(2)) : undefined
  }
  recalc(row)
}

/** 按辅助单位数量录入时，自动折算基本单位数量（1辅助单位 = auxRate × 基本单位） */
function onAuxQtyChange(row) {
  if (row.auxUnit && row.auxRate) {
    row.quantity = row.auxQuantity != null ? Number((row.auxQuantity * row.auxRate).toFixed(2)) : undefined
  }
  recalc(row)
}

function removeDetail(idx) {
  form.items.splice(idx, 1)
}

function getSummary({ columns, data }) {
  const sums = []
  columns.forEach((col, i) => {
    if (i === 0) { sums[i] = '合计'; return }
    if (col.property === 'subtotal') {
      sums[i] = fmt(data.reduce((s, r) => s + (r.subtotal || 0), 0))
    } else { sums[i] = '' }
  })
  return sums
}

function fmt(v) {
  return v != null ? Number(v).toFixed(2) : '0.00'
}

function handleSubmit() {
  proxy.$refs['formRef'].validate(valid => {
    if (!valid) return
    if (form.items.length === 0) {
      proxy.$modal.msgWarning('请先添加商品明细')
      return
    }
    const invalidIndex = form.items.findIndex(i => i.quantity == null || i.quantity === '' || i.unitPrice == null || i.unitPrice === '')
    if (invalidIndex > -1) { proxy.$modal.msgWarning('第 ' + (invalidIndex + 1) + ' 行明细请填写数量与单价'); return }
    submitting.value = true
    createBilling({
      customerId: form.customerId,
      warehouseId: form.warehouseId,
      settleType: form.settleType,
      items: form.items.map(i => ({ materialId: i.materialId, quantity: i.quantity, unitPrice: i.unitPrice, remark: i.remark || null }))
    }).then(res => {
      lastResult.value = res.data
      submitting.value = false
    }).catch(() => { submitting.value = false })
  })
}

function printBill() {
  const cust = customerOptions.value.find(c => c.customerId === form.customerId)
  printData.value = {
    orderNo: lastResult.value.orderNo,
    date: new Date().toLocaleDateString('zh-CN').replace(/\//g, '-'),
    customerName: cust ? cust.customerName : '',
    contactName: customerContact.value.name,
    contactPhone: customerContact.value.phone,
    items: form.items,
    totalAmount: lastResult.value.totalAmount,
    operName: proxy.$store.state.user.name || '',
    // 业务员取客户的销售负责人
    businessName: cust ? (cust.userName || '') : '',
    // 收货人签字取发货单的收货人
    receiverName: ''
  }
  printOpen.value = true
  if (lastResult.value.orderId) {
    listShipment({ pageNum: 1, pageSize: 1, orderId: lastResult.value.orderId }).then(res => {
      const s = (res.rows || [])[0]
      printData.value.receiverName = s && s.receiverName ? s.receiverName : ''
    }).catch(() => {})
  }
}

function doPrint() {
  const el = document.getElementById('sale-bill-print')
  if (!el) return
  const w = window.open('', '_blank')
  w.document.write('<html><head><title>销货清单</title><style>body{font-family:"Microsoft YaHei",sans-serif;padding:24px}.bill-title{text-align:center;font-size:22px;font-weight:bold;letter-spacing:6px;margin-bottom:16px}.bill-meta{font-size:14px;line-height:2;margin-bottom:8px}.bill-meta-row{font-size:14px;line-height:2.2;display:flex;align-items:baseline}.bill-meta-row span{margin-right:24px;white-space:nowrap}.bill-meta-row .w40{width:40%;min-width:240px;margin-right:0}.bill-meta-row .w30{width:30%;min-width:180px;margin-right:0}.bill-table{width:100%;border-collapse:collapse;font-size:14px}.bill-table th,.bill-table td{border:1px solid #444;padding:6px 10px}.bill-table th{background:#f0f0f0}.bill-table .remark-cell{word-break:break-all;line-height:1.6}tfoot td{font-weight:bold}.bill-footer{font-size:13px;margin-top:14px}.bill-footer-row{font-size:13px;margin-top:14px;display:flex;justify-content:space-between}.bill-bank{font-size:13px;margin-top:10px;border-top:1px solid #444;padding-top:8px}.bank-row{display:flex;margin-bottom:6px}.bank-row span:nth-child(1){width:40%}.bank-row span:nth-child(2){width:30%}.bank-row span:nth-child(3){width:30%;text-align:right}.bank-lead{margin:4px 0}.bank-line{display:flex;margin:2px 0}.bank-line .c1{width:40%}.bank-line .c2{width:30%;text-align:center}.bank-line .c3{width:30%;text-align:right}</style></head><body>' + el.innerHTML + '</body></html>')
  w.document.close()
  w.print()
}

function resetForm() {
  form.customerId = undefined
  form.warehouseId = form.warehouseId
  form.items = []
  customerContact.value = { name: '', phone: '' }
  lastResult.value = null
}

listWarehouses({ pageNum: 1, pageSize: 99, status: '0' }).then(res => { warehouseOptions.value = res.rows || res.data || [] })
</script>

<style scoped>
/* 必填标识（红色星号） */
.req-mark { color: #f56c6c; font-style: normal; margin-left: 2px; font-weight: 600; }
.panel-header { display: flex; justify-content: space-between; align-items: center; }
.tip { font-size: 12px; color: #999; font-weight: normal; }
.add-row { display: flex; align-items: center; gap: 12px; margin-top: 8px; }
.mono { font-family: Consolas, monospace; }
.result-box { margin-top: 16px; }
.bill-title { text-align: center; font-size: 22px; font-weight: bold; letter-spacing: 6px; margin-bottom: 16px; }
.bill-meta { font-size: 14px; line-height: 2; margin-bottom: 8px; }
.bill-meta-row { font-size: 14px; line-height: 2.2; display: flex; align-items: baseline; }
.bill-meta-row span { margin-right: 24px; white-space: nowrap; }
.bill-meta-row .w40 { width: 40%; min-width: 240px; margin-right: 0; }
.bill-meta-row .w30 { width: 30%; min-width: 180px; margin-right: 0; }
.bill-table { width: 100%; border-collapse: collapse; font-size: 14px; }
.bill-table th, .bill-table td { border: 1px solid #444; padding: 6px 10px; }
.bill-table th { background: #f0f0f0; text-align: center; }
.bill-table .remark-cell { word-break: break-all; line-height: 1.6; }
.bill-table tfoot td { font-weight: bold; }
.bill-footer { font-size: 13px; margin-top: 14px; }
.bill-footer-row { font-size: 13px; margin-top: 14px; display: flex; justify-content: space-between; }
.bill-bank { font-size: 13px; margin-top: 10px; border-top: 1px solid #444; padding-top: 8px; }
.bank-row { display: flex; margin-bottom: 6px; }
.bank-row span:nth-child(1) { width: 40%; }
.bank-row span:nth-child(2) { width: 30%; }
.bank-row span:nth-child(3) { width: 30%; text-align: right; }
.bank-lead { margin: 4px 0; }
.bank-line { display: flex; margin: 2px 0; }
.bank-line .c1 { width: 40%; }
.bank-line .c2 { width: 30%; text-align: center; }
.bank-line .c3 { width: 30%; text-align: right; }
</style>
