<template>
  <div class="login-page edop-safe-x">
    <span class="bg-grid" aria-hidden="true" />
    <span class="bg-glow" aria-hidden="true" />

    <div class="login-body">
      <header class="brand">
        <span class="brand-mark">E</span>
        <div class="brand-text">
          <p class="brand-name">EDOP</p>
          <p class="brand-sub">企业数字化运营平台</p>
        </div>
      </header>

      <section class="hero">
        <p class="hero-eyebrow">ENTERPRISE DIGITAL OPERATION PLATFORM</p>
        <h1 class="hero-title">欢迎回来</h1>
        <p class="hero-desc">登录以继续访问企业数字化工作台</p>
      </section>

      <section class="form-panel">
        <div class="panel-head">
          <span class="panel-title">账号登录</span>
          <span class="panel-line" />
        </div>

        <van-form @submit="handleLogin">
          <div class="field-group">
            <div class="field-shell" :class="{ 'is-error': errors.username }">
              <van-field
                v-model="form.username"
                name="username"
                placeholder="请输入用户名"
                left-icon="user-o"
                autocomplete="username"
                clearable
                :border="false"
                :show-error-message="false"
                class="field"
                @focus="scrollToField"
                @update:model-value="errors.username = ''"
              />
            </div>
            <p v-if="errors.username" class="field-error">{{ errors.username }}</p>
          </div>

          <div class="field-group">
            <div class="field-shell" :class="{ 'is-error': errors.password }">
              <van-field
                v-model="form.password"
                name="password"
                :type="showPassword ? 'text' : 'password'"
                placeholder="请输入密码"
                left-icon="lock"
                autocomplete="current-password"
                :border="false"
                :show-error-message="false"
                class="field"
                @focus="scrollToField"
                @update:model-value="errors.password = ''"
              >
                <template #right-icon>
                  <van-icon
                    class="pwd-eye"
                    :name="showPassword ? 'eye-o' : 'closed-eye'"
                    @click="showPassword = !showPassword"
                  />
                </template>
              </van-field>
            </div>
            <p v-if="errors.password" class="field-error">{{ errors.password }}</p>
          </div>

          <div v-if="captchaEnabled" class="captcha-row">
            <div class="field-group">
              <div class="field-shell" :class="{ 'is-error': errors.code }">
                <van-field
                  v-model="form.code"
                  name="code"
                  placeholder="请输入验证码"
                  left-icon="shield-o"
                  autocomplete="off"
                  :border="false"
                  :show-error-message="false"
                  class="field"
                  @focus="scrollToField"
                  @update:model-value="errors.code = ''"
                />
              </div>
              <p v-if="errors.code" class="field-error">{{ errors.code }}</p>
            </div>

            <button
              type="button"
              class="captcha-slot"
              :class="{ 'is-error': codeError }"
              :disabled="codeLoading"
              aria-label="刷新图形验证码"
              @click="getCode"
            >
              <van-loading v-if="codeLoading" size="16px" color="rgba(255, 255, 255, 0.5)" />
              <img v-else-if="codeUrl" :src="codeUrl" alt="图形验证码" @error="handleImgError" />
              <span v-else class="captcha-retry">
                <van-icon name="replay" size="14" />
                <span>重试</span>
              </span>
            </button>
          </div>

          <van-button
            class="submit-btn"
            type="primary"
            block
            native-type="submit"
            :loading="loading"
            loading-text="登录中..."
          >
            登 录
          </van-button>
        </van-form>

        <div class="server-config">
          <button type="button" class="server-toggle" @click="showServer = !showServer">
            <van-icon name="setting-o" size="14" />
            <span class="server-toggle-label">服务器设置</span>
            <span class="server-current">{{ serverCurrentLabel }}</span>
            <van-icon :name="showServer ? 'arrow-up' : 'arrow-down'" size="12" />
          </button>

          <div v-if="showServer" class="server-body">
            <div class="field-shell" :class="{ 'is-error': errors.server }">
              <van-field
                v-model="serverInput"
                name="server"
                input-align="left"
                placeholder="如 http://192.168.1.10:8081"
                left-icon="link-o"
                autocomplete="off"
                autocapitalize="off"
                :spellcheck="false"
                :border="false"
                :show-error-message="false"
                class="field field-server"
                @update:model-value="errors.server = ''"
              />
            </div>
            <p v-if="errors.server" class="field-error">{{ errors.server }}</p>
            <p v-else class="server-hint">{{ serverHint }}</p>
            <van-button
              v-if="serverDirty"
              size="small"
              class="server-save"
              :loading="serverTesting"
              loading-text="连接中..."
              @click="saveServer"
            >
              保存并连接
            </van-button>
          </div>
        </div>

        <div class="panel-foot">
          <van-icon name="info-o" size="14" />
          <span>如忘记密码，请联系系统管理员</span>
        </div>
      </section>

      <footer class="copyright">© 2026 EDOP · Enterprise Digital Operation Platform</footer>
    </div>
  </div>
