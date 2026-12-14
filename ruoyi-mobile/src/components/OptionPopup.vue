<template>
  <van-popup
    :show="visible"
    position="bottom"
    round
    class="option-popup"
    :style="{ height: '64%' }"
    @update:show="emit('update:visible', $event)"
  >
    <div class="option-head">
      <span class="option-title">{{ title }}</span>
      <van-icon name="cross" size="16" class="option-close" @click="emit('update:visible', false)" />
    </div>

    <div class="option-body">
      <button
        v-for="opt in options"
        :key="String(opt.value)"
        type="button"
        class="option-row"
        @click="toggle(opt)"
      >
        <span class="option-name">{{ opt.label }}</span>
        <van-icon
          :name="multiple ? 'passed' : 'success'"
          size="16"
          class="option-check"
          :class="{ on: isChecked(opt.value) }"
        />
      </button>
    </div>

    <div v-if="multiple" class="option-footer">
      <span class="option-count">已选 {{ checked.length }} 项</span>
      <button
        type="button"
        class="option-ok edop-btn edop-btn--md edop-btn--success"
        @click="confirmMultiple"
      >
        确定
      </button>
    </div>
  </van-popup>
</template>

<script setup lang="ts">
import { ref, watch } from 'vue'

const props = withDefaults(
  defineProps<{
    visible: boolean
    title?: string
    /** 多选（checkbox 字段），单选点击即确认 */
    multiple?: boolean
    /** 静态选项（与 DynForm optionList 同形状） */
    options?: { label: string; value: string }[]
    /** 当前已选 value（回显高亮，统一字符串数组） */
    selected?: string[]
  }>(),
  { title: '', multiple: false, options: () => [], selected: () => [] }
)

const emit = defineEmits<{
  (e: 'update:visible', value: boolean): void
  (e: 'confirm', values: string[]): void
}>()

const checked = ref<string[]>([])

watch(
  () => props.visible,
  (open) => {
    if (open) checked.value = [...(props.selected || [])]
  }
)

function isChecked(value: string) {
  return checked.value.some((v) => v === String(value))
}

function toggle(opt: { label: string; value: string }) {
  const v = String(opt.value)
  if (!props.multiple) {
    emit('update:visible', false)
    emit('confirm', [v])
    return
  }
  if (isChecked(v)) checked.value = checked.value.filter((x) => x !== v)
  else checked.value = [...checked.value, v]
}

function confirmMultiple() {
  emit('update:visible', false)
  emit('confirm', [...checked.value])
}
</script>

<style scoped lang="scss">
.option-popup {
  background: #0c1526;
}

.option-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 14px 16px 10px;
}

.option-title {
  font-size: 14px;
  font-weight: 600;
  color: var(--edop-text-on-dark);
}

.option-close {
  padding: 4px;
  color: var(--edop-text-on-dark-3);
}

.option-body {
  max-height: calc(100% - 60px);
  overflow-y: auto;
  padding: 0 16px;
}

.option-row {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 10px;
  width: 100%;
  min-height: 46px;
  padding: 8px 0;
  font-family: inherit;
  text-align: left;
  background: none;
  border: none;
  border-bottom: 1px solid var(--edop-dark-border-weak);
}

.option-row:last-child {
  border-bottom: none;
}

.option-name {
  flex: 1;
  min-width: 0;
  font-size: 13px;
  color: var(--edop-text-on-dark);
}

.option-check {
  flex: none;
  color: var(--edop-text-on-dark-4);
}

.option-check.on {
  color: var(--edop-color-success, #30c48d);
}

.option-footer {
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 10px 16px calc(var(--edop-safe-area-bottom) + 10px);
  border-top: 1px solid var(--edop-dark-border);
}

.option-count {
  font-size: 12px;
  color: var(--edop-text-on-dark-3);
}
</style>
