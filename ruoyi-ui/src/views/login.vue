<template>
  <div class="login-page">
    <!-- 背景装饰 -->
    <div class="bg-decoration">
      <div class="deco-blob blob-1"></div>
      <div class="deco-blob blob-2"></div>
      <div class="deco-line line-1"></div>
      <div class="deco-line line-2"></div>
    </div>

    <!-- 主卡片容器 -->
    <div class="login-card">
      <!-- 左侧品牌栏 -->
      <div class="brand-section">
        <div class="brand-glow"></div>
        <div class="brand-ring ring-a"></div>
        <div class="brand-ring ring-b"></div>

        <div class="brand-inner">
          <!-- 品牌标识 -->
          <div class="brand-logo">
            <img src="@/assets/logo/chuanfeng-logo.png" alt="曲靖传丰食品有限责任公司" />
          </div>

          <!-- 品牌文案 -->
          <div class="brand-copy">
            <div class="brand-eyebrow">
              <span class="eyebrow-bar"></span>
              CHUANFENG FOOD · DIGITAL PLATFORM
            </div>
            <h1 class="brand-title">
              <span class="title-line">传丰食品</span>
              <span class="title-line title-accent">数字化运营平台</span>
            </h1>
            <p class="brand-desc">
              以数字化驱动全链路协同，让食品企业的每一份品质，都可追溯、可感知、可信赖。
            </p>
          </div>

          <!-- 价值点 -->
          <ul class="value-list">
            <li class="value-item">
              <span class="value-check">✓</span>
              <span>全链路业务协同管理</span>
            </li>
            <li class="value-item">
              <span class="value-check">✓</span>
              <span>实时数据智能分析</span>
            </li>
            <li class="value-item">
              <span class="value-check">✓</span>
              <span>多维度运营决策支持</span>
            </li>
          </ul>
        </div>

        <!-- 版权 -->
        <div class="brand-footer">
          © 2026 曲靖传丰食品有限责任公司 版权所有
        </div>
      </div>

      <!-- 右侧登录栏 -->
      <div class="form-section">
        <div class="form-inner">
          <!-- 欢迎区 -->
          <div class="form-head">
            <h2 class="welcome-title">欢迎回来</h2>
            <p class="welcome-subtitle">登录您的账号，开启高效运营</p>
          </div>

          <!-- 登录表单 -->
          <el-form ref="loginRef" :model="loginForm" :rules="loginRules" class="login-form">
            <!-- 用户名 -->
            <el-form-item prop="username">
              <div class="input-shell">
                <svg class="input-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round">
                  <path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"></path>
                  <circle cx="12" cy="7" r="4"></circle>
                </svg>
                <el-input
                  v-model="loginForm.username"
                  type="text"
                  auto-complete="off"
                  placeholder="请输入用户名"
                  class="clean-input"
                />
              </div>
            </el-form-item>

            <!-- 密码 -->
            <el-form-item prop="password">
              <div class="input-shell">
                <svg class="input-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round">
                  <rect x="3" y="11" width="18" height="11" rx="2" ry="2"></rect>
                  <path d="M7 11V7a5 5 0 0 1 10 0v4"></path>
                </svg>
                <el-input
                  v-model="loginForm.password"
                  type="password"
                  auto-complete="off"
                  placeholder="请输入密码"
                  class="clean-input"
                  show-password
                  @keyup.enter="handleLogin"
                />
              </div>
            </el-form-item>

            <!-- 验证码 -->
            <el-form-item prop="code" v-if="captchaEnabled">
              <div class="captcha-row">
                <div class="input-shell captcha-shell">
                  <svg class="input-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round">
                    <rect x="3" y="3" width="18" height="18" rx="2" ry="2"></rect>
                    <line x1="9" y1="9" x2="15" y2="15"></line>
                    <line x1="15" y1="9" x2="9" y2="15"></line>
                  </svg>
                  <el-input
                    v-model="loginForm.code"
                    auto-complete="off"
                    placeholder="请输入验证码"
                    class="clean-input"
                    @keyup.enter="handleLogin"
                  />
                </div>
                <div class="captcha-img" @click="getCode" title="点击刷新验证码">
                  <img :src="codeUrl" alt="验证码" />
                </div>
              </div>
            </el-form-item>

            <!-- 选项 -->
            <div class="form-options">
              <el-checkbox v-model="loginForm.rememberMe" class="brand-checkbox">
                <span class="checkbox-label">记住密码</span>
              </el-checkbox>
              <a href="javascript:void(0)" class="forgot-link" @click="handleForgot">忘记密码?</a>
            </div>

            <!-- 登录按钮 -->
            <el-form-item class="btn-item">
              <el-button
                :loading="loading"
                type="primary"
                class="submit-btn"
                @click.prevent="handleLogin"
              >
                <span v-if="!loading">
                  登录
                  <svg class="btn-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <polyline points="9 18 15 12 9 6"></polyline>
                  </svg>
                </span>
                <span v-else>登录中...</span>
              </el-button>
            </el-form-item>
          </el-form>

          <!-- 版本 -->
          <div class="form-footer">传丰食品数字化运营平台 v1.0</div>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { getCodeImg } from "@/api/login"
