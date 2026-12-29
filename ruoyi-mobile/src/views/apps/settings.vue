<template>
  <div class="wms-page edop-dark-page">
    <PageHeader title="常用应用设置" subtitle="勾选常用应用并调整排序" fallback="/home" />

    <div class="wms-content">
      <div class="mode-row edop-panel">
        <div class="mode-head">
          <span class="g-bar"></span>
          <div class="mode-text">
            <p class="mode-title">排序方式</p>
            <p class="mode-desc">
              {{ favoritesStore.orderMode === 'freq' ? '按使用频次自动排序' : '手动排序：在列表中长按拖动调整顺序' }}
            </p>
          </div>
        </div>
        <div class="mode-switch">
          <button
            type="button"
            class="mode-btn"
            :class="{ active: favoritesStore.orderMode === 'freq' }"
            @click="favoritesStore.setOrderMode('freq')"
          >
            频次优先
          </button>
          <button
            type="button"
            class="mode-btn"
            :class="{ active: favoritesStore.orderMode === 'manual' }"
            @click="favoritesStore.setOrderMode('manual')"
          >
            手动排序
          </button>
        </div>
      </div>

      <div ref="appListRef" class="app-list edop-panel">
        <div class="list-head">
          <span class="g-bar"></span>
          <span class="list-title">常用应用</span>
          <span class="list-count">已选 {{ favoritesStore.favoriteKeys.length }} 个</span>
        </div>
        <p class="list-hint">
          {{ manualMode ? '长按拖动调整顺序' : '频次优先自动排序' }} · 点击星标加入/移除
        </p>
        <div
          v-for="app in displayList"
          :key="app.key"
          class="app-row"
          :class="{ fav: favoritesStore.isFavorite(app.key) }"
          :data-key="app.key"
        >
          <span class="app-icon">
            <van-icon :name="app.icon" size="18" />
          </span>
          <span class="app-main">
            <span class="app-name">{{ app.name }}</span>
            <span class="app-meta">
              {{ app.desc }}
              <template v-if="favoritesStore.freq[app.key]">
                · 已用 {{ favoritesStore.freq[app.key] }} 次
              </template>
            </span>
          </span>
          <button
            type="button"
            class="star-btn edop-icon-btn edop-icon-btn--md"
            :class="{ active: favoritesStore.isFavorite(app.key) }"
            :aria-label="favoritesStore.isFavorite(app.key) ? '移除常用' : '加入常用'"
            @click="favoritesStore.toggleFavorite(app.key)"
          >
            <van-icon :name="favoritesStore.isFavorite(app.key) ? 'star' : 'star-o'" size="18" />
          </button>
        </div>
      </div>

      <p class="scope-note">配置保存在本机浏览器，仅影响「首页 · 常用应用」展示</p>
    </div>
  </div>
</template>

<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, ref, watch } from 'vue'
import type Sortable from 'sortablejs'
import PageHeader from '@/components/base/PageHeader.vue'
import useFavoritesStore from '@/store/modules/favorites'
import useAppModulesStore from '@/store/modules/appModules'
import { favoriteCandidateApps, findApp } from '@/config/apps'

const favoritesStore = useFavoritesStore()
const appModulesStore = useAppModulesStore()

const manualMode = computed(() => favoritesStore.orderMode === 'manual')

/* ==================== 长按拖动排序（与首页待办编辑弹层同一套交互） ==================== */

const appListRef = ref<HTMLElement | null>(null)
let sortableInstance: Sortable | null = null
/** 拖动前容器子元素顺序（排除 Sortable 幻影节点），松手后用于恢复 DOM */
let preChildren: Element[] = []

