<template>
  <div class="wms-page edop-dark-page scan-page">
    <PageHeader title="扫码查设备" subtitle="扫描或输入设备编码" fallback="/dms" />

    <div class="wms-content">
      <ScanPanel
        :loading="locating"
        placeholder="扫码枪扫描或手动输入设备编码"
        button-text="查询设备"
        tip="支持设备编号、资产编号、序列号；未精确匹配时展示相近结果"
        @locate="locate"
      />

      <template v-if="results.length">
        <p class="section-label">查询结果 · {{ results.length }} 台</p>
        <div class="res-list">
          <button
            v-for="row in results"
            :key="row.equipmentId"
            type="button"
            class="res"
            @click="openDetail(row)"
          >
            <span class="res-main">
              <span class="res-name">
                <span class="res-title">{{ row.equipmentName }}</span>
                <span
                  class="wms-tag"
                  :style="tagStyle(dictOf(equipmentStatusMap, row.equipmentStatus))"
                >
                  {{ dictOf(equipmentStatusMap, row.equipmentStatus).label }}
                </span>
              </span>
              <span class="res-code wms-mono">{{ row.equipmentCode }}</span>
              <span class="res-meta">
                {{ row.categoryName || '未分类' }}
                <template v-if="row.installLocation"> · {{ row.installLocation }}</template>
                <template v-if="row.responsibleName"> · {{ row.responsibleName }}</template>
              </span>
            </span>
            <van-icon class="res-arrow" name="arrow" size="11" />
          </button>
        </div>
      </template>

      <section v-if="history.length" class="recent">
        <div class="recent-head">
          <p class="section-label">最近扫码</p>
          <button type="button" class="recent-clear" @click="clearHistory">清空</button>
        </div>
        <div class="recent-list">
          <div v-for="item in history" :key="`${item.code}-${item.time}`" class="recent-row">
            <span class="recent-main">
              <span class="recent-name">{{ item.name }}</span>
              <span class="recent-meta wms-mono">{{ item.code }}</span>
            </span>
            <span class="recent-time">{{ item.time }}</span>
          </div>
        </div>
      </section>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref } from 'vue'
import { useRouter } from 'vue-router'
import { showToast } from 'vant'
import PageHeader from '@/components/base/PageHeader.vue'
import ScanPanel from '@/components/base/ScanPanel.vue'
import { listEquipment, type DmsEquipment } from '@/api/dms'
import { tonePalette } from '@/utils/tone'
import type { Tone } from '@/mock/workbench'
import { dictOf, equipmentStatusMap } from '../dict'

const router = useRouter()
const locating = ref(false)
const results = ref<DmsEquipment[]>([])

/* ===== 纯展示性新增：最近扫码记录（localStorage，最多 5 条） ===== */

interface ScanHistoryItem {
  name: string
  code: string
  time: string
}

const SCAN_HISTORY_KEY = 'edop-mobile:scan-history'

function loadScanHistory(): ScanHistoryItem[] {
  try {
    const raw = localStorage.getItem(SCAN_HISTORY_KEY)
    const list = raw ? (JSON.parse(raw) as ScanHistoryItem[]) : []
    return Array.isArray(list) ? list.slice(0, 5) : []
  } catch {
    return []
  }
}

const history = ref<ScanHistoryItem[]>(loadScanHistory())

function pushScanHistory(row: DmsEquipment) {
  const now = new Date()
  const time = `${String(now.getHours()).padStart(2, '0')}:${String(now.getMinutes()).padStart(2, '0')}`
  const item: ScanHistoryItem = {
    name: row.equipmentName || row.equipmentCode || '未知设备',
    code: row.equipmentCode || '',
    time
  }
  history.value = [item, ...history.value.filter((entry) => entry.code !== item.code)].slice(0, 5)
  try {
    localStorage.setItem(SCAN_HISTORY_KEY, JSON.stringify(history.value))
  } catch {
    // 存储失败时仅影响下次进入页面的展示
  }
}

function clearHistory() {
  history.value = []
  try {
    localStorage.removeItem(SCAN_HISTORY_KEY)
  } catch {
    // 同上
  }
}