import { getLicenseStatus } from "@/api/system/license"
import Cookies from "js-cookie"
import { encrypt, decrypt } from "@/utils/jsencrypt"
import useUserStore from '@/store/modules/user'
import useTagsViewStore from '@/store/modules/tagsView'
import { ElMessage } from 'element-plus'

const userStore = useUserStore()
const route = useRoute()
const router = useRouter()
const { proxy } = getCurrentInstance()

const loginForm = ref({
  username: "admin",
  password: "admin123",
  rememberMe: false,
  code: "",
  uuid: ""
})

const loginRules = {
  username: [{ required: true, trigger: "blur", message: "请输入用户名" }],
  password: [{ required: true, trigger: "blur", message: "请输入密码" }]
}

const loading = ref(false)
const redirect = ref(undefined)

// 验证码相关
const codeUrl = ref("")
const captchaEnabled = ref(true)

// 获取验证码
function getCode() {
  getCodeImg().then(res => {
    captchaEnabled.value = res.captchaEnabled === undefined ? true : res.captchaEnabled
    if (captchaEnabled.value) {
      codeUrl.value = "data:image/gif;base64," + res.img
      loginForm.value.uuid = res.uuid
    }
  })
}

// 页面加载时检查记住的用户名密码并获取验证码
onMounted(() => {
  getCookie()
  getCode()
})

// 获取Cookie中的记住密码信息
function getCookie() {
  const username = Cookies.get("username")
  const password = Cookies.get("password")
  const rememberMe = Cookies.get("rememberMe")
  
  if (username && rememberMe) {
    loginForm.value.username = username
    loginForm.value.rememberMe = Boolean(rememberMe)
    
    // 如果存在密码，解密后填充
    if (password) {
      try {
        const decrypted = decrypt(password)
        loginForm.value.password = decrypted || ''
      } catch (e) {
        console.error('密码解密失败', e)
        // 解密失败时清除记住密码的cookie并置空
        Cookies.remove("username")
        Cookies.remove("password")
        Cookies.remove("rememberMe")
        loginForm.value.password = ''
      }
    }
  } else {
    // 如果没有记住密码，检查 localStorage 中的用户名
    const rememberedUsername = localStorage.getItem('rememberedUsername')
    if (rememberedUsername) {
      loginForm.value.username = rememberedUsername
      loginForm.value.rememberMe = true
    }
  }
}

watch(route, (newRoute) => {
    redirect.value = newRoute.query && newRoute.query.redirect
}, { immediate: true })

