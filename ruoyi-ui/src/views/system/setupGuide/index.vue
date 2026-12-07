<template>
  <div class="app-container setup-guide-page">
    <div class="guide-card surface">
      <!-- ===== 页头横幅 ===== -->
      <div class="guide-hero" :class="'mode-' + mode">
        <div class="hero-deco"></div>
        <div class="hero-main">
          <div class="hero-icon">
            <svg width="30" height="30" viewBox="0 0 24 24" fill="none" stroke="currentColor"
              stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
              <path d="M12 2L2 7l10 5 10-5-10-5z" /><path d="M2 17l10 5 10-5" /><path d="M2 12l10 5 10-5" />
            </svg>
          </div>
          <div class="hero-text">
            <div class="hero-title">{{ mode === 'admin' ? '系统启用引导' : '平台使用引导' }}</div>
            <div class="hero-sub">{{ mode === 'admin' ? '首次启用配置向导 · 可随时跳过' : '快速上手平台 · 约 2 分钟' }}</div>
          </div>
          <el-tag class="hero-tag" effect="dark" :type="mode === 'admin' ? 'primary' : 'success'" size="small">{{ mode === 'admin' ? '管理员' : '使用引导' }}</el-tag>
        </div>
      </div>

      <!-- ===== 步骤条 ===== -->
      <div class="guide-steps-wrap">
        <el-steps v-if="mode === 'admin'" :active="step" align-center finish-status="success">
          <el-step title="欢迎" description="了解启用引导" />
          <el-step title="企业信息" description="确认企业名称" />
          <el-step title="组织架构" description="建立部门体系" />
          <el-step title="引导与安全" description="开关·账号安全" />
          <el-step title="模块启用" description="开启业务模块" />
        </el-steps>
        <el-steps v-else :active="step" align-center finish-status="success">
          <el-step title="欢迎" description="初次使用" />
          <el-step title="平台导览" description="认识主要功能" />
          <el-step title="账号安全" description="修改初始密码" />
          <el-step title="开始使用" description="完成引导" />
        </el-steps>
      </div>

      <div class="guide-body" v-loading="loading">
        <!-- ============ 通用步骤0：欢迎 ============ -->
        <div v-if="step === 0" class="welcome">
          <div class="welcome-icon">
            <svg width="60" height="60" viewBox="0 0 24 24" fill="none" stroke="currentColor"
              stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round">
              <path d="M12 2L2 7l10 5 10-5-10-5z" /><path d="M2 17l10 5 10-5" /><path d="M2 12l10 5 10-5" />
            </svg>
          </div>
          <h2 class="welcome-title">{{ mode === 'admin' ? '欢迎使用数字化运营平台' : '欢迎加入数字化运营平台' }}</h2>
          <p class="welcome-desc" v-if="mode === 'admin'">
            首次启用时，建议按步骤完成基础配置：确认企业信息、建立组织架构、检查账号安全、启用业务模块。<br />
            全程约 5 分钟，可随时跳过；「引导与安全」一步可设置普通用户登录时是否自动进入使用引导。
          </p>
          <p class="welcome-desc" v-else>
            您好{{ status.nickName ? '，' + status.nickName : '' }}！这里是平台使用引导，将带您快速认识主要功能与账号安全设置。<br />
            全程约 2 分钟，可随时跳过。
          </p>
          <el-button type="primary" size="large" round class="welcome-btn" @click="step = 1">
            开始使用
            <el-icon class="btn-arrow"><ArrowRight /></el-icon>
          </el-button>
          <div class="welcome-feats">
            <div class="feat" v-for="f in welcomeFeats" :key="f.t">
              <span class="feat-dot"></span>{{ f.t }}
            </div>
          </div>
        </div>

        <!-- ============ 管理员步骤1：企业信息 ============ -->
        <div v-else-if="step === 1 && mode === 'admin'">
          <div class="step-head">
            <div class="step-icon">
              <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
                <path d="M3 21h18M5 21V7l8-4v18M13 21V9l6 3v9" />
              </svg>
            </div>
            <div>
              <div class="step-title">企业信息</div>
              <div class="step-sub">企业名称用于工作台、单据打印与对外页面展示</div>
            </div>
          </div>
          <el-form label-width="100px" class="step-form" label-position="top">
            <el-form-item label="企业全称">
              <el-input v-model="companyName" maxlength="60" placeholder="请输入企业全称" size="large" clearable />
            </el-form-item>
            <el-form-item>
              <el-button type="primary" :loading="savingCompany" @click="saveCompany" round>保存企业名称</el-button>
            </el-form-item>
          </el-form>
        </div>

        <!-- ============ 管理员步骤2：组织架构 ============ -->
        <div v-else-if="step === 2 && mode === 'admin'">
          <div class="step-head">
            <div class="step-icon">
              <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
                <circle cx="12" cy="5" r="3" /><path d="M12 8v4M7 12h10M12 12v6M7 18a5 5 0 0 1 10 0" />
              </svg>
            </div>
            <div>
              <div class="step-title">组织架构</div>
              <div class="step-sub">部门体系是用户归属、数据权限与审批流的基础</div>
            </div>
            <el-button class="head-action" icon="Plus" @click="addRootDept" round>新增一级部门</el-button>
          </div>
          <div class="dept-summary">
            <span>当前已建 <b>{{ status.deptCount }}</b> 个部门</span>
            <span class="summary-hint">完整维护可稍后前往「系统管理 → 组织用户管理 → 部门管理」</span>
          </div>
          <el-table :data="deptTree" v-loading="deptLoading" row-key="deptId" default-expand-all border class="app-table dept-table" ref="tableRef" @header-dragend="onHeaderDragEnd">
            <el-table-column prop="deptName" label="部门名称" :min-width="colWidth('deptName', 220)" resizable />
            <el-table-column prop="orderNum" label="排序" :width="colWidth('orderNum', 80)" align="center" resizable />
            <el-table-column label="状态" :width="colWidth('状态', 100)" align="center" resizable>
              <template #default="scope">
                <el-tag :type="scope.row.status === '0' ? 'success' : 'info'" size="small" round>{{ scope.row.status === '0' ? '正常' : '停用' }}</el-tag>
              </template>
            </el-table-column>
            <el-table-column label="操作" width="180" align="center">
              <template #default="scope">
                <el-button link type="primary" icon="Plus" @click="handleAddDept(scope.row)" v-hasPermi="['system:dept:add']">新增</el-button>
                <el-button link type="primary" icon="Edit" @click="handleEditDept(scope.row)" v-hasPermi="['system:dept:edit']">修改</el-button>
              </template>
            </el-table-column>
          </el-table>
        </div>

        <!-- ============ 管理员步骤3：引导开关 + 管理员安全 ============ -->
        <div v-else-if="step === 3 && mode === 'admin'">
          <div class="step-head">
            <div class="step-icon">
              <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
                <path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z" />
              </svg>
            </div>
            <div>
              <div class="step-title">自动引导设置</div>
              <div class="step-sub">控制所有用户登录时是否自动进入对应引导</div>
            </div>
          </div>
          <div class="switch-card" :class="{ 'is-on': guideEnabled }">
            <div class="switch-label">
              <b>启用自动引导</b>
              <span>{{ guideEnabled ? '未完成引导的用户登录时将自动进入对应引导' : '已关闭：所有用户不再自动弹出，仍可从菜单手动进入' }}</span>
            </div>
            <el-switch v-model="guideEnabled" size="large" :disabled="savingSetting" @change="handleSwitchEnabled" />
          </div>
          <el-divider class="soft-divider" />
          <div class="step-head">
            <div class="step-icon warn">
              <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
                <rect x="3" y="11" width="18" height="11" rx="2" /><path d="M7 11V7a5 5 0 0 1 10 0v4" />
              </svg>
            </div>
            <div>
              <div class="step-title">管理员账号安全</div>
              <div class="step-sub">正式启用前请修改初始密码，避免默认密码运行生产环境</div>
            </div>
          </div>
          <el-form ref="pwdRef" :model="pwdForm" :rules="pwdRules" label-width="110px" label-position="top" class="step-form">
            <el-form-item label="原密码" prop="oldPassword">
              <el-input v-model="pwdForm.oldPassword" type="password" show-password placeholder="请输入当前密码" />
            </el-form-item>
            <el-row :gutter="14">
              <el-col :span="12">
                <el-form-item label="新密码" prop="newPassword">
                  <el-input v-model="pwdForm.newPassword" type="password" show-password placeholder="5-20 位，建议字母+数字" />
                </el-form-item>
              </el-col>
              <el-col :span="12">
                <el-form-item label="确认新密码" prop="confirmPassword">
                  <el-input v-model="pwdForm.confirmPassword" type="password" show-password placeholder="请再次输入新密码" />
                </el-form-item>
              </el-col>
            </el-row>
            <el-form-item>
              <el-button type="primary" :loading="savingPwd" @click="savePassword" round>修改密码</el-button>
            </el-form-item>
          </el-form>
        </div>

        <!-- ============ 管理员步骤4：模块启用 ============ -->
        <div v-else-if="step === 4 && mode === 'admin'">
          <div class="step-head">
            <div class="step-icon">
              <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
                <rect x="3" y="3" width="7" height="7" rx="1" /><rect x="14" y="3" width="7" height="7" rx="1" />
                <rect x="3" y="14" width="7" height="7" rx="1" /><rect x="14" y="14" width="7" height="7" rx="1" />
              </svg>
            </div>
            <div>
              <div class="step-title">模块启用</div>
              <div class="step-sub">切换会联动菜单、角色与定时任务，建议初次保持全部启用</div>
            </div>
          </div>
          <el-table :data="moduleList" v-loading="moduleLoading" border class="app-table module-table">
            <el-table-column prop="moduleName" label="模块名称" min-width="160" />
            <el-table-column prop="moduleKey" label="模块标识" min-width="140" />
            <el-table-column label="状态" width="110" align="center">
              <template #default="scope">
                <el-switch
                  v-model="scope.row.status"
                  active-value="0"
                  inactive-value="1"
                  :disabled="scope.row.isCore === '1'"
                  @change="handleModuleChange(scope.row)"
                />
              </template>
            </el-table-column>
            <el-table-column label="说明" min-width="200">
              <template #default="scope">
                <span v-if="scope.row.isCore === '1'" class="core-tip">核心基础模块，不可关闭</span>
                <span v-else class="normal-tip">切换后立即生效，相关菜单与角色同步联动</span>
              </template>
            </el-table-column>
          </el-table>
        </div>

        <!-- ============ 普通用户步骤1：平台导览 ============ -->
        <div v-else-if="step === 1 && mode === 'user'">
          <div class="step-head">
            <div class="step-icon">
              <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
                <circle cx="12" cy="12" r="10" /><path d="M2 12h20M12 2a15.3 15.3 0 0 1 4 10 15.3 15.3 0 0 1-4 10 15.3 15.3 0 0 1-4-10 15.3 15.3 0 0 1 4-10z" />
              </svg>
            </div>
            <div>
              <div class="step-title">平台导览</div>
              <div class="step-sub">您的角色：{{ roleNames }}，左侧菜单展示的功能即您有权使用的功能</div>
            </div>
          </div>
          <div class="nav-cards">
            <div class="nav-card" v-for="card in userNavCards" :key="card.title" :style="{ '--nc': card.color }">
              <div class="nav-card-icon">{{ card.icon }}</div>
              <div class="nav-card-title">{{ card.title }}</div>
              <div class="nav-card-desc">{{ card.desc }}</div>
            </div>
          </div>
          <div class="tip-bar">
            <el-icon><InfoFilled /></el-icon>
            工作台「常用功能」会按使用频率自动沉淀常用入口；顶部搜索框可向 AI 助手提问。
          </div>
        </div>

        <!-- ============ 普通用户步骤2：账号安全 ============ -->
        <div v-else-if="step === 2 && mode === 'user'">
          <div class="step-head">
            <div class="step-icon warn">
              <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
                <rect x="3" y="11" width="18" height="11" rx="2" /><path d="M7 11V7a5 5 0 0 1 10 0v4" />
              </svg>
            </div>
            <div>
              <div class="step-title">账号安全</div>
              <div class="step-sub">首次登录建议修改初始密码，修改后请牢记</div>
            </div>
          </div>
          <el-form ref="pwdRef" :model="pwdForm" :rules="pwdRules" label-width="110px" label-position="top" class="step-form">
            <el-form-item label="原密码" prop="oldPassword">
              <el-input v-model="pwdForm.oldPassword" type="password" show-password placeholder="请输入当前密码" />
            </el-form-item>
            <el-row :gutter="14">
              <el-col :span="12">
                <el-form-item label="新密码" prop="newPassword">
                  <el-input v-model="pwdForm.newPassword" type="password" show-password placeholder="5-20 位，建议字母+数字" />
                </el-form-item>
              </el-col>
              <el-col :span="12">
                <el-form-item label="确认新密码" prop="confirmPassword">
                  <el-input v-model="pwdForm.confirmPassword" type="password" show-password placeholder="请再次输入新密码" />
                </el-form-item>
              </el-col>
            </el-row>
            <el-form-item>
              <el-button type="primary" :loading="savingPwd" @click="savePassword" round>修改密码</el-button>
            </el-form-item>
          </el-form>
        </div>

        <!-- ============ 完成页（两种模式共用，文案区分） ============ -->
        <div v-else-if="isLastStep" class="welcome">
          <div class="welcome-icon done">
            <svg width="60" height="60" viewBox="0 0 24 24" fill="none" stroke="currentColor"
              stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round">
              <path d="M22 11.08V12a10 10 0 1 1-5.93-9.14" /><polyline points="22 4 12 14.01 9 11.01" />
            </svg>
          </div>
          <h2 class="welcome-title">全部完成</h2>
          <p class="welcome-desc" v-if="mode === 'admin'">
            系统已完成基础启用检查。您可随时在「系统管理」调整组织架构、用户权限与模块开关。<br />
            引导开关与重置入口在向导「引导与安全」一步。
          </p>
          <p class="welcome-desc" v-else>
            引导完成，开始您的使用之旅。左侧菜单与工作台「常用功能」是您的主要入口。
          </p>
          <el-button type="primary" size="large" round :loading="completing" @click="handleComplete">进入工作台</el-button>
        </div>
      </div>

      <!-- ===== 底部导航 ===== -->
      <div class="guide-footer" v-if="step > 0 && !isLastStep">
        <el-button v-if="step > 1" round @click="step--">上一步</el-button>
        <div class="footer-dots">
          <span v-for="i in lastStep" :key="i" class="dot" :class="{ active: i <= step, current: i === step + 1 }"></span>
        </div>
        <el-button type="primary" round @click="step++">
          下一步
          <el-icon class="btn-arrow"><ArrowRight /></el-icon>
        </el-button>
        <el-button text type="info" :loading="completing" @click="skipGuide">跳过引导</el-button>
      </div>
      <div class="guide-footer" v-else-if="isLastStep">
        <el-button round @click="step--">上一步</el-button>
      </div>
    </div>
  </div>
