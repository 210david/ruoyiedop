<template>
  <div class="wms-page edop-dark-page">
    <PageHeader
      title="设备详情"
      :subtitle="equipment ? equipment.equipmentCode : '台账与履历'"
      fallback="/dms/equipment"
    />

    <div class="wms-content">
      <AppState v-if="loading" type="loading" text="加载设备详情" />
      <AppState v-else-if="error" type="error" :text="errorText" @retry="loadDetail" />

      <template v-else-if="equipment">
        <div v-if="partialError" class="load-error">
          <van-icon name="warning-o" size="13" />
          <span>部分履历加载失败</span>
          <button type="button" @click="loadDetail">重试</button>
        </div>

        <section class="hero edop-panel">
          <div class="hero-head">
            <div class="hero-titles">
              <h2 class="hero-name">{{ equipment.equipmentName }}</h2>
              <p class="hero-code wms-mono">{{ equipment.equipmentCode }}</p>
            </div>
            <div class="hero-tags">
              <span class="wms-tag" :style="tagStyle(dictOf(equipmentStatusMap, equipment.equipmentStatus))">
                {{ dictOf(equipmentStatusMap, equipment.equipmentStatus).label }}
              </span>
              <span class="wms-tag" :style="tagStyle(dictOf(equipmentLevelMap, equipment.equipmentLevel))">
                {{ dictOf(equipmentLevelMap, equipment.equipmentLevel).label }}
              </span>
            </div>
          </div>
          <p class="hero-location">
            <van-icon name="location-o" size="12" />
            {{ equipment.installLocation || '未设置安装位置' }}
            <span v-if="equipment.deptName"> · {{ equipment.deptName }}</span>
          </p>
          <!-- 履历计数（设计稿 dms-equipment-detail-v1：点检/保养/维修） -->
          <div class="hist">
            <span class="hist-i">
              <span class="hist-n">{{ histCounts.inspectionCount }}</span>
              <span class="hist-l">点检</span>
            </span>
            <span class="hist-i">
              <span class="hist-n">{{ histCounts.pmCount }}</span>
              <span class="hist-l">保养</span>
            </span>
            <span class="hist-i">
              <span class="hist-n">{{ histCounts.repairCount }}</span>
              <span class="hist-l">维修</span>
            </span>
          </div>
          <div class="hero-actions">
            <button type="button" class="hero-btn edop-btn edop-btn--md edop-btn--reject" @click="goReport">
              <van-icon name="warning-o" size="15" />
              故障报修
            </button>
            <button type="button" class="hero-btn edop-btn edop-btn--md edop-btn--ghost" @click="router.push('/dms/inspection')">
              <van-icon name="records" size="15" />
              点检任务
            </button>
          </div>
        </section>

        <section class="section">
          <div class="section-head">
            <h2 class="section-title">台账信息</h2>
            <span class="section-hint">设备档案</span>
          </div>
          <div class="info-grid edop-panel">
            <div v-for="item in infoItems" :key="item.label" class="info-item">
              <span class="info-label">{{ item.label }}</span>
              <span class="info-value">{{ item.value }}</span>
            </div>
          </div>
        </section>

        <section class="section">
          <div class="section-head">
            <h2 class="section-title">最近点检</h2>
            <button type="button" class="section-more" @click="router.push('/dms/inspection')">
              全部
              <van-icon name="arrow" size="11" />
            </button>
          </div>
          <div v-if="inspectionTasks.length" class="record-panel edop-panel">
            <button
              v-for="task in inspectionTasks"
              :key="task.taskId"
              type="button"
              class="record-row"
              @click="router.push(`/dms/inspection/${task.taskId}`)"
            >
              <span class="record-main">
                <span class="record-title wms-mono">{{ task.taskNo }}</span>
                <span class="record-meta">
                  {{ task.routeName || '未命名路线' }} · {{ task.planDate || '-' }}
                </span>
              </span>
              <span class="record-side">
                <span class="wms-tag" :style="tagStyle(dictOf(inspectionStatusMap, task.taskStatus))">
                  {{ dictOf(inspectionStatusMap, task.taskStatus).label }}
                </span>
                <span class="record-time">
                  异常 {{ task.abnormalCount || 0 }} 项
                </span>
              </span>
            </button>
          </div>
          <div v-else class="record-empty edop-panel">暂无关联点检记录</div>
        </section>

        <section class="section">
          <div class="section-head">
            <h2 class="section-title">保养记录</h2>
            <span class="section-hint">PM 工单</span>
          </div>
          <div v-if="pmOrders.length" class="record-panel edop-panel">
            <button
              v-for="order in pmOrders"
              :key="order.orderId"
              type="button"
              class="record-row"
              @click="router.push(`/dms/workorder/${order.orderId}`)"
            >
              <span class="record-main">
                <span class="record-title wms-mono">{{ order.orderNo }}</span>
                <span class="record-meta">{{ cleanFaultDescription(order.faultDescription) || 'PM 保养工单' }}</span>
              </span>
              <span class="record-side">
                <span class="wms-tag" :style="tagStyle(dictOf(workOrderStatusMap, order.orderStatus))">
                  {{ dictOf(workOrderStatusMap, order.orderStatus).label }}
                </span>
                <span class="record-time">{{ formatTime(order.completeTime || order.reportTime) }}</span>
              </span>
            </button>
          </div>
          <div v-else class="record-empty edop-panel">暂无保养记录</div>
        </section>

        <section class="section">
          <div class="section-head">
            <h2 class="section-title">维修记录</h2>
            <span class="section-hint">报修与整改</span>
          </div>
          <div v-if="repairOrders.length" class="record-panel edop-panel">
            <button
              v-for="order in repairOrders"
              :key="order.orderId"
              type="button"
              class="record-row"
              @click="router.push(`/dms/workorder/${order.orderId}`)"
            >
              <span class="record-main">
                <span class="record-title wms-mono">{{ order.orderNo }}</span>
                <span class="record-meta">
                  {{ dictOf(workOrderTypeMap, order.orderType).label }} ·
                  {{ cleanFaultDescription(order.faultDescription) || '-' }}
                </span>
              </span>
              <span class="record-side">
                <span class="wms-tag" :style="tagStyle(dictOf(workOrderStatusMap, order.orderStatus))">
                  {{ dictOf(workOrderStatusMap, order.orderStatus).label }}
                </span>
                <span class="record-time">{{ formatTime(order.reportTime) }}</span>
              </span>
            </button>
          </div>
          <div v-else class="record-empty edop-panel">暂无维修记录</div>
        </section>

        <!-- 台账附件（PC attachmentUrl 字段同口径：逗号分隔文件地址，图片预览/文件打开） -->
        <section v-if="equipment.attachmentUrl" class="section">
          <div class="section-head">
            <h2 class="section-title">台账附件</h2>
            <span class="section-hint">{{ attachCount }} 个</span>
          </div>
          <div class="record-panel edop-panel attach-panel">
            <AttachUpload :model-value="equipment.attachmentUrl" disabled />
          </div>
        </section>

        <!-- 变更日志（PC 台账详情「变更日志」页签同口径） -->
        <section class="section">
          <div class="section-head">
            <h2 class="section-title">变更日志</h2>
            <span class="section-hint">档案变更</span>
          </div>
          <div v-if="equipmentLogs.length" class="record-panel edop-panel">
            <div v-for="log in equipmentLogs" :key="log.logId" class="log-row">
              <span class="record-main">
                <span class="record-title">{{ logTitle(log) }}</span>
                <span v-if="log.operatorName" class="record-meta">{{ log.operatorName }}</span>
              </span>
              <span class="record-side">
                <span class="record-time">{{ formatTime(log.createTime) }}</span>
              </span>
            </div>
          </div>
          <div v-else class="record-empty edop-panel">暂无变更日志</div>
        </section>
      </template>
    </div>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import PageHeader from '@/components/base/PageHeader.vue'
