<template>
  <div class="wms-page edop-dark-page has-action">
    <PageHeader title="故障报修" subtitle="提交后进入待派工" fallback="/dms/workorder" />

    <div class="wms-content">
      <!-- 报修设备 -->
      <section class="card edop-panel">
        <div class="panel-head">
          <span class="g-bar g-bar--danger" />
          <h2>报修设备</h2>
          <span class="head-spacer" />
          <span class="head-note head-note--req">必填</span>
        </div>
        <button type="button" class="eq" @click="openEquipmentSheet">
          <span class="eq-ico">
            <van-icon name="cluster-o" size="17" />
          </span>
          <span class="eq-main">
            <template v-if="equipment">
              <span class="eq-name">{{ equipment.equipmentName }}</span>
              <span class="eq-meta">
                <span class="eq-code wms-mono">{{ equipment.equipmentCode }}</span>
                <template v-if="equipment.installLocation"> · {{ equipment.installLocation }}</template>
              </span>
            </template>
            <template v-else>
              <span class="eq-name eq-name--ph">选择报修设备</span>
              <span class="eq-meta">从设备台账中选取报修对象</span>
            </template>
          </span>
          <span class="eq-change">{{ equipment ? '更换' : '选择' }}</span>
        </button>
      </section>

      <!-- 优先级 -->
      <section class="card edop-panel">
        <div class="panel-head">
          <span class="g-bar" />
          <h2>优先级</h2>
          <span class="head-spacer" />
          <span class="head-note">默认中</span>
        </div>
        <div class="pri">
          <button
            v-for="item in priorityOptions"
            :key="item.value"
            type="button"
            class="pri-i"
            :class="{ on: priority === item.value }"
            :data-p="item.value"
            @click="priority = item.value"
          >
            <i />
            {{ item.label }}
          </button>
        </div>
      </section>

      <!-- 故障描述 -->
      <section class="card edop-panel">
        <div class="panel-head">
          <span class="g-bar" />
          <h2>故障描述</h2>
          <span class="head-spacer" />
          <span class="head-note head-note--req">必填</span>
        </div>
        <div class="desc">
          <textarea
            v-model="faultDescription"
            rows="3"
            maxlength="500"
            placeholder="描述故障现象、发生时间与影响范围"
          />
        </div>
        <div class="desc-meta">
          <span class="desc-count wms-mono">{{ faultDescription.length }} / 500</span>
        </div>
        <div class="remark">
          <span class="f-label">备注</span>
          <textarea
            v-model="remark"
            rows="2"
            maxlength="200"
            placeholder="选填"
          />
        </div>
      </section>

      <!-- 报修信息（自动带入） -->
      <section class="card edop-panel">
        <div class="panel-head">
          <span class="g-bar g-bar--neutral" />
          <h2>报修信息</h2>
          <span class="head-spacer" />
          <span class="head-note">自动带入</span>
        </div>
        <div class="auto">
          <div class="auto-row">
            <span>报修类型</span>
            <span class="v">
              <span class="wms-tag" :style="tagStyle({ tone: 'danger' })">故障报修</span>
            </span>
          </div>
          <div class="auto-row">
            <span>报修人</span>
            <span class="v">{{ userStore.nickName || userStore.name || '-' }}</span>
          </div>
          <div class="auto-row">
            <span>报修时间</span>
            <span class="v">{{ reportTime }}</span>
          </div>
        </div>
      </section>

      <p class="page-note">提交后状态为「新建待派」，需设备主管派工后才能接单处理</p>
    </div>

    <div class="action-bar">
      <div class="action-info">
        <span class="action-label">提交后进入待派工</span>
        <span class="action-sub">派工后由维修人接单</span>
      </div>
      <button type="button" class="action-btn edop-btn edop-btn--lg edop-btn--danger" :disabled="submitting" @click="submit">
        {{ submitting ? '提交中...' : '提交报修' }}
      </button>
    </div>

    <OptionSheet
      v-model="showEquipmentSheet"
      title="选择报修设备"
      searchable
      search-placeholder="搜索设备名称或编号"
      :options="equipmentOptions"
      :loading="equipmentLoading"
      :selected-id="equipment?.equipmentId"
      empty-text="未找到匹配设备"
      @search="loadEquipmentOptions"
      @select="selectEquipment"
    />
  </div>
</template>

