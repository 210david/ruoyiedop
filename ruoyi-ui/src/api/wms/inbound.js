import request from '@/utils/request'

export function listInbound(query) {
  return request({
    url: '/wms/inbound/list',
    method: 'get',
    params: query
  })
}

export function getInbound(orderId) {
  return request({
    url: '/wms/inbound/' + orderId,
    method: 'get'
  })
}

export function addInbound(data) {
  return request({
    url: '/wms/inbound',
    method: 'post',
    data: data
  })
}

/** 仓库级模式：保存并直接完成入库（保存即入库） */
export function saveAndReceiveInbound(data) {
  return request({
    url: '/wms/inbound/saveAndReceive',
    method: 'post',
    data: data
  })
}

export function updateInbound(data) {
  return request({
    url: '/wms/inbound',
    method: 'put',
    data: data
  })
}

export function delInbound(orderId) {
  return request({
    url: '/wms/inbound/' + orderId,
    method: 'delete'
  })
}

export function submitInbound(orderId) {
  return request({
    url: '/wms/inbound/submit/' + orderId,
    method: 'put'
  })
}

export function receiveInbound(orderId, detailId, receivedQty, data) {
  return request({
    url: '/wms/inbound/receive/' + orderId + '/' + detailId,
    method: 'put',
    params: { receivedQty, ...(data || {}) }
  })
}

/** 仓库级模式一键入库：按计划数量批量收货并自动入库 */
export function batchReceiveInbound(orderId) {
  return request({
    url: '/wms/inbound/receiveAll/' + orderId,
    method: 'put'
  })
}

export function putawayInbound(orderId, detailId, locationId, putawayQty) {
  return request({
    url: '/wms/inbound/putaway/' + orderId + '/' + detailId,
    method: 'put',
    params: { locationId, putawayQty }
  })
}
