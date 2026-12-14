/** 任务清单结果：已完成 / 未完成 / 不适用 / 待填写 */
export type TaskResult = '' | 'done' | 'undone' | 'na'

export interface TaskChecklistItem {
  text: string
  /** PM 计划旧结构中的预计工时（分钟） */
  duration?: number
  result: TaskResult
  remark: string
}

function toDuration(value: unknown): number | undefined {
  if (value === null || value === undefined || value === '') return undefined
  const num = Number(value)
  return Number.isFinite(num) && num > 0 ? num : undefined
}

function toChecklistItem(raw: unknown): TaskChecklistItem | null {
  if (typeof raw === 'string') {
    const text = raw.trim()
    return text ? { text, result: '', remark: '' } : null
  }
  if (!raw || typeof raw !== 'object') return null
  const src = raw as Record<string, unknown>
  const text = String(src.text ?? src.task ?? src.name ?? src.item ?? '').trim()
  if (!text) return null
  const rawResult = String(src.result ?? '')
  const result: TaskResult =
    rawResult === 'done' || rawResult === 'undone' || rawResult === 'na'
      ? rawResult
      : src.done === true
        ? 'done'
        : ''
  return {
    text,
    duration: toDuration(src.duration ?? src.minutes ?? src.estimatedMinutes),
    result,
    remark: String(src.remark ?? '')
  }
}

/** 解析任务清单：兼容明细结构 [{text,done,result,remark}]、旧结构 [{name,duration}]、字符串数组与纯文本 */
export function parseTaskChecklist(value?: string | null): TaskChecklistItem[] {
  if (!value) return []
  const text = String(value).trim()
  if (!text) return []
  try {
    const parsed: unknown = JSON.parse(text)
    const source = Array.isArray(parsed)
      ? parsed
      : parsed && typeof parsed === 'object'
        ? ((parsed as Record<string, unknown>).items ??
          (parsed as Record<string, unknown>).tasks ??
          (parsed as Record<string, unknown>).list)
        : null
    if (Array.isArray(source)) {
      return source
        .map(toChecklistItem)
        .filter((item): item is TaskChecklistItem => item !== null)
    }
  } catch {
    // 非 JSON 格式，按行拆分纯文本
  }
  return text
    .split(/\r?\n/)
    .map((line) => line.trim())
    .filter(Boolean)
    .map((line) => ({ text: line, result: '' as TaskResult, remark: '' }))
}

/** PM 工单会把任务清单 JSON 拼在故障描述里，按「任务清单：」标记提取 */
export function extractTaskChecklistFromDescription(desc?: string | null): TaskChecklistItem[] {
  if (!desc) return []
  const matched = String(desc).match(/任务清单[：:]\s*(\[[\s\S]*\])\s*$/)
  return matched ? parseTaskChecklist(matched[1]) : []
}

/** 优先取工单任务清单字段，旧数据回退到故障描述里内嵌的任务清单 */
export function resolveTaskChecklist(source: {
  taskChecklist?: string | null
  faultDescription?: string | null
}): TaskChecklistItem[] {
  const items = parseTaskChecklist(source.taskChecklist)
  return items.length ? items : extractTaskChecklistFromDescription(source.faultDescription)
}

/** 列表卡片摘要：前几项 + 「等 N 项」 */
export function taskChecklistSummary(items: TaskChecklistItem[], limit = 2): string {
  const names = items.map((item) => item.text).filter(Boolean)
  if (!names.length) return ''
  const shown = names.slice(0, limit)
  return names.length > shown.length ? `${shown.join('、')} 等 ${names.length} 项` : shown.join('、')
}

/** 清洗故障描述：去掉内嵌的 JSON 任务清单与字段名前缀，只保留可读文本 */
export function cleanFaultDescription(desc?: string | null): string {
  if (!desc) return ''
  let text = String(desc).trim()
  if (text.startsWith('{')) {
    try {
      const obj = JSON.parse(text) as Record<string, unknown>
      const fields = ['faultDescription', 'description', 'desc', 'remark', 'content', 'text', 'message']
      for (const field of fields) {
        if (obj[field]) {
          text = String(obj[field])
          break
        }
      }
      if (text.startsWith('{')) {
        const parts = Object.entries(obj)
          .filter(([, value]) => typeof value === 'string' && value)
          .map(([key, value]) => `${key}: ${String(value)}`)
        text = parts.join('，') || text
      }
    } catch {
      // JSON 解析失败，按文本处理
    }
  }
  text = text.replace(/^(faultDescription|description|desc|remark|content|text|message)\s*[:：]\s*/i, '')
  text = text.replace(/\s*任务清单[：:]\s*\[[\s\S]*?\]\s*$/s, '')
  text = text.replace(/\s+\[\{[\s\S]*?\}\]\s*$/s, '')
  text = text.replace(/^\{+\s*/, '').replace(/\s*\}+$/, '')
  return text.trim()
}
