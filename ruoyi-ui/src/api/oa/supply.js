import request from '@/utils/request'

// 查询办公用品台账列表
export function listOaSupply(query) {
  return request({
    url: '/oa/supply/list',
    method: 'get',
    params: query
  })
}

// 查询办公用品台账详细
export function getOaSupply(supplyId) {
  return request({
    url: '/oa/supply/' + supplyId,
    method: 'get'
  })
}

// 新增办公用品台账
export function addOaSupply(data) {
  return request({
    url: '/oa/supply',
    method: 'post',
    data: data
  })
}

// 修改办公用品台账
export function updateOaSupply(data) {
  return request({
    url: '/oa/supply',
    method: 'put',
    data: data
  })
}

// 删除办公用品台账
export function delOaSupply(supplyId) {
  return request({
    url: '/oa/supply/' + supplyId,
    method: 'delete'
  })
}
