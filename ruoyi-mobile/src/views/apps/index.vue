<template>
  <div class="apps-page edop-dark-page">
    <PageHeader title="应用" subtitle="全部业务应用 · 按分组展示" hide-back>
      <template #extra>
        <button type="button" class="head-fav-link" @click="router.push('/apps/settings')">
          常用设置
        </button>
      </template>
    </PageHeader>

    <div class="apps-content">
      <p class="apps-tip">长按图标拖动排序 · 点击分组标题折叠/展开</p>
      <section v-for="group in displayGroups" :key="group.key" class="group">
        <div class="group-grid edop-panel">
          <button
            type="button"
            class="group-head edop-panel-head"
            :aria-expanded="!collapsed.includes(group.key)"
            @click="toggleGroup(group.key)"
          >
            <div class="group-titles">
              <span class="group-bar" :style="{ background: tonePalette[groupTone(group.key)].color }" />
              <span class="group-title">{{ group.name }}</span>
              <span class="group-count">{{ group.apps.length }} 项</span>
            </div>
            <van-icon
              name="arrow-down"
              size="13"
              class="group-chevron"
              :class="{ collapsed: collapsed.includes(group.key) }"
            />
          </button>
          <div
            v-show="!collapsed.includes(group.key)"
            :ref="(el) => setBodyRef(group.key, el)"
            class="group-body"
          >
            <button
              v-for="app in group.apps"
              :key="app.key"
              type="button"
              class="app-tile"
              :data-key="app.key"
              @click="visit(app)"
            >
              <span class="app-icon">
                <van-icon :name="app.icon" size="24" />
                <span v-if="favoritesStore.isFavorite(app.key)" class="fav-star">
                  <van-icon name="star" size="10" />
                </span>
              </span>
              <span class="app-name">{{ app.name }}</span>
            </button>
          </div>
        </div>
      </section>
    </div>
  </div>
</template>

<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, ref } from 'vue'
import { useRouter } from 'vue-router'
import type Sortable from 'sortablejs'
import PageHeader from '@/components/base/PageHeader.vue'
import useFavoritesStore from '@/store/modules/favorites'
import { appGroups, type AppConfig } from '@/config/apps'
import { tonePalette } from '@/utils/tone'

const router = useRouter()
const favoritesStore = useFavoritesStore()

const groupTones: Record<string, keyof typeof tonePalette> = {
  wms: 'primary',
  dms: 'warning',
  flow: 'success'
}

function groupTone(key: string) {
  return groupTones[key] || 'primary'
}

function visit(app: AppConfig) {
  favoritesStore.recordVisit(app.key)
  router.push(app.path)
}

/* ==================== 折叠与排序的本地持久化 ==================== */

const ORDER_KEY = 'edop-mobile:apps-order'
const COLLAPSED_KEY = 'edop-mobile:apps-collapsed'

function loadJson<T>(key: string, fallback: T): T {
  try {
    const raw = localStorage.getItem(key)
    if (!raw) return fallback
    const parsed = JSON.parse(raw)
    return parsed ?? fallback
  } catch {
    return fallback
  }
}

/** 折叠的分组 key：非法 key 过滤，默认全部展开 */
const collapsed = ref<string[]>(
  loadJson<string[]>(COLLAPSED_KEY, []).filter((key) =>
    appGroups.some((group) => group.key === key)
  )
)

function toggleGroup(key: string) {
  collapsed.value = collapsed.value.includes(key)
    ? collapsed.value.filter((item) => item !== key)
    : [...collapsed.value, key]
  persist()
}

/** 已保存的组内应用顺序（key 列表） */
const savedOrders = ref<Record<string, string[]>>(loadJson<Record<string, string[]>>(ORDER_KEY, {}))

/**
 * 展示顺序 = 已保存顺序（过滤已移除/非法 key）+ 新增应用兜底到末尾。
 * 旧本地配置平滑兼容：不出空位不报错，新增应用自动补齐。
 */
