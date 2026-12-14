import type { Tone } from '@/mock/workbench'

export interface DictMeta {
  label: string
  tone: Tone
}

export function dictOf(map: Record<string, DictMeta>, code?: string | null): DictMeta {
  if (code != null && map[code]) return map[code]
  return { label: code ? String(code) : '-', tone: 'neutral' }
}

/** 紧急程度 */
export const urgencyMap: Record<string, DictMeta> = {
  '1': { label: '普通', tone: 'neutral' },
  '2': { label: '紧急', tone: 'warning' },
  '3': { label: '特急', tone: 'danger' }
}

/** 流程实例状态 */
export const instanceStatusMap: Record<string, DictMeta> = {
  running: { label: '进行中', tone: 'primary' },
  completed: { label: '已完成', tone: 'success' },
  canceled: { label: '已中断', tone: 'neutral' }
}

/** 已办行状态 */
export const taskStatusMap: Record<string, DictMeta> = {
  running: { label: '进行中', tone: 'primary' },
  completed: { label: '已办结', tone: 'success' },
  canceled: { label: '已撤销', tone: 'neutral' }
}

/** 审批动作 / 流转结果 */
export const outcomeMap: Record<string, DictMeta> = {
  start: { label: '发起', tone: 'primary' },
  submit: { label: '提交', tone: 'primary' },
  approved: { label: '同意', tone: 'success' },
  rejected: { label: '驳回', tone: 'danger' },
  delegate: { label: '转办', tone: 'warning' },
  cc: { label: '抄送', tone: 'neutral' },
  ccSend: { label: '抄送', tone: 'neutral' },
  end: { label: '流程结束', tone: 'success' },
  canceled: { label: '流程终止', tone: 'neutral' },
  terminate: { label: '终止', tone: 'neutral' },
  intervene: { label: '管理员干预', tone: 'warning' }
}

/** 已办行结果（已办列表右侧标签） */
export const doneOutcomeMap: Record<string, DictMeta> = {
  submit: { label: '发起', tone: 'primary' },
  approved: { label: '同意', tone: 'success' },
  rejected: { label: '驳回', tone: 'danger' },
  delegate: { label: '转办', tone: 'warning' },
  cc: { label: '抄送', tone: 'neutral' },
  end: { label: '办结', tone: 'success' },
  canceled: { label: '终止', tone: 'neutral' }
}

/** 列表时间：当天显示时分，其余显示月-日 */
export function formatFlowTime(value?: string) {
  if (!value) return '-'
  const text = String(value)
  if (text.length < 16) return text
  const now = new Date()
  const today = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(
    now.getDate()
  ).padStart(2, '0')}`
  if (text.startsWith(today)) return text.slice(11, 16)
  if (text.startsWith(String(now.getFullYear()))) return text.slice(5, 16)
  return text.slice(0, 16)
}

/** 表单值转展示文本（数组 / 对象 / JSON 字符串 / 富文本兜底） */
export function formatFormValue(value: unknown): string {
  if (value === null || value === undefined || value === '') return '-'
  if (Array.isArray(value)) {
    const list = value
      .map((item) => {
        if (item && typeof item === 'object') {
          const file = item as Record<string, any>
          return (
            file.name ||
            file.fileName ||
            file.url ||
            file.path ||
            file.label ||
            file.text ||
            Object.values(file)
              .filter((part) => typeof part === 'string' && part)
              .join(' ')
          )
        }
        return String(item ?? '')
      })
      .filter(Boolean)
    return list.length ? list.join('、') : '-'
  }
  if (typeof value === 'object') {
    const obj = value as Record<string, any>
    const preferred = obj.name || obj.text || obj.label || obj.fileName || obj.url || obj.path
    if (typeof preferred === 'string' && preferred) return preferred
    const parts = Object.entries(obj)
      .filter(([, item]) => item !== null && item !== undefined && item !== '')
      .map(([key, item]) => `${key}: ${typeof item === 'object' ? JSON.stringify(item) : String(item)}`)
    return parts.length ? parts.join('；') : '-'
  }
  if (typeof value === 'boolean') return value ? '是' : '否'
  const text = String(value)
  if (text.startsWith('[') || text.startsWith('{')) {
    try {
      const parsed: unknown = JSON.parse(text)
      if (parsed && typeof parsed === 'object') return formatFormValue(parsed)
    } catch {
      // 非 JSON 文本，按原字符串展示
    }
  }
  if (/<[a-z][\s\S]*>/i.test(text)) {
    const div = document.createElement('div')
    div.innerHTML = text
    return (div.textContent || div.innerText || '').trim() || '-'
  }
  return text
}

export function parseJson<T>(text: string | undefined, fallback: T): T {
  if (!text) return fallback
  try {
    const value = JSON.parse(text)
    return value === null || value === undefined ? fallback : value
  } catch {
    return fallback
  }
}
