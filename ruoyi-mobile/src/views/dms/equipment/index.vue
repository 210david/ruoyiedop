<template>
  <div class="wms-page edop-dark-page">
    <PageHeader
      title="设备台账"
      :subtitle="total ? `共 ${total} 台设备` : '按编号或名称检索设备'"
      fallback="/dms"
    >
      <template #extra>
        <button type="button" class="wms-filter-btn" @click="router.push('/dms/scan')">
          <van-icon name="scan" size="14" />
          扫码
        </button>
        <button
          type="button"
          class="wms-filter-btn"
          :class="{ active: showFilter || !!equipmentStatus || !!equipmentLevel }"
          @click="showFilter = !showFilter"
        >
          <van-icon name="filter-o" size="14" />
          筛选
        </button>
      </template>
    </PageHeader>

    <div class="wms-content">
      <!-- 状态分布（设计稿 dms-equipment-v1：5 格数字可点筛选） -->
      <section class="edop-panel dist-card">
        <div class="dist">
          <button
            v-for="item in distItems"
            :key="item.value"
            type="button"
            class="dist-item"
            :class="{ on: equipmentStatus === item.value }"
            @click="changeEquipmentStatus(item.value)"
          >
            <span class="dist-num" :class="item.tone">{{ item.count }}</span>
            <span class="dist-label">{{ item.label }}</span>
          </button>
        </div>
      </section>

      <div class="wms-search">
        <van-icon name="search" size="16" />
        <input
          v-model="keyword"
          type="search"
          :placeholder="mode === 'code' ? '搜索设备编号' : '搜索设备名称'"
          @keyup.enter="applySearch"
          @search="applySearch"
        />
        <button v-if="keyword" type="button" class="wms-search-clear" @click="clearSearch">
          <van-icon name="clear" size="14" />
        </button>
      </div>

      <div class="tool-row">
        <div class="seg">
          <button
            v-for="item in searchModes"
            :key="item.value"
            type="button"
            class="seg-btn"
            :class="{ on: mode === item.value }"
            @click="changeMode(item.value)"
          >
            {{ item.label }}
          </button>
        </div>
        <button
          type="button"
          class="filter-btn"
          :class="{ on: showFilter || !!equipmentStatus || !!equipmentLevel }"
          @click="showFilter = !showFilter"
        >
          <van-icon name="filter-o" size="12" />
          筛选
        </button>
      </div>

      <div v-if="showFilter" class="wms-filter-panel">
        <div class="filter-label">设备状态</div>
        <div class="wms-chips">
          <button
            v-for="chip in statusChips"
            :key="chip.value"
            type="button"
            class="wms-chip"
            :class="{ active: equipmentStatus === chip.value }"
            @click="changeEquipmentStatus(chip.value)"
          >
            {{ chip.label }}
          </button>
        </div>
        <div class="filter-label">设备等级</div>
        <div class="wms-chips">
          <button
            v-for="chip in levelChips"
            :key="chip.value"
            type="button"
            class="wms-chip"
            :class="{ active: equipmentLevel === chip.value }"
            @click="changeEquipmentLevel(chip.value)"
          >
            {{ chip.label }}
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
              :key="row.equipmentId"
              type="button"
              class="equipment-card"
              :class="{
                'is-bad': dictOf(equipmentStatusMap, row.equipmentStatus).tone === 'danger',
                'is-warn': dictOf(equipmentStatusMap, row.equipmentStatus).tone === 'warning'
              }"
              @click="openDetail(row)"
            >
              <span class="eq-top">
                <span class="eq-name">{{ row.equipmentName }}</span>
                <span
                  class="wms-tag"
                  :style="tagStyle(dictOf(equipmentStatusMap, row.equipmentStatus))"
                >
                  {{ dictOf(equipmentStatusMap, row.equipmentStatus).label }}
                </span>
              </span>
              <span class="eq-code-row">
                <span class="eq-code wms-mono">{{ row.equipmentCode }}</span>
                <span
                  v-if="row.equipmentLevel !== undefined && row.equipmentLevel !== null"
                  class="eq-lv"
                  :style="tagStyle(dictOf(equipmentLevelMap, row.equipmentLevel))"
                >
                  {{ dictOf(equipmentLevelMap, row.equipmentLevel).label }}
                </span>
              </span>
              <span class="eq-meta">
                {{ row.categoryName || '未分类' }}
                <template v-if="row.model"> · {{ row.model }}</template>
                <template v-if="row.installLocation"> · {{ row.installLocation }}</template>
              </span>
              <span class="eq-foot">
                <span>{{ row.deptName || '未分配部门' }} · {{ row.responsibleName || '-' }}</span>
                <span class="sp"></span>
                <span v-if="hintOf(row.equipmentId).repairOpenDays > 0" class="eq-alert">
                  <van-icon name="warning-o" size="10" />
                  报修 {{ hintOf(row.equipmentId).repairOpenDays }} 天未闭环
                </span>
                <span
                  v-else-if="
                    (row.equipmentStatus === '3' || row.equipmentStatus === '5') &&
                    hintOf(row.equipmentId).stoppedDays > 0
                  "
                  class="eq-hint"
                >
                  停用 {{ hintOf(row.equipmentId).stoppedDays }} 天 · 待报废评估
                </span>
                <span
                  v-else-if="hintOf(row.equipmentId).lastInspectionDate"
                  class="eq-hint"
                  :class="{ bad: hintOf(row.equipmentId).lastInspectionAbnormal }"
                >
                  点检 {{ hintOf(row.equipmentId).lastInspectionDate }}
                  {{ hintOf(row.equipmentId).lastInspectionAbnormal ? '异常' : '正常' }}
                </span>
                <span v-else-if="hintOf(row.equipmentId).monthInspectionCount > 0" class="eq-hint">
                  本月点检 {{ hintOf(row.equipmentId).monthInspectionCount }} 次
                </span>
              </span>
            </button>
          </div>
        </van-list>

        <AppState
          v-if="!rows.length && (loading || !loaded)"
          type="loading"
          text="加载设备台账"
        />
        <AppState
          v-else-if="!rows.length && error"
          type="error"
          :text="errorText"
          @retry="retry"
        />
        <AppState v-else-if="!rows.length && loaded" type="empty" text="未找到匹配的设备" />
      </van-pull-refresh>
    </div>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, ref, watch } from 'vue'
