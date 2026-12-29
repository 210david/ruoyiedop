import { get, post, put, request } from '@/utils/request'

/** RuoYi 分页响应：总数与数据行平铺在响应体顶层 */
export interface PageResult<T> {
  code: number
  msg: string
  total: number
  rows: T[]
}

export interface PageQuery {
  pageNum: number
  pageSize: number
  [key: string]: any
}

export interface WmsInventory {
  inventoryId: number
  materialId?: number
  materialCode: string
  materialName: string
  specModel?: string
  unit?: string
  warehouseId?: number
  warehouseName?: string
  locationId?: number
  locationCode?: string
  locationName?: string
  areaName?: string
  batchNo?: string
  productionDate?: string
  expiryDate?: string
  qty: number | string
  lockQty: number | string
  updateTime?: string
}

export interface WmsInboundOrderDetail {
  detailId: number
  orderId: number
  materialId?: number
  materialCode: string
  materialName: string
  specModel?: string
  unit?: string
  planQty: number | string
  receivedQty?: number | string
  putawayQty?: number | string
  batchNo?: string
  productionDate?: string
  expiryDate?: string
  locationId?: number
  locationCode?: string
  locationName?: string
}

export interface WmsInboundOrder {
  orderId: number
  orderNo: string
  /** 0=采购入库 1=生产入库 2=退货入库 3=调拨入库 */
  orderType: string
  supplierId?: number
  supplierName?: string
  warehouseId?: number
  warehouseName?: string
  /** 0=草稿 1=待收货 2=待上架 3=已完成 4=已作废 */
  status: string
  inboundDate?: string
  completeDate?: string
  totalQty?: number | string
  detailList?: WmsInboundOrderDetail[]
}

export interface WmsOutboundOrderDetail {
  detailId: number
  orderId: number
  materialId?: number
  materialCode: string
  materialName: string
  specModel?: string
  unit?: string
  batchNo?: string
  planQty: number | string
  actualQty?: number | string
  pickQty?: number | string
  locationId?: number
  locationCode?: string
  locationName?: string
}

export interface WmsOutboundOrder {
  orderId: number
  orderNo: string
  /** 0=销售出库 1=领料出库 2=调拨出库 3=退货出库 */
  orderType: string
  warehouseId?: number
  warehouseName?: string
  /** 0=草稿 1=待拣货 2=复核中 3=已完成 4=已作废 */
  status: string
  waveNo?: string
  outboundDate?: string
  completeDate?: string
  totalQty?: number | string
  detailList?: WmsOutboundOrderDetail[]
}

/** 库存预警条目 */
export interface WmsStockAlert {
  /** low_stock=库存不足 overstock=库存积压 near_expiry=临期 expired=过期 negative_stock=负库存 */
  alertType: string
  materialId?: number
  materialCode?: string
  materialName?: string
  specModel?: string
  unit?: string
  materialType?: string
  safetyStockMin?: number | string
  safetyStockMax?: number | string
  warehouseId?: number
  warehouseName?: string
  qty?: number | string
  productionDate?: string
  expiryDate?: string
  daysUntilExpiry?: number
  expiryAlertDays?: number
  batchNo?: string
  isExpiryManage?: string
}

/** 预警汇总：alertType + count */
export interface WmsAlertSummary {
  alertType: string
  count: number
}

function page<T>(url: string, params: PageQuery, opts?: ReqOpts): Promise<PageResult<T>> {
  return get<T[]>(url, params, opts) as unknown as Promise<PageResult<T>>
}

/** 请求选项：统计类调用传 { suppressError: true } 静默失败，由页面自行降级展示 */
export interface ReqOpts {
  suppressError?: boolean
}

/** 库存分页查询 */
export function listInventory(params: PageQuery) {
  return page<WmsInventory>('/wms/inventory/list', params)
}

/** 入库单分页查询 */
export function listInbound(params: PageQuery, opts?: ReqOpts) {
  return page<WmsInboundOrder>('/wms/inbound/list', params, opts)
}

/** 入库单详情（含明细） */
export function getInbound(orderId: number | string) {
  return get<WmsInboundOrder>(`/wms/inbound/${orderId}`)
}

/** 出库单分页查询 */
export function listOutbound(params: PageQuery, opts?: ReqOpts) {
  return page<WmsOutboundOrder>('/wms/outbound/list', params, opts)
}