</template>

<script setup name="SetupGuide">
import { ArrowRight, InfoFilled } from '@element-plus/icons-vue'
import { getSetupGuideStatus, completeSetupGuide, getGuideSetting, saveGuideSetting } from "@/api/system/setupGuide"
import { listDept, getDept, addDept, updateDept } from "@/api/system/dept"
import { updateUserPwd } from "@/api/system/user"
import { listModule, changeModuleStatus } from "@/api/system/module"
import { useColumnResize } from '@/composables/useColumnResize'
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('system_setupGuide_index')


const { proxy } = getCurrentInstance()
const router = useRouter()

const loading = ref(true)
const step = ref(0)
const status = ref({})
const completing = ref(false)

// 模式：admin=系统启用引导 / user=平台使用引导
const mode = ref("user")

// 引导开关（管理员）
const guideEnabled = ref(true)
const savingSetting = ref(false)

// 企业信息
const companyName = ref("")
const savingCompany = ref(false)

// 组织架构
const deptTree = ref([])
const deptLoading = ref(false)

// 密码（两种模式共用）
const pwdRef = ref(null)
const savingPwd = ref(false)
const pwdForm = ref({ oldPassword: "", newPassword: "", confirmPassword: "" })
const equalToOld = (rule, value, callback) => {
  if (value === pwdForm.value.oldPassword) {
    callback(new Error("新密码不能与原密码相同"))
  } else {
    callback()
  }
}
const pwdRules = {
  oldPassword: [{ required: true, message: "请输入原密码", trigger: "blur" }],
  newPassword: [
    { required: true, message: "请输入新密码", trigger: "blur" },
    { min: 5, max: 20, message: "长度 5 到 20 个字符", trigger: "blur" },
    { validator: equalToOld, trigger: "blur" }
  ],
  confirmPassword: [
    { required: true, message: "请再次输入新密码", trigger: "blur" },
    { validator: (rule, value, callback) => value !== pwdForm.value.newPassword ? callback(new Error("两次输入的密码不一致")) : callback(), trigger: "blur" }
  ]
}

