import request from '@/utils/request'

// 查询报价单列表
export function listQuotation(query, config = {}) {
return request({ url: '/mk/quotation/list', method: 'get', params: query, ...config })
}

// 查询报价单详细
export function getQuotation(quotationId) {
  return request({ url: '/mk/quotation/' + quotationId, method: 'get' })
}

// 新增报价单
export function addQuotation(data) {
  return request({ url: '/mk/quotation', method: 'post', data: data })
}

// 修改报价单
export function updateQuotation(data) {
  return request({ url: '/mk/quotation', method: 'put', data: data })
}

// 删除报价单
export function delQuotation(quotationId) {
  return request({ url: '/mk/quotation/' + quotationId, method: 'delete' })
}

// 报价单提交（草稿/已驳回 → 待审核）
export function submitQuotation(quotationId) {
  return request({ url: '/mk/quotation/submit/' + quotationId, method: 'put' })
}

// 报价单作废（草稿/待审核/已审核 → 已作废）
export function voidQuotation(quotationId, voidReason) {
  return request({ url: '/mk/quotation/void/' + quotationId, method: 'put', params: { voidReason } })
}

// 报价单审核（待审核 → 已审核/已驳回）
export function auditQuotation(quotationId, status, auditOpinion) {
  return request({ url: '/mk/quotation/audit/' + quotationId, method: 'put', params: { status, auditOpinion } })
}

// 报价单转销售订单（已审核 → 已转订单）
export function convertQuotation(quotationId) {
  return request({ url: '/mk/quotation/convert/' + quotationId, method: 'put' })
}