import { useRouter } from 'vue-router'
import PageHeader from '@/components/base/PageHeader.vue'
import AppState from '@/components/base/AppState.vue'
import {
  getEquipmentCardHints,
  getEquipmentStatusSummary,
  listEquipment,
  type DmsEquipment,
  type EquipmentCardHint
} from '@/api/dms'
import { usePagedList } from '@/composables/usePagedList'
import { useKeywordSearch } from '@/composables/useKeywordSearch'
import type { Tone } from '@/mock/workbench'
import { dictOf, equipmentLevelMap, equipmentStatusMap } from '../dict'

/* 设计稿 dms-equipment-v1 状态标签配色（danger #E48375 / warning #DDA65C / success #5DBB8A / primary-lift #8CB6F0，底 14%） */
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

const mode = ref<'code' | 'name'>('code')
const searchModes = [
  { label: '按编号', value: 'code' as const },
  { label: '按名称', value: 'name' as const }
]

const showFilter = ref(false)
const equipmentStatus = ref('')
const equipmentLevel = ref('')

/* 状态分布（设计稿 dms-equipment-v1：顶部可点筛选） */
const distCounts = ref<Record<string, number>>({})

const distItems = computed(() => {
  const total = Object.values(distCounts.value).reduce((sum, count) => sum + Number(count) || 0, 0)
  return [
    { value: '', label: '全部', tone: '', count: total },
    ...Object.entries(equipmentStatusMap).map(([value, meta]) => ({
      value,
      label: meta.label,
      tone: meta.tone === 'danger' ? 'd' : meta.tone === 'warning' ? 'w' : '',
      count: Number(distCounts.value[value]) || 0
    }))
  ]
})

