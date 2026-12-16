import { defineStore } from 'pinia'
import { syncSsoCookie, clearSsoCookie } from '@/utils/sso'

const LS_TOKEN   = 'edop_token'
const LS_USER    = 'edop_user'

export const useAuthStore = defineStore('auth', {
  state: () => ({
    token: localStorage.getItem(LS_TOKEN) || '',
    user: JSON.parse(localStorage.getItem(LS_USER) || 'null')
  }),
  getters: {
    username: (s) => s.user?.userName || s.user?.username || '',
    userId:   (s) => s.user?.userId || s.user?.user_id
  },
  actions: {
    setLogin(token, user) {
      this.token = token
      this.user  = user
      localStorage.setItem(LS_TOKEN, token)
      localStorage.setItem(LS_USER, JSON.stringify(user))
      // 登录那一刻就把管理端登录态打通：写入 Admin-Token Cookie，
      // 之后 iframe / 新标签打开管理端（消息、待办、业务模块）全部免登录。
      syncSsoCookie(token)
    },
    logout() {
      this.token = ''
      this.user  = null
      localStorage.removeItem(LS_TOKEN)
      localStorage.removeItem(LS_USER)
      clearSsoCookie()
    }
  }
})