// 模块启用（管理员）
const moduleList = ref([])
const moduleLoading = ref(false)

// 欢迎页特性点（按模式）
const welcomeFeats = computed(() => mode.value === 'admin'
  ? [{ t: '企业信息确认' }, { t: '组织架构搭建' }, { t: '账号安全加固' }, { t: '业务模块启停' }]
  : [{ t: '功能导览' }, { t: '账号安全' }, { t: '常见入口' }, { t: 'AI 助手' }])

// 普通用户导览卡片
const userNavCards = ref([
  { title: '工作台', icon: '🏠', color: '#4f46e5', desc: '待办事项、常用功能、最近动态一站直达' },
  { title: '流程中心', icon: '📝', color: '#0ea5e9', desc: '发起审批、处理待办、跟踪我的请求' },
  { title: '消息中心', icon: '🔔', color: '#f59e0b', desc: '接收待办提醒、预警通知与公告消息' },
  { title: '个人中心', icon: '👤', color: '#10b981', desc: '维护个人资料、修改密码与查看角色权限' }
])

const roleNames = computed(() => {
  const names = status.value.roleNames || []
  return names.length ? names.join("、") : "—"
})

// 各模式最后一步索引
const lastStep = computed(() => mode.value === 'admin' ? 4 : 3)
const isLastStep = computed(() => step.value === lastStep.value)

