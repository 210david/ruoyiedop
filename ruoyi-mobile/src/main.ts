import { createApp } from 'vue'
import Vant from 'vant'
import 'vant/lib/index.css'
import 'virtual:uno.css'
import '@/styles/tokens.css'
import '@/styles/index.scss'
import App from './App.vue'
import AppIcon from '@/components/base/AppIcon.vue'
import router from './router'
import pinia from './store'

// 桌面端调试时模拟 touch 事件
if (import.meta.env.DEV) {
  import('@vant/touch-emulator')
}

const app = createApp(App)
app.use(pinia).use(router).use(Vant)
// 覆盖 Vant 全局图标组件：无效图标名统一降级为兜底图标，避免留白
app.component('van-icon', AppIcon)
app.component('VanIcon', AppIcon)
app.mount('#app')
