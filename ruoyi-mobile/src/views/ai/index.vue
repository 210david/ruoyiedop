<template>
  <div class="ai-page edop-dark-page">
    <PageHeader title="AI 助手" subtitle="知识问答 · 数据查询" hide-back>
      <template #extra>
        <button
          type="button"
          class="history-btn edop-icon-btn edop-icon-btn--md"
          aria-label="历史记录"
          @click="openHistory"
        >
          <van-icon name="clock-o" size="18" />
        </button>
      </template>
    </PageHeader>

    <!-- 双模式切换：与 PC 端 AI 助手同口径 -->
    <div class="mode-switch">
      <button
        v-for="modeItem in MODES"
        :key="modeItem.key"
        type="button"
        class="mode-btn"
        :class="{ 'is-on': mode === modeItem.key }"
        :disabled="asking"
        @click="switchMode(modeItem.key)"
      >
        <span class="mode-ico">{{ modeItem.icon }}</span>
        {{ modeItem.label }}
      </button>
      <p class="mode-tip">{{ currentMode.tip }}</p>
    </div>

    <!-- 消息区 -->
    <div ref="bodyRef" class="ai-body">
      <template v-if="!visibleMessages.length">
        <div class="ai-empty">
          <div class="ai-empty-icon">
            <svg viewBox="0 0 24 24" width="30" height="30" aria-hidden="true">
              <path
                d="M12 2.6c.5 3.9 1.6 6.6 3.1 8.1 1.5 1.5 3.7 2.4 6.3 2.8-2.9.6-5 1.6-6.4 3-1.4 1.5-2.4 3.7-3 6.9-.6-3.2-1.6-5.4-3-6.9-1.4-1.4-3.5-2.4-6.4-3 2.6-.4 4.8-1.3 6.3-2.8 1.5-1.5 2.6-4.2 3.1-8.1Z"
                fill="currentColor"
              />
            </svg>
          </div>
          <p class="ai-empty-title">{{ currentMode.emptyTitle }}</p>
          <p class="ai-empty-desc">{{ currentMode.emptyDesc }}</p>
          <div class="ai-chips">
            <button
              v-for="chip in currentMode.chips"
              :key="chip"
              type="button"
              class="ai-chip"
              :disabled="asking"
              @click="askDirect(chip)"
            >
              {{ chip }}
            </button>
          </div>
        </div>
      </template>

      <template v-else>
        <div v-for="(msg, index) in visibleMessages" :key="index" class="ai-msg" :class="msg.role">
          <div v-if="msg.role === 'assistant'" class="ai-avatar">
            <svg viewBox="0 0 24 24" width="14" height="14" aria-hidden="true">
              <path
                d="M12 2.6c.5 3.9 1.6 6.6 3.1 8.1 1.5 1.5 3.7 2.4 6.3 2.8-2.9.6-5 1.6-6.4 3-1.4 1.5-2.4 3.7-3 6.9-.6-3.2-1.6-5.4-3-6.9-1.4-1.4-3.5-2.4-6.4-3 2.6-.4 4.8-1.3 6.3-2.8 1.5-1.5 2.6-4.2 3.1-8.1Z"
                fill="currentColor"
              />
            </svg>
          </div>
          <div class="ai-bubble" :class="msg.role">
            <!-- 数据查询结果：结论 + 结果表格 + SQL -->
            <template v-if="msg.kind === 'data'">
              <p v-if="msg.summary" class="ai-data-summary">{{ msg.summary }}</p>
              <p v-if="msg.error" class="ai-data-error">{{ msg.error }}</p>
              <div v-if="msg.rows && msg.rows.length" class="ai-data-table-wrap">
                <table class="ai-data-table">
                  <thead>
                    <tr>
                      <th v-for="col in msg.columns" :key="col">{{ col }}</th>
                    </tr>
                  </thead>
                  <tbody>
                    <tr v-for="(row, rowIndex) in msg.rows" :key="rowIndex">
                      <td v-for="col in msg.columns" :key="col">{{ formatCell(row[col]) }}</td>
                    </tr>
                  </tbody>
                </table>
              </div>
              <p v-else-if="!msg.error" class="ai-data-norows">
                {{ msg.emptyReason || '查询执行成功，但没有匹配数据，可调整问题表述后重试。' }}
              </p>
              <p v-if="msg.rows && msg.rows.length" class="ai-data-meta">
                共 {{ msg.rows.length }} 行
                <button v-if="msg.sql" type="button" class="ai-sql-toggle" @click="msg.sqlOpen = !msg.sqlOpen">
                  {{ msg.sqlOpen ? '隐藏 SQL' : '查看 SQL' }}
                </button>
              </p>
              <pre v-if="msg.sqlOpen && msg.sql" class="ai-data-sql">{{ msg.sql }}</pre>
            </template>

            <!-- 普通文本回答 / 错误提示 -->
            <p v-else class="ai-bubble-text" :class="{ 'is-error': msg.kind === 'error' }">{{ msg.text }}</p>

            <!-- 知识问答：引用来源 -->
            <div v-if="msg.role === 'assistant' && uniqueSources(msg.sources).length" class="ai-sources">
              <span class="ai-sources-label">来源</span>
              <span
                v-for="source in uniqueSources(msg.sources)"
                :key="String(source.docId ?? source.docName)"
                class="ai-source-chip"
              >
                {{ source.docName || '未知文档' }}
              </span>
            </div>
          </div>
        </div>

        <!-- 生成中指示 -->
        <div v-if="asking" class="ai-msg assistant">
          <div class="ai-avatar">
            <svg viewBox="0 0 24 24" width="14" height="14" aria-hidden="true">
              <path
                d="M12 2.6c.5 3.9 1.6 6.6 3.1 8.1 1.5 1.5 3.7 2.4 6.3 2.8-2.9.6-5 1.6-6.4 3-1.4 1.5-2.4 3.7-3 6.9-.6-3.2-1.6-5.4-3-6.9-1.4-1.4-3.5-2.4-6.4-3 2.6-.4 4.8-1.3 6.3-2.8 1.5-1.5 2.6-4.2 3.1-8.1Z"
                fill="currentColor"
              />
            </svg>
          </div>
          <div class="ai-bubble assistant ai-typing">
            <span class="ai-dot" />
            <span class="ai-dot" />
            <span class="ai-dot" />
          </div>
        </div>
      </template>
    </div>

    <!-- 历史记录弹层（与 PC 端同接口，按当前模式隔离） -->
    <van-popup v-model:show="historyOpen" position="bottom" round :style="{ background: '#18202b' }">
      <div class="ai-history">
        <div class="ai-history-head">
          <span class="ai-history-title">历史记录 · {{ currentMode.label }}</span>
          <button type="button" class="ai-history-clear" @click="clearHistory">清空</button>
        </div>
        <div class="ai-history-list">
          <button
            v-for="item in historyList"
            :key="item.id"
            type="button"
            class="ai-history-item"
            @click="replayHistory(item)"
          >
            <span class="ai-history-q">{{ item.question || '（无问题）' }}</span>
            <span class="ai-history-a">{{ item.answer || '（无回答）' }}</span>
            <span class="ai-history-time">{{ item.createTime || '' }}</span>
          </button>
          <p v-if="!historyList.length && !historyLoading" class="ai-history-empty">暂无历史记录</p>
          <button
            v-if="!historyFinished && historyList.length"
            type="button"
            class="ai-history-more"
            @click="loadMoreHistory"
          >
            {{ historyLoading ? '加载中…' : '加载更多' }}
          </button>
        </div>
      </div>
    </van-popup>

    <!-- 输入区（固定，位于底栏上方） -->
    <div class="ai-input-bar">
      <input
        v-model="question"
        class="ai-input"
        type="text"
        :placeholder="currentMode.placeholder"
        enterkeyhint="send"
        :disabled="asking"
        @keydown.enter.prevent="handleAsk"
      />
      <button
        type="button"
        class="ai-send edop-btn edop-btn--md edop-btn--primary"
        :disabled="asking || !question.trim()"
        @click="handleAsk"
      >
        发送
      </button>
    </div>
  </div>
