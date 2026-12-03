<template>
  <div class="lic-launch">
    <div class="lic-card">
      <div class="lic-icon">🔐</div>
      <h2>系统授权管理已在新的标签页打开</h2>
      <p class="lic-tip">若浏览器拦截了弹出窗口，请点击下方按钮手动打开</p>
      <div class="lic-actions">
        <el-button type="primary" @click="openLicense">打开授权管理页面</el-button>
        <el-button @click="backHome">返回工作台</el-button>
      </div>
    </div>
  </div>
</template>

<script setup>
// 系统授权菜单入口页：授权管理为独立全屏页面（/licenseActivate），
// 点击菜单时弹出新标签页打开，避免占用系统工作台区域
import { onMounted } from 'vue'
import { useRouter } from 'vue-router'

const router = useRouter()

function openLicense() {
  const href = router.resolve({ path: '/licenseActivate' }).href
  window.open(href, '_blank')
}

function backHome() {
  router.replace('/index')
}

onMounted(openLicense)
</script>

<style scoped>
.lic-launch {
  display: flex;
  align-items: center;
  justify-content: center;
  height: calc(100vh - 84px);
  background: #f5f7fa;
}
.lic-card {
  text-align: center;
  padding: 48px 64px;
  background: #fff;
  border-radius: 12px;
  box-shadow: 0 4px 20px rgba(0, 0, 0, 0.06);
}
.lic-icon {
  font-size: 48px;
  margin-bottom: 16px;
}
.lic-card h2 {
  margin: 0 0 8px;
  font-size: 18px;
  color: #303133;
}
.lic-tip {
  margin: 0 0 24px;
  font-size: 13px;
  color: #909399;
}
.lic-actions {
  display: flex;
  gap: 12px;
  justify-content: center;
}
</style>
