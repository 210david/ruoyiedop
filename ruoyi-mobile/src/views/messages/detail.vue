<template>
  <div class="wms-page msg-detail-page edop-dark-page">
    <PageHeader title="消息详情" fallback="/messages" />

    <div class="wms-content">
      <AppState v-if="loading" type="loading" text="加载消息" />
      <AppState
        v-if="error && !loading"
        type="error"
        :text="error"
        @retry="loadDetail"
      />

      <template v-if="detail">
        <!-- 基本信息（PC 详情基本信息卡同口径字段） -->
        <section class="detail-card">
          <div class="card-head">
            <h2 class="card-title">基本信息</h2>
          </div>
          <div class="card-body">
            <div class="field field-full">
              <span class="field-label">消息标题</span>
              <span class="field-value title">{{ detail.messageTitle || '未命名消息' }}</span>
            </div>
            <div class="field-row">
              <div class="field">
                <span class="field-label">消息类型</span>
                <span class="field-value">
                  <span class="type-tag" :style="tagStyle(kindToneOf(detail))">
                    {{ dictLabel(typeDict, detail.messageType, '消息') }}
                  </span>
                </span>
              </div>
              <div class="field">
                <span class="field-label">消息级别</span>
                <span class="field-value">
                  <span class="type-tag" :class="levelClassOf(detail)">{{ levelLabelOf(detail) }}</span>
                </span>
              </div>
            </div>
            <div class="field-row">
              <div class="field">
                <span class="field-label">业务来源</span>
                <span class="field-value" :class="{ muted: !detail.bizSource }">
                  {{ detail.bizSource ? dictLabel(sourceDict, detail.bizSource, detail.bizSource) : '暂无' }}
                </span>
              </div>
              <div class="field">
                <span class="field-label">业务ID</span>
                <span class="field-value" :class="{ muted: detail.bizId == null }">{{ detail.bizId ?? '暂无' }}</span>
              </div>
            </div>
            <div class="field-row">
              <div class="field">
                <span class="field-label">处理入口</span>
                <span class="field-value" :class="{ muted: !detail.bizEntryName }">{{ detail.bizEntryName || '暂无' }}</span>
              </div>
              <div class="field">
                <span class="field-label">状态</span>
                <span class="field-value">
                  <span v-if="isHandled(detail)" class="type-tag handled">已处理</span>
                  <span v-else class="type-tag" :class="detail.isRead ? 'read' : 'unread'">
                    {{ detail.isRead ? '已读' : '未读' }}
                  </span>
                </span>
              </div>
            </div>
            <div class="field field-full">
              <span class="field-label">通知时间</span>
              <span class="field-value">{{ detail.createTime || '—' }}</span>
            </div>
            <div class="field field-full">
              <span class="field-label">消息编号</span>
              <span class="field-value mono">#{{ detail.messageId }}</span>
            </div>
          </div>
        </section>

        <!-- 消息内容（PC 富文本同口径渲染） -->
        <section class="detail-card">
          <div class="card-head">
            <h2 class="card-title">消息内容</h2>
          </div>
          <div class="card-body">
            <div v-if="hasContent" class="msg-content" v-html="detail.messageContent" />
            <p v-else class="content-empty">暂无内容</p>
          </div>
        </section>
      </template>
    </div>

    <!-- 底部主操作：能解析出业务详情路由才显示 -->
    <div v-if="detail && targetRoute" class="detail-footer">
      <button type="button" class="primary-btn edop-btn edop-btn--lg edop-btn--primary" :disabled="jumping" @click="goTarget">
        {{ actionLabel }}
      </button>
    </div>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import PageHeader from '@/components/base/PageHeader.vue'
import AppState from '@/components/base/AppState.vue'
import {
  getMessageDetail,
  markMessageRead,
  type SysMessageItem
} from '@/api/message'
import { getDicts, dictLabel, type DictItem } from '@/api/dict'
import useNoticeStore from '@/store/modules/notice'
import { tonePalette } from '@/utils/tone'
import type { Tone } from '@/mock/workbench'

const route = useRoute()
const router = useRouter()
const notice = useNoticeStore()

const detail = ref<SysMessageItem | null>(null)
const loading = ref(false)
const error = ref('')
const jumping = ref(false)

const typeDict = ref<DictItem[]>([])
const levelDict = ref<DictItem[]>([])
const sourceDict = ref<DictItem[]>([])

const kindMap: Record<string, Tone> = { '1': 'success', '2': 'danger', '3': 'warning', '4': 'primary' }

