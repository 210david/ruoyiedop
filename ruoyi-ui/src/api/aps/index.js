import request from '@/utils/request'

// 查询待排产需求列表
export function listDemand(query) {
  return request({ url: '/aps/demand/list', method: 'get', params: query })
}

// 查询需求详情
export function getDemand(demandId) {
  return request({ url: '/aps/demand/' + demandId, method: 'get' })
}

// 从营销销售订单同步待排产需求
export function syncDemand() {
  return request({ url: '/aps/demand/sync', method: 'post' })
}

// 手工新增需求
export function addDemand(data) {
  return request({ url: '/aps/demand', method: 'post', data: data })
}

// 修改需求
export function updateDemand(data) {
  return request({ url: '/aps/demand', method: 'put', data: data })
}

// 删除需求
export function delDemand(demandIds) {
  return request({ url: '/aps/demand/' + demandIds, method: 'delete' })
}

// ============ 生产计划 ============

// 查询生产计划列表
export function listPlan(query) {
  return request({ url: '/aps/plan/list', method: 'get', params: query })
}

// 查询计划详情
export function getPlan(planId) {
  return request({ url: '/aps/plan/' + planId, method: 'get' })
}

// 新增生产计划（可来源于需求）
export function addPlan(data) {
  return request({ url: '/aps/plan', method: 'post', data: data })
}

// 修改生产计划
export function updatePlan(data) {
  return request({ url: '/aps/plan', method: 'put', data: data })
}

// 计划下发（一键生成生产工单）
export function issuePlan(planId) {
  return request({ url: '/aps/plan/issue/' + planId, method: 'put' })
}

// 计划取消
export function cancelPlan(planId, reason) {
  return request({ url: '/aps/plan/cancel/' + planId, method: 'put', data: { cancelReason: reason } })
}

// 删除生产计划
export function delPlan(planIds) {
  return request({ url: '/aps/plan/' + planIds, method: 'delete' })
}

// ============ 生产工单 ============

// 查询生产工单列表
export function listWo(query) {
  return request({ url: '/aps/wo/list', method: 'get', params: query })
}

// 查询工单详情
export function getWo(woId) {
  return request({ url: '/aps/wo/' + woId, method: 'get' })
}

// 订单生产跟踪
export function trackOrder(orderNo) {
  return request({ url: '/aps/wo/track/' + orderNo, method: 'get' })
}

// 修改工单
export function updateWo(data) {
  return request({ url: '/aps/wo', method: 'put', data: data })
}

// 工单关闭
export function closeWo(woId, reason) {
  return request({ url: '/aps/wo/close/' + woId, method: 'put', data: { reason } })
}

// 工单作废
export function voidWo(woId, reason) {
  return request({ url: '/aps/wo/void/' + woId, method: 'put', data: { reason } })
}

// 删除工单
export function delWo(woIds) {
  return request({ url: '/aps/wo/' + woIds, method: 'delete' })
}

// 工单进度记录
export function listProgress(woId) {
  return request({ url: '/aps/wo/progress/' + woId, method: 'get' })
}

// 工序进度汇总
export function processProgress(woId) {
  return request({ url: '/aps/wo/processProgress/' + woId, method: 'get' })
}

// ============ 看板 ============

// 看板总览
export function boardOverview() {
  return request({ url: '/aps/board/overview', method: 'get' })
}

// 大屏可视化聚合（漏斗/时间轴/预警/产品完成率）
export function boardChartData() {
  return request({ url: '/aps/board/chartData', method: 'get' })
}

// 计划进度列表
export function planProgress(query) {
  return request({ url: '/aps/board/planProgress', method: 'get', params: query })
}

// ============ 变更记录 ============

// 查询变更记录列表
export function listChange(query) {
  return request({ url: '/aps/change/list', method: 'get', params: query })
}
