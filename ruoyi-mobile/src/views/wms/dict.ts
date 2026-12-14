import type { Tone } from '@/mock/workbench'

export interface DictMeta {
  label: string
  tone: Tone
}

/** 底部选择面板选项 */
export interface SheetOption {
  id: number | string
  title: string
  subtitle?: string
  extra?: string
}

/** 入库单状态 */
export const inboundStatusMap: Record<string, DictMeta> = {
  '0': { label: '草稿', tone: 'neutral' },
  '1': { label: '待收货', tone: 'warning' },
  '2': { label: '待上架', tone: 'primary' },
  '3': { label: '已完成', tone: 'success' },
  '4': { label: '已作废', tone: 'danger' }
}

/** 入库类型 */
export const inboundTypeMap: Record<string, DictMeta> = {
  '0': { label: '采购入库', tone: 'primary' },
  '1': { label: '生产入库', tone: 'success' },
  '2': { label: '退货入库', tone: 'warning' },
  '3': { label: '调拨入库', tone: 'neutral' }
}

/** 出库单状态 */
export const outboundStatusMap: Record<string, DictMeta> = {
  '0': { label: '草稿', tone: 'neutral' },
  '1': { label: '待拣货', tone: 'warning' },
  '2': { label: '复核中', tone: 'primary' },
  '3': { label: '已完成', tone: 'success' },
  '4': { label: '已作废', tone: 'danger' }
}

/** 出库类型 */
export const outboundTypeMap: Record<string, DictMeta> = {
  '0': { label: '销售出库', tone: 'primary' },
  '1': { label: '领料出库', tone: 'success' },
  '2': { label: '调拨出库', tone: 'neutral' },
  '3': { label: '退货出库', tone: 'warning' }
}

/** 移库/调拨状态 */
export const moveStatusMap: Record<string, DictMeta> = {
  '0': { label: '待审批', tone: 'warning' },
  '1': { label: '已批准', tone: 'primary' },
  '2': { label: '已完成', tone: 'success' },
  '3': { label: '已作废', tone: 'danger' },
  '4': { label: '已驳回', tone: 'danger' }
}

/** 盘点状态 */
export const takeStatusMap: Record<string, DictMeta> = {
  '0': { label: '待盘点', tone: 'warning' },
  '1': { label: '盘点中', tone: 'primary' },
  '2': { label: '待审批', tone: 'warning' },
  '3': { label: '已完成', tone: 'success' },
  '4': { label: '已作废', tone: 'danger' }
}

/** 盘点类型 */
export const takeTypeMap: Record<string, DictMeta> = {
  '0': { label: '全盘', tone: 'primary' },
  '1': { label: '抽盘', tone: 'warning' },
  '2': { label: '循环盘', tone: 'neutral' }
}

/** 库存预警类型 */
export const alertTypeMap: Record<string, DictMeta> = {
  low_stock: { label: '低库存', tone: 'danger' },
  overstock: { label: '库存积压', tone: 'warning' },
  near_expiry: { label: '临期批次', tone: 'warning' },
  expired: { label: '过期批次', tone: 'danger' },
  negative_stock: { label: '负库存', tone: 'danger' }
}

/** 预警筛选顺序 */
export const alertTypeOptions = [
  { value: '', label: '全部' },
  { value: 'low_stock', label: '低库存' },
  { value: 'overstock', label: '库存积压' },
  { value: 'near_expiry', label: '临期' },
  { value: 'expired', label: '过期' },
  { value: 'negative_stock', label: '负库存' }
]

/** 计量单位（wms_unit 字典；历史数据可能直接存单位名称） */
export const unitMap: Record<string, string> = {
  '0': '个',
  '1': '件',
  '2': '箱',
  '3': 'kg',
  '4': '吨',
  '5': '米',
  '6': '把',
  '7': '千米',
  '8': '厘米',
  '9': '套',
  '10': '台',
  '11': '条'
}

export function unitLabel(unit?: string | null): string {
  if (!unit) return ''
  return unitMap[unit] || unit
}

export function dictOf(map: Record<string, DictMeta>, code?: string | number | null): DictMeta {
  if (code === null || code === undefined) return { label: '-', tone: 'neutral' }
  return map[String(code)] || { label: String(code), tone: 'neutral' }
}
