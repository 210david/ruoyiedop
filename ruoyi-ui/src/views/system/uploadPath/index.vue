<template>
  <div class="app-container sys-upload-path-page">
    <!-- ===== 当前配置卡片 ===== -->
    <div class="surface">
      <div class="card-body" v-loading="loading">
        <el-descriptions :column="1" border>
          <el-descriptions-item label="当前生效路径">
            <span class="path-text">{{ info.effectivePath || '-' }}</span>
          </el-descriptions-item>
          <el-descriptions-item label="配置来源">
            <el-tag :type="sourceTagType" size="small">{{ info.sourceText || '-' }}</el-tag>
            <el-alert
              v-if="info.source === 'env'"
              class="source-alert"
              title="当前由环境变量 EDOP_UPLOAD_PATH 指定上传路径，页面修改不生效；如需页面配置，请先移除该环境变量并重启服务"
              type="warning"
              :closable="false"
              show-icon
            />
          </el-descriptions-item>
          <el-descriptions-item label="数据库配置值">
            <span class="path-text">{{ info.dbPath || '未设置（使用配置文件默认值）' }}</span>
          </el-descriptions-item>
          <el-descriptions-item label="环境变量">
            <span class="path-text">EDOP_UPLOAD_PATH</span>
            <span class="field-tip">当前值：</span>
            <span class="path-text">{{ info.envPath || '未设置' }}</span>
            <span class="field-tip">（若设置该环境变量，将优先于页面配置）</span>
          </el-descriptions-item>
          <el-descriptions-item label="目录状态">
            <el-tag :type="info.exists ? 'success' : 'danger'" size="small">{{ info.exists ? '目录存在' : '目录不存在' }}</el-tag>
            <el-tag class="status-gap" :type="info.writable ? 'success' : 'warning'" size="small">{{ info.writable ? '可写' : '不可写' }}</el-tag>
          </el-descriptions-item>
          <el-descriptions-item label="目录占用">
            <span>{{ (info.usage && info.usage.totalSizeText) || '0 B' }}，共 {{ (info.usage && info.usage.fileCount) || 0 }} 个文件</span>
          </el-descriptions-item>
        </el-descriptions>

        <!-- 修改路径 -->
        <div class="edit-block" v-if="info.editable">
          <el-form ref="pathRef" :model="form" :rules="rules" label-width="90px">
            <el-form-item label="新路径" prop="path">
              <el-input v-model="form.path" placeholder="Windows 形如 D:/EDOP/uploadPath，Linux 形如 /home/edop/uploadPath" clearable />
            </el-form-item>
            <el-form-item>
              <el-button type="primary" icon="Check" :loading="saving" @click="handleUpdate" v-hasPermi="['system:uploadPath:edit']">保存并生效</el-button>
            </el-form-item>
          </el-form>
        </div>
        <el-alert
          v-else
          title="当前上传路径由环境变量指定，页面不可修改"
          type="info"
          :closable="false"
          show-icon
          class="source-alert"
        />
      </div>
    </div>

    <!-- ===== 历史文件迁移卡片 ===== -->
    <div class="surface migrate-card">
      <div class="filter-title"><span class="glyph"></span> 历史文件迁移</div>
      <div class="card-body">
        <el-alert
          title="切换上传路径后，如旧目录中仍保留历史附件，可将其迁移到当前生效目录，避免原文件读取失败。迁移按文件复制（同名同大小自动跳过），不会删除旧目录内容。"
          type="info"
          :closable="false"
          show-icon
        />
        <el-form ref="migrateRef" :model="migrateForm" :rules="migrateRules" label-width="90px" class="migrate-form">
          <el-form-item label="源目录" prop="fromPath">
            <el-input v-model="migrateForm.fromPath" placeholder="请输入旧的上传目录绝对路径" clearable />
          </el-form-item>
          <el-form-item>
            <el-button type="warning" icon="Sort" :loading="migrating" @click="handleMigrate" v-hasPermi="['system:uploadPath:migrate']">开始迁移</el-button>
          </el-form-item>
        </el-form>
      </div>
    </div>
  </div>
</template>

<script setup name="UploadPath">
import { getUploadPathInfo, updateUploadPath, migrateUploadPath } from "@/api/system/uploadPath"

const { proxy } = getCurrentInstance()

const loading = ref(true)
const saving = ref(false)
const migrating = ref(false)
const info = ref({})
const pathRef = ref(null)
const migrateRef = ref(null)