/** 查询引导状态，确定模式与完成情况 */
function getStatus() {
  loading.value = true
  getSetupGuideStatus().then(res => {
    status.value = res.data || {}
    mode.value = status.value.mode || (status.value.isAdmin ? 'admin' : 'user')
    companyName.value = status.value.companyName || ""
    if (status.value.isAdmin) {
      getGuideSetting().then(r2 => {
        guideEnabled.value = (r2.data && r2.data.guideEnabled) !== false
      }).catch(() => {})
    }
  }).finally(() => {
    loading.value = false
    applySavedWidths()
  })
}

/** 开关自动引导 */
function handleSwitchEnabled(val) {
  savingSetting.value = true
  saveGuideSetting(val ? "true" : "false").then(() => {
    proxy.$modal.msgSuccess(val ? "自动引导已开启" : "自动引导已关闭，用户仍可从菜单手动进入")
  }).catch(() => {
    guideEnabled.value = !val
  }).finally(() => {
    savingSetting.value = false
  })
}

/** 保存企业名称（更新根部门名称，先查后改避免全量更新清空其他字段） */
function saveCompany() {
  if (!companyName.value || !companyName.value.trim()) {
    proxy.$modal.msgError("企业名称不能为空")
    return
  }
  proxy.$modal.confirm(`确认将企业名称设置为「${companyName.value.trim()}」？该名称将用于工作台与单据展示。`).then(() => {
    savingCompany.value = true
    return getDept(100).then(res => {
      const dept = res.data || {}
      dept.deptName = companyName.value.trim()
      return updateDept(dept)
    }).then(() => {
      proxy.$modal.msgSuccess("企业名称已保存")
      status.value.companyConfigured = true
    }).finally(() => {
      savingCompany.value = false
    })
  }).catch(() => {})
}

