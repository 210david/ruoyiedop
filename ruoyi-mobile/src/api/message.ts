import { get, request } from '@/utils/request'
import type { PageQuery, PageResult } from './wms'

export type { PageQuery, PageResult }

/** 消息中心 sys_message；messageType：1系统通知 2业务预警 3审批消息 4待办事项 */
export interface SysMessageItem {
  messageId: number
  messageTitle?: string
  messageType?: string
  messageContent?: string
  /** 1普通 2重要 3紧急 */
  messageLevel?: string
  bizSource?: string
  bizId?: number
  redirectUrl?: string
  recipientId?: number
  recipientRoleKey?: string
  status?: string
  isRead?: boolean
  bizHandled?: string
  bizEntryName?: string
  readTime?: string
  createTime?: string
}

/** 我的消息查询参数：与 PC list 接口同口径 */
export interface MyMessageQuery extends PageQuery {
  readStatus?: string
  messageType?: string
  messageLevel?: string
  bizSource?: string
  messageTitle?: string
  params?: Record<string, string>
}

/** 我的消息分页（按当前用户角色可见性 + 个人通知设置过滤）；readStatus：0未读 1已读，空=全部 */
export function listMyMessages(params: MyMessageQuery) {
  return get<SysMessageItem[]>('/system/message/myList', params) as unknown as Promise<
    PageResult<SysMessageItem>
  >
}

/** 首页顶部消息 + 未读数：{ code, data, unreadCount } */
export function getMessageTop() {
  return get<SysMessageItem[]>('/system/message/listTop')
}

export function getMessageDetail(messageId: number | string) {
  return get<SysMessageItem>(`/system/message/${messageId}`)
}

/** 标记单条已读 */
export function markMessageRead(messageId: number | string) {
  return request({
    url: '/system/message/markRead',
    method: 'post',
    params: { messageId }
  })
}

/** 批量标记已读（逗号分隔 id） */
export function markMessagesReadAll(ids: string) {
  return request({
    url: '/system/message/markReadAll',
    method: 'post',
    params: { ids }
  })
}

/** 通知设置：控制铃铛提醒放行的消息类型（与 PC 设置弹窗同口径） */
export function getNotifySetting() {
  return get<Record<string, any>>('/system/message/notifySetting')
}

/** 保存通知设置 */
export function saveNotifySetting(data: Record<string, any>) {
  return request({ url: '/system/message/notifySetting', method: 'post', data })
}
