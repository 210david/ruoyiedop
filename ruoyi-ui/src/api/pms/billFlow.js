import request from '@/utils/request'

// 采购经营流水报表（仅采购业务）
export function flowList(query) {
  return request({ url: '/pms/billFlow/list', method: 'get', params: query })
}
export function supplierFlow(supplierId, query) {
  return request({ url: '/pms/billFlow/supplier/' + supplierId, method: 'get', params: query })
}
