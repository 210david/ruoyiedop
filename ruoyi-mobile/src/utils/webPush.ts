/**
 * 移动端 Web Push（浏览器推送）
 *
 * 能力边界（2026-12）：
 * - Chrome/Edge/Android：Notification Permission + Push 订阅 + 图标角标(Badge API) 全支持，
 *   「添加到主屏」的 PWA 和浏览器标签页在未打开时都能收到系统通知；
 * - iOS Safari（16.4+）：仅「添加到主屏」的 PWA 支持 Push（必须是 standalone 模式）；
 * - 微信/钉钉内置 WebView：不支持 Push，入口自动隐藏；
 * - 未支持的浏览器一切静默降级，不影响正常使用。
 *
 * 服务端：/app-api/push/config 拿开关与 VAPID 公钥；/subscribe 登记；/unsubscribe 退订。
 */

import { get, request } from '@/utils/request'

export interface PushConfig {
  enabled?: boolean
  publicKey?: string
}

/** 判定当前环境是否支持 Web Push（不支持时设置入口隐藏） */
export function isPushSupported(): boolean {
  try {
    return (
      'serviceWorker' in navigator &&
      'PushManager' in window &&
      'Notification' in window &&
      !/MicroMessenger|DingTalk|Feishu|Lark/i.test(navigator.userAgent)
    )
  } catch {
    return false
  }
}

/** 拉取后端推送配置：开关 + VAPID 公钥（关闭或未配置时不启用） */
export async function fetchPushConfig(): Promise<PushConfig> {
  const res = await get<PushConfig>('/app-api/push/config')
  return res.data || {}
}

/** 当前通知权限 */
export function notificationPermission(): NotificationPermission | 'unsupported' {
  if (!('Notification' in window)) return 'unsupported'
  return Notification.permission
}

/**
 * 完整订阅流程：注册 SW → 申请通知权限 → pushManager.subscribe → 登记后端
 * 已订阅时直接刷新登记（key 可能轮换）
 */
export async function subscribePush(): Promise<'subscribed' | 'denied' | 'unsupported'> {
  if (!isPushSupported()) return 'unsupported'
  const config = await fetchPushConfig()
  if (!config.enabled || !config.publicKey) return 'unsupported'

  const registration = await navigator.serviceWorker.register('/sw.js')
  await navigator.serviceWorker.ready

  // 通知权限：必须在用户手势内调用 requestPermission（UI 侧保证）
  let permission = Notification.permission
  if (permission === 'default') {
    permission = await Notification.requestPermission()
  }
  if (permission !== 'granted') return 'denied'

  const options: PushSubscriptionOptionsInit = {
    userVisibleOnly: true,
    applicationServerKey: urlBase64ToUint8Array(config.publicKey)
  }
  let subscription = await registration.pushManager.getSubscription()
  if (!subscription) {
    subscription = await registration.pushManager.subscribe(options)
  } else {
    // 公钥轮换后旧订阅与服务器不一致：重新订阅
    const existingKey = subscription.options.applicationServerKey
    if (existingKey && options.applicationServerKey && typeof existingKey !== 'string') {
      const sameKey = areKeysEqual(existingKey as unknown as BufferSource, options.applicationServerKey)
      if (!sameKey) {
        await subscription.unsubscribe()
        subscription = await registration.pushManager.subscribe(options)
      }
    }
  }

  const subJson = subscription.toJSON() as {
    endpoint?: string
    keys?: { p256dh?: string; auth?: string }
  }
  if (!subJson.endpoint || !subJson.keys?.p256dh || !subJson.keys?.auth) {
    return 'unsupported'
  }
  await request({
    url: '/app-api/push/subscribe',
    method: 'post',
    data: { endpoint: subJson.endpoint, keys: subJson.keys }
  })
  return 'subscribed'
}

/** 退订：浏览器端退订 + 后端删除记录（失败不阻塞浏览器退订） */
export async function unsubscribePush(): Promise<void> {
  try {
    if (!('serviceWorker' in navigator)) return
    const registration = await navigator.serviceWorker.getRegistration('/sw.js')
    const subscription = await registration?.pushManager.getSubscription()
    if (!subscription) return
    const subJson = subscription.toJSON() as { endpoint?: string }
    if (subJson.endpoint) {
      try {
        await request({
          url: '/app-api/push/unsubscribe',
          method: 'delete',
          data: { endpoint: subJson.endpoint }
        })
      } catch {
        // 后端退订失败不阻塞本地退订（端点失效时后端会自动清理）
      }
    }
    await subscription.unsubscribe()
  } catch {
    // 静默：退订失败不影响使用
  }
}

/** 把 VAPID 公钥（Base64URL）转为订阅接口要的 Uint8Array */
function urlBase64ToUint8Array(base64String: string): Uint8Array {
  const padding = '='.repeat((4 - (base64String.length % 4)) % 4)
  const base64 = (base64String + padding).replace(/-/g, '+').replace(/_/g, '/')
  const raw = atob(base64)
  const output = new Uint8Array(raw.length)
  for (let i = 0; i < raw.length; i++) {
    output[i] = raw.charCodeAt(i)
  }
  return output
}

/** 比较 applicationServerKey（轮换检测）；入参类型因浏览器差异较大，运行时校验 */
function areKeysEqual(a: unknown, b: unknown): boolean {
  if (!a || !b) return true
  const toBytes = (v: unknown): Uint8Array | null => {
    if (v instanceof ArrayBuffer) return new Uint8Array(v)
    if (ArrayBuffer.isView(v)) return new Uint8Array(v.buffer, v.byteOffset, v.byteLength)
    return null
  }
  const av = toBytes(a)
  const bv = toBytes(b)
  if (!av || !bv) return true
  if (av.length !== bv.length) return false
  for (let i = 0; i < av.length; i++) {
    if (av[i] !== bv[i]) return false
  }
  return true
}

/**
 * 设置系统级图标角标（未读数）
 * 仅 Chrome/Edge/Android（含添加到主屏的 PWA）支持；不支持时静默跳过。
 */
export async function setAppBadge(count: number): Promise<void> {
  try {
    const nav = navigator as Navigator & {
      setAppBadge?: (count?: number) => Promise<void>
      clearAppBadge?: () => Promise<void>
    }
    if (typeof nav.setAppBadge !== 'function') return
    if (count > 0) {
      await nav.setAppBadge(count > 99 ? 99 : count)
    } else {
      await nav.clearAppBadge()
    }
  } catch {
    // 静默
  }
}
