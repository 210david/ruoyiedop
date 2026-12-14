/** 移动端静态展示数据：仅供首页「最近动态」使用 */

export type Tone = 'primary' | 'success' | 'warning' | 'danger' | 'neutral'

export interface ActivityItem {
  id: number
  text: string
  time: string
  tone: Tone
}

export const activities: ActivityItem[] = [
  { id: 1, text: '王工完成了「A 区库存盘点」', time: '10 分钟前', tone: 'success' },
  { id: 2, text: '注塑机 PM-03 触发温度预警', time: '32 分钟前', tone: 'danger' },
  { id: 3, text: '流程「采购申请 #20261209」已通过', time: '1 小时前', tone: 'primary' },
  { id: 4, text: '设备 PM-05 保养工单已派发', time: '2 小时前', tone: 'neutral' }
]