</template>

<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, reactive, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { showToast } from 'vant'
import { getCodeImg } from '@/api/login'
import useUserStore from '@/store/modules/user'
import { getServerBase, setServerBase, isValidServerUrl, normalizeServerUrl, getDefaultApiBaseDesc } from '@/utils/server'
import { removeToken } from '@/utils/auth'
import type { LoginForm } from '@/api/login'

const route = useRoute()
const router = useRouter()
const userStore = useUserStore()

const form = reactive<LoginForm>({
  username: '',
  password: '',
  code: '',
  uuid: ''
})

const errors = reactive({
  username: '',
  password: '',
  code: '',
  server: ''
})

/** 服务器地址配置：一套客户端对应多个客户后端 */
const showServer = ref(!getServerBase())
const serverInput = ref(getServerBase())
const serverSaved = ref(getServerBase())
const serverTesting = ref(false)
const serverPreview = computed(() => normalizeServerUrl(serverInput.value))
const serverDirty = computed(() => (serverPreview.value || '') !== serverSaved.value)

/** 配置区提示：修改中显示将连接的地址；已配置显示当前连接；未配置显示实际生效的默认地址 */
const serverHint = computed(() => {
  if (serverDirty.value) return `将连接：${serverPreview.value || getDefaultApiBaseDesc()}`
  if (serverSaved.value) return `已连接：${serverSaved.value}`
  return `未配置，默认连接：${getDefaultApiBaseDesc()}`
})

/** 入口行右侧标签：已配置显示完整地址，未配置显示默认目标主机 */
const serverCurrentLabel = computed(() => {
  if (serverSaved.value) return serverSaved.value
  if (import.meta.env.DEV) {
    const target = import.meta.env.VITE_APP_PROXY_TARGET || 'http://127.0.0.1:8081'
    try {
      return `默认 · ${new URL(target).host}`
    } catch {
      return '默认'
    }
  }
  return '默认 · 随部署站点'
})

const loading = ref(false)
const showPassword = ref(false)
const codeUrl = ref('')
const codeLoading = ref(false)
const codeError = ref(false)
const captchaEnabled = ref(true)

/** 键盘弹起时浏览器可视高度变化，同步给页面，避免表单被遮挡 */
function syncAppHeight() {
  const height = window.visualViewport?.height || window.innerHeight
  document.documentElement.style.setProperty('--edop-app-height', `${height}px`)
}

/** 输入框聚焦后滚动到可视区域中部，避免被键盘遮挡 */
function scrollToField(event: Event) {
  const target = event.target as HTMLElement | null
  if (!target) return
  window.setTimeout(() => {
    target.scrollIntoView({ block: 'center', behavior: 'smooth' })
  }, 280)
}

function validate(): boolean {
  errors.username = form.username.trim() ? '' : '请输入用户名'
  errors.password = form.password ? '' : '请输入密码'
  errors.code = captchaEnabled.value && !form.code.trim() ? '请输入验证码' : ''
  return !errors.username && !errors.password && !errors.code
}

/** 保存并测试服务器地址；切换后清理旧登录态，并用轻量接口探测连通性 */
async function saveServer(): Promise<boolean> {
  if (serverTesting.value) return false
  const raw = serverInput.value.trim()
  if (!isValidServerUrl(raw)) {
    errors.server = '地址格式不正确，如 http://192.168.1.10:8081'
    return false
  }
  serverTesting.value = true
  const normalized = normalizeServerUrl(raw)
  const changed = normalized !== serverSaved.value
  serverSaved.value = setServerBase(normalized)
  serverInput.value = serverSaved.value
  errors.server = ''
  if (changed) {
    // 换服务器后旧 token 已无意义，避免 401 循环
    removeToken()
    userStore.reset()
  }
  try {
    // 用验证码接口做连通性探测（不依赖验证码开关，失败不重复弹全局提示）
    await getCodeImg({ suppressError: true, timeout: 8000 })
  } catch {
    serverTesting.value = false
    showToast({ type: 'fail', message: '无法连接该服务器，请检查地址' })
    return false
  }
  // 探测通过后按后端配置刷新验证码区
  await getCode()
  serverTesting.value = false
  if (changed) showToast({ type: 'success', message: '已连接新服务器' })
  return true
}

