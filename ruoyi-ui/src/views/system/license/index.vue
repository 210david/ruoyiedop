<template>
  <div class="license-fullscreen-page">
    <div class="lic-wrap">
      <div class="lic-page-head">
        <div class="lic-page-icon"><el-icon :size="24"><Stamp /></el-icon></div>
        <div class="lic-page-title">系统授权激活</div>
        <div class="lic-page-sub">{{ licActive ? '系统已授权，可正常使用' : '系统尚未授权或授权已失效，请导入服务商签发的授权文件' }}</div>
      </div>
      <el-alert
      v-if="info.licensed && info.statusText === '即将到期'"
      class="status-alert"
      :title="`系统授权将于 ${info.expireAt} 到期（剩余 ${info.remainingDays} 天），请联系服务商续期`"
      type="warning"
      :closable="false"
      show-icon
    />

    <!-- ===== 授权信息卡片 ===== -->
    <section class="rd-card">
      <div class="rd-card-header rd-card-header--flex">
        <div class="rd-card-title">
          <span class="rd-card-icon"><el-icon :size="16"><Document /></el-icon></span>
          授权信息
        </div>
        <span class="lic-status-pill" :class="statusBannerClass" v-loading="loading">
          <span class="lic-status-dot"></span>{{ info.statusText || '加载中' }}
        </span>
      </div>
      <div class="rd-card-body">
        <div class="rd-grid">
          <div class="rd-item">
            <span class="rd-label"><span class="rd-label-dot"></span>客户名称</span>
            <div class="rd-value" :class="{ 'rd-value--muted': !info.customer }">{{ info.customer || '—' }}</div>
          </div>
          <div class="rd-item">
            <span class="rd-label"><span class="rd-label-dot"></span>产品版本</span>
            <div class="rd-value">{{ productName }} {{ info.productVersion || '' }}</div>
          </div>
          <div class="rd-item">
            <span class="rd-label"><span class="rd-label-dot"></span>授权用户数</span>
            <div class="rd-value" v-if="info.licensed">{{ info.maxUsers }} 个<span class="field-tip">当前已启用 {{ info.currentUsers }} 个</span></div>
            <div class="rd-value rd-value--muted" v-else>—</div>
          </div>
          <div class="rd-item">
            <span class="rd-label"><span class="rd-label-dot"></span>签发日期</span>
            <div class="rd-value" :class="{ 'rd-value--muted': !info.issuedAt }">{{ info.issuedAt || '—' }}</div>
          </div>
          <div class="rd-item rd-item--full">
            <span class="rd-label"><span class="rd-label-dot"></span>有效期至</span>
            <div class="rd-value" v-if="info.licensed">
              {{ info.expireAt }}
              <el-tag class="expire-tag" :type="expireTagType" size="small" effect="light" round>剩余 {{ info.remainingDays }} 天</el-tag>
            </div>
            <div class="rd-value rd-value--muted" v-else>—</div>
          </div>
          <div class="rd-item rd-item--full">
            <span class="rd-label"><span class="rd-label-dot"></span>机器标识码</span>
            <div class="rd-value rd-value--mono">
              <span class="path-text">{{ info.machineCode || '—' }}</span>
              <el-button link type="primary" class="copy-btn" @click="copyMachineCode">
                <el-icon><CopyDocument /></el-icon>复制
              </el-button>
              <span class="field-tip">申请授权文件时需提供给服务商</span>
            </div>
          </div>
        </div>
      </div>
    </section>

    <!-- ===== 导入授权文件卡片 ===== -->
    <section class="rd-card">
      <div class="rd-card-header">
        <div class="rd-card-title">
          <span class="rd-card-icon"><el-icon :size="16"><UploadFilled /></el-icon></span>
          导入授权文件
        </div>
      </div>
      <div class="rd-card-body">
        <div class="import-wrap">
          <el-upload
            ref="uploadRef"
            drag
            :auto-upload="false"
            :limit="1"
            accept=".json,.lic,.txt"
            :on-change="onFileChange"
            :on-exceed="() => proxy.$modal.msgWarning('一次只能选择一个授权文件，请先移除已选文件')"
          >
            <template #trigger>
              <div class="upload-drag">
                <el-icon class="upload-icon"><Upload /></el-icon>
                <div class="upload-text">将授权文件拖到此处，或 <em>点击选择</em></div>
                <div class="upload-sub">支持 .json 授权文件，导入后立即生效，无需重启</div>
              </div>
            </template>
          </el-upload>
          <div class="import-actions">
            <el-button type="primary" icon="Check" :loading="importing" :disabled="!pickedFile"
              v-hasPermi="['system:license:import']" @click="handleImport">导入并生效</el-button>
            <el-button v-if="licActive" type="success" icon="Promotion" @click="goSystem">进入系统</el-button>
            <el-button icon="Refresh" @click="getInfo">刷新授权状态</el-button>
          </div>
          <div class="import-tip">
            文件无效、与服务器不匹配或已过期时会给出具体原因；申请授权文件时请将上方机器标识码提供给服务商。
          </div>
        </div>
      </div>
    </section>

    <!-- ===== 授权说明卡片 ===== -->
    <section class="rd-card">
      <div class="rd-card-header">
        <div class="rd-card-title">
          <span class="rd-card-icon"><el-icon :size="16"><InfoFilled /></el-icon></span>
          授权说明
        </div>
      </div>
      <div class="rd-card-body">
        <div class="lic-note">
          <el-icon class="lic-note-icon"><InfoFilled /></el-icon>
          <div class="lic-note-text">
            授权文件由服务商签发，包含客户名称、授权用户数与有效期等信息。如授权<b>即将到期</b>、<b>已过期</b>或需<b>扩容用户数</b>，请联系服务商重新获取授权文件。
          </div>
        </div>
      </div>
    </section>
    </div>
  </div>
