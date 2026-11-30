<template>
  <div class="app-container approval-switch-page">
    <!-- ===== 统计概览 ===== -->
    <div class="surface stat-card">
      <div class="stat-row">
        <div class="stat-item">
          <div class="stat-icon is-green"><el-icon><CircleCheck /></el-icon></div>
          <div class="stat-meta"><div class="stat-value">{{ enabledCount }}</div><div class="stat-label">需人工审批</div></div>
        </div>
        <div class="stat-item">
          <div class="stat-icon is-brand"><el-icon><MagicStick /></el-icon></div>
          <div class="stat-meta"><div class="stat-value">{{ autoCount }}</div><div class="stat-label">提交自动通过</div></div>
        </div>
        <div class="stat-item">
          <div class="stat-icon is-gray"><el-icon><List /></el-icon></div>
          <div class="stat-meta"><div class="stat-value">{{ switchList.length }}</div><div class="stat-label">覆盖审批流</div></div>
        </div>
        <div class="stat-item">
          <div class="stat-icon is-amber"><el-icon><User /></el-icon></div>
          <div class="stat-meta"><div class="stat-value">{{ groupCount }}</div><div class="stat-label">业务分组</div></div>
        </div>
      </div>
      <el-alert type="warning" :closable="false" show-icon class="switch-alert">
        <template #title>
          关闭审批后，该业务新提交的单据将由系统自动审批通过（审批日志仍记录"系统自动审批"，可追溯）；切换只影响新提交的单据，已在"待审批"状态的单据仍需人工审批。
        </template>
      </el-alert>
    </div>

    <!-- ===== 开关卡片列表 ===== -->
    <div class="surface">
      <div class="toolbar">
        <div class="left">
          <span class="toolbar-title"><el-icon><Switch /></el-icon> 采购业务审批开关管理</span>
        </div>
        <div class="right">
          <el-input v-model="queryParams.switchName" placeholder="搜索业务名称" clearable style="width: 200px" @keyup.enter="getList" @clear="getList">
            <template #prefix><el-icon><Search /></el-icon></template>
          </el-input>
          <el-select v-model="queryParams.auditEnabled" placeholder="全部状态" clearable style="width: 140px" @change="getList">
            <el-option label="需人工审批" value="1" />
            <el-option label="提交自动通过" value="0" />
          </el-select>
          <el-button icon="Refresh" circle @click="getList" />
        </div>
      </div>

      <div class="module-grid" v-loading="loading">
        <div v-for="item in switchList" :key="item.switchId" class="module-card" :class="item.auditEnabled === '1' ? 'is-enabled' : 'is-disabled'">
          <div class="module-card-head">
            <div class="module-name">
              <span class="module-dot" :class="item.auditEnabled === '1' ? 'dot-on' : 'dot-off'"></span>
              {{ item.switchName }}
              <el-tag type="info" effect="plain" size="small">{{ item.switchGroup }}</el-tag>
            </div>
            <el-switch
              v-model="item.auditEnabled"
              active-value="1"
              inactive-value="0"
              active-text="审批"
              @change="handleStatusChange(item)"
              v-hasPermi="['pms:switch:edit']"
            />
          </div>
          <div class="module-card-body">
            <div class="module-key-row">
              <span class="module-key">{{ item.switchKey }}</span>
              <span class="module-status" :class="item.auditEnabled === '1' ? 'st-on' : 'st-auto'">{{ item.auditEnabled === '1' ? '需人工审批' : '系统自动审批' }}</span>
            </div>
            <div class="module-remark" :title="item.effectDesc">{{ item.effectDesc }}</div>
            <div class="module-update" v-if="item.updateTime">
              <span class="m-stat"><el-icon><Timer /></el-icon> {{ parseTime(item.updateTime) }} {{ item.updateBy ? '· ' + item.updateBy : '' }} 修改</span>
            </div>
          </div>
        </div>
        <div v-if="!loading && switchList.length === 0" class="empty-tip">
          <el-empty description="暂无审批开关数据，请先执行 sql/pms_approval_switch_20261129.sql" />
        </div>
      </div>
    </div>
  </div>