/** 加载部门树 */
function getDepts() {
  deptLoading.value = true
  listDept().then(res => {
    deptTree.value = proxy.handleTree(res.data, "deptId")
  }).finally(() => {
    deptLoading.value = false
  })
}

/** 新增一级部门 */
function addRootDept() {
  handleAddDept({ deptId: 100, deptName: companyName.value || "总公司" })
}

/** 新增子部门 */
function handleAddDept(row) {
  proxy.$prompt("请输入部门名称", "新增部门", {
    inputPattern: /^.{1,30}$/,
    inputErrorMessage: "部门名称不能为空且不超过 30 字"
  }).then(({ value }) => {
    return addDept({ parentId: row.deptId, deptName: value.trim(), orderNum: 1 })
  }).then(() => {
    proxy.$modal.msgSuccess("新增成功")
    getDepts()
    getStatus()
  }).catch(() => {})
}

/** 修改部门名称 */
function handleEditDept(row) {
  proxy.$prompt("请输入新的部门名称", "修改部门", {
    inputValue: row.deptName,
    inputPattern: /^.{1,30}$/,
    inputErrorMessage: "部门名称不能为空且不超过 30 字"
  }).then(({ value }) => {
    return getDept(row.deptId).then(res => {
      const dept = res.data || {}
      dept.deptName = value.trim()
      return updateDept(dept)
    })
  }).then(() => {
    proxy.$modal.msgSuccess("修改成功")
    getDepts()
  }).catch(() => {})
}

