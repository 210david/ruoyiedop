import request from '@/utils/request'

// 查询文档台账列表
export function listOaDocument(query) {
  return request({
    url: '/oa/document/list',
    method: 'get',
    params: query
  })
}

// 查询文档台账详细
export function getOaDocument(docId) {
  return request({
    url: '/oa/document/' + docId,
    method: 'get'
  })
}

// 新增文档台账
export function addOaDocument(data) {
  return request({
    url: '/oa/document',
    method: 'post',
    data: data
  })
}

// 修改文档台账
export function updateOaDocument(data) {
  return request({
    url: '/oa/document',
    method: 'put',
    data: data
  })
}

// 删除文档台账
export function delOaDocument(docId) {
  return request({
    url: '/oa/document/' + docId,
    method: 'delete'
  })
}
