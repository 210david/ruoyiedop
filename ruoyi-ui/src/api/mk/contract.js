import request from '@/utils/request'

// 查询合同列表
export function listContract(query, config = {}) {
  return request({
    url: '/mk/contract/list',
    method: 'get',
    params: query,
    ...config
  })
}

// 查询合同详细
export function getContract(contractId) {
  return request({
    url: '/mk/contract/' + contractId,
    method: 'get'
  })
}

// 新增合同（返回新合同ID，供表单底部「提交」按钮保存后直接提交审批）
export function addContract(data) {
  return request({
    url: '/mk/contract',
    method: 'post',
    data: data
  })
}

// 修改合同
export function updateContract(data) {
  return request({
    url: '/mk/contract',
    method: 'put',
    data: data
  })
}

// 删除合同
export function delContract(contractId) {
  return request({
    url: '/mk/contract/' + contractId,
    method: 'delete'
  })
}

// 提交审批
export function submitContract(contractId) {
  return request({
    url: '/mk/contract/submit/' + contractId,
    method: 'put'
  })
}

// 审批通过
export function approveContract(contractId, approveOpinion) {
  return request({
    url: '/mk/contract/approve/' + contractId,
    method: 'put',
    params: { approveOpinion }
  })
}

// 审批驳回
export function rejectContract(contractId, approveOpinion) {
  return request({
    url: '/mk/contract/reject/' + contractId,
    method: 'put',
    params: { approveOpinion }
  })
}

// 终止合同
export function terminateContract(contractId, terminateReason) {
  return request({
    url: '/mk/contract/terminate/' + contractId,
    method: 'put',
    params: { terminateReason }
  })
}

// 过期恢复（已过期 -> 已生效），可同时调整到期日或改为长期有效
export function restoreExpiredContract(contractId, restoreReason, newExpireDate, longTerm) {
  return request({
    url: '/mk/contract/restore/' + contractId,
    method: 'put',
    params: { restoreReason, newExpireDate, longTerm }
  })
}

// 合同续签
export function renewContract(contractId, data) {
  return request({
    url: '/mk/contract/renew/' + contractId,
    method: 'post',
    data: data
  })
}

// 查询即将到期合同
export function expiringContracts(days) {
  return request({
    url: '/mk/contract/expiring/' + days,
    method: 'get'
  })
}

// 提交合同变更
export function submitContractChange(data) {
  return request({
    url: '/mk/contract/change',
    method: 'post',
    data: data
  })
}

// 批量提交合同变更
export function submitContractChangeBatch(data) {
  return request({
    url: '/mk/contract/change/batch',
    method: 'post',
    data: data
  })
}

// 查询合同变更记录
export function contractChangeLogs(contractId) {
  return request({
    url: '/mk/contract/change/list/' + contractId,
    method: 'get'
  })
}

// 审批合同变更（单条）
export function approveContractChange(logId, approved, opinion) {
  return request({
    url: '/mk/contract/change/approve/' + logId + '/' + approved,
    method: 'put',
    params: { opinion }
  })
}

// 审批合同变更（按合同ID批量审批）
export function approveContractChangeByContractId(contractId, approved, opinion) {
  return request({
    url: '/mk/contract/change/approve/contract/' + contractId + '/' + approved,
    method: 'put',
    params: { opinion }
  })
}