function kindToneOf(item: SysMessageItem) {
  return kindMap[item.messageType || '1'] ?? 'neutral'
}
function tagStyle(tone: Tone) {
  return { color: tonePalette[tone].color, background: tonePalette[tone].bg }
}
function levelLabelOf(item: SysMessageItem) {
  return dictLabel(levelDict.value, item.messageLevel, '普通')
}
function levelClassOf(item: SysMessageItem) {
  const map: Record<string, string> = { '1': '1', '2': '2', '3': '3' }
  return `level-${map[item.messageLevel || '1'] || '1'}`
}
function isHandled(item: SysMessageItem) {
  return item.bizHandled === '1' || (item.bizHandled as unknown as boolean) === true
}

const hasContent = computed(() => {
  const content = detail.value?.messageContent
  return content != null && String(content).trim() !== ''
})

/** 是否已办理的流程消息（流程已办结只能看流程详情） */
const flowHandled = computed(() => (detail.value ? isHandled(detail.value) : false))

const actionLabel = computed(() => {
  if (!detail.value) return ''
  if (isFlowTarget.value && flowHandled.value) return '查看流程详情'
  return `前往${detail.value.bizEntryName || '处理'}`
})

/* ===== redirectUrl → 移动端业务详情路由映射 ===== */
interface ParsedRedirect {
  path: string
  query: Record<string, string>
}

function parseRedirect(raw: string): ParsedRedirect {
  const [path = '', queryString] = String(raw).split('?')
  const query: Record<string, string> = {}
  if (queryString) {
    queryString.split('&').forEach((pair) => {
      const [k, v] = pair.split('=')
      if (k) query[decodeURIComponent(k)] = v ? decodeURIComponent(v) : ''
    })
  }
  return { path, query }
}

const isFlowTarget = ref(false)

/** PC 端 redirectUrl 解析为移动端详情路由；无法映射时返回 null（不显示按钮） */
function resolveTarget(item: SysMessageItem): string | null {
  if (!item.redirectUrl) return null
  const { path, query } = parseRedirect(item.redirectUrl)
  const id = query.id
  switch (path) {
    // 审批类：未办理 → 流程办理详情；已办理 → 流程实例详情（与 PC handleRedirect 同口径）
    case '/flow/task/handle':
      isFlowTarget.value = true
      if (flowHandled.value) {
        return query.instanceId ? `/flow/instance/${query.instanceId}` : null
      }
      return query.taskId ? `/flow/task/${query.taskId}` : null
    // 设备工单类
    case '/dms/workorder/list':
    case '/dms/workorder/detail':
      isFlowTarget.value = false
      return id ? `/dms/workorder/${id}` : null
    // 入库单类
    case '/wms/inbound/order':
    case '/wms/inbound/detail':
      isFlowTarget.value = false
      return id ? `/wms/inbound/${id}` : null
    // 出库单类
    case '/wms/outbound/index':
    case '/wms/outbound/detail':
      isFlowTarget.value = false
      return id ? `/wms/outbound/${id}` : null
    // 盘点作业
    case '/wms/stocktake/task':
      isFlowTarget.value = false
      return id ? `/wms/stocktake/${id}` : null
    default:
      // 移库等无移动端详情页的业务，不显示跳转按钮
      isFlowTarget.value = false
      return null
  }
}

const targetRoute = computed(() => (detail.value ? resolveTarget(detail.value) : null))

async function loadDetail() {
  const messageId = route.params.messageId as string
  loading.value = true
  error.value = ''
  try {
    const res = await getMessageDetail(messageId)
    detail.value = res.data || null
    // 打开消息即标记已读（与 PC open() 同口径）
    if (detail.value && !detail.value.isRead) {
      try {
        await markMessageRead(messageId)
        detail.value.isRead = true
        notice.refreshUnread()
      } catch {
        // 已读标记失败不阻断浏览
      }
    }
  } catch {
    error.value = '消息加载失败，请稍后重试'
    detail.value = null
  } finally {
    loading.value = false
  }
}

async function goTarget() {
  if (!targetRoute.value || jumping.value) return
  jumping.value = true
  try {
    await router.push(targetRoute.value)
  } finally {
    jumping.value = false
  }
}

onMounted(() => {
  loadDetail()
  try {
    Promise.all([
      getDicts('sys_message_type'),
      getDicts('sys_message_level'),
      getDicts('sys_message_biz_source')
    ]).then(([t, l, s]) => {
      typeDict.value = t.data || []
      levelDict.value = l.data || []
      sourceDict.value = s.data || []
    })
  } catch {
    // 字典加载失败时按原值展示
  }
})
</script>

