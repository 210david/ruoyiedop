import request from '@/utils/request'

// 查询称重工位列表
export function listDevice(query) {
  return request({
    url: '/mms/device/list',
    method: 'get',
    params: query
  })
}

// 查询称重工位详细
export function getDevice(id) {
  return request({
    url: '/mms/device/' + id,
    method: 'get'
  })
}

// 新增称重工位
export function addDevice(data) {
  return request({
    url: '/mms/device',
    method: 'post',
    data: data
  })
}

// 修改称重工位
export function updateDevice(data) {
  return request({
    url: '/mms/device',
    method: 'put',
    data: data
  })
}

// 删除称重工位
export function delDevice(ids) {
  return request({
    url: '/mms/device/' + ids,
    method: 'delete'
  })
}