</template>

<script setup lang="ts">
import { computed, nextTick, ref } from 'vue'
import PageHeader from '@/components/base/PageHeader.vue'
import { showConfirmDialog, showToast } from 'vant'
import {
  knowledgeQa,
  nlQuery,
  listQaHistory,
  clearQaHistory,
  listNlqHistory,
  clearNlqHistory,
  type AiHistoryItem,
  type AiKnowledgeSource
} from '@/api/ai'
import { describeRequestError } from '@/utils/request'

/* ==================== 双模式 ==================== */

type AiMode = 'knowledge' | 'data'

interface ModeMeta {
  key: AiMode
  label: string
  icon: string
  placeholder: string
  tip: string
  emptyTitle: string
  emptyDesc: string
  chips: string[]
}

const MODES: ModeMeta[] = [
  {
    key: 'knowledge',
    label: '知识问答',
    icon: '📖',
    placeholder: '输入问题，基于知识库回答…',
    tip: '基于企业知识库文档回答，标注引用来源',
    emptyTitle: '您好，我是 AI 助手',
    emptyDesc: '基于企业知识库回答问题，并标注引用来源',
    chips: ['设备操作规范', '质量标准', '安全生产制度']
  },
  {
    key: 'data',
    label: '数据查询',
    icon: '📊',
    placeholder: '用自然语言查数据，如：上月故障最多的设备',
    tip: '自然语言生成 SQL 查询业务数据，只读安全',
    emptyTitle: '问我数据，我帮你查',
    emptyDesc: '用日常语言提问，AI 自动生成查询并返回结果',
    chips: ['本月工单状态分布', '故障最多的前5台设备', '各供应商供货金额排名']
  }
]