function handleLogin() {
  proxy.$refs.loginRef.validate(valid => {
    if (valid) {
      loading.value = true
      
      // 记住密码逻辑
      if (loginForm.value.rememberMe) {
        localStorage.setItem('rememberedUsername', loginForm.value.username)
        try {
          Cookies.set("username", loginForm.value.username, { expires: 30 })
          Cookies.set("password", encrypt(loginForm.value.password), { expires: 30 })
          Cookies.set("rememberMe", loginForm.value.rememberMe, { expires: 30 })
        } catch (e) {
          // cookie加密失败不阻断登录
          console.error('记住密码加密失败', e)
        }
      } else {
        localStorage.removeItem('rememberedUsername')
        Cookies.remove("username")
        Cookies.remove("password")
        Cookies.remove("rememberMe")
      }
      
      userStore.login(loginForm.value).then(async () => {
        const query = route.query
        const otherQueryParams = Object.keys(query).reduce((acc, cur) => {
          if (cur !== "redirect") {
            acc[cur] = query[cur]
          }
          return acc
        }, {})
        // 获取 redirect 路径，如果无 redirect 则尝试从 sessionStorage 恢复最后访问的路由
        let redirectPath = redirect.value || "/"
        if (!redirect.value || redirect.value === '/') {
          const lastRoute = useTagsViewStore().getLastRoute()
          if (lastRoute && lastRoute.fullPath) {
            redirectPath = lastRoute.fullPath
          }
        }
        // 解析 redirectPath 中的 query 参数（处理 fullPath 带参数的情况）
        let finalQuery = { ...otherQueryParams }
        if (redirectPath && redirectPath.includes('?')) {
          const [pathOnly, queryString] = redirectPath.split('?')
          redirectPath = pathOnly
          // 解析 query string 并合并到 finalQuery
          const params = new URLSearchParams(queryString)
          for (const [key, value] of params.entries()) {
            if (!finalQuery[key]) {
              finalQuery[key] = value
            }
          }
        }
        // 授权检查（泛微模式）：登录提交后校验授权状态
        // 管理员（超级管理员或持有 system:license:import 权限）→ 进入独立授权页；
        // 普通用户 → 退出登录并提示需管理员授权，不进入系统
        try {
          await userStore.getInfo()
          const isAdmin = userStore.roles.includes('admin') || userStore.permissions.includes('system:license:import')
          const licRes = await getLicenseStatus()
          if (licRes.data && licRes.data.blocked) {
            if (isAdmin) {
              router.push('/licenseActivate')
            } else {
              await userStore.logOut()
              loading.value = false
              ElMessage.error('系统授权已到期，请使用管理员账号登录后进行授权')
            }
            return
          }
        } catch (e) {
          // 授权状态接口异常：走默认流程，业务接口由后端拦截器兜底
        }
        router.push({ path: redirectPath, query: finalQuery })
      }).catch(() => {
        loading.value = false
        getCode()
      })
    } else {
      ElMessage.warning('请填写用户名和密码')
    }
  })
}

function handleForgot() {
  ElMessage.info('请联系管理员重置密码')
}
</script>

<style lang="scss" scoped>
// 品牌主色
$brand: #E02028;
$brand-dark: #C41820;
$brand-light: #FCEDEF;
$ink: #1F2A37;
$ink-soft: #5B6573;
$muted: #98A2B0;
$line: #E8EBEF;

