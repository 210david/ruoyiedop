import { del, get, post } from '@/utils/request'

/**
 * 移动端 AI 助手：与 PC 端「AI 助手」同源接口
 * 知识问答 → POST /ai/knowledge/qa（权限 ai:knowledge:qa）
 * 数据查询 → POST /ai/nlquery/query（权限 ai:nlquery:query，NL2SQL 只读）
 * 未授权权限时由请求层统一抛错，页面降级为错误气泡提示。
 */

export interface AiKnowledgeSource {
  docId?: number
  docName?: string
  chunk?: string
  score?: number
}

export interface AiNavAction {
  label?: string
  path?: string
  [key: string]: unknown
}

export interface AiKnowledgeQaResult {
  answer?: string
  sources?: AiKnowledgeSource[]
  actions?: AiNavAction[]
}

export interface AiNlQueryResult {
  summary?: string
  error?: string
  columns?: string[]
  rows?: Record<string, unknown>[]
  sql?: string
  emptyReason?: string
  actions?: AiNavAction[]
}

/** 知识库问答（长耗时，超时与 PC 端一致 90s） */
export function knowledgeQa(question: string) {
  return post<AiKnowledgeQaResult>('/ai/knowledge/qa', { question }, { timeout: 90000 })
}

/** 自然语言数据查询（NL2SQL，只读） */
export function nlQuery(question: string) {
  return post<AiNlQueryResult>('/ai/nlquery/query', { question }, { timeout: 90000 })
}

/* ==================== 历史记录（与 PC 端同接口） ==================== */

export interface AiHistoryItem {
  id?: number
  question?: string
  answer?: string
  /** 知识问答：引用来源 JSON（AiKnowledgeSource[]） */
  sourcesJson?: string
  /** 数据查询：结果快照 JSON（columns/rows/sql/emptyReason） */
  resultJson?: string
  /** 数据查询状态：1 失败 */
  status?: string
  createTime?: string
}

/** 知识问答历史（本人） */
export function listQaHistory(params: { pageNum: number; pageSize: number }) {
  return get<AiHistoryItem[]>('/ai/knowledge/history', params)
}

export function clearQaHistory() {
  return del('/ai/knowledge/history')
}

/** 数据查询历史（本人） */
export function listNlqHistory(params: { pageNum: number; pageSize: number }) {
  return get<AiHistoryItem[]>('/ai/nlquery/history', params)
}

export function clearNlqHistory() {
  return del('/ai/nlquery/history')
}
