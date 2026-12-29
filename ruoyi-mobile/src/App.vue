<template>
  <router-view />
</template>

<script setup lang="ts">
import { onBeforeUnmount, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { isPushSupported } from '@/utils/webPush'

const router = useRouter()

let pushClickHandler: ((event: MessageEvent) => void) | null = null

onMounted(() => {
  // 注册 Service Worker（Web Push 接收 + 通知点击；不支持的环境静默跳过）
  if (isPushSupported()) {
    navigator.serviceWorker
      .register('/sw.js')
      .then((reg) => {
        // 通知点击唤醒已打开的页面：按推送携带的地址路由
        pushClickHandler = (event: MessageEvent) => {
          const data = event.data || {}
          if (data.type === 'push-click' && data.url) {
            try {
              const target = new URL(data.url, window.location.origin)
              // 只接受本站地址（hash 路由形如 /m/#/messages/1）
              const route = target.hash.replace(/^#/, '') || '/home'
              router.push(route).catch(() => undefined)
            } catch {
              router.push('/home').catch(() => undefined)
            }
          }
        }
        navigator.serviceWorker.addEventListener('message', pushClickHandler)
        // SW 更新：新 SW 接管后页面下次进入自动生效，不强制刷新打断使用
        reg.update().catch(() => undefined)
      })
      .catch(() => undefined)
  }
})

onBeforeUnmount(() => {
  if (pushClickHandler) {
    navigator.serviceWorker.removeEventListener('message', pushClickHandler)
    pushClickHandler = null
  }
})
</script>
