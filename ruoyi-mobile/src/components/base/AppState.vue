<template>
  <div class="app-state">
    <van-loading v-if="type === 'loading'" size="24" color="var(--edop-color-primary)">
      {{ text || '加载中' }}
    </van-loading>
    <template v-else>
      <span class="state-icon" :class="type">
        <van-icon :name="type === 'error' ? 'warning-o' : 'search'" size="26" />
      </span>
      <p class="state-text">{{ text || (type === 'error' ? '加载失败，请稍后重试' : '暂无数据') }}</p>
      <button v-if="type === 'error'" type="button" class="state-btn edop-btn edop-btn--xs edop-btn--tonal" @click="emit('retry')">
        重新加载
      </button>
    </template>
  </div>
</template>

<script setup lang="ts">
withDefaults(
  defineProps<{
    type: 'loading' | 'empty' | 'error'
    text?: string
  }>(),
  { text: '' }
)

const emit = defineEmits<{ (e: 'retry'): void }>()
</script>

<style scoped lang="scss">
.app-state {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: var(--edop-space-12);
  padding: 48px var(--edop-space-20);
  text-align: center;
}

.state-icon {
  display: flex;
  align-items: center;
  justify-content: center;
  width: 56px;
  height: 56px;
  color: var(--edop-text-on-dark-3);
  background: var(--edop-dark-surface);
  border: 1px solid var(--edop-dark-border-weak);
  border-radius: var(--edop-radius-circle);
}

.state-icon.error {
  color: var(--edop-color-warning);
  background: rgba(230, 162, 60, 0.12);
  border-color: rgba(230, 162, 60, 0.24);
}

.state-text {
  margin: 0;
  font-size: var(--edop-font-size-12);
  color: var(--edop-text-on-dark-3);
}

/* 重试按钮样式由公共类 edop-btn--sm/-pill/-tonal 提供 */
</style>
