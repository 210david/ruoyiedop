import request from '@/utils/request'

// 查询物料列表
export function listMaterial(query) {
  return request({
    url: '/wms/material/list',
    method: 'get',
    params: query
  })
}

// 查询物料详细
export function getMaterial(materialId) {
  return request({
    url: '/wms/material/' + materialId,
    method: 'get'
  })
}

// 新增物料
export function addMaterial(data) {
  return request({
    url: '/wms/material',
    method: 'post',
    data: data
  })
}

// 修改物料
export function updateMaterial(data) {
  return request({
    url: '/wms/material',
    method: 'put',
    data: data
  })
}

// 删除物料
export function delMaterial(materialId) {
  return request({
    url: '/wms/material/' + materialId,
    method: 'delete'
  })
}

// 批量设置商品所属分类（只改分类，其他商品字段不变）
export function updateMaterialCategory(data) {
  return request({
    url: '/wms/material/category',
    method: 'put',
    data: data
  })
}


