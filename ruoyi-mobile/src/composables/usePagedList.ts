import { ref, type Ref } from 'vue'
import type { PageQuery, PageResult } from '@/api/wms'
import { describeRequestError } from '@/utils/request'

interface PagedListOptions<T> {
  fetch: (query: PageQuery) => Promise<PageResult<T>>
  pageSize?: number
  /** 未识别的异常文案 */
  errorFallback?: string
}

/**
 * Vant List 分页加载封装：首屏加载、上拉分页、下拉刷新、失败重试共用一套状态。
 * 通过递增 requestId 丢弃过期请求，避免筛选切换时旧数据覆盖新数据。
 */
export function usePagedList<T>(options: PagedListOptions<T>) {
  const rows = ref([]) as Ref<T[]>
  const total = ref(0)
  const loading = ref(false)
  const finished = ref(false)
  const refreshing = ref(false)
  const error = ref(false)
  const errorText = ref('')
  const loaded = ref(false)

  const pageSize = options.pageSize ?? 10
  let pageNum = 1
  let requestId = 0

  async function fetchPage(reset: boolean) {
    if (reset) {
      // 保留旧数据直到新结果返回，避免下拉刷新时列表闪空
      pageNum = 1
      finished.value = false
      total.value = 0
    }
    const current = ++requestId
    loading.value = true
    error.value = false
    errorText.value = ''
    try {
      const result = await options.fetch({ pageNum, pageSize })
      if (current !== requestId) return
      const list = result.rows || []
      rows.value = pageNum === 1 ? list : rows.value.concat(list)
      total.value = Number(result.total) || rows.value.length
      finished.value = list.length < pageSize || rows.value.length >= total.value
      loaded.value = true
      pageNum += 1
    } catch (err) {
      if (current !== requestId) return
      error.value = true
      errorText.value = describeRequestError(err, options.errorFallback).text
      // 标记已尝试加载，避免首屏失败后一直停留在 loading 占位
      loaded.value = true
      finished.value = true
    } finally {
      if (current === requestId) loading.value = false
    }
  }

  /**
   * van-list 的 @load。
   * 注意：vant 触发 load 前已把 loading 置 true 并同步给父组件，
   * 因此这里不能以 loading 作为守卫条件（否则永远无法翻页）；
   * 重复触发的防护由 vant 自身（loading 中不再触发）与 requestId 丢弃机制兜底。
   */
  function load() {
    if (!finished.value) fetchPage(pageNum === 1)
  }

  /** van-pull-refresh 的 @refresh */
  async function refresh() {
    refreshing.value = true
    await fetchPage(true)
    refreshing.value = false
  }

  /** 条件变化后重新查询 */
  function reload() {
    fetchPage(true)
  }

  /** 空态/错误态点击重试 */
  function retry() {
    fetchPage(true)
  }

  return {
    rows,
    total,
    loading,
    finished,
    refreshing,
    error,
    errorText,
    loaded,
    load,
    refresh,
    reload,
    retry
  }
}
