import { defineStore } from 'pinia'

export const useMessageStore = defineStore('message', {
  state: () => ({
    /** @type {Array} 业务消息 (from sys_message) */
    messages: [],
    /** @type {Array} 待办任务 (from flowable) */
    todos: [],
    /** @type {number} */
    unreadMessage: 0,
    /** @type {number} */
    unreadTodo: 0,
    /** @type {number} 聊天未读 */
    unreadChat: 0,
    /** @type {Object} 聊天会话列表 */
    sessions: []
  }),
  actions: {
    setMessages(list, unread) {
      this.messages = list || []
      this.unreadMessage = unread ?? 0
    },
    setTodos(list, unread) {
      this.todos = list || []
      this.unreadTodo = unread ?? 0
    },
    setSessions(sessions, totalUnread) {
      this.sessions = sessions || []
      this.unreadChat = totalUnread ?? 0
    },
    pushMessage(msg) {
      this.messages.unshift(msg)
      this.unreadMessage++
    },
    markMessageRead(id) {
      const m = this.messages.find(x => x.messageId === id)
      if (m) m.isRead = true
      this.unreadMessage = Math.max(0, this.unreadMessage - 1)
    },
    markAllMessageRead() {
      this.messages.forEach(m => m.isRead = true)
      this.unreadMessage = 0
    }
  }
})
