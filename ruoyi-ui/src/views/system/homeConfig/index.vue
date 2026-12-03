<template>
  <div class="app-container">
    <el-card shadow="never">
      <template #header>
        <div class="card-header">
          <span>首页配置</span>
          <el-button type="primary" :loading="saving" v-hasPermi="['system:config:edit']" @click="handleSave">保存配置</el-button>
        </div>
      </template>
      <el-form :model="form" label-width="120px" style="max-width: 640px">
        <el-form-item label="系统名称" prop="systemName">
          <el-input v-model="form.systemName" placeholder="请输入系统名称，如：云淀淀粉数字化运营平台" maxlength="50" show-word-limit />
          <div class="form-tip">显示在左侧边栏顶部、浏览器标签页标题</div>
        </el-form-item>
        <el-form-item label="系统Logo" prop="logo">
          <ImageUpload :modelValue="form.logo" :limit="1" :fileSize="2" :fileType="['png', 'jpg', 'jpeg', 'svg']" @update:modelValue="onLogoChange" />
          <div class="form-tip">显示在侧边栏顶部，建议使用透明底 PNG，尺寸不小于 64×64；留空使用系统默认Logo</div>
        </el-form-item>
        <el-form-item>
          <el-button @click="loadConfig">重新加载</el-button>
        </el-form-item>
      </el-form>
    </el-card>
  </div>
</template>

<script setup name="HomeConfig">
import { getHomeConfig, saveHomeConfig } from '@/api/system/homeConfig'
import ImageUpload from '@/components/ImageUpload'
import useSettingsStore from '@/store/modules/settings'

const { proxy } = getCurrentInstance()
const settingsStore = useSettingsStore()

const form = ref({
  systemName: '',
  logo: []
})
const saving = ref(false)

function loadConfig() {
  getHomeConfig().then(data => {
    form.value.systemName = data.systemName || ''
    form.value.logo = data.logo ? data.logo.split(',').filter(Boolean) : []
  })
}

function onLogoChange(val) {
  form.value.logo = Array.isArray(val) ? val : (val ? [val] : [])
}

function handleSave() {
  if (!form.value.systemName || !form.value.systemName.trim()) {
    proxy.$modal.msgError('系统名称不能为空')
    return
  }
  saving.value = true
  saveHomeConfig({
    systemName: form.value.systemName.trim(),
    logo: Array.isArray(form.value.logo) ? form.value.logo.join(',') : (form.value.logo || '')
  }).then(() => {
    proxy.$modal.msgSuccess('保存成功，刷新页面后生效')
    // 即时应用：更新标题与Logo
    settingsStore.homeConfig.systemName = form.value.systemName.trim()
    settingsStore.homeConfig.logo = Array.isArray(form.value.logo) ? form.value.logo.join(',') : ''
    window.dispatchEvent(new CustomEvent('home-config-changed'))
  }).catch(() => {
    proxy.$modal.msgError('保存失败，请检查网络或权限')
  }).finally(() => {
    saving.value = false
  })
}

onMounted(() => {
  loadConfig()
})
</script>

<style scoped>
.card-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
}
.form-tip {
  font-size: 12px;
  color: #909399;
  line-height: 1.6;
  margin-top: 4px;
  width: 100%;
}
</style>
