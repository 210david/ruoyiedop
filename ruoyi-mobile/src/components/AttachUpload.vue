<template>
  <div class="attach-upload">
    <!-- 纯图片模式：九宫格缩略图（相册/拍照由系统面板提供，内置全屏预览） -->
    <van-uploader
      v-if="!disabled && imageOnly"
      v-model="viewImages"
      :max-count="limit"
      :max-size="maxSizeBytes"
      :deletable="true"
      accept="image/*"
      multiple
      @after-read="onImageAfterRead"
      @oversize="onOversize"
      @delete="onImageDelete"
    />

    <!-- 上传进度（九宫格模式） -->
    <div v-if="!disabled && imageOnly && uploadingName" class="attach-progress">
      <van-progress :percentage="uploadPercent" stroke-width="4" />
      <span class="attach-progress-text">正在上传：{{ uploadingName }}（{{ uploadPercent }}%）</span>
    </div>

    <template v-else>
      <!-- 编辑态：拍照 / 选择文件 -->
      <div v-if="!disabled" class="attach-actions">
        <button type="button" class="attach-btn" @click="pickCamera">
          <van-icon name="photograph" size="15" />
          拍照
        </button>
        <button type="button" class="attach-btn" @click="pickFiles">
          <van-icon name="plus" size="15" />
          选择文件
        </button>
        <span class="attach-count">{{ files.length }}/{{ limit }}</span>
      </div>

      <!-- 上传进度 -->
      <div v-if="uploadingName" class="attach-progress">
        <van-progress :percentage="uploadPercent" stroke-width="4" />
        <span class="attach-progress-text">正在上传：{{ uploadingName }}（{{ uploadPercent }}%）</span>
      </div>

      <!-- 文件列表（编辑态可删除） -->
      <div v-if="files.length" class="attach-list" :class="{ readonly: disabled }">
        <div v-for="(file, index) in files" :key="file + index" class="attach-item" @click="openFile(file)">
          <img v-if="isImage(file)" class="attach-thumb" :src="accessUrl(file)" alt="" />
          <van-icon v-else name="description" size="18" class="attach-icon" />
          <span class="attach-name">{{ fileNameOf(file) }}</span>
          <span class="attach-ops">
            <van-icon
              v-if="isImage(file)"
              name="eye-o"
              size="16"
              class="attach-op"
              @click.stop="previewImage(index)"
            />
            <van-icon v-if="!disabled" name="cross" size="16" class="attach-op danger" @click.stop="removeFile(index)" />
          </span>
        </div>
      </div>
      <p v-else-if="disabled" class="attach-empty">无附件</p>
    </template>

    <!-- 隐藏输入：拍照（仅混合模式需要；imageOnly 由 van-uploader accept=image/* 触发系统拍照面板） -->
    <input
      v-if="!disabled && !imageOnly"
      ref="cameraRef"
      type="file"
      accept="image/*"
      capture="environment"
      class="attach-input"
      @change="onInputChange"
    />
    <input
      v-if="!disabled && !imageOnly"
      ref="fileRef"
      type="file"
      class="attach-input"
      :multiple="limit - files.length > 1"
      @change="onInputChange"
    />
  </div>

  <!-- 内嵌预览（PDF/Office/文本/视频，与 PC FilePreview 同口径） -->
  <AttachPreview ref="previewRef" />
</template>

<script setup lang="ts">
import { computed, ref, watch } from 'vue'
import { showImagePreview, showToast } from 'vant'
import { getToken } from '@/utils/auth'
import { getApiBase } from '@/utils/server'
import { upload } from '@/utils/request'
import AttachPreview from '@/components/AttachPreview.vue'

const previewRef = ref<InstanceType<typeof AttachPreview> | null>(null)

const props = withDefaults(
  defineProps<{
    /** 逗号分隔的文件地址（与 PC FileUpload 存储口径一致：/profile/upload/...） */
    modelValue?: string
    /** 数量上限（PC attachLimit 口径，默认 5） */
    limit?: number
    /** 单文件大小上限 MB */
    fileSize?: number
    /** 只允许图片（缩略图九宫格） */
    imageOnly?: boolean
    /** 允许的扩展名（空=不限，如 ['doc','pdf']） */
    fileType?: string[]
    /** 只读回显（无上传/删除） */
    disabled?: boolean
  }>(),
  { modelValue: '', limit: 5, fileSize: 50, imageOnly: false, fileType: () => [], disabled: false }
)