.login-page {
  width: 100vw;
  height: 100vh;
  min-height: 620px;
  background: linear-gradient(135deg, #F7F8FA 0%, #FDF9F8 100%);
  display: flex;
  align-items: center;
  justify-content: center;
  position: relative;
  overflow: hidden;
  font-family: "PingFang SC", "Microsoft YaHei", "Helvetica Neue", Arial, sans-serif;
}

// ---------- 背景装饰 ----------
.bg-decoration {
  position: absolute;
  inset: 0;
  pointer-events: none;
  z-index: 0;
}

.deco-blob {
  position: absolute;
  border-radius: 50%;
  filter: blur(2px);

  &.blob-1 {
    width: 520px;
    height: 520px;
    top: -220px;
    left: -180px;
    background: radial-gradient(circle, rgba(224, 32, 40, 0.07) 0%, rgba(224, 32, 40, 0) 70%);
  }

  &.blob-2 {
    width: 600px;
    height: 600px;
    right: -240px;
    bottom: -260px;
    background: radial-gradient(circle, rgba(224, 32, 40, 0.06) 0%, rgba(224, 32, 40, 0) 70%);
  }
}

.deco-line {
  position: absolute;
  background: rgba(224, 32, 40, 0.05);

  &.line-1 {
    width: 1px;
    height: 160px;
    top: 12%;
    left: 8%;
  }

  &.line-2 {
    width: 160px;
    height: 1px;
    bottom: 14%;
    right: 6%;
  }
}

// ---------- 主卡片 ----------
.login-card {
  width: 92%;
  max-width: 1160px;
  min-height: 660px;
  background: #fff;
  border-radius: 20px;
  box-shadow: 0 30px 80px rgba(31, 42, 55, 0.10), 0 6px 20px rgba(31, 42, 55, 0.04);
  display: flex;
  overflow: hidden;
  position: relative;
  z-index: 1;
}

// ---------- 左侧品牌栏 ----------
.brand-section {
  position: relative;
  flex: 1 1 52%;
  display: flex;
  flex-direction: column;
  justify-content: space-between;
  padding: 62px 60px 40px;
  overflow: hidden;
  background: linear-gradient(158deg, #FFF8F7 0%, #FFFFFF 52%, #FFF3F1 100%);
}

.brand-glow {
  position: absolute;
  width: 520px;
  height: 520px;
  right: -260px;
  top: -160px;
  border-radius: 50%;
  background: radial-gradient(circle, rgba(224, 32, 40, 0.08) 0%, rgba(224, 32, 40, 0) 68%);
  pointer-events: none;
}

.brand-ring {
  position: absolute;
  border-radius: 50%;
  border: 1px solid rgba(224, 32, 40, 0.08);
  pointer-events: none;

  &.ring-a {
    width: 340px;
    height: 340px;
    right: -130px;
    top: -110px;
  }

  &.ring-b {
    width: 220px;
    height: 220px;
    right: -70px;
    top: -50px;
    border-color: rgba(224, 32, 40, 0.06);
  }
}

.brand-inner {
  position: relative;
  z-index: 1;
  max-width: 470px;
}

.brand-logo {
  margin-bottom: 46px;

  img {
    display: block;
    width: 214px;
    height: auto;
  }
}

.brand-copy {
  margin-bottom: 40px;
}

.brand-eyebrow {
  display: flex;
  align-items: center;
  gap: 10px;
  font-size: 11px;
  font-weight: 600;
  letter-spacing: 1.6px;
  color: $brand;
  margin-bottom: 20px;
}

.eyebrow-bar {
  display: block;
  width: 22px;
  height: 2px;
  background: $brand;
  border-radius: 2px;
}

.brand-title {
  margin: 0 0 20px 0;
  display: flex;
  flex-direction: column;
  gap: 6px;

  .title-line {
    font-size: 40px;
    font-weight: 700;
    color: $ink;
    letter-spacing: 3px;
    line-height: 1.25;
  }

  .title-accent {
    font-size: 30px;
    color: $brand;
    letter-spacing: 2px;
  }
}

.brand-desc {
  font-size: 14px;
  color: $ink-soft;
  line-height: 1.9;
  margin: 0;
  max-width: 400px;
}

.value-list {
  list-style: none;
  padding: 0;
  margin: 0;
  display: flex;
  flex-direction: column;
  gap: 16px;
}

.value-item {
  display: flex;
  align-items: center;
  gap: 12px;
  font-size: 14px;
  color: $ink-soft;
}

.value-check {
  width: 22px;
  height: 22px;
  flex-shrink: 0;
  border-radius: 50%;
  background: $brand-light;
  color: $brand;
  display: flex;
  align-items: center;
  justify-content: center;
  font-size: 12px;
  font-weight: 700;
}

.brand-footer {
  position: relative;
  z-index: 1;
  font-size: 12px;
  color: $muted;
  margin-top: 40px;
}

// ---------- 右侧表单栏 ----------
.form-section {
  flex: 1 1 48%;
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 60px 64px;
  background: #fff;
  border-left: 1px solid #F1F2F4;
}

.form-inner {
  width: 100%;
  max-width: 360px;
}

.form-head {
  margin-bottom: 36px;
}

.welcome-title {
  font-size: 30px;
  font-weight: 700;
  color: $ink;
  margin: 0 0 10px 0;
  letter-spacing: 1px;
}

.welcome-subtitle {
  font-size: 14px;
  color: $muted;
  margin: 0;
}

// ---------- 表单 ----------
.login-form {
  :deep(.el-form-item) {
    margin-bottom: 20px;

    &.btn-item {
      margin-top: 28px;
      margin-bottom: 0;
    }
  }
}

.input-shell {
  display: flex;
  align-items: center;
  width: 100%;
  height: 52px;
  padding: 0 16px;
  background: #FBFCFD;
  border: 1px solid $line;
  border-radius: 10px;
  transition: border-color 0.2s, box-shadow 0.2s, background 0.2s;

  &:hover {
    border-color: #D8DDE4;
  }

  &:focus-within {
    background: #fff;
    border-color: $brand;
    box-shadow: 0 0 0 3px rgba(224, 32, 40, 0.10);
  }
}

.input-icon {
  width: 18px;
  height: 18px;
  color: $muted;
  flex-shrink: 0;
  margin-right: 12px;
  transition: color 0.2s;
}

.input-shell:focus-within .input-icon {
  color: $brand;
}

:deep(.clean-input) {
  flex: 1;
  min-width: 0;

  .el-input__wrapper {
    background-color: transparent !important;
    background: transparent !important;
    box-shadow: none !important;
    padding: 0 !important;
  }

  .el-input__inner {
    height: 50px;
    color: $ink !important;
    font-size: 14px;
    background: transparent !important;

    &::placeholder {
      color: #B4BCC7 !important;
    }
  }

  &.el-input--password {
    .el-input__wrapper {
      background-color: transparent !important;
      background: transparent !important;
    }

    .el-input__suffix {
      color: $muted;
      margin-left: 8px;

      &:hover {
        color: $brand;
      }
    }
  }
}

// 验证码
.captcha-row {
  display: flex;
  gap: 12px;
  align-items: center;

  .captcha-shell {
    flex: 1;
    min-width: 0;
  }

  .captcha-img {
    width: 122px;
    height: 52px;
    border-radius: 10px;
    overflow: hidden;
    cursor: pointer;
    flex-shrink: 0;
    background: #F7F8FA;
    border: 1px solid $line;
    transition: border-color 0.2s;

    &:hover {
      border-color: $brand;
    }

    img {
      width: 100%;
      height: 100%;
      object-fit: cover;
      display: block;
    }
  }
}

// 选项
.form-options {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-top: 4px;
}

.brand-checkbox {
  :deep(.el-checkbox__input) {
    .el-checkbox__inner {
      background: #fff;
      border-color: #CFD5DD;
      width: 15px;
      height: 15px;
      border-radius: 4px;

      &::after {
        border-color: #fff;
        border-width: 2px;
      }
    }

    &.is-checked .el-checkbox__inner {
      background: $brand;
      border-color: $brand;
    }
  }

  :deep(.el-checkbox__label) {
    padding-left: 6px;
  }
}

.checkbox-label {
  font-size: 13px;
  color: $ink-soft;
}

.forgot-link {
  font-size: 13px;
  color: $ink-soft;
  text-decoration: none;
  transition: color 0.2s;

  &:hover {
    color: $brand;
  }
}

// 登录按钮
.submit-btn {
  width: 100%;
  height: 52px;
  background: linear-gradient(135deg, $brand 0%, $brand-dark 100%);
  border: none;
  border-radius: 10px;
  font-size: 15px;
  font-weight: 600;
  letter-spacing: 2px;
  color: #fff;
  transition: transform 0.2s, box-shadow 0.2s;

  &:hover {
    transform: translateY(-2px);
    box-shadow: 0 10px 24px rgba(224, 32, 40, 0.28);
  }

  span {
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 8px;
  }

  .btn-icon {
    width: 16px;
    height: 16px;
  }
}

.form-footer {
  text-align: center;
  margin-top: 32px;
  font-size: 12px;
  color: #B4BCC7;
}

// ---------- 响应式 ----------
@media (max-width: 960px) {
  .login-card {
    flex-direction: column;
    width: 94%;
    min-height: auto;
    max-height: 94vh;
    overflow-y: auto;
  }

  .brand-section {
    padding: 40px 40px 28px;
  }

  .brand-logo {
    margin-bottom: 28px;

    img {
      width: 170px;
    }
  }

  .brand-title {
    .title-line {
      font-size: 32px;
    }

    .title-accent {
      font-size: 24px;
    }
  }

  .brand-footer {
    margin-top: 28px;
  }

  .form-section {
    padding: 40px;
    border-left: none;
    border-top: 1px solid #F1F2F4;
  }
}

@media (max-width: 520px) {
  .login-card {
    width: 100%;
    border-radius: 0;
    min-height: 100vh;
    max-height: none;
  }

  .brand-section,
  .form-section {
    padding: 36px 24px;
  }
}
</style>
