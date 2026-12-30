import { createWebHistory, createRouter } from 'vue-router'
/* Layout */
import Layout from '@/layout'

/**
 * Note: 路由配置项
 *
 * hidden: true                     // 当设置 true 的时候该路由不会再侧边栏出现 如401，login等页面，或者如一些编辑页面/edit/1
 * alwaysShow: true                 // 当你一个路由下面的 children 声明的路由大于1个时，自动会变成嵌套的模式--如组件页面
 *                                  // 只有一个时，会将那个子路由当做根路由显示在侧边栏--如引导页面
 *                                  // 若你想不管路由下面的 children 声明的个数都显示你的根路由
 *                                  // 你可以设置 alwaysShow: true，这样它就会忽略之前定义的规则，一直显示根路由
 * redirect: noRedirect             // 当设置 noRedirect 的时候该路由在面包屑导航中不可被点击
 * name:'router-name'               // 设定路由的名字，一定要填写不然使用<keep-alive>时会出现各种问题
 * query: '{"id": 1, "name": "ry"}' // 访问路由的默认传递参数
 * roles: ['admin', 'common']       // 访问路由的角色权限
 * permissions: ['a:a:a', 'b:b:b']  // 访问路由的菜单权限
 * meta : {
    noCache: true                   // 如果设置为true，则不会被 <keep-alive> 缓存(默认 false)
    title: 'title'                  // 设置该路由在侧边栏和面包屑中展示的名字
    icon: 'svg-name'                // 设置该路由的图标，对应路径src/assets/icons/svg
    breadcrumb: false               // 如果设置为false，则不会在breadcrumb面包屑中显示
    activeMenu: '/system/user'      // 当路由设置了该属性，则会高亮相对应的侧边栏。
  }
 */

// 公共路由
export const constantRoutes = [
  {
    path: '/redirect',
    component: Layout,
    hidden: true,
    children: [
      {
        path: '/redirect/:path(.*)',
        component: () => import('@/views/redirect/index.vue')
      }
    ]
  },
  {
    path: '/login',
    component: () => import('@/views/login'),
    hidden: true
  },
  {
    // 系统授权独立页（泛微模式：未授权/到期时强制进入，不进入系统）
    // 注意：不能用 /license，vite dev 会把该 URL 当作根目录 LICENSE 文件返回纯文本
    path: '/licenseActivate',
    component: () => import('@/views/system/license/index'),
    hidden: true
  },
  {
    path: '/register',
    component: () => import('@/views/register'),
    hidden: true
  },
  {
    // 接口文档独立访问页（免登录，可直接分享URL访问）
    path: '/apidoc',
    component: () => import('@/views/tool/apidoc/index.vue'),
    hidden: true,
    meta: { title: '接口文档', standalone: true }
  },
  {
    // 开放接口文档独立访问页（免登录）
    path: '/openapi-doc',
    component: () => import('@/views/tool/openapidoc/index.vue'),
    hidden: true,
    meta: { title: '开放接口文档', standalone: true }
  },
  // P3-15: H5公开报名页（无需登录，不使用Layout，必须放在404 catch-all之前）
  {
    path: '/h5/register/:activityId',
    component: () => import('@/views/h5/register/index.vue'),
    name: 'H5Register',
    hidden: true,
    meta: { title: '活动报名' }
  },
  // P3-15: 签到扫描页（无需登录）
  {
    path: '/h5/signin',
    component: () => import('@/views/h5/signin/index.vue'),
    name: 'H5SignIn',
    hidden: true,
    meta: { title: '活动签到' }
  },
  // 设备全生命周期监控大屏（独立全屏页面，不走Layout，需登录）
  {
    path: '/dms/dashboard/screen',
    component: () => import('@/views/dms/equipment/screen.vue'),
    name: 'EquipmentDashboardScreen',
    hidden: true,
    meta: { title: '设备全生命周期监控大屏' }
  },
  // 质量检验报告打印页（独立全屏页面，不走Layout，需登录）
  {
    path: '/qms/task-report/index',
    component: () => import('@/views/qms/task/report'),
    name: 'QmsTaskReport',
    hidden: true,
    meta: { title: '检验报告打印' }
  },
  {
    // 流程发起独立页（新标签页打开，全屏独立页面，需登录）
    path: '/flow/launch/create',
    component: () => import('@/views/flowable/launch/index.vue'),
    hidden: true,
    meta: { title: '发起流程', standalone: true }
  },
  {
    // 流程详情独立页（新标签页打开，承载 FlowDetail，需登录）
    path: '/flow/detail/create',
    component: () => import('@/views/flowable/detail/index.vue'),
    hidden: true,
    meta: { title: '流程详情', standalone: true }
  },
  {
    // 任务办理独立页（新标签页打开，待办点标题/办理进入，需登录）
    path: '/flow/task/handle',
    component: () => import('@/views/flowable/handle/index.vue'),
    hidden: true,
    meta: { title: '任务办理', standalone: true }
  },
  {
    // 消息中心独立页（EDOP 桌面端 iframe 嵌入,跳过 Layout）
    path: '/message/standalone',
    component: () => import('@/views/system/message/index.vue'),
    hidden: true,
    meta: { title: '消息中心', standalone: true }
  },
  {
    path: "/:pathMatch(.*)*",
    component: () => import('@/views/error/404'),
    hidden: true
  },
  {
    path: '/401',
    component: () => import('@/views/error/401'),
    hidden: true
  },
  {
    path: '',
    component: Layout,
    redirect: '/index',
    children: [
      {
        path: '/index',
        component: () => import('@/views/index'),
        name: 'Index',
        meta: { title: '工作台', icon: 'dashboard', affix: true }
      }
    ]
  },
  {
    path: '/lock',
    component: () => import('@/views/lock'),
    hidden: true,
    meta: { title: '锁定屏幕' }
  },
  {
    // 系统启用引导（所有登录用户可达：普通用户引导不依赖菜单授权）
    path: '/system/setupGuide',
    component: Layout,
    hidden: true,
    children: [
      {
        path: '',
        component: () => import('@/views/system/setupGuide/index'),
        name: 'SetupGuideEntry',
        meta: { title: '系统启用引导', icon: 'checkbox' }
      }
    ]
  },
  {
    path: '/user',
    component: Layout,
    hidden: true,
    redirect: 'noredirect',
    children: [
      {
        path: 'profile/:activeTab?',
        component: () => import('@/views/system/user/profile/index'),
        name: 'Profile',
        meta: { title: '个人中心', icon: 'user' }
      },
      {
        path: 'connector-auth',
        component: () => import('@/views/system/connectorAuth/index'),
        name: 'ConnectorAuth',
        meta: { title: 'AI 连接器授权', icon: 'key' }
      }
    ]
  }
]

