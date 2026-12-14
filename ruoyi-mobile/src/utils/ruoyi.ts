/**
 * 从 PC 端 ruoyi-ui/src/utils/ruoyi.js 平移的通用方法
 */

/** 添加日期范围参数 */
export function addDateRange(
  params: Record<string, any>,
  dateRange: string[] | undefined,
  propName?: string
): Record<string, any> {
  const search = { ...params }
  if (dateRange && dateRange.length === 2) {
    const begin = propName ? propName + 'Begin' : 'beginTime'
    const end = propName ? propName + 'End' : 'endTime'
    search[begin] = dateRange[0]
    search[end] = dateRange[1]
  }
  return search
}

/** 将对象转为 URL 查询串（保持 PC 端序列化规则） */
export function tansParams(params: Record<string, any>): string {
  let result = ''
  for (const propName of Object.keys(params)) {
    const value = params[propName]
    if (value === undefined || value === null) continue
    if (typeof value === 'object') {
      for (const key of Object.keys(value)) {
        const innerValue = value[key]
        if (innerValue === undefined || innerValue === null) continue
        const innerParam = propName + '[' + key + ']'
        result += encodeURIComponent(innerParam) + '=' + encodeURIComponent(innerValue) + '&'
      }
    } else {
      result += encodeURIComponent(propName) + '=' + encodeURIComponent(value) + '&'
    }
  }
  return result.slice(0, -1)
}

/** 判断响应是否为二进制数据 */
export function blobValidate(data: unknown): data is Blob {
  return data instanceof Blob && !data.type.includes('json')
}

/** 通用下载（移动端 WebView 走 Blob URL 触发浏览器下载） */
export function downloadBlob(blob: Blob, filename: string): void {
  const url = URL.createObjectURL(blob)
  const link = document.createElement('a')
  link.href = url
  link.download = filename
  link.style.display = 'none'
  document.body.appendChild(link)
  link.click()
  setTimeout(() => {
    document.body.removeChild(link)
    URL.revokeObjectURL(url)
  }, 200)
}
