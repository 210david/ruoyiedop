import type { Tone } from '@/mock/workbench'

export interface DictMeta {
  label: string
  tone: Tone
}

export function dictOf(map: Record<string, DictMeta>, code?: string | null): DictMeta {
  if (code != null && map[code]) return map[code]
  return { label: code ? String(code) : '-', tone: 'neutral' }
}

/** 设备状态 dms_equipment_status */
export const equipmentStatusMap: Record<string, DictMeta> = {
  '0': { label: '在用', tone: 'success' },
  '1': { label: '闲置', tone: 'neutral' },
  '2': { label: '维修中', tone: 'warning' },
  '3': { label: '停机', tone: 'danger' },
  '4': { label: '故障', tone: 'danger' },
  '5': { label: '报废', tone: 'neutral' }
}

/** 设备等级 dms_equipment_level */
export const equipmentLevelMap: Record<string, DictMeta> = {
  '0': { label: '关键设备', tone: 'danger' },
  '1': { label: '重要设备', tone: 'warning' },
  '2': { label: '一般设备', tone: 'primary' },
  '3': { label: '辅助设备', tone: 'neutral' }
}

/** 点检任务状态 dms_inspection_status */
export const inspectionStatusMap: Record<string, DictMeta> = {
  '0': { label: '待执行', tone: 'warning' },
  '1': { label: '执行中', tone: 'primary' },
  '2': { label: '已完成', tone: 'success' }
}

/** 工单状态 dms_order_status */
export const workOrderStatusMap: Record<string, DictMeta> = {
  '0': { label: '新建待派', tone: 'warning' },
  '1': { label: '已派工', tone: 'warning' },
  '2': { label: '已接单', tone: 'primary' },
  '3': { label: '处理中', tone: 'primary' },
  '4': { label: '已完成', tone: 'success' },
  '5': { label: '已验收', tone: 'success' },
  '6': { label: '已撤销', tone: 'neutral' },
  '7': { label: '驳回重做', tone: 'danger' }
}

/** 工单类型 dms_order_type */
export const workOrderTypeMap: Record<string, DictMeta> = {
  '0': { label: '故障报修', tone: 'danger' },
  '1': { label: 'PM保养', tone: 'primary' },
  '2': { label: '点检整改', tone: 'warning' },
  '3': { label: '临时任务', tone: 'neutral' },
  '4': { label: '改造安装', tone: 'primary' }
}

/** 优先级 dms_priority */
export const priorityMap: Record<string, DictMeta> = {
  '0': { label: '紧急', tone: 'danger' },
  '1': { label: '高', tone: 'warning' },
  '2': { label: '中', tone: 'primary' },
  '3': { label: '低', tone: 'neutral' }
}

/** PM 触发类型 dms_pm_trigger_type */
export const pmTriggerMap: Record<string, DictMeta> = {
  '0': { label: '周期(时间)', tone: 'primary' },
  '1': { label: '周期(运行时长)', tone: 'warning' },
  '2': { label: '周期(加工量)', tone: 'neutral' }
}

/** 点检周期 dms_inspection_cycle */
export const inspectionCycleMap: Record<string, DictMeta> = {
  '0': { label: '日检', tone: 'primary' },
  '1': { label: '周检', tone: 'primary' },
  '2': { label: '月检', tone: 'warning' },
  '3': { label: '自定义', tone: 'neutral' }
}

/** 备件出库类型 dms_partout_type */
export const partOutTypeMap: Record<string, DictMeta> = {
  '1': { label: '工单领用', tone: 'primary' },
  '2': { label: '调拨', tone: 'neutral' },
  '3': { label: '报废', tone: 'danger' },
  '4': { label: '盘点调整', tone: 'warning' }
}