import AppState from '@/components/base/AppState.vue'
import AttachUpload from '@/components/AttachUpload.vue'
import {
  getEquipment,
  getEquipmentHistCounts,
  getEquipmentHistory,
  listEquipmentLogs,
  listInspectionRoutes,
  listInspectionTasks,
  type DmsEquipment,
  type DmsEquipmentLog,
  type DmsInspectionTask,
  type DmsWorkOrder
} from '@/api/dms'
import { describeRequestError } from '@/utils/request'
import type { Tone } from '@/mock/workbench'
import {
  dictOf,
  equipmentLevelMap,
  equipmentStatusMap,
  inspectionStatusMap,
  workOrderStatusMap,
  workOrderTypeMap
} from '../dict'
import { cleanFaultDescription } from '../taskChecklist'

/* 设计稿 dms-equipment-detail-v1 状态标签配色（danger #E48375 / warning #DDA65C / success #5DBB8A / primary-lift #8CB6F0，底 14%） */
const TAG_TONE_STYLE: Record<Tone, { color: string; background: string }> = {
  primary: { color: 'var(--edop-color-primary-lift)', background: 'rgba(110, 159, 232, 0.14)' },
  success: { color: 'var(--edop-color-success)', background: 'rgba(93, 187, 138, 0.14)' },
  warning: { color: 'var(--edop-color-warning)', background: 'rgba(221, 166, 92, 0.14)' },
  danger: { color: 'var(--edop-color-danger)', background: 'rgba(228, 131, 117, 0.14)' },
  neutral: { color: 'var(--edop-text-2)', background: 'rgba(255, 255, 255, 0.08)' }
}

