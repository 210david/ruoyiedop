<template>
  <div class="login-page">
    <!-- 背景装饰 -->
    <div class="bg-decoration">
      <div class="deco-blob blob-1"></div>
      <div class="deco-blob blob-2"></div>
      <div class="deco-ring ring-1"></div>
      <div class="deco-ring ring-2"></div>
    </div>

    <!-- 主卡片容器 -->
    <div class="login-card">
      <!-- 左侧品牌面板 -->
      <div class="brand-section">
        <svg class="mountain-deco" viewBox="0 0 600 220" preserveAspectRatio="none" aria-hidden="true">
          <path d="M0 220 L0 150 L90 92 L165 150 L250 78 L335 156 L420 108 L505 168 L600 120 L600 220 Z" fill="rgba(240,196,122,0.07)"/>
          <path d="M0 220 L0 182 L110 138 L200 190 L300 132 L395 188 L490 146 L600 196 L600 220 Z" fill="rgba(240,196,122,0.10)"/>
        </svg>
        <div class="brand-inner">
          <!-- Logo -->
          <div class="logo-wrap">
            <span class="logo-seal">
              <img :src="logoSeal" alt="赢隆食品" />
            </span>
            <div class="logo-text">
              <span class="logo-main">赢隆食品</span>
              <span class="logo-sub">YINGLONG FOOD</span>
            </div>
          </div>

          <!-- 主标题 -->
          <h1 class="main-title">
            <span class="title-line-1">赢隆食品</span>
            <span class="title-line-2">数字化运营平台</span>
          </h1>
          <div class="title-rule"></div>

          <!-- 描述 -->
          <p class="desc-text">云南赢隆食品加工有限公司数字化运营平台，贯通采购、生产、仓储、营销全链路，让每一批产品来源可查、去向可追。</p>

          <!-- 特色列表 -->
          <ul class="feature-list">
            <li class="feature-item">
              <span class="feature-dot"></span>
              <span>采购 · 生产 · 仓储全链路协同</span>
            </li>
            <li class="feature-item">
              <span class="feature-dot"></span>
              <span>批次追溯与效期智能管控</span>
            </li>
            <li class="feature-item">
              <span class="feature-dot"></span>
              <span>大和乌猪品牌产品全程溯源</span>
            </li>
          </ul>
        </div>

        <!-- 版权 -->
        <div class="brand-copyright">© 2026 云南赢隆食品加工有限公司 · Yunnan Yinglong Food</div>
      </div>

      <!-- 右侧登录栏 -->
      <div class="login-section">
        <div class="login-content">
          <!-- 欢迎区 -->
          <div class="welcome-area">
            <div class="welcome-logo">
              <span class="welcome-seal">
                <img :src="logoSeal" alt="赢隆食品" />
              </span>
              <span class="welcome-brand">
                <span class="welcome-brand__name">赢隆食品</span>
                <span class="welcome-brand__sub">YINGLONG FOOD</span>
              </span>
            </div>
            <h2 class="welcome-title">欢迎回来</h2>
            <p class="welcome-subtitle">登录您的账户，开启高效运营之旅</p>
          </div>

          <!-- 登录表单 -->
          <el-form ref="loginRef" :model="loginForm" :rules="loginRules" class="login-form">
            <!-- 用户名 -->
            <el-form-item prop="username">
              <div class="custom-input-wrapper">
                <svg class="input-prefix-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.6">
                  <path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"></path>
                  <circle cx="12" cy="7" r="4"></circle>
                </svg>
                <el-input
                  v-model="loginForm.username"
                  type="text"
                  auto-complete="off"
                  placeholder="请输入用户名"
                  class="light-input"
                />
              </div>
            </el-form-item>

            <!-- 密码 -->
            <el-form-item prop="password">
              <div class="custom-input-wrapper">
                <svg class="input-prefix-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.6">
                  <rect x="3" y="11" width="18" height="11" rx="2" ry="2"></rect>
                  <path d="M7 11V7a5 5 0 0 1 10 0v4"></path>
                </svg>
                <el-input
                  v-model="loginForm.password"
                  type="password"
                  auto-complete="off"
                  placeholder="请输入密码"
                  class="light-input"
                  show-password
                  @keyup.enter="handleLogin"
                />
              </div>
            </el-form-item>

            <!-- 验证码 -->
            <el-form-item prop="code" v-if="captchaEnabled">
              <div class="captcha-wrapper">
                <div class="custom-input-wrapper captcha-input">
                  <svg class="input-prefix-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.6">
                    <rect x="3" y="3" width="18" height="18" rx="2" ry="2"></rect>
                    <line x1="9" y1="9" x2="15" y2="15"></line>
                    <line x1="15" y1="9" x2="9" y2="15"></line>
                  </svg>
                  <el-input
                    v-model="loginForm.code"
                    auto-complete="off"
                    placeholder="请输入验证码"
                    class="light-input"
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
              <el-checkbox v-model="loginForm.rememberMe" class="custom-checkbox">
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
                  登 录
                  <svg class="btn-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                    <polyline points="9 18 15 12 9 6"></polyline>
                  </svg>
                </span>
                <span v-else>登录中...</span>
              </el-button>
            </el-form-item>
          </el-form>

          <!-- 版本 -->
          <div class="version-text">赢隆食品数字化运营平台 v1.0</div>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { getCodeImg } from "@/api/login"
