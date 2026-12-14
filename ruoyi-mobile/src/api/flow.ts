import { get, post, put, request } from '@/utils/request'
import type { PageQuery, PageResult } from './wms'

export type { PageQuery, PageResult }

function page<T>(url: string, params: PageQuery): Promise<PageResult<T>> {
  return get<T[]>(url, params) as unknown as Promise<PageResult<T>>
}

/* ==================== 待办 / 已办 / 我发起 ==================== */

export interface FlowTaskRow {
  taskId: string
  taskName?: string
  taskDefinitionKey?: string
  instanceId: string
  processDefinitionId?: string
  processDefinitionKey?: string
  processDefinitionName?: string
  businessKey?: string
  assigneeId?: number
  assigneeName?: string
  startUserName?: string
  createTime?: string
  endTime?: string
  comment?: string
  /** start/submit/approved/rejected/delegate/cc/end/canceled/intervene */
  outcome?: string
  title?: string
  /** 1普通 2紧急 3特急 */
  urgency?: string
  /** 已办：running 进行中 / completed 已办结 / canceled 已撤销 */
  status?: string
  currentTaskName?: string
  /** done/pending/undone */
  state?: string
  /** 转办/抄送/管理员干预的接收人（后端 history 返回） */
  receiverName?: string
  /** 该环节被他人处理（候选未中签等） */
  skipped?: boolean
  returned?: boolean
  returnFrom?: string
  returnByName?: string
  returnTime?: string
  canRecall?: boolean
  /** 合并待办行类型（pendingList）：task 待办 / cc 待阅 / draft 草稿 */
  bizType?: 'task' | 'cc' | 'draft'
  /** 合并行状态文案：草稿 / 退回 / 待办 */
  statusText?: string
  draftId?: number | string
  ccId?: number | string
  processKey?: string
  processName?: string
  senderName?: string
  /** 0未读 1已读 */
  readFlag?: string
  startNickName?: string
  updateTime?: string
  /** 合并行统一时间字段（pendingList） */
  time?: string
}

export interface FlowInstanceRow {
  instanceId: string
  requestId?: number
  processDefinitionId?: string
  processDefinitionKey?: string
  processDefinitionName?: string
  processDefinitionVersion?: number
  businessKey?: string
  startUserId?: number
  startUserName?: string
  startTime?: string
  endTime?: string
  title?: string
  urgency?: string
  processNo?: string
  currentActivityName?: string
  /** running 进行中 / completed 已完成 / canceled 已中断 */
  status?: string
  deleteReason?: string
  endType?: string
  variables?: Record<string, any>
}

export function listTodoTasks(params: PageQuery) {
  return page<FlowTaskRow>('/flowable/task/todoList', params)
}

export function listDoneTasks(params: PageQuery) {
  return page<FlowTaskRow>('/flowable/task/doneList', params)
}

export function listMyProcesses(params: PageQuery) {
  return page<FlowInstanceRow>('/flowable/process/myList', params)
}

/** 我的全部未办结事项（待办+退回+未读待阅+草稿，行上 bizType 区分；与 PC「全部」同口径） */
export function listPendingTasks(params: PageQuery) {
  return page<FlowTaskRow>('/flowable/task/pendingList', params)
}

/** 我的草稿列表（分页） */
export function listDrafts(params: PageQuery) {
  return page<FlowTaskRow>('/flowable/draft/list', params)
}

/** 我的待阅列表（readFlag=0 只看未读） */
export function listCcTasks(params: PageQuery) {
  return page<FlowTaskRow>('/flowable/cc/list', params)
}

/** 未读待阅数量（count 平铺在顶层） */
export function getCcUnreadCount() {
  return get<Record<string, any>>('/flowable/cc/unreadCount')
}

/** 标记单条待阅已读 */
export function readCcTask(ccId: number | string) {
  return put(`/flowable/cc/read/${ccId}`)
}

/** 待办数量拆分：{ all: 全部待办(含退回), returned: 被退回 }（与 PC 页签计数同口径） */
export function countTodoStats() {
  return get<{ all?: number | string; returned?: number | string }>('/flowable/task/todoCounts')
}

