<template>
  <div class="wms-page edop-dark-page" :class="{ 'has-action': !completed }">
    <PageHeader
      :title="completed ? '点检详情' : '执行点检'"
      :subtitle="task ? task.taskNo : '按路线模板逐项录入'"
      fallback="/dms/inspection"
    />

    <div class="wms-content">
      <AppState v-if="loading" type="loading" text="加载点检任务" />
      <AppState v-else-if="error" type="error" :text="errorText" @retry="loadDetail" />

      <template v-else-if="task">
        <!-- 任务头（对齐 dms-inspection-exec-v1 .ov） -->
        <section class="ov edop-panel">
          <div class="ov-top">
            <h2 class="ov-name">{{ task.routeName || '未命名路线' }}</h2>
            <span
              v-if="task.overdueFlag === '1'"
              class="wms-tag"
              :style="tagStyle({ tone: 'danger' })"
            >
              逾期
            </span>
            <span
              class="wms-tag"
              :style="tagStyle(dictOf(inspectionStatusMap, task.taskStatus))"
            >
              {{ dictOf(inspectionStatusMap, task.taskStatus).label }}
            </span>
          </div>
          <p class="ov-no wms-mono">{{ task.taskNo }}</p>
          <div class="ov-meta">
            <span>计划 <b>{{ task.planDate || '-' }}</b></span>
            <span>点检人 <b>{{ task.inspectorName || '-' }}</b></span>
            <span v-if="task.startTime">开始 {{ formatTime(task.startTime) }}</span>
            <span v-if="task.completeTime">完成 {{ formatTime(task.completeTime) }}</span>
            <span class="sp" />
            <span>{{ groups.length }} 台 · {{ totalCount }} 项</span>
          </div>
          <div v-if="!completed" class="bar-row">
            <span class="bar-txt">已填 <b>{{ filledCount }}</b> / {{ totalCount }} 项</span>
            <span class="bar"><i :style="{ width: `${progressPercent}%` }" /></span>
            <span class="bar-num">{{ progressPercent }}%</span>
          </div>
        </section>

        <!-- 设备分组 + 逐项点检（.grp / .it） -->
        <section v-for="(group, groupIndex) in groups" :key="groupIndex" class="grp edop-panel">
          <div class="grp-head">
            <span class="grp-idx">{{ groupIndex + 1 }}</span>
            <span class="grp-name">{{ group.equipmentName }}</span>
            <span v-if="group.equipmentCode" class="grp-code wms-mono">{{ group.equipmentCode }}</span>
            <button
              v-if="!completed"
              type="button"
              class="grp-act"
              @click="group.items.forEach((item) => { item.abnormal = false })"
            >
              <van-icon name="passed" size="10" />
              全正常
            </button>
          </div>

          <div
            v-for="(item, itemIndex) in group.items"
            :key="itemIndex"
            class="it"
            :class="{ 'is-bad': item.abnormal }"
          >
            <div class="it-main">
              <span class="it-idx">{{ itemIndex + 1 }}</span>
              <span class="it-name">{{ item.item }}</span>
              <span
                v-if="completed"
                class="wms-tag"
                :style="tagStyle({ tone: item.abnormal ? 'danger' : 'success' })"
              >
                {{ item.abnormal ? '异常' : '正常' }}
              </span>
              <button
                v-else
                type="button"
                class="st"
                :class="{
                  ok: !item.abnormal && String(item.value || '').trim() !== '',
                  bad: item.abnormal
                }"
                @click="item.abnormal = !item.abnormal"
              >
                <van-icon :name="item.abnormal ? 'warning-o' : 'passed'" size="11" />
                {{ item.abnormal ? '异常' : String(item.value || '').trim() !== '' ? '正常' : '未填写' }}
              </button>
            </div>

            <template v-if="completed">
              <p class="exec-value">{{ item.value || '—' }}</p>
              <p v-if="item.abnormalDesc" class="exec-desc">异常说明：{{ item.abnormalDesc }}</p>
            </template>
            <template v-else>
              <textarea
                v-model="item.value"
                class="it-area"
                rows="2"
                placeholder="请填写实际点检情况，如：运行正常、无渗漏异响"
              />
              <div v-if="item.abnormal" class="it-body">
                <textarea
                  v-model="item.abnormalDesc"
                  class="it-area bad"
                  rows="2"
                  placeholder="必填：请描述异常情况"
                />
                <div class="it-tools">
                  <span class="it-hint">异常项提交后生成整改工单</span>
                </div>
              </div>
            </template>
          </div>
        </section>

        <div v-if="!groups.length" class="empty-tip">
          该路线未配置点检项，暂无录入内容
        </div>

        <!-- 现场照片（与 PC 执行页照片上传同口径：photoUrls 存文件名 JSON 数组） -->
        <section v-if="!completed" class="grp edop-panel">
          <div class="panel-head">
            <span class="g-bar" />
            <h2>现场照片</h2>
            <span class="head-spacer" />
            <span class="panel-sub">{{ photoFiles.length }} / 9</span>
          </div>
          <div class="shots">
            <van-uploader
              v-model="photoFiles"
              :max-count="9"
              :max-size="10 * 1024 * 1024"
              :disabled="submitting"
              upload-text="拍照 / 相册"
              @oversize="onPhotoOversize"
              :after-read="afterPhotoRead"
            />
          </div>
          <p class="photo-hint">支持拍照或从相册选取，单张不超过 10MB</p>
        </section>
      </template>
    </div>

    <div v-if="!loading && !error && task && !completed" class="action-bar">
      <div class="action-info">
        <span class="action-label">逐项填写后提交</span>
        <span class="action-sub">异常项将按设备自动生成整改工单</span>
      </div>
      <button
        type="button"
        class="action-btn edop-btn edop-btn--lg edop-btn--primary"
        :disabled="submitting"
        @click="submit"
      >
        {{ submitting ? '提交中...' : '提交点检结果' }}
      </button>
    </div>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { showToast } from 'vant'
