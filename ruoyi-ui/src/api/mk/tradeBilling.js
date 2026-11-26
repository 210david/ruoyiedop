import request from '@/utils/request'

// 退货/换货/进货 一步式
export function createSaleReturn(data) {
  return request({ url: '/mk/tradeBilling/saleReturn', method: 'post', data })
}
// 已通过退货单一键入库（列表操作）
// 退货入库：items=[{itemId, quantity}]，为空则按剩余数量全量入库
export function stockInReturn(returnId, warehouseId, items) {
  return request({ url: '/mk/tradeBilling/saleReturn/stockIn/' + returnId, method: 'post', data: { warehouseId, items } })
}
export function createSaleExchange(data) {
  return request({ url: '/mk/tradeBilling/saleExchange', method: 'post', data })
}
// ===== 销售换货（订单驱动：草稿/提交） =====
export function listExchange(query) {
  return request({ url: '/mk/tradeBilling/saleExchange/list', method: 'get', params: query })
}
export function getExchange(exchangeId) {
  return request({ url: '/mk/tradeBilling/saleExchange/' + exchangeId, method: 'get' })
}
export function saveExchangeDraft(data) {
  return request({ url: '/mk/tradeBilling/saleExchange/draft', method: 'post', data })
}
export function submitExchangeDraft(exchangeId, data) {
  return request({ url: '/mk/tradeBilling/saleExchange/submit/' + exchangeId, method: 'post', data })
}
export function approveExchange(exchangeId, approved, opinion) {
  return request({ url: '/mk/tradeBilling/saleExchange/approve/' + exchangeId + '/' + approved, method: 'put', params: { opinion } })
}
// 已通过换货单一键出入库（列表操作）
export function postExchange(exchangeId) {
  return request({ url: '/mk/tradeBilling/saleExchange/posting/' + exchangeId, method: 'post' })
}
export function deleteExchangeDraft(exchangeId) {
  return request({ url: '/mk/tradeBilling/saleExchange/draft/' + exchangeId, method: 'delete' })
}
export function createPurchaseBilling(data) {
  return request({ url: '/mk/tradeBilling/purchase', method: 'post', data })
}
export function getDefaultPrice(customerId, materialId) {
  return request({ url: '/mk/customerPrice/getDefault', method: 'get', params: { customerId, materialId } })
}
export function listProductMaterials(query) {
  return request({ url: '/wms/material/list', method: 'get', params: query })
}
export function listWarehouses(query) {
  return request({ url: '/wms/warehouse/list', method: 'get', params: query })
}
export function listSuppliers(query) {
  return request({ url: '/wms/supplier/list', method: 'get', params: query })
}