</template>

<script setup name="License">
import { getLicenseInfo, importLicense } from "@/api/system/license"
import { Document, UploadFilled, Upload, CopyDocument, InfoFilled, Stamp, Promotion } from "@element-plus/icons-vue"
import { useRouter } from "vue-router"
import useUserStore from "@/store/modules/user"

const { proxy } = getCurrentInstance()
const router = useRouter()
const userStore = useUserStore()

const productName = ref("EDOP")
const loading = ref(true)
const importing = ref(false)
const info = ref({})
const uploadRef = ref(null)
const pickedFile = ref(null)

const statusBannerClass = computed(() => {
  const s = info.value.statusText
  if (s === "正常") return "is-success"
  if (s === "即将到期") return "is-warning"
  if (s === "已过期" || s === "签名校验失败" || s === "机器码不匹配") return "is-danger"
  return "is-default"
})

const expireTagType = computed(() => {
  if (info.value.remainingDays <= 30) return "danger"
  if (info.value.remainingDays <= 90) return "warning"
  return "success"
})

/** 授权是否已生效（正常/即将到期均可进入系统） */
const licActive = computed(() => {
  const s = info.value.statusText
  return s === "正常" || s === "即将到期"
})

/** 导入授权成功后进入系统 */
function goSystem() {
  router.push("/index")
}

/** 查询授权信息 */
function getInfo() {
  loading.value = true
  getLicenseInfo().then(res => {
    info.value = res.data || {}
    if (info.value.productName) {
      productName.value = info.value.productName
    }
  }).finally(() => {
    loading.value = false
  })
}

/** 复制机器标识码 */
function copyMachineCode() {
  const code = info.value.machineCode || ""
  if (!code) return
  // navigator.clipboard 仅在安全上下文（HTTPS/localhost）可用；
  // 生产经 http://IP:端口 访问时为 undefined，直接调用会抛 TypeError，
  // 因此先判断再走 HTTP 兼容方案（execCommand）
  if (navigator.clipboard && window.isSecureContext) {
    navigator.clipboard.writeText(code).then(() => {
      proxy.$modal.msgSuccess("机器标识码已复制")
    }).catch(() => copyFallback(code))
  } else {
    copyFallback(code)
  }
}

/** HTTP 环境复制兜底（隐藏 textarea + execCommand） */
function copyFallback(code) {
  const input = document.createElement("textarea")
  input.value = code
  input.style.position = "fixed"
  input.style.opacity = "0"
  document.body.appendChild(input)
  input.focus()
  input.select()
  let ok = false
  try { ok = document.execCommand("copy") } catch (e) { ok = false }
  document.body.removeChild(input)
  if (ok) {
    proxy.$modal.msgSuccess("机器标识码已复制")
  } else {
    proxy.$alert(code, "请手动复制机器标识码", { confirmButtonText: "知道了" })
  }
}

