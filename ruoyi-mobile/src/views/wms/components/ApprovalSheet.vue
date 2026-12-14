<template>
  <van-popup
    :show="modelValue"
    position="bottom"
    round
    class="wms-sheet-popup"
    :style="{ maxHeight: '72vh' }"
    @update:show="(v: boolean) => emit('update:modelValue', v)"
  >
    <div class="approve-sheet">
      <div class="sheet-head">
        <div class="sheet-titles">
          <h3 class="sheet-title">{{ title }}</h3>
          <p v-if="subtitle" class="sheet-sub">{{ subtitle }}</p>
        </div>
        <button type="button" class="sheet-close" @click="close">
          <van-icon name="cross" size="16" />
        </button>
      </div>

      <div class="sheet-body">
        <label class="opinion-label">审批意见<i>*</i></label>
        <textarea
          v-model="opinion"
          rows="4"
          maxlength="200"
          placeholder="请输入审批意见"
        />
        <p class="opinion-hint">通过或驳回均需填写审批意见</p>
      </div>

      <div class="sheet-foot">
        <button type="button" class="sheet-btn edop-btn edop-btn--md edop-btn--ghost" @click="close">取消</button>
        <button type="button" class="sheet-btn edop-btn edop-btn--md edop-btn--reject" :disabled="loading" @click="submit('reject')">
          驳回
        </button>
        <button type="button" class="sheet-btn edop-btn edop-btn--md edop-btn--success" :disabled="loading" @click="submit('pass')">
          {{ loading ? '处理中...' : '通过' }}
        </button>
      </div>
    </div>
  </van-popup>
</template>

<script setup lang="ts">
import { ref, watch } from 'vue'
import { showToast } from 'vant'

const props = withDefaults(
  defineProps<{
    modelValue: boolean
    title: string
    subtitle?: string
    loading?: boolean
  }>(),
  { subtitle: '', loading: false }
)

const emit = defineEmits<{
  (e: 'update:modelValue', value: boolean): void
  (e: 'submit', action: 'pass' | 'reject', opinion: string): void
}>()

const opinion = ref('')

watch(
  () => props.modelValue,
  (open) => {
    if (open) opinion.value = ''
  }
)

function close() {
  emit('update:modelValue', false)
}

function submit(action: 'pass' | 'reject') {
  if (props.loading) return
  const text = opinion.value.trim()
  if (!text) {
    showToast('请填写审批意见')
    return
  }
  emit('submit', action, text)
}
</script>

<style scoped lang="scss">
.approve-sheet {
  display: flex;
  flex-direction: column;
  color: var(--edop-text-on-dark);
}

.sheet-head {
  display: flex;
  flex: none;
  align-items: flex-start;
  justify-content: space-between;
  gap: var(--edop-space-12);
  padding: 8px var(--edop-page-x) 10px;
}

.sheet-titles {
  min-width: 0;
}

.sheet-title {
  margin: 0;
  font-size: var(--edop-font-size-16);
  font-weight: 600;
}

.sheet-sub {
  margin: 3px 0 0;
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
}

.sheet-close {
  display: flex;
  flex: none;
  align-items: center;
  justify-content: center;
  width: 28px;
  height: 28px;
  padding: 0;
  color: var(--edop-text-on-dark-2);
  background: var(--edop-dark-surface);
  border: 1px solid var(--edop-dark-border);
  border-radius: var(--edop-radius-circle);
}

.sheet-body {
  flex: 1;
  padding: 6px var(--edop-space-16) 4px;
  overflow-y: auto;
}

.opinion-label {
  display: block;
  margin-bottom: 8px;
  font-size: var(--edop-font-size-12);
  color: var(--edop-text-on-dark-3);
}

.opinion-label i {
  margin-left: 2px;
  font-style: normal;
  color: var(--edop-color-danger);
}

.sheet-body textarea {
  width: 100%;
  padding: 10px 12px;
  font-family: inherit;
  font-size: var(--edop-font-size-12);
  line-height: 1.5;
  color: var(--edop-text-on-dark);
  background: rgba(255, 255, 255, 0.05);
  border: 1px solid var(--edop-dark-border);
  border-radius: var(--edop-radius-8);
  outline: none;
  resize: none;
}

.opinion-hint {
  margin: 6px 0 0;
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

.sheet-foot {
  display: flex;
  flex: none;
  justify-content: center;
  gap: var(--edop-space-12);
  padding: 10px var(--edop-space-16) calc(var(--edop-safe-area-bottom) + 10px);
  border-top: 1px solid var(--edop-dark-border-weak);
}

/* 弹层按钮由公共类 edop-btn--md/-ghost/-reject/-success 提供，成组居中 */
</style>
