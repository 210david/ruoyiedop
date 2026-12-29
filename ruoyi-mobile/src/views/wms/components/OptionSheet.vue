<template>
  <van-popup
    :show="modelValue"
    position="bottom"
    round
    class="wms-sheet-popup"
    :style="{ maxHeight: '82vh' }"
    @update:show="(v: boolean) => emit('update:modelValue', v)"
  >
    <div class="option-sheet">
      <div class="sheet-head">
        <div>
          <h3 class="sheet-title">{{ title }}</h3>
          <p class="sheet-sub">{{ options.length ? `共 ${options.length} 项` : '请选择' }}</p>
        </div>
        <button type="button" class="sheet-close edop-icon-btn edop-icon-btn--sm" @click="emit('update:modelValue', false)">
          <van-icon name="cross" size="16" />
        </button>
      </div>

      <div v-if="searchable" class="sheet-search">
        <van-icon name="search" size="15" />
        <input
          :value="keyword"
          type="search"
          :placeholder="searchPlaceholder"
          @input="onInput"
        />
        <button v-if="keyword" type="button" class="search-clear" @click="clearKeyword">
          <van-icon name="clear" size="13" />
        </button>
      </div>

      <div class="sheet-body">
        <AppState v-if="loading" type="loading" text="加载数据" />
        <template v-else>
          <button
            v-for="item in options"
            :key="item.id"
            type="button"
            class="option-row"
            :class="{ active: String(item.id) === String(selectedId) }"
            @click="choose(item)"
          >
            <span class="option-main">
              <span class="option-title">{{ item.title }}</span>
              <span v-if="item.subtitle" class="option-sub">{{ item.subtitle }}</span>
            </span>
            <span class="option-side">
              <span v-if="item.extra" class="option-extra">{{ item.extra }}</span>
              <van-icon
                v-if="String(item.id) === String(selectedId)"
                name="success"
                size="15"
              />
            </span>
          </button>
          <p v-if="!options.length" class="option-empty">{{ emptyText }}</p>
        </template>
      </div>
    </div>
  </van-popup>
</template>

<script setup lang="ts">
import { ref } from 'vue'
import AppState from '@/components/base/AppState.vue'
import type { SheetOption } from '../dict'

withDefaults(
  defineProps<{
    modelValue: boolean
    title: string
    options: SheetOption[]
    searchable?: boolean
    searchPlaceholder?: string
    loading?: boolean
    emptyText?: string
    selectedId?: number | string | null
  }>(),
  {
    searchable: false,
    searchPlaceholder: '输入关键字搜索',
    loading: false,
    emptyText: '暂无可选数据',
    selectedId: null
  }
)

const emit = defineEmits<{
  (e: 'update:modelValue', value: boolean): void
  (e: 'search', keyword: string): void
  (e: 'select', option: SheetOption): void
}>()

const keyword = ref('')

let timer: number | undefined
function onInput(event: Event) {
  keyword.value = (event.target as HTMLInputElement).value
  window.clearTimeout(timer)
  timer = window.setTimeout(() => emit('search', keyword.value.trim()), 300)
}

function clearKeyword() {
  keyword.value = ''
  emit('search', '')
}

function choose(item: SheetOption) {
  emit('select', item)
  emit('update:modelValue', false)
}
</script>

<style scoped lang="scss">
/* 曜石对齐：surface 卡面 + --edop-border 边框 + 14px 圆角 + 选中态 primary-lift */
.option-sheet {
  display: flex;
  flex-direction: column;
  max-height: 82vh;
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

/* 关闭按钮样式由公共类 edop-icon-btn--sm 提供 */

/* 搜索行：白 .04 底 + --edop-border + 10px 圆角，聚焦 --edop-color-primary-line */
.sheet-search {
  display: flex;
  flex: none;
  align-items: center;
  gap: var(--edop-card-gap);
  margin: 8px var(--edop-space-12) 4px;
  height: 36px;
  padding: 0 var(--edop-space-12);
  color: var(--edop-text-3);
  background: rgba(255, 255, 255, 0.04);
  border: 1px solid var(--edop-border);
  border-radius: 10px;
  transition: border-color var(--edop-duration) var(--edop-ease);
}

.sheet-search:focus-within {
  border-color: var(--edop-color-primary-line);
}

.sheet-search input {
  flex: 1;
  min-width: 0;
  height: 100%;
  padding: 0;
  font-family: inherit;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-1);
  background: transparent;
  border: none;
  outline: none;
}

.sheet-search input::placeholder {
  color: var(--edop-text-4);
}

.search-clear {
  display: flex;
  flex: none;
  align-items: center;
  padding: 0;
  color: var(--edop-text-3);
  background: none;
  border: none;
}

.sheet-body {
  flex: 1;
  padding: 0 var(--edop-space-12) calc(var(--edop-safe-area-bottom) + 12px);
  overflow-y: auto;
}

.option-row {
  display: flex;
  align-items: center;
  gap: var(--edop-space-12);
  width: 100%;
  padding: 11px 0;
  font-family: inherit;
  text-align: left;
  background: none;
  border: none;
  border-bottom: 1px solid var(--edop-dark-border-weak);
}

.option-row:active {
  background: rgba(255, 255, 255, 0.035);
}

.option-row.active {
  color: var(--edop-color-primary-lift);
}

.option-main {
  display: flex;
  flex: 1;
  flex-direction: column;
  gap: 3px;
  min-width: 0;
}

.option-title {
  overflow: hidden;
  font-size: 13px;
  font-weight: 500;
  color: var(--edop-text-1);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.option-row.active .option-title {
  color: var(--edop-color-primary-lift);
}

.option-sub {
  overflow: hidden;
  font-size: 10px;
  color: var(--edop-text-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.option-side {
  display: flex;
  flex: none;
  align-items: center;
  gap: 6px;
  color: var(--edop-color-primary-lift);
}

.option-extra {
  font-size: 10px;
  color: var(--edop-text-3);
}

.option-empty {
  margin: 30px 0;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
  text-align: center;
}
</style>