async function getCode() {
  if (codeLoading.value || !captchaEnabled.value) return
  codeLoading.value = true
  codeError.value = false
  try {
    const res = await getCodeImg()
    captchaEnabled.value = res.captchaEnabled === undefined ? true : res.captchaEnabled
    if (!captchaEnabled.value) {
      codeUrl.value = ''
      form.code = ''
      form.uuid = ''
      errors.code = ''
      return
    }
    if (res.img) {
      codeUrl.value = `data:image/gif;base64,${res.img}`
      form.uuid = res.uuid || ''
    } else {
      codeUrl.value = ''
      codeError.value = true
    }
  } catch {
    // 错误提示已由请求层统一处理，这里降级为可重试占位
    codeUrl.value = ''
    codeError.value = true
  } finally {
    codeLoading.value = false
  }
}

function handleImgError() {
  codeUrl.value = ''
  codeError.value = true
}

async function handleLogin() {
  if (loading.value) return
  // 输入了服务器地址但未点保存时，登录前先落库并测试连通
  if (serverDirty.value && !(await saveServer())) return
  if (!validate()) {
    showToast('请完善登录信息')
    return
  }
  loading.value = true

  try {
    await userStore.login(form)
  } catch {
    loading.value = false
    form.code = ''
    errors.code = ''
    await getCode()
    return
  }

  try {
    await userStore.fetchInfo()
    showToast({ type: 'success', message: '登录成功' })
    const redirect = typeof route.query.redirect === 'string' ? route.query.redirect : '/'
    await router.replace(redirect)
  } catch {
    userStore.reset()
    form.code = ''
    errors.code = ''
    await getCode()
  } finally {
    loading.value = false
  }
}

onMounted(() => {
  getCode()
  syncAppHeight()
  window.visualViewport?.addEventListener('resize', syncAppHeight)
})

onBeforeUnmount(() => {
  window.visualViewport?.removeEventListener('resize', syncAppHeight)
  document.documentElement.style.removeProperty('--edop-app-height')
})
</script>

<style scoped lang="scss">
.login-page {
  --login-bg: var(--edop-dark-bg);
  --login-bg-2: var(--edop-dark-bg-2);
  --login-text: var(--edop-text-on-dark);
  --login-text-2: var(--edop-text-on-dark-2);
  --login-text-3: var(--edop-text-on-dark-3);
  --login-border: var(--edop-dark-border);
  --login-field-bg: var(--edop-dark-surface);
  --login-error: #ff8a8a;

  position: relative;
  display: flex;
  flex-direction: column;
  min-height: var(--edop-app-height, 100vh);
  overflow-x: hidden;
  background:
    radial-gradient(120% 60% at 85% -12%, rgba(110, 159, 232, 0.18) 0%, transparent 55%),
    linear-gradient(168deg, var(--login-bg) 0%, var(--login-bg-2) 52%, var(--login-bg) 100%);
}

.bg-grid {
  position: absolute;
  inset: 0;
  background-image:
    linear-gradient(rgba(255, 255, 255, 0.028) 1px, transparent 1px),
    linear-gradient(90deg, rgba(255, 255, 255, 0.028) 1px, transparent 1px);
  background-size: 28px 28px;
  -webkit-mask-image: linear-gradient(180deg, rgba(0, 0, 0, 0.85), transparent 62%);
  mask-image: linear-gradient(180deg, rgba(0, 0, 0, 0.85), transparent 62%);
  pointer-events: none;
}

.bg-glow {
  position: absolute;
  top: -120px;
  right: -80px;
  width: 280px;
  height: 280px;
  background: radial-gradient(circle, rgba(110, 159, 232, 0.22) 0%, transparent 68%);
  pointer-events: none;
}

