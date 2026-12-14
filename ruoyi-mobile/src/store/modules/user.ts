import { defineStore } from 'pinia'
import { getInfo, login, logout, type UserInfoResult } from '@/api/login'
import { getToken, removeToken, setToken } from '@/utils/auth'
import { getApiBase } from '@/utils/server'

interface UserState {
  token: string
  userId: number | string
  name: string
  nickName: string
  /** 所属部门名（流程表单「当前部门」默认值用） */
  deptId: number | string
  deptName: string
  avatar: string
  roles: string[]
  permissions: string[]
}

/** 头像等资源无法带 Authorization 头，与 PC 端一致改用 token 参数访问 */
function buildResourceUrl(resource: string): string {
  if (!resource || /^https?:\/\//i.test(resource)) return resource
  return `${getApiBase()}/common/file/access?resource=${encodeURIComponent(
    resource
  )}&token=${getToken()}`
}

const useUserStore = defineStore('user', {
  state: (): UserState => ({
    token: getToken(),
    userId: '',
    name: '',
    nickName: '',
    deptId: '',
    deptName: '',
    avatar: '',
    roles: [],
    permissions: []
  }),
  actions: {
    /** 登录：成功后按现有约定写入 Admin-Token */
    async login(form: { username: string; password: string; code?: string; uuid?: string }) {
      const res = await login({
        username: form.username.trim(),
        password: form.password,
        code: form.code || '',
        uuid: form.uuid || ''
      })
      setToken(res.token)
      this.token = res.token
    },
    /** 拉取用户信息、角色、权限 */
    async fetchInfo() {
      const res = await getInfo()
      const user = res.user || ({} as UserInfoResult['user'])
      this.userId = user.userId ?? ''
      this.name = user.userName || ''
      this.nickName = user.nickName || user.userName || ''
      this.deptId = user.dept?.deptId ?? ''
      this.deptName = user.dept?.deptName || ''
      this.avatar = user.avatar ? buildResourceUrl(user.avatar) : ''
      this.roles = res.roles && res.roles.length > 0 ? res.roles : ['ROLE_DEFAULT']
      this.permissions = res.permissions || []
      return res
    },
    /** 退出登录 */
    async logout() {
      try {
        await logout()
      } finally {
        this.reset()
      }
    },
    /** 清空本地登录态 */
    reset() {
      this.token = ''
      this.userId = ''
      this.name = ''
      this.nickName = ''
      this.deptId = ''
      this.deptName = ''
      this.avatar = ''
      this.roles = []
      this.permissions = []
      removeToken()
    }
  }
})

export default useUserStore