const displayGroups = computed(() =>
  appGroups.map((group) => {
    const saved = (savedOrders.value[group.key] || []).filter((key) =>
      group.apps.some((app) => app.key === key)
    )
    const rest = group.apps.filter((app) => !saved.includes(app.key))
    return {
      ...group,
      apps: [...saved, ...rest.map((app) => app.key)]
        .map((key) => group.apps.find((app) => app.key === key))
        .filter((app): app is AppConfig => !!app)
    }
  })
)

function persist() {
  try {
    localStorage.setItem(ORDER_KEY, JSON.stringify(savedOrders.value))
    localStorage.setItem(COLLAPSED_KEY, JSON.stringify(collapsed.value))
  } catch {
    // 存储不可用时静默
  }
}

/* ==================== 组内应用长按拖动排序（与首页编辑弹层同一套交互） ==================== */

const bodyRefs = new Map<string, HTMLElement>()

function setBodyRef(key: string, el: unknown) {
  if (el) bodyRefs.set(key, el as HTMLElement)
  else bodyRefs.delete(key)
}

const sortableMap = new Map<string, Sortable>()

/** 拖动前容器子元素顺序（排除 Sortable 幻影节点），松手后用于恢复 DOM */
let preChildren: Element[] = []

async function setupSortables() {
  const SortableCtor = (await import('sortablejs')).default
  for (const group of appGroups) {
    const el = bodyRefs.get(group.key)
    if (!el || sortableMap.has(group.key)) continue
    sortableMap.set(
      group.key,
      SortableCtor.create(el, {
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
        onStart(evt) {
          // 记录拖动前容器子元素顺序（Sortable 的 cloneEl 此时可能已插入，一并排除）
          const { from } = evt
          preChildren = [...from.children].filter(
            (el) => !el.classList.contains('sortable-clone') && !el.classList.contains('drag-clone')
          )
        },
        onEnd(evt) {
          const { from } = evt
          // 新顺序直接读 DOM 的 data-key（排除幻影节点），不依赖 Sortable 的索引换算
          const postKeys = [
            ...from.querySelectorAll('.app-tile:not(.sortable-clone):not(.drag-clone)')
          ]
            .map((el) => (el as HTMLElement).dataset.key ?? '')
            .filter(Boolean)
          // 容器恢复到拖动前顺序，再由 Vue 按数组重渲染，避免与 diff 冲突
          preChildren.forEach((el) => from.appendChild(el))
          // 去重 + 当前应用兜底补齐，最后持久化
          const seen = new Set<string>()
          const ordered: string[] = []
          postKeys.forEach((key) => {
            if (!seen.has(key)) {
              seen.add(key)
              ordered.push(key)
            }
          })
          group.apps.forEach((app) => {
            if (!ordered.includes(app.key)) ordered.push(app.key)
          })
          const current = displayGroups.value.find((g) => g.key === group.key)?.apps.map((a) => a.key)
          if (current && ordered.join('|') !== current.join('|')) {
            savedOrders.value = { ...savedOrders.value, [group.key]: ordered }
            persist()
          }
        }
      })
    )
  }
}

function teardownSortables() {
  sortableMap.forEach((instance) => instance.destroy())
  sortableMap.clear()
}

onMounted(setupSortables)
onBeforeUnmount(teardownSortables)
</script>

<style scoped lang="scss">
.apps-page {
  padding-bottom: calc(var(--edop-safe-area-bottom) + 64px);
}

/* 页头右上：常用设置纯文字链接（对齐 apps-v1 设计稿） */
.head-fav-link {
  padding: 2px;
  font-family: inherit;
  font-size: 13px;
  line-height: 1.3;
  color: var(--edop-color-primary-lift);
  background: none;
  border: none;
  cursor: pointer;
}

.head-fav-link:active {
  opacity: 0.72;
}


.apps-content {
  padding: var(--edop-space-10) var(--edop-page-x) 0;
  display: flex;
  flex-direction: column;
  gap: var(--edop-card-gap);
}

