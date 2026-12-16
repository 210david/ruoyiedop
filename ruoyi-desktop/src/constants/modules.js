/**
 * 业务模块中心 — 共享数据源
 *
 * Workbench.vue (工作台宫格) 和 ModuleCenter.vue (完整模块中心) 都从此处读.
 * 单一数据源, 一处改处处生效.
 */

/** 模块分类 */
export const CATEGORIES = [
  { key: 'all',       label: '全部', emoji: '🧩' },
  { key: 'flow',      label: '流程中心', emoji: '📋' },
  { key: 'business',  label: '业务管理', emoji: '🏢' },
  { key: 'decision',  label: '决策分析', emoji: '📊' },
  { key: 'ai',        label: 'AI 智能',  emoji: '🤖' },
  { key: 'system',    label: '系统集成', emoji: '⚙️' },
]

/** 所有业务模块定义 */
export const ALL_APPS = [
  // ====== 流程中心 ======
  { key:'flowable',    name:'流程中心',     menuKey:'flow',        category:'flow',
    path:'/flow/todo',                   color:'#ef4444', emoji:'📋',
    desc:'待办 / 已办 / 发起流程',
    tags:['审批','待办','流程'] },

  // ====== 业务管理 ======
  { key:'business-map',name:'业务全景图',   menuKey:'business-map',category:'business',
    path:'/business-map/index',          color:'#22c55e', emoji:'🗺️',
    desc:'全系统可视化总览',
    tags:['全景','可视化'] },
  { key:'wms',         name:'仓储管理',     menuKey:'wms',         category:'business',
    path:'/wms/inv/list',                color:'#0ea5e9', emoji:'📦',
    desc:'出入库 / 库存 / 盘点',
    tags:['库存','物流'] },
  { key:'dms',         name:'设备管理',     menuKey:'dms',         category:'business',
    path:'/dms/base/equipment',          color:'#f97316', emoji:'🔧',
    desc:'设备台账 / 维保 / 巡检',
    tags:['设备','资产'] },
  { key:'mk',          name:'营销管理',     menuKey:'mk',          category:'business',
    path:'/mk/customer/list',            color:'#8b5cf6', emoji:'💼',
    desc:'客户 / 商机 / 合同',
    tags:['客户','销售'] },
  { key:'pms',         name:'采购管理',     menuKey:'pms',         category:'business',
    path:'/pms/supplierAp',              color:'#06b6d4', emoji:'🛒',
    desc:'供应商 / 采购单 / 到货',
    tags:['采购','供应商'] },
  { key:'hr',          name:'人力资源',     menuKey:'hr',          category:'business',
    path:'/hr/org/employee',             color:'#ec4899', emoji:'👥',
    desc:'组织架构 / 员工档案 / 考勤',
    tags:['人事','组织'] },
  { key:'oa',          name:'综合办公',     menuKey:'oa',          category:'business',
    path:'/oa/seal',                     color:'#f59e0b', emoji:'📋',
    desc:'印章 / 公文 / 会议',
    tags:['办公','印章'] },
  { key:'mms',         name:'生产管控',     menuKey:'mms',         category:'business',
    path:'/mms/workorder-group/workorder',color:'#3b82f6', emoji:'🏭',
    desc:'工单 / 报工 / 生产日报',
    tags:['生产','工单'] },
  { key:'pdm',         name:'产品设计',     menuKey:'pdm',         category:'business',
    path:'/pdm/product/index',           color:'#6366f1', emoji:'📐',
    desc:'产品档案 / BOM / 图纸',
    tags:['产品','设计'] },
  { key:'safety',      name:'安全生产',     menuKey:'safety',      category:'business',
    path:'/safety/arch/enterprise',      color:'#dc2626', emoji:'🛡️',
    desc:'一企一档 / 隐患排查 / 培训',
    tags:['安全','合规'] },
  { key:'qms',         name:'质量管理',     menuKey:'qms',         category:'business',
    path:'/qms/inspect/task',            color:'#14b8a6', emoji:'✅',
    desc:'质量检验 / 不合格品 / SPC',
    tags:['质检','质量'] },

  // ====== 决策分析 ======
  { key:'fin',         name:'财务管理',     menuKey:'fin',         category:'decision',
    path:'/fin/report/index',            color:'#10b981', emoji:'💰',
    desc:'财务报表 / 总账 / 应收应付',
    tags:['财务','报表'] },
  { key:'bi',          name:'决策驾驶舱',   menuKey:'bi',          category:'decision',
    path:'/bi/dashboard',                color:'#0284c7', emoji:'📊',
    desc:'BI 指标看板 / 经营分析',
    tags:['BI','看板'] },

  // ====== AI 智能 ======
  { key:'ai',          name:'AI 中心',      menuKey:'ai',          category:'ai',
    path:'/ai/qa',                       color:'#7c3aed', emoji:'🤖',
    desc:'知识问答 / AI 助手 / 模型',
    tags:['AI','智能'] },

  // ====== 系统集成 ======
  { key:'message',     name:'消息中心',     menuKey:'system',      category:'system',
    path:'/message/standalone',          color:'#a855f7', emoji:'🔔',
    desc:'系统通知 / 审批消息 / 预警',
    tags:['消息','通知'] },
  { key:'integration', name:'系统集成',     menuKey:'integration', category:'system',
    path:'/integration/attendance',      color:'#64748b', emoji:'🔗',
    desc:'钉钉 / 企业微信 / 第三方',
    tags:['集成','钉钉'] },
]

/**
 * 白名单: 每个模块固定跳到用户期望的核心页面.
 * key = menuKey, value = ruoyi-ui 内部路由路径.
 * 这些路径必须在 /getRouters 返回值里存在才会生效 (Workbench.vue 里有兜底逻辑).
 */
export const PREFERRED_PATHS = {
  flow:        '/flow/todo',
  'business-map': '/business-map/index',
  wms:         '/wms/inv/list',
  dms:         '/dms/base/equipment',
  mk:          '/mk/customer/list',
  pms:         '/pms/supplierAp',
  hr:          '/hr/org/employee',
  oa:          '/oa/seal',
  mms:         '/mms/workorder-group/workorder',
  pdm:         '/pdm/product/index',
  safety:      '/safety/arch/enterprise',
  qms:         '/qms/inspect/task',
  fin:         '/fin/report/index',
  bi:          '/bi/dashboard',
  ai:          '/ai/qa',
  integration: '/integration/attendance',
  system:      '/message/standalone',
}
