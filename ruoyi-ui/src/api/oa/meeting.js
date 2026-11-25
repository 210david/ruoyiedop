import request from '@/utils/request'

// 查询会议记录列表
export function listOaMeeting(query) {
  return request({
    url: '/oa/meeting/list',
    method: 'get',
    params: query
  })
}

// 查询会议记录详细
export function getOaMeeting(meetingId) {
  return request({
    url: '/oa/meeting/' + meetingId,
    method: 'get'
  })
}

// 新增会议记录
export function addOaMeeting(data) {
  return request({
    url: '/oa/meeting',
    method: 'post',
    data: data
  })
}

// 修改会议记录
export function updateOaMeeting(data) {
  return request({
    url: '/oa/meeting',
    method: 'put',
    data: data
  })
}

// 删除会议记录
export function delOaMeeting(meetingId) {
  return request({
    url: '/oa/meeting/' + meetingId,
    method: 'delete'
  })
}
