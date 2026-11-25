import request from '@/utils/request'

// 查询候选人列表
export function listHrRecruitCandidate(query) {
  return request({
    url: '/hr/recruit/candidate/list',
    method: 'get',
    params: query
  })
}

// 查询候选人详细
export function getHrRecruitCandidate(candidateId) {
  return request({
    url: '/hr/recruit/candidate/' + candidateId,
    method: 'get'
  })
}

// 新增候选人
export function addHrRecruitCandidate(data) {
  return request({
    url: '/hr/recruit/candidate',
    method: 'post',
    data: data
  })
}

// 修改候选人
export function updateHrRecruitCandidate(data) {
  return request({
    url: '/hr/recruit/candidate',
    method: 'put',
    data: data
  })
}

// 删除候选人
export function delHrRecruitCandidate(candidateId) {
  return request({
    url: '/hr/recruit/candidate/' + candidateId,
    method: 'delete'
  })
}
