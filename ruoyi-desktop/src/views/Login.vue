<template>
  <div class="login-wrap">
    <!-- 客户端无系统标题栏 → 顶部留一条可拖动区，窗口才能被挪动 -->
    <div v-if="isElectron" class="win-drag"></div>
    <!-- 背景光晕 -->
    <div class="bg-glow glow-1"></div>
    <div class="bg-glow glow-2"></div>
    <div class="bg-glow glow-3"></div>

    <div class="login-card">
      <!-- ============ 左侧品牌区 ============ -->
      <div class="brand-side">
        <div class="brand-logo">
          <svg width="32" height="32" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
            <path d="M12 2L2 7l10 5 10-5-10-5z"/>
            <path d="M2 17l10 5 10-5"/>
            <path d="M2 12l10 5 10-5"/>
          </svg>
        </div>
        <div class="brand-title">EDOP</div>
        <div class="brand-subtitle">数字化运营工作台</div>

        <ul class="brand-features">
          <li>
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><polyline points="20 6 9 17 4 12"/></svg>
            实时待办 · 消息零延迟推送
          </li>
          <li>
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><polyline points="20 6 9 17 4 12"/></svg>
            即时通讯 · 同事快速沟通
          </li>
          <li>
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><polyline points="20 6 9 17 4 12"/></svg>
            单点登录 · 无缝跳转业务系统
          </li>
        </ul>

        <div class="brand-version">v1.0.8 · 赢隆食品数字化运营平台</div>
      </div>

      <!-- ============ 右侧登录区 ============ -->
      <div class="form-side">
        <div class="form-header">
          <div class="form-logo">
            <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <path d="M12 2L2 7l10 5 10-5-10-5z"/>
              <path d="M2 17l10 5 10-5"/>
            </svg>
          </div>
          <div class="form-title">EDOP 工作台</div>
        </div>

        <h2 class="welcome">欢迎回来</h2>
        <p class="welcome-sub">登录你的账户,开启高效办公之旅</p>

        <div class="form">
          <div class="field">
            <span class="field-icon">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/></svg>
            </span>
            <input v-model="form.username" placeholder="请输入账号" @keyup.enter="doLogin" />
          </div>

          <div class="field">
            <span class="field-icon">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="11" width="18" height="11" rx="2" ry="2"/><path d="M7 11V7a5 5 0 0 1 10 0v4"/></svg>
            </span>
            <input v-model="form.password" type="password" placeholder="请输入密码" @keyup.enter="doLogin" />
            <span class="field-tip" @click="needCaptcha=true" v-if="false"></span>
          </div>

          <div v-if="error" class="error">{{ error }}</div>

          <button class="login-btn" :disabled="loading" @click="doLogin">
            <span>{{ loading ? '登录中…' : '登 录' }}</span>
            <svg v-if="!loading" width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><line x1="5" y1="12" x2="19" y2="12"/><polyline points="12 5 19 12 12 19"/></svg>
          </button>

          <div class="form-footer">
            <span class="tip" v-if="needCaptcha">当前服务器已开启验证码,请在后台网页端先登录。</span>
            <span class="footer-links">
              <a v-if="canSwitch" class="switch-link" @click="switchOpen = true">切换服务器</a>
              <a class="go-web" @click="goWebVersion">网页版在线使用 →</a>
            </span>
          </div>
        </div>
      </div>
    </div>

    <div class="page-footer">
      © 2026 赢隆食品 · YLSP v1.0<template v-if="isElectron && currentBase"> · 服务器 {{ prettyBase }}</template>
    </div>

    <!-- 切换服务器确认弹窗 -->
    <div v-if="switchOpen" class="switch-mask" @click.self="switchOpen = false">
      <div class="switch-dialog">
        <div class="sd-title">切换服务器</div>
        <div class="sd-body">
          当前服务器：<code>{{ currentBase }}</code>
          <div class="sd-note">切换后将退出当前登录，并清除本机保存的该服务器登录状态，需要在新服务器重新登录。</div>
        </div>
        <div class="sd-actions">
          <button class="sd-cancel" @click="switchOpen = false">取消</button>
          <button class="sd-ok" :disabled="switching" @click="doSwitch">{{ switching ? '跳转中…' : '继续切换' }}</button>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, computed, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { login, getInfo } from '@/api'