const route = useRoute()
const router = useRouter()

const loading = ref(true)
const error = ref(false)
const errorText = ref('设备详情加载失败，请稍后重试')
const partialError = ref(false)

const equipment = ref<DmsEquipment | null>(null)

/* 履历计数（点检/保养/维修） */
const histCounts = ref({ inspectionCount: 0, pmCount: 0, repairCount: 0 })
const workOrders = ref<DmsWorkOrder[]>([])
const inspectionTasks = ref<DmsInspectionTask[]>([])
const equipmentLogs = ref<DmsEquipmentLog[]>([])

function tagStyle(meta: { tone: Tone }) {
  return TAG_TONE_STYLE[meta.tone]
}

function formatTime(value?: string) {
  if (!value) return '-'
  return value.length >= 16 ? value.slice(0, 16) : value
}

function display(value?: string | number | null) {
  if (value === undefined || value === null || value === '') return '-'
  return String(value)
}

const EQUIPMENT_CHANGE_TYPE: Record<string, string> = {
  '0': '状态变更',
  '1': '位置变更',
  '2': '部门变更',
  '3': '责任人变更',
  '4': '调拨',
  '5': '信息变更'
}

/** 变更日志标题（与 PC 台账详情「变更日志」字段同口径：fieldLabel/oldValue/newValue） */
function logTitle(log: DmsEquipmentLog) {
  const label = log.fieldLabel || EQUIPMENT_CHANGE_TYPE[log.changeType || ''] || '变更记录'
  const oldVal = (log.oldValue || '').trim()
  const newVal = (log.newValue || '').trim()
  if (oldVal && newVal) return `${label}由 ${oldVal} 变更为 ${newVal}`
  if (newVal) return `${label}变更为 ${newVal}`
  if (oldVal) return `${label}（原值 ${oldVal}）`
  return label
}

const infoItems = computed(() => {
  const item = equipment.value
  if (!item) return []
  return [
    { label: '资产编号', value: display(item.assetCode) },
    { label: '设备分类', value: display(item.categoryName) },
    { label: '型号', value: display(item.model) },
    { label: '序列号', value: display(item.serialNumber) },
    { label: '制造商', value: display(item.manufacturer) },
    { label: '供应商', value: display(item.supplier) },
    { label: '使用部门', value: display(item.deptName) },
    { label: '责任人', value: display(item.responsibleName) },
    { label: '启用日期', value: display(item.installDate) },
    { label: '质保期限', value: display(item.warrantyDate) },
    { label: '原值', value: item.originalValue != null ? `${item.originalValue} 元` : '-' },
    { label: '安装位置', value: display(item.installLocation) }
  ]
})

/** 台账附件个数（attachmentUrl 逗号分隔） */
const attachCount = computed(() =>
  String(equipment.value?.attachmentUrl || '')
    .split(',')
    .filter(Boolean).length
)

const pmOrders = computed(() =>
  workOrders.value.filter((order) => order.orderType === '1').slice(0, 4)
)
const repairOrders = computed(() =>
  workOrders.value.filter((order) => order.orderType === '0' || order.orderType === '2').slice(0, 4)
)

function goReport() {
  const item = equipment.value
  if (!item) return
  const query: Record<string, string> = {
    equipmentId: String(item.equipmentId),
    equipmentCode: item.equipmentCode || '',
    equipmentName: item.equipmentName || ''
  }
  router.push({ path: '/dms/workorder/create', query })
}

