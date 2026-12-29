/* eslint-disable */
/**
 * EDOP 移动端 Service Worker
 *
 * 职责：
 * 1. Web Push 接收：收到推送时展示系统通知（App 未打开也能收到）
 * 2. 通知点击：聚焦已打开的页面或打开跳转地址（hash 路由）
 * 3. 图标角标（Badge API）：推送/首页刷新时设置未读数（Chrome/Edge/Android 支持）
 *
 * 说明：有意不做静态资源缓存（离线缓存），避免业务页面与接口版本错位。
 */

const ICON_URL = './push-icon.svg'

/** 通知点击 → 聚焦或打开目标页面 */
self.addEventListener('notificationclick', (event) => {
  event.notification.close()
  const target = (event.notification.data && event.notification.data.url) || '/m/'
  event.waitUntil(
    self.clients.matchAll({ type: 'window', includeUncontrolled: true }).then((clientList) => {
      // 已有打开页面：聚焦并让页面自行路由（postMessage 通知）
      for (const client of clientList) {
        if ('focus' in client) {
          client.postMessage({ type: 'push-click', url: target })
          return client.focus()
        }
      }
      // 没有打开页面：新开目标地址
      if (self.clients.openWindow) {
        return self.clients.openWindow(target)
      }
    })
  )
})

/** 收到推送 → 展示系统通知 */
self.addEventListener('push', (event) => {
  let payload = { title: 'EDOP 消息提醒', body: '您有一条新消息', url: '/m/' }
  try {
    if (event.data) {
      const data = event.data.json()
      payload = {
        title: data.title || payload.title,
        body: data.body || payload.body,
        url: data.url || payload.url
      }
    }
  } catch (e) {
    // 非 JSON payload 按文本展示
    try {
      payload.body = event.data.text()
    } catch (e2) {
      /* 保持默认文案 */
    }
  }
  event.waitUntil(
    self.registration.showNotification(payload.title, {
      body: payload.body,
      icon: ICON_URL,
      badge: ICON_URL,
      tag: 'edop-message',
      renotify: true,
      data: { url: payload.url }
    })
  )
})

/** SW 消息通道：页面设置图标角标（Badge API） */
self.addEventListener('message', (event) => {
  const data = event.data || {}
  if (data.type === 'set-badge' && self.navigator.setAppBadge) {
    if (data.count > 0) {
      self.navigator.setAppBadge(data.count > 99 ? 99 : data.count)
    } else {
      self.navigator.clearAppBadge().catch(() => {})
    }
  }
})
