<template>
  <div class="profile-page edop-dark-page">
    <header class="page-head">
      <h1 class="page-title">我的</h1>
      <p class="page-sub">账号与偏好</p>
    </header>
    <div class="head-rule" aria-hidden="true"></div>

    <section class="profile-card edop-panel">
      <div class="avatar">
        <img v-if="userStore.avatar" :src="userStore.avatar" alt="用户头像" />
        <span v-else>{{ avatarText }}</span>
      </div>
      <div class="profile-info">
        <h2 class="profile-name">{{ displayName }}</h2>
        <p class="profile-sub">@{{ userStore.name || 'edop' }}</p>
        <span class="role-pill">{{ roleText }}</span>
      </div>
    </section>

    <section class="info-panel edop-panel">
      <div class="panel-head">
        <span class="g-bar"></span>
        <h2 class="panel-title">账号信息</h2>
      </div>
      <div class="info-row">
        <span class="info-label">用户名</span>
        <span class="info-value">{{ userStore.name || '-' }}</span>
      </div>
      <div class="info-row">
        <span class="info-label">角色</span>
        <span class="info-value">{{ roleText }}</span>
      </div>
      <div class="info-row">
        <span class="info-label">版本</span>
        <span class="info-value is-dim">v1.0.0</span>
      </div>
    </section>

    <button type="button" class="logout" @click="handleLogout">退出登录</button>

    <p class="version-tip">EDOP · 企业数字化运营平台</p>
  </div>
</template>

<script setup lang="ts">
import { computed } from 'vue'
import { useRouter } from 'vue-router'
import { showConfirmDialog } from 'vant'
import useUserStore from '@/store/modules/user'

const router = useRouter()
const userStore = useUserStore()

const displayName = computed(() => userStore.nickName || userStore.name || 'EDOP 用户')
const avatarText = computed(() =>
  (userStore.nickName || userStore.name || 'E').slice(0, 1).toUpperCase()
)
const roleText = computed(() => {
  if (userStore.roles.includes('admin')) return '系统管理员'
  return userStore.roles.length ? userStore.roles.join(' / ') : '普通用户'
})

async function handleLogout() {
  try {
    await showConfirmDialog({
      title: '退出登录',
      message: '确定要退出当前账号吗？',
      confirmButtonText: '退出',
      cancelButtonText: '取消'
    })
  } catch {
    return
  }
  await userStore.logout()
  router.replace('/login')
}
</script>

<style scoped lang="scss">
.profile-page {
  /* 曜石主题包：页面底为纯色 --edop-dark-bg（禁用光晕/网格） */
  background: var(--edop-dark-bg);
  padding: calc(var(--edop-safe-area-top) + var(--edop-space-10)) var(--edop-page-x)
    calc(var(--edop-safe-area-bottom) + 64px);
}

/* 大标题页头（对齐设计稿 .pg-head/.head-rule） */
.page-title {
  margin: 0;
  font-size: 26px;
  font-weight: 600;
  line-height: 1.12;
  letter-spacing: 0.6px;
  color: var(--edop-text-1);
  text-shadow: 0 1px 16px rgba(110, 159, 232, 0.28);
}

.page-sub {
  margin: var(--edop-space-8) 0 0;
  font-size: var(--edop-font-sm);
  line-height: 1.3;
  color: var(--edop-text-3);
}

.head-rule {
  height: 1px;
  margin: 9px 0 5px;
  background: linear-gradient(
    90deg,
    rgba(255, 255, 255, 0),
    var(--edop-border) 12%,
    var(--edop-border) 88%,
    rgba(255, 255, 255, 0)
  );
}

/* 个人信息卡（对齐设计稿 .me-card；覆盖 edop-panel 为曜石卡面） */
.profile-card {
  display: flex;
  align-items: center;
  gap: var(--edop-space-10);
  margin-top: var(--edop-section-gap);
  padding: 12px var(--edop-card-pad);
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: 14px;
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);
}

