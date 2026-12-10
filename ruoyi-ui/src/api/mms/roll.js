import request from '@/utils/request'

// 卷明细列表
export function listRoll(query) {
  return request({
    url: '/mms/roll/list',
    method: 'get',
    params: query
  })
}

// 卷详情
export function getRoll(rollCode) {
  return request({
    url: '/mms/roll/' + rollCode,
    method: 'get'
  })
}

// 补打（重新签发一次性授权）
export function reprintRoll(rollCode) {
  return request({
    url: '/mms/roll/reprint/' + rollCode,
    method: 'post'
  })
}

// 作废
export function voidRoll(data) {
  return request({
    url: '/mms/roll/void',
    method: 'put',
    data: data
  })
}

// 不合格处置（2让步接收 3返工 4报废 5复检通过）
export function disposeRoll(data) {
  return request({
    url: '/mms/roll/dispose',
    method: 'put',
    data: data
  })
}

// 工位大屏统计
export function boardStats(deviceCode) {
  return request({
    url: '/mms/roll/board',
    method: 'get',
    params: { deviceCode: deviceCode }
  })
}

// 称重工位下拉
export function listDevices() {
  return request({
    url: '/mms/roll/devices',
    method: 'get'
  })
}

// 改选审计记录
export function listRollAudit(workOrderId) {
  return request({
    url: '/mms/roll/audit',
    method: 'get',
    params: { workOrderId: workOrderId }
  })
}