const emit = defineEmits<{ (e: 'update:modelValue', value: string): void }>()

const maxSizeBytes = props.fileSize * 1024 * 1024
const IMAGE_EXTS = ['png', 'jpg', 'jpeg', 'gif', 'webp', 'bmp']

const files = ref<string[]>([])
const cameraRef = ref<HTMLInputElement>()
const fileRef = ref<HTMLInputElement>()

/** 纯图片九宫格的受控数组（van-uploader 需要 [{url}] 形状） */
const viewImages = computed({
  get: () => files.value.filter(isImage).map((f) => ({ url: accessUrl(f), fileName: f })),
  set: () => {
    /* 删除走 @delete 同步 files，排序场景 mobile 不提供 */
  }
})

watch(
  () => props.modelValue,
  (val) => {
    const list = String(val || '')
      .split(',')
      .map((s) => s.trim())
      .filter(Boolean)
    // 仅在外部值与本地不同步时重置，避免上传过程中被覆盖
    if (list.join(',') !== files.value.join(',')) files.value = list
  },
  { immediate: true }
)

function isImage(url: string) {
  return IMAGE_EXTS.includes(extOf(url))
}

function extOf(url: string) {
  const name = fileNameOf(url)
  const idx = name.lastIndexOf('.')
  return idx > -1 ? name.slice(idx + 1).toLowerCase() : ''
}

function fileNameOf(url: string) {
  const s = String(url || '')
  const name = s.slice(s.lastIndexOf('/') + 1) || s
  try {
    return decodeURIComponent(name)
  } catch {
    return name
  }
}

