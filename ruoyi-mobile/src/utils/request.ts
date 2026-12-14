import axios, { type AxiosError, type AxiosRequestConfig, type InternalAxiosRequestConfig } from 'axios'
import { showToast } from 'vant'
import router from '@/router'
import { getToken, removeToken } from './auth'
import { getApiBase } from './server'
import errorCode from './errorCode'
import { tansParams } from './ruoyi'

/** 与后端 AjaxResult 对齐：{ code, msg, data }，登录等接口会把业务字段平铺在顶层 */
export interface ApiResult<T = any> {
  code: number
  msg: string
  data?: T
  [key: string]: any
}

declare module 'axios' {
  export interface AxiosRequestConfig {
    /** 传 false 时该请求不携带 token */
    isToken?: boolean
    /** 传 false 时跳过防重复提交校验 */
    repeatSubmit?: boolean
    /** 重复提交判定间隔（ms），默认 1000 */
    interval?: number
    /** 传 true 时请求失败不弹全局提示 */
    suppressError?: boolean
  }
}

const REPEAT_SUBMIT_KEY = 'edop-mobile:repeat-submit'

/** 请求失败类型：页面据此展示不同文案 */
export type RequestErrorKind = 'unauthorized' | 'timeout' | 'network' | 'server' | 'business'

export interface RequestError extends Error {
  kind: RequestErrorKind
  status?: number
}

function createRequestError(
  kind: RequestErrorKind,
  message: string,
  status?: number
): RequestError {
  const error = new Error(message) as RequestError
  error.kind = kind
  error.status = status
  return error
}

/** 把请求异常转换为页面可用的错误文案（401/超时/后端不可用/服务端异常分开） */
export function describeRequestError(
  error: unknown,
  fallback = '数据加载失败，请稍后重试'
): { kind: RequestErrorKind | 'unknown'; text: string } {
  const kind = (error as RequestError)?.kind
  switch (kind) {
    case 'unauthorized':
      return { kind, text: '登录已过期，请重新登录' }
    case 'timeout':
      return { kind, text: '请求超时，请检查网络后重试' }
    case 'network':
      return { kind, text: '无法连接服务器，请确认后端服务与网络后重试' }
    case 'server':
      return { kind, text: '服务器异常，请稍后重试' }
    case 'business': {
      const message = (error as Error)?.message
      return { kind, text: message || fallback }
    }
    default:
      return { kind: 'unknown', text: fallback }
  }
}

const service = axios.create({
  timeout: 10000
})

let isRelogin = false
let reloginTimer: number | undefined

/** 清空本地登录态：token 与 Pinia 中的用户信息 */
async function clearAuthState(): Promise<void> {
  removeToken()
  try {
    // 动态引入避免 request ↔ store 的循环依赖
    const { default: useUserStore } = await import('@/store/modules/user')
    useUserStore().reset()
  } catch {
    // Pinia 尚未初始化时忽略，token 已清理
  }
}

/** 401 统一处理：轻提示 + 清理登录态 + 跳登录页（保留 redirect），不阻塞页面 */
function relogin(): void {
  const current = router.currentRoute.value
  if (current.path === '/login') return
  void clearAuthState()
  if (isRelogin) return
  isRelogin = true
  showToast({ message: '登录已过期，请重新登录', duration: 2000 })
  router
    .replace({ path: '/login', query: { redirect: current.fullPath } })
    .catch(() => undefined)
    .finally(() => {
      window.clearTimeout(reloginTimer)
      reloginTimer = window.setTimeout(() => {
        isRelogin = false
      }, 1200)
    })
}

/** 防重复提交：与 PC 端 request.js 逻辑一致，存储介质改为 sessionStorage */
function checkRepeatSubmit(config: InternalAxiosRequestConfig): boolean {
  if (config.repeatSubmit === false) return true
  if (config.method !== 'post' && config.method !== 'put') return true

  const current = {
    url: config.url,
    data: typeof config.data === 'object' ? JSON.stringify(config.data) : config.data,
    time: Date.now()
  }
  const interval = config.interval ?? 1000

  try {
    const prev = JSON.parse(sessionStorage.getItem(REPEAT_SUBMIT_KEY) || 'null')
    if (
      prev &&
      prev.url === current.url &&
      prev.data === current.data &&
      current.time - prev.time < interval
    ) {
      showToast('数据正在处理，请勿重复提交')
      return false
    }
    sessionStorage.setItem(REPEAT_SUBMIT_KEY, JSON.stringify(current))
  } catch {
    // sessionStorage 不可用时跳过防重校验
  }
  return true
}

// 请求拦截器
service.interceptors.request.use(
  (config) => {
    // 每次请求动态取 API 基地址：登录页切换服务器后立即生效
    config.baseURL = getApiBase()
    const token = getToken()
    if (token && config.isToken !== false) {
      config.headers.Authorization = `Bearer ${token}`
    }
    // GET 请求参数拼接到 URL（与 PC 端一致，兼容数组/对象参数）
    if (config.method === 'get' && config.params) {
      const query = tansParams(config.params)
      if (query) {
        config.url = `${config.url}?${query}`
      }
      config.params = {}
    }
    if (!checkRepeatSubmit(config)) {
      return Promise.reject(new Error('数据正在处理，请勿重复提交'))
    }
    return config
  },
  (error) => Promise.reject(error)
)

