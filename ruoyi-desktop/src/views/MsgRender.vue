<template>
  <!-- 图片消息: 点击在客户端内放大预览 -->
  <div v-if="isImage" class="mr-img" @click="onPreview">
    <img v-if="!imgError" :src="imgSrc" alt="图片" loading="lazy" @error="imgError = true" />
    <div v-else class="mr-img-fail">
      <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"
           stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="16" rx="2"/><path d="m4 17 5-5 3.5 3.5L16 12l4 4"/></svg>
      <span>图片已失效</span>
    </div>
  </div>

  <!-- 文件消息: 点击下载 -->
  <div v-else-if="isFile && fileObj" class="mr-file" @click="onDownload">
    <div class="mr-f-ico">{{ iconOf(fileObj.name) }}</div>
    <div class="mr-f-info">
      <div class="mr-f-name" :title="fileObj.name">{{ fileObj.name }}</div>
      <div class="mr-f-size">{{ fmtSize(fileObj.size) }}</div>
    </div>
    <div class="mr-f-dl" title="下载文件">
      <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"
           stroke-linecap="round" stroke-linejoin="round">
        <path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/>
        <polyline points="7 10 12 15 17 10"/>
        <line x1="12" y1="15" x2="12" y2="3"/>
      </svg>
    </div>
  </div>

  <!-- 纯文本: 保留换行 + 链接可点 -->
  <div v-else class="mr-txt" v-html="html" @click="onTextClick"></div>
</template>

<script setup>
import { computed, ref } from 'vue'
import { buildFileUrl } from '../utils/fileUrl'

const props = defineProps(['msg'])
const emit = defineEmits(['preview'])

const imgError = ref(false)

const type = computed(() => props.msg?.msgType ?? 1)
const content = computed(() => props.msg?.content || '')

const isImage = computed(() => {
  if (type.value === 2) return true
  return type.value === 1 && /^https?:\/\/.+\.(png|jpe?g|gif|webp|bmp)(\?.*)?$/i.test(content.value)
})

const isFile = computed(() => type.value === 3 || (type.value === 1 && content.value.trim().startsWith('{')))

const fileObj = computed(() => {
  try {
    const o = JSON.parse(content.value)
    return o && o.url ? o : null
  } catch {
    return null
  }
})

const imgSrc = computed(() => buildFileUrl(content.value))

/** 纯文本渲染: 转义 → 在线链接 → 换行 */
const html = computed(() => {
  const s = content.value.replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]))
  return s
    .replace(/(https?:\/\/[^\s<]+)/g, u => `<a href="${u}" data-href="${u}">${u}</a>`)
    .replace(/\n/g, '<br>')
})

function openExternal(url) {
  if (!url) return
  if (window.electronAPI?.openExternal) window.electronAPI.openExternal(url)
  else window.open(url, '_blank', 'noopener')
}

function onPreview() {
  const url = imgSrc.value
  if (!url) return
  emit('preview', url)
}

function onTextClick(e) {
  const a = e.target.closest('a[data-href]')
  if (!a) return
  e.preventDefault()
  openExternal(a.dataset.href)
}

/** 文件下载: Electron 原生下载优先, 浏览器 fetch→blob 兜底 */
async function onDownload() {
  const url = buildFileUrl(fileObj.value?.url || '')
  const name = fileObj.value?.name || 'download'
  if (!url) return

  if (window.electronAPI?.download) {
    try { window.electronAPI.download(url); return } catch {}
  }
  try {
    const resp = await fetch(url, { credentials: 'omit' })
    if (!resp.ok) throw new Error('HTTP ' + resp.status)
    const blob = await resp.blob()
    const blobUrl = URL.createObjectURL(blob)
    const a = document.createElement('a')
    a.href = blobUrl
    a.download = name
    a.style.display = 'none'
    document.body.appendChild(a)
    a.click()
    document.body.removeChild(a)
    setTimeout(() => URL.revokeObjectURL(blobUrl), 5000)
  } catch {
    openExternal(url)
  }
}

function iconOf(name) {
  const ext = (name || '').split('.').pop()?.toLowerCase() || ''
  const map = {
    jpg: '🖼️', jpeg: '🖼️', png: '🖼️', gif: '🖼️', bmp: '🖼️', webp: '🖼️',
    pdf: '📕', doc: '📘', docx: '📘', xls: '📗', xlsx: '📗', ppt: '📙', pptx: '📙',
    zip: '📦', rar: '📦', '7z': '📦', tar: '📦', gz: '📦',
    txt: '📄', md: '📄', csv: '📊', mp4: '🎬', mov: '🎬', mp3: '🎵'
  }
  return map[ext] || '📄'
}

function fmtSize(b) {
  if (!b || b < 0) return ''
  if (b < 1024) return b + ' B'
  if (b < 1024 * 1024) return (b / 1024).toFixed(1) + ' KB'
  if (b < 1024 * 1024 * 1024) return (b / 1024 / 1024).toFixed(1) + ' MB'
  return (b / 1024 / 1024 / 1024).toFixed(1) + ' GB'
}
</script>

<style scoped>
.mr-txt { white-space: pre-wrap; word-break: break-word; }
.mr-txt :deep(a) { color: #1677ff; text-decoration: underline; word-break: break-all; }
.mine-bubble .mr-txt :deep(a) { color: #0958d9; }

/* 图片 */
.mr-img { display: inline-block; border-radius: 6px; overflow: hidden; cursor: zoom-in; background: #f5f6f8; line-height: 0; }
.mr-img img { display: block; max-width: 240px; max-height: 200px; border-radius: 6px; object-fit: cover; }
.mr-img-fail {
  display: flex; align-items: center; gap: 6px; padding: 14px 18px;
  font-size: 12.5px; color: #8f959e; line-height: 1.2; white-space: nowrap;
}

/* 文件卡片 */
.mr-file {
  display: flex; align-items: center; gap: 12px;
  padding: 10px 12px; min-width: 210px; max-width: 300px;
  background: #fff; border: 1px solid #e4e5e9; border-radius: 8px;
  cursor: pointer; transition: border-color .15s, box-shadow .15s;
}
.mr-file:hover { border-color: #1677ff; box-shadow: 0 2px 8px rgba(22, 119, 255, .12); }
.mr-f-ico { font-size: 26px; flex-shrink: 0; }
.mr-f-info { flex: 1; min-width: 0; }
.mr-f-name { font-size: 13px; font-weight: 500; color: #1f1f1f; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
.mr-f-size { font-size: 11px; color: #8c8f95; margin-top: 3px; }
.mr-f-dl {
  color: #bfbfbf; flex-shrink: 0; width: 28px; height: 28px; border-radius: 6px;
  display: flex; align-items: center; justify-content: center; transition: all .15s;
}
.mr-file:hover .mr-f-dl { background: #e6f4ff; color: #1677ff; }
</style>
