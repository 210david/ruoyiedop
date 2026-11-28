<template>
  <div class="app-container sys-license-page">
    <!-- ===== 授权信息卡片 ===== -->
    <div class="surface">
      <div class="toolbar">
        <div class="left">
          <div class="filter-title"><span class="glyph"></span> 授权信息</div>
        </div>
      </div>
      <div class="card-body" v-loading="loading">
        <el-alert
          v-if="info.licensed && info.statusText === '即将到期'"
          class="status-alert"
          :title="`系统授权将于 ${info.expireAt} 到期（剩余 ${info.remainingDays} 天），请联系服务商续期`"
          type="warning"
          :closable="false"
          show-icon
        />
        <div class="status-banner" :class="statusBannerClass">
          <div class="status-main">
            <span class="status-label">当前状态</span>
            <span class="status-value">{{ info.statusText || '加载中' }}</span>
          </div>
          <div class="status-sub" v-if="info.licensed && info.expireAt">
            有效期至 {{ info.expireAt }}，剩余 {{ info.remainingDays }} 天
          </div>
          <div class="status-sub" v-else>尚未导入授权文件</div>
        </div>
        <el-descriptions :column="2" border class="license-desc">
          <el-descriptions-item label="客户名称">
            <span>{{ info.customer || '—' }}</span>
          </el-descriptions-item>
          <el-descriptions-item label="产品版本">
            <span>{{ productName }} {{ info.productVersion || '' }}</span>
          </el-descriptions-item>
          <el-descriptions-item label="授权用户数">
            <span v-if="info.licensed">{{ info.maxUsers }} 个（当前已启用 {{ info.currentUsers }} 个）</span>
            <span v-else>—</span>
          </el-descriptions-item>
          <el-descriptions-item label="签发日期">
            <span>{{ info.issuedAt || '—' }}</span>
          </el-descriptions-item>
          <el-descriptions-item label="有效期至" :span="2">
            <span v-if="info.licensed">
              {{ info.expireAt }}
              <span class="field-tip">剩余 {{ info.remainingDays }} 天</span>
            </span>
            <span v-else>—</span>
          </el-descriptions-item>
          <el-descriptions-item label="机器标识码" :span="2">
            <span class="path-text">{{ info.machineCode || '—' }}</span>
            <el-button link type="primary" class="copy-btn" @click="copyMachineCode">复制</el-button>
            <span class="field-tip">申请授权文件时需提供给服务商</span>
          </el-descriptions-item>
        </el-descriptions>

        <!-- 导入区 -->
        <div class="import-block">
          <div class="import-title">导入授权文件</div>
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
            <el-button @click="getInfo">刷新授权状态</el-button>
          </div>
          <div class="import-tip">
            文件无效、与服务器不匹配或已过期时会给出具体原因；申请授权文件时请将上方机器标识码提供给服务商。
          </div>
        </div>
      </div>
    </div>

    <!-- ===== 授权说明卡片 ===== -->
    <div class="surface license-card">
      <div class="filter-title"><span class="glyph"></span> 授权说明</div>
      <div class="card-body">
        <el-alert
          title="授权文件由服务商签发，包含客户名称、授权用户数与有效期等信息。如授权即将到期、已过期或需扩容用户数，请联系服务商重新获取授权文件。"
          type="info"
          :closable="false"
          show-icon
        />
      </div>
    </div>
  </div>
</template>

<script setup name="License">
import { getLicenseInfo, importLicense } from "@/api/system/license"

const { proxy } = getCurrentInstance()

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
  if (s === "已过期" || s === "签名校验失败") return "is-danger"
  return "is-default"
})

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
  navigator.clipboard.writeText(code).then(() => {
    proxy.$modal.msgSuccess("机器标识码已复制")
  }).catch(() => {
    // 兼容非 HTTPS 环境
    const input = document.createElement("textarea")
    input.value = code
    document.body.appendChild(input)
    input.select()
    document.execCommand("copy")
    document.body.removeChild(input)
    proxy.$modal.msgSuccess("机器标识码已复制")
  })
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
.sys-license-page .card-body {
  padding: 16px 20px 20px;
}
.path-text {
  font-family: Consolas, Monaco, monospace;
  background: var(--el-fill-color-light, #f5f7fa);
  padding: 2px 8px;
  border-radius: 4px;
  display: inline-block;
  word-break: break-all;
}
.copy-btn {
  margin-left: 8px;
}
.field-tip {
  margin-left: 8px;
  color: var(--el-text-color-secondary, #909399);
  font-size: 12px;
}
.status-alert {
  margin-bottom: 14px;
}
/* ===== 状态横幅 ===== */
.status-banner {
  border-radius: 6px;
  padding: 14px 18px;
  margin-bottom: 16px;
  border: 1px solid var(--el-border-color-lighter, #e4e7ed);
  background: var(--el-fill-color-lighter, #fafafa);
}
.status-banner.is-success {
  background: var(--el-color-success-light-9, #f0f9eb);
  border-color: var(--el-color-success-light-7, #e1f3d8);
}
.status-banner.is-warning {
  background: var(--el-color-warning-light-9, #fdf6ec);
  border-color: var(--el-color-warning-light-7, #faecd8);
}
.status-banner.is-danger {
  background: var(--el-color-danger-light-9, #fef0f0);
  border-color: var(--el-color-danger-light-7, #fde2e2);
}
.status-main {
  display: flex;
  align-items: center;
}
.status-label {
  font-size: 13px;
  color: var(--el-text-color-secondary, #909399);
  margin-right: 12px;
}
.status-value {
  font-size: 20px;
  font-weight: 600;
  color: var(--el-text-color-primary, #303133);
}
.is-success .status-value { color: var(--el-color-success, #67c23a); }
.is-warning .status-value { color: var(--el-color-warning, #e6a23c); }
.is-danger .status-value { color: var(--el-color-danger, #f56c6c); }
.is-default .status-value { color: var(--el-text-color-secondary, #909399); }
.status-sub {
  margin-top: 4px;
  font-size: 12px;
  color: var(--el-text-color-secondary, #909399);
}
/* ===== 描述表格 ===== */
.license-desc {
  margin-top: 4px;
}
.sys-license-page :deep(.el-descriptions-item__label) {
  width: 130px;
  min-width: 130px;
  vertical-align: middle;
}
/* ===== 导入区 ===== */
.import-block {
  margin-top: 20px;
  max-width: 640px;
}
.import-title {
  font-weight: 600;
  margin-bottom: 10px;
}
.sys-license-page :deep(.el-upload-dragger) {
  padding: 20px 16px;
}
.upload-drag {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 4px;
}
.upload-icon {
  font-size: 32px;
  color: var(--el-color-primary, #409eff);
}
.upload-text {
  font-size: 14px;
  color: var(--el-text-color-regular, #606266);
}
.upload-text em {
  color: var(--el-color-primary, #409eff);
  font-style: normal;
}
.upload-sub {
  font-size: 12px;
  color: var(--el-text-color-secondary, #909399);
}
.import-actions {
  margin-top: 12px;
}
.import-tip {
  margin-top: 8px;
  color: var(--el-text-color-secondary, #909399);
  font-size: 12px;
  line-height: 1.6;
}
.license-card {
  margin-top: 16px;
}
</style>