function tagStyle(meta: { tone: Tone }) {
  return { color: tonePalette[meta.tone].color, background: tonePalette[meta.tone].bg }
}

function sameCode(source?: string, target?: string) {
  return (source || '').trim().toUpperCase() === (target || '').trim().toUpperCase()
}

async function search(field: 'equipmentCode' | 'assetCode' | 'serialNumber', code: string) {
  const res = await listEquipment({ pageNum: 1, pageSize: 20, [field]: code })
  return res.rows || []
}

async function locate(rawCode: string) {
  const code = rawCode.trim()
  if (!code) {
    showToast('请扫描或输入设备编码')
    return
  }
  locating.value = true
  results.value = []
  try {
    for (const field of ['equipmentCode', 'assetCode', 'serialNumber'] as const) {
      const rows = await search(field, code)
      const matched = rows.find((row) =>
        field === 'equipmentCode'
          ? sameCode(row.equipmentCode, code)
          : field === 'assetCode'
            ? sameCode(row.assetCode, code)
            : sameCode(row.serialNumber, code)
      )
      if (matched) {
        results.value = [matched]
        pushScanHistory(matched)
        router.push(`/dms/equipment/${matched.equipmentId}`)
        return
      }
    }

    const [byCode, byName] = await Promise.all([search('equipmentCode', code), search('assetCode', code)])
    const merged = new Map<number, DmsEquipment>()
    for (const row of [...byCode, ...byName]) merged.set(row.equipmentId, row)
    results.value = Array.from(merged.values())
    if (results.value.length) {
      pushScanHistory(results.value[0])
    } else {
      showToast('未找到该设备，请核对编码')
    }
  } catch {
    // 请求层已统一提示
  } finally {
    locating.value = false
  }
}

function openDetail(row: DmsEquipment) {
  router.push(`/dms/equipment/${row.equipmentId}`)
}
</script>

<style scoped lang="scss">
/* ScanPanel 视觉对齐 dms-scan-v1（仅本页 :deep 覆盖，不改公共组件） */
.scan-page :deep(.scan-widget) {
  gap: var(--edop-card-gap);
}

.scan-page :deep(.scan-panel) {
  padding: 10px var(--edop-card-pad);
  text-align: center;
}

/* 取景框：200px 大方块，surface-1 底 + 圆角卡（替换原虚线卡样式） */
.scan-page :deep(.scan-frame) {
  position: relative;
  width: 200px;
  height: 200px;
  margin: 0 auto;
  background: var(--edop-surface-1);
  border: none;
  border-radius: var(--edop-radius-card);
}

/* 四角 2px 主色 L 形括号：单个伪元素用 8 段背景渐变实现 */
.scan-page :deep(.scan-frame)::before {
  content: '';
  position: absolute;
  inset: 0;
  z-index: 2;
  pointer-events: none;
  background:
    linear-gradient(var(--edop-color-primary), var(--edop-color-primary)) left top / 22px 2px no-repeat,
    linear-gradient(var(--edop-color-primary), var(--edop-color-primary)) left top / 2px 22px no-repeat,
    linear-gradient(var(--edop-color-primary), var(--edop-color-primary)) right top / 22px 2px no-repeat,
    linear-gradient(var(--edop-color-primary), var(--edop-color-primary)) right top / 2px 22px no-repeat,
    linear-gradient(var(--edop-color-primary), var(--edop-color-primary)) left bottom / 22px 2px no-repeat,
    linear-gradient(var(--edop-color-primary), var(--edop-color-primary)) left bottom / 2px 22px no-repeat,
    linear-gradient(var(--edop-color-primary), var(--edop-color-primary)) right bottom / 22px 2px no-repeat,
    linear-gradient(var(--edop-color-primary), var(--edop-color-primary)) right bottom / 2px 22px no-repeat;
}

/* 中央水平扫描线：2px 主色渐变条 + 上下移动动画 */
.scan-page :deep(.scan-frame)::after {
  content: '';
  position: absolute;
  top: 50%;
  left: 12px;
  right: 12px;
  z-index: 2;
  height: 2px;
  border-radius: 1px;
  background: linear-gradient(
    90deg,
    rgba(110, 159, 232, 0),
    rgba(110, 159, 232, 0.9),
    rgba(110, 159, 232, 0)
  );
  box-shadow: 0 0 10px rgba(110, 159, 232, 0.6);
  animation: scan-sweep 2s ease-in-out infinite;
}

