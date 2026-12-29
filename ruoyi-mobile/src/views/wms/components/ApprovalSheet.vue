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
/* 曜石对齐：surface 卡面 + --edop-border 边框 + 14px 圆角 + 状态语义色底 14% */
.approve-sheet {
  display: flex;
  flex-direction: column;
  color: var(--edop-text-on-dark);
}

/* 弹层底：纯色 --edop-dark-bg（覆盖全局 .wms-sheet-popup 旧底色） */
.wms-sheet-popup {
  background: var(--edop-dark-bg) !important;
}

.sheet-head {
  display: flex;
  flex: none;
  align-items: flex-start;
  justify-content: space-between;
  gap: var(--edop-space-12);
  padding: 10px var(--edop-space-12) 8px;
  border-bottom: 1px solid rgba(255, 255, 255, 0.1);
}

.sheet-titles {
  min-width: 0;
}

.sheet-title {
  margin: 0;
  font-size: var(--edop-font-md);
  font-weight: 500;
  color: var(--edop-text-1);
}

.sheet-sub {
  margin: 2px 0 0;
  font-size: var(--edop-font-xs);
  color: var(--edop-text-3);
}

/* 关闭按钮：26px、8px 圆角、白 .06 底无边框（同设计稿 sheet-close） */
.sheet-close {
  display: flex;
  flex: none;
  align-items: center;
  justify-content: center;
  width: 26px;
  height: 26px;
  margin-left: auto;
  padding: 0;
  color: var(--edop-text-2);
  background: rgba(255, 255, 255, 0.06);
  border: none;
  border-radius: var(--edop-radius-8);
}

.sheet-body {
  flex: 1;
  padding: 4px var(--edop-space-12) 10px;
  overflow-y: auto;
}

.opinion-label {
  display: block;
  margin-bottom: 8px;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
}

.opinion-label i {
  margin-left: 1px;
  font-style: normal;
  color: var(--edop-color-danger);
}

/* 输入行：surface-2 底 + --edop-border + 11px 内圆角，聚焦 --edop-color-primary-line */
.sheet-body textarea {
  width: 100%;
  padding: 10px 12px;
  font-family: inherit;
  font-size: var(--edop-font-sm);
  line-height: 1.5;
  color: var(--edop-text-1);
  background: var(--edop-surface-2);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-inner);
  outline: none;
  resize: none;
  transition: border-color var(--edop-duration) var(--edop-ease);
}

.sheet-body textarea:focus {
  border-color: var(--edop-color-primary-line);
}

.opinion-hint {
  margin: 6px 0 0;
  font-size: var(--edop-font-xs);
  color: var(--edop-text-4);
}

.sheet-foot {
  display: flex;
  flex: none;
  justify-content: center;
  gap: var(--edop-space-12);
  padding: 10px var(--edop-space-12) calc(var(--edop-safe-area-bottom) + 10px);
  border-top: 1px solid rgba(255, 255, 255, 0.07);
}

/* 驳回按钮：全局 edop-btn--reject 为旧语义色，此处覆盖为曜石 danger 底 14% */
.sheet-btn.edop-btn--reject {
  color: var(--edop-color-danger);
  background: rgba(228, 131, 117, 0.14);
  border-color: rgba(228, 131, 117, 0.42);
}
</style>
