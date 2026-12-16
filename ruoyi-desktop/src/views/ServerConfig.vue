<template>
  <div class="setup-wrap">
    <!-- 客户端无系统标题栏 → 顶部留一条可拖动区 -->
    <div v-if="isElectron" class="win-drag"></div>
    <!-- 背景 -->
    <div class="bg-blur"></div>

    <!-- 居中卡片 -->
    <div class="setup-card">
      <!-- 右上角代理设置 -->
      <a class="proxy-link" @click.prevent="showProxy = true">代理设置</a>

      <!-- 绿色 e logo -->
      <div class="logo-wrap">
        <svg class="logo-e" viewBox="0 0 64 64" xmlns="http://www.w3.org/2000/svg">
          <defs>
            <linearGradient id="eg" x1="0" y1="0" x2="1" y2="1">
              <stop offset="0%" stop-color="#10b981"/>
              <stop offset="100%" stop-color="#059669"/>
            </linearGradient>
          </defs>
          <circle cx="32" cy="32" r="30" fill="url(#eg)"/>
          <!-- 真正的小写 e: 椭圆 + 中间横线 -->
          <path d="M38 20c-7 0-12 5-12 12 0 8 6 13 14 13 5 0 9-2 11-5l-4-3c-1.5 1.8-4 3-7 3-4 0-7-2-8.5-6h16.5c.5-5-3.5-11-10.5-11zm-7 9c1-3 3-5 7-5 3 0 5.5 2 6.5 5h-13.5z"
                fill="#fff"/>
        </svg>
      </div>

      <div class="card-title">欢迎使用 EDOP 工作台</div>
      <div class="card-subtitle">{{ subtitle }}</div>

      <!-- 管理员锁定：地址由环境变量/预置文件固定，不能在这里改 -->
      <div v-if="locked" class="locked-box">
        <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
          <rect x="3" y="11" width="18" height="11" rx="2" ry="2"/><path d="M7 11V7a5 5 0 0 1 10 0v4"/>
        </svg>
        <div>
          服务器地址已由管理员固定（{{ serverInfo?.sourceLabel || '预置配置' }}），无需填写
          <div class="locked-url">{{ serverInfo?.base }}</div>
        </div>
      </div>

      <!-- 输入框 -->
      <div class="input-wrap">
        <span class="input-icon">
          <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
            <rect x="2" y="3" width="20" height="14" rx="2" ry="2"/>
            <line x1="8" y1="21" x2="16" y2="21"/>
            <line x1="12" y1="17" x2="12" y2="21"/>
          </svg>
        </span>
        <input
          v-model="serverUrl"
          :disabled="locked"
          :placeholder="locked ? '由管理员固定' : '请输入服务器地址'"
          @keyup.enter="confirm"
          spellcheck="false"
        />
      </div>

      <div class="hint">
        示例: <code>36.138.249.220:8082</code>（自动补 /prod-api）
      </div>

      <!-- 最近使用过的服务器（点击回填） -->
      <div v-if="!locked && recentList.length" class="recent">
        <span class="recent-label">最近使用</span>
        <a
          v-for="r in recentList"
          :key="r.url"
          :class="['recent-item', { cur: r.url === serverUrl }]"
          @click="serverUrl = r.url"
          :title="r.url"
        >{{ prettyUrl(r.url) }}</a>
      </div>

      <div v-if="error" class="err-msg">{{ error }}</div>

      <!-- 确定按钮 -->
      <button class="confirm-btn" :disabled="loading || locked" @click="confirm">
        <span>{{ loading ? '连接中…' : (locked ? '地址已锁定' : '确 定') }}</span>
      </button>

      <div class="tip">
        <template v-if="locked">如需更换服务器地址，请联系系统管理员</template>
        <template v-else>不确定服务器地址? 请联系系统管理员<template v-if="!isLocalSetup"> · <a @click="resetAndSkip">使用本地默认 →</a></template></template>
      </div>
    </div>

    <!-- 代理设置小弹窗 -->
    <div v-if="showProxy" class="proxy-modal" @click.self="showProxy = false">
      <div class="proxy-card">
        <div class="proxy-title">代理设置</div>
        <div class="proxy-row">
          <label>HTTP 代理 (可选)</label>
          <input v-model="proxy" placeholder="http://proxy:8080" />
        </div>
        <div class="proxy-actions">
          <button class="btn-cancel" @click="showProxy = false">取消</button>
          <button class="btn-save" @click="saveProxy">保存</button>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, computed, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { setServerUrl, getServerUrl, normalizeServerUrl, sameOriginServerUrl } from '@/utils/serverConfig'