const form = ref({ path: "" })
const migrateForm = ref({ fromPath: "" })

/** 规范化路径：Windows 反斜杠统一转为正斜杠（D:\EDOP\uploadPath -> D:/EDOP/uploadPath），后端只认正斜杠 */
function normalizePath(p) {
  return (p || "").trim().replace(/\\/g, "/").replace(/\/+$/g, "")
}

const rules = {
  path: [
    { required: true, message: "请输入新的上传路径", trigger: "blur" },
    { pattern: /(^[a-zA-Z]:[\\/].*)|(^[\\/].*)/, message: "请输入绝对路径", trigger: "blur" }
  ]
}
const migrateRules = {
  fromPath: [
    { required: true, message: "请输入待迁移的源目录", trigger: "blur" },
    { pattern: /(^[a-zA-Z]:[\\/].*)|(^[\\/].*)/, message: "请输入绝对路径", trigger: "blur" }
  ]
}

const sourceTagType = computed(() => {
  const s = info.value.source
  if (s === "env") return "danger"
  if (s === "db") return "success"
  return "info"
})

/** 查询当前配置 */
function getInfo() {
  loading.value = true
  getUploadPathInfo().then(res => {
    info.value = res.data || {}
    form.value.path = info.value.dbPath || ""
  }).finally(() => {
    loading.value = false
  })
}

/** 修改上传路径 */
function handleUpdate() {
  pathRef.value.validate(valid => {
    if (!valid) return
    proxy.$modal.confirm(`确认将上传路径修改为「${form.value.path}」并立即生效？如旧目录中有历史附件，保存后请执行迁移。`).then(() => {
      saving.value = true
      form.value.path = normalizePath(form.value.path)
      updateUploadPath(form.value.path).then(res => {
        const data = res.data || {}
        proxy.$modal.msgSuccess(res.msg || "上传路径已更新并即时生效")
        if (data.needMigrate && data.oldPath) {
          migrateForm.value.fromPath = data.oldPath
          proxy.$modal.alertWarning(`上传路径已由「${data.oldPath}」切换为「${data.newPath}」。旧目录中的历史附件尚未迁移，请在下方“历史文件迁移”中确认迁移。`)
        }
        getInfo()
      }).finally(() => {
        saving.value = false
      })
    }).catch(() => {})
  })
}

/** 迁移历史文件 */
function handleMigrate() {
  migrateRef.value.validate(valid => {
    if (!valid) return
    proxy.$modal.confirm(`确认将「${migrateForm.value.fromPath}」中的文件迁移到当前上传目录？文件较多时耗时较长，请耐心等待。`).then(() => {
      migrating.value = true
      migrateForm.value.fromPath = normalizePath(migrateForm.value.fromPath)
      migrateUploadPath(migrateForm.value.fromPath).then(res => {
        const data = res.data || {}
        let msg = res.msg || "迁移完成"
        if (data.errorCount > 0) {
          msg += `（成功 ${data.fileCount} 个文件，失败 ${data.errorCount} 个）`
          proxy.$modal.alertError(msg + (data.errors && data.errors.length ? ` 首个失败原因：${data.errors[0]}` : ""))
        } else {
          proxy.$modal.msgSuccess(msg)
        }
        getInfo()
      }).finally(() => {
        migrating.value = false
      })
    }).catch(() => {})
  })
}

getInfo()
</script>

<style scoped>
.sys-upload-path-page .card-body {
  padding: 16px 20px 20px;
}
.path-text {
  word-break: break-all;
  font-family: Consolas, Monaco, monospace;
  background: var(--el-fill-color-light, #f5f7fa);
  padding: 2px 8px;
  border-radius: 4px;
  display: inline-block;
}
.status-gap {
  margin-left: 8px;
}
.field-tip {
  margin-left: 8px;
  color: var(--el-text-color-secondary, #909399);
  font-size: 12px;
}
.source-alert {
  margin-top: 10px;
  width: 100%;
}
.sys-upload-path-page :deep(.el-descriptions-item__label) {
  width: 130px;
  min-width: 130px;
  vertical-align: middle;
}
.migrate-card {
  margin-top: 16px;
}
.migrate-form {
  margin-top: 16px;
  max-width: 640px;
}
.edit-block {
  margin-top: 16px;
  max-width: 640px;
}
</style>
