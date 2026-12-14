<template>
  <nav class="tab-bar" aria-label="主导航">
    <button
      v-for="tab in tabs"
      :key="tab.path"
      type="button"
      class="tab-item"
      :class="{ active: isActive(tab.path) }"
      :aria-current="isActive(tab.path) ? 'page' : undefined"
      @click="go(tab.path)"
    >
      <span class="tab-icon-wrap">
        <van-icon :name="tab.icon" size="22" />
        <span v-if="tab.badge" class="tab-badge">{{ tab.badge > 99 ? '99+' : tab.badge }}</span>
      </span>
      <span class="tab-label">{{ tab.label }}</span>
    </button>
  </nav>
</template>

<script setup lang="ts">
import { computed } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import useFlowStore from '@/store/modules/flow'
import useNoticeStore from '@/store/modules/notice'

interface TabItem {
  path: string
  label: string
  icon: string
  badge?: number
}

const route = useRoute()
const router = useRouter()
const flowStore = useFlowStore()
const notice = useNoticeStore()

// 五大 Tab：首页 / 应用 / 工作流 / 消息 / 我的
const tabs = computed<TabItem[]>(() => [
  { path: '/home', label: '首页', icon: 'wap-home-o' },
  { path: '/apps', label: '应用', icon: 'apps-o' },
  { path: '/workflow', label: '工作流', icon: 'guide-o', badge: flowStore.todoCount },
  { path: '/messages', label: '消息', icon: 'chat-o', badge: notice.unreadCount },
  { path: '/profile', label: '我的', icon: 'user-o' }
])

function isActive(path: string) {
  // 详情页（如 /messages/:id）保持父级 Tab 高亮
  return route.path === path || route.path.startsWith(`${path}/`)
}

function go(path: string) {
  if (route.path !== path) router.push(path)
}
</script>

<style scoped lang="scss">
.tab-bar {
  position: fixed;
  right: 0;
  bottom: 0;
  left: 0;
  z-index: 100;
  display: flex;
  padding: 0 var(--edop-space-8) calc(var(--edop-safe-area-bottom) + 20px);
  background: rgba(9, 16, 32, 0.94);
  border-top: 1px solid rgba(255, 255, 255, 0.07);
  -webkit-backdrop-filter: blur(20px);
  backdrop-filter: blur(20px);
}

.tab-item {
  display: flex;
  flex: 1;
  flex-direction: column;
  align-items: center;
  gap: 3px;
  height: 56px;
  justify-content: center;
  padding: 6px 0;
  font-family: inherit;
  font-size: var(--edop-font-xs);
  color: var(--edop-text-on-dark-3);
  background: none;
  border: none;
  transition: color var(--edop-duration) var(--edop-ease);
}

.tab-item.active {
  color: var(--edop-text-on-dark);
}

.tab-icon-wrap {
  position: relative;
  display: flex;
  align-items: center;
  justify-content: center;
  width: 44px;
  height: 28px;
  border-radius: 9px;
  transition: background var(--edop-duration) var(--edop-ease);
}

.tab-item.active .tab-icon-wrap {
  color: var(--edop-color-primary-lift);
  background: var(--edop-color-primary-soft);
}

.tab-label {
  line-height: 1.2;
}

.tab-badge {
  position: absolute;
  top: -4px;
  right: 5px;
  min-width: 18px;
  height: 18px;
  padding: 0 4px;
  display: grid;
  place-items: center;
  font-size: var(--edop-font-xs);
  font-weight: 600;
  line-height: 1;
  text-align: center;
  color: #fff;
  background: var(--edop-color-danger);
  border: 2px solid #0b1220;
  border-radius: 9px;
  font-variant-numeric: tabular-nums;
}
</style>
