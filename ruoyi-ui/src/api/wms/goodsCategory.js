import request from '@/utils/request'

// 商品分类树（前台维护）
export function goodsCategoryTree(query) {
  return request({ url: '/wms/goodsCategory/tree', method: 'get', params: query })
}

export function addGoodsCategory(data) {
  return request({ url: '/wms/goodsCategory', method: 'post', data: data })
}

export function updateGoodsCategory(data) {
  return request({ url: '/wms/goodsCategory', method: 'put', data: data })
}

export function delGoodsCategory(categoryId) {
  return request({ url: '/wms/goodsCategory/' + categoryId, method: 'delete' })
}

/** 批量删除商品分类 */
export function delGoodsCategoryBatch(categoryIds) {
  return request({ url: '/wms/goodsCategory/batch/' + categoryIds.join(','), method: 'delete' })
}

// 客户分类树（前台维护）
export function customerCategoryTree(query) {
  return request({ url: '/mk/customerCategory/tree', method: 'get', params: query })
}

export function addCustomerCategory(data) {
  return request({ url: '/mk/customerCategory', method: 'post', data: data })
}

export function updateCustomerCategory(data) {
  return request({ url: '/mk/customerCategory', method: 'put', data: data })
}

export function delCustomerCategory(categoryId) {
  return request({ url: '/mk/customerCategory/' + categoryId, method: 'delete' })
}
