import request from '@/utils/request'

// 查询标签模板列表
export function listLabelTemplate(query) {
  return request({
    url: '/mms/labelTemplate/list',
    method: 'get',
    params: query
  })
}

// 查询标签模板详细
export function getLabelTemplate(id) {
  return request({
    url: '/mms/labelTemplate/' + id,
    method: 'get'
  })
}

// 新增标签模板（version 由后端自动维护）
export function addLabelTemplate(data) {
  return request({
    url: '/mms/labelTemplate',
    method: 'post',
    data: data
  })
}

// 修改标签模板
export function updateLabelTemplate(data) {
  return request({
    url: '/mms/labelTemplate',
    method: 'put',
    data: data
  })
}

// 删除标签模板
export function delLabelTemplate(ids) {
  return request({
    url: '/mms/labelTemplate/' + ids,
    method: 'delete'
  })
}