async function loadInspections(equipmentId: number) {
  const routeRes = await listInspectionRoutes({ pageNum: 1, pageSize: 500 })
  const matchedRoutes = (routeRes.rows || []).filter((item) => {
    try {
      const ids = JSON.parse(item.equipmentIds || '[]')
      return Array.isArray(ids) && ids.map((id) => Number(id)).includes(Number(equipmentId))
    } catch {
      return false
    }
  })
  if (!matchedRoutes.length) return []

  const results = await Promise.allSettled(
    matchedRoutes.slice(0, 6).map(async (item) => {
      const res = await listInspectionTasks({
        pageNum: 1,
        pageSize: 5,
        routeName: item.routeName
      })
      return (res.rows || []).filter((task) => Number(task.routeId) === Number(item.routeId))
    })
  )

  const merged = new Map<number, DmsInspectionTask>()
  results.forEach((result) => {
    if (result.status === 'fulfilled') {
      result.value.forEach((task) => merged.set(task.taskId, task))
    }
  })
  return Array.from(merged.values())
    .sort((a, b) => {
      const dateA = a.planDate || ''
      const dateB = b.planDate || ''
      if (dateA !== dateB) return dateB.localeCompare(dateA)
      return Number(b.taskId) - Number(a.taskId)
    })
    .slice(0, 4)
}

async function loadDetail() {
  loading.value = true
  error.value = false
  partialError.value = false
  try {
    const equipmentId = Number(route.params.equipmentId)
    const res = await getEquipment(equipmentId)
    equipment.value = res.data || null
    if (!equipment.value) {
      error.value = true
      errorText.value = '设备不存在或已删除'
      return
    }
    const [historyResult, inspectionResult, logResult, histResult] = await Promise.allSettled([
      getEquipmentHistory(equipmentId, { pageNum: 1, pageSize: 50 }),
      loadInspections(equipmentId),
      listEquipmentLogs({ pageNum: 1, pageSize: 20, equipmentId }),
      getEquipmentHistCounts(equipmentId)
    ])
    if (histResult.status === 'fulfilled' && histResult.value.data) {
      histCounts.value = histResult.value.data
    }
    if (historyResult.status === 'fulfilled') {
      workOrders.value = historyResult.value.rows || []
    } else {
      partialError.value = true
    }
    if (inspectionResult.status === 'fulfilled') {
      inspectionTasks.value = inspectionResult.value
    } else {
      partialError.value = true
    }
    if (logResult.status === 'fulfilled') {
      equipmentLogs.value = logResult.value.rows || []
    } else {
      partialError.value = true
    }
  } catch (err) {
    error.value = true
    errorText.value = describeRequestError(err, '设备详情加载失败，请稍后重试').text
  } finally {
    loading.value = false
  }
}

onMounted(loadDetail)
</script>

<style scoped lang="scss">
.load-error {
  display: flex;
  align-items: center;
  gap: 6px;
  padding: 9px var(--edop-space-12);
  font-size: 11px;
  color: var(--edop-color-warning);
  background: rgba(221, 166, 92, 0.1);
  border: 1px solid rgba(221, 166, 92, 0.24);
  border-radius: var(--edop-radius-8);
}

.load-error button {
  margin-left: auto;
  padding: 0;
  font-family: inherit;
  font-size: 11px;
  color: var(--edop-color-primary-lift);
  background: none;
  border: none;
}

.hero {
  padding: 9px var(--edop-card-pad) 8px;
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-card);
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);
}

.hero-head {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: var(--edop-space-12);
}

.hero-titles {
  min-width: 0;
}

.hero-name {
  margin: 0;
  overflow: hidden;
  font-size: 18px;
  font-weight: 600;
  line-height: 1.25;
  color: #fff;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.hero-code {
  margin: 3px 0 0;
  font-size: var(--edop-font-sm);
  color: var(--edop-color-primary-lift);
  letter-spacing: 0.3px;
}

.hero-tags .wms-tag {
  height: 18px;
  padding: 0 5px;
  font-size: var(--edop-font-xs);
  line-height: 18px;
  border-radius: 5px;
}

.hero-tags {
  display: flex;
  flex: none;
  flex-direction: column;
  align-items: flex-end;
  gap: 4px;
}

.hero-location {
  display: flex;
  align-items: center;
  gap: 4px;
  margin: 5px 0 0;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
}

.hero-location > .van-icon {
  flex: none;
  color: var(--edop-text-on-dark-4);
}

.hero-actions {
  display: flex;
  gap: var(--edop-card-gap);
  margin-top: 8px;
}

.hero-actions .edop-btn {
  flex: 1;
  height: 34px;
  font-size: var(--edop-font-sm);
}

/* 故障报修按钮：设计稿 btn-danger-tonal（#F3B8AD 文本 + 危险色 14% 底 26% 边框） */
.hero-actions .edop-btn--reject {
  color: #f3b8ad;
  background: rgba(228, 131, 117, 0.14);
  border: 1px solid rgba(228, 131, 117, 0.26);
}

