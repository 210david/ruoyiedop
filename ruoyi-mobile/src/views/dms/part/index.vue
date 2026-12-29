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
      <!-- 出库类型汇总（设计稿 dms-part-v1 .stat3：工单领用/调拨/报废/盘点调整） -->
      <section class="edop-panel stat3-card">
        <div class="stat3">
          <button
            v-for="item in stat3Items"
            :key="item.value"
            type="button"
            class="stat3-i"
            :class="{ on: targetType === item.value }"
            @click="changeType(item.value)"
          >
            <span class="stat3-n" :class="item.tone">{{ item.count }}</span>
            <span class="stat3-l">{{ item.label }}</span>
          </button>
        </div>
      </section>

      <!-- 出库类型 chips（带计数，对齐 dms-part-v1） -->
      <div class="wms-chips po-chips">
        <button
          type="button"
          class="wms-chip"
          :class="{ active: !targetType }"
          @click="changeType('')"
        >
          全部
          <b class="chip-count wms-mono">{{ totalCount }}</b>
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
          <b v-if="Number(moveTypeCounts[code]) > 0" class="chip-count wms-mono">
            {{ Number(moveTypeCounts[code]) || 0 }}
          </b>
        </button>
      </div>

      <div class="wms-search">
        <van-icon name="search" size="15" />
        <input
          v-model="keyword"
          type="search"
          placeholder="搜索单据号 / 备件编号 / 名称"
          @keyup.enter="applySearch"
          @search="applySearch"
        />
        <button v-if="keyword" type="button" class="wms-search-clear" @click="clearSearch">
          <van-icon name="clear" size="14" />
        </button>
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
            <b class="chip-count wms-mono">{{ Number(moveTypeCounts[code]) || 0 }}</b>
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
                <span class="po-foot-left">
                  {{ row.receiver || '—' }}
                  <template v-if="row.supplierOrDept"> · {{ row.supplierOrDept }}</template>
                </span>
                <span class="sp" />
                <span class="po-foot-ref wms-mono">{{ footRight(row) }}</span>
              </span>
            </button>
          </div>
        </van-list>

        <AppState v-if="!rows.length && (loading || !loaded)" type="loading" text="加载出库记录" />
        <AppState v-else-if="!rows.length && error" type="error" :text="errorText" @retry="retry" />
        <AppState v-else-if="!rows.length && loaded" type="empty" text="暂无出库记录" />
      </van-pull-refresh>
    </div>

    <button type="button" class="create-fab edop-btn edop-btn--lg edop-btn--primary" @click="router.push('/dms/part/create')">
      <van-icon name="plus" size="16" />
      新增出库
    </button>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { useRouter } from 'vue-router'
import PageHeader from '@/components/base/PageHeader.vue'
import AppState from '@/components/base/AppState.vue'
import { getPartOutTypeSummary, listPartOuts, type PartOutRecord } from '@/api/dms'
import { usePagedList } from '@/composables/usePagedList'
import { useKeywordSearch } from '@/composables/useKeywordSearch'
import type { Tone } from '@/mock/workbench'
import { dictOf, partOutTypeMap } from '../dict'

/* 设计稿 dms-part-v1 状态标签配色（danger #E48375 / warning #DDA65C / success #5DBB8A / primary-lift #8CB6F0，底 14%） */
const TAG_TONE_STYLE: Record<Tone, { color: string; background: string }> = {
  primary: { color: 'var(--edop-color-primary-lift)', background: 'rgba(110, 159, 232, 0.14)' },
  success: { color: 'var(--edop-color-success)', background: 'rgba(93, 187, 138, 0.14)' },
  warning: { color: 'var(--edop-color-warning)', background: 'rgba(221, 166, 92, 0.14)' },
  danger: { color: 'var(--edop-color-danger)', background: 'rgba(228, 131, 117, 0.14)' },
  neutral: { color: 'var(--edop-text-2)', background: 'rgba(255, 255, 255, 0.08)' }
}

const router = useRouter()
const { keyword, search, sync: syncSearch, clear: clearSearch } = useKeywordSearch({
  onSearch: () => reload()
})

function applySearch() {
  search()
}

const targetType = ref('')
const showFilter = ref(false)

