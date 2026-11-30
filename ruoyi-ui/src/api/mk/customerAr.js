import request from '@/utils/request'

// 客户应收台账与收款流水统计（纯统计，收款登记见营销管理收款管理）
export function arBalance(query) {
  return request({ url: '/mk/customerAr/balance', method: 'get', params: query })
}
export function arDetail(customerId) {
  return request({ url: '/mk/customerAr/detail/' + customerId, method: 'get' })
}
export function receiptList(customerId) {
  return request({ url: '/mk/customerAr/payments', method: 'get', params: { customerId } })
}