</template>

<script setup name="PmsApprovalSwitch">
import { listApprovalSwitch, changeApprovalSwitch } from "@/api/pms/approvalSwitch"
import { CircleCheck, MagicStick, List, User, Timer, Search, Switch } from "@element-plus/icons-vue"

const { proxy } = getCurrentInstance()

const loading = ref(true)
const switchList = ref([])

const data = reactive({
  queryParams: {
    switchName: undefined,
    auditEnabled: undefined
  }
})
const { queryParams } = toRefs(data)

const enabledCount = computed(() => switchList.value.filter(s => s.auditEnabled === '1').length)
const autoCount = computed(() => switchList.value.filter(s => s.auditEnabled === '0').length)
const groupCount = computed(() => new Set(switchList.value.map(s => s.switchGroup)).size)

/** 查询开关列表 */
function getList() {
  loading.value = true
  listApprovalSwitch(queryParams.value).then(response => {
    switchList.value = response.rows || []
    loading.value = false
  }).catch(() => {
    loading.value = false
  })
}

/** 切换审批开关 */
function handleStatusChange(item) {
  const enabling = item.auditEnabled === '1'
  const tip = enabling
    ? `确认要开启【${item.switchName}】吗？开启后该业务新提交的单据需人工审批。`
    : `确认要关闭【${item.switchName}】吗？关闭后该业务新提交的单据将由系统自动审批通过（不再推送待办给审批人，审批日志仍记录"系统自动审批"）。已在"待审批"状态的单据仍需人工审批。`
  proxy.$modal.confirm(tip).then(() => {
    return changeApprovalSwitch({ switchId: item.switchId, auditEnabled: item.auditEnabled })
  }).then(() => {
    proxy.$modal.msgSuccess(enabling ? '已开启审批' : '已关闭审批（新单据自动通过）')
    getList()
  }).catch(() => {
    item.auditEnabled = item.auditEnabled === '1' ? '0' : '1'
  })
}

onMounted(() => {
  getList()
})
</script>

<style scoped>
/* ===== Design Tokens（对齐模块开关页面规范） ===== */
.approval-switch-page {
  padding-top: 10px;
  --brand-50:#eef2ff; --brand-100:#e0e7ff; --brand-200:#c7d2fe; --brand-500:#6366f1; --brand-600:#4f46e5; --brand-700:#4338ca;
  --ink-900:#0f172a; --ink-700:#334155; --ink-500:#64748b; --ink-400:#94a3b8; --ink-300:#cbd5e1; --ink-200:#e2e8f0; --ink-100:#f1f5f9; --ink-50:#f8fafc;
  --amber-50:#fffbeb; --amber-500:#f59e0b; --amber-700:#b45309;
  --green-50:#ecfdf5; --green-500:#10b981; --green-700:#047857;
  --red-50:#fef2f2; --red-500:#ef4444; --red-700:#b91c1c;
  --r-sm:6px; --r-md:10px; --r-lg:14px;
  --shadow-card:0 1px 0 rgba(15,23,42,.04), 0 1px 2px rgba(15,23,42,.04);
  --ease-out:cubic-bezier(.16,.84,.44,1);
  font-feature-settings:"tnum" 1;
  color: var(--ink-900);
}

