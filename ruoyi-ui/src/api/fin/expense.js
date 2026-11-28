import request from '@/utils/request'

// ==================== 费用管理 ====================

// 查询费用单列表
export function listExpense(query) {
  return request({
    url: '/fin/expense/list',
    method: 'get',
    params: query
  })
}

// 费用汇总（与列表筛选口径一致）
export function summaryExpense(query) {
  return request({
    url: '/fin/expense/summary',
    method: 'get',
    params: query
  })
}

// 查询费用单详情
export function getExpense(expenseId) {
  return request({
    url: '/fin/expense/' + expenseId,
    method: 'get'
  })
}

// 新增费用单（编号自动生成）
export function addExpense(data) {
  return request({
    url: '/fin/expense',
    method: 'post',
    data: data
  })
}

// 修改费用单（仅草稿）
export function updateExpense(data) {
  return request({
    url: '/fin/expense',
    method: 'put',
    data: data
  })
}

// 审核（auditStatus: 1通过 0驳回）
export function auditExpense(expenseId, auditStatus, auditRemark) {
  return request({
    url: '/fin/expense/audit/' + expenseId,
    method: 'put',
    params: { auditStatus, auditRemark }
  })
}

// 作废
export function voidExpense(expenseId) {
  return request({
    url: '/fin/expense/void/' + expenseId,
    method: 'put'
  })
}

// 删除费用单
export function delExpense(expenseId) {
  return request({
    url: '/fin/expense/' + expenseId,
    method: 'delete'
  })
}
