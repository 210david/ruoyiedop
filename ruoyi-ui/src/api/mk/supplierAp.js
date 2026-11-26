import request from '@/utils/request'

// 供应商应付台账与付款管理
export function apBalance(supplierName) {
  return request({ url: '/mk/supplierAp/balance', method: 'get', params: { supplierName } })
}
export function apDetail(supplierId) {
  return request({ url: '/mk/supplierAp/detail/' + supplierId, method: 'get' })
}
export function unpaidPurchases(supplierId) {
  return request({ url: '/mk/supplierAp/unpaid/' + supplierId, method: 'get' })
}
export function paymentList(supplierId) {
  return request({ url: '/mk/supplierAp/payments', method: 'get', params: { supplierId } })
}
export function registerPayment(data) {
  return request({ url: '/mk/supplierAp/payment', method: 'post', data })
}
