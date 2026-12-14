<template>
  <van-popup
    :show="visible"
    position="bottom"
    class="attach-preview-popup"
    :style="{ height: '88%' }"
    round
    @update:show="onToggle"
  >
    <div class="ap-head">
      <span class="ap-title">{{ fileName }}</span>
      <span v-if="failed" class="ap-retry edop-btn edop-btn--sm edop-btn--ghost" @click="load">重试</span>
      <span class="ap-download" @click="download">下载</span>
      <van-icon name="cross" size="16" class="ap-close" @click="onToggle(false)" />
    </div>

    <div class="ap-body">
      <!-- 加载中 -->
      <div v-if="loading" class="ap-center">
        <van-loading size="24" type="spinner" vertical>正在加载文件...</van-loading>
      </div>

      <!-- 加载失败：给原因 + 重试 -->
      <div v-else-if="failed" class="ap-center">
        <van-icon name="warning-o" size="40" class="ap-fail-icon" />
        <p class="ap-fail-text">{{ failReason }}</p>
        <button type="button" class="edop-btn edop-btn--sm edop-btn--primary" @click="load">重新加载</button>
      </div>

      <!-- PDF / 服务端转 PDF 后的 Office：内嵌阅读，不跳出应用 -->
      <iframe v-else-if="objectUrl" :src="objectUrl" class="ap-frame" frameborder="0" />

      <!-- Word 前端渲染（docx-preview，服务端转换失败时回退） -->
      <div v-else-if="kind === 'word'" ref="wordBox" class="ap-word" />

      <!-- Excel 前端渲染（xlsx → html，服务端转换失败时回退） -->
      <div v-else-if="kind === 'excel'" class="ap-excel" v-html="excelHtml" />

      <!-- 文本类：等宽阅读视图 -->
      <pre v-else-if="kind === 'text'" class="ap-text">{{ textContent }}</pre>

      <!-- 视频 -->
      <video v-else-if="kind === 'video'" :src="objectUrl" controls class="ap-video" playsinline />

      <!-- 不支持的格式：明确给下载入口 -->
      <div v-else class="ap-center">
        <van-icon name="description" size="40" class="ap-fail-icon" />
        <p class="ap-fail-text">该文件格式暂不支持在线预览</p>
        <p class="ap-fail-name">{{ fileName }}</p>
        <button type="button" class="edop-btn edop-btn--sm edop-btn--primary" @click="download">下载后查看</button>
      </div>
    </div>
  </van-popup>
</template>

<script setup lang="ts">
import { nextTick, ref } from 'vue'
import { showFailToast } from 'vant'
import { renderAsync } from 'docx-preview'
import * as XLSX from 'xlsx'
import { getToken } from '@/utils/auth'
import { getApiBase } from '@/utils/server'

const props = withDefaults(
  defineProps<{
    /** 文本类大小上限（MB），超出提示下载；0 不限制 */
    textLimitMb?: number
  }>(),
  { textLimitMb: 2 }
)

const visible = ref(false)
const loading = ref(false)
const failed = ref(false)
const failReason = ref('')
const fileName = ref('')
const fileUrl = ref('')
const kind = ref<'pdf' | 'word' | 'excel' | 'text' | 'video' | ''>('')
const objectUrl = ref('')
const textContent = ref('')
const excelHtml = ref('')
const wordBox = ref<HTMLElement | null>(null)

const PDF_EXTS = ['pdf']
const WORD_EXTS = ['docx', 'doc']
const EXCEL_EXTS = ['xlsx', 'xls']
const VIDEO_EXTS = ['mp4', 'avi', 'rmvb', 'webm']
const TEXT_EXTS = ['txt', 'md', 'log', 'json', 'xml', 'csv']

function extOf(name: string) {
  const idx = name.lastIndexOf('.')
  return idx > -1 ? name.slice(idx + 1).toLowerCase() : ''
}

/** 打开预览（url 为 /profile/... 资源路径；name 文件名，缺省从 url 取） */
async function open(url: string, name?: string) {
  fileUrl.value = url
  fileName.value = name || url.slice(url.lastIndexOf('/') + 1) || '附件'
  visible.value = true
  await load()
}