function loadStatusSummary() {
  getEquipmentStatusSummary()
    .then((res) => {
      distCounts.value = res.data || {}
    })
    .catch(() => {
      // 分布统计失败不影响列表
    })
}

/* 台账卡底提示（报修未闭环/本月点检/最近点检结论），随当前页设备变化刷新 */
const hints = ref<Record<string, EquipmentCardHint>>({})

function hintOf(equipmentId?: number): EquipmentCardHint {
  const key = equipmentId == null ? '' : String(equipmentId)
  return hints.value[key] || {
    repairOpenDays: 0,
    monthInspectionCount: 0,
    lastInspectionDate: null,
    lastInspectionAbnormal: null
  }
}

const statusChips = [
  { label: '全部', value: '' },
  ...Object.entries(equipmentStatusMap).map(([value, meta]) => ({ label: meta.label, value }))
]

const levelChips = [
  { label: '全部', value: '' },
  ...Object.entries(equipmentLevelMap).map(([value, meta]) => ({ label: meta.label, value }))
]

const { rows, total, loading, finished, refreshing, error, errorText, loaded, load, refresh, reload, retry } =
  usePagedList<DmsEquipment>({
    errorFallback: '设备台账加载失败，请稍后重试',
    fetch: (query) => {
      const params: Record<string, string> = {}
      const value = keyword.value.trim()
      if (value) {
        if (mode.value === 'code') params.equipmentCode = value
        else params.equipmentName = value
      }
      if (equipmentStatus.value) params.equipmentStatus = equipmentStatus.value
      if (equipmentLevel.value) params.equipmentLevel = equipmentLevel.value
      return listEquipment({ ...query, ...params })
    }
  })

/* 卡底提示随当前页设备变化刷新（rows 声明后注册，避免 TDZ） */
watch(
  () => rows.value.map((row) => row.equipmentId).join(','),
  (ids) => {
    if (!ids) {
      hints.value = {}
      return
    }
    getEquipmentCardHints(ids)
      .then((res) => {
        hints.value = res.data || {}
      })
      .catch(() => {
        // 提示失败不影响列表
      })
  }
)

function tagStyle(meta: { tone: Tone }) {
  return TAG_TONE_STYLE[meta.tone]
}

function changeMode(value: 'code' | 'name') {
  if (mode.value === value) return
  mode.value = value
  syncSearch()
  reload()
}

function changeEquipmentStatus(value: string) {
  if (equipmentStatus.value === value) return
  equipmentStatus.value = value
  syncSearch()
  reload()
}

function changeEquipmentLevel(value: string) {
  if (equipmentLevel.value === value) return
  equipmentLevel.value = value
  syncSearch()
  reload()
}

function openDetail(row: DmsEquipment) {
  router.push(`/dms/equipment/${row.equipmentId}`)
}

onMounted(() => {
  reload()
  loadStatusSummary()
})
</script>

<style scoped lang="scss">
.filter-label {
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

/* 检索方式：两格分段 + 筛选按钮（对齐 dms-equipment-v1） */
.tool-row {
  display: flex;
  align-items: center;
  gap: var(--edop-card-gap);
}

.seg {
  display: flex;
  flex: 1;
  padding: 2px;
  background: rgba(255, 255, 255, 0.05);
  border-radius: 9px;
}

.seg-btn {
  flex: 1;
  height: 26px;
  font-family: inherit;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
  background: none;
  border: none;
  border-radius: 7px;
}

.seg-btn.on {
  color: #fff;
  background: rgba(255, 255, 255, 0.1);
  box-shadow: 0 1px 3px rgba(0, 0, 0, 0.24);
}

.filter-btn {
  display: inline-flex;
  flex: none;
  align-items: center;
  gap: 3px;
  height: 30px;
  padding: 0 9px;
  font-family: inherit;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-2);
  background: rgba(255, 255, 255, 0.05);
  border: 1px solid transparent;
  border-radius: 9px;
}