const router = useRouter()
/** 是否在客户端里（无边框窗口，需要自己提供拖动区） */
const isElectron = !!(window.electronAPI && window.electronAPI.setBadge)
// 客户端首次启动时配置页由本机打包的 dist 直接打开（file://），不再挂靠远程 /desktop/
const isLocalSetup = isElectron && location.protocol === 'file:'
const serverUrl = ref(getServerUrl() || sameOriginServerUrl() || '')
const loading = ref(false)
const error = ref('')
const showProxy = ref(false)
const proxy = ref(localStorage.getItem('edop_proxy') || '')
/** 主进程返回的当前服务器信息：base/source/locked/lastUrl/recent */
const serverInfo = ref(null)
const locked = computed(() => !!serverInfo.value?.locked)
const subtitle = computed(() => {
  if (locked.value) return '服务器地址已由管理员统一配置'
  if (serverInfo.value?.lastUrl) return '请确认或更换后端服务器地址'
  return '首次启动需要配置后端服务器地址'
})
const recentList = computed(() => (serverInfo.value?.recent || []).filter(r => r && r.url))

function prettyUrl(u) {
  return String(u || '').replace(/^https?:\/\//i, '').replace(/\/+$/, '')
}

// 配置页是浅灰背景 → 窗口按钮底色同步；同时读当前服务器信息（回填上次地址/最近使用）
onMounted(async () => {
  window.electronAPI?.setTitleBar?.({ color: '#f5f6fa', symbolColor: '#4e5969' })
  if (isElectron && window.electronAPI?.getServerInfo) {
    try {
      serverInfo.value = await window.electronAPI.getServerInfo()
      const info = serverInfo.value
      if (info?.lastUrl) serverUrl.value = info.lastUrl
      else if (!serverUrl.value && info?.base && info.source !== 'default') serverUrl.value = info.base
    } catch (e) { /* 读不到就按纯手输处理 */ }
  }
})

function validate(url) {
  const u = url.trim()
  if (!u) return '请输入服务器地址'
  // 简单格式校验
  if (!/^(https?:\/\/)?([\w.-]+)(:\d+)?(\/.*)?$/i.test(u)) {
    return '地址格式不正确,请检查'
  }
  return null
}

async function testConnection(url) {
  // 尝试拿个 favicon 或 /login 接口判断可达
  try {
    const resp = await fetch(url + '/login', {
      method: 'OPTIONS',
      mode: 'no-cors',
      cache: 'no-cache',
    })
    // no-cors 下拿不到状态码,只要没抛异常就认为可达
    return true
  } catch (e) {
    // 跨域或网络错误也算可达(可能只是 CORS 没配)
    // 只要不是 DNS 找不到或端口不通
    return false
  }
}

async function confirm() {
  error.value = ''
  const v = validate(serverUrl.value)
  if (v) { error.value = v; return }

  loading.value = true
  try {
    // 客户端：交给主进程探测、保存到 userData/edop-server.json，并打开远程 /desktop/
    if (isElectron && window.electronAPI?.connectServer) {
      const res = await window.electronAPI.connectServer(serverUrl.value)
      if (!res || res.ok === false) throw new Error(res?.error || '连接失败')
      return
    }

    const url = normalizeServerUrl(serverUrl.value)
    // 存起来(先存,axios baseURL 从 localStorage 读)
    setServerUrl(url)
    serverUrl.value = url

    // 尝试验证
    const fullUrl = /^https?:\/\//i.test(url) ? url : 'http://' + url
    await testConnection(fullUrl)

    // 刷新 axios baseURL(已在 request.js 每次请求时动态读取)
    // 跳登录页
    router.replace('/login')
  } catch (e) {
    error.value = '连接失败: ' + (e.message || '请检查服务器地址是否正确')
  } finally {
    loading.value = false
  }
}

async function resetAndSkip() {
  const fallback = sameOriginServerUrl() || 'localhost:82'
  serverUrl.value = fallback
  if (isElectron && window.electronAPI?.connectServer) {
    loading.value = true
    try {
      const res = await window.electronAPI.connectServer(fallback)
      if (!res || res.ok === false) error.value = res?.error || '连接失败'
    } finally {
      loading.value = false
    }
    return
  }
  setServerUrl(fallback)
  router.replace('/login')
}

function saveProxy() {
  if (proxy.value.trim()) {
    localStorage.setItem('edop_proxy', proxy.value.trim())
  } else {
    localStorage.removeItem('edop_proxy')
  }
  showProxy.value = false
}
</script>

<style scoped>
.win-drag {
  position: fixed; top: 0; left: 0; right: 0; height: 46px; z-index: 50;
  -webkit-app-region: drag; app-region: drag;
}
.setup-wrap {
  min-height: 100vh; width: 100%;
  display: flex; align-items: center; justify-content: center;
  position: relative; overflow: hidden;
  background: #f5f6fa;
  font-family: -apple-system, BlinkMacSystemFont, "PingFang SC", "Microsoft YaHei", sans-serif;
}

/* 背景半透明(像易秒办截图那样叠在桌面图标上) */
.bg-blur {
  position: absolute; inset: 0;
  background: radial-gradient(ellipse at 30% 20%, rgba(16,185,129,0.08), transparent 60%),
              radial-gradient(ellipse at 70% 80%, rgba(59,130,246,0.06), transparent 60%),
              linear-gradient(135deg, #f5f6fa 0%, #eef0f5 100%);
}

/* 居中卡片 */
.setup-card {
  position: relative; z-index: 2;
  width: 420px; padding: 40px 48px 32px;
  background: #fff; border-radius: 14px;
  box-shadow: 0 12px 40px rgba(0,0,0,0.12), 0 2px 6px rgba(0,0,0,0.04);
  border: 1px solid rgba(0,0,0,0.04);
}

/* 代理链接 */
.proxy-link {
  position: absolute; top: 16px; right: 20px;
  font-size: 12px; color: #9ca3af; cursor: pointer;
  text-decoration: none; transition: color .15s;
}
.proxy-link:hover { color: #10b981; }

/* Logo */
.logo-wrap {
  display: flex; justify-content: center; margin-bottom: 18px;
}
.logo-e { width: 64px; height: 64px; filter: drop-shadow(0 6px 14px rgba(16,185,129,.35)); }

.card-title {
  text-align: center; font-size: 18px; font-weight: 600;
  color: #1f2937; margin-bottom: 6px;
}
.card-subtitle {
  text-align: center; font-size: 13px;
  color: #9ca3af; margin-bottom: 28px;
}

/* 输入框 */
.input-wrap {
  position: relative; margin-bottom: 10px;
}
.input-icon {
  position: absolute; left: 14px; top: 50%; transform: translateY(-50%);
  color: #9ca3af; display: flex;
}
.input-wrap input {
  width: 100%; padding: 12px 14px 12px 40px;
  font-size: 14px; border: 1px solid #e5e7eb;
  border-radius: 8px; outline: none;
  background: #fff; color: #1f2937;
  box-sizing: border-box;
  transition: border-color .18s, box-shadow .18s;
}
.input-wrap input::placeholder { color: #b8bcc3; }
.input-wrap input:focus {
  border-color: #10b981;
  box-shadow: 0 0 0 3px rgba(16,185,129,.12);
}
.input-wrap input:focus + .input-icon,
.input-wrap input:focus ~ .input-icon { /* no-op */ }

.hint {
  font-size: 12px; color: #b8bcc3; margin-bottom: 18px; padding-left: 2px;
}
.hint code {
  background: #f3f4f6; padding: 1px 6px; border-radius: 4px; color: #6b7280;
  font-family: Consolas, Menlo, monospace; font-size: 11px;
}

/* 管理员锁定提示 */
.locked-box {
  display: flex; gap: 10px; align-items: flex-start;
  padding: 10px 12px; margin-bottom: 14px;
  background: #f0fdf4; border: 1px solid #bbf7d0; border-radius: 8px;
  color: #15803d; font-size: 12px; line-height: 1.6;
}
.locked-box svg { flex-shrink: 0; margin-top: 2px; }
.locked-url {
  margin-top: 2px; font-family: Consolas, Menlo, monospace;
  font-size: 12px; color: #166534; word-break: break-all;
}

/* 最近使用过的服务器 */
.recent {
  display: flex; flex-wrap: wrap; align-items: center; gap: 6px;
  margin: -6px 0 14px; font-size: 12px;
}
.recent-label { color: #b8bcc3; margin-right: 2px; }
.recent-item {
  max-width: 100%; padding: 2px 8px; border-radius: 12px;
  background: #f3f4f6; color: #6b7280; cursor: pointer;
  white-space: nowrap; overflow: hidden; text-overflow: ellipsis;
  transition: all .15s;
}
.recent-item:hover { background: #e0f2fe; color: #0369a1; }
.recent-item.cur { background: #dcfce7; color: #15803d; }

.err-msg {
  color: #ef4444; font-size: 13px; padding: 6px 10px;
  background: #fef2f2; border-radius: 6px; margin-bottom: 12px;
}

/* 确定按钮 */
.confirm-btn {
  width: 100%; padding: 12px; margin-bottom: 16px;
  background: linear-gradient(135deg, #3b82f6 0%, #2563eb 100%);
  color: #fff; border: 0; border-radius: 8px;
  font-size: 15px; font-weight: 500; letter-spacing: 6px;
  cursor: pointer;
  box-shadow: 0 4px 12px rgba(59,130,246,.25);
  transition: all .18s;
}
.confirm-btn:hover:not(:disabled) {
  background: linear-gradient(135deg, #2563eb 0%, #1d4ed8 100%);
  box-shadow: 0 6px 18px rgba(59,130,246,.35);
}
.confirm-btn:active:not(:disabled) { transform: translateY(1px); }
.confirm-btn:disabled {
  background: #c7d2fe; cursor: wait; box-shadow: none;
}

.tip {
  text-align: center; font-size: 12px; color: #b8bcc3;
}
.tip a { color: #10b981; cursor: pointer; text-decoration: none; }
.tip a:hover { text-decoration: underline; }

/* 代理弹窗 */
.proxy-modal {
  position: absolute; inset: 0; background: rgba(0,0,0,0.35);
  display: flex; align-items: center; justify-content: center; z-index: 10;
}
.proxy-card {
  width: 320px; background: #fff; border-radius: 10px; padding: 22px;
  box-shadow: 0 20px 60px rgba(0,0,0,0.25);
}
.proxy-title { font-size: 15px; font-weight: 600; margin-bottom: 14px; color: #1f2937; }
.proxy-row label { font-size: 12px; color: #6b7280; display: block; margin-bottom: 6px; }
.proxy-row input {
  width: 100%; padding: 9px 12px;
  border: 1px solid #e5e7eb; border-radius: 6px;
  font-size: 13px; outline: none; box-sizing: border-box;
}
.proxy-row input:focus { border-color: #10b981; }
.proxy-actions { display: flex; justify-content: flex-end; gap: 10px; margin-top: 18px; }
.proxy-actions button { padding: 7px 18px; border-radius: 6px; font-size: 13px; cursor: pointer; border: 1px solid; }
.btn-cancel { background: #fff; border-color: #e5e7eb; color: #6b7280; }
.btn-cancel:hover { background: #f9fafb; }
.btn-save { background: linear-gradient(135deg, #10b981, #059669); color: #fff; border-color: transparent; }
.btn-save:hover { filter: brightness(1.05); }
</style>
