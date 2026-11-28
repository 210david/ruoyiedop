import request from '@/utils/request'

export function listTool(query) {
  return request({
    url: '/oa/tool/list',
    method: 'get',
    params: query
  })
}

export function getTool(toolId) {
  return request({
    url: '/oa/tool/' + toolId,
    method: 'get'
  })
}

export function addTool(data) {
  return request({
    url: '/oa/tool',
    method: 'post',
    data: data
  })
}

export function updateTool(data) {
  return request({
    url: '/oa/tool',
    method: 'put',
    data: data
  })
}

export function delTool(toolId) {
  return request({
    url: '/oa/tool/' + toolId,
    method: 'delete'
  })
}
