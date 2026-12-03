<template>
  <div class="sidebar-logo-container" :class="{ 'collapse': collapse }">
    <transition name="sidebarLogoFade">
      <router-link v-if="collapse" key="collapse" class="sidebar-logo-link" to="/">
        <img v-if="customLogo && isLogoImage(customLogo)" :src="customLogo" class="sidebar-logo-img" alt="logo" />
        <div v-else class="sidebar-logo-svg">
          <img :src="logoMark" alt="滇味鲜" />
        </div>
      </router-link>
      <router-link v-else key="expand" class="sidebar-logo-link" to="/">
        <img v-if="customLogo && isLogoImage(customLogo)" :src="customLogo" class="sidebar-logo-img" alt="logo" />
        <div v-else class="sidebar-logo-svg">
          <img :src="logoMark" alt="滇味鲜" />
        </div>
        <h1 class="sidebar-title">{{ title }}</h1>
      </router-link>
    </transition>
  </div>
</template>

<script setup>
import useSettingsStore from '@/store/modules/settings'
import variables from '@/assets/styles/variables.module.scss'
import logoMark from '@/assets/logo/dwx-logo-mark.svg'

defineProps({
  collapse: {
    type: Boolean,
    required: true
  }
})

const settingsStore = useSettingsStore()
// 首页配置的系统名称（为空回退编译期标题）
const title = computed(() => settingsStore.homeConfig.systemName || import.meta.env.VITE_APP_TITLE)
// 首页配置的自定义Logo（为空回退默认Logo）
const customLogo = computed(() => settingsStore.homeConfig.logo)

function isLogoImage(url) {
  return /\.(png|jpe?g|gif|svg|webp)(\?.*)?$/i.test(url || '')
}
const sideTheme = computed(() => settingsStore.sideTheme)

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
    & .sidebar-logo-img {
      width: 32px;
      height: 32px;
      object-fit: contain;
      vertical-align: middle;
      margin-right: 12px;
      display: inline-block;
    }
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
      
      img {
        width: 100%;
        height: 100%;
        object-fit: contain;
        border-radius: 5px;
      }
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