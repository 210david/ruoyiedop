import request from '@/utils/request'

// 查询日程列表
export function listOaSchedule(query) {
  return request({
    url: '/oa/schedule/list',
    method: 'get',
    params: query
  })
}

// 我的日程（日历视图数据，不分页）
export function listMySchedule(query) {
  return request({
    url: '/oa/schedule/mine',
    method: 'get',
    params: query
  })
}

// 查询日程详细
export function getOaSchedule(scheduleId) {
  return request({
    url: '/oa/schedule/' + scheduleId,
    method: 'get'
  })
}

// 新增日程
export function addOaSchedule(data) {
  return request({
    url: '/oa/schedule',
    method: 'post',
    data: data
  })
}

// 修改日程
export function updateOaSchedule(data) {
  return request({
    url: '/oa/schedule',
    method: 'put',
    data: data
  })
}

// 删除日程
export function delOaSchedule(scheduleId) {
  return request({
    url: '/oa/schedule/' + scheduleId,
    method: 'delete'
  })
}
