<template>
  <div class="app-shell">
    <main class="app-main">
      <router-view />
    </main>
    <!-- 二级模块页（仓库管理等）按设计稿移除全局底栏，页头自带返回应用中心 -->
    <AppTabBar v-if="!route.path.startsWith('/wms')" />
  </div>
</template>

<script setup lang="ts">
import { onMounted } from 'vue'
import { useRoute } from 'vue-router'
import AppTabBar from '@/components/base/AppTabBar.vue'
import useUserStore from '@/store/modules/user'
import useFlowStore from '@/store/modules/flow'
import useNoticeStore from '@/store/modules/notice'
import { getToken } from '@/utils/auth'

const route = useRoute()
const userStore = useUserStore()
const flowStore = useFlowStore()
const notice = useNoticeStore()

onMounted(async () => {
  // 刷新后 Pinia 状态丢失，token 仍有效时重新拉取用户信息
  if (getToken() && !userStore.nickName) {
    try {
      await userStore.fetchInfo()
    } catch {
      // 401 已由请求层统一跳转登录页
    }
  }
  // 工作流 Tab 角标 + 首页铃铛未读数（登录时启动轮询，未读数变化联动系统角标）
  if (getToken()) {
    flowStore.refreshTodoCount()
    notice.refreshUnread()
    notice.startPolling()
  }
})
</script>

<style scoped lang="scss">
.app-shell {
  min-height: 100vh;
  background: var(--edop-dark-bg);
}

.app-main {
  min-height: 100vh;
}
</style>