/* 出库类型汇总（stat3：计数可点筛选，2026-12-21） */
const moveTypeCounts = ref<Record<string, number>>({})

const stat3Items = computed(() =>
  Object.entries(partOutTypeMap).map(([value, meta]) => ({
    value,
    label: meta.label,
    tone: value === '1' ? 'p' : value === '3' ? 'd' : '',
    count: Number(moveTypeCounts.value[value]) || 0
  }))
)

const totalCount = computed(() =>
  Object.values(moveTypeCounts.value).reduce((sum, count) => sum + (Number(count) || 0), 0)
)

/** 卡底右侧：关联工单号 / 核销原因 / 操作时间 */
function footRight(row: PartOutRecord) {
  if (row.refNo) return `关联 ${row.refNo}`
  if (row.remark) return row.remark
  return row.operateDate || row.createTime?.slice(0, 10) || '—'
}

function loadStat3() {
  getPartOutTypeSummary()
    .then((res) => {
      moveTypeCounts.value = res.data || {}
    })
    .catch(() => {
      // 汇总失败不影响列表
    })
}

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

function changeType(code: string) {
  showFilter.value = false
  if (targetType.value === code) return
  targetType.value = code
  syncSearch()
  reload()
}

function tagStyle(meta: { tone: Tone }) {
  return TAG_TONE_STYLE[meta.tone]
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
  loadStat3()
})
</script>

<style scoped lang="scss">
.wms-search {
  margin-bottom: var(--edop-card-gap);
}

/* 类型 chips（对齐 dms-part-v1：26px 方角 chip，带计数） */
.po-chips .wms-chip {
  display: inline-flex;
  align-items: center;
  height: 26px;
  padding: 0 9px;
  gap: 3px;
  font-size: var(--edop-font-sm);
  line-height: 1;
  color: var(--edop-text-2);
  background: rgba(255, 255, 255, 0.05);
  border: 1px solid var(--edop-border-weak);
  border-radius: var(--edop-radius-8);
}

.po-chips .wms-chip.active {
  color: #fff;
  background: rgba(110, 159, 232, 0.18);
  border-color: rgba(110, 159, 232, 0.34);
}

.chip-count {
  margin-left: 3px;
  font-size: 10px;
  opacity: 0.58;
}

.po-chips .wms-chip.active .chip-count {
  color: var(--edop-color-primary-lift);
  opacity: 1;
}

.po-foot-left {
  overflow: hidden;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.po-foot-ref {
  flex: none;
  max-width: 52%;
  overflow: hidden;
  color: var(--edop-text-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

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
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);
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
  bottom: calc(var(--edop-safe-area-bottom) + 18px);
  z-index: 30;
  display: inline-flex;
  align-items: center;
  gap: 5px;
  height: 38px;
  padding: 0 15px;
  font-size: 14px;
  border-radius: 999px;
  box-shadow: 0 8px 22px rgba(110, 159, 232, 0.252);
}

/* 出库类型汇总（设计稿 .stat3：工单领用/调拨/报废/盘点调整） */
.stat3-card {
  overflow: hidden;
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-card);
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);
}

.stat3 {
  display: flex;
  padding: 9px 0;
}

.stat3-i {
  position: relative;
  display: flex;
  flex: 1;
  flex-direction: column;
  align-items: center;
  gap: 1px;
  padding: 0;
  background: none;
  border: none;
  font-family: inherit;
  cursor: pointer;
}

.stat3-i + .stat3-i::before {
  content: '';
  position: absolute;
  top: 50%;
  left: 0;
  width: 1px;
  height: 24px;
  background: rgba(255, 255, 255, 0.1);
  transform: translateY(-50%);
}

.stat3-i.on .stat3-l {
  color: var(--edop-color-primary-lift);
}

.stat3-i:active {
  opacity: 0.7;
}

.stat3-n {
  font-size: 17px;
  font-weight: 600;
  line-height: 1.2;
  color: var(--edop-text-on-dark);
  font-variant-numeric: tabular-nums;
}

.stat3-n.p {
  color: var(--edop-color-primary-lift);
}

.stat3-n.d {
  color: var(--edop-color-danger);
}

.stat3-l {
  font-size: 10px;
  color: var(--edop-text-3);
  line-height: 1.2;
  white-space: nowrap;
}
</style>