import Cookies from "js-cookie"
import { encrypt, decrypt } from "@/utils/jsencrypt"
import useUserStore from '@/store/modules/user'
import { getLicenseStatus } from "@/api/system/license"
import useTagsViewStore from '@/store/modules/tagsView'
import { ElMessage } from 'element-plus'
import logoSeal from '@/assets/logo/yl-logo-seal.jpg'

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
        // 仅当授权被阻断（已过期/签名校验失败）时处理；未授权试用模式由后端放行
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
          // 授权状态接口异常：走默认流程，业务接口由后端拦截器兑底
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
// 外层页面 —— 暖米白背景
.login-page {
  width: 100vw;
  height: 100vh;
  background: linear-gradient(135deg, #FBF6ED 0%, #F6EEE0 50%, #FBF6ED 100%);
  display: flex;
  align-items: center;
  justify-content: center;
  position: relative;
  overflow: hidden;
  font-family: "Microsoft YaHei", "PingFang SC", "Helvetica Neue", Arial, sans-serif;
}

// 背景装饰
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
    width: 420px;
    height: 420px;
    top: -160px;
    left: -120px;
    background: radial-gradient(circle, rgba(179,49,42,0.10), rgba(179,49,42,0));
  }
  &.blob-2 {
    width: 380px;
    height: 380px;
    bottom: -140px;
    right: -100px;
    background: radial-gradient(circle, rgba(201,150,60,0.12), rgba(201,150,60,0));
  }
}

.deco-ring {
  position: absolute;
  border-radius: 50%;
  border: 1px solid rgba(142,35,29,0.08);
  &.ring-1 {
    width: 460px;
    height: 460px;
    top: -180px;
    right: -120px;
  }
  &.ring-2 {
    width: 300px;
    height: 300px;
    bottom: -120px;
    left: 26%;
  }
}

// 主卡片
.login-card {
  width: 92%;
  max-width: 1180px;
  min-height: 620px;
  height: 86vh;
  max-height: 760px;
  background: #FFFDF9;
  border-radius: 18px;
  box-shadow: 0 24px 70px rgba(93, 45, 30, 0.16), 0 2px 8px rgba(93, 45, 30, 0.06);
  display: flex;
  overflow: hidden;
  position: relative;
  z-index: 1;
}

