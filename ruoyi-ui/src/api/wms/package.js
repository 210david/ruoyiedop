import request from '@/utils/request'

export function listPackage(query) {
  return request({
    url: '/wms/package/list',
    method: 'get',
    params: query
  })
}

export function getPackage(packageId) {
  return request({
    url: '/wms/package/' + packageId,
    method: 'get'
  })
}

export function addPackage(data) {
  return request({
    url: '/wms/package',
    method: 'post',
    data: data
  })
}

export function updatePackage(data) {
  return request({
    url: '/wms/package',
    method: 'put',
    data: data
  })
}

export function delPackage(packageId) {
  return request({
    url: '/wms/package/' + packageId,
    method: 'delete'
  })
}
