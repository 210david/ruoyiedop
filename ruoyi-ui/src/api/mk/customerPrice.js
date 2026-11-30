import request from '@/utils/request'

// 客户商品价格（客户×商品默认价，方案B）
export function listPrice(query) {
  return request({ url: '/mk/customerPrice/list', method: 'get', params: query })
}

export function listPriceByCustomer(customerId) {
  return request({ url: '/mk/customerPrice/customer/' + customerId, method: 'get' })
}

export function batchSavePrices(customerId, data) {
  return request({ url: '/mk/customerPrice/batchSave/' + customerId, method: 'post', data: data })
}

export function addPrice(data) {
  return request({ url: '/mk/customerPrice', method: 'post', data: data })
}

export function updatePrice(data) {
  return request({ url: '/mk/customerPrice', method: 'put', data: data })
}

export function delPrice(priceIds) {
  return request({ url: '/mk/customerPrice/' + priceIds, method: 'delete' })
}

export function listPriceLog(query) {
  return request({ url: '/mk/customerPrice/log/list', method: 'get', params: query })
}

export function getDefaultPrice(customerId, materialId) {
  return request({ url: '/mk/customerPrice/getDefault', method: 'get', params: { customerId, materialId } })
}

export function writebackPrice(data) {
  return request({ url: '/mk/customerPrice/writeback', method: 'post', data: data })
}

// 价格权限：按客户分类节点给角色授权
export function getPriceAuth(roleId) {
  return request({ url: '/mk/customerPrice/auth/' + roleId, method: 'get' })
}

export function savePriceAuth(roleId, categoryIds) {
  return request({ url: '/mk/customerPrice/auth/' + roleId, method: 'post', data: categoryIds })
}

// 价格变更日志查询（价格维护页轨迹弹窗）
export function listPriceLogByCustomer(customerId) {
  return request({ url: '/mk/customerPrice/log/list', method: 'get', params: { customerId, pageNum: 1, pageSize: 50 } })
}

// 物料成品列表（价格维护页选商品）
export function listProductMaterials(query) {
  return request({ url: '/wms/material/list', method: 'get', params: query })
}