async function setupSortable() {
  if (!appListRef.value) return
  const SortableCtor = (await import('sortablejs')).default
  sortableInstance?.destroy()
  sortableInstance = SortableCtor.create(appListRef.value, {
    animation: 160,
    // 触摸长按 250ms 进入拖动，抬起落位；鼠标按下移动即拖
    delay: 250,
    delayOnTouchOnly: true,
    // 长按等待期的抖动容差（Sortable 默认 = devicePixelRatio ≈ 2px，真机手指微抖即取消，
    // 表现为「有时完全拖不动」）：8px 内不取消，快速滑动（滚动意图）仍正常让路
    touchStartThreshold: 8,
    // 拖动启动后的移动阈值（混合输入保护）
    fallbackTolerance: 6,
    forceFallback: true,
    fallbackClass: 'drag-clone',
    chosenClass: 'drag-chosen',
    ghostClass: 'drag-ghost',
    // 仅收藏项参与排序；星标点击不触发拖动
    draggable: '.app-row.fav',
    filter: '.star-btn',
    preventOnFilter: false,
    onStart(evt) {
      // 记录拖动前容器子元素顺序（Sortable 的 cloneEl 此时可能已插入，一并排除）
      const { from } = evt
      preChildren = [...from.children].filter(
        (el) => !el.classList.contains('sortable-clone') && !el.classList.contains('drag-clone')
      )
    },
    onEnd(evt) {
      const { from } = evt
      // 新顺序直接读 DOM 的 data-key：Sortable 的 oldIndex/newIndex 按容器全部子元素
      // 计算（含提示行等非拖拽元素），不能直接用；幻影节点一并排除
      const postKeys = [
        ...from.querySelectorAll('.app-row.fav:not(.sortable-clone):not(.drag-clone)')
      ]
        .map((el) => (el as HTMLElement).dataset.key ?? '')
        .filter(Boolean)
      // 容器恢复到拖动前顺序，再由 Vue 按数组重渲染，避免与 diff 冲突
      preChildren.forEach((el) => from.appendChild(el))
      // 去重 + 当前收藏兜底补齐，最后写入手动顺序
      const seen = new Set<string>()
      const ordered: string[] = []
      postKeys.forEach((key) => {
        if (!seen.has(key) && favoritesStore.favoriteKeys.includes(key)) {
          seen.add(key)
          ordered.push(key)
        }
      })
      favoritesStore.favoriteKeys.forEach((key) => {
        if (!seen.has(key)) ordered.push(key)
      })
      if (ordered.join('|') !== favoritesStore.sortedFavoriteKeys.join('|')) {
        favoritesStore.setManualOrder(ordered)
      }
    }
  })
  sortableInstance.option('disabled', !manualMode.value)
}

function teardownSortable() {
  sortableInstance?.destroy()
  sortableInstance = null
}

watch(manualMode, (manual) => {
  sortableInstance?.option('disabled', !manual)
})

onMounted(setupSortable)
onBeforeUnmount(teardownSortable)

/** 手动模式：先按手动顺序展示收藏项，再列其余一级模块供勾选（候选池仅一级模块） */
const displayList = computed(() => {
  const favorites = favoritesStore.sortedFavoriteKeys
    .map((key) => findApp(key))
    .filter((app): app is NonNullable<typeof app> => !!app)
    .filter((app) => appModulesStore.isAppEnabled(app.key))
  const rest = favoriteCandidateApps
    .filter((app) => !favoritesStore.isFavorite(app.key))
    .filter((app) => appModulesStore.isAppEnabled(app.key))
  return [...favorites, ...rest]
})
</script>

<style scoped lang="scss">
/* 3×14 主色竖条（对齐设计稿 .g-bar） */
.g-bar {
  flex: none;
  width: 3px;
  height: 14px;
  border-radius: 2px;
  background: var(--edop-color-primary);
}

.mode-row {
  overflow: hidden;
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: var(--edop-space-12);
  padding: var(--edop-card-pad);
  /* 曜石卡面（覆盖 .edop-panel）：纯色 surface-1 + 14px 圆角 + inset 高光（向 apps-v1 .card 对齐） */
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: 14px;
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);
}

.mode-head {
  display: flex;
  align-items: center;
  gap: var(--edop-space-6);
  min-width: 0;
}

.mode-text {
  min-width: 0;
}

.mode-title {
  margin: 0;
  font-size: var(--edop-font-md);
  font-weight: 500;
  line-height: 1.2;
  color: var(--edop-text-1);
}