@keyframes scan-sweep {
  0%,
  100% {
    transform: translateY(-46px);
  }

  50% {
    transform: translateY(46px);
  }
}

/* 删除原圆形图标样式 */
.scan-page :deep(.scan-icon) {
  display: none;
}

/* 手动输入行：surface-2 输入框 + 右侧紧凑主色按钮 */
.scan-page :deep(.manual-panel) {
  flex-direction: row;
  align-items: center;
  gap: 6px;
  padding: var(--edop-card-pad);
}

.scan-page :deep(.manual-panel .wms-search) {
  flex: 1;
  min-width: 0;
  background: var(--edop-surface-2);
  border: none;
  border-radius: var(--edop-radius-inner);
}

.scan-page :deep(.manual-label) {
  display: none;
}

.scan-page :deep(.scan-submit) {
  flex: none;
  align-self: center;
  height: 32px;
  margin-top: 0;
  padding: 0 14px;
  font-size: var(--edop-font-sm);
  font-weight: 500;
  border-radius: var(--edop-radius-8);
}

/* 查询结果分组标签 */
.section-label {
  margin: var(--edop-section-gap) 2px 0;
  font-size: var(--edop-font-xs);
  color: var(--edop-text-3);
  letter-spacing: 0.4px;
}

/* 最近扫码列表卡（对齐 dms-scan-v1 的 .recent） */
.recent {
  padding: 2px var(--edop-card-pad) 4px;
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-card);
}

.recent-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
}

.recent-head .section-label {
  margin: 6px 0 0;
}

.recent-clear {
  flex: none;
  padding: 2px 0;
  font-family: inherit;
  font-size: var(--edop-font-xs);
  color: var(--edop-color-primary-lift);
  background: none;
  border: none;
}

.recent-row {
  display: flex;
  align-items: center;
  gap: 6px;
  padding: 6px 0;
}

.recent-row + .recent-row {
  border-top: 1px solid var(--edop-dark-border-weak);
}

.recent-main {
  flex: 1;
  min-width: 0;
}

.recent-name {
  display: block;
  overflow: hidden;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-2);
  line-height: 1.3;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.recent-meta {
  display: block;
  margin-top: 1px;
  font-size: 10px;
  color: var(--edop-text-3);
  font-variant-numeric: tabular-nums;
}

.recent-time {
  flex: none;
  font-size: 10px;
  color: var(--edop-text-3);
}

.res-list {
  display: flex;
  flex-direction: column;
  gap: var(--edop-card-gap);
}

/* 结果卡（对齐 dms-scan-v1 的 .res：状态标签 + 单号高亮 + 位置/责任人） */
.res {
  position: relative;
  display: flex;
  align-items: center;
  gap: 7px;
  width: 100%;
  padding: 8px var(--edop-card-pad);
  font-family: inherit;
  text-align: left;
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-card);
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);
  overflow: hidden;
  transition: background var(--edop-duration) var(--edop-ease);
}

.res:active {
  background: var(--edop-surface-2);
}

.res-main {
  flex: 1;
  min-width: 0;
}

.res-name {
  display: flex;
  align-items: center;
  gap: 5px;
}

.res-title {
  flex: 1;
  min-width: 0;
  overflow: hidden;
  font-size: var(--edop-font-base);
  font-weight: 500;
  line-height: 1.3;
  color: #fff;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.res .wms-tag {
  flex: none;
  height: 18px;
  padding: 0 5px;
  font-size: var(--edop-font-xs);
  line-height: 18px;
  border-radius: 5px;
}

.res-code {
  display: block;
  margin-top: 1px;
  font-size: var(--edop-font-xs);
  color: var(--edop-color-primary-lift);
}

.res-meta {
  display: block;
  margin-top: 1px;
  overflow: hidden;
  font-size: 10px;
  color: var(--edop-text-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.res-arrow {
  flex: none;
  color: rgba(255, 255, 255, 0.24);
}
</style>