.apps-tip {
  margin: 0;
  font-size: var(--edop-font-xs);
  line-height: 1.4;
  color: var(--edop-text-3);
}

/* 分组标题入卡：一个分组 = 一张卡；卡头通栏 + 底部分隔线（对齐设计稿 .card-head） */
.group-head {
  width: 100%;
  padding: 8px var(--edop-card-pad);
  font-family: inherit;
  font-size: inherit;
  text-align: left;
  background: none;
  border: none;
  border-bottom: 1px solid rgba(255, 255, 255, 0.1);
  transition: background var(--edop-duration) var(--edop-ease);
}

.group-head:active {
  background: rgba(255, 255, 255, 0.035);
}

.group-titles {
  display: flex;
  align-items: center;
  gap: 6px;
}

/* 3×14 主色竖条，标组别 */
.group-bar {
  flex: none;
  width: 3px;
  height: 14px;
  border-radius: 2px;
}

.group-title {
  margin: 0;
  font-size: var(--edop-font-md);
  font-weight: 500;
  line-height: 1.2;
  color: var(--edop-text-1);
}

.group-count {
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
  font-variant-numeric: tabular-nums;
}

.group-chevron {
  flex: none;
  margin-left: auto;
  color: var(--edop-text-3);
  transition: transform var(--edop-duration) var(--edop-ease);
}

.group-chevron.collapsed {
  transform: rotate(-90deg);
}

/* 一行 5 格左对齐，不满一行靠左不留洞（对齐设计稿 .grid/.tile） */
.group-body {
  display: flex;
  flex-wrap: wrap;
  padding: var(--edop-card-pad) var(--edop-card-pad) 10px;
}

.app-tile {
  display: flex;
  width: 19.8%;
  flex-direction: column;
  align-items: center;
  gap: 4px;
  min-width: 0;
  padding: 4px 0;
  font-family: inherit;
  background: none;
  border: none;
  touch-action: manipulation;
  /* 长按拖动：抑制系统文本选择/长按菜单打断 */
  -webkit-user-select: none;
  user-select: none;
  -webkit-touch-callout: none;
  transition: transform var(--edop-duration) var(--edop-ease);
}

.app-tile:active {
  transform: scale(0.94);
}

/* 拖拽排序反馈（与首页编辑弹层同一套） */
.app-tile.drag-chosen {
  transform: scale(1.05);
}

.app-tile.drag-clone {
  background: var(--edop-dark-surface);
  border: 1px solid rgba(64, 158, 255, 0.5);
  border-radius: var(--edop-radius-10);
  box-shadow: 0 10px 26px rgba(0, 0, 0, 0.55);
  opacity: 0.95;
  pointer-events: none;
}

.app-tile.drag-ghost {
  opacity: 0.35;
}

/* 宫格图标槽：52px 主色软底 + 同色描边（对齐设计稿 .tile-ico） */
.app-icon {
  position: relative;
  display: grid;
  place-items: center;
  width: 52px;
  height: 52px;
  color: var(--edop-color-primary-lift);
  background: var(--edop-color-primary-soft);
  border: 1px solid var(--edop-color-primary-line);
  border-radius: 14px;
}

/* 收藏徽标：18px、2px 深底描边压住图标槽边缘（对齐设计稿徽标规范） */
.fav-star {
  position: absolute;
  top: -5px;
  right: -6px;
  display: grid;
  place-items: center;
  width: 18px;
  height: 18px;
  color: var(--edop-color-warning);
  background: var(--edop-surface-1);
  border: 2px solid var(--edop-surface-1);
  border-radius: var(--edop-radius-circle);
}

.app-name {
  overflow: hidden;
  max-width: 100%;
  font-size: var(--edop-font-sm);
  line-height: 1.2;
  color: var(--edop-text-1);
  white-space: nowrap;
  text-overflow: ellipsis;
}
</style>