.login-body {
  position: relative;
  z-index: 1;
  display: flex;
  flex: 1;
  flex-direction: column;
  width: 100%;
  max-width: 480px;
  margin: 0 auto;
  padding: calc(var(--edop-safe-area-top) + 28px) var(--edop-space-20)
    calc(var(--edop-safe-area-bottom) + var(--edop-space-20));
}

.brand {
  display: flex;
  align-items: center;
  gap: var(--edop-space-12);
}

.brand-mark {
  display: flex;
  flex: none;
  align-items: center;
  justify-content: center;
  width: 36px;
  height: 36px;
  font-size: var(--edop-font-size-16);
  font-weight: 700;
  color: #c9dcf6;
  background: linear-gradient(150deg, rgba(110, 159, 232, 0.3) 0%, rgba(110, 159, 232, 0.08) 100%);
  border: 1px solid rgba(110, 159, 232, 0.38);
  border-radius: 10px;
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.16);
}

.brand-name {
  margin: 0;
  font-size: var(--edop-font-size-16);
  font-weight: 600;
  letter-spacing: 0.16em;
  color: var(--login-text);
}

.brand-sub {
  margin: var(--edop-space-4) 0 0;
  font-size: 11px;
  letter-spacing: 0.04em;
  color: var(--login-text-3);
}

.hero {
  margin-top: var(--edop-space-32);
}

.hero-eyebrow {
  margin: 0 0 var(--edop-space-8);
  font-size: 10px;
  letter-spacing: 0.18em;
  color: rgba(122, 187, 255, 0.72);
}

.hero-title {
  margin: 0;
  font-size: 28px;
  font-weight: 600;
  line-height: var(--edop-line-height-tight);
  color: var(--login-text);
}

.hero-desc {
  margin: var(--edop-space-8) 0 0;
  font-size: 13px;
  color: var(--login-text-2);
}

.form-panel {
  margin-top: var(--edop-space-24);
  padding: var(--edop-space-20);
  background: linear-gradient(180deg, rgba(255, 255, 255, 0.05) 0%, rgba(255, 255, 255, 0.022) 100%);
  border: 1px solid var(--login-border);
  border-radius: var(--edop-radius-16);
  box-shadow: 0 24px 60px rgba(0, 0, 0, 0.35);
}

.panel-head {
  display: flex;
  align-items: center;
  gap: var(--edop-space-12);
  margin-bottom: var(--edop-space-16);
}

.panel-title {
  flex: none;
  font-size: var(--edop-font-size-12);
  letter-spacing: 0.08em;
  color: var(--login-text-2);
}

.panel-line {
  flex: 1;
  height: 1px;
  background: rgba(255, 255, 255, 0.07);
}

.field-group {
  min-width: 0;
  margin-bottom: 14px;
}

.field-shell {
  display: flex;
  align-items: center;
  height: 44px;
  padding: 0 var(--edop-space-12);
  background: var(--login-field-bg);
  border: 1px solid var(--login-border);
  border-radius: var(--edop-radius-8);
  transition:
    border-color var(--edop-duration-150) var(--edop-ease-standard),
    background var(--edop-duration-150) var(--edop-ease-standard),
    box-shadow var(--edop-duration-150) var(--edop-ease-standard);
}

.field-shell:focus-within {
  background: rgba(110, 159, 232, 0.06);
  border-color: rgba(110, 159, 232, 0.6);
  box-shadow: 0 0 0 3px rgba(110, 159, 232, 0.12);
}

.field-shell.is-error {
  border-color: rgba(255, 138, 138, 0.55);
}

.field {
  flex: 1;
  min-width: 0;
  padding: 0;
  background: transparent;
}

.field :deep(.van-cell__left-icon) {
  margin-right: var(--edop-space-8);
  font-size: var(--edop-font-size-16);
  color: var(--login-text-3);
}

.field :deep(.van-field__value) {
  min-width: 0;
}

.field :deep(.van-field__control) {
  /* 16px 可避免 iOS 输入框聚焦时自动放大页面 */
  font-size: var(--edop-font-size-16);
  color: var(--login-text);
  caret-color: var(--edop-color-primary);
}

.field :deep(.van-field__control)::placeholder {
  color: rgba(255, 255, 255, 0.32);
}

.field :deep(.van-field__control:-webkit-autofill) {
  -webkit-text-fill-color: var(--login-text);
  transition: background-color 9999s ease-out;
}