// 响应拦截器
service.interceptors.response.use(
  (res) => {
    const responseType = res.config.responseType

    // 二进制响应
    if (responseType === 'blob' || responseType === 'arraybuffer') {
      const contentType = String(res.headers['content-type'] || '')
      // 后端返回 JSON 说明下载失败，需要解析错误信息
      if (contentType.includes('application/json')) {
        const blob =
          responseType === 'arraybuffer' ? new Blob([res.data as ArrayBuffer]) : (res.data as Blob)
        return blob.text().then((text) => {
          let body: ApiResult
          try {
            body = JSON.parse(text)
          } catch {
            body = { code: 500, msg: '下载失败' }
          }
          const code = body.code || 500
          const msg = errorCode[String(code)] || body.msg || errorCode.default
          if (code === 401) {
            relogin()
            return Promise.reject(createRequestError('unauthorized', '登录已过期，请重新登录'))
          }
          if (!res.config.suppressError) {
            showToast({ type: 'fail', message: msg })
          }
          return Promise.reject(createRequestError('business', msg))
        })
      }
      return res.data
    }

    const body = res.data as ApiResult
    const code = body?.code ?? 200
    const msg = errorCode[String(code)] || body?.msg || errorCode.default

    if (code === 401) {
      relogin()
      return Promise.reject(createRequestError('unauthorized', '登录已过期，请重新登录'))
    }
    if (code !== 200) {
      if (!res.config.suppressError) {
        showToast({ type: 'fail', message: msg })
      }
      return Promise.reject(createRequestError('business', msg))
    }
    return body
  },
  (error: AxiosError) => {
    // 本地主动 reject（如防重复提交）已提示过，不再重复弹窗
    if (!axios.isAxiosError(error)) {
      return Promise.reject(error)
    }
    const status = error.response?.status
    const raw = error.message || ''
    let kind: RequestErrorKind = 'business'
    let message = raw
    if (status === 401) {
      relogin()
      kind = 'unauthorized'
      message = '登录已过期，请重新登录'
    } else if (error.code === 'ECONNABORTED' || /timeout/i.test(raw)) {
      kind = 'timeout'
      message = '请求超时，请检查网络后重试'
    } else if (!error.response) {
      kind = 'network'
      message = '无法连接服务器，请稍后重试'
    } else if (status && status >= 500) {
      kind = 'server'
      message = '服务器异常，请稍后重试'
    } else if (status === 403) {
      message = '没有权限访问该资源'
    } else if (raw.includes('Request failed with status code')) {
      message = `系统接口${raw.slice(-3)}异常`
    }
    if (kind !== 'unauthorized' && !error.config?.suppressError) {
      showToast({ type: 'fail', message })
    }
    return Promise.reject(createRequestError(kind, message, status))
  }
)

/** 统一请求入口，响应体已由拦截器解包为 { code, msg, data } */
export function request<T = any>(config: AxiosRequestConfig): Promise<ApiResult<T>> {
  return service.request(config) as unknown as Promise<ApiResult<T>>
}

export function get<T = any>(
  url: string,
  params?: Record<string, any>,
  config?: AxiosRequestConfig
): Promise<ApiResult<T>> {
  return request<T>({ url, method: 'get', params, ...config })
}

export function post<T = any>(
  url: string,
  data?: any,
  config?: AxiosRequestConfig
): Promise<ApiResult<T>> {
  return request<T>({ url, method: 'post', data, ...config })
}

export function put<T = any>(
  url: string,
  data?: any,
  config?: AxiosRequestConfig
): Promise<ApiResult<T>> {
  return request<T>({ url, method: 'put', data, ...config })
}

export function del<T = any>(
  url: string,
  params?: Record<string, any>,
  config?: AxiosRequestConfig
): Promise<ApiResult<T>> {
  return request<T>({ url, method: 'delete', params, ...config })
}

export interface UploadResult {
  /** 已上传文件名（PC photoUrls 存的就是 fileName） */
  fileName?: string
  newFileName?: string
  originalFilename?: string
  url?: string
}

/** 文件上传（RuoYi /common/upload 同口径，返回 fileName 供业务字段保存；onProgress 0-100） */
export function upload(file: File, onProgress?: (percent: number) => void): Promise<UploadResult> {
  const formData = new FormData()
  formData.append('file', file)
  return request<UploadResult>({
    url: '/common/upload',
    method: 'post',
    data: formData,
    headers: { 'Content-Type': 'multipart/form-data' },
    onUploadProgress: onProgress
      ? (event) => {
          const total = event.total || 0
          if (total > 0) onProgress(Math.min(99, Math.round((event.loaded / total) * 100)))
        }
      : undefined
  }).then((res) => {
    onProgress?.(100)
    // AjaxResult 把 fileName/url 放在响应顶层（也可能包在 data 里），两种形状都兼容
    const body = (res.data || res) as UploadResult
    return {
      fileName: body.fileName,
      newFileName: body.newFileName,
      originalFilename: body.originalFilename,
      url: body.url
    }
  })
}

export default service
