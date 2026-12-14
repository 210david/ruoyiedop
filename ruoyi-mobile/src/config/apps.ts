import type { Tone } from '@/mock/workbench'

/** 应用条目：key 同时用作常用应用收藏与频次统计的标识 */
export interface AppConfig {
  key: string
  name: string
  desc: string
  icon: string
  tone: Tone
  path: string
}

export interface AppGroup {
  key: string
  name: string
  apps: AppConfig[]
}

/** 全部应用（按业务分组，应用页平铺展示） */
export const appGroups: AppGroup[] = [
  {
    key: 'wms',
    name: '仓库管理',
    apps: [
      { key: 'wms-home', name: '仓库管理', desc: '库存与出入库', icon: 'logistics', tone: 'primary', path: '/wms' },
      { key: 'wms-inbound', name: '入库单', desc: '收货与上架', icon: 'orders-o', tone: 'primary', path: '/wms/inbound' },
      { key: 'wms-receive', name: '扫码收货', desc: '扫码办理入库', icon: 'scan', tone: 'success', path: '/wms/scan/inbound' },
      { key: 'wms-outbound', name: '出库单', desc: '拣货与复核', icon: 'notes-o', tone: 'warning', path: '/wms/outbound' },
      { key: 'wms-pick', name: '扫码发货', desc: '扫码拣货出库', icon: 'scan', tone: 'danger', path: '/wms/scan/outbound' },
      { key: 'wms-move', name: '调拨移库', desc: '库间调拨', icon: 'exchange', tone: 'primary', path: '/wms/move' },
      { key: 'wms-stocktake', name: '盘点', desc: '盘点与差异', icon: 'balance-o', tone: 'warning', path: '/wms/stocktake' },
      { key: 'wms-inventory', name: '库存查询', desc: '库存与批次', icon: 'search', tone: 'success', path: '/wms/inventory' },
      { key: 'wms-alerts', name: '库存预警', desc: '不足与临期', icon: 'warning-o', tone: 'danger', path: '/wms/alerts' }
    ]
  },
  {
    key: 'dms',
    name: '设备管理',
    apps: [
      { key: 'dms-home', name: '设备管理', desc: '台账与作业', icon: 'cluster-o', tone: 'warning', path: '/dms' },
      { key: 'dms-equipment', name: '设备台账', desc: '档案与履历', icon: 'apps-o', tone: 'primary', path: '/dms/equipment' },
      { key: 'dms-scan', name: '扫码查设备', desc: '扫编码查档案', icon: 'scan', tone: 'success', path: '/dms/scan' },
      { key: 'dms-inspection', name: '点检任务', desc: '按路线点检', icon: 'records', tone: 'warning', path: '/dms/inspection' },
      { key: 'dms-report', name: '故障报修', desc: '发起维修工单', icon: 'warning-o', tone: 'danger', path: '/dms/workorder/create' },
      { key: 'dms-workorder', name: '维修工单', desc: '接单与完工', icon: 'setting-o', tone: 'primary', path: '/dms/workorder' },
      { key: 'dms-pm', name: '保养计划', desc: '到期与派工', icon: 'clock-o', tone: 'success', path: '/dms/pm' }
    ]
  },
  {
    key: 'flow',
    name: '流程管理',
    apps: [
      { key: 'flow-home', name: '流程中心', desc: '待办与已办', icon: 'guide-o', tone: 'success', path: '/workflow' },
      { key: 'flow-todo', name: '待办流程', desc: '待我审批', icon: 'todo-list-o', tone: 'warning', path: '/flow/todo' },
      { key: 'flow-done', name: '已办流程', desc: '我办理过的', icon: 'passed', tone: 'primary', path: '/flow/done' },
      { key: 'flow-mine', name: '我发起的', desc: '我提交的流程', icon: 'records-o', tone: 'success', path: '/flow/mine' }
    ]
  }
]

/** 全部应用平铺 */
export const allApps: AppConfig[] = appGroups.flatMap((group) => group.apps)

/**
 * 常用应用候选池：只收一级模块（各业务组的模块首页，如仓库管理/设备管理/流程中心）。
 * 二级功能（库存查询、点检任务、待办流程等）不再进入候选，用户进模块后再选。
 */
export const favoriteCandidateApps: AppConfig[] = appGroups
  .map((group) => group.apps.find((app) => app.key === `${group.key}-home`))
  .filter((app): app is AppConfig => !!app)

export function findApp(key: string): AppConfig | undefined {
  return allApps.find((app) => app.key === key)
}

/** 首页「待办提醒」角标格：对接各模块统计接口 */
export interface TodoBadgeApp {
  key: string
  name: string
  icon: string
  tone: Tone
  path: string
}

export const todoBadgeApps: TodoBadgeApp[] = [
  { key: 'badge-receive', name: '待收货', icon: 'logistics', tone: 'warning', path: '/wms/inbound' },
  { key: 'badge-pick', name: '待拣货', icon: 'orders-o', tone: 'primary', path: '/wms/outbound' },
  { key: 'badge-inspection', name: '待点检', icon: 'records', tone: 'warning', path: '/dms/inspection' },
  { key: 'badge-pm', name: '待保养', icon: 'clock-o', tone: 'primary', path: '/dms/pm' },
  { key: 'badge-repair', name: '待维修', icon: 'setting-o', tone: 'danger', path: '/dms/workorder' },
  { key: 'badge-approve', name: '待审批', icon: 'guide-o', tone: 'success', path: '/flow/todo' }
]

/** 常用应用默认收藏（首次使用，仅一级模块） */
export const defaultFavoriteKeys = ['wms-home', 'dms-home', 'flow-home']