import PageHeader from '@/components/base/PageHeader.vue'
import AppState from '@/components/base/AppState.vue'
import {
  completeInspectionTask,
  getEquipment,
  getInspectionRoute,
  getInspectionTask,
  startInspectionTask,
  type DmsInspectionTask
} from '@/api/dms'
import { describeRequestError, upload } from '@/utils/request'
import type { Tone } from '@/mock/workbench'
import { dictOf, inspectionStatusMap } from '../dict'

/* 设计稿 dms-inspection-exec-v1 状态标签配色（与 inspection/index.vue 一致，底 14%） */
const TAG_TONE_STYLE: Record<Tone, { color: string; background: string }> = {
  primary: { color: 'var(--edop-color-primary-lift)', background: 'rgba(110, 159, 232, 0.14)' },
  success: { color: 'var(--edop-color-success)', background: 'rgba(93, 187, 138, 0.14)' },
  warning: { color: 'var(--edop-color-warning)', background: 'rgba(221, 166, 92, 0.14)' },
  danger: { color: 'var(--edop-color-danger)', background: 'rgba(228, 131, 117, 0.14)' },
  neutral: { color: 'var(--edop-text-2)', background: 'rgba(255, 255, 255, 0.08)' }
}

interface ExecItem {
  item: string
  value: string
  abnormal: boolean
  abnormalDesc: string
}

interface ExecGroup {
  equipmentId?: number
  equipmentCode?: string
  equipmentName: string
  items: ExecItem[]
}

const route = useRoute()
const router = useRouter()

const loading = ref(true)
const error = ref(false)
const errorText = ref('点检任务加载失败，请稍后重试')
const submitting = ref(false)
const task = ref<DmsInspectionTask | null>(null)
const groups = ref<ExecGroup[]>([])
const photoFiles = ref<any[]>([])

