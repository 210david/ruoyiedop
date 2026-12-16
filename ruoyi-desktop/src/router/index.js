import { createRouter, createWebHashHistory } from 'vue-router'
import { useAuthStore } from '@/stores/auth'
import { hasConfig, setServerUrl, sameOriginServerUrl } from '@/utils/serverConfig'
import { syncSsoCookie } from '@/utils/sso'

const routes = [
  // 首次启动:服务器地址配置页
  { path: '/setup', name: 'Setup', component: () => import('@/views/ServerConfig.vue') },
  // 下载主页(未登录用户先看到这里)
  // 登录态直接进工作台（托盘常驻/开机自启时不该停在下载推广页），否则看下载页
  // 已登录 → 工作台；客户端（无 token）→ 登录页；浏览器 → 下载页（下载页只负责下载，不再有网页端入口）
  { path: '/', redirect: () => {
      if (localStorage.getItem('edop_token')) return '/home'
      if (window.electronAPI && window.electronAPI.setBadge) return '/login'
      return '/download'
    } },
  { path: '/download', name: 'Download', component: () => import('@/views/DownloadView.vue') },
  // 登录 + 工作台
  { path: '/login', name: 'Login', component: () => import('@/views/Login.vue') },
  { path: '/home', name: 'Home', component: () => import('@/views/Home.vue'), meta: { requiresAuth: true } },
  // 其他未知路径回到下载页
  { path: '/:pathMatch(.*)*', redirect: '/download' }
]

const router = createRouter({
  history: createWebHashHistory(),
  routes,
  scrollBehavior() { return { top: 0 } }
})

router.beforeEach((to, from, next) => {
  // ========== 服务器地址 ==========
  // 生产期 SPA 由服务器下发, 当前站点就是目标服务器 → 自动写入, 用户无需手填
  // 开发期(热部署)请求走 vite proxy, 不需要也不应该停在配置页
  if (!hasConfig() && to.path !== '/setup') {
    if (import.meta.env.DEV) {
      // 开发期直接放行
    } else {
      const auto = sameOriginServerUrl()
      if (auto) {
        setServerUrl(auto)
      } else {
        next('/setup')
        return
      }
    }
  }

  const auth = useAuthStore()
  // 只要本地有 token，就保持管理端 Admin-Token Cookie 存在（含刚启动停在下载页的场景），
  // 这样任何 iframe / 新标签打开管理端都不会再要求登录
  if (auth.token) syncSsoCookie(auth.token)
  // 需鉴权的页面 → 没 token 跳 login
  if (to.meta.requiresAuth && !auth.token) {
    next('/login')
  }
  // 已登录用户访问 login → 直接进工作台(download 页面允许已登录用户访问)
  else if (to.path === '/login' && auth.token) {
    next('/home')
  } else {
    next()
  }
})

export default router
