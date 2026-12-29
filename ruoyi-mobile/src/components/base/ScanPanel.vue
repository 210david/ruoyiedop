<template>
  <div class="scan-widget">
    <section class="scan-panel edop-panel">
      <div class="scan-frame" :class="{ active: cameraOn }">
        <video v-show="cameraOn" ref="videoRef" class="scan-video" muted playsinline />
        <template v-if="!cameraOn">
          <span class="scan-icon">
            <van-icon name="scan" size="40" />
          </span>
          <p class="scan-title">对准单据条码</p>
          <p class="scan-desc">支持扫码枪、摄像头或手动输入</p>
        </template>
      </div>
      <button type="button" class="camera-btn edop-btn edop-btn--md edop-btn--ghost" @click="toggleCamera">
        <van-icon :name="cameraOn ? 'cross' : 'photograph'" size="15" />
        {{ cameraOn ? '关闭摄像头' : '使用摄像头扫码' }}
      </button>
    </section>

    <section class="manual-panel edop-panel">
      <label class="manual-label" for="scan-code">单据编号</label>
      <div class="wms-search">
        <van-icon name="search" size="16" />
        <input
          id="scan-code"
          ref="inputRef"
          v-model="orderNo"
          type="text"
          :placeholder="placeholder"
          @keyup.enter="submit"
        />
        <button v-if="orderNo" type="button" class="wms-search-clear" @click="orderNo = ''">
          <van-icon name="clear" size="14" />
        </button>
      </div>
      <button
        type="button"
        class="scan-submit edop-btn edop-btn--lg edop-btn--primary"
        :disabled="loading"
        @click="submit"
      >
        {{ loading ? '定位中...' : buttonText }}
      </button>
    </section>

    <p class="scan-tip">{{ tip }}</p>
  </div>
</template>

<script setup lang="ts">
import { nextTick, onBeforeUnmount, onMounted, ref } from 'vue'
import { showToast } from 'vant'

interface BarcodeDetectorLike {
  detect: (source: CanvasImageSource) => Promise<Array<{ rawValue: string }>>
}

interface BarcodeDetectorWindow {
  BarcodeDetector?: new (options: { formats: string[] }) => BarcodeDetectorLike
}

withDefaults(
  defineProps<{
    loading?: boolean
    placeholder?: string
    buttonText?: string
    tip?: string
  }>(),
  {
    loading: false,
    placeholder: '扫码枪扫描或手动输入',
    buttonText: '定位单据',
    tip: '扫描成功后自动进入对应单据'
  }
)

const emit = defineEmits<{ (e: 'locate', code: string): void }>()

const orderNo = ref('')
const cameraOn = ref(false)
const videoRef = ref<HTMLVideoElement | null>(null)
const inputRef = ref<HTMLInputElement | null>(null)

let stream: MediaStream | null = null
let detector: BarcodeDetectorLike | null = null
let scanTimer: number | undefined

function stopCamera() {
  cameraOn.value = false
  if (scanTimer) {
    window.clearTimeout(scanTimer)
    scanTimer = undefined
  }
  if (stream) {
    stream.getTracks().forEach((track) => track.stop())
    stream = null
  }
  if (videoRef.value) {
    videoRef.value.srcObject = null
  }
}

function submit() {
  const code = orderNo.value.trim()
  if (!code) {
    showToast('请扫描或输入单据编号')
    return
  }
  emit('locate', code)
}

async function scanFrame() {
  if (!cameraOn.value || !detector || !videoRef.value) return
  try {
    const codes = await detector.detect(videoRef.value)
    if (codes.length && codes[0].rawValue) {
      orderNo.value = codes[0].rawValue.trim()
      stopCamera()
      submit()
      return
    }
  } catch {
    // 单帧识别失败时继续下一帧
  }
  scanTimer = window.setTimeout(scanFrame, 400)
}

async function startCamera() {
  const detectorWindow = window as unknown as BarcodeDetectorWindow
  if (!detectorWindow.BarcodeDetector) {
    showToast('当前浏览器不支持摄像头扫码，请使用扫码枪或手动输入')
    return
  }
  try {
    stream = await navigator.mediaDevices.getUserMedia({
      video: { facingMode: 'environment' },
      audio: false
    })
    cameraOn.value = true
    await nextTick()
    if (videoRef.value) {
      videoRef.value.srcObject = stream
      await videoRef.value.play()
    }
    detector = new detectorWindow.BarcodeDetector({
      formats: ['code_128', 'code_39', 'ean_13', 'qr_code']
    })
    scanFrame()
  } catch {
    stopCamera()
    showToast('无法打开摄像头，请检查权限后重试')
  }
}

function toggleCamera() {
  if (cameraOn.value) stopCamera()
  else startCamera()
}

onMounted(() => {
  nextTick(() => inputRef.value?.focus())
})

onBeforeUnmount(stopCamera)
</script>

<style scoped lang="scss">
.scan-widget {
  display: flex;
  flex-direction: column;
  gap: var(--edop-space-12);
}

.scan-panel {
  padding: var(--edop-card-pad);
}

.scan-frame {
  position: relative;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: 6px;
  height: 210px;
  overflow: hidden;
  background:
    radial-gradient(circle at 50% 45%, rgba(110, 159, 232, 0.12), transparent 62%),
    rgba(255, 255, 255, 0.02);
  border: 1px dashed rgba(110, 159, 232, 0.38);
  border-radius: var(--edop-radius-16);
}

.scan-frame.active {
  border-style: solid;
  border-color: rgba(110, 159, 232, 0.6);
}

.scan-video {
  position: absolute;
  inset: 0;
  width: 100%;
  height: 100%;
  object-fit: cover;
}

.scan-icon {
  display: flex;
  align-items: center;
  justify-content: center;
  width: 66px;
  height: 66px;
  color: var(--edop-color-primary-light-3);
  background: rgba(110, 159, 232, 0.12);
  border: 1px solid rgba(110, 159, 232, 0.26);
  border-radius: var(--edop-radius-circle);
}

.scan-title {
  margin: 4px 0 0;
  font-size: var(--edop-font-size-14);
  font-weight: 500;
  color: var(--edop-text-on-dark);
}

.scan-desc {
  margin: 0;
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
}

/* 相机与提交按钮样式由公共类 edop-btn--md/-lg/-ghost/-primary 提供，flex 容器内居中 */
.manual-label {
  text-align: left;
}

.camera-btn {
  align-self: center;
  margin-top: var(--edop-section-gap);
}

.scan-submit:disabled {
  opacity: 0.6;
}

.manual-panel {
  display: flex;
  flex-direction: column;
  gap: var(--edop-card-gap);
  padding: var(--edop-card-pad);
}

.manual-label {
  font-size: 11px;
  color: var(--edop-text-on-dark-3);
}

.scan-submit {
  align-self: center;
  margin-top: var(--edop-space-4);
}

.scan-tip {
  margin: 0;
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
  text-align: center;
}
</style>
