<template>
  <div class="app-container">
    <el-card shadow="never">
      <template #header>
        <div class="card-header">
          <span>移动端管理</span>
          <span class="header-tip">
            模块开关控制移动端首页/应用页展示的功能入口，版本参数用于 App 升级检查
          </span>
        </div>
      </template>

      <el-form label-width="140px" v-loading="loading">
        <el-divider content-position="left">模块开关（app.mobile.modules）</el-divider>
        <el-form-item label="启用模块">
          <el-checkbox-group v-model="enabledModuleKeys">
            <el-checkbox
              v-for="item in BUILTIN_MODULES"
              :key="item.key"
              :value="item.key"
            >{{ item.name }}</el-checkbox>
          </el-checkbox-group>
          <div class="form-tip">未勾选的模块在移动端首页/应用页不展示；清空全部勾选 = 移动端按全部模块启用处理</div>
        </el-form-item>
        <el-form-item label="模块清单 JSON">
          <el-input
            v-model="modulesJson"
            type="textarea"
            :rows="4"
            placeholder='[{"key":"wms","name":"仓库管理","enabled":true}]'
          />
          <div class="form-tip">
            高级配置：可直接编辑 JSON（支持扩展模块 key，key 需与移动端分组一致）；
            勾选上方复选框会自动同步到这里，保存以本 JSON 为准
          </div>
        </el-form-item>

        <el-divider content-position="left">App 版本检查（app.mobile.version.*）</el-divider>
        <el-form-item label="最新版本号">
          <el-input v-model="versionForm.latest" placeholder="如 1.2.0；留空 = 客户端不检查更新" style="width: 320px" />
        </el-form-item>
        <el-form-item label="强制更新">
          <el-switch v-model="versionForm.force" />
          <span class="form-tip" style="margin-left: 12px">开启后旧版本客户端阻断使用，直到升级到最新版本</span>
        </el-form-item>
        <el-form-item label="下载地址">
          <el-input v-model="versionForm.url" placeholder="安装包下载地址" style="width: 480px" />
        </el-form-item>
        <el-form-item label="更新说明">
          <el-input v-model="versionForm.note" type="textarea" :rows="2" style="width: 480px" />
        </el-form-item>

        <el-form-item>
          <el-button type="primary" @click="handleSave" v-hasPermi="['system:config:edit']">保存配置</el-button>
        </el-form-item>
      </el-form>
    </el-card>
  </div>
</template>

<script setup name="Mobile" lang="ts">
import { onMounted, ref, watch } from 'vue'
import { ElMessage } from 'element-plus'
import {
  listConfig,
  getConfigKey,
  addConfig,
  updateConfig
} from '@/api/system/config'

/** 与移动端 src/config/apps.ts 分组 key 对齐的内置模块 */
const BUILTIN_MODULES = [
  { key: 'wms', name: '仓库管理' },
  { key: 'dms', name: '设备管理' },
  { key: 'flow', name: '流程管理' }
]

const MODULES_KEY = 'app.mobile.modules'
const VERSION_KEYS = {
  latest: 'app.mobile.version.latest',
  force: 'app.mobile.version.force',
  url: 'app.mobile.version.url',
  note: 'app.mobile.version.note'
}

const loading = ref(false)
const enabledModuleKeys = ref<string[]>([])
const modulesJson = ref('')

const versionForm = ref({
  latest: '',
  force: false,
  url: '',
  note: ''
})

/** 从 JSON 数组解析启用的模块 key（用于复选框回显） */
function parseEnabledKeys(json: string): string[] {
  try {
    const arr = JSON.parse(json)
    if (!Array.isArray(arr)) return []
    return arr
      .filter((item) => item && item.key && item.enabled !== false)
      .map((item) => String(item.key))
  } catch {
    return []
  }
}

/** 复选框与 JSON 双向同步：勾选变化时重建 JSON（保留非内置模块条目） */
function syncJsonFromChecks() {
  try {
    const arr = JSON.parse(modulesJson.value || '[]')
    const custom = Array.isArray(arr)
      ? arr.filter((item) => item && item.key && !BUILTIN_MODULES.some((m) => m.key === item.key))
      : []
    const builtins = BUILTIN_MODULES.map((m) => ({
      key: m.key,
      name: m.name,
      enabled: enabledModuleKeys.value.includes(m.key)
    }))
    modulesJson.value = JSON.stringify([...builtins, ...custom])
  } catch {
    // JSON 尚不合法时按仅内置模块重建
    modulesJson.value = JSON.stringify(
      BUILTIN_MODULES.map((m) => ({
        key: m.key,
        name: m.name,
        enabled: enabledModuleKeys.value.includes(m.key)
      }))
    )
  }
}

async function loadModules() {
  const value = await getConfigKey(MODULES_KEY)
  modulesJson.value = value?.data || value || ''
  enabledModuleKeys.value = parseEnabledKeys(modulesJson.value)
}

async function loadVersion() {
  const [latest, force, url, note] = await Promise.all(
    Object.values(VERSION_KEYS).map((key) => getConfigKey(key))
  )
  versionForm.value.latest = latest?.data || latest || ''
  versionForm.value.force = String(force?.data || force || '').toLowerCase() === 'true'
  versionForm.value.url = url?.data || url || ''
  versionForm.value.note = note?.data || note || ''
}

/** 按 configKey 保存参数：已存在则更新，不存在则新增 */
async function saveConfigByKey(configKey: string, configName: string, configValue: string, remark: string) {
  const list = await listConfig({ configKey, pageNum: 1, pageSize: 1 })
  const rows = list?.rows || []
  if (rows.length > 0) {
    await updateConfig({ ...rows[0], configValue })
  } else {
    await addConfig({
      configName,
      configKey,
      configValue,
      configType: 'Y',
      remark
    })
  }
}

async function handleSave() {
  // 保存前校验 JSON 合法性
  try {
    const parsed = JSON.parse(modulesJson.value || '[]')
    if (!Array.isArray(parsed)) throw new Error('not array')
  } catch {
    ElMessage.error('模块清单不是合法的 JSON 数组，请修正后保存')
    return
  }
  loading.value = true
  try {
    await saveConfigByKey(MODULES_KEY, '移动端模块清单', modulesJson.value, '移动端首页/应用页渲染的模块清单（JSON）')
    await saveConfigByKey(VERSION_KEYS.latest, '移动端App最新版本', versionForm.value.latest, 'App 最新版本号，空 = 不检查更新')
    await saveConfigByKey(VERSION_KEYS.force, '移动端App强制更新', versionForm.value.force ? 'true' : 'false', 'true = 客户端阻断使用直到升级')
    await saveConfigByKey(VERSION_KEYS.url, '移动端App下载地址', versionForm.value.url, '安装包下载地址')
    await saveConfigByKey(VERSION_KEYS.note, '移动端App更新说明', versionForm.value.note, '更新说明文案')
    ElMessage.success('保存成功')
  } finally {
    loading.value = false
  }
}

// 复选框变化同步到 JSON（初次回显发生在 onMounted，watch 不会覆盖）
watch(enabledModuleKeys, syncJsonFromChecks, { deep: true })

onMounted(async () => {
  loading.value = true
  try {
    await loadModules()
    await loadVersion()
  } finally {
    loading.value = false
  }
})
</script>

<style scoped>
.card-header {
  display: flex;
  align-items: center;
  gap: 12px;
}
.header-tip {
  font-size: 12px;
  color: #909399;
}
.form-tip {
  font-size: 12px;
  color: #909399;
  line-height: 1.6;
}
</style>