/** 与 flow/detail attachAccessUrl 同口径：<a> 无法带 Authorization，用 token 参数换取资源访问 */
function accessUrl(url: string) {
  if (!url) return ''
  if (/^https?:\/\//i.test(url)) return url
  return `${getApiBase()}/common/file/access?resource=${encodeURIComponent(url)}&token=${getToken()}`
}

function emitValue() {
  emit('update:modelValue', files.value.join(','))
}

/* ===== 选择与上传 ===== */

function pickCamera() {
  cameraRef.value?.click()
}

function pickFiles() {
  fileRef.value?.click()
}

async function onInputChange(event: Event) {
  const input = event.target as HTMLInputElement
  const picked = Array.from(input.files || [])
  input.value = ''
  await uploadMany(picked)
}

async function onImageAfterRead(items: any) {
  const list = Array.isArray(items) ? items : [items]
  await uploadMany(list.map((item: any) => item.file as File).filter(Boolean))
}

function onImageDelete(_file: unknown, detail: { index: number }) {
  // 九宫格仅包含图片文件，按展示下标映射回 files 里的实际文件
  const img = files.value.filter(isImage)[detail?.index ?? -1]
  if (img) {
    files.value = files.value.filter((f) => f !== img)
    emitValue()
  }
}

function onOversize() {
  showToast(`文件大小不能超过 ${props.fileSize}MB`)
}

async function uploadMany(picked: File[]) {
  const remain = props.limit - files.value.length
  if (picked.length > remain) {
    showToast(`最多上传 ${props.limit} 个文件`)
  }
  const batch = picked.slice(0, Math.max(0, remain))
  for (const file of batch) {
    const err = validateFile(file)
    if (err) {
      showToast(err)
      continue
    }
    uploadingName.value = file.name
    uploadPercent.value = 0
    try {
      const res = await upload(file, (percent) => {
        uploadPercent.value = percent
      })
      const saved = res.fileName || res.newFileName || res.url || ''
      if (saved) {
        files.value = [...files.value, saved]
        emitValue()
      }
    } catch {
      showToast(`「${file.name}」上传失败，请重试`)
    }
  }
  uploadingName.value = ''
  uploadPercent.value = 0
}

function validateFile(file: File) {
  if (file.name.includes(',')) return '文件名不能包含英文逗号'
  if (props.fileType.length) {
    const ext = file.name.slice(file.name.lastIndexOf('.') + 1).toLowerCase()
    if (!props.fileType.includes(ext)) return `仅支持 ${props.fileType.join('/')} 格式`
  }
  if (file.size > maxSizeBytes) return `文件大小不能超过 ${props.fileSize}MB`
  return ''
}

/* ===== 展示 ===== */

const uploadingName = ref('')
const uploadPercent = ref(0)

function previewImage(index: number) {
  const urls = files.value.filter(isImage).map((f) => accessUrl(f))
  const start = urls.indexOf(accessUrl(files.value[index]))
  if (start > -1) showImagePreview({ images: urls, startPosition: start, closeable: true })
}

function removeFile(index: number) {
  files.value.splice(index, 1)
  emitValue()
}

function openFile(url: string) {
  // 图片走大图预览（可缩放、多张切换）；PDF/Office/文本/视频走内嵌预览组件（与 PC FilePreview 同口径）
  if (isImage(url)) {
    previewImage(files.value.indexOf(url))
  } else {
    previewRef.value?.open(url)
  }
}
</script>

<style scoped lang="scss">
.attach-upload {
  width: 100%;
}

.attach-actions {
  display: flex;
  align-items: center;
  gap: 8px;
}

.attach-btn {
  display: inline-flex;
  align-items: center;
  gap: 4px;
  height: 32px;
  padding: 0 12px;
  font-family: inherit;
  font-size: 12px;
  color: var(--edop-color-primary-lift);
  background: rgba(110, 159, 232, 0.12);
  border: 1px dashed rgba(110, 159, 232, 0.4);
  border-radius: 8px;
}

.attach-count {
  margin-left: auto;
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
}

.attach-progress {
  margin-top: 8px;
}

.attach-progress-text {
  display: block;
  margin-top: 4px;
  font-size: 10px;
  line-height: 1.4;
  color: var(--edop-text-on-dark-3);
  overflow: hidden;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.attach-list {
  display: flex;
  flex-direction: column;
  gap: 6px;
  margin-top: 8px;
}

.attach-item {
  display: flex;
  align-items: center;
  gap: 8px;
  padding: 6px 8px;
  background: rgba(255, 255, 255, 0.04);
  border: 1px solid var(--edop-dark-border-weak);
  border-radius: 8px;
  cursor: pointer;
}

.attach-thumb {
  flex: none;
  width: 34px;
  height: 34px;
  object-fit: cover;
  border-radius: 6px;
}

.attach-icon {
  flex: none;
  color: #7ea6d9;
}

.attach-name {
  flex: 1;
  min-width: 0;
  font-size: 12px;
  color: var(--edop-text-on-dark);
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}

.attach-ops {
  flex: none;
  display: inline-flex;
  gap: 8px;
}

.attach-op {
  color: var(--edop-text-on-dark-3);
}

.attach-op.danger {
  color: var(--edop-color-danger);
}

.attach-empty {
  margin: 4px 0 0;
  font-size: 11px;
  color: var(--edop-text-on-dark-4);
}

.attach-input {
  display: none;
}

/* 九宫格暗色适配（与点检页同口径） */
.attach-upload :deep(.van-uploader__preview) {
  margin: 0 6px 6px 0;
}

.attach-upload :deep(.van-uploader__upload) {
  width: 62px;
  height: 62px;
  background: rgba(255, 255, 255, 0.05);
  border: 1px dashed var(--edop-dark-border-weak);
  border-radius: 8px;
}

.attach-upload :deep(.van-uploader__preview-image) {
  width: 62px;
  height: 62px;
  border-radius: 8px;
}

.attach-upload :deep(.van-uploader__delete) {
  width: 14px;
  height: 14px;
  top: -6px;
  right: -6px;
}
</style>
