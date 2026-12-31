import request from '@/utils/request'

// 查询工艺档案列表
export function listCraft(query) {
  return request({ url: '/pdm/craft/list', method: 'get', params: query })
}

// 查询工艺档案详情（含加工参数与操作规范明细）
export function getCraft(craftId) {
  return request({ url: '/pdm/craft/' + craftId, method: 'get' })
}

// 按产品编码查询生效工艺（工单引用入口）
export function getEffectiveCraft(productCode) {
  return request({ url: '/pdm/craft/effective/' + productCode, method: 'get' })
}

// 新增工艺档案
export function addCraft(data) {
  return request({ url: '/pdm/craft', method: 'post', data: data })
}

// 修改工艺档案
export function updateCraft(data) {
  return request({ url: '/pdm/craft', method: 'put', data: data })
}

// 工艺发布（版本生效，车间/工单可引用）
export function publishCraft(craftId, remark) {
  return request({ url: '/pdm/craft/publish/' + craftId, method: 'put', data: { publishRemark: remark } })
}

// 停用工艺（生命周期终止动作，不走变更单）
export function disableCraft(craftId, remark) {
  return request({ url: '/pdm/craft/disable/' + craftId, method: 'put', data: { remark } })
}

// 恢复工艺（已停用 → 已发布）
export function enableCraft(craftId) {
  return request({ url: '/pdm/craft/enable/' + craftId, method: 'put' })
}

// 删除工艺档案
export function delCraft(craftIds) {
  return request({ url: '/pdm/craft/' + craftIds, method: 'delete' })
}
