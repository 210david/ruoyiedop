import router from './router'
import { ElMessage } from 'element-plus'
import NProgress from 'nprogress'
import 'nprogress/nprogress.css'
import { getToken } from '@/utils/auth'
import { isHttp, isPathMatch } from '@/utils/validate'
import { isRelogin } from '@/utils/request'
import useUserStore from '@/store/modules/user'
import useLockStore from '@/store/modules/lock'
import useSettingsStore from '@/store/modules/settings'
import usePermissionStore from '@/store/modules/permission'
import useTagsViewStore from '@/store/modules/tagsView'
import { hitShortcut } from '@/api/home'
import { getSetupGuideStatus } from '@/api/system/setupGuide'
import { getLicenseStatus } from '@/api/system/license'

NProgress.configure({ showSpinner: false })

const whiteList = ['/login', '/register', '/apidoc', '/openapi-doc', '/h5/register/**', '/h5/signin']
const SETUP_GUIDE_PATH = '/system/setupGuide'
const LICENSE_PATH = '/licenseActivate'

const isWhiteList = (path) => {
  return whiteList.some(pattern => isPathMatch(pattern, path))
}

/**
 * 动态路由是否尚未初始化（或已失效）。
 *
 * 不能用 roles.length === 0 判断：登录页在跳转前已调用 getInfo() 填充 roles，
 * 此时守卫会误认为"已初始化"而跳过 generateRoutes()，导致首次登录菜单为空
 * （刷新页面后 Pinia 状态重置，守卫重新走初始化流程，菜单才出现）。
 *
 * 这里改用"当前 token 是否对应当前已生成的路由"判断：
 * - 首次登录：sidebarRouters 为空 → 需要生成；
 * - 同一浏览器换账号/重新登录：token 变化 → 旧路由作废，需要重新生成。
 */
const isRouterNotReady = () => {
  const permissionStore = usePermissionStore()
  if (permissionStore.sidebarRouters.length === 0) {
    return true
  }
  const token = getToken()
  return !!token && permissionStore.loadedToken !== token
}

router.beforeEach(async (to, from) => {
  NProgress.start()
  if (getToken()) {
    to.meta.title && useSettingsStore().setTitle(to.meta.title)
    const isLock = useLockStore().isLock
    if (to.path === '/login') {
      NProgress.done()
      return { path: '/' }
    }
    if (isWhiteList(to.path)) {
      return true
    }
    // 授权检查（泛微模式）：已登录但系统未授权/已过期 → 自动退出回登录页；
    // 登录页保持正常展示，登录提交时校验不通过才进入独立授权页（见 login.vue）。
    // 未登录直接访问 /license 时无 token，走下方"没有token"分支重定向登录页。
    if (to.path !== LICENSE_PATH && !useUserStore().licenseChecked) {
      useUserStore().licenseChecked = true
      try {
        const res = await getLicenseStatus()
        if (res.data && res.data.blocked) {
          await useUserStore().logOut()
          ElMessage.error('系统授权已到期，请使用管理员账号登录后进行授权')
          NProgress.done()
          return { path: '/login' }
        }
      } catch (e) {
        // 状态接口异常时放行，业务接口由后端拦截器兜底
      }
    }
    if (isLock && to.path !== '/lock') {
      NProgress.done()
      return { path: '/lock' }
    }
    if (!isLock && to.path === '/lock') {
      NProgress.done()
      return { path: '/' }
    }
    if (isRouterNotReady()) {
      isRelogin.show = true
      try {
        // 拉取user_info信息（登录页已拉取过则跳过，避免重复请求）
        if (useUserStore().roles.length === 0) {
          await useUserStore().getInfo()
        }
        // 加载首页配置（系统名称/Logo），失败静默不影响登录
        useSettingsStore().loadHomeConfig()
        isRelogin.show = false
        // 根据roles权限生成可访问的路由
        const accessRoutes = await usePermissionStore().generateRoutes()
        accessRoutes.forEach(route => {
          if (!isHttp(route.path)) {
            router.addRoute(route)
          }
        })
        // 重新导航到目标路由，确保动态路由已注册
        return { ...to, replace: true }
      } catch (err) {
        await useUserStore().logOut()
        ElMessage.error(err)
        return { path: '/' }
      }
    }
    // 系统启用引导：所有用户每次登录检测一次；未完成且开关开启时自动进入对应引导。
    // 完全静默：接口未部署/失败均不影响正常使用
    if (to.path !== SETUP_GUIDE_PATH && !useUserStore().setupGuideRedirected) {
      useUserStore().setupGuideRedirected = true
      try {
        const res = await getSetupGuideStatus()
        const data = res.data || {}
        if (data.guideEnabled !== false && !data.completed) {
          NProgress.done()
          return { path: SETUP_GUIDE_PATH }
        }
      } catch (e) {
        // 静默跳过
      }
    }
    return true
  } else {
    // 没有token
    if (isWhiteList(to.path)) {
      // 在免登录白名单，直接进入
      return true
    }
    NProgress.done()
    return `/login?redirect=${to.fullPath}` // 否则全部重定向到登录页
  }
})

router.afterEach((to) => {
  NProgress.done()
  // 保存当前访问的路由到 sessionStorage，超时重新登录时用于恢复
  if (to.path && !isWhiteList(to.path) && to.path !== '/login') {
    useTagsViewStore().saveLastRoute(to)
    recordMenuVisit(to)
  }
})

/**
 * 记录菜单访问频次（供首页「常用功能」自动沉淀，同时作为新人任务完成判定依据）
 *
 * 只上报真实业务页面：跳过首页、个人中心、白名单；
 * 同一路径 5 分钟内不重复上报，后端另有 60 秒去重保护。
 * 上报失败静默处理，绝不影响正常导航。
 */
let lastVisit = { path: '', time: 0 }
const VISIT_SKIP_PREFIX = ['/user', '/system', '/monitor', '/tool', '/redirect']
function recordMenuVisit(to) {
  const path = to.path
  if (!path || path === '/' || path === '/index') {
    return
  }
  if (VISIT_SKIP_PREFIX.some(prefix => path.startsWith(prefix))) {
    return
  }
  const now = Date.now()
  if (lastVisit.path === path && now - lastVisit.time < 300000) {
    return
  }
  lastVisit = { path, time: now }
  const seg = path.split('/').filter(Boolean)[0]
  hitShortcut({
    path,
    title: to.meta?.title || '',
    icon: to.meta?.icon || '',
    module: seg ? '/' + seg : ''
  }).catch(() => {})
}