.field :deep(.van-field__clear),
.field :deep(.van-field__right-icon) {
  margin-left: 6px;
  color: var(--login-text-3);
}

.pwd-eye {
  padding: var(--edop-space-4);
  font-size: var(--edop-font-size-16);
  color: var(--login-text-3);
}

.field-error {
  margin: 6px 2px 0;
  font-size: var(--edop-font-size-12);
  line-height: 1.4;
  color: var(--login-error);
  overflow-wrap: anywhere;
}

.captcha-row {
  display: grid;
  grid-template-columns: minmax(0, 1fr) 104px;
  column-gap: 10px;
  align-items: start;
  margin-bottom: var(--edop-space-20);
}

.captcha-row .field-group {
  margin-bottom: 0;
}

.captcha-slot {
  display: flex;
  align-items: center;
  justify-content: center;
  width: 104px;
  height: 44px;
  padding: 0;
  overflow: hidden;
  color: var(--login-text-3);
  background: var(--login-field-bg);
  border: 1px solid var(--login-border);
  border-radius: var(--edop-radius-8);
  cursor: pointer;
}

.captcha-slot:active {
  background: rgba(255, 255, 255, 0.08);
}

.captcha-slot.is-error {
  border-color: rgba(255, 255, 255, 0.14);
}

.captcha-slot img {
  width: 100%;
  height: 100%;
  object-fit: contain;
  background: #fff;
}

.captcha-retry {
  display: inline-flex;
  align-items: center;
  gap: 4px;
  font-size: var(--edop-font-size-12);
  color: rgba(255, 255, 255, 0.38);
}

.submit-btn {
  width: 100%;
  height: 48px;
  margin-top: var(--edop-space-4);
  font-size: 15px;
  font-weight: 600;
  letter-spacing: 0.12em;
  color: var(--edop-text-color-inverse);
  background: linear-gradient(180deg, var(--edop-color-primary-lift) 0%, var(--edop-color-primary) 100%);
  border: none;
  border-radius: 10px;
  box-shadow:
    0 12px 28px rgba(88, 127, 186, 0.3),
    inset 0 1px 0 rgba(255, 255, 255, 0.22);
}

.submit-btn:active {
  background: linear-gradient(180deg, var(--edop-color-primary) 0%, var(--edop-color-primary-dark-2) 100%);
}

.panel-foot {
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 6px;
  margin-top: var(--edop-space-16);
  padding-top: var(--edop-space-16);
  font-size: var(--edop-font-size-12);
  color: var(--login-text-3);
  border-top: 1px solid rgba(255, 255, 255, 0.07);
}

.server-config {
  margin-top: var(--edop-space-16);
  padding-top: var(--edop-space-12);
  border-top: 1px solid rgba(255, 255, 255, 0.07);
}

.server-toggle {
  display: flex;
  align-items: center;
  gap: 6px;
  width: 100%;
  padding: var(--edop-space-4) 2px;
  font-size: var(--edop-font-size-12);
  color: var(--login-text-3);
  background: transparent;
  border: none;
  cursor: pointer;
}

.server-toggle:active {
  color: var(--login-text-2);
}

.server-toggle-label {
  letter-spacing: 0.04em;
}

.server-current {
  flex: 1;
  min-width: 0;
  overflow: hidden;
  text-align: right;
  text-overflow: ellipsis;
  white-space: nowrap;
  color: rgba(122, 187, 255, 0.72);
}

.server-body {
  margin-top: var(--edop-space-12);
}

.field-server :deep(.van-field__control) {
  font-size: 13px;
}

.server-hint {
  margin: 6px 2px 0;
  font-size: var(--edop-font-size-12);
  line-height: 1.4;
  color: var(--login-text-3);
  overflow-wrap: anywhere;
}

.server-save {
  margin-top: 10px;
  color: #c9dcf6;
  background: rgba(110, 159, 232, 0.14);
  border: 1px solid rgba(110, 159, 232, 0.38);
  border-radius: var(--edop-radius-8);
}

.server-save:active {
  background: rgba(110, 159, 232, 0.24);
}

.copyright {
  margin-top: auto;
  padding-top: var(--edop-space-24);
  font-size: 11px;
  letter-spacing: 0.02em;
  text-align: center;
  color: rgba(255, 255, 255, 0.28);
}
</style>