<style scoped lang="scss">
.msg-detail-page {
  padding-bottom: calc(var(--edop-safe-area-bottom) + 90px);
}

.detail-card {
  margin-bottom: 12px;
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: 14px;
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);
  overflow: hidden;
}

/* 卡头：3×14 主色竖条 + 标题（对齐设计稿 .panel-head） */
.card-head {
  display: flex;
  align-items: center;
  gap: 6px;
  padding: 8px var(--edop-card-pad);
  border-bottom: 1px solid rgba(255, 255, 255, 0.1);
}

.card-head::before {
  content: '';
  flex: none;
  width: 3px;
  height: 14px;
  border-radius: 2px;
  background: var(--edop-color-primary);
}

.card-title {
  margin: 0;
  font-size: var(--edop-font-md);
  font-weight: 500;
  color: var(--edop-text-on-dark);
}

.card-body {
  padding: 10px var(--edop-card-pad) 10px;
}

.field {
  display: flex;
  flex-direction: column;
  gap: 5px;
  flex: 1;
  min-width: 0;
  padding: 6px 0;
}

.field-full {
  flex: 100%;
}

.field-row {
  display: flex;
  gap: 12px;
}

.field-label {
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

.field-value {
  font-size: var(--edop-font-size-13);
  color: var(--edop-text-on-dark);
  word-break: break-all;
}

.field-value.muted {
  color: var(--edop-text-on-dark-4);
}

.field-value.title {
  font-size: var(--edop-font-size-15);
  font-weight: 600;
  line-height: 1.5;
}

.field-value.mono {
  font-variant-numeric: tabular-nums;
  color: var(--edop-text-on-dark-3);
}

.type-tag {
  display: inline-block;
  padding: 2px 9px;
  font-size: 11px;
  font-weight: 600;
  border-radius: 999px;
}

.type-tag.level-1 {
  color: var(--edop-text-on-dark-3);
  background: rgba(255, 255, 255, 0.08);
}

.type-tag.level-2 {
  color: var(--edop-color-warning);
  background: rgba(221, 166, 92, 0.14);
}

.type-tag.level-3 {
  color: var(--edop-color-danger);
  background: rgba(228, 131, 117, 0.14);
}

.type-tag.handled {
  color: var(--edop-text-on-dark-3);
  background: rgba(255, 255, 255, 0.08);
}

.type-tag.read {
  color: var(--edop-text-on-dark-3);
  background: rgba(255, 255, 255, 0.08);
}

.type-tag.unread {
  color: var(--edop-color-primary-lift);
  background: rgba(110, 159, 232, 0.14);
}

/* 消息内容：富文本样式（PC msg-content 同口径深色适配） */
.msg-content {
  font-size: var(--edop-font-size-13);
  line-height: 1.85;
  color: var(--edop-text-on-dark-2);
  word-break: break-word;
}

.msg-content :deep(p) {
  margin: 0 0 0.8em;
}

.msg-content :deep(p:last-child) {
  margin-bottom: 0;
}

.msg-content :deep(a) {
  color: var(--edop-color-primary-light-3);
  text-decoration: underline;
}

.msg-content :deep(img) {
  max-width: 100%;
  border-radius: 6px;
}

.msg-content :deep(ul),
.msg-content :deep(ol) {
  padding-left: 18px;
  margin: 0 0 0.8em;
}

.msg-content :deep(table) {
  width: 100%;
  border-collapse: collapse;
  font-size: 12px;
}

.msg-content :deep(th),
.msg-content :deep(td) {
  padding: 6px 8px;
  border: 1px solid var(--edop-dark-border-weak);
}

.content-empty {
  margin: 8px 0;
  font-size: var(--edop-font-size-13);
  color: var(--edop-text-on-dark-4);
}

/* 底部主操作 */
.detail-footer {
  position: fixed;
  right: 0;
  bottom: 0;
  left: 0;
  z-index: 30;
  display: flex;
  justify-content: center;
  padding: 8px 16px calc(var(--edop-safe-area-bottom) + 8px);
  background: rgba(15, 20, 28, 0.94);
  border-top: 1px solid var(--edop-dark-border-weak);
  -webkit-backdrop-filter: blur(18px);
  backdrop-filter: blur(18px);
}

/* 主按钮样式由公共类 edop-btn--lg/-primary 提供，自有宽度居中 */

.primary-btn:active {
  opacity: 0.85;
}

.primary-btn:disabled {
  opacity: 0.5;
}
</style>
