import request from '@/utils/request'

// 项目管理统计分析概览（工作台顶部卡片 + 图表）
export function getPjmOverview() {
  return request({
    url: '/pjm/dashboard/overview',
    method: 'get'
  })
}
