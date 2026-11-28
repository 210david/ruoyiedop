import request from '@/utils/request'

// 查询销售项目列表
export function listProject(query) {
  return request({
    url: '/mk/project/list',
    method: 'get',
    params: query
  })
}

// 查询销售项目详细
export function getProject(projectId) {
  return request({
    url: '/mk/project/' + projectId,
    method: 'get'
  })
}

// 新增销售项目
export function addProject(data) {
  return request({
    url: '/mk/project',
    method: 'post',
    data: data
  })
}

// 修改销售项目
export function updateProject(data) {
  return request({
    url: '/mk/project',
    method: 'put',
    data: data
  })
}

// 删除销售项目
export function delProject(projectId) {
  return request({
    url: '/mk/project/' + projectId,
    method: 'delete'
  })
}