/** 出库单详情（含明细） */
export function getOutbound(orderId: number | string) {
  return get<WmsOutboundOrder>(`/wms/outbound/${orderId}`)
}

/** 出库拣货：按明细行记录拣货数量，全部拣完后自动完成并扣减库存 */
export function pickOutbound(
  orderId: number | string,
  detailId: number | string,
  pickQty: number
) {
  return put(`/wms/outbound/pick/${orderId}/${detailId}`, undefined, {
    params: { pickQty }
  })
}

/** 草稿出库单提交（PC 状态 0 的「提交」按钮同口径） */
export function submitOutboundOrder(orderId: number | string) {
  return put(`/wms/outbound/submit/${orderId}`)
}

/** 删除出库单（仅草稿可删，与 PC 状态 0 的「删除」同口径） */
export function delOutboundOrder(orderId: number | string) {
  return request({ url: `/wms/outbound/${orderId}`, method: 'delete' })
}

/** 入库收货：按明细行记录实收数量；仓库级仓库会同步入库 */
export function receiveInbound(orderId: number | string, detailId: number | string, receivedQty: number) {
  return put(`/wms/inbound/receive/${orderId}/${detailId}`, undefined, {
    params: { receivedQty }
  })
}

/** 草稿入库单提交（PC 状态 0 的「提交」按钮同口径） */
export function submitInboundOrder(orderId: number | string) {
  return put(`/wms/inbound/submit/${orderId}`)
}

/** 删除入库单（仅草稿可删，与 PC 状态 0 的「删除」同口径） */
export function delInboundOrder(orderId: number | string) {
  return request({ url: `/wms/inbound/${orderId}`, method: 'delete' })
}

/** 入库上架：启用库位管理的仓库必须传 locationId */
export function putawayInbound(
  orderId: number | string,
  detailId: number | string,
  putawayQty: number,
  locationId?: number | string | null
) {
  const params: Record<string, any> = { putawayQty }
  if (locationId) params.locationId = locationId
  return put(`/wms/inbound/putaway/${orderId}/${detailId}`, undefined, { params })
}

export interface WmsWarehouseInfo {
  warehouseId: number
  warehouseName?: string
  warehouseCode?: string
  /** 1=启用库位管理 0=仓库级管理 */
  enableLocation?: number
}

export interface WmsLocation {
  warehouseId: number
  warehouseCode: string
  warehouseName?: string
}

/** 查询仓库详情（判断库位管理模式） */
export function getWarehouse(warehouseId: number | string) {
  return get<WmsWarehouseInfo>(`/wms/warehouse/${warehouseId}`)
}

/** 查询仓库下的库位列表 */
export function listLocations(params: PageQuery) {
  return page<WmsLocation>('/wms/warehouse/location/list', params)
}

/** 库存预警汇总（各类型条数） */
export function getStockAlertSummary(opts?: ReqOpts) {
  return get<WmsAlertSummary[]>('/wms/stockAlert/summary', undefined, opts)
}

/** 库存预警明细分页 */
export function listStockAlerts(params: PageQuery) {
  return page<WmsStockAlert>('/wms/stockAlert/list', params)
}

/* ==================== 开单基础数据 ==================== */

/** 仓库下拉（仅仓库层级节点） */
export function listWarehouseOptions(params: PageQuery = { pageNum: 1, pageSize: 999 }) {
  return page<WmsWarehouseInfo>('/wms/warehouse/warehouseList', params)
}

/** 仓区下拉（仅启用库位管理的仓库有数据） */
export function listAreaOptions(params: PageQuery) {
  return page<WmsWarehouseInfo>('/wms/warehouse/area/list', params)
}

export interface WmsSupplierOption {
  supplierId: number
  supplierCode?: string
  supplierName: string
  supplierShortName?: string
  supplierType?: string
}

/** 供应商下拉（默认只取启用状态） */
export function listSupplierOptions(params: PageQuery) {
  return page<WmsSupplierOption>('/wms/supplier/list', params)
}

export interface WmsMaterialOption {
  materialId: number
  materialCode: string
  materialName: string
  specModel?: string
  unit?: string
  /** 1=启用批次管理 */
  isBatchManage?: string
  /** 1=启用效期管理 */
  isExpiryManage?: string
}

