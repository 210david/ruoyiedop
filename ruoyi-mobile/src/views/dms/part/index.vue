<template>
  <div class="wms-page edop-dark-page">
    <PageHeader title="备件出库" subtitle="领用 · 调拨 · 报废" fallback="/dms">
      <template #extra>
        <button type="button" class="wms-filter-btn" :class="{ active: showFilter }" @click="showFilter = !showFilter">
          <van-icon name="filter-o" size="14" />
          筛选
        </button>
      </template>
    </PageHeader>

    <div class="wms-content">
      <div class="wms-search">
        <van-icon name="search" size="15" />
        <input v-model="keyword" type="search" placeholder="搜索单据号 / 备件编号 / 名称" @keydown.enter="reload" />
      </div>

      <div v-if="showFilter" class="wms-filter-panel">
        <div class="filter-label">出库类型</div>
        <div class="wms-chips">
          <button type="button" class="wms-chip" :class="{ active: !targetType }" @click="changeType('')">
            全部
          </button>
          <button
            v-for="(meta, code) in partOutTypeMap"
            :key="code"
            type="button"
            class="wms-chip"
            :class="{ active: targetType === code }"
            @click="changeType(code)"
          >
            {{ meta.label }}
          </button>
        </div>
      </div>

      <van-pull-refresh v-model="refreshing" @refresh="refresh">
        <van-list
          v-model:loading="loading"
          :finished="finished"
          :immediate-check="false"
          :finished-text="rows.length ? '没有更多了' : ''"
          @load="load"
        >
          <div class="wms-list">
            <button
              v-for="row in rows"
              :key="row.recordId"
              type="button"
              class="po"
              @click="router.push(`/dms/part/${row.recordId}`)"
            >
              <span class="po-top">
                <span class="po-no wms-mono">{{ row.documentCode || `出库单 #${row.recordId}` }}</span>
                <span class="wms-tag" :style="tagStyle(dictOf(partOutTypeMap, row.targetType))">
                  {{ dictOf(partOutTypeMap, row.targetType).label }}
                </span>
              </span>
              <span class="po-body">
                <span class="po-main">
                  <span class="po-name">{{ row.partName || '—' }}</span>
                  <span class="po-code wms-mono">
                    {{ row.partCode || '—' }}
                    <template v-if="row.warehouseName"> · {{ row.warehouseName }}</template>
                  </span>
                </span>
                <span class="po-qty">
                  <b class="wms-mono">{{ formatQty(row.quantity) }}</b>
                  <i v-if="unitLabel(row.unit)">{{ unitLabel(row.unit) }}</i>
                </span>
              </span>
              <span class="po-foot">
                <span>
                  {{ row.receiver || '—' }}
                  <template v-if="row.supplierOrDept"> · {{ row.supplierOrDept }}</template>
                </span>
                <span class="sp" />
                <span class="wms-mono">{{ row.operateDate || row.createTime?.slice(0, 10) || '—' }}</span>
              </span>
            </button>
          </div>
        </van-list>

        <AppState v-if="!rows.length && (loading || !loaded)" type="loading" text="加载出库记录" />
        <AppState v-else-if="!rows.length && error" type="error" :text="errorText" @retry="retry" />
        <AppState v-else-if="!rows.length && loaded" type="empty" text="暂无出库记录" />
      </van-pull-refresh>
    </div>

    <button type="button" class="create-fab edop-btn edop-btn--lg" @click="router.push('/dms/part/create')">
      <van-icon name="plus" size="16" />
      新增出库
    </button>
  </div>
</template>

<script setup lang="ts">
import { onMounted, ref, watch } from 'vue'
import { useRouter } from 'vue-router'
import PageHeader from '@/components/base/PageHeader.vue'
import AppState from '@/components/base/AppState.vue'
import { listPartOuts, type PartOutRecord } from '@/api/dms'
import { usePagedList } from '@/composables/usePagedList'
import { tonePalette } from '@/utils/tone'
import type { Tone } from '@/mock/workbench'
import { dictOf, partOutTypeMap } from '../dict'

const router = useRouter()
const keyword = ref('')
const targetType = ref('')
const showFilter = ref(false)

