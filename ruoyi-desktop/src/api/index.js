import request from '@/utils/request'

/** 登录 */
export function login(data) { return request({ url: '/login', method: 'post', data }) }
/** 获取用户信息 */
export function getInfo() { return request({ url: '/getInfo', method: 'get' }) }

/** 消息：列表 */
export function fetchMessageList(params) { return request({ url: '/system/message/list', method: 'get', params }) }
/** 消息：顶部（含未读数） */
export function fetchMessageTop() { return request({ url: '/system/message/listTop', method: 'get' }) }
/** 消息：标记已读 */
export function markMessageRead(id) { return request({ url: '/system/message/markRead', method: 'post', params: { messageId: id } }) }
export function markMessageReadAll(ids) { return request({ url: '/system/message/markReadAll', method: 'post', params: { ids } }) }

/** 待办：Flowable（与网页端 /flowable/task/todoList 同一接口、同一过滤口径） */
export function fetchTodoCount() { return request({ url: '/flowable/task/todoCount', method: 'get' }) }
/** 待办页签数量 { all, returned } —— 网页端 tab 角标同源 */
export function fetchTodoCounts() { return request({ url: '/flowable/task/todoCounts', method: 'get' }) }
export function fetchTodoList(params) { return request({ url: '/flowable/task/todoList', method: 'get', params }) }
/** 全部未办结（待办 + 退回 + 待阅 + 草稿，行上 bizType 区分）—— 网页端「全部」页签同源 */
export function fetchPendingList(params) { return request({ url: '/flowable/task/pendingList', method: 'get', params }) }
/** 已办：Flowable */
export function fetchDoneCount() { return request({ url: '/flowable/task/doneCount', method: 'get' }) }
export function fetchDoneList(params) { return request({ url: '/flowable/task/doneList', method: 'get', params }) }
/** 已办收回：下一节点办理前收回本节点重新办理 */
export function recallTask(instanceId, reason) {
  return request({ url: '/flowable/task/recall/' + instanceId, method: 'put', params: { reason } })
}
/** 待阅（抄送给我） */
export function fetchCcList(params) { return request({ url: '/flowable/cc/list', method: 'get', params }) }
export function fetchCcUnreadCount() { return request({ url: '/flowable/cc/unreadCount', method: 'get' }) }
export function markCcRead(ccId) { return request({ url: '/flowable/cc/read/' + ccId, method: 'put' }) }
/** 草稿 */
export function fetchDraftList(params) { return request({ url: '/flowable/draft/list', method: 'get', params }) }
export function deleteDraft(draftId) { return request({ url: '/flowable/draft/' + draftId, method: 'delete' }) }
/** 我创建的流程（网页端「我的请求」同源） */
export function fetchMyProcessList(params) { return request({ url: '/flowable/process/myList', method: 'get', params }) }

/** 聊天 */
export function fetchChatSessions() { return request({ url: '/desktop/chat/sessions', method: 'get' }) }
export function fetchChatContacts() { return request({ url: '/desktop/chat/contacts', method: 'get' }) }
export function fetchOnlineUsers() { return request({ url: '/desktop/chat/online', method: 'get' }) }
export function fetchChatHistory(partnerId, sinceId, limit) {
  return request({ url: '/desktop/chat/history', method: 'get', params: { partnerId, sinceId, limit } })
}
export function sendChatMessage(data) { return request({ url: '/desktop/chat/send', method: 'post', data }) }
export function markChatRead(sessionId) { return request({ url: '/desktop/chat/markRead', method: 'post', params: { sessionId } }) }

/** 文件上传 (ruoyi 通用 /common/upload) */
export function uploadFile(file) {
  const fd = new FormData()
  fd.append('file', file)
  return request({ url: '/common/upload', method: 'post', data: fd, headers: { 'Content-Type': 'multipart/form-data' } })
}

/** 消息：详情 */
export function fetchMessageDetail(messageId) { return request({ url: '/system/message/' + messageId, method: 'get' }) }
/** 消息：通知设置（按用户隔离，与网页端同一份数据） */
export function fetchNotifySetting() { return request({ url: '/system/message/notifySetting', method: 'get' }) }
export function saveNotifySetting(data) { return request({ url: '/system/message/notifySetting', method: 'post', data }) }
/** 字典（与网页端同一份字典数据） */
export function fetchDictType(dictType) { return request({ url: '/system/dict/data/type/' + dictType, method: 'get' }) }

/** 桌面端专用系统消息(免 system:message:list 权限) */
export function fetchDesktopMessages() { return request({ url: '/desktop/chat/messages', method: 'get' }) }
export function markDesktopMessageRead(messageId) { return request({ url: '/desktop/chat/markMessageRead', method: 'post', params: { messageId } }) }
export function markDesktopMessageReadAll(ids) { return request({ url: '/desktop/chat/markMessageReadAll', method: 'post', params: { messageIds: ids } }) }
