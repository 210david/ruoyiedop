import { get, post } from '@/utils/request'
import type { AxiosRequestConfig } from 'axios'

export interface LoginForm {
  username: string
  password: string
  code: string
  uuid: string
}

/** /captchaImage 业务字段平铺在返回体顶层 */
export interface CaptchaResult {
  captchaEnabled: boolean
  uuid: string
  img: string
}

/** /login 返回 token 平铺在顶层 */
export interface LoginResult {
  token: string
}

/** /getInfo 返回 user / roles / permissions 平铺在顶层 */
export interface UserInfoResult {
  user: {
    userId: number | string
    userName: string
    nickName: string
    avatar?: string
    /** 发起流程「当前部门」默认值用 */
    dept?: { deptId?: number; deptName?: string }
  }
  roles?: string[]
  permissions?: string[]
}

/** 登录 */
export function login(data: LoginForm) {
  return post<LoginResult>('/login', data, {
    isToken: false,
    repeatSubmit: false
  })
}

/** 获取图形验证码（config 可传 suppressError 等覆盖项，如登录页连通性探测） */
export function getCodeImg(config?: AxiosRequestConfig) {
  return get<CaptchaResult>('/captchaImage', undefined, {
    isToken: false,
    timeout: 20000,
    ...config
  })
}

/** 获取用户信息 / 角色 / 权限 */
export function getInfo() {
  return get<UserInfoResult>('/getInfo')
}

/** 退出登录 */
export function logout() {
  return post('/logout')
}
