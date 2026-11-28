import request from '@/utils/request'

// 回收站概览：各业务表已删除数据量
export function getOverview() {
  return request({
    url: '/system/recycleBin/overview',
    method: 'get'
  })
}

// 查询某表回收站数据（分页）
export function listRecycleRows(params) {
  return request({
    url: '/system/recycleBin/list',
    method: 'get',
    params
  })
}

// 记录详情（含全部列）
export function getRecycleDetail(params) {
  return request({
    url: '/system/recycleBin/detail',
    method: 'get',
    params
  })
}

// 恢复记录（del_flag 置回 '0'）
export function restoreRows(data) {
  return request({
    url: '/system/recycleBin/restore',
    method: 'post',
    data
  })
}

// 彻底删除记录（物理 DELETE，不可恢复）
export function purgeRows(data) {
  return request({
    url: '/system/recycleBin/purge',
    method: 'delete',
    data
  })
}
