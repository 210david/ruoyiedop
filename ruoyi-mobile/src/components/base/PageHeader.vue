<template>
  <header class="page-header">
    <button v-if="!hideBack" type="button" class="ph-back edop-icon-btn edop-icon-btn--md" aria-label="返回" @click="handleBack">
      <van-icon name="arrow-left" size="18" />
    </button>
    <div class="ph-titles">
      <h1 class="ph-title" :class="{ flush: hideBack }">{{ title }}</h1>
      <p v-if="subtitle" class="ph-sub">{{ subtitle }}</p>
    </div>
    <div class="ph-extra">
      <slot name="extra" />
    </div>
  </header>
</template>

<script setup lang="ts">
import { useRouter } from 'vue-router'

const props = withDefaults(
  defineProps<{
    title: string
    subtitle?: string
    /** 无历史记录时的兜底返回地址 */
    fallback?: string
    /** 隐藏返回按钮（底部 Tab 页使用） */
    hideBack?: boolean
  }>(),
  { fallback: '/workbench', hideBack: false }
)

const router = useRouter()

function handleBack() {
  const state = window.history.state as { back?: string } | null
  if (state?.back) {
    router.back()
  } else {
    router.replace(props.fallback)
  }
}
</script>

<style scoped lang="scss">
.page-header {
  position: sticky;
  top: 0;
  z-index: 20;
  display: flex;
  align-items: center;
  gap: var(--edop-card-gap);
  padding: calc(var(--edop-safe-area-top) + 4px) var(--edop-page-x) 6px;
  background: rgba(15, 20, 28, 0.86);
  border-bottom: 1px solid var(--edop-dark-border-weak);
  -webkit-backdrop-filter: blur(18px);
  backdrop-filter: blur(18px);
}

/* 返回按钮样式由公共类 edop-icon-btn--md 提供，仅覆盖图标颜色 */
.ph-back {
  color: var(--edop-text-on-dark);
}

.ph-titles {
  flex: 1;
  min-width: 0;
}

.ph-title {
  margin: 0;
  overflow: hidden;
  font-size: 16px;
  font-weight: 600;
  line-height: 1.25;
  color: var(--edop-text-on-dark);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.ph-title.flush {
  margin-left: 2px;
}

.ph-sub {
  margin: 2px 0 0;
  overflow: hidden;
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.ph-extra {
  display: flex;
  flex: none;
  align-items: center;
  gap: var(--edop-card-gap);
}
</style>
