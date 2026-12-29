import { get, post, put, request } from '@/utils/request'
import type { PageQuery, PageResult, ReqOpts } from './wms'

export type { PageQuery, PageResult }

function page<T>(url: string, params: PageQuery, opts?: ReqOpts): Promise<PageResult<T>> {
  return get<T[]>(url, params, opts) as unknown as Promise<PageResult<T>>
}

/* ==================== 设备台账 ==================== */

export interface DmsEquipment {
  equipmentId: number
  equipmentCode: string
  assetCode?: string
  equipmentName: string
  categoryId?: number
  categoryName?: string
  model?: string
  serialNumber?: string
  manufacturer?: string
  supplier?: string
  purchaseDate?: string
  installDate?: string
  retireDate?: string
  originalValue?: number | string
  deptId?: number
  deptName?: string
  installLocation?: string
  /** 字典 dms_equipment_status：0在用 1闲置 2维修中 3停机 4故障 5报废 */
  equipmentStatus?: string
  /** 字典 dms_equipment_level：0关键 1重要 2一般 3辅助 */
  equipmentLevel?: string
  warrantyDate?: string
  responsibleId?: number
  responsibleName?: string
  equipmentImage?: string
  attachmentUrl?: string
  status?: string
  remark?: string
  createTime?: string
}

export function listEquipment(params: PageQuery) {
  return page<DmsEquipment>('/dms/equipment/list', params)
}

export function getEquipment(equipmentId: number | string) {
  return get<DmsEquipment>(`/dms/equipment/${equipmentId}`)
}

/** 设备状态分布计数（台账页可点筛选，2026-12-21） */
export function getEquipmentStatusSummary(opts?: ReqOpts) {
  return get<Record<string, number>>('/dms/equipment/countByStatus', undefined, opts)
}

/** 设备卡底提示：报修未闭环天数/本月点检次数/最近点检结论 */
export interface EquipmentCardHint {
  repairOpenDays: number
  stoppedDays: number
  monthInspectionCount: number
  lastInspectionDate: string | null
  lastInspectionAbnormal: boolean | null
}

export function getEquipmentCardHints(equipmentIds: string, opts?: ReqOpts) {
  return get<Record<string, EquipmentCardHint>>(
    '/dms/equipment/cardHints',
    { equipmentIds },
    opts
  )
}

/** 设备履历计数：点检/保养/维修（详情页 hero，2026-12-21） */
export interface EquipmentHistCounts {
  inspectionCount: number
  pmCount: number
  repairCount: number
}

export function getEquipmentHistCounts(equipmentId: number | string, opts?: ReqOpts) {
  return get<EquipmentHistCounts>(`/dms/equipment/histCounts/${equipmentId}`, undefined, opts)
}

/** 设备维修履历（工单） */
export function getEquipmentHistory(
  equipmentId: number | string,
  params: PageQuery = { pageNum: 1, pageSize: 50 }
) {
  return page<DmsWorkOrder>(`/dms/equipment/history/${equipmentId}`, params)
}

/* ==================== 点检 ==================== */

export interface DmsInspectionTask {
  taskId: number
  taskNo: string
  routeId?: number
  routeName?: string
  planDate?: string
  inspectorId?: number
  inspectorName?: string
  /** 字典 dms_inspection_status：0待执行 1执行中 2已完成 */
  taskStatus?: string
  overdueFlag?: string
  startTime?: string
  completeTime?: string
  abnormalCount?: number
  resultData?: string
  photoUrls?: string
  remark?: string
}

export interface DmsInspectionRoute {
  routeId: number
  routeName: string
  routeCode?: string
  deptId?: number
  deptName?: string
  cycleType?: string
  cycleValue?: number
  equipmentIds?: string
  inspectionItems?: string
  status?: string
}

export function listInspectionTasks(params: PageQuery) {
  return page<DmsInspectionTask>('/dms/inspection/task/list', params)
}

export function getInspectionTask(taskId: number | string) {
  return get<DmsInspectionTask>(`/dms/inspection/task/${taskId}`)
}

export function countInspectionStatus(opts?: ReqOpts) {
  return get<Record<string, number | string>>('/dms/inspection/task/countByStatus', undefined, opts)
}