.section {
  margin-top: var(--edop-section-gap);
}

.section-head {
  display: flex;
  align-items: center;
  gap: var(--edop-card-gap);
  margin-bottom: var(--edop-card-gap);
}

.section-title {
  display: inline-flex;
  align-items: center;
  gap: var(--edop-card-gap);
  margin: 0;
  font-size: var(--edop-font-md);
  font-weight: 500;
  color: #fff;
}

.section-title::before {
  content: '';
  flex: none;
  width: 3px;
  height: 14px;
  border-radius: 2px;
  background: var(--edop-color-warning);
}

.section-hint {
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
}

.section-more {
  display: inline-flex;
  align-items: center;
  gap: 2px;
  margin-left: auto;
  padding: 2px 0;
  font-family: inherit;
  font-size: var(--edop-font-sm);
  color: var(--edop-color-primary-lift);
  background: none;
  border: none;
}

.info-grid {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 1px;
  overflow: hidden;
  background: var(--edop-dark-border-weak);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-card);
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);
}

.info-item {
  display: flex;
  flex-direction: column;
  gap: 4px;
  min-width: 0;
  padding: 10px var(--edop-space-12);
  background: var(--edop-surface-1);
}

.info-label {
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

.info-value {
  overflow: hidden;
  font-size: var(--edop-font-size-12);
  color: var(--edop-text-on-dark);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.record-panel {
  padding: 2px var(--edop-space-16);
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-card);
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);
}

.record-row {
  position: relative;
  display: flex;
  align-items: center;
  gap: var(--edop-card-gap);
  width: 100%;
  padding: 8px var(--edop-card-pad);
  font-family: inherit;
  text-align: left;
  background: none;
  border: none;
}

.record-row:active {
  background: rgba(255, 255, 255, 0.035);
}

.record-row + .record-row::before {
  content: '';
  position: absolute;
  top: 0;
  right: var(--edop-card-pad);
  left: var(--edop-card-pad);
  height: 1px;
  background: var(--edop-dark-border-weak);
}

.log-row {
  display: flex;
  align-items: center;
  gap: var(--edop-card-gap);
  width: 100%;
  padding: 8px var(--edop-card-pad);
}

.log-row + .log-row::before {
  content: '';
  position: absolute;
  top: 0;
  right: var(--edop-card-pad);
  left: var(--edop-card-pad);
  height: 1px;
  background: var(--edop-dark-border-weak);
}

.log-row {
  position: relative;
}

.log-row + .log-row {
  border-top: none;
}

.record-main {
  display: flex;
  flex: 1;
  flex-direction: column;
  gap: 4px;
  min-width: 0;
}

.record-title {
  overflow: hidden;
  font-size: var(--edop-font-sm);
  font-weight: 500;
  line-height: 1.3;
  color: #fff;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.record-meta {
  overflow: hidden;
  font-size: var(--edop-font-xs);
  line-height: 1.3;
  color: var(--edop-text-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.record-side {
  display: flex;
  flex: none;
  flex-direction: column;
  align-items: flex-end;
  gap: 4px;
}

.record-side .wms-tag {
  height: 18px;
  padding: 0 5px;
  font-size: var(--edop-font-xs);
  line-height: 18px;
  border-radius: 5px;
}

.record-time {
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
  font-variant-numeric: tabular-nums;
  white-space: nowrap;
}

.record-empty {
  padding: 24px var(--edop-space-16);
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
  text-align: center;
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-card);
}

.attach-panel {
  padding: 8px var(--edop-card-pad);
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-card);
}

/* 履历计数（设计稿 .hist：点检/保养/维修 三格） */
.hist {
  display: flex;
  margin-top: var(--edop-section-gap);
  padding: 8px 0;
  border-top: 1px solid var(--edop-dark-border-weak);
}

.hist-i {
  position: relative;
  display: flex;
  flex: 1;
  flex-direction: column;
  align-items: center;
  gap: 1px;
}

.hist-i + .hist-i::before {
  content: '';
  position: absolute;
  top: 50%;
  left: 0;
  width: 1px;
  height: 24px;
  background: rgba(255, 255, 255, 0.1);
  transform: translateY(-50%);
}

.hist-n {
  font-size: 17px;
  font-weight: 600;
  line-height: 1.2;
  color: var(--edop-text-on-dark);
  font-variant-numeric: tabular-nums;
}

.hist-l {
  font-size: 10px;
  color: var(--edop-text-3);
  line-height: 1.2;
}
</style>