/** 选择文件（仅记录，不自动上传） */
function onFileChange(file) {
  pickedFile.value = file.raw
}

/** 导入授权文件 */
function handleImport() {
  if (!pickedFile.value) {
    proxy.$modal.msgWarning("请先选择授权文件")
    return
  }
  importing.value = true
  const formData = new FormData()
  formData.append("file", pickedFile.value)
  importLicense(formData).then(res => {
    const data = res.data || {}
    proxy.$modal.alertSuccess(
      `授权导入成功：客户「${data.customer || "-"}」，有效期至 ${data.expireAt || "-"}（剩余 ${data.remainingDays} 天）`
    )
    clearPicked()
    getInfo()
    // 导入成功后重置授权检查标记，进入系统时守卫重新校验（此时已放行）
    userStore.licenseChecked = false
  }).finally(() => {
    importing.value = false
  })
}

/** 清空已选文件 */
function clearPicked() {
  pickedFile.value = null
  if (uploadRef.value) {
    uploadRef.value.clearFiles()
  }
}

getInfo()
</script>

<style scoped>
/* ===== 独立全屏授权页（泛微模式） ===== */
.license-fullscreen-page {
  position: fixed;
  inset: 0;
  z-index: 2000;
  overflow-y: auto;
  background:
    radial-gradient(800px 400px at 90% -10%, rgb(37 99 235 / 0.08), transparent 60%),
    radial-gradient(600px 300px at 0% 110%, rgb(99 102 241 / 0.08), transparent 60%),
    linear-gradient(160deg, #f0f6ff 0%, #f8fafc 50%, #eef2ff 100%);
  padding: 40px 16px 56px;
}
.lic-wrap {
  max-width: 880px;
  margin: 0 auto;
}
.lic-page-head {
  text-align: center;
  margin-bottom: 24px;
}
.lic-page-icon {
  width: 56px;
  height: 56px;
  margin: 0 auto;
  display: flex;
  align-items: center;
  justify-content: center;
  border-radius: 14px;
  color: #fff;
  background: linear-gradient(135deg, #2563eb 0%, #3b82f6 100%);
  box-shadow: 0 8px 20px rgb(37 99 235 / 0.3);
}
.lic-page-title {
  font-size: 22px;
  font-weight: 700;
  color: #1e293b;
  margin-top: 12px;
  letter-spacing: -0.02em;
}
.lic-page-sub {
  font-size: 13px;
  color: #64748b;
  margin-top: 6px;
}
.status-alert {
  margin-bottom: 16px;
  border-radius: 8px;
}
/* 状态徽章（卡片头部右侧） */
.lic-status-pill {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  padding: 4px 14px;
  border-radius: 999px;
  font-size: 13px;
  font-weight: 600;
  background: #f3f4f6;
  color: #6b7280;
}
.lic-status-dot {
  width: 7px;
  height: 7px;
  border-radius: 50%;
  background: currentColor;
  box-shadow: 0 0 0 3px rgb(0 0 0 / 0.06);
}
.lic-status-pill.is-success { background: #ecfdf5; color: #059669; }
.lic-status-pill.is-warning { background: #fffbeb; color: #d97706; }
.lic-status-pill.is-danger { background: #fef2f2; color: #dc2626; }
.lic-status-pill.is-danger .lic-status-dot { animation: lic-pulse 1.6s ease-in-out infinite; }
@keyframes lic-pulse {
  0%, 100% { opacity: 1; }
  50% { opacity: 0.45; }
}
/* ===== 卡片 ===== */
.rd-card {
  background: #fff;
  border: 1px solid #e5e7eb;
  border-radius: 12px;
  box-shadow: 0 1px 2px 0 rgb(0 0 0 / 0.05);
  transition: box-shadow 0.25s cubic-bezier(0.4, 0, 0.2, 1);
  overflow: hidden;
  margin-bottom: 16px;
}
.rd-card:hover {
  box-shadow: 0 4px 6px -1px rgb(0 0 0 / 0.1), 0 2px 4px -2px rgb(0 0 0 / 0.1);
}
.rd-card-header {
  padding: 12px 20px;
  background: linear-gradient(to right, #f9fafb, #fff);
  border-bottom: 1px solid #f3f4f6;
}
.rd-card-title {
  display: flex;
  align-items: center;
  gap: 10px;
  font-size: 16px;
  font-weight: 700;
  color: #111827;
}
.rd-card-icon {
  width: 32px;
  height: 32px;
  display: flex;
  align-items: center;
  justify-content: center;
  background: #fff;
  border: 1px solid #e5e7eb;
  border-radius: 8px;
  color: #2563eb;
  box-shadow: 0 1px 2px 0 rgb(0 0 0 / 0.05);
}
.rd-card-body {
  padding: 20px 24px;
}
/* ===== 信息网格 ===== */
.rd-grid {
  display: grid;
  grid-template-columns: repeat(2, 1fr);
  column-gap: 32px;
  row-gap: 20px;
}
.rd-item--full {
  grid-column: 1 / -1;
}
.rd-label {
  display: flex;
  align-items: center;
  gap: 6px;
  font-size: 12px;
  font-weight: 500;
  color: #6b7280;
  letter-spacing: 0.025em;
  margin-bottom: 8px;
}
.rd-label-dot {
  width: 4px;
  height: 4px;
  border-radius: 50%;
  background: #d1d5db;
}
.rd-value {
  font-size: 14px;
  font-weight: 500;
  color: #111827;
  border-left: 2px solid #f3f4f6;
  padding-left: 12px;
  min-height: 22px;
  display: flex;
  align-items: center;
  flex-wrap: wrap;
  gap: 6px;
  word-break: break-all;
}
.rd-value--muted {
  color: #9ca3af;
}
.rd-value--mono .path-text {
  font-family: Consolas, Monaco, monospace;
  background: #f5f7fa;
  padding: 3px 10px;
  border-radius: 6px;
  letter-spacing: 0.02em;
}
.copy-btn {
  margin-left: 4px;
  padding: 0;
  height: auto;
}
.expire-tag {
  font-variant-numeric: tabular-nums;
}
.field-tip {
  color: #9ca3af;
  font-size: 12px;
  font-weight: 400;
}
/* ===== 导入区 ===== */
.import-wrap {
  max-width: 680px;
}
.sys-license-page :deep(.el-upload),
.sys-license-page :deep(.el-upload-dragger) {
  width: 100%;
}
.sys-license-page :deep(.el-upload-dragger) {
  padding: 24px 16px;
  border-radius: 10px;
  transition: border-color 0.2s, background-color 0.2s;
}
.sys-license-page :deep(.el-upload-dragger:hover) {
  border-color: #2563eb;
  background: #f0f5ff;
}
.upload-drag {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 4px;
}
.upload-icon {
  font-size: 34px;
  color: #2563eb;
  margin-bottom: 4px;
}
.upload-text {
  font-size: 14px;
  color: #374151;
}
.upload-text em {
  color: #2563eb;
  font-style: normal;
  font-weight: 600;
}
.upload-sub {
  font-size: 12px;
  color: #9ca3af;
}
.import-actions {
  margin-top: 14px;
}
.import-tip {
  margin-top: 10px;
  color: #9ca3af;
  font-size: 12px;
  line-height: 1.6;
}
/* ===== 授权说明 ===== */
.lic-note {
  display: flex;
  align-items: flex-start;
  gap: 10px;
  background: #f0f5ff;
  border: 1px solid #dbe6ff;
  border-left: 3px solid #2563eb;
  border-radius: 8px;
  padding: 12px 16px;
}
.lic-note-icon {
  color: #2563eb;
  font-size: 16px;
  margin-top: 2px;
  flex-shrink: 0;
}
.lic-note-text {
  font-size: 13px;
  line-height: 1.7;
  color: #374151;
}
.lic-note-text b {
  color: #1d4ed8;
  font-weight: 600;
}
.rd-card-header--flex {
  display: flex;
  align-items: center;
  justify-content: space-between;
}
/* ===== 入场动画 ===== */
.rd-card {
  animation: lic-fade-in 0.35s ease both;
}
.rd-card:nth-of-type(1) { animation-delay: 0.05s; }
.rd-card:nth-of-type(2) { animation-delay: 0.1s; }
.rd-card:nth-of-type(3) { animation-delay: 0.15s; }
@keyframes lic-fade-in {
  from {
    opacity: 0;
    transform: translateY(8px);
  }
  to {
    opacity: 1;
    transform: translateY(0);
  }
}
@media (max-width: 768px) {
  .rd-grid {
    grid-template-columns: 1fr;
  }
}
</style>
