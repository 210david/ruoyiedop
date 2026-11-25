import request from '@/utils/request'

// 查询招聘需求列表
export function listHrRecruitDemand(query) {
  return request({
    url: '/hr/recruit/demand/list',
    method: 'get',
    params: query
  })
}

// 查询招聘需求详细
export function getHrRecruitDemand(demandId) {
  return request({
    url: '/hr/recruit/demand/' + demandId,
    method: 'get'
  })
}

// 新增招聘需求
export function addHrRecruitDemand(data) {
  return request({
    url: '/hr/recruit/demand',
    method: 'post',
    data: data
  })
}

// 修改招聘需求
export function updateHrRecruitDemand(data) {
  return request({
    url: '/hr/recruit/demand',
    method: 'put',
    data: data
  })
}

// 删除招聘需求
export function delHrRecruitDemand(demandId) {
  return request({
    url: '/hr/recruit/demand/' + demandId,
    method: 'delete'
  })
}
