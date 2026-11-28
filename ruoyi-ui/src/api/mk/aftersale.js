import request from '@/utils/request'

// 查询售后列表
export function listAftersale(query) {
  return request({ url: '/mk/aftersale/list', method: 'get', params: query })
}
// 查询售后详细
export function getAftersale(aftersaleId) {
  return request({ url: '/mk/aftersale/' + aftersaleId, method: 'get' })
}
// 新增售后
export function addAftersale(data) {
  return request({ url: '/mk/aftersale', method: 'post', data: data })
}
// 修改售后
export function updateAftersale(data) {
  return request({ url: '/mk/aftersale', method: 'put', data: data })
}
// 删除售后
export function delAftersale(aftersaleIds) {
  return request({ url: '/mk/aftersale/' + aftersaleIds, method: 'delete' })
}
// 受理（已登记 → 处理中）
export function acceptAftersale(aftersaleId) {
  return request({ url: '/mk/aftersale/accept/' + aftersaleId, method: 'put' })
}
// 完成处理（处理中 → 待确认）
export function completeAftersale(data) {
  return request({ url: '/mk/aftersale/complete', method: 'put', data: data })
}
// 关闭（待确认 → 已关闭）
export function closeAftersale(aftersaleId) {
  return request({ url: '/mk/aftersale/close/' + aftersaleId, method: 'put' })
}
