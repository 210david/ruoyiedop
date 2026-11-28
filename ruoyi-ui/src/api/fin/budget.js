import request from '@/utils/request'

// ==================== 财务预算管理 ====================

// 查询预算列表（含执行数）
export function listBudget(query) {
  return request({
    url: '/fin/budget/list',
    method: 'get',
    params: query
  })
}

// 查询预算详情
export function getBudget(budgetId) {
  return request({
    url: '/fin/budget/' + budgetId,
    method: 'get'
  })
}

// 新增预算
export function addBudget(data) {
  return request({
    url: '/fin/budget',
    method: 'post',
    data: data
  })
}

// 修改预算
export function updateBudget(data) {
  return request({
    url: '/fin/budget',
    method: 'put',
    data: data
  })
}

// 删除预算
export function delBudget(budgetId) {
  return request({
    url: '/fin/budget/' + budgetId,
    method: 'delete'
  })
}
