<template>
  <div class="app-container">
    <el-card shadow="never">
      <template #header>
        <div class="panel-header"><span>单据打印中心</span>
          <span class="tip">输入单据号查询并打印（销货 XS- / 退货 XT- / 换货 XSH- / 进货 JH-）</span></div>
      </template>

      <div class="filter-bar">
        <el-input v-model="billNo" placeholder="输入单据编号" clearable style="width:260px" @keyup.enter="doSearch" />
        <el-button type="primary" icon="Search" @click="doSearch">查询</el-button>
      </div>

      <!-- 销货清单（1:1 对照管家婆销货清单） -->
      <div v-if="bill && bill.type === 'xs'" id="print-area" class="bill">
        <div class="bill-title">销 货 清 单</div>
        <div class="bill-meta">
          <span>单据编号：{{ bill.billNo }}</span><span>录单日期：{{ bill.date }}</span>
          <span>发货仓库：{{ bill.warehouseName || '-' }}</span>
        </div>
        <div class="bill-meta">
          <span>客户名称：{{ bill.partner }}</span>
          <span>联系人：{{ bill.contactPerson || '-' }}</span>
          <span>联系电话：{{ bill.contactPhone || '-' }}</span>
        </div>
        <table class="bill-table">
          <thead><tr><th>序号</th><th>商品名称</th><th>规格</th><th>单位</th><th>数量</th><th>单价</th><th>金额</th><th>备注</th></tr></thead>
          <tbody><tr v-for="(it, i) in bill.items" :key="i"><td style="text-align:center">{{ i + 1 }}</td><td>{{ it.name }}</td><td>{{ it.spec }}</td><td style="text-align:center">{{ unitLabel(it.unit) }}</td><td style="text-align:right">{{ it.qty }}</td><td style="text-align:right">{{ fmt(it.price) }}</td><td style="text-align:right">{{ fmt(it.subtotal) }}</td><td>{{ it.remark || '' }}</td></tr></tbody>
          <tfoot>
            <tr><td colspan="6" style="text-align:right">本页小计</td><td style="text-align:right">{{ fmt(bill.pageSubtotal) }}</td><td></td></tr>
            <tr><td colspan="6" style="text-align:right">优惠金额</td><td style="text-align:right">{{ fmt(bill.discountAmount) }}</td><td></td></tr>
            <tr><td colspan="8">应收金额（总计大写）：{{ bill.amountCN }}（￥{{ fmt(bill.totalAmount) }}）</td></tr>
          </tfoot>
        </table>
        <div class="bill-footer">制单人：{{ bill.operName }}　　经办人：＿＿＿＿＿＿　　业务员：{{ bill.salesman || '＿＿＿＿＿＿' }}　　收货人签字：＿＿＿＿＿＿</div>
        <div class="bill-company">公司地址：{{ companyInfo.address || '＿＿＿＿＿＿' }}　　公司电话：{{ companyInfo.phone || '＿＿＿＿＿＿' }}　　收款账户：{{ companyInfo.bank || '＿＿＿＿＿＿' }}　　打印日期：{{ today }}</div>
      </div>

      <!-- 退货单 -->
      <div v-if="bill && bill.type === 'xt'" id="print-area" class="bill">
        <div class="bill-title">销 售 退 货 单</div>
        <div class="bill-meta"><span>单据编号：{{ bill.billNo }}</span><span>录单日期：{{ bill.date }}</span><span>退货单位：{{ bill.partner }}</span><span>摘要：{{ bill.reason }}</span></div>
        <table class="bill-table">
          <thead><tr><th>序号</th><th>商品/费用</th><th>数量</th><th>单价</th><th>金额</th></tr></thead>
          <tbody><tr v-for="(it, i) in bill.items" :key="i"><td style="text-align:center">{{ i + 1 }}</td><td>{{ it.name }}</td><td style="text-align:right">{{ it.qty }}</td><td style="text-align:right">{{ fmt(it.price) }}</td><td style="text-align:right">{{ fmt(it.subtotal) }}</td></tr></tbody>
          <tfoot><tr><td colspan="5">总计大写：{{ bill.amountCN }}</td></tr></tfoot>
        </table>
        <div class="bill-footer">制单人：{{ bill.operName }}　　经办人：＿＿＿＿＿＿　　打印日期：{{ today }}</div>
      </div>

      <!-- 换货单 -->
      <div v-if="bill && bill.type === 'xsh'" id="print-area" class="bill">
        <div class="bill-title">销 售 换 货 单</div>
        <div class="bill-meta"><span>单据编号：{{ bill.billNo }}</span><span>录单日期：{{ bill.date }}</span><span>客户名称：{{ bill.partner }}</span><span>摘要：{{ bill.reason }}</span></div>
        <table class="bill-table">
          <thead><tr><th>类别</th><th>商品名称</th><th>数量</th><th>单价</th><th>金额</th></tr></thead>
          <tbody><tr v-for="(it, i) in bill.items" :key="i"><td style="text-align:center">{{ it.direction === '0' ? '换出' : '换入' }}</td><td>{{ it.name }}</td><td style="text-align:right">{{ it.qty }}</td><td style="text-align:right">{{ fmt(it.price) }}</td><td style="text-align:right">{{ fmt(it.subtotal) }}</td></tr></tbody>
          <tfoot><tr><td colspan="5">换货差额：{{ fmt(bill.diff) }}　　总计大写：{{ bill.amountCN }}</td></tr></tfoot>
        </table>
        <div class="bill-footer">制单人：{{ bill.operName }}　　经办人：＿＿＿＿＿＿　　打印日期：{{ today }}</div>
      </div>

      <!-- 进货单 -->
      <div v-if="bill && bill.type === 'jh'" id="print-area" class="bill">
        <div class="bill-title">进 货 单</div>
        <div class="bill-meta"><span>单据编号：{{ bill.billNo }}</span><span>录单日期：{{ bill.date }}</span><span>供货单位：{{ bill.partner }}</span><span>收货仓库：{{ bill.warehouseName || '-' }}</span></div>
        <table class="bill-table">
          <thead><tr><th>序号</th><th>商品名称</th><th>规格</th><th>单位</th><th>数量</th><th>单价</th><th>金额</th><th>备注</th></tr></thead>
          <tbody><tr v-for="(it, i) in bill.items" :key="i"><td style="text-align:center">{{ i + 1 }}</td><td>{{ it.name }}</td><td>{{ it.spec }}</td><td style="text-align:center">{{ unitLabel(it.unit) }}</td><td style="text-align:right">{{ it.qty }}</td><td style="text-align:right">{{ fmt(it.price) }}</td><td style="text-align:right">{{ fmt(it.subtotal) }}</td><td>{{ it.remark || '' }}</td></tr></tbody>
          <tfoot><tr><td colspan="8">总计大写：{{ bill.amountCN }}　　付款账户：{{ bill.payAccount || '-' }}　　付款金额：{{ fmt(bill.payAmount) }}　　优惠金额：{{ fmt(bill.discountAmount) }}</td></tr></tfoot>
        </table>
        <div class="bill-footer">制单人：{{ bill.operName }}　　经手人：＿＿＿＿＿＿　　打印日期：{{ today }}</div>
      </div>

      <div v-if="bill" style="margin-top:16px">
        <el-button type="primary" @click="doPrint">打 印</el-button>
      </div>
    </el-card>
  </div>
