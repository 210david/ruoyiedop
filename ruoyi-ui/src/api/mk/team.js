import request from '@/utils/request'

// 查询销售团队列表
export function listTeam(query) {
  return request({ url: '/mk/team/list', method: 'get', params: query })
}
// 查询销售团队详细（含成员）
export function getTeam(teamId) {
  return request({ url: '/mk/team/' + teamId, method: 'get' })
}
// 新增销售团队
export function addTeam(data) {
  return request({ url: '/mk/team', method: 'post', data: data })
}
// 修改销售团队
export function updateTeam(data) {
  return request({ url: '/mk/team', method: 'put', data: data })
}
// 删除销售团队
export function delTeam(teamIds) {
  return request({ url: '/mk/team/' + teamIds, method: 'delete' })
}