.mode-desc {
  margin: 4px 0 0;
  font-size: var(--edop-font-xs);
  line-height: 1.3;
  color: var(--edop-text-3);
}

.mode-switch {
  display: flex;
  flex: none;
  gap: 4px;
  padding: 3px;
  background: var(--edop-dark-surface);
  border: 1px solid var(--edop-dark-border);
  border-radius: var(--edop-radius-8);
}

.mode-btn {
  padding: 6px 10px;
  font-family: inherit;
  font-size: var(--edop-font-size-12);
  color: var(--edop-text-2);
  background: none;
  border: none;
  border-radius: 6px;
  transition: background var(--edop-duration) var(--edop-ease);
}

.mode-btn.active {
  color: var(--edop-color-primary-lift);
  background: var(--edop-color-primary-soft);
}

/* 卡头：g-bar + 标题 + 右侧计数，通栏底部分隔线（对齐设计稿 .card-head） */
.list-head {
  display: flex;
  align-items: center;
  gap: var(--edop-space-6);
  padding: 8px var(--edop-card-pad);
  border-bottom: 1px solid rgba(255, 255, 255, 0.1);
}

.list-title {
  font-size: var(--edop-font-md);
  font-weight: 500;
  line-height: 1.2;
  color: var(--edop-text-1);
}

.list-count {
  margin-left: auto;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
  font-variant-numeric: tabular-nums;
}

.list-hint {
  margin: 0;
  padding: 6px var(--edop-card-pad) 2px;
  font-size: var(--edop-font-xs);
  color: var(--edop-text-3);
}

.app-list {
  overflow: hidden;
  padding-bottom: var(--edop-card-gap);
  /* 曜石卡面（覆盖 .edop-panel）：与上方「排序方式」卡同卡面 */
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: 14px;
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);
}

/* 44px 行高 + ::before 内缩分隔线（对齐设计稿 .info-row） */
.app-row {
  position: relative;
  display: flex;
  align-items: center;
  gap: var(--edop-space-10);
  height: 44px;
  padding: 0 var(--edop-card-pad);
}

.app-row + .app-row::before {
  content: '';
  position: absolute;
  top: 0;
  left: var(--edop-card-pad);
  right: var(--edop-card-pad);
  height: 1px;
  background: var(--edop-dark-border-weak);
}

/* 图标槽：40px 主色软底 + 同色描边（对齐设计稿统一主色图标语言） */
.app-icon {
  display: grid;
  flex: none;
  place-items: center;
  width: 40px;
  height: 40px;
  color: var(--edop-color-primary-lift);
  background: var(--edop-color-primary-soft);
  border: 1px solid var(--edop-color-primary-line);
  border-radius: var(--edop-radius-inner);
}

.app-main {
  display: flex;
  flex: 1;
  flex-direction: column;
  gap: 2px;
  min-width: 0;
}

.app-name {
  overflow: hidden;
  font-size: var(--edop-font-size-13);
  font-weight: 500;
  line-height: 1.2;
  color: var(--edop-text-1);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.app-meta {
  overflow: hidden;
  font-size: var(--edop-font-xs);
  line-height: 1.2;
  color: var(--edop-text-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

/* 拖拽排序反馈（与首页编辑弹层同一套） */
.app-row {
  touch-action: manipulation;
  /* 长按拖动：抑制系统文本选择/长按菜单打断 */
  -webkit-user-select: none;
  user-select: none;
  -webkit-touch-callout: none;
}

.app-row.drag-chosen {
  background: var(--edop-color-primary-soft);
}

.app-row.drag-clone {
  z-index: 10;
  pointer-events: none;
  background: var(--edop-surface-2);
  border-radius: var(--edop-radius-10);
  box-shadow: 0 10px 26px rgba(0, 0, 0, 0.55);
}

.app-row.drag-ghost {
  opacity: 0.4;
  background: rgba(110, 159, 232, 0.06);
}

.star-btn.active {
  color: #dda65c;
}

.scope-note {
  margin: var(--edop-space-8) 0 0;
  font-size: var(--edop-font-xs);
  color: var(--edop-text-on-dark-4);
  text-align: center;
}
</style>