export function startInspectionTask(taskId: number | string) {
  return put(`/dms/inspection/task/start/${taskId}`)
}

export interface InspectionCompletePayload {
  taskId: number
  taskNo?: string
  taskStatus?: string
  abnormalCount: number
  resultData: string
  photoUrls?: string | null
  inspectorId?: number
  inspectorName?: string
}

export function completeInspectionTask(data: InspectionCompletePayload) {
  return put('/dms/inspection/task/complete', data)
}

export function getInspectionRoute(routeId: number | string) {
  return get<DmsInspectionRoute>(`/dms/inspection/route/${routeId}`)
}

export function listInspectionRoutes(params: PageQuery) {
  return page<DmsInspectionRoute>('/dms/inspection/route/list', params)
}

/* ==================== 维修工单 ==================== */

export interface DmsWorkOrder {
  orderId: number
  orderNo: string
  equipmentId?: number
  equipmentCode?: string
  equipmentName?: string
  /** 字典 dms_order_type：0故障报修 1PM维护 2点检整改 3临时任务 4改造安装 */
  orderType?: string
  faultDescription?: string
  photoUrls?: string
  reporterId?: number
  reporterName?: string
  reportTime?: string
  /** 字典 dms_priority：0紧急 1高 2中 3低 */
  priority?: string
  /** 字典 dms_order_status：0新建 1已派工 2已接单 3处理中 4已完成 5已验收 6已撤销 7驳回重做 */
  orderStatus?: string
  assigneeId?: number
  assigneeName?: string
  assignTime?: string
  arriveTime?: string
  slaResponseDeadline?: string
  slaProcessDeadline?: string
  slaTimeoutStatus?: string
  slaEscalated?: string
  faultCause?: string
  repairMeasure?: string
  sparePartsUsed?: string
  taskChecklist?: string
  repairCost?: number | string
  downtimeDuration?: number | string
  completeTime?: string
  completeRemark?: string
  deviationReason?: string
  assignerId?: number
  assignerName?: string
  verifierId?: number
  verifierName?: string
  verifyTime?: string
  verifyOpinion?: string
  rating?: number
  createBy?: string
  createTime?: string
  remark?: string
}

export interface DmsWorkOrderLog {
  logId?: number
  orderId?: number
  orderNo?: string
  fromStatus?: string
  toStatus?: string
  action?: string
  actionName?: string
  operatorName?: string
  remark?: string
  createTime?: string
}

export function listWorkOrders(params: PageQuery, opts?: ReqOpts) {
  return page<DmsWorkOrder>('/dms/workorder/list', params, opts)
}

export function getWorkOrder(orderId: number | string) {
  return get<DmsWorkOrder>(`/dms/workorder/${orderId}`)
}

export function countWorkOrderStatus(opts?: ReqOpts) {
  return get<Record<string, number | string>>('/dms/workorder/countByStatus', undefined, opts)
}

export function addWorkOrder(data: Partial<DmsWorkOrder>) {
  return post('/dms/workorder', data)
}

export function dispatchWorkOrder(data: Partial<DmsWorkOrder>) {
  return put('/dms/workorder/dispatch', data)
}

export function acceptWorkOrder(orderId: number | string) {
  return put(`/dms/workorder/accept/${orderId}`)
}

export function processWorkOrder(orderId: number | string) {
  return put(`/dms/workorder/process/${orderId}`)
}

export function completeWorkOrder(data: Partial<DmsWorkOrder>) {
  return put('/dms/workorder/complete', data)
}

/** 改派：状态 1（已派工）把工单改派给其他维修人（与 PC 派工同一 payload 口径） */
export function reassignWorkOrder(data: Partial<DmsWorkOrder>) {
  return put('/dms/workorder/reassign', data)
}

/** 验收：状态 4（已完成）→ 5（已验收），验收人必填，可带评分与验收意见 */
export function verifyWorkOrder(data: Partial<DmsWorkOrder>) {
  return put('/dms/workorder/verify', data)
}

/** 驳回重做：状态 4 → 7，驳回原因必填（放在 verifyOpinion，与 PC 一致） */
export function rejectWorkOrder(data: Partial<DmsWorkOrder>) {
  return put('/dms/workorder/reject', data)
}