</template>

<script setup name="MkBillPrint">
import request from '@/utils/request'
import { getConfigKey } from '@/api/system/config'
import { dictLabel } from '@/utils/dict'

const { proxy } = getCurrentInstance()
const { wms_unit } = proxy.useDict('wms_unit')
const unitLabel = value => dictLabel(wms_unit, value)
const billNo = ref('')
const bill = ref(null)
const today = new Date().toLocaleDateString('zh-CN').replace(/\//g, '-')

// 公司页脚信息（系统参数设置可维护：print.company.address / print.company.phone / print.company.bank）
const companyInfo = ref({ address: '', phone: '', bank: '' })
function loadCompanyInfo() {
  getConfigKey('print.company.address').then(res => { companyInfo.value.address = res.msg || '' }).catch(() => {})
  getConfigKey('print.company.phone').then(res => { companyInfo.value.phone = res.msg || '' }).catch(() => {})
  getConfigKey('print.company.bank').then(res => { companyInfo.value.bank = res.msg || '' }).catch(() => {})
}
loadCompanyInfo()

function fmt(v) { return v != null ? Number(v).toFixed(2) : '-' }

const CN_NUMS = ['零','壹','贰','叁','肆','伍','陆','柒','捌','玖']
function toCN(num) {
  const n = Number(num || 0)
  if (n === 0) return '零元整'
  const intPart = Math.floor(n); const dec = Math.round((n - intPart) * 100)
  const units = ['','拾','佰','仟','万','拾','佰','仟','亿']
  let s = '', intStr = String(intPart)
  if (intPart > 0) {
    for (let i = 0; i < intStr.length; i++) {
      const d = Number(intStr[i]); const u = units[intStr.length - 1 - i]
      if (d !== 0) { s += CN_NUMS[d] + u } else if (!s.endsWith('零')) { s += '零' }
    }
    s = s.replace(/零+$/, '') + '元'
  }
  if (dec === 0) { s += '整' } else {
    const j = Math.floor(dec / 10), f = dec % 10
    if (j > 0) s += CN_NUMS[j] + '角'
    if (f > 0) s += CN_NUMS[f] + '分'
  }
  return s
}

/** 按客户名称查联系人/电话 */
async function fetchCustomerContact(customerName) {
  if (!customerName) return {}
  try {
    const res = await request({ url: '/mk/customer/list', method: 'get', params: { customerName, pageNum: 1, pageSize: 1 } })
    const c = (res.rows || [])[0]
    return c ? { contactPerson: c.contactPerson, contactPhone: c.contactPhone } : {}
  } catch (e) { return {} }
}

/** 按订单号从出库单 remark 查发货仓库名 */
async function fetchOutboundWarehouse(orderNo) {
  if (!orderNo) return null
  try {
    const res = await request({ url: '/wms/outbound/list', method: 'get', params: { remark: orderNo, pageNum: 1, pageSize: 1 } })
    const o = (res.rows || [])[0]
    return o ? (o.warehouseName || null) : null
  } catch (e) { return null }
}

async function doSearch() {
  const no = (billNo.value || '').trim()
  if (!no) { proxy.$modal.msgWarning('请输入单据编号'); return }
  if (no.startsWith('XS-')) {
    const res = await request({ url: '/mk/order/list', method: 'get', params: { orderNo: no, pageNum: 1, pageSize: 1 } })
    const o = (res.rows || [])[0]
    if (!o) { proxy.$modal.msgError('未找到单据'); return }
    const detail = await request({ url: '/mk/order/' + o.orderId, method: 'get' })
    const items = (detail.data.itemList || detail.itemList || []).map(i => ({ name: i.productName, spec: i.productSpec, unit: i.unit, qty: i.quantity, price: i.unitPrice, subtotal: i.subtotal, remark: i.remark }))
    const pageSubtotal = items.reduce((sum, it) => sum + Number(it.subtotal || 0), 0)
    const [contact, warehouseName] = await Promise.all([fetchCustomerContact(o.customerName), fetchOutboundWarehouse(o.orderNo)])
    bill.value = { type: 'xs', billNo: o.orderNo, date: (o.createTime || '').substring(0, 10), partner: o.customerName, items, pageSubtotal, discountAmount: null, totalAmount: o.orderAmount, amountCN: toCN(o.orderAmount), operName: o.createBy, salesman: o.userName, warehouseName, contactPerson: contact.contactPerson, contactPhone: contact.contactPhone }
  } else if (no.startsWith('XT-')) {
    const detail = await request({ url: '/mk/tradeBilling/saleReturn/detail', method: 'get', params: { returnNo: no } })
    const d = detail.data || {}
    bill.value = { type: 'xt', billNo: d.returnNo, date: (d.createTime || '').substring(0, 10), partner: d.customerName, reason: d.returnReason, items: parseItems(d.itemsJson), amountCN: toCN(d.returnAmount), operName: d.createBy }
  } else if (no.startsWith('XSH-')) {
    const detail = await request({ url: '/mk/tradeBilling/saleExchange/detail', method: 'get', params: { exchangeNo: no } })
    const d = detail.data || {}
    bill.value = { type: 'xsh', billNo: d.exchangeNo, date: (d.createTime || '').substring(0, 10), partner: d.customerName, reason: d.summary, items: parseItems(d.itemsJson), diff: d.diffAmount, amountCN: toCN(d.diffAmount), operName: d.createBy }
  } else if (no.startsWith('JH-')) {
    const detail = await request({ url: '/mk/tradeBilling/purchase/detail', method: 'get', params: { billNo: no } })
    const d = detail.data || {}
    bill.value = { type: 'jh', billNo: d.billNo, date: (d.createTime || '').substring(0, 10), partner: d.supplierName, items: parseItems(d.itemsJson), amountCN: toCN(d.totalAmount), payAccount: d.payAccount, payAmount: d.payAmount, discountAmount: d.discountAmount, warehouseName: d.warehouseName, operName: d.createBy }
  } else {
    proxy.$modal.msgWarning('单据编号需以 XS-/XT-/XSH-/JH- 开头')
  }
}

function parseItems(json) {
  if (!json) return []
  try { return JSON.parse(json) } catch (e) { return [] }
}

function doPrint() {
  const el = document.getElementById('print-area')
  if (!el) return
  const w = window.open('', '_blank')
  w.document.write('<html><head><title>单据打印</title><style>body{font-family:"Microsoft YaHei",sans-serif;padding:24px}.bill-title{text-align:center;font-size:22px;font-weight:bold;letter-spacing:6px;margin-bottom:16px}.bill-meta{font-size:14px;line-height:2;margin-bottom:8px}.bill-meta span{margin-right:24px}.bill-table{width:100%;border-collapse:collapse;font-size:14px}.bill-table th,.bill-table td{border:1px solid #444;padding:6px 10px}.bill-table th{background:#f0f0f0;text-align:center}tfoot td{font-weight:bold}.bill-footer{font-size:13px;margin-top:14px}.bill-company{font-size:12.5px;color:#444;margin-top:8px;border-top:1px solid #999;padding-top:8px}</style></head><body>' + el.innerHTML + '</body></html>')
  w.document.close()
  w.print()
}
</script>

<style scoped>
.panel-header { display: flex; justify-content: space-between; align-items: center; }
.tip { font-size: 12px; color: #999; font-weight: normal; }
.filter-bar { display: flex; gap: 8px; margin-bottom: 14px; }
.bill-title { text-align: center; font-size: 22px; font-weight: bold; letter-spacing: 6px; margin-bottom: 16px; }
.bill-meta { font-size: 14px; line-height: 2; margin-bottom: 8px; }
.bill-meta span { margin-right: 24px; }
.bill-table { width: 100%; border-collapse: collapse; font-size: 14px; }
.bill-table th, .bill-table td { border: 1px solid #444; padding: 6px 10px; }
.bill-table th { background: #f0f0f0; text-align: center; }
.bill-table tfoot td { font-weight: bold; }
.bill-footer { font-size: 13px; margin-top: 14px; }
.bill-company { font-size: 12.5px; color: #444; margin-top: 8px; border-top: 1px solid #999; padding-top: 8px; }
</style>