const MODE_STORAGE_KEY = 'edop-mobile-ai-mode'

const mode = ref<AiMode>(localStorage.getItem(MODE_STORAGE_KEY) === 'data' ? 'data' : 'knowledge')
const currentMode = computed(() => MODES.find((item) => item.key === mode.value) as ModeMeta)

function switchMode(next: AiMode) {
  if (mode.value === next || asking.value) return
  mode.value = next
  localStorage.setItem(MODE_STORAGE_KEY, next)
  scrollToBottom()
}

/* ==================== 会话 ==================== */

interface AiMessage {
  role: 'user' | 'assistant'
  mode: AiMode
  kind?: 'text' | 'error' | 'data'
  text?: string
  summary?: string
  error?: string
  columns?: string[]
  rows?: Record<string, unknown>[]
  sql?: string
  emptyReason?: string
  sqlOpen?: boolean
  sources?: AiKnowledgeSource[]
}

/** 两种模式对话历史独立，避免知识回答与数据表格混排 */
const messages = ref<AiMessage[]>([])
const visibleMessages = computed(() => messages.value.filter((msg) => msg.mode === mode.value))

const question = ref('')
const asking = ref(false)
const bodyRef = ref<HTMLElement | null>(null)

function askDirect(text: string) {
  question.value = text
  handleAsk()
}

async function handleAsk() {
  const text = question.value.trim()
  if (!text || asking.value) return
  question.value = ''
  asking.value = true
  messages.value.push({ role: 'user', mode: mode.value, kind: 'text', text })
  scrollToBottom()

  try {
    if (mode.value === 'data') {
      const res = await nlQuery(text)
      const data = res?.data || {}
      messages.value.push({
        role: 'assistant',
        mode: 'data',
        kind: 'data',
        summary: data.summary || '',
        error: data.error || '',
        columns: data.columns || [],
        rows: data.rows || [],
        sql: data.sql || '',
        emptyReason: data.emptyReason || '',
        sqlOpen: false
      })
    } else {
      const res = await knowledgeQa(text)
      const data = res?.data || {}
      messages.value.push({
        role: 'assistant',
        mode: 'knowledge',
        kind: 'text',
        text: data.answer || '未返回答案，请稍后重试',
        sources: data.sources || []
      })
    }
  } catch (error) {
    messages.value.push({
      role: 'assistant',
      mode: mode.value,
      kind: 'error',
      text: `${describeRequestError(error, '请求失败，请稍后重试').text}。若提示无权限，请联系管理员开通 AI 模块权限。`
    })
  } finally {
    asking.value = false
    scrollToBottom()
  }
}

