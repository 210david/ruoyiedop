import request from '@/utils/request'

// 查询图书台账列表
export function listOaBook(query) {
  return request({
    url: '/oa/book/list',
    method: 'get',
    params: query
  })
}

// 查询图书台账详细
export function getOaBook(bookId) {
  return request({
    url: '/oa/book/' + bookId,
    method: 'get'
  })
}

// 新增图书台账
export function addOaBook(data) {
  return request({
    url: '/oa/book',
    method: 'post',
    data: data
  })
}

// 修改图书台账
export function updateOaBook(data) {
  return request({
    url: '/oa/book',
    method: 'put',
    data: data
  })
}

// 删除图书台账
export function delOaBook(bookId) {
  return request({
    url: '/oa/book/' + bookId,
    method: 'delete'
  })
}