export function cancelWorkOrder(orderId: number | string) {
  return put(`/dms/workorder/cancel/${orderId}`)
}

/** 删除工单（PC 列表任意行可删除） */
export function delWorkOrder(orderId: number | string) {
  return request({ url: `/dms/workorder/${orderId}`, method: 'delete' })
}

export function getWorkOrderLog(orderId: number | string) {
  return get<DmsWorkOrderLog[]>(`/dms/workorder/log/${orderId}`)
}

/* ==================== PM 保养计划 ==================== */

export interface DmsPmPlan {
  planId: number
  planName: string
  equipmentId?: number
  equipmentCode?: string
  equipmentName?: string
  categoryId?: number
  categoryName?: string
  triggerType?: string
  cycleValue?: number
  cycleUnit?: string
  taskList?: string
  sparePartList?: string
  estimatedHours?: number | string
  advanceDays?: number
  autoAssign?: string
  assigneeId?: number
  assigneeName?: string
  lastExecuteTime?: string
  nextExecuteTime?: string
  status?: string
  remark?: string
}

export function listPmPlans(params: PageQuery, opts?: ReqOpts) {
  return page<DmsPmPlan>('/dms/pmplan/list', params, opts)
}

export function generatePmWorkOrder(planId: number | string) {
  return post(`/dms/pmplan/generate/${planId}`)
}

/* ==================== 设备变更日志 ==================== */

export interface DmsEquipmentLog {
  logId?: number
  equipmentId?: number
  equipmentCode?: string
  equipmentName?: string
  changeType?: string
  fieldLabel?: string
  oldValue?: string
  newValue?: string
  changeReason?: string
  operatorName?: string
  createTime?: string
}

/** 设备变更日志（PC 台账详情「变更日志」页签同口径） */
export function listEquipmentLogs(params: PageQuery) {
  return page<DmsEquipmentLog>('/dms/equipment/log/list', params)
}

/* ==================== 备件出库（PC dms/partout 同口径） ==================== */

/** 出库类型字典 dms_partout_type：1工单领用 2调拨 3报废 4盘点调整 */
export interface PartOutRecord {
  recordId: number
  documentCode?: string
  targetType?: string
  partId?: number
  stockId?: number
  partCode?: string
  partName?: string
  unit?: string
  warehouseName?: string
  quantity?: number | string
  operateDate?: string
  receiver?: string
  supplierOrDept?: string
  deptId?: number
  operatorName?: string
  remark?: string
  refType?: string
  refId?: number
  refNo?: string
  createTime?: string
  /** 出库前库存快照（新建表单用） */
  currentStock?: number | string
}

export function listPartOuts(params: PageQuery) {
  return page<PartOutRecord>('/dms/sparepart/record/list', { ...params, moveType: 'not0' })
}

/** 出库记录按类型计数：1工单领用/2调拨/3报废/4盘点调整（台账 stat3，2026-12-21） */
export function getPartOutTypeSummary(opts?: ReqOpts) {
  return get<Record<string, number>>('/dms/sparepart/record/countByType', undefined, opts)
}

/** 备件按类型计数（chips 计数，2026-12-21） */
export function getPartTypeSummary(opts?: ReqOpts) {
  return get<Record<string, number>>('/dms/sparepart/countByType', undefined, opts)
}

export function getPartOut(recordId: number | string) {
  return get<PartOutRecord>(`/dms/sparepart/record/${recordId}`)
}

/** 出库操作（后端 stockMove：扣减库存 + 写流水 + 生成出库单号） */
export function addPartOut(data: Partial<PartOutRecord>) {
  return post('/dms/sparepart/stockMove', { ...data, moveType: '1', sourceType: '1' })
}

export function delPartOut(recordId: number | string) {
  return request({ url: `/dms/sparepart/record/${recordId}`, method: 'delete' })
}

/** 备件库存台账（出库选备件：仅展示有库存的，与 PC SparepartPicker source=stock 同口径） */
export interface PartStockRow {
  stockId: number
  partId?: number
  partCode?: string
  partName?: string
  partType?: string
  specModel?: string
  unit?: string
  currentStock?: number | string
  warehouseName?: string
}

export function listPartStocks(params: PageQuery) {
  return page<PartStockRow>('/dms/sparepart/stock/list', params)
}