// 左侧品牌面板
.brand-section {
  flex: 1.05;
  position: relative;
  overflow: hidden;
  padding: 48px 54px 34px;
  display: flex;
  flex-direction: column;
  justify-content: space-between;
  background:
    radial-gradient(circle at 82% 18%, rgba(240,196,122,0.12), transparent 42%),
    linear-gradient(155deg, #8E231D 0%, #6B1A16 52%, #48110D 100%);
  color: #FFF7E8;
}

.mountain-deco {
  position: absolute;
  left: 0;
  right: 0;
  bottom: 0;
  width: 100%;
  height: 240px;
  pointer-events: none;
}

.brand-inner {
  position: relative;
  z-index: 1;
  max-width: 470px;
}

// Logo（印章）
.logo-wrap {
  display: flex;
  align-items: center;
  gap: 15px;
  margin-bottom: 34px;
}

.logo-seal {
  width: 62px;
  height: 62px;
  flex-shrink: 0;
  border-radius: 50%;
  overflow: hidden;
  background: #FFFDF9;
  box-shadow: 0 6px 18px rgba(0,0,0,0.28), 0 0 0 3px rgba(240,196,122,0.35);
  display: flex;
  align-items: center;
  justify-content: center;

  img {
    width: 100%;
    height: 100%;
    object-fit: cover;
  }
}

.logo-text {
  display: flex;
  flex-direction: column;
}

.logo-main {
  font-size: 27px;
  font-weight: 700;
  color: #FFF7E8;
  letter-spacing: 3px;
  line-height: 1.1;
}

.logo-sub {
  font-size: 10px;
  color: rgba(240,196,122,0.78);
  letter-spacing: 2px;
  margin-top: 6px;
}

// 主标题
.main-title {
  margin: 0;
  display: flex;
  flex-direction: column;
  gap: 2px;
}

.title-line-1 {
  font-size: 46px;
  font-weight: 800;
  color: #FFF7E8;
  letter-spacing: 8px;
  line-height: 1.2;
}

.title-line-2 {
  font-size: 46px;
  font-weight: 800;
  color: #F0C47A;
  letter-spacing: 8px;
  line-height: 1.2;
}

.title-rule {
  width: 56px;
  height: 4px;
  border-radius: 2px;
  background: linear-gradient(90deg, #F0C47A, rgba(240,196,122,0));
  margin: 18px 0 20px;
}

// 描述
.desc-text {
  font-size: 14px;
  color: rgba(255,247,232,0.78);
  line-height: 1.9;
  margin: 0 0 26px;
  max-width: 430px;
}

// 特色列表
.feature-list {
  list-style: none;
  padding: 0;
  margin: 0;
  display: flex;
  flex-direction: column;
  gap: 13px;
}

.feature-item {
  display: flex;
  align-items: center;
  gap: 12px;
  font-size: 14px;
  color: rgba(255,247,232,0.9);
  letter-spacing: 0.5px;
}

.feature-dot {
  width: 7px;
  height: 7px;
  border-radius: 50%;
  background: #F0C47A;
  box-shadow: 0 0 0 4px rgba(240,196,122,0.15);
  flex-shrink: 0;
}

// 版权
.brand-copyright {
  position: relative;
  z-index: 1;
  margin-top: 20px;
  font-size: 11.5px;
  letter-spacing: 0.5px;
  color: rgba(255,247,232,0.5);
}

// 右侧登录栏
.login-section {
  flex: 1;
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 50px 60px;
  background: #FFFDF9;
}

.login-content {
  width: 100%;
  max-width: 360px;
}

// 欢迎区
.welcome-area {
  margin-bottom: 30px;
}

.welcome-logo {
  display: flex;
  align-items: center;
  gap: 12px;
  margin-bottom: 24px;
}

.welcome-seal {
  width: 44px;
  height: 44px;
  border-radius: 50%;
  overflow: hidden;
  flex-shrink: 0;
  background: #FFFDF9;
  box-shadow: 0 3px 10px rgba(142,35,29,0.18), 0 0 0 2px rgba(201,150,60,0.35);
  display: flex;
  align-items: center;
  justify-content: center;

  img {
    width: 100%;
    height: 100%;
    object-fit: cover;
  }
}

.welcome-brand {
  display: flex;
  flex-direction: column;
  line-height: 1.2;
}

.welcome-brand__name {
  font-size: 19px;
  font-weight: 700;
  color: #4A2E28;
  letter-spacing: 2px;
}

.welcome-brand__sub {
  font-size: 9px;
  color: #A9772F;
  letter-spacing: 2px;
  margin-top: 3px;
}

.welcome-title {
  font-size: 30px;
  font-weight: 700;
  color: #4A2E28;
  margin: 0 0 8px;
  letter-spacing: 1px;
}

.welcome-subtitle {
  font-size: 14px;
  color: #9C8B84;
  margin: 0;
}

// 表单
.login-form {
  :deep(.el-form-item) {
    margin-bottom: 20px;

    &.btn-item {
      margin-top: 8px;
      margin-bottom: 0;
    }
  }
}

// 自定义输入框（浅色）
.custom-input-wrapper {
  display: flex;
  align-items: center;
  width: 100%;
  background: #FBF7F1;
  border: 1px solid #EADFD3;
  border-radius: 10px;
  padding: 0 14px;
  height: 50px;
  transition: all 0.25s;

  &:hover {
    border-color: #D8B98C;
  }

  &:focus-within {
    border-color: #8E231D;
    background: #FFFDF9;
    box-shadow: 0 0 0 3px rgba(142,35,29,0.08);
  }

  .input-prefix-icon {
    width: 19px;
    height: 19px;
    color: #B9A79C;
    flex-shrink: 0;
    margin-right: 11px;
    transition: color 0.25s;
  }

  &:focus-within .input-prefix-icon {
    color: #8E231D;
  }
}

:deep(.light-input) {
  flex: 1;
  min-width: 0;

  .el-input__wrapper {
    background-color: transparent !important;
    background: transparent !important;
    box-shadow: none !important;
    padding: 0 !important;
  }

  .el-input__inner {
    height: 48px;
    color: #4A2E28 !important;
    font-size: 14px;
    background: transparent !important;

    &::placeholder {
      color: #B5A49B !important;
    }
  }

  &.el-input--password {
    .el-input__wrapper {
      background-color: transparent !important;
      background: transparent !important;
    }

    .el-input__suffix {
      color: #B9A79C;
      margin-left: 8px;

      &:hover {
        color: #8E231D;
      }
    }
  }
}

// 选项
.form-options {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-top: 2px;
}

.custom-checkbox {
  :deep(.el-checkbox__input) {
    .el-checkbox__inner {
      background: #FFFDF9;
      border-color: #D8C9BC;
      width: 15px;
      height: 15px;
      border-radius: 4px;

      &::after {
        border-color: #FFF;
        border-width: 2px;
      }
    }

    &.is-checked .el-checkbox__inner {
      background: #8E231D;
      border-color: #8E231D;
    }
  }

  :deep(.el-checkbox__label) {
    padding-left: 6px;
  }
}

.checkbox-label {
  font-size: 13px;
  color: #7A6862;
}

.forgot-link {
  font-size: 13px;
  color: #8E231D;
  text-decoration: none;
  transition: color 0.2s;

  &:hover {
    color: #B3312A;
    text-decoration: underline;
  }
}

// 登录按钮
.submit-btn {
  width: 100%;
  height: 50px;
  background: linear-gradient(135deg, #B3312A 0%, #8E231D 100%);
  border: none;
  border-radius: 10px;
  font-size: 16px;
  font-weight: 600;
  letter-spacing: 4px;
  color: #FFF7E8;
  transition: all 0.3s;
  box-shadow: 0 6px 16px rgba(142,35,29,0.22);

  &:hover {
    background: linear-gradient(135deg, #C4402F 0%, #9C2820 100%);
    transform: translateY(-2px);
    box-shadow: 0 10px 22px rgba(142,35,29,0.32);
  }

  span {
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 8px;
  }

  .btn-icon {
    width: 17px;
    height: 17px;
  }
}

// 版本
.version-text {
  text-align: center;
  margin-top: 26px;
  font-size: 12px;
  color: #BCAEA5;
  letter-spacing: 0.5px;
}

// 验证码区域
.captcha-wrapper {
  display: flex;
  gap: 12px;
  align-items: center;

  .captcha-input {
    flex: 1;
  }

  .captcha-img {
    width: 124px;
    height: 50px;
    border-radius: 10px;
    overflow: hidden;
    cursor: pointer;
    flex-shrink: 0;
    background: #FBF7F1;
    border: 1px solid #EADFD3;
    transition: all 0.25s;

    &:hover {
      border-color: #8E231D;
    }

    img {
      width: 100%;
      height: 100%;
      object-fit: cover;
    }
  }
}

// 响应式
@media (max-width: 980px) {
  .login-card {
    flex-direction: column;
    width: 94%;
    height: auto;
    max-height: none;
    min-height: 0;
    overflow-y: auto;
  }

  .brand-section {
    padding: 30px 34px 26px;
    min-height: 250px;
  }

  .logo-wrap {
    margin-bottom: 24px;
  }

  .title-line-1,
  .title-line-2 {
    font-size: 36px;
  }

  .desc-text,
  .feature-list {
    display: none;
  }

  .title-rule {
    margin: 14px 0 0;
  }

  .login-section {
    padding: 34px 34px 40px;
  }
}

@media (max-width: 520px) {
  .brand-section {
    padding: 24px 24px 20px;
    min-height: 210px;
  }

  .login-section {
    padding: 28px 24px 34px;
  }

  .title-line-1,
  .title-line-2 {
    font-size: 30px;
    letter-spacing: 5px;
  }
}
</style>