function onToggle(show: boolean) {
  if (!show) {
    visible.value = false
    cleanup()
  }
}

function cleanup() {
  if (objectUrl.value) {
    URL.revokeObjectURL(objectUrl.value)
    objectUrl.value = ''
  }
  textContent.value = ''
  excelHtml.value = ''
  failed.value = false
  failReason.value = ''
  kind.value = ''
}

/** 带登录态拉取文件 blob（/common/file/access 与 PC FilePreview 同口径） */
async function fetchBlob(url: string): Promise<Blob> {
  const resp = await fetch(getApiBase() + '/common/file/access?resource=' + encodeURIComponent(url), {
    headers: { Authorization: 'Bearer ' + getToken() }
  })
  if (!resp.ok) throw new Error('HTTP ' + resp.status)
  return resp.blob()
}

/** 服务端 LibreOffice 转 PDF（Office 文档规范，与 PC 一致）；未命中返回 null */
async function tryServerPdf(url: string): Promise<Blob | null> {
  try {
    const resp = await fetch(getApiBase() + '/common/file/preview?resource=' + encodeURIComponent(url), {
      headers: { Authorization: 'Bearer ' + getToken() }
    })
    if (!resp.ok) return null
    const ct = (resp.headers.get('Content-Type') || '').toLowerCase()
    if (ct.includes('application/json')) return null
    const blob = await resp.blob()
    return blob.size > 1000 ? blob : null
  } catch {
    return null
  }
}

async function load() {
  cleanup()
  loading.value = true
  failed.value = false

  const ext = extOf(fileName.value)
  let type = ''
  if (PDF_EXTS.includes(ext)) type = 'pdf'
  else if (WORD_EXTS.includes(ext)) type = 'word'
  else if (EXCEL_EXTS.includes(ext)) type = 'excel'
  else if (VIDEO_EXTS.includes(ext)) type = 'video'
  else if (TEXT_EXTS.includes(ext)) type = 'text'
  kind.value = type as typeof kind.value

  try {
    if (!type) {
      // 不支持的格式：保留弹窗给下载入口
      loading.value = false
      return
    }

    if (type === 'word' || type === 'excel') {
      const pdfBlob = await tryServerPdf(fileUrl.value)
      if (pdfBlob) {
        kind.value = 'pdf'
        objectUrl.value = URL.createObjectURL(pdfBlob)
        loading.value = false
        return
      }
      if (ext === 'doc') {
        failed.value = true
        failReason.value = '旧版 .doc 格式不支持在线预览，请下载后查看'
        loading.value = false
        return
      }
    }

    if (type === 'text') {
      const blob = await fetchBlob(fileUrl.value)
      if (props.textLimitMb > 0 && blob.size > props.textLimitMb * 1024 * 1024) {
        failed.value = true
        failReason.value = `文件超过 ${props.textLimitMb}MB，移动端不加载全文，请下载后查看`
        return
      }
      const buf = await blob.arrayBuffer()
      let text = new TextDecoder('utf-8').decode(buf)
      if (text.includes('\uFFFD')) {
        try {
          text = new TextDecoder('gbk').decode(buf)
        } catch {
          /* 保持 UTF-8 结果 */
        }
      }
      textContent.value = text
      return
    }

    const blob = await fetchBlob(fileUrl.value)
    if (type === 'pdf' || type === 'video') {
      objectUrl.value = URL.createObjectURL(blob)
      return
    }
    if (type === 'word') {
      kind.value = 'word'
      await nextTick()
      await renderAsync(blob, wordBox.value as HTMLElement, undefined, {
        className: 'docx',
        inWrapper: true,
        breakPages: true,
        experimental: true,
        useBase64URL: true
      })
      return
    }
    if (type === 'excel') {
      const wb = XLSX.read(await blob.arrayBuffer(), { type: 'array' })
      let html = ''
      wb.SheetNames.forEach((sheetName) => {
        html += `<h3 class="ap-sheet-name">${sheetName}</h3>`
        html += `<div class="ap-sheet-table">${XLSX.utils.sheet_to_html(wb.Sheets[sheetName], { editable: false })}</div>`
      })
      excelHtml.value = html
    }
  } catch (e) {
    failed.value = true
    failReason.value = '文件加载失败：' + (e instanceof Error ? e.message : '网络异常')
  } finally {
    loading.value = false
  }
}