/** 物料下拉 */
export function listMaterialOptions(params: PageQuery) {
  return page<WmsMaterialOption>('/wms/material/list', params)
}

/* ==================== 入库 / 出库开单 ==================== */

export interface InboundCreateLine {
  materialId?: number
  materialCode?: string
  materialName?: string
  specModel?: string
  unit?: string
  planQty?: number | string
  batchNo?: string
  productionDate?: string
  unitPrice?: number | string
  isBatchManage?: string
  isExpiryManage?: string
}

export interface InboundCreatePayload {
  orderType: string
  supplierId?: number
  supplierName?: string
  warehouseId?: number
  warehouseName?: string
  inboundDate?: string
  remark?: string
  detailList: InboundCreateLine[]
}

/** 保存入库单并提交（仓库启用库位管理时，进入待收货） */
export function addInboundOrder(data: InboundCreatePayload) {
  return post('/wms/inbound', data)
}

/** 保存入库并直接入库（仓库级仓库，保存即完成） */
export function saveAndReceiveInboundOrder(data: InboundCreatePayload) {
  return post('/wms/inbound/saveAndReceive', data)
}

export interface OutboundCreateLine {
  inventoryId?: number
  materialId?: number
  materialCode?: string
  materialName?: string
  specModel?: string
  unit?: string
  batchNo?: string
  locationId?: number
  locationCode?: string
  locationName?: string
  availableQty?: number | string
  planQty?: number | string
}

export interface OutboundCreatePayload {
  orderType: string
  warehouseId?: number
  warehouseName?: string
  outboundDate?: string
  remark?: string
  detailList: OutboundCreateLine[]
}

/** 保存出库单并提交（仓库级仓库直接完成扣库存，启用库位则进入待拣货） */
export function addOutboundOrder(data: OutboundCreatePayload) {
  return post('/wms/outbound', data)
}

/* ==================== 调拨（移库） ==================== */

export interface WmsMoveOrder {
  moveId: number
  moveNo: string
  fromWarehouseId?: number
  fromWarehouseName?: string
  toWarehouseId?: number
  toWarehouseName?: string
  materialId?: number
  materialCode?: string
  materialName?: string
  unit?: string
  batchNo?: string
  fromLocationId?: number
  fromLocationName?: string
  toLocationId?: number
  toLocationName?: string
  moveQty?: number | string
  /** 0=待审批 1=已批准 2=已完成 3=已作废 4=已驳回 */
  status?: string
  createBy?: string
  approveBy?: string
  approverName?: string
  approveOpinion?: string
  approveTime?: string
  completeTime?: string
  createTime?: string
  remark?: string
}

export function listMoveOrders(params: PageQuery, opts?: ReqOpts) {
  return page<WmsMoveOrder>('/wms/move/list', params, opts)
}

/** 调拨单详情（2026-12-21 新增详情页接线） */
export function getMoveOrder(moveId: number | string, opts?: ReqOpts) {
  return get<WmsMoveOrder>(`/wms/move/${moveId}`, undefined, opts)
}

export interface MoveCreatePayload {
  /** 兼容字段：源仓库 */
  warehouseId?: number
  warehouseName?: string
  fromWarehouseId?: number
  fromWarehouseName?: string
  toWarehouseId?: number
  toWarehouseName?: string
  materialId?: number
  materialCode?: string
  materialName?: string
  specModel?: string
  unit?: string
  batchNo?: string
  fromLocationId?: number
  fromLocationName?: string
  toLocationId?: number
  toLocationName?: string
  moveQty?: number | string
  remark?: string
}

/** 新建调拨单（进入待审批） */
export function addMoveOrder(data: MoveCreatePayload) {
  return post('/wms/move', data)
}

/** 审批通过调拨单；审批意见与 PC 一致，必填 */
export function approveMoveOrder(moveId: number | string, approveOpinion: string) {
  return put(`/wms/move/approve/${moveId}`, undefined, { params: { approveOpinion } })
}

/** 驳回调拨单（状态 0 → 4） */
export function rejectMoveOrder(moveId: number | string, approveOpinion: string) {
  return put(`/wms/move/reject/${moveId}`, undefined, { params: { approveOpinion } })
}

export function executeMoveOrder(moveId: number | string) {
  return put(`/wms/move/execute/${moveId}`)
}

