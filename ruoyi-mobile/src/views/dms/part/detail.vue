<template>
  <div class="wms-page edop-dark-page">
    <PageHeader title="出库详情" :subtitle="detail?.documentCode || ''" fallback="/dms/part" />

    <div class="wms-content">
      <AppState v-if="loading" type="loading" text="加载出库详情" />
      <AppState v-else-if="failed" type="error" :text="errorText" @retry="load" />

      <template v-else-if="detail">
        <!-- 出库单 hero（参照 dms-part-v1 卡风格：单号 + 类型 + 数量主视觉） -->
        <section class="card edop-panel hero">
          <div class="po-top">
            <span class="po-no wms-mono">{{ detail.documentCode || `出库单 #${detail.recordId}` }}</span>
            <span class="wms-tag" :style="tagStyle(dictOf(partOutTypeMap, detail.targetType))">
              {{ dictOf(partOutTypeMap, detail.targetType).label }}
            </span>
          </div>
          <div class="hero-main">
            <span class="hero-name">{{ detail.partName || '—' }}</span>
            <span class="hero-code wms-mono">
              {{ detail.partCode || '—' }}
              <template v-if="detail.warehouseName"> · {{ detail.warehouseName }}</template>
            </span>
          </div>
          <div class="hero-qty">
            <span class="hero-qty-l">出库数量</span>
            <b class="wms-mono">{{ detail.quantity ?? '—' }}</b>
            <span v-if="detail.unit" class="hero-qty-u">{{ detail.unit }}</span>
          </div>
        </section>

        <!-- 出库信息 -->
        <section class="card edop-panel">
          <div class="panel-head">
            <span class="g-bar" />
            <h2>出库信息</h2>
          </div>
          <div class="kv-list">
            <div class="kv-row">
              <span class="kv-label">出库日期</span>
              <span class="kv-value wms-mono">{{ detail.operateDate || '—' }}</span>
            </div>
            <div class="kv-row">
              <span class="kv-label">领用人</span>
              <span class="kv-value">{{ detail.receiver || '—' }}</span>
            </div>
            <div class="kv-row">
              <span class="kv-label">领用部门</span>
              <span class="kv-value">{{ detail.supplierOrDept || '—' }}</span>
            </div>
            <div class="kv-row">
              <span class="kv-label">仓库</span>
              <span class="kv-value">{{ detail.warehouseName || '—' }}</span>
            </div>
            <div class="kv-row">
              <span class="kv-label">经办人</span>
              <span class="kv-value">{{ detail.operatorName || '—' }}</span>
            </div>
            <div class="kv-row kv-row--block">
              <span class="kv-label">备注</span>
              <span class="kv-value kv-value--pre">{{ detail.remark || '—' }}</span>
            </div>
          </div>
        </section>
      </template>
    </div>

    <div v-if="detail" class="action-bar">
      <button type="button" class="edop-btn edop-btn--lg edop-btn--ghost" style="flex: 1" @click="router.back()">
        返回
      </button>
      <button
        type="button"
        class="edop-btn edop-btn--lg edop-btn--reject"
        style="flex: 1"
        :disabled="deleting"
        @click="removeRecord"
      >
        {{ deleting ? '删除中...' : '删除记录' }}
      </button>
    </div>
  </div>
</template>

<script setup lang="ts">
import { onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { showConfirmDialog, showToast } from 'vant'
import PageHeader from '@/components/base/PageHeader.vue'
import AppState from '@/components/base/AppState.vue'
import { delPartOut, getPartOut, type PartOutRecord } from '@/api/dms'
import { describeRequestError } from '@/utils/request'
import type { Tone } from '@/mock/workbench'
import { dictOf, partOutTypeMap } from '../dict'

/* 设计稿 dms-part-v1 状态标签配色（与 part/index.vue 一致：danger #E48375 / warning #DDA65C / success #5DBB8A / primary-lift #8CB6F0，底 14%） */
const TAG_TONE_STYLE: Record<Tone, { color: string; background: string }> = {
  primary: { color: 'var(--edop-color-primary-lift)', background: 'rgba(110, 159, 232, 0.14)' },
  success: { color: 'var(--edop-color-success)', background: 'rgba(93, 187, 138, 0.14)' },
  warning: { color: 'var(--edop-color-warning)', background: 'rgba(221, 166, 92, 0.14)' },
  danger: { color: 'var(--edop-color-danger)', background: 'rgba(228, 131, 117, 0.14)' },
  neutral: { color: 'var(--edop-text-2)', background: 'rgba(255, 255, 255, 0.08)' }
}

const route = useRoute()
const router = useRouter()

const detail = ref<PartOutRecord | null>(null)
const loading = ref(true)
const failed = ref(false)
const errorText = ref('出库详情加载失败，请稍后重试')
const deleting = ref(false)

function tagStyle(meta: { tone: Tone }) {
  return TAG_TONE_STYLE[meta.tone]
}

async function load() {
  loading.value = true
  failed.value = false
  try {
    const res = await getPartOut(String(route.params.recordId))
    detail.value = res.data || null
  } catch (err) {
    failed.value = true
    errorText.value = describeRequestError(err, '出库详情加载失败，请稍后重试').text
  } finally {
    loading.value = false
  }
}

async function removeRecord() {
  if (!detail.value) return
  try {
    await showConfirmDialog({
      title: '删除出库记录',
      message: `确认删除出库记录「${detail.value.documentCode || detail.value.recordId}」？删除不会恢复库存，请谨慎操作。`
    })
  } catch {
    return
  }
  deleting.value = true
  try {
    await delPartOut(detail.value.recordId)
    showToast('已删除')
    router.replace('/dms/part')
  } catch {
    // 请求层已统一提示
  } finally {
    deleting.value = false
  }
}

onMounted(load)
</script>

<style scoped lang="scss">
/* 卡片（参照 dms-part-v1 列表卡与 dms-part-create-v1 表单卡风格） */
.card {
  overflow: hidden;
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-card);
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);
}

