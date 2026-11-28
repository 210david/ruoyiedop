<template>
  <div class="sidebar-logo-container" :class="{ 'collapse': collapse }">
    <transition name="sidebarLogoFade">
      <router-link v-if="collapse" key="collapse" class="sidebar-logo-link" to="/">
        <img v-if="customLogo && isLogoImage(customLogo)" :src="customLogo" class="sidebar-logo-img" alt="logo" />
        <div v-else class="sidebar-logo-svg">
          <svg viewBox="0 0 24 24" fill="none">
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
          </svg>
        </div>
      </router-link>
      <router-link v-else key="expand" class="sidebar-logo-link" to="/">
        <img v-if="customLogo && isLogoImage(customLogo)" :src="customLogo" class="sidebar-logo-img" alt="logo" />
        <div v-else class="sidebar-logo-svg">
          <svg viewBox="0 0 24 24" fill="none">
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
          </svg>
        </div>
        <h1 class="sidebar-title">{{ title }}</h1>
      </router-link>
    </transition>
  </div>
</template>

<script setup>
import useSettingsStore from '@/store/modules/settings'
import variables from '@/assets/styles/variables.module.scss'

defineProps({
  collapse: {
    type: Boolean,
    required: true
  }
})

const settingsStore = useSettingsStore()
const sideTheme = computed(() => settingsStore.sideTheme)

// 首页配置的系统名称（为空回退编译期标题）
const title = computed(() => settingsStore.homeConfig.systemName || import.meta.env.VITE_APP_TITLE)
// 首页配置的自定义Logo（为空回退默认SVG）
const customLogo = computed(() => settingsStore.homeConfig.logo)

function isLogoImage(url) {
  return /\.(png|jpe?g|gif|svg|webp)(\?.*)?$/i.test(url || '')
}

// 获取Logo背景色
const getLogoBackground = computed(() => {
  if (settingsStore.isDark) {
    return 'var(--sidebar-bg)'
  }
  if (settingsStore.navType == 3) {
    return variables.menuLightBg
  }
  return sideTheme.value === 'theme-dark' ? variables.menuBg : variables.menuLightBg
})

// 获取Logo文字颜色
const getLogoTextColor = computed(() => {
  if (settingsStore.isDark) {
    return 'var(--sidebar-logo-text)'
  }
  if (settingsStore.navType == 3) {
    return variables.menuLightText
  }
  return sideTheme.value === 'theme-dark' ? '#fff' : variables.menuLightText
})
</script>

<style lang="scss" scoped>
.sidebarLogoFade-enter-active {
  transition: opacity 1.5s;
}

.sidebarLogoFade-enter,
.sidebarLogoFade-leave-to {
  opacity: 0;
}

.sidebar-logo-container {
  position: relative;
  height: 50px;
  line-height: 50px;
  background: v-bind(getLogoBackground);
  text-align: center;
  overflow: hidden;

  & .sidebar-logo-link {
    height: 100%;
    width: 100%;

    & .sidebar-logo-svg {
      width: 32px;
      height: 32px;
      vertical-align: middle;
      margin-right: 12px;
      display: inline-flex;
      align-items: center;
      justify-content: center;

      svg {
        width: 100%;
        height: 100%;
        color: v-bind(getLogoTextColor);
      }
    }

    & .sidebar-logo-img {
      width: 32px;
      height: 32px;
      object-fit: contain;
      vertical-align: middle;
      margin-right: 12px;
      display: inline-block;
    }

    & .sidebar-title {
      display: inline-block;
      margin: 0;
      color: v-bind(getLogoTextColor);
      font-weight: 600;
      line-height: 50px;
      font-size: 14px;
      font-family: Avenir, Helvetica Neue, Arial, Helvetica, sans-serif;
      vertical-align: middle;
    }
  }

  &.collapse {
    .sidebar-logo-svg {
      margin-right: 0px;
    }
  }
}
</style>