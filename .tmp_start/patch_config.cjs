// 同步参数设置页改进（布尔开关 + 键名只读）到其余分支仓
const fs = require('fs');
const path = require('path');

const repos = [
  'D:\\EDOP_QY\\EDOP_YHNY',
  'D:\\EDOP_QY\\EDOP_YLSP',
  'D:\\EDOP_QY\\EDOP_LYJS',
  'D:\\EDOP_QY\\EDOP_CFSP\\EDOP_CFSP_KF',
  'D:\\EDOP_QY\\EDOP_DWX',
  'E:\\AIcode\\EDOP\\RuoYi\\RuoYi-Vue3'
];

const keyItemOld = `            <el-form-item label="参数键名" prop="configKey">
              <el-input v-model="form.configKey" placeholder="请输入参数键名" :disabled="form.configType === 'Y' && form.configId != null" />
            </el-form-item>`;

const keyItemNew = `            <el-form-item label="参数键名" prop="configKey">
              <el-input v-model="form.configKey" placeholder="请输入参数键名" :disabled="form.configId != null" />
            </el-form-item>`;

const valueItemOld = `            <el-form-item label="参数键值" prop="configValue">
              <el-input v-model="form.configValue" type="textarea" placeholder="请输入参数键值" :rows="3" />
            </el-form-item>`;

const valueItemNew = `            <el-form-item label="参数键值" prop="configValue">
              <div v-if="boolMode" class="bool-switch-box">
                <el-switch v-model="form.configValue" :active-value="boolMode === 'tf' ? 'true' : '1'" :inactive-value="boolMode === 'tf' ? 'false' : '0'" inline-prompt active-text="开启" inactive-text="关闭" class="bool-switch" />
                <span class="bool-state" :class="{ 'is-on': isBoolOn }">{{ isBoolOn ? '当前开启' : '当前关闭' }}</span>
                <span class="bool-map">开启 = 存储值「{{ boolMode === 'tf' ? 'true' : '1' }}」，关闭 = 存储值「{{ boolMode === 'tf' ? 'false' : '0' }}」</span>
              </div>
              <el-input v-else v-model="form.configValue" type="textarea" placeholder="请输入参数键值" :rows="3" />
            </el-form-item>`;

const alertOld = `            <el-alert v-if="form.configType === 'Y' && form.configId != null" type="warning" :closable="false" show-icon style="margin-top: 4px">
              <template #title>系统内置参数：仅允许修改参数键值和备注，参数名称、键名和内置类型不可更改</template>
            </el-alert>`;

const alertNew = `            <el-alert v-if="form.configId != null" type="warning" :closable="false" show-icon style="margin-top: 4px">
              <template #title>{{ form.configType === 'Y' ? '系统内置参数：仅允许修改参数键值和备注，参数名称、键名和内置类型不可更改' : '参数键名创建后不可修改，业务系统按键名读取参数，如需调整请新增参数后停用旧参数' }}</template>
            </el-alert>`;

const computedAnchor = `const { queryParams, form, rules } = toRefs(data)`;

const computedBlock = `const { queryParams, form, rules } = toRefs(data)

/** 布尔类参数识别：值为 true/false，或 0/1 且键名/备注具有布尔语义 */
const boolMode = computed(() => {
  const v = String(form.value.configValue ?? '').trim()
  const k = form.value.configKey || ''
  if (v.toLowerCase() === 'true' || v.toLowerCase() === 'false') return 'tf'
  if (v === '1' || v === '0') {
    if (/(enable|enabled|able|flag|switch|open|allow|need|use|verify|captcha|login)/i.test(k)) return '01'
    if (/(开关|是否|允许|启用|需要|开启|禁止)/.test(form.value.remark || '')) return '01'
  }
  return null
})

const isBoolOn = computed(() => {
  if (!boolMode.value) return false
  return boolMode.value === 'tf' ? form.value.configValue === 'true' : form.value.configValue === '1'
})`;

const styleAnchor = `<style scoped>`;

const styleBlock = `<style scoped>
/* 布尔参数开关容器 */
.bool-switch-box {
  display: flex;
  align-items: center;
  gap: 10px;
  width: 100%;
  padding: 8px 12px;
  border: 1px solid var(--ink-200, #e2e8f0);
  border-radius: 10px;
  background: var(--ink-50, #f8fafc);
}
.bool-switch :deep(.el-switch__core) {
  --el-switch-on-color: #10b981;
}
.bool-state {
  font-size: 13px;
  font-weight: 600;
  color: var(--ink-500, #64748b);
}
.bool-state.is-on {
  color: var(--green-700, #047857);
}
.bool-map {
  margin-left: auto;
  font-size: 12px;
  color: var(--ink-400, #94a3b8);
}`;

for (const repo of repos) {
  const f = path.join(repo, 'ruoyi-ui', 'src', 'views', 'system', 'config', 'index.vue');
  if (!fs.existsSync(f)) { console.log('SKIP (missing): ' + f); continue; }
  let content = fs.readFileSync(f, 'utf8');
  const nl = content.includes('\r\n') ? '\r\n' : '\n';
  const norm = s => (nl === '\n' ? s : s.replace(/\n/g, '\r\n'));

  const tasks = [
    ['keyItem', keyItemOld, keyItemNew],
    ['valueItem', valueItemOld, valueItemNew],
    ['alert', alertOld, alertNew],
    ['computed', computedAnchor, computedBlock],
    ['style', styleAnchor, styleBlock]
  ];
  let ok = true;
  const report = [];
  for (const [name, oldS, newS] of tasks) {
    if (content.includes(norm(newS))) { report.push(name + ':already'); continue; }
    if (!content.includes(norm(oldS))) { report.push(name + ':NOT_FOUND'); ok = false; continue; }
    content = content.replace(norm(oldS), norm(newS));
    report.push(name + ':ok');
  }
  if (ok) {
    fs.writeFileSync(f, content, 'utf8');
    console.log('PATCHED ' + repo + '  [' + report.join(', ') + ']');
  } else {
    console.log('FAILED ' + repo + '  [' + report.join(', ') + ']');
  }
}