function formatCell(value: unknown) {
  if (value === null || value === undefined || value === '') return '—'
  return String(value)
}

/** 来源按文档名去重 */
function uniqueSources(sources?: AiKnowledgeSource[]) {
  if (!sources?.length) return []
  const seen = new Set<string>()
  return sources.filter((source) => {
    const name = source?.docName || ''
    if (!name || seen.has(name)) return false
    seen.add(name)
    return true
  })
}

function scrollToBottom() {
  nextTick(() => {
    if (bodyRef.value) bodyRef.value.scrollTop = bodyRef.value.scrollHeight
  })
}

/* ==================== 历史记录（与 PC 端同接口，按模式隔离） ==================== */

const HISTORY_PAGE_SIZE = 20

const historyOpen = ref(false)
const historyList = ref<AiHistoryItem[]>([])
const historyPage = ref(1)
const historyFinished = ref(false)
const historyLoading = ref(false)

function openHistory() {
  historyOpen.value = true
  loadHistory(true)
}

function loadHistory(reset: boolean) {
  if (historyLoading.value) return
  if (reset) {
    historyPage.value = 1
    historyList.value = []
    historyFinished.value = false
  }
  if (historyFinished.value) return
  historyLoading.value = true
  const params = { pageNum: historyPage.value, pageSize: HISTORY_PAGE_SIZE }
  const request = mode.value === 'data' ? listNlqHistory(params) : listQaHistory(params)
  request
    .then((res) => {
      const rows = res?.data || []
      historyList.value = historyList.value.concat(rows)
      if (rows.length < HISTORY_PAGE_SIZE) historyFinished.value = true
      historyPage.value += 1
    })
    .catch(() => {
      showToast('历史记录加载失败')
      historyFinished.value = true
    })
    .finally(() => {
      historyLoading.value = false
    })
}

function loadMoreHistory() {
  loadHistory(false)
}

/** 点击历史条目：还原为一条问答消息（与 PC 端回放同口径） */
function replayHistory(item: AiHistoryItem) {
  historyOpen.value = false
  messages.value.push({
    role: 'user',
    mode: mode.value,
    kind: 'text',
    text: item.question || ''
  })
  if (mode.value === 'data') {
    let snap: {
      columns?: string[]
      rows?: Record<string, unknown>[]
      sql?: string
      emptyReason?: string
    } = {}
    try {
      snap = JSON.parse(item.resultJson || '{}') || {}
    } catch {
      snap = {}
    }
    messages.value.push({
      role: 'assistant',
      mode: 'data',
      kind: 'data',
      summary: item.answer || '',
      error: item.status === '1' ? '（当时查询失败）' : '',
      columns: snap.columns || [],
      rows: snap.rows || [],
      sql: snap.sql || '',
      emptyReason: snap.emptyReason || '',
      sqlOpen: false
    })
  } else {
    let sources: AiKnowledgeSource[] = []
    try {
      sources = JSON.parse(item.sourcesJson || '[]') || []
    } catch {
      sources = []
    }
    messages.value.push({
      role: 'assistant',
      mode: 'knowledge',
      kind: 'text',
      text: item.answer || '（无回答）',
      sources
    })
  }
  scrollToBottom()
}

function clearHistory() {
  if (!historyList.value.length) return
  showConfirmDialog({
    title: '清空历史记录',
    message: `将清空当前模式（${currentMode.value.label}）的全部问答记录，确定吗？`,
    confirmButtonText: '清空',
    cancelButtonText: '取消'
  })
    .then(() => {
      const request = mode.value === 'data' ? clearNlqHistory() : clearQaHistory()
      return request.then(() => {
        showToast('已清空')
        historyList.value = []
        historyFinished.value = true
      })
    })
    .catch(() => {
      // 用户取消或清空失败：取消时静默，失败时提示
    })
}
</script>

