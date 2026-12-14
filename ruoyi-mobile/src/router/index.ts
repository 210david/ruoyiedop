import { createRouter, createWebHashHistory, type RouteRecordRaw } from 'vue-router'
import { getToken } from '@/utils/auth'
import AppLayout from '@/layouts/AppLayout.vue'

const routes: RouteRecordRaw[] = [
  {
    path: '/',
    component: AppLayout,
    redirect: '/home',
    children: [
      {
        path: 'home',
        name: 'Home',
        component: () => import('@/views/home/index.vue'),
        meta: { title: '首页' }
      },
      {
        path: 'apps',
        name: 'Apps',
        component: () => import('@/views/apps/index.vue'),
        meta: { title: '应用' }
      },
      {
        path: 'apps/settings',
        name: 'AppsSettings',
        component: () => import('@/views/apps/settings.vue'),
        meta: { title: '常用应用设置' }
      },
      {
        path: 'workflow',
        name: 'Workflow',
        component: () => import('@/views/flow/index.vue'),
        meta: { title: '工作流' }
      },
      {
        path: 'messages',
        name: 'Messages',
        component: () => import('@/views/messages/index.vue'),
        meta: { title: '消息' }
      },
      {
        path: 'profile',
        name: 'Profile',
        component: () => import('@/views/profile/index.vue'),
        meta: { title: '我的' }
      }
    ]
  },
  // 旧入口兼容重定向
  { path: '/workbench', redirect: '/home' },
  { path: '/todo', redirect: '/home' },
  { path: '/flow', redirect: '/workflow' },
  {
    path: '/messages/:messageId',
    name: 'MessagesDetail',
    component: () => import('@/views/messages/detail.vue'),
    meta: { title: '消息详情' }
  },
  {
    path: '/wms',
    name: 'Wms',
    component: () => import('@/views/wms/index.vue'),
    meta: { title: '仓库管理' }
  },
  {
    path: '/wms/alerts',
    name: 'WmsAlerts',
    component: () => import('@/views/wms/alerts/index.vue'),
    meta: { title: '库存预警' }
  },
  {
    path: '/wms/inventory',
    name: 'WmsInventory',
    component: () => import('@/views/wms/inventory/index.vue'),
    meta: { title: '库存查询' }
  },
  {
    path: '/wms/scan/inbound',
    name: 'WmsScanInbound',
    component: () => import('@/views/wms/scan/inbound.vue'),
    meta: { title: '扫码收货' }
  },
  {
    path: '/wms/scan/outbound',
    name: 'WmsScanOutbound',
    component: () => import('@/views/wms/scan/outbound.vue'),
    meta: { title: '扫码发货' }
  },
  {
    path: '/wms/inbound/create',
    name: 'WmsInboundCreate',
    component: () => import('@/views/wms/inbound/create.vue'),
    meta: { title: '新建入库' }
  },
  {
    path: '/wms/inbound',
    name: 'WmsInbound',
    component: () => import('@/views/wms/inbound/index.vue'),
    meta: { title: '入库单' }
  },
  {
    path: '/wms/inbound/:orderId',
    name: 'WmsInboundDetail',
    component: () => import('@/views/wms/inbound/detail.vue'),
    meta: { title: '入库单详情' }
  },
  {
    path: '/wms/outbound/create',
    name: 'WmsOutboundCreate',
    component: () => import('@/views/wms/outbound/create.vue'),
    meta: { title: '新建出库' }
  },
  {
    path: '/wms/outbound',
    name: 'WmsOutbound',
    component: () => import('@/views/wms/outbound/index.vue'),
    meta: { title: '出库单' }
  },
  {
    path: '/wms/outbound/:orderId',
    name: 'WmsOutboundDetail',
    component: () => import('@/views/wms/outbound/detail.vue'),
    meta: { title: '出库单详情' }
  },
  {
    path: '/wms/move',
    name: 'WmsMove',
    component: () => import('@/views/wms/move/index.vue'),
    meta: { title: '调拨 / 移库' }
  },
  {
    path: '/wms/stocktake',
    name: 'WmsStockTake',
    component: () => import('@/views/wms/stocktake/index.vue'),
    meta: { title: '盘点' }
  },
  {
    path: '/wms/stocktake/:takeId',
    name: 'WmsStockTakeDetail',
    component: () => import('@/views/wms/stocktake/detail.vue'),
    meta: { title: '盘点详情' }
  },
  {
    path: '/dms',
    name: 'Dms',
    component: () => import('@/views/dms/index.vue'),
    meta: { title: '设备管理' }
  },
  {
    path: '/dms/equipment',
    name: 'DmsEquipment',
    component: () => import('@/views/dms/equipment/index.vue'),
    meta: { title: '设备台账' }
  },
  {
    path: '/dms/equipment/:equipmentId',
    name: 'DmsEquipmentDetail',
    component: () => import('@/views/dms/equipment/detail.vue'),
    meta: { title: '设备详情' }
  },
  {
    path: '/dms/scan',
    name: 'DmsScan',
    component: () => import('@/views/dms/scan/index.vue'),
    meta: { title: '扫码查设备' }
  },
  {
    path: '/dms/inspection',
    name: 'DmsInspection',
    component: () => import('@/views/dms/inspection/index.vue'),
    meta: { title: '点检任务' }
  },
  {
    path: '/dms/inspection/:taskId',
    name: 'DmsInspectionDetail',
    component: () => import('@/views/dms/inspection/detail.vue'),
    meta: { title: '执行点检' }
  },
  {
    path: '/dms/workorder',
    name: 'DmsWorkOrder',
    component: () => import('@/views/dms/workorder/index.vue'),
    meta: { title: '维修工单' }
  },
  {
    path: '/dms/workorder/create',
    name: 'DmsWorkOrderCreate',
    component: () => import('@/views/dms/workorder/create.vue'),
    meta: { title: '故障报修' }
  },
  {
    path: '/dms/workorder/:orderId',
    name: 'DmsWorkOrderDetail',
    component: () => import('@/views/dms/workorder/detail.vue'),
    meta: { title: '工单详情' }
  },
  {
    path: '/dms/pm',
    name: 'DmsPmPlan',
    component: () => import('@/views/dms/pm/index.vue'),
    meta: { title: '保养计划' }
  },
  {
    path: '/dms/part/create',
    name: 'DmsPartCreate',
    component: () => import('@/views/dms/part/create.vue'),
    meta: { title: '新增出库' }
  },
  {
    path: '/dms/part',
    name: 'DmsPart',
    component: () => import('@/views/dms/part/index.vue'),
    meta: { title: '备件出库' }
  },
  {
    path: '/dms/part/:recordId',
    name: 'DmsPartDetail',
    component: () => import('@/views/dms/part/detail.vue'),
    meta: { title: '出库详情' }
  },
  {
    path: '/flow/launch/create',
    name: 'FlowLaunchCreate',
    component: () => import('@/views/flow/launch/create.vue'),
    meta: { title: '发起申请' }
  },
  {
    path: '/flow/launch',
    name: 'FlowLaunch',
    component: () => import('@/views/flow/launch/index.vue'),
    meta: { title: '发起申请' }
  },
  {
    path: '/flow/todo',
    name: 'FlowTodo',
    component: () => import('@/views/flow/list/index.vue'),
    meta: { title: '待办流程', flowMode: 'todo' }
  },
  {
    path: '/flow/done',
    name: 'FlowDone',
    component: () => import('@/views/flow/list/index.vue'),
    meta: { title: '已办流程', flowMode: 'done' }
  },
  {
    path: '/flow/mine',
    name: 'FlowMine',
    component: () => import('@/views/flow/list/index.vue'),
    meta: { title: '我发起的', flowMode: 'mine' }
  },
  {
    path: '/flow/task/:taskId',
    name: 'FlowTaskDetail',
    component: () => import('@/views/flow/detail/index.vue'),
    meta: { title: '流程详情' }
  },
  {
    path: '/flow/instance/:instanceId',
    name: 'FlowInstanceDetail',
    component: () => import('@/views/flow/detail/index.vue'),
    meta: { title: '流程详情' }
  },
  {
    path: '/flow/draft/:draftId',
    name: 'FlowDraftDetail',
    component: () => import('@/views/flow/draft/index.vue'),
    meta: { title: '草稿详情' }
  },
  {
    path: '/login',
    name: 'Login',
    component: () => import('@/views/login/index.vue'),
    meta: { title: '登录', public: true }
  },
  {
    path: '/:pathMatch(.*)*',
    redirect: '/home'
  }
]

const router = createRouter({
  // 移动端壳内加载使用 hash 模式，免去 nginx history 回退配置
  history: createWebHashHistory(),
  routes,
  scrollBehavior: () => ({ top: 0 })
})

router.beforeEach((to) => {
  const token = getToken()
  if (!token && !to.meta.public) {
    return { path: '/login', query: { redirect: to.fullPath } }
  }
  if (token && to.path === '/login') {
    return { path: '/home' }
  }
  return true
})

router.afterEach((to) => {
  const appTitle = import.meta.env.VITE_APP_TITLE
  const pageTitle = to.meta.title as string | undefined
  document.title = pageTitle ? `${pageTitle} - ${appTitle}` : appTitle
})

export default router
