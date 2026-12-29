import { defineStore } from 'pinia'
import { ref, watch } from 'vue'
import { getMessageTop } from '@/api/message'
import { getToken } from '@/utils/auth'
import { setAppBadge } from '@/utils/webPush'

/** 消息中心全局状态：未读角标供首页铃铛使用，数据来自 /system/message/listTop */
const useNoticeStore = defineStore('notice', () => {
  const unreadCount = ref(0)
  let pollTimer: number | undefined

  async function refreshUnread() {
    try {
      const res = await getMessageTop()
      unreadCount.value = Number(res.unreadCount) || 0
    } catch {
      // 轮询失败静默保留旧值；首次失败置 0
      if (!pollTimer) unreadCount.value = 0
    }
  }

  /** 启动未读数轮询（App 打开期间保活角标；60s 一次，轻量接口） */
  function startPolling() {
    if (pollTimer) return
    pollTimer = window.setInterval(() => {
      if (getToken()) {
        refreshUnread()
      } else {
        stopPolling()
      }
    }, 60_000)
  }

  function stopPolling() {
    if (pollTimer) {
      window.clearInterval(pollTimer)
      pollTimer = undefined
    }
  }

  // 未读数变化 → 同步设置系统级图标角标（Badge API，仅支持的浏览器生效）
  watch(unreadCount, (count) => {
    void setAppBadge(count)
    // 同步给 Service Worker（添加到主屏的 PWA 关闭页面后由 SW 侧角标兜底）
    navigator.serviceWorker?.ready
      .then((reg) => reg.active?.postMessage({ type: 'set-badge', count }))
      .catch(() => undefined)
  })

  return { unreadCount, refreshUnread, startPolling, stopPolling }
})

export default useNoticeStore
