/**
 * Token 存储
 * 与 PC 端保持一致使用 Admin-Token 键名和 Bearer 方案；
 * 移动端 / WebView 内 Cookie 偶发被清理，因此改存 localStorage。
 */
const TokenKey = 'Admin-Token'

export function getToken(): string {
  return localStorage.getItem(TokenKey) || ''
}

export function setToken(token: string): void {
  localStorage.setItem(TokenKey, token)
}

export function removeToken(): void {
  localStorage.removeItem(TokenKey)
}