const { rows, loading, finished, refreshing, error, errorText, loaded, load, refresh, reload, retry } =
  usePagedList<PartOutRecord>({
    errorFallback: '出库记录加载失败，请稍后重试',
    fetch: (query) =>
      listPartOuts({
        ...query,
        partName: keyword.value.trim() || undefined,
        targetType: targetType.value || undefined
      })
  })

watch([keyword, targetType], () => reload())

function changeType(code: string) {
  targetType.value = code
  showFilter.value = false
}

function tagStyle(meta: { tone: Tone }) {
  return { color: tonePalette[meta.tone].color, background: tonePalette[meta.tone].bg }
}

function formatQty(value?: number | string) {
  if (value == null || value === '') return '—'
  const num = Number(value)
  return Number.isFinite(num) ? String(num) : String(value)
}

/** 单位与 wms_unit 字典对齐，未知值原样展示 */
function unitLabel(unit?: string) {
  return unit || ''
}

onMounted(() => {
  reload()
})
</script>

<style scoped lang="scss">
.wms-search {
  margin-bottom: var(--edop-card-gap);
}

/* 类型 chips（对齐 dms-part-v1：26px 方角 chip） */
.wms-filter-panel .wms-chip {
  height: 26px;
  padding: 0 9px;
  font-size: var(--edop-font-sm);
  line-height: 26px;
  color: var(--edop-text-2);
  background: rgba(255, 255, 255, 0.05);
  border: 1px solid transparent;
  border-radius: var(--edop-radius-8);
}

.wms-filter-panel .wms-chip.active {
  color: #fff;
  background: var(--edop-color-primary-soft);
  border-color: var(--edop-color-primary-line);
}

/* 出库单卡（对齐 dms-part-v1：单号 + 类型 / 名称 + 数量主视觉 / 领用人 + 日期） */
.po {
  position: relative;
  display: flex;
  flex-direction: column;
  width: 100%;
  padding: 8px var(--edop-card-pad) 7px;
  font-family: inherit;
  text-align: left;
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-card);
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.06);
  overflow: hidden;
  transition: background var(--edop-duration) var(--edop-ease);
}

.po:active {
  background: var(--edop-surface-2);
}

.po-top {
  display: flex;
  align-items: center;
  gap: var(--edop-card-gap);
}

.po-no {
  flex: 1;
  min-width: 0;
  overflow: hidden;
  font-size: var(--edop-font-sm);
  font-weight: 500;
  color: var(--edop-text-2);
  letter-spacing: 0.2px;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.po .wms-tag {
  height: 18px;
  padding: 0 5px;
  font-size: var(--edop-font-xs);
  line-height: 18px;
  border-radius: 5px;
}

.po-body {
  display: flex;
  align-items: flex-end;
  gap: var(--edop-space-8);
  margin-top: 3px;
}

.po-main {
  flex: 1;
  min-width: 0;
}

.po-name {
  display: block;
  overflow: hidden;
  font-size: var(--edop-font-md);
  font-weight: 500;
  line-height: 1.3;
  color: #fff;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.po-code {
  display: block;
  margin-top: 1px;
  overflow: hidden;
  font-size: var(--edop-font-xs);
  color: var(--edop-text-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.po-qty {
  flex: none;
  text-align: right;
  line-height: 1.2;
}

.po-qty b {
  font-size: 19px;
  font-weight: 600;
  color: #fff;
}

.po-qty i {
  margin-left: 1px;
  font-size: var(--edop-font-xs);
  font-style: normal;
  color: var(--edop-text-3);
}

.po-foot {
  display: flex;
  align-items: center;
  gap: var(--edop-card-gap);
  margin-top: var(--edop-card-gap);
  padding-top: var(--edop-card-gap);
  font-size: var(--edop-font-xs);
  color: var(--edop-text-3);
  border-top: 1px solid var(--edop-dark-border-weak);
}

.po-foot .sp {
  flex: 1;
}

.create-fab {
  position: fixed;
  right: 14px;
  bottom: calc(var(--edop-safe-area-bottom) + 16px);
  z-index: 30;
  display: inline-flex;
  align-items: center;
  gap: 5px;
  border-radius: 999px;
  box-shadow: 0 8px 22px rgba(64, 158, 255, 0.36);
}
</style>