.panel-head {
  display: flex;
  align-items: center;
  gap: var(--edop-card-gap);
  padding: 8px var(--edop-card-pad);
  border-bottom: 1px solid rgba(255, 255, 255, 0.1);
}

.g-bar {
  flex: none;
  width: 3px;
  height: 14px;
  background: var(--edop-color-primary);
  border-radius: 2px;
}

.panel-head h2 {
  margin: 0;
  font-size: var(--edop-font-md);
  font-weight: 500;
  line-height: 1.2;
  color: #fff;
}

/* hero：单号 + 类型标签 + 备件 + 数量主视觉 */
.hero {
  padding: 8px var(--edop-card-pad) 9px;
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

.hero .wms-tag {
  flex: none;
  height: 18px;
  padding: 0 5px;
  font-size: var(--edop-font-xs);
  line-height: 18px;
  border-radius: 5px;
}

.hero-main {
  margin-top: 3px;
}

.hero-name {
  display: block;
  overflow: hidden;
  font-size: var(--edop-font-md);
  font-weight: 500;
  line-height: 1.3;
  color: #fff;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.hero-code {
  display: block;
  margin-top: 1px;
  overflow: hidden;
  font-size: var(--edop-font-xs);
  color: var(--edop-text-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.hero-qty {
  display: flex;
  align-items: baseline;
  gap: 6px;
  margin-top: 8px;
  padding-top: 7px;
  border-top: 1px solid var(--edop-dark-border-weak);
}

.hero-qty-l {
  font-size: 10px;
  color: var(--edop-text-3);
}

.hero-qty b {
  font-size: var(--edop-font-2xl);
  font-weight: 600;
  line-height: 1.1;
  color: #fff;
  font-variant-numeric: tabular-nums;
}

.hero-qty-u {
  font-size: var(--edop-font-xs);
  color: var(--edop-text-3);
}

/* 字段行（label 左 72px + 值右对齐，内缩式分隔线） */
.kv-list {
  padding: 0 var(--edop-card-pad) 2px;
}

.kv-row {
  position: relative;
  display: flex;
  align-items: flex-start;
  gap: var(--edop-space-8);
  padding: 9px 0;
}

.kv-row + .kv-row::before {
  content: '';
  position: absolute;
  top: 0;
  left: 0;
  right: 0;
  height: 1px;
  background: var(--edop-dark-border-weak);
}

.kv-label {
  flex: none;
  width: 72px;
  font-size: var(--edop-font-sm);
  line-height: 1.5;
  color: var(--edop-text-3);
}

.kv-value {
  flex: 1;
  min-width: 0;
  font-size: var(--edop-font-sm);
  line-height: 1.5;
  color: #fff;
  text-align: right;
  overflow-wrap: anywhere;
}

.kv-value--pre {
  white-space: pre-wrap;
}

.kv-row--block {
  flex-direction: column;
  gap: 3px;
}

.kv-row--block .kv-value {
  text-align: left;
}

.action-bar {
  position: fixed;
  right: 0;
  bottom: 0;
  left: 0;
  z-index: 30;
  display: flex;
  gap: var(--edop-card-gap);
  padding: 9px var(--edop-page-x) calc(var(--edop-safe-area-bottom) + 22px);
  background: rgba(15, 20, 28, 0.94);
  border-top: 1px solid rgba(255, 255, 255, 0.07);
  -webkit-backdrop-filter: blur(20px);
  backdrop-filter: blur(20px);
}
</style>
