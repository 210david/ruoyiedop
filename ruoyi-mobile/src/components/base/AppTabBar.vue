<template>
  <nav class="tab-bar" aria-label="主导航">
    <button
      v-for="tab in tabs"
      :key="tab.path"
      type="button"
      class="tab-item"
      :class="{ active: isActive(tab.path), 'tab-item--ai': tab.key === 'ai' }"
      :aria-current="isActive(tab.path) ? 'page' : undefined"
      @click="go(tab.path)"
    >
      <span class="tab-icon-wrap">
        <!-- 统一圆钮：默认透明仅透出图标；选中时渐变加重并弹性浮起 -->
        <span class="tab-orb" :class="{ 'is-raised': isActive(tab.path) }">
          <svg v-if="tab.key === 'ai'" class="ai-gem" viewBox="0 0 24 24" width="22" height="22" aria-hidden="true">
            <path
              d="M12 2.6c.5 3.9 1.6 6.6 3.1 8.1 1.5 1.5 3.7 2.4 6.3 2.8-2.9.6-5 1.6-6.4 3-1.4 1.5-2.4 3.7-3 6.9-.6-3.2-1.6-5.4-3-6.9-1.4-1.4-3.5-2.4-6.4-3 2.6-.4 4.8-1.3 6.3-2.8 1.5-1.5 2.6-4.2 3.1-8.1Z"
              fill="currentColor"
            />
          </svg>
          <van-icon v-else :name="tab.icon" size="22" />
          <span v-if="tab.badge" class="tab-badge">{{ tab.badge > 99 ? '99+' : tab.badge }}</span>
        </span>
      </span>
      <span class="tab-label">{{ tab.label }}</span>
    </button>
  </nav>
</template>

<script setup lang="ts">
import { computed } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import useFlowStore from '@/store/modules/flow'

interface TabItem {
  key: string
  path: string
  label: string
  icon: string
  badge?: number
}

const route = useRoute()
const router = useRouter()
const flowStore = useFlowStore()

// 五大 Tab：首页 / 应用 / AI（中间四角星）/ 工作流 / 我的
// 消息不再占用底栏：首页顶部铃铛与消息中心页保留入口
const tabs = computed<TabItem[]>(() => [
  { key: 'home', path: '/home', label: '首页', icon: 'wap-home-o' },
  { key: 'apps', path: '/apps', label: '应用', icon: 'apps-o' },
  { key: 'ai', path: '/ai', label: 'AI', icon: 'sparkle' },
  { key: 'workflow', path: '/workflow', label: '工作流', icon: 'guide-o', badge: flowStore.todoCount },
  { key: 'profile', path: '/profile', label: '我的', icon: 'user-o' }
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
  background: rgba(15, 20, 28, 0.94);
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
  color: var(--edop-color-primary-lift);
}

.tab-icon-wrap {
  position: relative;
  display: flex;
  align-items: center;
  justify-content: center;
  width: 44px;
  height: 28px;
}

/* 统一圆钮：默认透明，仅透出图标；选中时呈现渐变圆钮并弹性浮起 */
.tab-orb {
  position: relative;
  display: grid;
  place-items: center;
  width: 42px;
  height: 42px;
  color: inherit;
  background: transparent;
  border: 2px solid transparent;
  border-radius: 50%;
  transition:
    transform 360ms cubic-bezier(0.34, 1.56, 0.64, 1),
    background 240ms var(--edop-ease),
    color 240ms var(--edop-ease),
    border-color 240ms var(--edop-ease),
    box-shadow 360ms var(--edop-ease);
  will-change: transform;
}

/* 选中态：品牌渐变圆钮浮起 + 光晕投影（带回弹的缓动曲线） */
.tab-orb.is-raised {
  color: #fff;
  background: linear-gradient(150deg, #6cb8ff 0%, var(--edop-color-primary) 55%, #2a6ec5 100%);
  border-color: rgba(15, 20, 28, 0.9);
  transform: translateY(-10px) scale(1.04);
  box-shadow:
    0 8px 18px rgba(110, 159, 232, 0.35),
    0 0 0 4px rgba(110, 159, 232, 0.12);
}

.tab-orb .van-icon {
  transition: transform var(--edop-duration) var(--edop-ease);
}

/* AI 四角星：轻微投影保持立体感 */
.ai-gem {
  filter: drop-shadow(0 1px 2px rgba(15, 20, 28, 0.35));
  transition: transform var(--edop-duration) var(--edop-ease);
}

/* 按压反馈作用在图标上，避免与浮起位移的 transform 冲突 */
.tab-item:active .tab-orb .van-icon,
.tab-item:active .ai-gem {
  transform: scale(0.88);
}

.tab-label {
  line-height: 1.2;
}

.tab-badge {
  position: absolute;
  top: -3px;
  right: -4px;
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
  border: 2px solid rgba(15, 20, 28, 0.9);
  border-radius: 9px;
  font-variant-numeric: tabular-nums;
}
</style>
