import request from '@/utils/request'

// 供应商应付台账与付款流水统计（纯统计，付款登记已移至采购付款管理）
export function apBalance(supplierName) {
  return request({ url: '/mk/supplierAp/balance', method: 'get', params: { supplierName } })
}
export function apDetail(supplierId) {
  return request({ url: '/mk/supplierAp/detail/' + supplierId, method: 'get' })
}
export function paymentList(supplierId) {
  return request({ url: '/mk/supplierAp/payments', method: 'get', params: { supplierId } })
}