/** 已办数量：{ all, running, finished } */
export function countDoneTasks() {
  return get<Record<string, number | string>>('/flowable/task/doneCount')
}

/* ==================== 流程分类 ==================== */

export interface FlowTreeLeaf {
  id: string
  key: string
  label: string
  count: number | string
}

export interface FlowTreeCategory {
  id: string
  label: string
  count: number | string
  children?: FlowTreeLeaf[]
}

/** 流程分类树；scope：todo / done / my */
export function getFlowProcessTree(scope: string, status?: string) {
  return get<FlowTreeCategory[]>('/flowable/process/tree', { scope, status })
}

/* ==================== 详情 ==================== */

export function getFlowInstance(instanceId: string) {
  return get<FlowInstanceRow>(`/flowable/process/${instanceId}`)
}

/** 草稿详情（含表单数据 formData: { dynData, detailData }） */
export interface FlowDraftRow {
  draftId: number | string
  processKey?: string
  processName?: string
  formId?: number
  title?: string
  formData?: string
  startUserId?: number
  startUserName?: string
  startNickName?: string
  createTime?: string
  updateTime?: string
}

export function getFlowDraft(draftId: number | string) {
  return get<FlowDraftRow>(`/flowable/draft/${draftId}`)
}

export function getFlowHistory(instanceId: string) {
  return get<FlowTaskRow[]>(`/flowable/process/history/${instanceId}`)
}

export interface FlowFormDef {
  formId?: number
  formName?: string
  fieldsJson?: string
  layoutJson?: string
  extJson?: string
}

/** 流程绑定表单定义 */
export function getFlowFormByProcess(processKey: string) {
  return get<FlowFormDef>(`/flowable/form/byProcess/${processKey}`)
}

export interface FlowOpMenuDetail {
  key: string
  name?: string
  defaultOpinion?: string
}

/** 流程办理页数据：字段权限 + 表单定义 + 流程变量 + 节点操作菜单 */
export interface FlowTaskFormData {
  fieldPerms?: string
  editableAll?: boolean
  fieldsJson?: string
  layoutJson?: string
  variables?: Record<string, any>
  extJson?: string
  nodeForm?: boolean
  nodeFormName?: string
  opMenus?: string[]
  opMenuDetails?: FlowOpMenuDetail[]
  signOpinion?: boolean
  signOpinionRequired?: boolean
  signOpinionDefault?: string
  assignee?: string
}

export function getFlowTaskForm(taskId: string) {
  return get<FlowTaskFormData>(`/flowable/task/fieldPerms/${taskId}`)
}

export interface FlowReturnNode {
  id: string
  name: string
  type?: string
  lastHandler?: string
  time?: string
}

/** 可退回环节（当前节点上游 + 发起人节点） */
export function getFlowReturnNodes(taskId: string) {
  return get<FlowReturnNode[]>(`/flowable/task/prevNodes/${taskId}`)
}

/** 常用快捷审批意见（current=当前生效短语，个人配置→系统默认优先级，与 PC 办理页同源） */
export function listOpinionPresets() {
  return get<{ current?: string[] }>('/flowable/opinionPreset/list')
}

export interface FlowNextNodePerson {
  userId: number | string
  userName?: string
  loginName?: string
  deptName?: string
}

export interface FlowNextNode {
  id: string
  name: string
  handleMode?: string
  performMode?: string
  /** 取人方式=提交时指定，需要办理时选人 */
  needPick?: boolean
  people?: FlowNextNodePerson[]
  unresolved?: string[]
}

/** 下一环节预览（提交时指定办理人的节点） */
export function getFlowNextNodes(taskId: string) {
  return post<{ nodes: FlowNextNode[] }>(`/flowable/participant/nextByTask/${taskId}`)
}

/* ==================== 审批动作 ==================== */

export interface FlowCompletePayload {
  taskId: string
  comment?: string
  outcome: 'approved' | 'rejected'
  targetActivityId?: string
  variables?: Record<string, any>
}

export function completeFlowTask(data: FlowCompletePayload) {
  return put('/flowable/task/complete', data)
}