<style scoped lang="scss">
.ai-page {
  display: flex;
  flex-direction: column;
  /* 100dvh 兜底移动端地址栏收缩；overflow hidden 防止内容撑破页面（滚动收敛到 ai-body） */
  height: 100vh;
  height: 100dvh;
  overflow: hidden;
  padding-bottom: 0;
}

.mode-switch {
  padding: var(--edop-space-4) var(--edop-page-x) 0;
}

.mode-btn {
  display: inline-flex;
  align-items: center;
  gap: 4px;
  padding: 6px 12px;
  margin-right: 8px;
  font-family: inherit;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-2);
  background: var(--edop-dark-surface);
  border: 1px solid var(--edop-dark-border);
  border-radius: 999px;
  transition: all var(--edop-duration) var(--edop-ease);
}

.mode-btn.is-on {
  color: var(--edop-color-primary-lift);
  background: var(--edop-color-primary-soft);
  border-color: var(--edop-color-primary-line);
}

.mode-ico {
  font-size: 12px;
}

.mode-tip {
  margin: 8px 0 0;
  font-size: var(--edop-font-xs);
  color: var(--edop-text-on-dark-4);
}

.ai-body {
  flex: 1;
  min-height: 0;
  /* 底部留足空间：最后一条消息与引用来源要完整露出在悬浮输入栏上方 */
  padding: var(--edop-space-8) var(--edop-page-x) calc(var(--edop-safe-area-bottom) + 170px);
  overflow-y: auto;
  overscroll-behavior: contain;
  -webkit-overflow-scrolling: touch;
}

/* 桌面端可见细滚动条（移动端触摸滚动不受影响） */
.ai-body::-webkit-scrollbar {
  width: 4px;
}

.ai-body::-webkit-scrollbar-thumb {
  background: rgba(255, 255, 255, 0.14);
  border-radius: 2px;
}

.ai-body::-webkit-scrollbar-track {
  background: transparent;
}

/* 空状态：曜石 Orb（对齐 ai-v1 .ai-orb：径向球底 + 蓝描边 + 外圈光晕） */
.ai-empty {
  padding: 48px 16px 0;
  text-align: center;
}