/* ===== Surface ===== */
.approval-switch-page .surface { background:#fff; border:1px solid var(--ink-200); border-radius:var(--r-lg); box-shadow:var(--shadow-card); overflow:hidden; margin-bottom:8px; }

/* ===== 统计概览 ===== */
.approval-switch-page .stat-card { padding:16px 20px; }
.approval-switch-page .stat-row { display:grid; grid-template-columns:repeat(4, minmax(0,1fr)); gap:12px; }
.approval-switch-page .stat-item { display:flex; align-items:center; gap:12px; padding:12px 14px; background:var(--ink-50); border:1px solid var(--ink-200); border-radius:var(--r-md); }
.approval-switch-page .stat-icon { display:flex; align-items:center; justify-content:center; width:40px; height:40px; border-radius:10px; font-size:20px; }
.approval-switch-page .stat-icon.is-green { background:var(--green-50); color:var(--green-500); }
.approval-switch-page .stat-icon.is-gray { background:var(--ink-100); color:var(--ink-500); }
.approval-switch-page .stat-icon.is-brand { background:var(--brand-50); color:var(--brand-600); }
.approval-switch-page .stat-icon.is-amber { background:var(--amber-50); color:var(--amber-500); }
.approval-switch-page .stat-value { font-size:22px; font-weight:700; line-height:1.1; color:var(--ink-900); }
.approval-switch-page .stat-label { font-size:13px; color:var(--ink-500); margin-top:2px; }
.approval-switch-page .switch-alert { margin-top:14px; --el-alert-bg-color:var(--amber-50); }

/* ===== Toolbar ===== */
.approval-switch-page .toolbar { display:flex; align-items:center; justify-content:space-between; padding:12px 20px; border-bottom:1px solid var(--ink-200); background:var(--ink-50); }
.approval-switch-page .toolbar .left { display:flex; gap:8px; align-items:center; }
.approval-switch-page .toolbar .right { display:flex; gap:8px; align-items:center; }
.approval-switch-page .toolbar-title { display:flex; align-items:center; gap:6px; font-size:14px; font-weight:600; color:var(--ink-700); }

/* ===== 开关卡片栅格 ===== */
.approval-switch-page .module-grid { display:grid; grid-template-columns:repeat(auto-fill, minmax(300px, 1fr)); gap:14px; padding:16px 20px; background:var(--ink-50); }
.approval-switch-page .module-card { background:#fff; border:1px solid var(--ink-200); border-radius:var(--r-md); padding:14px 16px; transition:all .2s var(--ease-out); }
.approval-switch-page .module-card:hover { box-shadow:0 6px 16px -6px rgba(15,23,42,.12); transform:translateY(-2px); }
.approval-switch-page .module-card.is-enabled { border-color:#a7f3d0; }
.approval-switch-page .module-card.is-disabled { opacity:.88; background:var(--ink-50); }
.approval-switch-page .module-card-head { display:flex; align-items:center; justify-content:space-between; gap:8px; }
.approval-switch-page .module-name { display:flex; align-items:center; gap:8px; font-size:15px; font-weight:600; color:var(--ink-900); }
.approval-switch-page .module-dot { width:8px; height:8px; border-radius:50%; flex-shrink:0; }
.approval-switch-page .dot-on { background:var(--green-500); box-shadow:0 0 0 3px var(--green-50); }
.approval-switch-page .dot-off { background:var(--brand-500); box-shadow:0 0 0 3px var(--brand-50); }
.approval-switch-page .module-card-body { margin-top:10px; display:flex; flex-direction:column; gap:8px; }
.approval-switch-page .module-key-row { display:flex; align-items:center; justify-content:space-between; gap:8px; }
.approval-switch-page .module-key { font-family:ui-monospace, monospace; font-size:12px; color:var(--brand-700); background:var(--brand-50); border:1px solid var(--brand-200); border-radius:4px; padding:1px 8px; }
.approval-switch-page .module-status { font-size:12px; font-weight:600; white-space:nowrap; }
.approval-switch-page .st-on { color:var(--green-700); }
.approval-switch-page .st-auto { color:var(--brand-700); }
.approval-switch-page .module-remark { font-size:12px; color:var(--ink-500); line-height:1.6; display:-webkit-box; -webkit-line-clamp:2; -webkit-box-orient:vertical; overflow:hidden; }
.approval-switch-page .module-update { display:flex; }
.approval-switch-page .m-stat { display:inline-flex; align-items:center; gap:4px; font-size:12px; color:var(--ink-400); }
.approval-switch-page .m-stat .el-icon { font-size:13px; color:var(--ink-400); }
.approval-switch-page .empty-tip { grid-column:1 / -1; }

/* ===== Responsive ===== */
@media (max-width:900px) { .approval-switch-page .stat-row { grid-template-columns:repeat(2,1fr); } }
@media (max-width:560px) { .approval-switch-page .stat-row { grid-template-columns:1fr; } }
</style>