.avatar {
  display: grid;
  flex: none;
  place-items: center;
  width: 56px;
  height: 56px;
  overflow: hidden;
  font-size: 22px;
  font-weight: 600;
  letter-spacing: 0.5px;
  color: var(--edop-text-1);
  background: linear-gradient(145deg, #7fa6df 0%, #3c5f93 100%);
  border: 1px solid rgba(255, 255, 255, 0.18);
  border-radius: 50%;
  box-shadow: 0 4px 12px rgba(15, 20, 28, 0.35);
}

.avatar img {
  width: 100%;
  height: 100%;
  object-fit: cover;
}

.profile-info {
  flex: 1;
  min-width: 0;
}

.profile-name {
  margin: 0;
  overflow: hidden;
  font-size: var(--edop-font-size-20);
  font-weight: 600;
  line-height: 1.2;
  letter-spacing: 0.2px;
  color: var(--edop-text-1);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.profile-sub {
  margin: 3px 0 0;
  overflow: hidden;
  font-size: var(--edop-font-sm);
  line-height: 1.2;
  color: var(--edop-text-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.role-pill {
  display: inline-block;
  margin-top: 5px;
  padding: 0 7px;
  height: 20px;
  line-height: 20px;
  font-size: var(--edop-font-xs);
  color: var(--edop-color-primary-lift);
  background: rgba(110, 159, 232, 0.14);
  border: 1px solid rgba(110, 159, 232, 0.22);
  border-radius: 6px;
}

/* 卡头：g-bar + 标题（对齐设计稿 .card-head） */
.info-panel {
  margin-top: var(--edop-card-gap);
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: 14px;
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);
  overflow: hidden;
}

.panel-head {
  display: flex;
  align-items: center;
  gap: var(--edop-space-6);
  padding: 8px var(--edop-card-pad);
  border-bottom: 1px solid rgba(255, 255, 255, 0.1);
}

.g-bar {
  flex: none;
  width: 3px;
  height: 14px;
  border-radius: 2px;
  background: var(--edop-color-primary);
}

.panel-title {
  margin: 0;
  font-size: var(--edop-font-md);
  font-weight: 500;
  line-height: 1.2;
  color: var(--edop-text-1);
}

/* 信息行：44px 行高 + ::before 内缩分隔线（对齐设计稿 .info-row） */
.info-row {
  position: relative;
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  height: 44px;
  padding: 0 var(--edop-card-pad);
}

.info-row + .info-row::before {
  content: '';
  position: absolute;
  top: 0;
  left: var(--edop-card-pad);
  right: var(--edop-card-pad);
  height: 1px;
  background: var(--edop-dark-border-weak);
}

.info-label {
  flex: none;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-2);
}

.info-value {
  overflow: hidden;
  font-size: var(--edop-font-base);
  font-weight: 500;
  color: var(--edop-text-1);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.info-value.is-dim {
  font-weight: 400;
  color: var(--edop-text-2);
  font-variant-numeric: tabular-nums;
}

/* 退出登录：danger 弱底 ghost 描边，不用实心红（对齐设计稿 .logout） */
.logout {
  display: block;
  width: 100%;
  height: 44px;
  margin-top: var(--edop-section-gap);
  font-family: inherit;
  font-size: var(--edop-font-base);
  font-weight: 500;
  color: var(--edop-color-danger);
  background: rgba(228, 131, 117, 0.07);
  border: 1px solid rgba(228, 131, 117, 0.32);
  border-radius: var(--edop-radius-inner);
  cursor: pointer;
  transition:
    background var(--edop-duration) var(--edop-ease),
    transform var(--edop-duration) var(--edop-ease);
}

.logout:active {
  background: rgba(228, 131, 117, 0.14);
  transform: scale(0.98);
}

.version-tip {
  margin: var(--edop-space-24) 0 0;
  font-size: var(--edop-font-xs);
  line-height: 1.4;
  text-align: center;
  color: rgba(255, 255, 255, 0.26);
}
</style>
