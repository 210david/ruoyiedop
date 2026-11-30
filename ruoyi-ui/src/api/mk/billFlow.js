import request from '@/utils/request'

// 经营流水报表
export function flowList(query) {
  return request({ url: '/mk/billFlow/list', method: 'get', params: query })
}
export function customerFlow(customerId, query) {
  return request({ url: '/mk/billFlow/customer/' + customerId, method: 'get', params: query })
}
export function supplierFlow(supplierId, query) {
  return request({ url: '/mk/billFlow/supplier/' + supplierId, method: 'get', params: query })
}
export function listCustomers(query) {
  return request({ url: '/mk/customer/list', method: 'get', params: query })
}