/** 修改密码 */
function savePassword() {
  pwdRef.value.validate(valid => {
    if (!valid) return
    savingPwd.value = true
    updateUserPwd(pwdForm.value.oldPassword, pwdForm.value.newPassword).then(() => {
      proxy.$modal.msgSuccess("密码修改成功，请牢记新密码")
      pwdForm.value = { oldPassword: "", newPassword: "", confirmPassword: "" }
    }).finally(() => {
      savingPwd.value = false
    })
  })
}

/** 加载模块列表（管理员） */
function getModules() {
  moduleLoading.value = true
  listModule({ pageNum: 1, pageSize: 50 }).then(res => {
    moduleList.value = res.rows || []
  }).finally(() => {
    moduleLoading.value = false
  })
}

/** 切换模块状态（管理员） */
function handleModuleChange(row) {
  const next = row.status
  proxy.$modal.confirm(`确认${next === '0' ? '启用' : '停用'}「${row.moduleName}」模块？切换会联动菜单、角色与定时任务，已登录用户需重新登录。`).then(() => {
    return changeModuleStatus({ moduleId: row.moduleId, status: next })
  }).then(() => {
    proxy.$modal.msgSuccess("操作成功")
  }).catch(() => {
    row.status = next === '0' ? '1' : '0'
  })
}

/** 进入工作台（标记完成） */
function handleComplete() {
  completing.value = true
  completeSetupGuide().then(() => {
    proxy.$modal.msgSuccess("引导已完成")
    router.replace({ path: "/" })
  }).finally(() => {
    completing.value = false
  })
}

/** 跳过引导 */
function skipGuide() {
  proxy.$modal.confirm("确认跳过引导？").then(() => {
    completing.value = true
    completeSetupGuide().finally(() => {
      completing.value = false
      router.replace({ path: "/" })
    })
  }).catch(() => {})
}

watch(step, (val) => {
  if (mode.value === 'admin') {
    if (val === 2 && deptTree.value.length === 0) getDepts()
    if (val === 4 && moduleList.value.length === 0) getModules()
  }
})

getStatus()
</script>

<style scoped>
.setup-guide-page {
  --sg-brand: #4f46e5;
  --sg-brand-light: #eef2ff;
  --sg-ink-900: #0f172a;
  --sg-ink-600: #475569;
  --sg-ink-400: #94a3b8;
  --sg-line: #e2e8f0;
  padding: 20px 0 28px;
}

.setup-guide-page .guide-card {
  max-width: 880px;
  margin: 0 auto;
  border-radius: 16px;
  overflow: hidden;
  box-shadow: 0 1px 2px rgba(15, 23, 42, .05), 0 8px 24px -12px rgba(79, 70, 229, .18);
  border: 1px solid var(--sg-line);
}