const completed = computed(() => task.value?.taskStatus === '2')
const totalCount = computed(() =>
  groups.value.reduce((sum, group) => sum + group.items.length, 0)
)
const filledCount = computed(() =>
  groups.value.reduce(
    (sum, group) =>
      sum + group.items.filter((item) => String(item.value || '').trim() !== '').length,
    0
  )
)
const progressPercent = computed(() =>
  totalCount.value ? Math.round((filledCount.value / totalCount.value) * 100) : 0
)

function tagStyle(meta: { tone: Tone }) {
  return TAG_TONE_STYLE[meta.tone]
}

/* ===== 现场照片上传（与 PC 上传组件同口径：photoUrls 存 fileName JSON 数组） ===== */
function onPhotoOversize() {
  showToast('照片大小不能超过 10MB')
}

async function afterPhotoRead(item: any) {
  item.status = 'uploading'
  item.message = '上传中'
  try {
    const res = await upload(item.file as File)
    item.status = 'done'
    item.message = ''
    item.fileName = res.fileName || res.newFileName || res.url || ''
  } catch {
    item.status = 'failed'
    item.message = '上传失败'
    const index = photoFiles.value.indexOf(item)
    if (index >= 0) photoFiles.value.splice(index, 1)
    showToast('照片上传失败，请重试')
  }
}

/** 已上传成功的文件名列表（PC parsePhotos 读 JSON 数组，同口径） */
const uploadedPhotoNames = computed(() =>
  photoFiles.value
    .filter((item) => item.status === 'done' && item.fileName)
    .map((item) => item.fileName as string)
)

function formatTime(value?: string) {
  if (!value) return '-'
  return value.length >= 16 ? value.slice(0, 16) : value
}

function parseJson(value?: string) {
  if (!value) return null
  try {
    return JSON.parse(value)
  } catch {
    return null
  }
}

function toExecItem(source: any): ExecItem {
  const rawValue = source?.value != null ? String(source.value) : String(source?.result ?? '')
  const isAbnormalTag = rawValue === '异常' || rawValue === '正常'
  return {
    item: source?.item || '',
    value: isAbnormalTag ? '' : rawValue,
    abnormal:
      source?.abnormal === true ||
      source?.normal === false ||
      source?.result === 'abnormal' ||
      source?.result === '异常' ||
      String(source?.abnormal) === 'true',
    abnormalDesc: source?.abnormalDesc || source?.abnormalNote || ''
  }
}

function initItems(items: any[]): ExecItem[] {
  return (items || []).map((item) => ({
    item: item?.item || '',
    value: '',
    abnormal: false,
    abnormalDesc: ''
  }))
}

function splitName(rawName?: string) {
  const name = rawName || ''
  const parts = name.split(' - ')
  if (parts.length > 1) {
    return { code: parts[0].trim(), name: parts.slice(1).join(' - ').trim() }
  }
  return { code: '', name }
}

function buildGroups(parsed: any): ExecGroup[] {
  if (Array.isArray(parsed)) {
    return [
      {
        equipmentName: '通用检查项',
        items: initItems(parsed)
      }
    ]
  }
  const commonItems = initItems(parsed?.common || [])
  const devices: ExecGroup[] = (parsed?.devices || []).map((device: any) => {
    const split = splitName(device?.equipmentName)
    return {
      equipmentId: device?.equipmentId,
      equipmentCode: device?.equipmentCode || split.code,
      equipmentName:
        split.name || (device?.equipmentId ? `设备 #${device.equipmentId}` : '通用检查项'),
      items: [...commonItems.map((item) => ({ ...item })), ...initItems(device?.items || [])]
    }
  })
  if (!devices.length && commonItems.length) {
    return [{ equipmentName: '通用检查项', items: commonItems }]
  }
  return devices
}

