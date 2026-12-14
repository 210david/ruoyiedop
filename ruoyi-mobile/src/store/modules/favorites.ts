import { defineStore } from 'pinia'
import { computed, ref, watch } from 'vue'
import { defaultFavoriteKeys, favoriteCandidateApps } from '@/config/apps'

const FAV_KEY = 'edop-mobile:favorites'
const FREQ_KEY = 'edop-mobile:app-freq'
const ORDER_KEY = 'edop-mobile:fav-order-mode'

export type FavOrderMode = 'freq' | 'manual'

/** 常用应用候选池 key 集合（仅一级模块） */
const candidateKeys = new Set(favoriteCandidateApps.map((app) => app.key))

function loadJson<T>(key: string, fallback: T): T {
  try {
    const raw = localStorage.getItem(key)
    if (!raw) return fallback
    const parsed = JSON.parse(raw)
    return parsed ?? fallback
  } catch {
    return fallback
  }
}

/**
 * 平滑处理历史本地配置：旧配置里可能收藏了已移出候选池的二级入口（如库存查询/点检任务/待办流程），
 * 加载时直接过滤掉，不出空位不报错；过滤结果随后由 watch 回写持久化。
 */
function loadFavorites(): string[] {
  const loaded = loadJson<string[]>(FAV_KEY, defaultFavoriteKeys)
  if (!Array.isArray(loaded)) return [...defaultFavoriteKeys]
  const cleaned = loaded.filter(
    (key) => typeof key === 'string' && candidateKeys.has(key)
  )
  return cleaned.length ? [...new Set(cleaned)] : [...defaultFavoriteKeys]
}

/**
 * 常用应用个性化：收藏集合、使用频次与排序方式，全部持久化到 localStorage。
 * freq 排序按点击频次降序；manual 排序按手动维护的顺序（manualOrder）。
 */
const useFavoritesStore = defineStore('favorites', () => {
  const favoriteKeys = ref<string[]>(loadFavorites())
  const freq = ref<Record<string, number>>(loadJson(FREQ_KEY, {}))
  const manualOrder = ref<string[]>(loadJson(`${FAV_KEY}:manual`, []))
  const orderMode = ref<FavOrderMode>(
    localStorage.getItem(ORDER_KEY) === 'manual' ? 'manual' : 'freq'
  )

  watch(
    [favoriteKeys, freq, manualOrder, orderMode],
    () => {
      try {
        localStorage.setItem(FAV_KEY, JSON.stringify(favoriteKeys.value))
        localStorage.setItem(FREQ_KEY, JSON.stringify(freq.value))
        localStorage.setItem(`${FAV_KEY}:manual`, JSON.stringify(manualOrder.value))
        localStorage.setItem(ORDER_KEY, orderMode.value)
      } catch {
        // 存储不可用时静默
      }
    },
    { deep: true }
  )

  /** 页面点击时累计使用频次 */
  function recordVisit(key: string) {
    if (!key) return
    freq.value = { ...freq.value, [key]: (freq.value[key] || 0) + 1 }
  }

  /** 排序后的收藏应用 key 列表（仅候选池内的一级模块） */
  const sortedFavoriteKeys = computed<string[]>(() => {
    const valid = favoriteKeys.value.filter((key) => candidateKeys.has(key))
    if (orderMode.value === 'manual') {
      const ordered = manualOrder.value.filter((key) => valid.includes(key))
      const rest = valid
        .filter((key) => !ordered.includes(key))
        .sort((a, b) => (freq.value[b] || 0) - (freq.value[a] || 0))
      return [...ordered, ...rest]
    }
    return [...valid].sort((a, b) => (freq.value[b] || 0) - (freq.value[a] || 0))
  })

  function isFavorite(key: string) {
    return candidateKeys.has(key) && favoriteKeys.value.includes(key)
  }

  function toggleFavorite(key: string) {
    if (!candidateKeys.has(key)) return
    if (favoriteKeys.value.includes(key)) {
      favoriteKeys.value = favoriteKeys.value.filter((item) => item !== key)
      manualOrder.value = manualOrder.value.filter((item) => item !== key)
    } else {
      favoriteKeys.value = [...favoriteKeys.value, key]
      manualOrder.value = [...manualOrder.value, key]
    }
  }

  /** 拖拽排序结果：整体写入手动顺序（仅候选池内的 key） */
  function setManualOrder(keys: string[]) {
    manualOrder.value = keys.filter((key) => candidateKeys.has(key))
  }

  function setOrderMode(mode: FavOrderMode) {
    orderMode.value = mode
    if (mode === 'manual' && !manualOrder.value.length) {
      manualOrder.value = [...favoriteKeys.value]
    }
  }

  return {
    favoriteKeys,
    freq,
    manualOrder,
    orderMode,
    sortedFavoriteKeys,
    recordVisit,
    isFavorite,
    toggleFavorite,
    setManualOrder,
    setOrderMode
  }
})

export default useFavoritesStore
