import { get } from '@/utils/request'

/** 后端下发的移动端模块条目（key 对应 config/apps.ts 的分组 key，如 wms/dms/flow） */
export interface AppModuleItem {
  key: string
  name?: string
  enabled?: boolean
}

/**
 * 获取当前客户启用的移动端模块清单
 * 后端：ruoyi-app-api 的 GET /app-api/module/list（读 sys_config app.mobile.modules）
 * 空清单 = 后端未配置 = 全部模块启用（向后兼容）
 */
export function getModuleList(): Promise<{ code: number; msg: string; data?: AppModuleItem[] }> {
  return get<AppModuleItem[]>('/app-api/module/list')
}