.filter-btn.on {
  color: var(--edop-color-primary-lift);
  background: var(--edop-color-primary-soft);
  border-color: var(--edop-color-primary-line);
}

/* 设备卡（对齐 dms-equipment-v1：surface-1 + 状态竖条） */
.equipment-card {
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
}

.equipment-card:active {
  background: var(--edop-surface-2);
}

.equipment-card.is-bad {
  border-color: rgba(228, 131, 117, 0.24);
}

.equipment-card.is-warn {
  border-color: rgba(221, 166, 92, 0.2);
}

.equipment-card::after {
  content: '';
  position: absolute;
  top: 12px;
  bottom: 12px;
  left: 0;
  width: 2.5px;
  border-radius: 0 2px 2px 0;
  background: transparent;
}

.equipment-card.is-bad::after {
  background: var(--edop-color-danger);
}

.equipment-card.is-warn::after {
  background: var(--edop-color-warning);
}

.eq-top {
  display: flex;
  align-items: center;
  gap: var(--edop-card-gap);
}

.eq-name {
  flex: 1;
  min-width: 0;
  overflow: hidden;
  font-size: var(--edop-font-md);
  font-weight: 500;
  line-height: 1.3;
  color: #fff;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.eq-code-row {
  display: flex;
  align-items: center;
  gap: 5px;
  margin-top: 3px;
}

.eq-code {
  font-size: var(--edop-font-sm);
  color: var(--edop-color-primary-lift);
}

.eq-lv {
  flex: none;
  height: 14px;
  padding: 0 4px;
  font-size: 10px;
  line-height: 14px;
  border-radius: 4px;
}

.eq-meta {
  display: block;
  margin-top: 2px;
  overflow: hidden;
  font-size: var(--edop-font-sm);
  line-height: 1.35;
  color: var(--edop-text-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.eq-foot {
  display: flex;
  align-items: center;
  gap: var(--edop-card-gap);
  margin-top: 6px;
  padding-top: 6px;
  font-size: var(--edop-font-xs);
  color: var(--edop-text-3);
  border-top: 1px solid var(--edop-dark-border-weak);
}

.eq-foot span {
  overflow: hidden;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.eq-foot .sp {
  flex: 1;
}

/* 状态分布卡（设计稿 .dist：5 格数字可点筛选） */
.dist-card {
  overflow: hidden;
  margin-top: var(--edop-section-gap);
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-card);
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);
}

.dist {
  display: flex;
  padding: 9px 0;
}

.dist-item {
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

.dist-item + .dist-item::before {
  content: '';
  position: absolute;
  top: 50%;
  left: 0;
  width: 1px;
  height: 24px;
  background: rgba(255, 255, 255, 0.1);
  transform: translateY(-50%);
}

.dist-item.on .dist-label {
  color: var(--edop-color-primary-lift);
}

.dist-item:active {
  opacity: 0.7;
}

.dist-num {
  font-size: 16px;
  font-weight: 600;
  line-height: 1.2;
  color: var(--edop-text-on-dark);
  font-variant-numeric: tabular-nums;
}

.dist-num.w {
  color: var(--edop-color-warning);
}

.dist-num.d {
  color: var(--edop-color-danger);
}

.dist-label {
  font-size: 10px;
  color: var(--edop-text-3);
  line-height: 1.2;
  white-space: nowrap;
}

/* 卡底提示（报修未闭环/点检结论） */
.eq-hint {
  flex: none;
  overflow: hidden;
  font-size: 10px;
  color: var(--edop-text-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.eq-hint.bad {
  color: #f3b8ad;
}

.eq-alert {
  flex: none;
  display: inline-flex;
  align-items: center;
  gap: 3px;
  font-size: 10px;
  color: #f3b8ad;
}
</style>
