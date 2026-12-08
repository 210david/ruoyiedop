import request from '@/utils/request'

// 查询订单列表
export function listOrder(query, config = {}) {
return request({ url: '/mk/order/list', method: 'get', params: query, ...config })
}

// 查询订单详细
export function getOrder(orderId) {
  return request({ url: '/mk/order/' + orderId, method: 'get' })
}

// 订单商品的可退/可换明细（已发货 - 已退货 - 已换回）
export function getOrderReturnableItems(orderId) {
  return request({ url: '/mk/order/' + orderId + '/returnable-items', method: 'get' })
}

// 业务单据可选订单（return=退货，exchange=换货）
export function listBizOrderOptions(bizType) {
  return request({ url: '/mk/order/options/' + bizType, method: 'get' })
}

// 新增订单（保存为草稿）
export function addOrder(data) {
  return request({ url: '/mk/order', method: 'post', data: data })
}

// 新增并直接提交审批
export function addOrderSubmit(data) {
  return request({ url: '/mk/order/addSubmit', method: 'post', data: data })
}

// 修改订单
export function updateOrder(data) {
  return request({ url: '/mk/order', method: 'put', data: data })
}

// 删除订单
export function delOrder(orderId) {
  return request({ url: '/mk/order/' + orderId, method: 'delete' })
}

// 已审核订单开单出库（列表操作）：items=[{itemId, quantity, warehouseIds(多选有序)|warehouseId, remark}]，仓库按明细选择（默认一楼成品库）
// 兼容旧调用：outboundOrder(orderId, null, items) 时全部明细走 items 外的统一仓库由后端兜底
export function outboundOrder(orderId, items) {
  return request({ url: '/mk/order/outbound/' + orderId, method: 'post', data: { items } })
}

// 开单出库弹窗可用库存：物料 -> 仓库 -> 可用库存（qty - lock_qty）
export function getOutboundStock(orderId) {
  return request({ url: '/mk/order/outboundStock/' + orderId, method: 'get' })
}

// 订单发货（支持多次发货）
export function deliverOrder(data) {
  return request({ url: '/mk/order/deliver', method: 'put', data: data })
}

// 订单提交（草稿/已驳回 → 待审核）
export function submitOrder(orderId) {
  return request({ url: '/mk/order/submit/' + orderId, method: 'put' })
}

// 订单作废（草稿/待审核/已审核 → 已作废）
export function voidOrder(orderId, voidReason) {
  return request({ url: '/mk/order/void/' + orderId, method: 'put', params: { voidReason } })
}

// 销售开单冲红（部分出库/已出库订单：镜像负数出库单 + 库存回补，订单回到已审核）
export function redReverseOrder(orderId, redReason) {
  return request({ url: '/mk/order/red/' + orderId, method: 'put', params: { redReason } })
}

// 订单审核（待审核 → 已审核/已驳回）
export function auditOrder(orderId, status, auditOpinion) {
  return request({ url: '/mk/order/audit/' + orderId, method: 'put', params: { status, auditOpinion } })
}