<script setup lang="ts">
import { onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { showToast } from 'vant'
import PageHeader from '@/components/base/PageHeader.vue'
import OptionSheet from '@/views/wms/components/OptionSheet.vue'
import type { SheetOption } from '@/views/wms/dict'
import { addWorkOrder, listEquipment, type DmsEquipment } from '@/api/dms'
import useUserStore from '@/store/modules/user'
import { tonePalette } from '@/utils/tone'
import type { Tone } from '@/mock/workbench'
import { dictOf, equipmentStatusMap } from '../dict'

interface SelectedEquipment {
  equipmentId: number
  equipmentCode: string
  equipmentName: string
  installLocation?: string
}

const route = useRoute()
const router = useRouter()
const userStore = useUserStore()

const priorityOptions = [
  { label: '紧急', value: '0' },
  { label: '高', value: '1' },
  { label: '中', value: '2' },
  { label: '低', value: '3' }
]

const equipment = ref<SelectedEquipment | null>(null)
const priority = ref('2')
const faultDescription = ref('')
const remark = ref('')
const submitting = ref(false)
const reportTime = ref(formatDateTime(new Date()))

const showEquipmentSheet = ref(false)
const equipmentLoading = ref(false)
const equipmentOptions = ref<SheetOption[]>([])

function tagStyle(meta: { tone: Tone }) {
  return { color: tonePalette[meta.tone].color, background: tonePalette[meta.tone].bg }
}
function formatDateTime(date: Date) {
  const pad = (value: number) => String(value).padStart(2, '0')
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())} ${pad(
    date.getHours()
  )}:${pad(date.getMinutes())}:${pad(date.getSeconds())}`
}

function toSelected(row: DmsEquipment): SelectedEquipment {
  return {
    equipmentId: row.equipmentId,
    equipmentCode: row.equipmentCode,
    equipmentName: row.equipmentName,
    installLocation: row.installLocation
  }
}

function selectEquipment(option: SheetOption) {
  const row = (option as SheetOption & { raw?: DmsEquipment }).raw
  if (!row) return
  equipment.value = toSelected(row)
}

async function loadEquipmentOptions(keyword = '') {
  equipmentLoading.value = true
  try {
    const value = keyword.trim()
    const requests = value
      ? [
          listEquipment({ pageNum: 1, pageSize: 20, equipmentName: value }),
          listEquipment({ pageNum: 1, pageSize: 20, equipmentCode: value })
        ]
      : [listEquipment({ pageNum: 1, pageSize: 30 })]
    const results = await Promise.allSettled(requests)
    const merged = new Map<number, DmsEquipment>()
    results.forEach((result) => {
      if (result.status !== 'fulfilled') return
      ;(result.value.rows || []).forEach((row) => merged.set(row.equipmentId, row))
    })
    equipmentOptions.value = Array.from(merged.values()).map((row) => {
      const status = dictOf(equipmentStatusMap, row.equipmentStatus)
      return {
        id: row.equipmentId,
        title: row.equipmentName,
        subtitle: `${row.equipmentCode} · ${status.label}`,
        extra: row.installLocation || '',
        raw: row
      } as SheetOption & { raw: DmsEquipment }
    })
  } finally {
    equipmentLoading.value = false
  }
}

function openEquipmentSheet() {
  showEquipmentSheet.value = true
  loadEquipmentOptions()
}

async function submit() {
  if (!equipment.value) {
    showToast('请选择报修设备')
    return
  }
  if (!faultDescription.value.trim()) {
    showToast('请填写故障描述')
    return
  }
  submitting.value = true
  try {
    await addWorkOrder({
      orderType: '0',
      priority: priority.value,
      orderStatus: '0',
      equipmentId: equipment.value.equipmentId,
      equipmentCode: equipment.value.equipmentCode,
      equipmentName: equipment.value.equipmentName,
      faultDescription: faultDescription.value.trim(),
      reporterId: Number(userStore.userId) || undefined,
      reporterName: userStore.nickName || userStore.name || undefined,
      reportTime: formatDateTime(new Date()),
      remark: remark.value.trim() || undefined
    })
    showToast('报修已提交，等待派工')
    router.replace('/dms/workorder?status=0')
  } catch {
    // 请求层已统一提示
  } finally {
    submitting.value = false
  }
}

onMounted(async () => {
  const query = route.query
  if (query.equipmentId) {
    equipment.value = {
      equipmentId: Number(query.equipmentId),
      equipmentCode: String(query.equipmentCode || ''),
      equipmentName: String(query.equipmentName || '设备')
    }
  }
  if (!userStore.nickName) {
    try {
      await userStore.fetchInfo()
    } catch {
      // 401 已由请求层统一处理
    }
  }
})
</script>

<style scoped lang="scss">
.has-action {
  padding-bottom: calc(var(--edop-safe-area-bottom) + 96px);
}

/* 卡片（对齐 dms-workorder-create-v1：surface-1 + 16px 圆角 + inset 高光） */
.card {
  overflow: hidden;
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-card);
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.06);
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

.g-bar--danger {
  background: var(--edop-color-danger);
}

.g-bar--neutral {
  background: rgba(255, 255, 255, 0.35);
}

.panel-head h2 {
  margin: 0;
  font-size: var(--edop-font-md);
  font-weight: 500;
  line-height: 1.2;
  color: #fff;
}

.head-spacer {
  flex: 1;
}

.head-note {
  flex: none;
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

.head-note--req {
  color: var(--edop-color-danger);
}

/* 已选设备行 */
.eq {
  display: flex;
  align-items: center;
  gap: 7px;
  width: 100%;
  padding: 8px var(--edop-card-pad);
  font-family: inherit;
  text-align: left;
  background: none;
  border: none;
}

.eq:active {
  background: rgba(255, 255, 255, 0.035);
}

.eq-ico {
  flex: none;
  display: grid;
  place-items: center;
  width: 32px;
  height: 32px;
  color: var(--edop-color-danger);
  background: rgba(245, 108, 108, 0.1);
  border: 1px solid rgba(245, 108, 108, 0.2);
  border-radius: 9px;
}

.eq-main {
  flex: 1;
  min-width: 0;
}

.eq-name {
  display: block;
  overflow: hidden;
  font-size: var(--edop-font-md);
  font-weight: 500;
  line-height: 1.3;
  color: #fff;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.eq-name--ph {
  color: var(--edop-text-on-dark-4);
}

.eq-meta {
  display: block;
  margin-top: 1px;
  overflow: hidden;
  font-size: var(--edop-font-xs);
  color: var(--edop-text-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.eq-code {
  color: var(--edop-color-primary-lift);
}

.eq-change {
  flex: none;
  padding: 2px;
  font-size: var(--edop-font-xs);
  color: var(--edop-color-primary-lift);
}

/* 优先级 4 格（紧急红 / 高琥珀 / 中蓝 / 低灰） */
.pri {
  display: flex;
  gap: 4px;
  padding: 8px var(--edop-card-pad);
}

.pri-i {
  flex: 1;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  gap: 4px;
  height: 32px;
  padding: 0;
  font-family: inherit;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
  background: rgba(255, 255, 255, 0.04);
  border: 1px solid transparent;
  border-radius: 9px;
  transition:
    color var(--edop-duration) var(--edop-ease),
    background var(--edop-duration) var(--edop-ease),
    border-color var(--edop-duration) var(--edop-ease);
}

.pri-i i {
  width: 5px;
  height: 5px;
  background: currentcolor;
  border-radius: 50%;
  opacity: 0.8;
}

.pri-i.on {
  color: #fff;
  background: var(--edop-color-primary-soft);
  border-color: var(--edop-color-primary-line);
}

.pri-i.on[data-p='0'] {
  color: #ffb4b4;
  background: rgba(245, 108, 108, 0.14);
  border-color: rgba(245, 108, 108, 0.3);
}

.pri-i.on[data-p='1'] {
  color: #ffd8a6;
  background: rgba(230, 162, 60, 0.14);
  border-color: rgba(230, 162, 60, 0.3);
}

/* 故障描述 / 备注 */
.desc {
  padding: 8px var(--edop-card-pad) 0;
}

.desc textarea,
.remark textarea {
  width: 100%;
  padding: 7px 8px;
  font-family: inherit;
  font-size: var(--edop-font-sm);
  line-height: 1.55;
  color: #fff;
  resize: none;
  outline: none;
  background: rgba(255, 255, 255, 0.04);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-8);
}

.desc textarea::placeholder,
.remark textarea::placeholder {
  color: var(--edop-text-on-dark-4);
}

.desc textarea:focus,
.remark textarea:focus {
  border-color: rgba(64, 158, 255, 0.5);
}

.desc-meta {
  display: flex;
  align-items: center;
  padding: 0 var(--edop-card-pad);
}

.desc-count {
  margin-left: auto;
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

.remark {
  padding: 0 var(--edop-card-pad) 8px;
}

.f-label {
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
}

.remark .f-label {
  display: block;
}

.remark textarea {
  min-height: 44px;
  margin-top: 5px;
  line-height: 1.5;
}

/* 自动带入信息 */
.auto {
  padding: 2px var(--edop-card-pad) 6px;
}

.auto-row {
  display: flex;
  align-items: center;
  gap: var(--edop-card-gap);
  padding: 5px 0;
  font-size: var(--edop-font-xs);
  color: var(--edop-text-3);
}

.auto-row + .auto-row {
  border-top: 1px solid var(--edop-dark-border-weak);
}

.auto-row .v {
  display: inline-flex;
  align-items: center;
  margin-left: auto;
  color: var(--edop-text-2);
  font-variant-numeric: tabular-nums;
}

.page-note {
  margin: 2px 2px 0;
  font-size: 10px;
  line-height: 1.5;
  color: rgba(255, 255, 255, 0.34);
}

.action-bar {
  position: fixed;
  right: 0;
  bottom: 0;
  left: 0;
  z-index: 30;
  display: flex;
  align-items: center;
  gap: var(--edop-space-12);
  padding: 9px var(--edop-page-x) calc(var(--edop-safe-area-bottom) + 22px);
  background: rgba(9, 16, 32, 0.94);
  border-top: 1px solid rgba(255, 255, 255, 0.07);
  -webkit-backdrop-filter: blur(20px);
  backdrop-filter: blur(20px);
}

.action-info {
  display: flex;
  flex: 1;
  flex-direction: column;
  gap: 2px;
  min-width: 0;
}

.action-label {
  font-size: var(--edop-font-sm);
  font-weight: 500;
  line-height: 1.3;
  color: #fff;
}

.action-sub {
  overflow: hidden;
  font-size: 10px;
  line-height: 1.3;
  color: rgba(255, 255, 255, 0.38);
  white-space: nowrap;
  text-overflow: ellipsis;
}
</style>
