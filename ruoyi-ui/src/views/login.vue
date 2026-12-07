<template>
  <div class="login-page">
    <div class="login-card">
    <!-- ========== 左侧：品牌展示区 ========== -->
    <section class="brand-panel">
      <div class="brand-inner">
        <!-- 顶部品牌标识 -->
        <header class="brand-header">
          <img :src="brandLogo" class="brand-logo-img" alt="源禾农业 YUAN HE AGRICULTURE" />
        </header>

        <!-- 中部品牌故事 -->
        <div class="brand-story">
          <span class="brand-eyebrow">源起沃土&nbsp; · &nbsp;蜜育自然</span>
          <h1 class="brand-slogan">一份蜜上你，<br />安康送给你</h1>
          <p class="brand-desc">
            扎根曲靖源头沃土，以生态养蜂与严苛品控守护从蜂场到餐桌的每一步。源头直采、天然纯净、全程可溯——让大自然的醇甜馈赠，成为您安心的选择。
          </p>
        </div>

        <!-- 底部价值数据 -->
        <footer class="brand-footer">
          <div class="brand-stats">
            <div class="stat-item">
              <span class="stat-num">100%</span>
              <span class="stat-label">天然成熟蜜 · 0 添加</span>
            </div>
            <div class="stat-item">
              <span class="stat-num">12+</span>
              <span class="stat-label">年生态养蜂经验</span>
            </div>
            <div class="stat-item">
              <span class="stat-num">2000+</span>
              <span class="stat-label">亩生态蜜源基地</span>
            </div>
          </div>
          <div class="brand-divider"></div>
          <div class="copyright">© 2026 曲靖源禾农业开发有限公司&nbsp; 保留所有权利</div>
        </footer>
      </div>

      <!-- 蜂巢装饰纹理 -->
      <svg class="honeycomb-deco" viewBox="0 0 240 360" fill="none" xmlns="http://www.w3.org/2000/svg">
        <path d="M120 330 L120 90" stroke="#FFFFFF" stroke-width="2" />
        <path d="M96 120 L120 106 L144 120 L144 148 L120 162 L96 148 Z" stroke="#FFFFFF" stroke-width="2" />
        <path d="M96 148 L72 162 L96 176 L120 162 M144 148 L168 162 L144 176 L120 162" stroke="#FFFFFF" stroke-width="2" />
        <path d="M96 176 L120 162 L144 176 L144 204 L120 218 L96 204 Z" stroke="#FFFFFF" stroke-width="2" />
        <path d="M96 204 L72 218 L96 232 L120 218 M144 204 L168 218 L144 232 L120 218" stroke="#FFFFFF" stroke-width="2" />
        <path d="M96 232 L120 218 L144 232 L144 260 L120 274 L96 260 Z" stroke="#FFFFFF" stroke-width="2" />
        <path d="M96 260 L72 274 L96 288 L120 274 M144 260 L168 274 L144 288 L120 274" stroke="#FFFFFF" stroke-width="2" />
        <path d="M120 90 C108 66 132 56 120 36 C116 58 138 66 120 90Z" fill="#FFFFFF" />
      </svg>
    </section>

    <!-- ========== 右侧：登录表单区 ========== -->
    <section class="form-panel">
      <div class="form-wrap">
        <!-- 表单标题 -->
        <div class="login-form-header">
          <span class="form-eyebrow">WELCOME BACK&nbsp; / &nbsp;欢迎回来</span>
          <h2 class="form-title">登录管理平台</h2>
          <p class="form-subtitle">请输入您的账号信息，安全便捷地进入源禾农业数字平台</p>
        </div>

        <!-- 登录表单（保留原有字段、校验与登录流程） -->
        <el-form ref="loginRef" :model="loginForm" :rules="loginRules" class="login-form">
          <!-- 用户名 -->
          <el-form-item prop="username" class="field-item">
            <div class="field-block">
              <label class="field-label">账号 / 手机号</label>
              <div class="input-shell">
                <svg class="input-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
                  <circle cx="12" cy="8" r="3.5"></circle>
                  <path d="M5 20c0-3.5 3-5.5 7-5.5s7 2 7 5.5"></path>
                </svg>
                <el-input
                  v-model="loginForm.username"
                  type="text"
                  auto-complete="off"
                  placeholder="请输入账号或手机号"
                  class="brand-input"
                />
              </div>
            </div>
          </el-form-item>

          <!-- 密码 -->
          <el-form-item prop="password" class="field-item">
            <div class="field-block">
              <label class="field-label">登录密码</label>
              <div class="input-shell">
                <svg class="input-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
                  <rect x="5" y="10" width="14" height="10" rx="2"></rect>
                  <path d="M8 10V7a4 4 0 0 1 8 0v3"></path>
                </svg>
                <el-input
                  v-model="loginForm.password"
                  type="password"
                  auto-complete="off"
                  placeholder="请输入登录密码"
                  class="brand-input"
                  show-password
                  @keyup.enter="handleLogin"
                />
              </div>
            </div>
          </el-form-item>

          <!-- 验证码 -->
          <el-form-item prop="code" v-if="captchaEnabled" class="field-item">
            <div class="field-block">
              <label class="field-label">验证码</label>
              <div class="captcha-row">
                <div class="input-shell">
                  <svg class="input-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
                    <rect x="3" y="3" width="18" height="18" rx="2"></rect>
                    <path d="M9 9h6v6H9z"></path>
                    <path d="M9 12h6M12 9v6"></path>
                  </svg>
                  <el-input
                    v-model="loginForm.code"
                    auto-complete="off"
                    placeholder="请输入验证码"
                    class="brand-input"
                    @keyup.enter="handleLogin"
                  />
                </div>
                <div class="captcha-img" @click="getCode" title="点击刷新验证码">
                  <img :src="codeUrl" alt="验证码" />
                </div>
              </div>
            </div>
          </el-form-item>

          <!-- 选项 -->
          <div class="form-options">
            <el-checkbox v-model="loginForm.rememberMe" class="brand-checkbox">
              <span class="checkbox-label">记住我</span>
            </el-checkbox>
            <a href="javascript:void(0)" class="forgot-link" @click="handleForgot">忘记密码？</a>
          </div>

          <!-- 登录按钮 -->
          <el-form-item class="submit-item">
            <el-button
              :loading="loading"
              type="primary"
              class="submit-btn"
              @click.prevent="handleLogin"
            >
              <span v-if="!loading">
                安全登录
                <svg class="btn-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                  <path d="M5 12h14M19 12l-6-6M19 12l-6 6"></path>
                </svg>
              </span>
              <span v-else>登录中...</span>
            </el-button>
          </el-form-item>
        </el-form>

        <!-- 安全提示 -->
        <div class="secure-note">
          <svg class="secure-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
            <path d="M12 2l8 3v6c0 5.5-3.5 9.5-8 11-4.5-1.5-8-5.5-8-11V5l8-3z"></path>
            <path d="M9 12l2 2 4-4"></path>
          </svg>
          <span>您的数据已通过加密通道安全传输，请放心登录</span>
        </div>

        <div class="version-text">源禾农业数字化运营平台 v1.0</div>
      </div>
    </section>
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
import brandLogo from '@/assets/images/brand-logo-light.png'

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
/* ============ 全局 ============ */
.login-page {
  display: flex;
  align-items: center;
  justify-content: center;
  box-sizing: border-box;
  width: 100%;
  min-height: 100vh;
  padding: 40px clamp(24px, 7vw, 112px);
  background-color: #F4F1E9;
  background-image:
    radial-gradient(circle at 12% 12%, rgba(255, 255, 255, 0.72) 0%, rgba(255, 255, 255, 0) 38%),
    radial-gradient(circle at 88% 86%, rgba(223, 214, 193, 0.55) 0%, rgba(223, 214, 193, 0) 45%);
  font-family: "Inter", "Noto Sans SC", "PingFang SC", "Microsoft YaHei", sans-serif;
}