export function voidMoveOrder(moveId: number | string) {
  return put(`/wms/move/void/${moveId}`)
}

/** 删除调拨单（PC 状态 0/3/4 可删，同口径） */
export function delMoveOrder(moveId: number | string) {
  return request({ url: `/wms/move/${moveId}`, method: 'delete' })
}

/* ==================== 盘点 ==================== */

export interface WmsStockTakeDetail {
  detailId: number
  takeId?: number
  materialId?: number
  materialCode?: string
  materialName?: string
  specModel?: string
  unit?: string
  areaName?: string
  locationId?: number
  locationName?: string
  batchNo?: string
  locationCode?: string
  bookQty?: number | string
  actualQty?: number | string
  diffQty?: number | string
  diffReason?: string
  /** 0=待盘 1=已盘 2=已确认 */
  status?: string
}

export interface WmsStockTakeApproveLog {
  logId?: number
  takeId?: number
  approveBy?: string
  approveTime?: string
  /** pass=通过 reject=驳回 */
  approveAction?: string
  approveOpinion?: string
}

export interface WmsStockTake {
  takeId: number
  takeNo: string
  warehouseId?: number
  warehouseName?: string
  areaId?: number
  areaName?: string
  /** 0=全盘 1=抽盘 2=循环盘 */
  takeType?: string
  sampleRatio?: number
  cycleNo?: number
  /** 0=待盘点 1=盘点中 2=待审批 3=已完成 4=已作废 */
  status?: string
  planDate?: string
  startTime?: string
  endTime?: string
  createTime?: string
  remark?: string
  approveBy?: string
  approveTime?: string
  approveOpinion?: string
  detailList?: WmsStockTakeDetail[]
  approveLogList?: WmsStockTakeApproveLog[]
}

export function listStockTakes(params: PageQuery, opts?: ReqOpts) {
  return page<WmsStockTake>('/wms/stocktake/list', params, opts)
}

export function getStockTake(takeId: number | string) {
  return get<WmsStockTake>(`/wms/stocktake/${takeId}`)
}

export interface StockTakeCreatePayload {
  warehouseId?: number
  warehouseName?: string
  areaId?: number
  areaName?: string
  takeType?: string
  sampleRatio?: number
  cycleNo?: number
  planDate?: string
  remark?: string
}

/** 新建盘点单（保存时即按库存快照生成明细） */
export function addStockTake(data: StockTakeCreatePayload) {
  return post('/wms/stocktake', data)
}

export function startStockTake(takeId: number | string) {
  return put(`/wms/stocktake/start/${takeId}`)
}

/** 录入单行实盘数量；差异原因在实盘与账面不一致时必填 */
export function submitStockTakeDetail(
  takeId: number | string,
  detailId: number | string,
  actualQty: number,
  diffReason?: string
) {
  const params: Record<string, any> = { actualQty }
  if (diffReason) params.diffReason = diffReason
  return put(`/wms/stocktake/submit/${takeId}/${detailId}`, undefined, { params })
}

/** 批量录入盘点明细（一次提交多行实盘数量） */
export function batchSubmitStockTakeDetails(
  takeId: number | string,
  list: Array<{ detailId: number | string; actualQty: number | string; diffReason?: string }>
) {
  return put(`/wms/stocktake/batch-submit/${takeId}`, list)
}

/** 提交盘点审批 */
export function submitStockTakeApproval(takeId: number | string) {
  return put(`/wms/stocktake/submit-approve/${takeId}`)
}

/** 盘点审批通过：按差异自动调整库存（盘盈加、盘亏减） */
export function approveStockTake(takeId: number | string, approveOpinion: string) {
  return put(`/wms/stocktake/approve/${takeId}`, undefined, { params: { approveOpinion } })
}

/** 盘点审批驳回：退回盘点中（状态 2 → 1），明细重新核实 */
export function rejectStockTake(takeId: number | string, approveOpinion: string) {
  return put(`/wms/stocktake/reject/${takeId}`, undefined, { params: { approveOpinion } })
}

export function voidStockTake(takeId: number | string) {
  return put(`/wms/stocktake/void/${takeId}`)
}

/** 删除盘点单（PC 列表任意行可删除，同口径） */
export function delStockTake(takeId: number | string) {
  return request({ url: `/wms/stocktake/${takeId}`, method: 'delete' })
}
