import request from '@/utils/request'

export function listWaybill(query) {
  return request({
    url: '/wms/logistics/list',
    method: 'get',
    params: query
  })
}

export function getWaybill(waybillId) {
  return request({
    url: '/wms/logistics/' + waybillId,
    method: 'get'
  })
}

export function addWaybill(data) {
  return request({
    url: '/wms/logistics',
    method: 'post',
    data: data
  })
}

export function updateWaybill(data) {
  return request({
    url: '/wms/logistics',
    method: 'put',
    data: data
  })
}

export function delWaybill(waybillId) {
  return request({
    url: '/wms/logistics/' + waybillId,
    method: 'delete'
  })
}

export function shipWaybill(waybillId) {
  return request({
    url: '/wms/logistics/ship/' + waybillId,
    method: 'put'
  })
}

export function signWaybill(waybillId) {
  return request({
    url: '/wms/logistics/sign/' + waybillId,
    method: 'put'
  })
}

export function voidWaybill(waybillId) {
  return request({
    url: '/wms/logistics/void/' + waybillId,
    method: 'put'
  })
}
