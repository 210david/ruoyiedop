<template>
  <div class="login-page">
    <!-- 品牌图形定义（左右两处复用，currentColor 跟随所在区域配色） -->
    <svg class="svg-sprite" aria-hidden="true" xmlns="http://www.w3.org/2000/svg">
      <symbol id="yddf-brand-mark" viewBox="0 0 24 24">
        <circle cx="12" cy="12" r="10" fill="none" stroke="currentColor" stroke-width="2.2" stroke-dasharray="52 11" stroke-linecap="round" transform="rotate(-120 12 12)"/>
        <g fill="currentColor">
          <path d="M12 8.2 C10.6 8 9 6.9 8.4 4.9 C10.4 5.1 11.8 6.4 12 8.2 Z"/>
          <path d="M12 8.2 C13.4 8 15 6.9 15.6 4.9 C13.6 5.1 12.2 6.4 12 8.2 Z"/>
          <path d="M12 11.8 C10.6 11.6 9 10.5 8.4 8.5 C10.4 8.7 11.8 10 12 11.8 Z"/>
          <path d="M12 11.8 C13.4 11.6 15 10.5 15.6 8.5 C13.6 8.7 12.2 10 12 11.8 Z"/>
          <path d="M12 15.4 C10.6 15.2 9 14.1 8.4 12.1 C10.4 12.3 11.8 13.6 12 15.4 Z"/>
          <path d="M12 15.4 C13.4 15.2 15 14.1 15.6 12.1 C13.6 12.3 12.2 13.6 12 15.4 Z"/>
          <path d="M12 19 C11.2 18.4 10.7 17.5 10.6 16.5 C11.6 16.7 12.1 17.4 12 19 Z"/>
          <path d="M12 19 C12.8 18.4 13.3 17.5 13.4 16.5 C12.4 16.7 11.9 17.4 12 19 Z"/>
        </g>
        <g fill="#E8B84B">
          <path d="M12 5.4 C11.5 4.4 11.5 3.2 12 2.2 C12.5 3.2 12.5 4.4 12 5.4 Z"/>
          <circle cx="10.4" cy="3.2" r="0.7"/>
          <circle cx="13.6" cy="3.2" r="0.7"/>
        </g>
      </symbol>
    </svg>

    <!-- 主卡片容器 -->
    <div class="login-card">
      <!-- 左侧品牌展示栏 -->
      <div class="info-section">
        <!-- 底部层叠山形纹理 -->
        <div class="mountain mountain-1"></div>
        <div class="mountain mountain-2"></div>
        <div class="mountain mountain-3"></div>

        <div class="info-content">
          <!-- Logo -->
          <div class="logo-wrap">
            <svg class="logo-icon"><use href="#yddf-brand-mark" /></svg>
            <div class="logo-text">
              <span class="logo-main">云淀淀粉</span>
              <span class="logo-sub">YUNNAN YUNDIAN STARCH CO., LTD.</span>
            </div>
          </div>

          <!-- 主标题 -->
          <h1 class="main-title">
            <span class="title-white">一粒好淀粉</span>
            <span class="title-gold">数智云淀达</span>
          </h1>
          <div class="title-accent"></div>

          <!-- 描述 -->
          <p class="desc-text">云南云淀淀粉有限公司数字化运营平台，让种植、生产、仓储与销售的每一步清晰可见，让经营决策有据可依。</p>

          <!-- 功能列表 -->
          <ul class="feature-list">
            <li class="feature-item">
              <span class="feature-dot"></span>
              <span>采购·仓储·营销全链路协同</span>
            </li>
            <li class="feature-item">
              <span class="feature-dot"></span>
              <span>批次追溯与质量智能管控</span>
            </li>
            <li class="feature-item">
              <span class="feature-dot"></span>
              <span>安全生产与设备资产数字化</span>
            </li>
          </ul>
        </div>

        <!-- 版权 -->
        <div class="copyright">© 2026 云南云淀淀粉有限公司 · 匠心智造</div>
      </div>

      <!-- 右侧登录栏 -->
      <div class="login-section">
        <div class="login-content">
          <!-- 小 Logo -->
          <div class="brand-mini">
            <svg class="logo-icon"><use href="#yddf-brand-mark" /></svg>
            <div class="brand-mini-text">
              <span class="brand-mini-name">云淀淀粉</span>
              <span class="brand-mini-en">YUNNAN YUNDIAN STARCH</span>
            </div>
          </div>

          <!-- 欢迎区 -->
          <div class="welcome-area">
            <h2 class="welcome-title">欢迎回来</h2>
            <p class="welcome-subtitle">登录您的账户，开启高效运营之旅</p>
          </div>

          <!-- 登录表单 -->
          <el-form ref="loginRef" :model="loginForm" :rules="loginRules" class="login-form">
            <!-- 用户名 -->
            <el-form-item prop="username">
              <div class="custom-input-wrapper">
                <svg class="input-prefix-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5">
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
                <svg class="input-prefix-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5">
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
                  <svg class="input-prefix-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5">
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
                <div class="captcha-img" @click="getCode">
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
          <div class="version-text">云淀淀粉数字化运营平台 v1.0</div>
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
.svg-sprite {
  position: absolute;
  width: 0;
  height: 0;
  overflow: hidden;
}