function buildViewGroups(parsed: any): ExecGroup[] {
  if (Array.isArray(parsed)) {
    return [{ equipmentName: '通用检查项', items: parsed.map(toExecItem) }]
  }
  const commonItems = (parsed?.common || []).map(toExecItem)
  const hasCommonFilled = commonItems.some(
    (item: ExecItem) => item.value !== '' || item.abnormal || item.abnormalDesc
  )
  const devices: ExecGroup[] = (parsed?.devices || []).map((device: any) => {
    const split = splitName(device?.equipmentName)
    const ownItems = (device?.items || []).map(toExecItem)
    return {
      equipmentId: device?.equipmentId,
      equipmentCode: device?.equipmentCode || split.code,
      equipmentName:
        split.name || (device?.equipmentId ? `设备 #${device.equipmentId}` : '通用检查项'),
      items: hasCommonFilled ? [...commonItems, ...ownItems] : ownItems
    }
  })
  if (!devices.length && commonItems.length) {
    return [{ equipmentName: '通用检查项', items: commonItems }]
  }
  return devices
}

function restoreItem(target: ExecItem, source: any) {
  target.value =
    source?.value != null
      ? String(source.value)
      : source?.result != null
        ? String(source.result)
        : ''
  target.abnormal =
    source?.abnormal === true ||
    source?.normal === false ||
    source?.result === 'abnormal' ||
    source?.result === '异常'
  target.abnormalDesc = source?.abnormalDesc || source?.abnormalNote || ''
}

async function fillEquipmentNames(target: ExecGroup[]) {
  const missing = target.filter(
    (group) =>
      group.equipmentId && (!group.equipmentName || group.equipmentName.startsWith('设备 #'))
  )
  if (!missing.length) return
  const results = await Promise.allSettled(
    missing.map((group) => getEquipment(group.equipmentId as number))
  )
  results.forEach((result, index) => {
    if (result.status !== 'fulfilled' || !result.value.data) return
    const equipment = result.value.data
    missing[index].equipmentName = equipment.equipmentName || missing[index].equipmentName
    missing[index].equipmentCode = equipment.equipmentCode || missing[index].equipmentCode
  })
}

function restoreGroups(parsed: any) {
  if (!parsed) return
  const isArray = Array.isArray(parsed)
  const prevCommon = isArray ? parsed : parsed.common || []
  const prevDevices = isArray ? [] : parsed.devices || []
  const hasCommon = !isArray && prevCommon.length > 0
  if (hasCommon) {
    groups.value.forEach((group) => {
      prevCommon.forEach((source: any, index: number) => {
        if (group.items[index]) restoreItem(group.items[index], source)
      })
    })
  }
  prevDevices.forEach((device: any, deviceIndex: number) => {
    const group = groups.value[deviceIndex]
    if (!group) return
    ;(device.items || []).forEach((source: any, itemIndex: number) => {
      const target = group.items[hasCommon ? prevCommon.length + itemIndex : itemIndex]
      if (target) restoreItem(target, source)
    })
  })
}

function defaultGroup(): ExecGroup[] {
  return [
    {
      equipmentName: '通用检查项',
      items: [{ item: '通用检查', value: '', abnormal: false, abnormalDesc: '' }]
    }
  ]
}

