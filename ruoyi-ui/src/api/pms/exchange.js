import request from '@/utils/request'

// 查询采购换货列表
export function listExchange(query) {
  return request({ url: '/pms/exchange/list', method: 'get', params: query })
}
// 查询采购换货详细
export function getExchange(exchangeId) {
  return request({ url: '/pms/exchange/' + exchangeId, method: 'get' })
}
// 新增采购换货
export function addExchange(data) {
  return request({ url: '/pms/exchange', method: 'post', data: data })
}
// 修改采购换货
export function updateExchange(data) {
  return request({ url: '/pms/exchange', method: 'put', data: data })
}
// 删除采购换货
export function delExchange(exchangeIds) {
  return request({ url: '/pms/exchange/' + exchangeIds, method: 'delete' })
}
// 审批（status: 1批准 / 2驳回）
export function approveExchange(exchangeId, data) {
  return request({ url: '/pms/exchange/approve/' + exchangeId, method: 'put', data: data })
}
// 完成换货
export function finishExchange(exchangeId) {
  return request({ url: '/pms/exchange/finish/' + exchangeId, method: 'put' })
}
