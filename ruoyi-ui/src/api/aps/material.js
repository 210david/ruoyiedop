import request from '@/utils/request'

// 查询工单物料需求列表
export function listMaterial(query) {
  return request({ url: '/aps/material/list', method: 'get', params: query })
}

// 查询物料需求
export function getMaterial(materialReqId) {
  return request({ url: '/aps/material/' + materialReqId, method: 'get' })
}

// 手工补充物料需求
export function addMaterial(data) {
  return request({ url: '/aps/material', method: 'post', data: data })
}

// 修改物料需求
export function updateMaterial(data) {
  return request({ url: '/aps/material', method: 'put', data: data })
}

// 删除物料需求
export function delMaterial(materialReqIds) {
  return request({ url: '/aps/material/' + materialReqIds, method: 'delete' })
}

// 仓储领料回写（累计已领数量，缺口自动预警）
export function issueMaterial(materialReqId, issueQty) {
  return request({ url: '/aps/material/issue/' + materialReqId, method: 'put', data: { issuedQty: issueQty } })
}
