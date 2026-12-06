import auth from '@/plugins/auth'
import router, { constantRoutes, dynamicRoutes } from '@/router'
import { getRouters } from '@/api/menu'
import { getToken } from '@/utils/auth'
import Layout from '@/layout/index'
import ParentView from '@/components/ParentView'
import InnerLink from '@/layout/components/InnerLink'

// 匹配views里面所有的.vue文件
const modules = import.meta.glob('./../../views/**/*.vue')

const usePermissionStore = defineStore(
  'permission',
  {
    state: () => ({
      routes: [],
      addRoutes: [],
      defaultRoutes: [],
      topbarRouters: [],
      sidebarRouters: [],
      /** 生成这些路由时所用的登录 token：token 变化即判定路由失效，需重新生成 */
      loadedToken: ''
    }),
    actions: {
      setRoutes(routes) {
        this.addRoutes = routes
        this.routes = constantRoutes.concat(routes)
      },
      setDefaultRoutes(routes) {
        this.defaultRoutes = constantRoutes.concat(routes)
      },
      setTopbarRoutes(routes) {
        this.topbarRouters = routes
      },
      setSidebarRouters(routes) {
        this.sidebarRouters = routes
      },
      generateRoutes(roles) {
        return new Promise(resolve => {
          // 向后端请求路由数据
          getRouters().then(res => {
            // 过滤掉大屏路由（已在 constantRoutes 中注册为独立全屏页面）
            const filteredData = filterScreenRoute(res.data)
            const sdata = JSON.parse(JSON.stringify(filteredData))
            const rdata = JSON.parse(JSON.stringify(filteredData))
            const defaultData = JSON.parse(JSON.stringify(filteredData))
            const sidebarRoutes = filterAsyncRouter(sdata)
            collapseSingleChild(sidebarRoutes)
            const rewriteRoutes = filterAsyncRouter(rdata, false, true)
            const defaultRoutes = filterAsyncRouter(defaultData)
            const asyncRoutes = filterDynamicRoutes(dynamicRoutes)
            asyncRoutes.forEach(route => { router.addRoute(route) })
            this.setRoutes(rewriteRoutes)
            this.setSidebarRouters(constantRoutes.concat(sidebarRoutes))
            this.setDefaultRoutes(sidebarRoutes)
            this.setTopbarRoutes(defaultRoutes)
            // 记录生成时的 token，用于判断路由是否对应当前登录态
            this.loadedToken = getToken() || ''
            resolve(rewriteRoutes)
          })
        })
      }
    }
  })

/**
 * 目录下只有一个可见子菜单时，折叠为一条菜单直接指向该子菜单。
 *
 * RuoYi 侧边栏的 hasOneShowingChild 依赖 alwaysShow 为 false 才会折叠，
 * 而后端对有子菜单的目录一律返回 alwaysShow = true。
 * 这里放开折叠，避免出现「业务全景图 > 业务全景图」这种同名双层菜单。
 */
function collapseSingleChild(routes) {
  routes.forEach(route => {
    const visible = (route.children || []).filter(child => !child.hidden)
    if (visible.length === 1) {
      route.alwaysShow = false
    }
  })
}

// 过滤掉大屏路由（已在 constantRoutes 中注册为独立全屏页面，防止动态路由覆盖）
function filterScreenRoute(routes) {
  return routes.filter(route => {
    // 检查当前路由路径是否包含大屏路径
    if (route.path && route.path.includes('dashboard/screen')) {
      return false
    }
    // 递归检查子路由
    if (route.children && route.children.length) {
      route.children = filterScreenRoute(route.children)
    }
    return true
  })
}

// 遍历后台传来的路由字符串，转换为组件对象
function filterAsyncRouter(asyncRouterMap, lastRouter = false, type = false) {
  return asyncRouterMap.filter(route => {
    if (type && route.children) {
      route.children = filterChildren(route.children)
    }
    // 菜单query参数解析（支持 {"k":v} JSON 与 inspType=OQC 两种格式），转为路由query对象供页面预置筛选
    if (typeof route.query === 'string' && route.query) {
      const raw = route.query.trim()
      let queryObj = {}
      if (raw.startsWith('{')) {
        try {
          const parsed = JSON.parse(raw)
          if (parsed && typeof parsed === 'object') queryObj = parsed
        } catch (e) { /* 非法JSON按空query处理 */ }
      } else {
        raw.split('&').forEach(pair => {
          const idx = pair.indexOf('=')
          if (idx > 0) queryObj[pair.slice(0, idx)] = decodeURIComponent(pair.slice(idx + 1))
        })
      }
      route.query = queryObj
    }
    if (route.component) {
      // Layout ParentView 组件特殊处理
      if (route.component === 'Layout') {
        route.component = Layout
      } else if (route.component === 'ParentView') {
        route.component = ParentView
      } else if (route.component === 'InnerLink') {
        route.component = InnerLink
      } else {
        route.component = loadView(route.component)
      }
    }
    if (route.children != null && route.children && route.children.length) {
      route.children = filterAsyncRouter(route.children, route, type)
    } else {
      delete route['children']
      delete route['redirect']
    }
    return true
  })
}

function filterChildren(childrenMap, lastRouter = false) {
  var children = []
  childrenMap.forEach(el => {
    el.path = lastRouter ? lastRouter.path + '/' + el.path : el.path
    if (el.children && el.children.length && el.component === 'ParentView') {
      children = children.concat(filterChildren(el.children, el))
    } else {
      children.push(el)
    }
  })
  return children
}

// 动态路由遍历，验证是否具备权限
export function filterDynamicRoutes(routes) {
  const res = []
  routes.forEach(route => {
    if (route.permissions) {
      if (auth.hasPermiOr(route.permissions)) {
        res.push(route)
      }
    } else if (route.roles) {
      if (auth.hasRoleOr(route.roles)) {
        res.push(route)
      }
    }
  })
  return res
}

export const loadView = (view) => {
  let res
  for (const path in modules) {
    const dir = path.split('views/')[1].split('.vue')[0]
    if (dir === view) {
      res = () => modules[path]()
    }
  }
  return res
}

export default usePermissionStore
