import request from '@/utils/request'

export function listOutsource(query) {
  return request({ url: '/mms/outsource/list', method: 'get', params: query })
}
export function getOutsource(outsourceId) {
  return request({ url: '/mms/outsource/' + outsourceId, method: 'get' })
}
export function addOutsource(data) {
  return request({ url: '/mms/outsource', method: 'post', data })
}
export function updateOutsource(data) {
  return request({ url: '/mms/outsource', method: 'put', data })
}
export function delOutsource(outsourceId) {
  return request({ url: '/mms/outsource/' + outsourceId, method: 'delete' })
}
export function sendOutOutsource(outsourceId, data) {
  return request({ url: '/mms/outsource/sendOut/' + outsourceId, method: 'put', data })
}
export function backAcceptOutsource(outsourceId, data) {
  return request({ url: '/mms/outsource/backAccept/' + outsourceId, method: 'put', data })
}

// ==================== 委外统计分析 ====================
// 委外综合统计（KPI + 逾期未回厂明细）
export function getOutsourceOverview() {
  return request({ url: '/mms/dashboard/outsource/overview', method: 'get' })
}
// 委外状态分布
export function getOutsourceStatusDist() {
  return request({ url: '/mms/dashboard/outsource/statusDist', method: 'get' })
}
// 委外月度趋势
export function getOutsourceTrend() {
  return request({ url: '/mms/dashboard/outsource/trend', method: 'get' })
}
// 供应商委外TOP10
export function getOutsourceSupplierTop10() {
  return request({ url: '/mms/dashboard/outsource/supplier/top10', method: 'get' })
}
// 产品委外TOP10
export function getOutsourceProductTop10() {
  return request({ url: '/mms/dashboard/outsource/product/top10', method: 'get' })
}
