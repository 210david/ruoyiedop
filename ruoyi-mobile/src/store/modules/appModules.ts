import { computed, ref } from 'vue'
import { defineStore } from 'pinia'
import { getModuleList, type AppModuleItem } from '@/api/module'
import { appGroups, type AppGroup } from '@/config/apps'

/**
 * 移动端模块开关（客户差异收敛点）
 *
 * 登录后从本客户后台拉取启用的模块清单（/app-api/module/list），
 * 首页/应用页只渲染清单内的模块；未启用模块的入口不可见。
 * 拉取失败或后端未配置时按"全部启用"处理，不阻塞使用（向后兼容）。
 */
export const useAppModulesStore = defineStore('appModules', () => {  /** null = 未配置/未加载 → 全部启用 */
  const enabledKeys = ref<string[] | null>(null)
  const loaded = ref(false)
  const loading = ref(false)

  /** 拉取模块清单（幂等：已加载不重复请求，force=true 强制刷新） */
  async function ensureLoaded(force = false): Promise<void> {
    if (loading.value || (loaded.value && !force)) return
    loading.value = true
    try {
      const res = await getModuleList()
      const list = ((res?.data || []) as AppModuleItem[])
        .filter((item) => item && item.key && item.enabled !== false)
        .map((item) => String(item.key))
      enabledKeys.value = list.length ? list : null
      loaded.value = true
    } catch {
      // 拉取失败按全部启用处理，下次进入页面不重试（避免反复请求失败弹提示）
      enabledKeys.value = null
      loaded.value = true
    } finally {
      loading.value = false
    }
  }

  /** 启用分组过滤后的应用分组（应用页/首页渲染入口） */
  const enabledAppGroups = computed<AppGroup[]>(() => {
    if (!enabledKeys.value) return appGroups
    const keys = enabledKeys.value
    return appGroups.filter((group) => keys.includes(group.key))
  })

  function isGroupEnabled(groupKey: string): boolean {
    return !enabledKeys.value || enabledKeys.value.includes(groupKey)
  }

  /** 应用 key 约定为 <分组key>-<功能>（如 wms-inbound），按前缀归组判断 */
  function isAppEnabled(appKey: string): boolean {
    if (!enabledKeys.value) return true
    return enabledKeys.value.some((groupKey) => appKey.startsWith(`${groupKey}-`))
  }

  /** 路由路径 → 业务模块分组 key（/wms/**→wms，/dms/**→dms，/flow/**、/workflow→flow）；非业务路径返回 null */
  function moduleKeyOfPath(path: string): string | null {
    const segment = path.split('/').filter(Boolean)[0] || ''
    if (segment === 'wms' || segment === 'dms') return segment
    if (segment === 'flow' || segment === 'workflow') return 'flow'
    return null
  }

  return { enabledKeys, loaded, loading, ensureLoaded, enabledAppGroups, isGroupEnabled, isAppEnabled, moduleKeyOfPath }
})

export default useAppModulesStore
