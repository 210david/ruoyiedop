import request from '@/utils/request'

// 查询采购业务审批开关列表（仅采购管理分组）
export function listApprovalSwitch(query) {
  return request({
    url: '/pms/approvalSwitch/list',
    method: 'get',
    params: query
  })
}

// 切换审批开关（1启用审批 0关闭审批自动通过）
export function changeApprovalSwitch(data) {
  return request({
    url: '/pms/approvalSwitch',
    method: 'put',
    data: data
  })
}
