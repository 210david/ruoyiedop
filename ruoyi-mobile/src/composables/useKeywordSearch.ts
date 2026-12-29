import { onBeforeUnmount, ref, watch } from 'vue'

interface KeywordSearchOptions {
  /** 关键字变化（防抖后）或主动搜索时触发的查询 */
  onSearch: () => void
  /** 初始关键字（如从路由带入） */
  initial?: string
  /** 防抖毫秒数，默认 300 */
  delay?: number
}

/**
 * 列表页搜索框统一逻辑：
 * - 输入自动搜索（防抖），无需回车
 * - 回车 / 键盘搜索键 / 清除按钮立即搜索
 * - 相同关键字不重复请求
 */
export function useKeywordSearch(options: KeywordSearchOptions) {
  const keyword = ref(options.initial ?? '')
  const delay = options.delay ?? 300
  let timer: number | undefined
  let lastApplied = String(options.initial ?? '').trim()

  function cancel() {
    window.clearTimeout(timer)
  }

  function search(force = false) {
    cancel()
    const next = keyword.value.trim()
    if (!force && next === lastApplied) return
    lastApplied = next
    options.onSearch()
  }

  /** 清空关键字并立即查询 */
  function clear() {
    keyword.value = ''
    search(true)
  }

  /**
   * 同步已应用的关键字（外部切换筛选 / 切检索方式直接 reload 前调用）：
   * 取消待执行的防抖定时器，并用当前关键字作为已应用值，避免重复查询
   */
  function sync() {
    cancel()
    lastApplied = keyword.value.trim()
  }

  watch(keyword, () => {
    cancel()
    timer = window.setTimeout(() => search(), delay)
  })

  onBeforeUnmount(cancel)

  return { keyword, search, clear, sync }
}