// 外层页面：米色底纹
.login-page {
  width: 100vw;
  height: 100vh;
  display: flex;
  align-items: center;
  justify-content: center;
  position: relative;
  overflow: hidden;
  background-color: #F6F1E8;
  background-image:
    radial-gradient(ellipse at 12% 8%, rgba(255, 255, 255, 0.9) 0%, rgba(255, 255, 255, 0) 55%),
    linear-gradient(rgba(150, 120, 80, 0.045) 1px, transparent 1px),
    linear-gradient(90deg, rgba(150, 120, 80, 0.045) 1px, transparent 1px);
  background-size: 100% 100%, 64px 64px, 64px 64px;
}

// 主卡片
.login-card {
  width: min(1180px, 92vw);
  height: min(720px, 88vh);
  min-height: 560px;
  background: #fff;
  border-radius: 18px;
  box-shadow: 0 28px 80px rgba(74, 55, 27, 0.13);
  display: flex;
  overflow: hidden;
  position: relative;
  z-index: 1;
}

// 左侧品牌栏
.info-section {
  width: 48%;
  flex-shrink: 0;
  display: flex;
  flex-direction: column;
  justify-content: space-between;
  padding: 52px 48px 34px;
  position: relative;
  overflow: hidden;
  color: #fff;
  background: linear-gradient(150deg, #142C4E 0%, #1D3F6B 48%, #0F2340 100%);

  &::before {
    content: '';
    position: absolute;
    inset: 0;
    background: radial-gradient(ellipse at 8% 5%, rgba(255, 255, 255, 0.1) 0%, rgba(255, 255, 255, 0) 55%);
    pointer-events: none;
  }
}

// 底部山形纹理
.mountain {
  position: absolute;
  bottom: 0;
  left: 0;
  width: 100%;
  pointer-events: none;
}

.mountain-1 {
  height: 180px;
  background: rgba(255, 255, 255, 0.028);
  clip-path: polygon(0 68%, 12% 42%, 25% 64%, 40% 26%, 55% 60%, 70% 34%, 85% 62%, 100% 39%, 100% 100%, 0 100%);
}

.mountain-2 {
  height: 128px;
  background: rgba(255, 255, 255, 0.042);
  clip-path: polygon(0 72%, 14% 48%, 30% 76%, 46% 34%, 62% 70%, 78% 44%, 100% 72%, 100% 100%, 0 100%);
}

.mountain-3 {
  height: 76px;
  background: rgba(255, 255, 255, 0.05);
  clip-path: polygon(0 74%, 18% 45%, 36% 78%, 55% 40%, 72% 76%, 88% 48%, 100% 72%, 100% 100%, 0 100%);
}

.info-content,
.copyright {
  position: relative;
  z-index: 1;
}

.info-content {
  max-width: 440px;
}

// Logo
.logo-wrap {
  display: flex;
  align-items: center;
  gap: 12px;
  margin-bottom: 60px;
}

.logo-icon {
  width: 48px;
  height: 48px;
  flex-shrink: 0;
  color: inherit;
}

.logo-text {
  display: flex;
  flex-direction: column;
}

.logo-main {
  font-size: 26px;
  font-weight: 700;
  color: #fff;
  letter-spacing: 3px;
  line-height: 1.15;
}

.logo-sub {
  font-size: 9px;
  color: rgba(255, 255, 255, 0.52);
  letter-spacing: 0.8px;
  margin-top: 5px;
  white-space: nowrap;
}

// 主标题
.main-title {
  margin: 0;
  display: flex;
  flex-direction: column;
  gap: 6px;
}

.title-white {
  font-size: 44px;
  font-weight: 700;
  color: #fff;
  letter-spacing: 4px;
  line-height: 1.25;
}

.title-gold {
  font-size: 40px;
  font-weight: 700;
  color: #E8B84B;
  letter-spacing: 4px;
  line-height: 1.25;
}

.title-accent {
  width: 52px;
  height: 3px;
  border-radius: 2px;
  background: #E8B84B;
  margin-top: 20px;
}

// 描述
.desc-text {
  font-size: 14px;
  color: rgba(255, 255, 255, 0.65);
  line-height: 1.9;
  margin: 26px 0 0;
}

// 功能列表
.feature-list {
  list-style: none;
  padding: 0;
  margin: 32px 0 0;
  display: flex;
  flex-direction: column;
  gap: 15px;
}

.feature-item {
  display: flex;
  align-items: center;
  gap: 12px;
  font-size: 14px;
  color: rgba(255, 255, 255, 0.85);
}

.feature-dot {
  width: 6px;
  height: 6px;
  border-radius: 50%;
  background: #E8B84B;
  box-shadow: 0 0 0 4px rgba(232, 184, 75, 0.15);
  flex-shrink: 0;
}

// 版权
.copyright {
  font-size: 12px;
  color: rgba(255, 255, 255, 0.45);
}

// 右侧登录栏
.login-section {
  flex: 1;
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 40px 64px;
  background: #fff;
}

.login-content {
  width: 100%;
  max-width: 380px;
}

// 右侧小 Logo
.brand-mini {
  display: flex;
  align-items: center;
  gap: 9px;
  margin-bottom: 38px;

  .logo-icon {
    width: 36px;
    height: 36px;
    color: #17335B;
  }
}

.brand-mini-text {
  display: flex;
  flex-direction: column;
}

.brand-mini-name {
  font-size: 15px;
  font-weight: 700;
  color: #17335B;
  letter-spacing: 1px;
  line-height: 1.2;
}

.brand-mini-en {
  font-size: 8px;
  color: #A0A7B2;
  letter-spacing: 0.5px;
  margin-top: 3px;
  white-space: nowrap;
}

// 欢迎区
.welcome-area {
  margin-bottom: 30px;
}

.welcome-title {
  font-size: 30px;
  font-weight: 700;
  color: #1B2A3D;
  margin: 0 0 8px;
}

.welcome-subtitle {
  font-size: 14px;
  color: #98A2AF;
  margin: 0;
}

// 表单
.login-form {
  :deep(.el-form-item) {
    margin-bottom: 18px;

    &.btn-item {
      margin-top: 26px;
      margin-bottom: 0;
    }
  }
}

// 自定义输入框
.custom-input-wrapper {
  display: flex;
  align-items: center;
  width: 100%;
  height: 50px;
  background: #F8F5EF;
  border: 1px solid #EFE9DF;
  border-radius: 10px;
  padding: 0 16px;
  transition: all 0.25s;

  &:hover {
    border-color: #D9CCB6;
  }

  &:focus-within {
    border-color: #C8A85C;
    background: #FFFDF8;
    box-shadow: 0 0 0 3px rgba(200, 168, 92, 0.13);
  }

  .input-prefix-icon {
    width: 18px;
    height: 18px;
    color: #A9A093;
    flex-shrink: 0;
    margin-right: 10px;
  }
}

// 浅色输入框 - 覆盖 Element Plus 样式
:deep(.light-input) {
  flex: 1;
  min-width: 0;

  .el-input__wrapper {
    background-color: transparent !important;
    box-shadow: none !important;
    padding: 0 !important;
  }

  .el-input__inner {
    height: 48px;
    color: #26344A !important;
    font-size: 14px;
    background: transparent !important;

    &::placeholder {
      color: #B7B0A3 !important;
    }
  }

  &.el-input--password {
    .el-input__wrapper {
      background-color: transparent !important;
    }

    .el-input__suffix {
      color: #A9A093;

      &:hover {
        color: #17335B;
      }
    }
  }
}

// 选项
.form-options {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-top: 6px;
}

.custom-checkbox {
  :deep(.el-checkbox__inner) {
    width: 15px;
    height: 15px;
    border-color: #D5CDC0;
    border-radius: 4px;
    background: #fff;
  }

  :deep(.el-checkbox__input.is-checked .el-checkbox__inner) {
    background: #17335B;
    border-color: #17335B;
  }

  :deep(.el-checkbox__label) {
    padding-left: 7px;
  }
}

.checkbox-label {
  font-size: 13px;
  color: #6B7280;
}

.forgot-link {
  font-size: 13px;
  color: #8B93A0;
  text-decoration: none;
  transition: color 0.2s;

  &:hover {
    color: #17335B;
  }
}

// 登录按钮
.submit-btn {
  width: 100%;
  height: 50px;
  border: none;
  border-radius: 10px;
  background: linear-gradient(90deg, #1D3F6B 0%, #122B4D 100%);
  color: #fff;
  font-size: 15px;
  font-weight: 600;
  letter-spacing: 5px;
  box-shadow: 0 10px 24px rgba(23, 51, 91, 0.2);
  transition: all 0.25s;

  &:hover {
    transform: translateY(-2px);
    box-shadow: 0 14px 28px rgba(23, 51, 91, 0.3);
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

// 版本
.version-text {
  text-align: center;
  margin-top: 28px;
  font-size: 12px;
  color: #B9BCC3;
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
    width: 118px;
    height: 50px;
    border-radius: 10px;
    overflow: hidden;
    cursor: pointer;
    flex-shrink: 0;
    background: #F8F5EF;
    border: 1px solid #EFE9DF;
    transition: border-color 0.25s;

    &:hover {
      border-color: #C8A85C;
    }

    img {
      width: 100%;
      height: 100%;
      object-fit: cover;
    }
  }
}

// 响应式
@media (max-width: 1000px) {
  .login-card {
    flex-direction: column;
    width: 94vw;
    height: auto;
    max-height: 94vh;
    min-height: 0;
    overflow-y: auto;
  }

  .info-section {
    width: 100%;
    padding: 32px 36px 26px;
  }

  .logo-wrap {
    margin-bottom: 30px;
  }

  .title-white {
    font-size: 32px;
  }

  .title-gold {
    font-size: 30px;
  }

  .desc-text {
    margin-top: 16px;
  }

  .feature-list {
    display: none;
  }

  .login-section {
    padding: 30px 36px 40px;
  }

  .brand-mini {
    margin-bottom: 26px;
  }
}
</style>
