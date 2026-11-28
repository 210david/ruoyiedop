import request from '@/utils/request'

// 查询销售换货列表
export function listExchange(query) {
  return request({ url: '/mk/exchange/list', method: 'get', params: query })
}
// 查询销售换货详细
export function getExchange(exchangeId) {
  return request({ url: '/mk/exchange/' + exchangeId, method: 'get' })
}
// 新增销售换货
export function addExchange(data) {
  return request({ url: '/mk/exchange', method: 'post', data: data })
}
// 修改销售换货
export function updateExchange(data) {
  return request({ url: '/mk/exchange', method: 'put', data: data })
}
// 删除销售换货
export function delExchange(exchangeIds) {
  return request({ url: '/mk/exchange/' + exchangeIds, method: 'delete' })
}
// 审批（status: 1批准 / 2驳回）
export function approveExchange(exchangeId, data) {
  return request({ url: '/mk/exchange/approve/' + exchangeId, method: 'put', data: data })
}
// 完成换货
export function finishExchange(exchangeId) {
  return request({ url: '/mk/exchange/finish/' + exchangeId, method: 'put' })
}
