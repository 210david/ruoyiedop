import request from '@/utils/request'

export function listOrder(query) {
  return request({
    url: '/pms/order/list',
    method: 'get',
    params: query
  })
}

export function getOrder(orderId) {
  return request({
    url: '/pms/order/' + orderId,
    method: 'get'
  })
}

export function addOrder(data) {
  return request({
    url: '/pms/order',
    method: 'post',
    data: data
  })
}

export function updateOrder(data) {
  return request({
    url: '/pms/order',
    method: 'put',
    data: data
  })
}

export function delOrder(orderId) {
  return request({
    url: '/pms/order/' + orderId,
    method: 'delete'
  })
}

export function submitOrder(orderId) {
  return request({
    url: '/pms/order/submit/' + orderId,
    method: 'put'
  })
}

export function auditOrder(orderId, status, auditOpinion) {
  return request({
    url: '/pms/order/audit/' + orderId,
    method: 'put',
    params: { status, auditOpinion }
  })
}

// 采购订单冲红（红字反冲）：镜像负数入库单 + 库存回退 + 应付冲减，订单回到已下单
export function redReverseOrder(orderId, redReason) {
  return request({
    url: '/pms/order/red/' + orderId,
    method: 'put',
    params: { redReason }
  })
}

// 采购订单一键入库：按明细直接入库指定仓库，更新已收数量与订单状态，生成已完成入库单
export function stockInOrder(orderId, warehouseId, items) {
  return request({
    url: '/pms/order/stockIn/' + orderId,
    method: 'post',
    data: { warehouseId, items }
  })
}