async function loadDetail() {
  loading.value = true
  error.value = false
  try {
    const taskId = String(route.params.taskId)
    const res = await getInspectionTask(taskId)
    task.value = res.data || null
    if (!task.value) {
      error.value = true
      errorText.value = '点检任务不存在或已删除'
      return
    }

    if (task.value.taskStatus === '0') {
      await startInspectionTask(taskId)
      task.value.taskStatus = '1'
      if (!task.value.startTime) {
        const now = new Date()
        const pad = (value: number) => String(value).padStart(2, '0')
        task.value.startTime = `${now.getFullYear()}-${pad(now.getMonth() + 1)}-${pad(now.getDate())} ${pad(now.getHours())}:${pad(now.getMinutes())}:${pad(now.getSeconds())}`
      }
    }

    let template: any = null
    if (task.value.routeId) {
      try {
        const routeRes = await getInspectionRoute(task.value.routeId)
        template = parseJson(routeRes.data?.inspectionItems)
      } catch {
        template = null
      }
    }

    if (task.value.taskStatus === '2') {
      const parsed = parseJson(task.value.resultData)
      if (parsed) groups.value = buildViewGroups(parsed)
      else groups.value = template ? buildGroups(template) : []
    } else {
      groups.value = template ? buildGroups(template) : defaultGroup()
      if (task.value.resultData) restoreGroups(parseJson(task.value.resultData))
    }
    await fillEquipmentNames(groups.value)
  } catch (err) {
    error.value = true
    errorText.value = describeRequestError(err, '点检任务加载失败，请稍后重试').text
  } finally {
    loading.value = false
  }
}

async function submit() {
  if (!task.value) return
  const allItems = groups.value.flatMap((group) => group.items)
  if (!allItems.length) {
    showToast('当前路线没有可提交的点检项')
    return
  }
  const unfilled = allItems.find((item) => String(item.value || '').trim() === '')
  if (unfilled) {
    showToast(`检查项「${unfilled.item}」请填写巡检内容`)
    return
  }
  const abnormalWithoutDesc = allItems.find(
    (item) => item.abnormal && String(item.abnormalDesc || '').trim() === ''
  )
  if (abnormalWithoutDesc) {
    showToast(`检查项「${abnormalWithoutDesc.item}」标记为异常，请填写异常说明`)
    return
  }
  if (photoFiles.value.some((item) => item.status === 'uploading')) {
    showToast('照片上传中，请稍候再提交')
    return
  }

  const abnormalCount = allItems.filter((item) => item.abnormal).length
  const resultData = {
    common: [],
    devices: groups.value.map((group) => ({
      equipmentId: group.equipmentId,
      equipmentName: group.equipmentName,
      items: group.items.map((item) => ({
        item: item.item,
        value: item.value.trim(),
        abnormal: item.abnormal,
        abnormalDesc: item.abnormalDesc.trim()
      }))
    }))
  }

  submitting.value = true
  try {
    await completeInspectionTask({
      taskId: task.value.taskId,
      taskNo: task.value.taskNo,
      taskStatus: '2',
      abnormalCount,
      resultData: JSON.stringify(resultData),
      photoUrls: uploadedPhotoNames.value.length
        ? JSON.stringify(uploadedPhotoNames.value)
        : null,
      inspectorId: task.value.inspectorId,
      inspectorName: task.value.inspectorName
    })
    showToast(
      abnormalCount > 0
        ? `点检完成，发现 ${abnormalCount} 个异常项，已生成整改工单`
        : '点检完成，一切正常'
    )
    router.replace('/dms/inspection')
  } catch {
    // 请求层已统一提示
  } finally {
    submitting.value = false
  }
}

onMounted(loadDetail)
</script>

<style scoped lang="scss">
.has-action {
  padding-bottom: calc(var(--edop-safe-area-bottom) + 96px);
}

/* 点检执行页（对齐 dms-inspection-exec-v1：ov 任务头 + grp 分组 + it 点检项） */

/* 卡片基底：surface-1 + 描边 + inset 高光 */
.ov,
.grp {
  overflow: hidden;
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-card);
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);
}

.ov {
  margin-top: var(--edop-section-gap);
  padding: 9px var(--edop-card-pad) 8px;
}

.grp {
  margin-top: var(--edop-card-gap);
}

.ov-top {
  display: flex;
  align-items: flex-start;
  gap: 6px;
}