import { useAuthStore } from '@/stores/auth'
import { useWs } from '@/utils/ws'

const router = useRouter()
const auth = useAuthStore()
/** 是否在客户端里（无边框窗口，需要自己提供拖动区） */
const isElectron = !!(window.electronAPI && window.electronAPI.setBadge)
const form = ref({ username: 'fengmeng', password: 'yl@123456' })
const loading = ref(false)
const error = ref('')
const needCaptcha = ref(false)

// ========== 切换服务器 ==========
const serverInfo = ref(null)
const switchOpen = ref(false)
const switching = ref(false)
// 当前生效的服务器地址：优先用主进程返回的（与真正加载的页面一致）
const currentBase = computed(() => serverInfo.value?.base || location.origin)
const prettyBase = computed(() => String(currentBase.value || '').replace(/^https?:\/\//i, '').replace(/\/+$/, ''))
// 未被管理员固定（env / locked 预置）时才允许在客户端内切换
const canSwitch = computed(() => isElectron && !!window.electronAPI?.switchServer && !serverInfo.value?.locked)

// 登录页是米色背景 → 右上角系统窗口按钮也要跟着米色，别压一块白
onMounted(async () => {
  window.electronAPI?.setTitleBar?.({ color: '#fdf6ef', symbolColor: '#4e5969' })
  if (isElectron && window.electronAPI?.getServerInfo) {
    try { serverInfo.value = await window.electronAPI.getServerInfo() } catch (e) { /* ignore */ }
  }
})

async function doSwitch() {
  if (switching.value) return
  switching.value = true
  try {
    // 先退出登录（清 token / 用户信息），主进程还会再清一次该服务器 origin 的本地存储
    auth.logout()
    const r = await window.electronAPI.switchServer()
    if (r && r.ok === false) {
      error.value = r.error || '切换失败'
      switching.value = false
      return
    }
    // 主进程会加载本机配置页，本页面随后被卸载
  } catch (e) {
    error.value = '切换失败: ' + (e.message || '请稍后重试')
    switching.value = false
  }
}

async function doLogin() {
  if (!form.value.username || !form.value.password) { error.value = '请输入账号和密码'; return }
  loading.value = true; error.value = ''
  try {
    const r = await login(form.value)
    if (r.code === 200 && r.token) {
      auth.token = r.token
      let user = r.user
      try {
        const info = await getInfo()
        if (info?.code === 200 && info.user) user = info.user
      } catch {}
      auth.setLogin(r.token, user || { userName: form.value.username })
      try {
        const proto = location.protocol === 'https:' ? 'wss' : 'ws'
        const wsUrl = `${proto}://${location.host}/ws/push`
        useWs(wsUrl + '?token=' + r.token).connect()
      } catch {}
      router.replace('/home')
    } else {
      error.value = r.msg || '登录失败'
      if (String(r.msg || '').includes('验证码')) needCaptcha.value = true
    }
  } catch (e) {
    error.value = e.message || '网络错误'
    if (String(e.message).includes('验证码')) needCaptcha.value = true
  } finally { loading.value = false }
}

function goWebVersion() {
  const base = String(currentBase.value || location.origin || '').replace(/\/prod-api\/?$/i, '').replace(/\/+$/, '')
  window.open((base || 'http://localhost:8082') + '/login', '_blank')
}
</script>

<style scoped>
/* ============ 页面背景:浅米色 + 光晕 ============ */
.win-drag {
  position: fixed; top: 0; left: 0; right: 0; height: 46px; z-index: 50;
  -webkit-app-region: drag; app-region: drag;
}
.login-wrap {
  min-height: 100%; display: flex; flex-direction: column;
  align-items: center; justify-content: center;
  background: #fdf6ef;
  font-family: "PingFang SC", "Microsoft YaHei", system-ui, sans-serif;
  position: relative; overflow: hidden; padding: 40px 20px;
}
.bg-glow {
  position: absolute; border-radius: 50%; filter: blur(90px); opacity: 0.55;
  pointer-events: none;
}
.glow-1 { width: 500px; height: 500px; background: radial-gradient(circle, #d4735a, transparent 70%); top: -180px; left: -120px; }
.glow-2 { width: 480px; height: 480px; background: radial-gradient(circle, #c8a882, transparent 70%); bottom: -160px; right: -140px; }
.glow-3 { width: 360px; height: 360px; background: radial-gradient(circle, #e8b4a0, transparent 70%); top: 40%; right: 30%; opacity: 0.35; }

/* ============ 双栏卡片 ============ */
.login-card {
  display: flex; width: 920px; height: 540px;
  background: #fff; border-radius: 16px; overflow: hidden;
  box-shadow: 0 20px 60px rgba(107, 44, 44, 0.15), 0 2px 10px rgba(0,0,0,.05);
  position: relative; z-index: 1;
}

/* ============ 左侧品牌区:深红渐变 ============ */
.brand-side {
  width: 42%; flex-shrink: 0;
  background: linear-gradient(155deg, #6b2c2c 0%, #4a1a1a 60%, #3a1212 100%);
  color: #f5e6d3; padding: 44px 40px;
  display: flex; flex-direction: column;
  position: relative; overflow: hidden;
}
.brand-side::before {
  content: ''; position: absolute; top: 0; right: 0; bottom: 0; width: 60%;
  background: radial-gradient(ellipse at 90% 30%, rgba(255,255,255,0.08), transparent 60%);
  pointer-events: none;
}
.brand-side::after {
  content: ''; position: absolute; left: 0; bottom: 0; width: 100%; height: 50%;
  background: radial-gradient(ellipse at 30% 100%, rgba(212,115,90,0.25), transparent 60%);
  pointer-events: none;
}

.brand-logo {
  width: 52px; height: 52px; border-radius: 14px;
  background: rgba(255,255,255,0.12);
  border: 1px solid rgba(255,255,255,0.2);
  display: flex; align-items: center; justify-content: center;
  color: #f5e6d3; margin-bottom: 20px;
}
.brand-title {
  font-size: 32px; font-weight: 800; letter-spacing: 1px;
  color: #fff; margin-bottom: 4px;
}
.brand-subtitle {
  font-size: 16px; color: #e8c4a8; font-weight: 500; margin-bottom: 36px;
  padding-bottom: 20px; border-bottom: 1px solid rgba(255,255,255,0.12);
}

.brand-features { list-style: none; padding: 0; margin: 0; flex: 1; }
.brand-features li {
  display: flex; align-items: center; gap: 10px;
  font-size: 14px; color: #f5e6d3; margin-bottom: 14px;
}
.brand-features li svg {
  color: #e8b4a0; flex-shrink: 0;
}

.brand-version {
  font-size: 12px; color: rgba(255,255,255,0.35);
  padding-top: 16px; border-top: 1px solid rgba(255,255,255,0.08);
}

/* ============ 右侧登录区 ============ */
.form-side {
  flex: 1; padding: 48px 56px;
  display: flex; flex-direction: column; justify-content: center;
  background: linear-gradient(160deg, #fff 0%, #faf5ef 100%);
}
.form-header { display: none; }

.welcome {
  font-size: 26px; font-weight: 700; color: #2c1810; margin-bottom: 6px;
}
.welcome-sub {
  font-size: 13px; color: #8a6f5a; margin-bottom: 32px;
}

.form { width: 100%; }
.field {
  position: relative; margin-bottom: 22px;
}
.field-icon {
  position: absolute; left: 14px; top: 50%; transform: translateY(-50%);
  color: #b8956e; display: flex;
}
.field input {
  width: 100%; padding: 12px 14px 12px 40px;
  border: 1px solid #e6d5c4; border-radius: 10px;
  font-size: 14px; outline: none;
  background: #fff; color: #2c1810;
  transition: border-color .2s, box-shadow .2s;
  box-sizing: border-box;
}
.field input::placeholder { color: #b8956e; }
.field input:focus {
  border-color: #8b2a2a;
  box-shadow: 0 0 0 3px rgba(139,42,42,0.08);
}

.error {
  color: #c0392b; font-size: 13px; text-align: center;
  padding: 8px; background: #fdf2f2; border-radius: 8px; margin-bottom: 8px;
}

/* 登录按钮 */
.login-btn {
  width: 100%; padding: 13px; margin-top: 12px;
  background: linear-gradient(135deg, #8b2a2a 0%, #6b2020 100%);
  color: #fff; border: 0; border-radius: 10px;
  font-size: 15px; font-weight: 600; letter-spacing: 2px;
  cursor: pointer;
  display: flex; align-items: center; justify-content: center; gap: 8px;
  box-shadow: 0 6px 16px rgba(139,42,42,0.3);
  transition: all .2s;
}
.login-btn:hover:not(:disabled) {
  background: linear-gradient(135deg, #a33535 0%, #7a2525 100%);
  box-shadow: 0 8px 20px rgba(139,42,42,0.4);
  transform: translateY(-1px);
}
.login-btn:active:not(:disabled) { transform: translateY(0); }
.login-btn:disabled {
  background: #c9b8aa; cursor: wait; box-shadow: none;
}

.form-footer {
  margin-top: 18px; display: flex; justify-content: space-between; align-items: center; gap: 12px;
}
.form-footer .tip { color: #d97706; font-size: 12px; flex: 1; }
.footer-links { display: flex; align-items: center; gap: 14px; margin-left: auto; }
.go-web {
  font-size: 13px; color: #8b2a2a; cursor: pointer; text-decoration: none;
  transition: color .15s;
}
.go-web:hover { color: #a33535; text-decoration: underline; }
.switch-link {
  font-size: 13px; color: #8a6f5a; cursor: pointer; text-decoration: none;
  transition: color .15s;
}
.switch-link:hover { color: #6b2c2c; text-decoration: underline; }

/* ============ 切换服务器确认弹窗 ============ */
.switch-mask {
  position: fixed; inset: 0; z-index: 100;
  background: rgba(44, 24, 16, 0.28);
  display: flex; align-items: center; justify-content: center;
  animation: sdFade .12s ease-out;
}
.switch-dialog {
  width: 396px; padding: 22px 24px 18px;
  background: #fff; border-radius: 14px;
  box-shadow: 0 24px 64px rgba(44, 24, 16, 0.24), 0 2px 8px rgba(0, 0, 0, 0.06);
  border: 1px solid #f0e4d6;
}
.sd-title { font-size: 16px; font-weight: 700; color: #2c1810; margin-bottom: 12px; }
.sd-body { font-size: 13px; color: #5c4433; line-height: 1.9; }
.sd-body code {
  background: #fbf3ea; padding: 2px 7px; border-radius: 5px;
  font-family: Consolas, Menlo, monospace; font-size: 12px; color: #8b2a2a;
  word-break: break-all;
}
.sd-note { margin-top: 6px; color: #8a6f5a; font-size: 12px; line-height: 1.7; }
.sd-actions { display: flex; justify-content: flex-end; gap: 10px; margin-top: 20px; }
.sd-actions button {
  padding: 8px 20px; border-radius: 8px; font-size: 13px; cursor: pointer;
  border: 1px solid transparent; transition: all .15s;
}
.sd-cancel { background: #fff; border-color: #e6d5c4; color: #6b5445; }
.sd-cancel:hover { background: #faf5ef; }
.sd-ok {
  background: linear-gradient(135deg, #8b2a2a 0%, #6b2020 100%);
  color: #fff; box-shadow: 0 4px 12px rgba(139, 42, 42, 0.28);
}
.sd-ok:hover:not(:disabled) { filter: brightness(1.08); }
.sd-ok:disabled { opacity: .6; cursor: wait; }
@keyframes sdFade { from { opacity: 0; } to { opacity: 1; } }

/* 页脚 */
.page-footer {
  margin-top: 28px; font-size: 12px; color: #b8956e;
  position: relative; z-index: 1;
}

/* ============ 响应式 ============ */
@media (max-width: 860px) {
  .login-card { flex-direction: column; width: 380px; height: auto; }
  .brand-side { width: 100%; padding: 32px 28px; }
  .brand-features { display: none; }
  .brand-version { display: none; }
  .form-side { padding: 32px 28px; }
  .brand-title { font-size: 26px; }
}
</style>
