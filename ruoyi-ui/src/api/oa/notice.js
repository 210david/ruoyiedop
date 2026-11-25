import request from '@/utils/request'

// 查询通知公告列表
export function listOaNotice(query) {
  return request({
    url: '/oa/notice/list',
    method: 'get',
    params: query
  })
}

// 查询通知公告详细
export function getOaNotice(noticeId) {
  return request({
    url: '/oa/notice/' + noticeId,
    method: 'get'
  })
}

// 新增通知公告
export function addOaNotice(data) {
  return request({
    url: '/oa/notice',
    method: 'post',
    data: data
  })
}

// 修改通知公告
export function updateOaNotice(data) {
  return request({
    url: '/oa/notice',
    method: 'put',
    data: data
  })
}

// 删除通知公告
export function delOaNotice(noticeId) {
  return request({
    url: '/oa/notice/' + noticeId,
    method: 'delete'
  })
}
