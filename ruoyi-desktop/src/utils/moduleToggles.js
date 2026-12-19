/**
 * 模块开关 — 跨组件共享的本地覆盖状态
 *
 * ModuleCenter.vue (开关 toggle) 写入
 * Workbench.vue  (工作台宫格)   读取
 * 同一个 reactive 对象, 改了自动响应.
 *
 * 数据持久化在 localStorage: edop:moduleToggles:<username>
 */
import { reactive, watch } from 'vue'

/** 本地覆盖表: { menuKey: true(启用) / false(停用) } */
export const overrides = reactive({})

let _currentUser = ''

export function setCurrentUser(username) {
  if (username && username !== _currentUser) {
    _currentUser = username
    loadFromStorage()
  }
}

function storageKey() {
  return `edop:moduleToggles:${_currentUser || 'default'}`
}

/** 从 localStorage 读 (按用户隔离) */
export function loadFromStorage() {
  try {
    const raw = localStorage.getItem(storageKey())
    // 先清空旧值再合并, 防止用户切换账号后残留
    Object.keys(overrides).forEach(k => delete overrides[k])
    if (raw) {
      const data = JSON.parse(raw)
      Object.assign(overrides, data)
    }
  } catch {}
}

/** 写 localStorage */
function saveToStorage() {
  try {
    localStorage.setItem(storageKey(), JSON.stringify(overrides))
  } catch {}
}

/**
 * 计算最终权限: backend (getRouters) OR 本地 override
 * - 如果本地有 override → 以 override 为准 (toggle 过)
 * - 否则 → 看 backend permittedMenuKeys
 */
export function resolvePermitted(menuKey, backendPermitted) {
  if (overrides[menuKey] !== undefined) return overrides[menuKey]
  return backendPermitted
}

/** 监听变化自动写 localStorage (防抖 200ms) */
let _saveTimer = null
watch(overrides, () => {
  clearTimeout(_saveTimer)
  _saveTimer = setTimeout(saveToStorage, 200)
}, { deep: true })

/** 监听其他 Tab 的 storage 变化 (同一个浏览器不同 Tab) */
if (typeof window !== 'undefined') {
  window.addEventListener('storage', (e) => {
    if (e.key && e.key.startsWith('edop:moduleToggles:')) {
      loadFromStorage()
    }
  })
}