/* ===== 页头横幅 ===== */
.guide-hero {
  position: relative;
  padding: 26px 36px;
  background: linear-gradient(120deg, #312e81 0%, #4f46e5 55%, #6366f1 100%);
  color: #fff;
  overflow: hidden;
}
.guide-hero.mode-user {
  background: linear-gradient(120deg, #065f46 0%, #10b981 55%, #34d399 100%);
}
.hero-deco {
  position: absolute;
  right: -50px;
  top: -60px;
  width: 220px;
  height: 220px;
  border-radius: 50%;
  background: radial-gradient(circle, rgba(255, 255, 255, .16) 0%, transparent 70%);
}
.hero-deco::after {
  content: '';
  position: absolute;
  right: -30px;
  bottom: -110px;
  width: 160px;
  height: 160px;
  border-radius: 50%;
  background: radial-gradient(circle, rgba(255, 255, 255, .1) 0%, transparent 70%);
}
.hero-main {
  position: relative;
  display: flex;
  align-items: center;
  gap: 14px;
}
.hero-icon {
  width: 52px;
  height: 52px;
  border-radius: 14px;
  background: rgba(255, 255, 255, .18);
  backdrop-filter: blur(4px);
  display: flex;
  align-items: center;
  justify-content: center;
  flex-shrink: 0;
}
.hero-title {
  font-size: 20px;
  font-weight: 700;
  letter-spacing: .5px;
}
.hero-sub {
  margin-top: 4px;
  font-size: 13px;
  opacity: .85;
}
.hero-tag {
  margin-left: auto;
  border: none;
  background: rgba(255, 255, 255, .22);
  color: #fff;
}

/* ===== 步骤条 ===== */
.guide-steps-wrap {
  padding: 24px 36px 8px;
  border-bottom: 1px dashed var(--sg-line);
}
.guide-steps-wrap :deep(.el-step__title.is-process) {
  color: var(--sg-brand);
  font-weight: 600;
}
.guide-steps-wrap :deep(.el-step__description) {
  font-size: 12px;
}

/* ===== 内容区 ===== */
.guide-body {
  min-height: 340px;
  padding: 26px 36px;
}

/* 步骤标题区 */
.step-head {
  display: flex;
  align-items: center;
  gap: 12px;
  margin-bottom: 20px;
}
.step-icon {
  width: 40px;
  height: 40px;
  border-radius: 10px;
  background: var(--sg-brand-light);
  color: var(--sg-brand);
  display: flex;
  align-items: center;
  justify-content: center;
  flex-shrink: 0;
}
.step-icon.warn {
  background: #fff7ed;
  color: #ea580c;
}
.step-title {
  font-size: 17px;
  font-weight: 700;
  color: var(--sg-ink-900);
}
.step-sub {
  margin-top: 2px;
  font-size: 13px;
  color: var(--sg-ink-400);
}
.head-action {
  margin-left: auto;
}

/* 欢迎页 */
.welcome {
  text-align: center;
  padding: 26px 0 18px;
}
.welcome-icon {
  color: var(--sg-brand);
  margin-bottom: 18px;
  animation: float 3.2s ease-in-out infinite;
}
.welcome-icon.done {
  color: #10b981;
  animation: none;
}
@keyframes float {
  0%, 100% { transform: translateY(0); }
  50% { transform: translateY(-8px); }
}
.welcome-title {
  margin: 0 0 14px;
  font-size: 24px;
  color: var(--sg-ink-900);
  letter-spacing: .5px;
}
.welcome-desc {
  color: var(--sg-ink-600);
  line-height: 2;
  margin-bottom: 28px;
  font-size: 14px;
}
.welcome-btn {
  padding: 12px 36px;
  font-size: 15px;
}
.btn-arrow {
  margin-left: 4px;
}
.welcome-feats {
  display: flex;
  justify-content: center;
  gap: 26px;
  margin-top: 30px;
  flex-wrap: wrap;
}
.feat {
  display: flex;
  align-items: center;
  gap: 7px;
  font-size: 13px;
  color: var(--sg-ink-600);
}
.feat-dot {
  width: 7px;
  height: 7px;
  border-radius: 50%;
  background: var(--sg-brand);
  opacity: .7;
}

/* 表单 */
.step-form {
  max-width: 560px;
}
.step-form :deep(.el-form-item__label) {
  font-weight: 600;
  color: var(--sg-ink-600);
  padding-bottom: 4px;
}

/* 组织架构 */
.dept-summary {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-bottom: 12px;
  font-size: 13px;
  color: var(--sg-ink-600);
}
.dept-summary b {
  color: var(--sg-brand);
  font-size: 16px;
}
.summary-hint {
  color: var(--sg-ink-400);
  font-size: 12px;
}
.dept-table,
.module-table {
  max-height: 340px;
  overflow-y: auto;
  border-radius: 10px;
}
.core-tip {
  color: var(--sg-ink-400);
  font-size: 12px;
}
.normal-tip {
  color: var(--sg-ink-600);
  font-size: 12px;
}

/* 开关卡片 */
.switch-card {
  display: flex;
  align-items: center;
  justify-content: space-between;
  max-width: 560px;
  padding: 16px 20px;
  border: 1px solid var(--sg-line);
  border-radius: 12px;
  background: #f8fafc;
  transition: all .25s ease;
}
.switch-card.is-on {
  border-color: #c7d2fe;
  background: var(--sg-brand-light);
}
.switch-label b {
  display: block;
  font-size: 14px;
  color: var(--sg-ink-900);
}
.switch-label span {
  color: var(--sg-ink-400);
  font-size: 12px;
  margin-top: 3px;
  display: block;
}
.soft-divider {
  margin: 22px 0;
}

/* 用户导览卡片 */
.nav-cards {
  display: grid;
  grid-template-columns: repeat(2, 1fr);
  gap: 14px;
  margin-bottom: 16px;
}
.nav-card {
  padding: 18px;
  border: 1px solid var(--sg-line);
  border-radius: 12px;
  background: #fff;
  transition: transform .2s ease, box-shadow .2s ease, border-color .2s ease;
}
.nav-card:hover {
  transform: translateY(-2px);
  border-color: var(--nc);
  box-shadow: 0 6px 16px -8px color-mix(in srgb, var(--nc) 45%, transparent);
}
.nav-card-icon {
  width: 38px;
  height: 38px;
  border-radius: 10px;
  background: color-mix(in srgb, var(--nc) 12%, #fff);
  display: flex;
  align-items: center;
  justify-content: center;
  font-size: 19px;
  margin-bottom: 10px;
}
.nav-card-title {
  font-weight: 700;
  font-size: 15px;
  color: var(--sg-ink-900);
  margin-bottom: 5px;
}
.nav-card-desc {
  color: var(--sg-ink-600);
  font-size: 13px;
  line-height: 1.6;
}
.tip-bar {
  display: flex;
  align-items: center;
  gap: 8px;
  padding: 11px 14px;
  border-radius: 10px;
  background: var(--sg-brand-light);
  color: var(--sg-ink-600);
  font-size: 13px;
}
.tip-bar .el-icon {
  color: var(--sg-brand);
}

/* ===== 底部导航 ===== */
.guide-footer {
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 14px;
  margin-top: 4px;
  padding: 16px 36px 22px;
  border-top: 1px dashed var(--sg-line);
}
.footer-dots {
  display: flex;
  gap: 7px;
  margin: 0 8px;
}
.dot {
  width: 8px;
  height: 8px;
  border-radius: 50%;
  background: var(--sg-line);
  transition: all .25s ease;
}
.dot.active {
  background: var(--sg-brand);
}
.dot.current {
  box-shadow: 0 0 0 3px var(--sg-brand-light);
}

/* ===== 窄屏适配 ===== */
@media (max-width: 768px) {
  .setup-guide-page .guide-card {
    border-radius: 12px;
  }
  .guide-hero {
    padding: 20px 20px;
  }
  .guide-steps-wrap {
    padding: 18px 12px 6px;
  }
  .guide-steps-wrap :deep(.el-step__description) {
    display: none;
  }
  .guide-body {
    padding: 20px 16px;
  }
  .nav-cards {
    grid-template-columns: 1fr;
  }
  .guide-footer {
    flex-wrap: wrap;
    padding: 14px 16px 18px;
  }
  .hero-tag {
    display: none;
  }
}
</style>