.ov-name {
  flex: 1;
  min-width: 0;
  margin: 0;
  overflow: hidden;
  font-size: var(--edop-font-lg);
  font-weight: 600;
  line-height: 1.3;
  color: #fff;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.ov .wms-tag {
  height: 18px;
  padding: 0 5px;
  font-size: var(--edop-font-xs);
  line-height: 18px;
  border-radius: 5px;
}

.ov-no {
  margin: 2px 0 0;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
  letter-spacing: 0.2px;
}

.ov-meta {
  display: flex;
  align-items: center;
  flex-wrap: wrap;
  gap: 4px 6px;
  margin-top: 4px;
  font-size: var(--edop-font-xs);
  color: var(--edop-text-3);
}

.ov-meta b {
  font-weight: 500;
  color: var(--edop-text-2);
}

.ov-meta .sp {
  flex: 1;
}

.bar-row {
  display: flex;
  align-items: center;
  gap: 6px;
  margin-top: 7px;
  padding-top: 7px;
  border-top: 1px solid rgba(255, 255, 255, 0.1);
}

.bar-txt {
  flex: none;
  font-size: var(--edop-font-xs);
  color: var(--edop-text-2);
}

.bar-txt b {
  font-weight: 600;
  color: #fff;
  font-variant-numeric: tabular-nums;
}

.bar {
  flex: 1;
  height: 4px;
  overflow: hidden;
  background: rgba(255, 255, 255, 0.08);
  border-radius: 2px;
}

.bar i {
  display: block;
  height: 100%;
  background: var(--edop-color-primary);
  border-radius: 2px;
  transition: width var(--edop-duration) var(--edop-ease);
}

.bar-num {
  flex: none;
  font-size: var(--edop-font-xs);
  color: var(--edop-color-primary-lift);
  font-variant-numeric: tabular-nums;
}

/* 设备分组卡头 */
.grp-head {
  display: flex;
  align-items: center;
  gap: 5px;
  padding: 7px var(--edop-card-pad);
  border-bottom: 1px solid rgba(255, 255, 255, 0.1);
}

.grp-idx {
  display: grid;
  flex: none;
  place-items: center;
  width: 15px;
  height: 15px;
  font-size: 9px;
  font-weight: 600;
  color: #fff;
  background: rgba(255, 255, 255, 0.1);
  border-radius: 5px;
}

.grp-name {
  flex: 1;
  min-width: 0;
  overflow: hidden;
  font-size: var(--edop-font-sm);
  font-weight: 500;
  color: #fff;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.grp-code {
  flex: none;
  font-size: 10px;
  color: var(--edop-text-4);
}

.grp-act {
  display: inline-flex;
  flex: none;
  align-items: center;
  gap: 3px;
  height: 22px;
  padding: 0 7px;
  font-family: inherit;
  font-size: 10px;
  color: var(--edop-color-success-lift);
  cursor: pointer;
  background: rgba(93, 187, 138, 0.1);
  border: 1px solid rgba(93, 187, 138, 0.22);
  border-radius: 7px;
}

/* 点检项：正常收缩一行，异常展开说明 */
.it {
  position: relative;
  padding: 0 var(--edop-card-pad);
}

.it + .it {
  border-top: 1px solid var(--edop-dark-border-weak);
}

.it-main {
  display: flex;
  align-items: center;
  gap: 6px;
  min-height: 36px;
  padding: 5px 0;
}

.it-idx {
  flex: none;
  width: 12px;
  font-size: 10px;
  color: var(--edop-text-4);
  font-variant-numeric: tabular-nums;
}

.it-name {
  flex: 1;
  min-width: 0;
  font-size: var(--edop-font-sm);
  line-height: 1.35;
  color: var(--edop-text-2);
}

.it.is-bad .it-name {
  color: #fff;
}

.it .wms-tag {
  height: 18px;
  padding: 0 5px;
  font-size: var(--edop-font-xs);
  line-height: 18px;
  border-radius: 5px;
}