// 动态路由，基于用户权限动态去加载
export const dynamicRoutes = [
  {
    path: '/system/user-auth',
    component: Layout,
    hidden: true,
    permissions: ['system:user:edit'],
    children: [
      {
        path: 'role/:userId(\\d+)',
        component: () => import('@/views/system/user/authRole'),
        name: 'AuthRole',
        meta: { title: '分配角色', activeMenu: '/system/org-user/user' }
      }
    ]
  },
  {
    path: '/system/role-auth',
    component: Layout,
    hidden: true,
    permissions: ['system:role:edit'],
    children: [
      {
        path: 'user/:roleId(\\d+)',
        component: () => import('@/views/system/role/authUser'),
        name: 'AuthUser',
        meta: { title: '分配用户', activeMenu: '/system/org-user/role' }
      }
    ]
  },
  {
    path: '/system/dict-data',
    component: Layout,
    hidden: true,
    permissions: ['system:dict:list'],
    children: [
      {
        path: 'index/:dictId(\\d+)',
        component: () => import('@/views/system/dict/data'),
        name: 'Data',
        meta: { title: '字典数据', activeMenu: '/system/dict' }
      }
    ]
  },
  {
    path: '/monitor/job-log',
    component: Layout,
    hidden: true,
    permissions: ['monitor:job:list'],
    children: [
      {
        path: 'index/:jobId(\\d+)',
        component: () => import('@/views/monitor/job/log'),
        name: 'JobLog',
        meta: { title: '调度日志', activeMenu: '/monitor/job' }
      }
    ]
  },
  {
    path: '/tool/gen-edit',
    component: Layout,
    hidden: true,
    permissions: ['tool:gen:edit'],
    children: [
      {
        path: 'index/:tableId(\\d+)',
        component: () => import('@/views/tool/gen/editTable'),
        name: 'GenEdit',
        meta: { title: '修改生成配置', activeMenu: '/tool/gen' }
      }
    ]
  },
  {
    path: '/mk/activity-detail',
    component: Layout,
    hidden: true,
    permissions: ['marketing:activity:query'],
    children: [
      {
        path: ':activityId(\\d+)',
        component: () => import('@/views/mk/activity/detail'),
        name: 'MkActivityDetail',
        meta: { title: '活动详情', activeMenu: '/mk/activity/list', noCache: true }
      }
    ]
  },
  {
    path: '/mk/content-detail',
    component: Layout,
    hidden: true,
    permissions: ['marketing:content:query'],
    children: [
      {
        path: ':contentId(\\d+)',
        component: () => import('@/views/mk/content/detail'),
        name: 'MkContentDetail',
        meta: { title: '内容详情', activeMenu: '/mk/promotion/content', noCache: true }
      }
    ]
  },
  {
    path: '/mk/contact-detail',
    component: Layout,
    hidden: true,
    permissions: ['marketing:contact:query'],
    children: [
      {
        path: ':contactId(\\d+)',
        component: () => import('@/views/mk/contact/detail'),
        name: 'MkContactDetail',
        meta: { title: '联系人详情', activeMenu: '/mk/customer/contact' }
      }
    ]
  },
  {
    path: '/mk/lead-detail',
    component: Layout,
    hidden: true,
    permissions: ['marketing:lead:query'],
    children: [
      {
        path: ':leadId(\\d+)',
        component: () => import('@/views/mk/lead/detail'),
        name: 'MkLeadDetail',
        meta: { title: '线索详情', activeMenu: '/mk/lead/list' }
      }
    ]
  },
  {
    path: '/mk/customer-detail',
    component: Layout,
    hidden: true,
    permissions: ['marketing:customer:query'],
    children: [
      {
        path: ':customerId(\\d+)',
        component: () => import('@/views/mk/customer/detail'),
        name: 'MkCustomerDetail',
        meta: { title: '客户详情', activeMenu: '/mk/customer/list' }
      }
    ]
  },
]

const router = createRouter({
  history: createWebHistory(),
  routes: constantRoutes,
  scrollBehavior(to, from, savedPosition) {
    if (savedPosition) {
      return savedPosition
    }
    return { top: 0 }
  },
})

export default router
