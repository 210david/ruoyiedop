import request from '@/utils/request'

// 授权状态快检（前端路由守卫用）：blocked=true 时强制进入独立授权页
export function getLicenseStatus() {
  return request({
    url: '/system/license/status',
    method: 'get'
  })
}

// 查询系统授权信息（含机器标识码、状态、剩余天数）
export function getLicenseInfo() {
  return request({
    url: '/system/license/info',
    method: 'get'
  })
}

// 导入授权文件（JSON）
export function importLicense(formData) {
  return request({
    url: '/system/license/import',
    method: 'post',
    data: formData,
    headers: { 'Content-Type': 'multipart/form-data' }
  })
}
