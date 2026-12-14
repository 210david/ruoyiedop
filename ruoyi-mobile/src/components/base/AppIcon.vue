<template>
  <VanIcon v-bind="$attrs" :name="safeName">
    <slot />
  </VanIcon>
</template>

<script setup lang="ts">
import { computed } from 'vue'
import { Icon as VanIcon } from 'vant'
import { isValidIconName } from './icon-names'

defineOptions({ name: 'AppIcon', inheritAttrs: false })

const props = withDefaults(
  defineProps<{
    name?: string
    fallback?: string
  }>(),
  {
    name: '',
    fallback: 'question-o'
  }
)

const safeName = computed(() => {
  const name = props.name?.trim()
  // 保留 Vant 对图片图标（URL / 相对路径）的原生支持
  if (name && name.includes('/')) return name
  if (isValidIconName(name)) return name
  const fallback = props.fallback?.trim()
  return isValidIconName(fallback) ? fallback : 'question-o'
})
</script>