.ai-empty-icon {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  width: 70px;
  height: 70px;
  color: #c6dcff;
  background: radial-gradient(circle at 34% 28%, #3d4f69 0%, #1d2838 60%, #16202d 100%);
  border: 1px solid rgba(140, 182, 240, 0.42);
  border-radius: var(--edop-radius-circle);
  box-shadow:
    0 10px 28px rgba(72, 138, 240, 0.3),
    0 0 0 8px rgba(110, 159, 232, 0.07);
}

.ai-empty-icon svg {
  width: 32px;
  height: 32px;
}

.ai-empty-title {
  margin: 14px 0 4px;
  font-size: var(--edop-font-lg);
  font-weight: 600;
  color: var(--edop-text-1);
}

.ai-empty-desc {
  margin: 0 0 18px;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
}

.ai-chips {
  display: flex;
  flex-wrap: wrap;
  justify-content: center;
  gap: 8px;
}

.ai-chip {
  height: 34px;
  padding: 0 14px;
  font-family: inherit;
  font-size: 12.5px;
  line-height: 1;
  color: var(--edop-text-2);
  background: rgba(255, 255, 255, 0.05);
  border: 1px solid rgba(255, 255, 255, 0.1);
  border-radius: 17px;
  transition: all var(--edop-duration) var(--edop-ease);
}

.ai-chip:active {
  color: #a9c8f6;
  background: rgba(110, 159, 232, 0.16);
  border-color: rgba(110, 159, 232, 0.44);
}

/* 消息气泡 */
.ai-msg {
  display: flex;
  align-items: flex-start;
  gap: 8px;
  margin-bottom: 14px;
}

.ai-msg.user {
  justify-content: flex-end;
}

.ai-avatar {
  display: flex;
  flex: none;
  align-items: center;
  justify-content: center;
  width: 28px;
  height: 28px;
  color: #c6dcff;
  background: radial-gradient(circle at 34% 28%, #3d4f69 0%, #1d2838 60%, #16202d 100%);
  border: 1px solid rgba(140, 182, 240, 0.42);
  border-radius: var(--edop-radius-circle);
}

.ai-bubble {
  max-width: calc(100% - 44px);
  padding: 10px 12px;
  font-size: var(--edop-font-base);
  line-height: 1.55;
  border-radius: 14px;
}

.ai-bubble.user {
  color: #fff;
  background: linear-gradient(150deg, #528fe2 0%, #2c6bcb 100%);
  border-bottom-right-radius: 4px;
}

.ai-bubble.assistant {
  color: var(--edop-text-1);
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-top-left-radius: 4px;
}

.ai-bubble-text {
  margin: 0;
  white-space: pre-wrap;
  word-break: break-word;
}

.ai-bubble-text.is-error {
  color: rgba(228, 131, 117, 0.92);
}

/* 引用来源 */
.ai-sources {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 6px;
  margin-top: 10px;
  padding-top: 8px;
  border-top: 1px solid var(--edop-dark-border-weak);
}

.ai-sources-label {
  font-size: var(--edop-font-xs);
  color: var(--edop-text-on-dark-4);
}

.ai-source-chip {
  max-width: 100%;
  overflow: hidden;
  padding: 2px 8px;
  font-size: var(--edop-font-xs);
  color: var(--edop-color-primary-lift);
  text-overflow: ellipsis;
  white-space: nowrap;
  background: var(--edop-color-primary-soft);
  border-radius: 999px;
}

/* 数据查询结果 */
.ai-data-summary {
  display: flex;
  align-items: flex-start;
  gap: 4px;
  margin: 0 0 8px;
  font-size: var(--edop-font-sm);
  line-height: 1.5;
  color: var(--edop-color-primary-lift);
}

.ai-data-error {
  margin: 0 0 6px;
  font-size: var(--edop-font-sm);
  color: rgba(228, 131, 117, 0.92);
}

.ai-data-table-wrap {
  max-width: 100%;
  overflow-x: auto;
  border: 1px solid var(--edop-dark-border);
  border-radius: 8px;
  -webkit-overflow-scrolling: touch;
}

.ai-data-table {
  width: 100%;
  min-width: 100%;
  font-size: var(--edop-font-xs);
  border-collapse: collapse;
}

.ai-data-table th,
.ai-data-table td {
  padding: 6px 8px;
  text-align: left;
  white-space: nowrap;
  border-bottom: 1px solid var(--edop-dark-border-weak);
}

.ai-data-table th {
  font-weight: 600;
  color: var(--edop-text-2);
  background: rgba(255, 255, 255, 0.04);
}

.ai-data-table tr:last-child td {
  border-bottom: none;
}

.ai-data-norows {
  margin: 4px 0 0;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
}

.ai-data-meta {
  display: flex;
  align-items: center;
  gap: 10px;
  margin: 8px 0 0;
  font-size: var(--edop-font-xs);
  color: var(--edop-text-on-dark-4);
}

.ai-sql-toggle {
  padding: 0;
  font-family: inherit;
  font-size: var(--edop-font-xs);
  color: var(--edop-color-primary-lift);
  background: none;
  border: none;
}

.ai-data-sql {
  margin: 8px 0 0;
  padding: 8px 10px;
  overflow-x: auto;
  font-family: ui-monospace, Menlo, Consolas, monospace;
  font-size: 10px;
  line-height: 1.5;
  color: var(--edop-text-2);
  background: rgba(0, 0, 0, 0.28);
  border-radius: 8px;
}

/* 生成中指示 */
.ai-typing {
  display: inline-flex;
  align-items: center;
  gap: 5px;
  min-height: 20px;
  padding: 12px 14px;
}

.ai-dot {
  width: 6px;
  height: 6px;
  animation: ai-dot-blink 1.2s infinite ease-in-out;
  background: var(--edop-text-on-dark-3);
  border-radius: 50%;
}

.ai-dot:nth-child(2) {
  animation-delay: 0.2s;
}

.ai-dot:nth-child(3) {
  animation-delay: 0.4s;
}

@keyframes ai-dot-blink {
  0%,
  80%,
  100% {
    opacity: 0.3;
    transform: scale(0.85);
  }

  40% {
    opacity: 1;
    transform: scale(1);
  }
}

/* 输入区：位于底部 TabBar 上方 */
.ai-input-bar {
  position: fixed;
  right: 0;
  bottom: calc(var(--edop-safe-area-bottom) + 88px);
  left: 0;
  z-index: 90;
  display: flex;
  align-items: center;
  gap: 8px;
  padding: 8px var(--edop-page-x);
  background: linear-gradient(180deg, rgba(15, 20, 28, 0) 0%, rgba(15, 20, 28, 0.86) 38%);
}

.ai-input {
  flex: 1;
  min-width: 0;
  height: 42px;
  padding: 0 14px;
  font-family: inherit;
  font-size: 13px;
  color: var(--edop-text-1);
  background: #1b2431;
  border: 1px solid rgba(255, 255, 255, 0.09);
  border-radius: 12px;
  outline: none;
  transition:
    border-color var(--edop-duration) var(--edop-ease),
    box-shadow var(--edop-duration) var(--edop-ease);
}

.ai-input::placeholder {
  color: var(--edop-text-on-dark-4);
  font-size: 12.5px;
}

.ai-input:focus {
  border-color: rgba(110, 159, 232, 0.44);
  box-shadow: 0 0 0 3px rgba(110, 159, 232, 0.16);
}

/* ==================== 历史记录弹层 ==================== */

.history-btn {
  color: var(--edop-text-on-dark-2);
}

.ai-history {
  padding: var(--edop-space-12) var(--edop-space-12) calc(var(--edop-safe-area-bottom) + var(--edop-space-12));
}

.ai-history-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-bottom: var(--edop-space-8);
}

.ai-history-title {
  font-size: var(--edop-font-md);
  font-weight: 600;
  color: var(--edop-text-1);
}

.ai-history-clear {
  padding: 4px 8px;
  font-family: inherit;
  font-size: var(--edop-font-sm);
  color: rgba(228, 131, 117, 0.9);
  background: none;
  border: none;
}

.ai-history-list {
  max-height: 56vh;
  overflow-y: auto;
  overscroll-behavior: contain;
  -webkit-overflow-scrolling: touch;
}

.ai-history-item {
  display: flex;
  flex-direction: column;
  gap: 4px;
  width: 100%;
  padding: 10px 12px;
  margin-bottom: 8px;
  font-family: inherit;
  text-align: left;
  background: var(--edop-dark-surface);
  border: 1px solid var(--edop-dark-border-weak);
  border-radius: 10px;
  transition: background var(--edop-duration) var(--edop-ease);
}

.ai-history-item:active {
  background: var(--edop-color-primary-soft);
}

.ai-history-q {
  font-size: var(--edop-font-base);
  font-weight: 600;
  color: var(--edop-text-1);
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.ai-history-a {
  font-size: var(--edop-font-sm);
  line-height: 1.45;
  color: var(--edop-text-2);
  display: -webkit-box;
  -webkit-box-orient: vertical;
  -webkit-line-clamp: 2;
  overflow: hidden;
}

.ai-history-time {
  font-size: var(--edop-font-xs);
  color: var(--edop-text-on-dark-4);
  font-variant-numeric: tabular-nums;
}

.ai-history-empty {
  margin: 24px 0;
  text-align: center;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-3);
}

.ai-history-more {
  display: block;
  width: 100%;
  padding: 10px;
  font-family: inherit;
  font-size: var(--edop-font-sm);
  color: var(--edop-color-primary-lift);
  background: none;
  border: none;
}
</style>
