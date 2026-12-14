import { defineStore } from 'pinia'
import { ref } from 'vue'
import { getMessageTop } from '@/api/message'

/** 消息中心全局状态：未读角标供首页铃铛使用，数据来自 /system/message/listTop */
const useNoticeStore = defineStore('notice', () => {
  const unreadCount = ref(0)

  async function refreshUnread() {
    try {
      const res = await getMessageTop()
      unreadCount.value = Number(res.unreadCount) || 0
    } catch {
      unreadCount.value = 0
    }
  }

  return { unreadCount, refreshUnread }
})

export default useNoticeStore