/** 下载：带 token 拉 blob 后触发保存（移动端浏览器直接落下载） */
async function download() {
  try {
    const blob = await fetchBlob(fileUrl.value)
    const blobUrl = URL.createObjectURL(blob)
    const link = document.createElement('a')
    link.href = blobUrl
    link.download = fileName.value
    document.body.appendChild(link)
    link.click()
    document.body.removeChild(link)
    setTimeout(() => URL.revokeObjectURL(blobUrl), 1000)
  } catch {
    showFailToast('文件下载失败，请稍后重试')
  }
}

defineExpose({ open })
</script>

<style scoped lang="scss">
.attach-preview-popup {
  display: flex;
  flex-direction: column;
  background: #0c1526;
}

.ap-head {
  display: flex;
  flex: none;
  align-items: center;
  gap: 12px;
  padding: 12px 16px;
  border-bottom: 1px solid var(--edop-dark-border);
}

.ap-title {
  flex: 1;
  min-width: 0;
  font-size: 13px;
  font-weight: 600;
  color: var(--edop-text-on-dark);
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.ap-retry,
.ap-download {
  flex: none;
  font-size: 12px;
  color: var(--edop-color-primary, #4f8bff);
}

.ap-close {
  flex: none;
  padding: 2px;
  color: var(--edop-text-on-dark-3);
}

.ap-body {
  flex: 1;
  min-height: 0;
  overflow: hidden;
}

.ap-center {
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: 12px;
  height: 100%;
  padding: 20px;
  text-align: center;
}

.ap-fail-icon {
  color: var(--edop-text-on-dark-4);
}

.ap-fail-text {
  margin: 0;
  font-size: 13px;
  line-height: 1.6;
  color: var(--edop-text-on-dark-2);
  overflow-wrap: anywhere;
}

.ap-fail-name {
  margin: 0;
  font-size: 11px;
  color: var(--edop-text-on-dark-4);
  overflow-wrap: anywhere;
}

.ap-frame {
  width: 100%;
  height: 100%;
  border: none;
  background: #fff;
}

.ap-word {
  height: 100%;
  overflow: auto;
  padding: 12px;
  background: #f5f5f5;
}

.ap-word :deep(.docx-wrapper) {
  background: #f5f5f5;
  padding: 8px;
}

.ap-word :deep(.docx-wrapper > section.docx) {
  box-shadow: 0 2px 10px rgba(0, 0, 0, 0.18);
  margin-bottom: 14px;
}

.ap-excel {
  height: 100%;
  overflow: auto;
  padding: 10px 12px;
}

.ap-excel :deep(.ap-sheet-name) {
  margin: 12px 0 6px;
  font-size: 13px;
  font-weight: 600;
  color: var(--edop-text-on-dark);
  border-bottom: 2px solid var(--edop-color-primary, #4f8bff);
  padding-bottom: 4px;
}

.ap-excel :deep(.ap-sheet-table) {
  overflow-x: auto;
}

.ap-excel :deep(table) {
  border-collapse: collapse;
  font-size: 11px;
  color: #303133;
  background: #fff;
}

.ap-excel :deep(td),
.ap-excel :deep(th) {
  border: 1px solid #d0d0d0;
  padding: 4px 8px;
  white-space: nowrap;
  min-width: 52px;
}

.ap-excel :deep(tr:first-child td) {
  background: #f5f7fa;
  font-weight: 600;
}

.ap-text {
  height: 100%;
  margin: 0;
  overflow: auto;
  padding: 14px 16px;
  font-family: Consolas, Monaco, 'Courier New', monospace;
  font-size: 12px;
  line-height: 1.7;
  color: var(--edop-text-on-dark);
  white-space: pre-wrap;
  word-break: break-all;
  background: transparent;
}

.ap-video {
  width: 100%;
  height: 100%;
  object-fit: contain;
  background: #000;
}
</style>
