import request from '@/utils/request'

// ==================== 应付信息 ====================

// 查询应付信息列表
export function listPaymentPlan(query) {
  return request({
    url: '/pms/payment/list',
    method: 'get',
    params: query
  })
}

// 应付信息统计
export function paymentStatistics(query) {
  return request({
    url: '/pms/payment/statistics',
    method: 'get',
    params: query
  })
}

// 查询可生成应付的采购订单
export function payableOrderOptions(query) {
  return request({
    url: '/pms/payment/orderOptions',
    method: 'get',
    params: query
  })
}

// 查询应付信息详情（含付款记录）
export function getPaymentPlan(planId) {
  return request({
    url: '/pms/payment/' + planId,
    method: 'get'
  })
}

// 新增应付信息
export function addPaymentPlan(data) {
  return request({
    url: '/pms/payment',
    method: 'post',
    data: data
  })
}

// 修改应付信息
export function updatePaymentPlan(data) {
  return request({
    url: '/pms/payment',
    method: 'put',
    data: data
  })
}

// 删除应付信息
export function delPaymentPlan(planIds) {
  return request({
    url: '/pms/payment/' + planIds,
    method: 'delete'
  })
}

// ==================== 实际付款登记 ====================

// 查询付款记录列表
export function listPaymentRecord(query) {
  return request({
    url: '/pms/payment/record/list',
    method: 'get',
    params: query
  })
}

// 付款登记
export function addPaymentRecord(data) {
  return request({
    url: '/pms/payment/record',
    method: 'post',
    data: data
  })
}

// 修改付款记录（仅待确认）
export function updatePaymentRecord(data) {
  return request({
    url: '/pms/payment/record',
    method: 'put',
    data: data
  })
}

// 删除付款记录（仅待确认）
export function delPaymentRecord(recordIds) {
  return request({
    url: '/pms/payment/record/' + recordIds,
    method: 'delete'
  })
}

// 确认付款记录（confirmStatus：1=确认 2=驳回）
export function confirmPaymentRecord(recordId, confirmStatus, remark) {
  return request({
    url: '/pms/payment/record/confirm',
    method: 'put',
    params: { recordId, confirmStatus, remark }
  })
}
