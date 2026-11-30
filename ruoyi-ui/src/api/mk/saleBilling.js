import request from '@/utils/request'

// 销售开单（快速模式：开单即出货）
export function createBilling(data) {
  return request({ url: '/mk/saleBilling', method: 'post', data: data })
}

export function getDefaultPrice(customerId, materialId) {
  return request({ url: '/mk/customerPrice/getDefault', method: 'get', params: { customerId, materialId } })
}

export function listProductMaterials(query) {
  return request({ url: '/wms/material/list', method: 'get', params: query })
}

export function listWarehouses(query) {
  return request({ url: '/wms/warehouse/list', method: 'get', params: query })
}
