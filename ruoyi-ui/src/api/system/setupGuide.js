import request from '@/utils/request'

// 查询引导状态（所有登录用户）：mode=admin/user、guideEnabled、completed、概况数据
// suppressError：未部署新后端或接口异常时静默，不影响正常使用
export function getSetupGuideStatus() {
  return request({
    url: '/system/setupGuide/status',
    method: 'get',
    suppressError: true
  })
}

// 标记当前用户引导完成（所有登录用户）
export function completeSetupGuide() {
  return request({
    url: '/system/setupGuide/complete',
    method: 'post'
  })
}

// 查询引导设置（仅超管）：guideEnabled、adminCompleted、userDoneCount/userTotalCount
export function getGuideSetting() {
  return request({
    url: '/system/setupGuide/setting',
    method: 'get'
  })
}

// 保存引导设置（仅超管）：guideEnabled=true/false
export function saveGuideSetting(guideEnabled) {
  return request({
    url: '/system/setupGuide/setting',
    method: 'post',
    data: { guideEnabled }
  })
}

// 重置全员引导（仅超管）：清空管理员标记与所有用户完成记录
export function resetAllGuide() {
  return request({
    url: '/system/setupGuide/resetAll',
    method: 'post'
  })
}
