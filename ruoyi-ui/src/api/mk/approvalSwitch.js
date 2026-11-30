import request from '@/utils/request'

// 查询业务审批开关列表
export function listApprovalSwitch(query) {
  return request({
    url: '/mk/approvalSwitch/list',
    method: 'get',
    params: query
  })
}

// 切换审批开关（1启用审批 0关闭审批自动通过）
export function changeApprovalSwitch(data) {
  return request({
    url: '/mk/approvalSwitch',
    method: 'put',
    data: data
  })
}