/* 居中登录卡片（四周留白，内部左右分屏） */
.login-card {
  display: flex;
  width: 100%;
  max-width: 1280px;
  height: clamp(560px, calc(100vh - 80px), 820px);
  overflow: hidden;
  border-radius: 20px;
  background: #FFFFFF;
  box-shadow: 0 24px 64px rgba(45, 58, 48, 0.14), 0 4px 14px rgba(45, 58, 48, 0.05);
}

/* ============ 左侧品牌区 ============ */
.brand-panel {
  position: relative;
  flex: 0 0 50%;
  height: 100%;
  overflow: hidden;
  background: linear-gradient(90deg, #053826 0%, #08693A 55%, #0E8A4B 100%);
}

.brand-inner {
  position: relative;
  z-index: 2;
  box-sizing: border-box;
  width: 100%;
  height: 100%;
  padding: 48px 52px;
  display: flex;
  flex-direction: column;
  justify-content: space-between;
}

.brand-header {
  display: flex;
  align-items: center;
}

.brand-logo-img {
  display: block;
  width: 108px;
  height: auto;
}

.brand-story {
  max-width: 520px;
}

.brand-eyebrow {
  display: inline-block;
  padding: 8px 16px;
  border-radius: 20px;
  background: rgba(255, 255, 255, 0.12);
  color: #D9E9DC;
  font-size: 13px;
  font-weight: 500;
  letter-spacing: 1px;
}

.brand-slogan {
  margin: 20px 0 18px;
  font-size: 44px;
  font-weight: 700;
  line-height: 1.36;
  color: #FFFFFF;
  letter-spacing: 1px;
}

.brand-desc {
  margin: 0;
  max-width: 500px;
  font-size: 15px;
  line-height: 1.7;
  color: #CFE0D2;
}

.brand-footer {
  width: 100%;
}

.brand-stats {
  display: flex;
  gap: 0;
}

.stat-item {
  flex: 1;
  display: flex;
  flex-direction: column;
  gap: 5px;
}

.stat-num {
  font-size: 28px;
  font-weight: 700;
  color: #F5A623;
  line-height: 1.1;
}

.stat-label {
  font-size: 12px;
  color: #CFE0D2;
}

.brand-divider {
  height: 1px;
  margin: 18px 0 14px;
  background: rgba(255, 255, 255, 0.18);
}

.copyright {
  font-size: 11px;
  color: #9FBDA8;
}

.honeycomb-deco {
  position: absolute;
  right: 46px;
  top: 25%;
  width: 240px;
  height: 360px;
  opacity: 0.15;
  pointer-events: none;
}

/* ============ 右侧表单区 ============ */
.form-panel {
  flex: 1;
  height: 100%;
  box-sizing: border-box;
  padding: 40px 52px;
  display: flex;
  align-items: center;
  justify-content: center;
  background: #FFFFFF;
}

.form-wrap {
  width: 100%;
  max-width: 440px;
}

.login-form-header {
  margin-bottom: 32px;
}

.form-eyebrow {
  display: block;
  margin-bottom: 10px;
  font-size: 13px;
  font-weight: 700;
  color: #7FA650;
  letter-spacing: 1.5px;
}

.form-title {
  margin: 0 0 8px;
  font-size: 34px;
  font-weight: 700;
  color: #1E3A2B;
  line-height: 1.3;
}

.form-subtitle {
  margin: 0;
  font-size: 13.5px;
  line-height: 1.5;
  color: #84938A;
}

/* ---- 字段 ---- */
.field-item {
  margin-bottom: 20px;
}

.field-block {
  width: 100%;
}

.field-label {
  display: block;
  margin-bottom: 8px;
  font-size: 13px;
  font-weight: 500;
  color: #2E3B33;
}

.input-shell {
  display: flex;
  align-items: center;
  box-sizing: border-box;
  width: 100%;
  height: 52px;
  padding: 0 16px;
  gap: 12px;
  background: #F7F9F6;
  border: 1px solid #DBE5DC;
  border-radius: 10px;
  transition: border-color 0.2s ease, background 0.2s ease, box-shadow 0.2s ease;

  &:hover {
    border-color: #A9C47F;
  }

  &:focus-within {
    background: #FFFFFF;
    border-color: #2E6B4F;
    box-shadow: 0 0 0 3px rgba(46, 107, 79, 0.10);
  }
}

.input-icon {
  width: 18px;
  height: 18px;
  flex-shrink: 0;
  color: #9AA99E;
}

:deep(.brand-input) {
  flex: 1;
  min-width: 0;

  .el-input__wrapper {
    background: transparent !important;
    box-shadow: none !important;
    padding: 0 !important;
  }

  .el-input__inner {
    height: 50px;
    font-size: 14px;
    color: #1E3A2B;
    background: transparent !important;

    &::placeholder {
      color: #A6B2AA;
    }
  }

  .el-input__suffix {
    color: #9AA99E;

    &:hover {
      color: #2E6B4F;
    }
  }
}

.captcha-row {
  display: flex;
  align-items: center;
  gap: 12px;

  .input-shell {
    flex: 1;
    min-width: 0;
  }
}

.captcha-img {
  box-sizing: border-box;
  width: 120px;
  height: 52px;
  flex-shrink: 0;
  border-radius: 10px;
  border: 1px solid #DBE5DC;
  background: #F7F9F6;
  overflow: hidden;
  cursor: pointer;
  transition: border-color 0.2s ease;

  &:hover {
    border-color: #2E6B4F;
  }

  img {
    display: block;
    width: 100%;
    height: 100%;
    object-fit: cover;
  }
}

/* ---- 选项 ---- */
.form-options {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-top: 2px;
}

:deep(.brand-checkbox) {
  height: 20px;

  .el-checkbox__input {
    .el-checkbox__inner {
      width: 16px;
      height: 16px;
      border-color: #C9D6CC;
      border-radius: 4px;
      background: #FFFFFF;
    }

    &.is-checked .el-checkbox__inner,
    &.is-indeterminate .el-checkbox__inner {
      background: #2E6B4F;
      border-color: #2E6B4F;
    }
  }

  .el-checkbox__label {
    padding-left: 8px;
  }
}

.checkbox-label {
  font-size: 13px;
  color: #5B6B60;
}

.forgot-link {
  font-size: 13px;
  font-weight: 500;
  color: #4E8C5A;
  text-decoration: none;
  transition: color 0.2s ease;

  &:hover {
    color: #2E6B4F;
  }
}

/* ---- 登录按钮 ---- */
.submit-item {
  margin-top: 26px;
  margin-bottom: 0;
}

:deep(.submit-btn.el-button) {
  width: 100%;
  height: 54px;
  border: none;
  border-radius: 10px;
  background: #2E6B4F;
  font-size: 16px;
  font-weight: 700;
  letter-spacing: 2px;
  color: #FFFFFF;
  box-shadow: 0 6px 14px rgba(14, 106, 59, 0.24);
  transition: background 0.2s ease, box-shadow 0.2s ease, transform 0.2s ease;

  &:hover,
  &:focus {
    background: #245842;
    box-shadow: 0 8px 18px rgba(14, 106, 59, 0.30);
    transform: translateY(-1px);
  }

  span {
    display: inline-flex;
    align-items: center;
    justify-content: center;
    gap: 8px;
  }

  .btn-icon {
    width: 18px;
    height: 18px;
  }
}

/* ---- 安全提示 ---- */
.secure-note {
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 7px;
  margin-top: 18px;
  font-size: 11.5px;
  color: #9AA99E;
}

.secure-icon {
  width: 14px;
  height: 14px;
  color: #7FA650;
  flex-shrink: 0;
}

/* ---- 版本信息 ---- */
.version-text {
  margin-top: 26px;
  text-align: center;
  font-size: 11px;
  color: #B7C2B9;
}

/* ============ 响应式适配 ============ */
@media (max-width: 1180px) {
  .login-page {
    padding: 28px 32px;
  }

  .login-card {
    max-width: 1100px;
  }

  .brand-inner {
    padding: 40px 40px;
  }

  .brand-slogan {
    font-size: 38px;
  }

  .form-panel {
    padding: 36px 40px;
  }
}

@media (max-width: 900px) {
  .login-page {
    padding: 0;
  }

  /* 窄屏无留白空间，卡片铺满并改为上下堆叠 */
  .login-card {
    flex-direction: column;
    height: auto;
    min-height: 100vh;
    border-radius: 0;
    box-shadow: none;
  }

  .brand-panel {
    flex: none;
    height: auto;
  }

  .brand-inner {
    height: auto;
    padding: 28px 26px 26px;
    gap: 18px;
  }

  .brand-slogan {
    margin: 14px 0 0;
    font-size: 24px;
    line-height: 1.4;
  }

  .brand-eyebrow {
    padding: 6px 12px;
    font-size: 11px;
  }

  .brand-desc,
  .brand-footer,
  .honeycomb-deco {
    display: none;
  }

  .form-panel {
    height: auto;
    padding: 30px 26px 40px;
    align-items: flex-start;
  }

  .form-wrap {
    max-width: 520px;
  }

  .login-form-header {
    margin-bottom: 24px;
  }

  .form-title {
    font-size: 28px;
  }
}

@media (max-width: 480px) {
  .brand-inner {
    padding: 22px 20px;
  }

  .brand-logo-img {
    width: 92px;
  }

  .brand-slogan {
    font-size: 21px;
  }

  .form-panel {
    padding: 26px 20px 36px;
  }

  .form-title {
    font-size: 26px;
  }

  .form-subtitle {
    font-size: 12.5px;
  }

  .captcha-img {
    width: 100px;
  }
}

/* 矮屏（笔记本常见 720p）收紧纵向间距，避免卡片底部内容被裁切 */
@media (min-width: 901px) and (max-height: 800px) {
  .login-page {
    padding-top: 20px;
    padding-bottom: 20px;
  }

  .brand-inner {
    padding: 32px 44px;
  }

  .brand-slogan {
    margin: 14px 0 12px;
    font-size: 36px;
  }

  .brand-desc {
    font-size: 13px;
    line-height: 1.6;
  }

  .stat-num {
    font-size: 24px;
  }

  .brand-divider {
    margin: 12px 0 10px;
  }

  .form-panel {
    padding: 28px 44px;
  }

  .login-form-header {
    margin-bottom: 22px;
  }

  .form-title {
    font-size: 30px;
  }

  .field-item {
    margin-bottom: 14px;
  }

  .secure-note {
    margin-top: 12px;
  }

  .version-text {
    margin-top: 14px;
  }
}
</style>
