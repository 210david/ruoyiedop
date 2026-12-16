import axios from 'axios'
import { useAuthStore } from '@/stores/auth'
import router from '@/router'
import { getServerUrl, hasConfig } from '@/utils/serverConfig'

/**
 * 后端 base URL (动态):
 *   - 生产期: 从 localStorage 读用户配置的服务器地址
 *   - 开发期: vite proxy 仍然可用(优先用配置,无配置则用 /api)
 */
function getDynamicBaseURL() {
  // 开发期(热部署)始终走 vite proxy，避免 localStorage 里残留的服务器地址把请求打到远端
  if (import.meta.env.DEV) return '/api'
  if (hasConfig()) {
    return getServerUrl()
  }
  // 生产期: SPA 由 nginx(8082) 下发, 同源走 /prod-api 代理到后端 82
  return '/prod-api'
}

const request = axios.create({
  // 每次请求时动态取(配置变更后不用重建 axios 实例)
  baseURL: getDynamicBaseURL(),
  timeout: 15000
})

// 请求拦截:每次请求动态刷新 baseURL + 自动带 token
request.interceptors.request.use(config => {
  config.baseURL = getDynamicBaseURL()
  const auth = useAuthStore()
  if (auth.token) {
    config.headers['Authorization'] = 'Bearer ' + auth.token
  }
  return config
})

// 响应拦截:401 → 清 token → 跳登录;网络失败(可能是服务器地址错了)
request.interceptors.response.use(
  resp => {
    const d = resp.data
    // 若依返回 {code:200, data, msg} 风格
    if (d && typeof d.code !== 'undefined' && d.code !== 200) {
      if (d.code === 401) {
        const auth = useAuthStore()
        auth.logout()
        router.push('/login')
      }
      return Promise.reject(new Error(d.msg || '请求失败'))
    }
    return d
  },
  err => {
    const auth = useAuthStore()
    if (err.response?.status === 401) {
      auth.logout()
      router.push('/login')
    }
    return Promise.reject(err)
  }
)

export default request