/** 转办：流程改派给他人办理 */
export function transferFlowTask(taskId: string, targetUserId: number | string, comment?: string) {
  return request({
    url: `/flowable/task/delegate/${taskId}`,
    method: 'put',
    params: { targetUserId, comment }
  })
}

/** 加签：先由加签人办理，办完回到当前办理人 */
export function addSignFlowTask(taskId: string, targetUserId: number | string, comment?: string) {
  return request({
    url: `/flowable/task/addSign/${taskId}`,
    method: 'put',
    params: { targetUserId, comment }
  })
}

export interface FlowPickerUser {
  userId: number
  nickName?: string
  userName?: string
  deptId?: number
  deptName?: string
  postName?: string
  phonenumber?: string
}

/** 组织全量人员（转办 / 加签） */
export function listFlowUsers(keyword?: string) {
  return get<FlowPickerUser[]>('/flowable/picker/users', { keyword })
}

/* ==================== 发起流程 ==================== */

export interface FlowDefinitionRow {
  modelKey: string
  modelName?: string
  version?: number
  category?: string
  categoryLabel?: string
  locked?: boolean
  suspended?: boolean
  deployTime?: string
}

/** 已部署流程定义（发起模板列表） */
export function listFlowDefinitions(params: PageQuery) {
  return page<FlowDefinitionRow>('/flowable/definition/list', params)
}

/** 发起场景下一环节预览（按流程 key） */
export function getNextNodesByKey(processKey: string, variables: Record<string, any>) {
  return post<{ nodes: FlowNextNode[] }>(`/flowable/participant/next/${processKey}`, { variables })
}

/** 流程编号规则预览：{ enabled, allowEdit, preview, rule.segments } */
export function previewProcessNo(processKey: string, sample: Record<string, any>) {
  return post<Record<string, any>>('/flowable/processNo/preview', { processKey, sample })
}

export interface FlowLaunchPayload {
  definitionKey: string
  formId?: number | null
  title?: string
  variables?: Record<string, any>
}

/** 发起流程（返回 { instanceId }） */
export function launchFlow(data: FlowLaunchPayload) {
  return post<Record<string, any>>('/flowable/form/launch', data)
}

export interface FlowDraftSavePayload {
  draftId?: number | string
  processKey?: string
  processName?: string
  formId?: number | null
  title?: string
  formData?: string
}

/** 保存草稿（有 draftId 则更新），返回 { draftId } */
export function saveFlowDraft(data: FlowDraftSavePayload) {
  return post<Record<string, any>>('/flowable/draft/save', data)
}

export function delFlowDraft(draftId: number | string) {
  return request({ url: `/flowable/draft/${draftId}`, method: 'delete' })
}

/** 发起人节点保存表单（重提前暂存） */
export function saveFlowTaskForm(taskId: string, variables: Record<string, any>) {
  return put('/flowable/task/saveForm', { taskId, variables })
}

/* ==================== 流程附件 ==================== */

export interface FlowAttachRow {
  attachId: number | string
  instanceId?: string
  taskId?: string
  taskName?: string
  fileName: string
  fileUrl: string
  fileSize?: number | string
  uploaderId?: number
  uploaderName?: string
  createTime?: string
}

/** 流程附件列表（按实例） */
export function listFlowAttach(instanceId: string) {
  return get<FlowAttachRow[]>(`/flowable/attach/list/${instanceId}`)
}

/** 办理页「终止」：办理人强制结束流程（与 PC 办理页同口径，需终止原因） */
export function terminateFlowTask(taskId: string, reason: string) {
  return request({
    url: `/flowable/task/terminate/${taskId}`,
    method: 'put',
    params: { reason }
  })
}

/** 办理页「抄送」：把手动选择的接收人写入待阅（与 PC 办理页同口径） */
export function sendFlowTaskCc(data: Record<string, any>) {
  return request({ url: '/flowable/task/cc', method: 'post', data })
}

/** 我的已办「收回」：下一节点办理前，把流程收回本节点重新办理（与 PC 已办同口径） */
export function recallFlowTask(instanceId: string, reason?: string) {
  return request({
    url: `/flowable/task/recall/${instanceId}`,
    method: 'put',
    params: { reason }
  })
}
