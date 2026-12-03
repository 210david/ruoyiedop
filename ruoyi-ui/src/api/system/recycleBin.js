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

// ===== 流程回收站（流程监控删除的流程实例） =====

// 流程回收站列表（分页 + 关键字）
export function listFlowRecycle(params) {
  return request({
    url: '/system/recycleBin/flow/list',
    method: 'get',
    params
  })
}

// 流程回收站详情（含快照摘要）
export function getFlowRecycleDetail(recycleId) {
  return request({
    url: '/system/recycleBin/flow/detail/' + recycleId,
    method: 'get'
  })
}

// 恢复流程实例（按快照回插 Flowable 历史表）
export function restoreFlow(recycleIds) {
  return request({
    url: '/system/recycleBin/flow/restore',
    method: 'post',
    data: { recycleIds }
  })
}

// 彻底删除快照记录（物理 DELETE，不可恢复）
export function purgeFlow(recycleIds) {
  return request({
    url: '/system/recycleBin/flow/purge',
    method: 'delete',
    data: { recycleIds }
  })
}
