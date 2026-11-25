import request from '@/utils/request'

// 查询固定资产列表
export function listAsset(query) {
  return request({
    url: '/fin/asset/list',
    method: 'get',
    params: query
  })
}

// 查询固定资产详情
export function getAsset(assetId) {
  return request({
    url: '/fin/asset/' + assetId,
    method: 'get'
  })
}

// 新增固定资产
export function addAsset(data) {
  return request({
    url: '/fin/asset',
    method: 'post',
    data: data
  })
}

// 修改固定资产
export function updateAsset(data) {
  return request({
    url: '/fin/asset',
    method: 'put',
    data: data
  })
}

// 删除固定资产
export function delAsset(assetIds) {
  return request({
    url: '/fin/asset/' + assetIds,
    method: 'delete'
  })
}