.st {
  display: inline-flex;
  flex: none;
  align-items: center;
  gap: 2px;
  height: 24px;
  padding: 0 7px;
  font-family: inherit;
  font-size: var(--edop-font-xs);
  color: var(--edop-text-3);
  cursor: pointer;
  background: rgba(255, 255, 255, 0.05);
  border: 1px solid transparent;
  border-radius: 7px;
}

.st.ok {
  color: var(--edop-color-success-lift);
  background: rgba(93, 187, 138, 0.12);
  border-color: rgba(93, 187, 138, 0.24);
}

.st.bad {
  color: #f3b8ad;
  background: rgba(228, 131, 117, 0.14);
  border-color: rgba(228, 131, 117, 0.26);
}

.it-area {
  width: calc(100% - 18px);
  margin: 0 0 7px 18px;
  padding: 6px 8px;
  font-family: inherit;
  font-size: var(--edop-font-sm);
  line-height: 1.5;
  color: #fff;
  resize: none;
  outline: none;
  background: rgba(255, 255, 255, 0.04);
  border: 1px solid var(--edop-border);
  border-radius: 8px;
}

.it-area::placeholder {
  color: var(--edop-text-3);
}

.it-area:focus {
  border-color: rgba(110, 159, 232, 0.5);
}

.it-area.bad {
  background: rgba(228, 131, 117, 0.05);
  border-color: rgba(228, 131, 117, 0.32);
}

.it-body {
  padding: 0 0 7px 18px;
}

.it-tools {
  display: flex;
  align-items: center;
  gap: 5px;
  margin-top: 4px;
}

.it-hint {
  margin-left: auto;
  font-size: 9.5px;
  color: var(--edop-text-3);
}

/* 已完成态回显 */
.exec-value {
  margin: 0 0 7px 18px;
  font-size: var(--edop-font-sm);
  line-height: 1.6;
  color: var(--edop-text-2);
  white-space: pre-wrap;
}

.exec-desc {
  margin: 0 0 7px 18px;
  font-size: var(--edop-font-xs);
  line-height: 1.6;
  color: #f3b8ad;
}

/* panel-head（卡头） */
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

.panel-sub {
  margin: 0;
  font-size: var(--edop-font-sm);
  line-height: 1.2;
  color: var(--edop-text-3);
}

.head-spacer {
  flex: 1;
}

/* 现场照片 */
.shots {
  padding: 8px var(--edop-card-pad) 2px;
}

.photo-hint {
  margin: 0;
  padding: 0 var(--edop-card-pad) 8px;
  font-size: 10px;
  color: var(--edop-text-3);
}

/* 空态 */
.empty-tip {
  margin-top: var(--edop-card-gap);
  padding: 18px 12px;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
  text-align: center;
  background: rgba(255, 255, 255, 0.02);
  border: 1px dashed rgba(255, 255, 255, 0.1);
  border-radius: var(--edop-radius-inner);
}

/* 暗色主题下的上传组件 */
.grp :deep(.van-uploader__preview) {
  background: rgba(255, 255, 255, 0.05);
}

.grp :deep(.van-uploader__upload) {
  background: rgba(255, 255, 255, 0.05);
  border: 1px dashed var(--edop-border);
}

.grp :deep(.van-uploader__upload-text) {
  color: var(--edop-text-3);
}

.action-bar {
  position: fixed;
  right: 0;
  bottom: 0;
  left: 0;
  z-index: 30;
  display: flex;
  align-items: center;
  gap: var(--edop-card-gap);
  padding: 10px var(--edop-page-x) calc(var(--edop-safe-area-bottom) + 10px);
  background: rgba(15, 20, 28, 0.94);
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
  color: #fff;
  line-height: 1.3;
}

.action-sub {
  font-size: 10px;
  color: rgba(255, 255, 255, 0.38);
  line-height: 1.3;
}

/* 提交按钮样式由公共类 edop-btn--lg/-primary 提供，自有宽度靠右 */
</style>
