<template>
  <div class="app-container mk-list-page">
    <!-- ===== Filter Card ===== -->
    <div class="surface filter-card" v-show="showSearch">
      <div class="filter-head">
        <div class="filter-title"><span class="glyph"></span> 筛选条件</div>
        <a class="adv-link" :class="{ 'is-open': showAdvanced }" @click.prevent="showAdvanced = !showAdvanced">
          <span>{{ showAdvanced ? '收起' : '高级筛选' }}</span>
          <el-icon class="chev"><ArrowDown /></el-icon>
        </a>
      </div>
      <div class="filter-bar">
        <div class="field">
          <label>团队编号</label>
          <div class="control">
            <el-input v-model="queryParams.teamNo" placeholder="请输入" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <label>团队名称</label>
          <div class="control">
            <el-input v-model="queryParams.teamName" placeholder="请输入" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <label>团队类型</label>
          <div class="control is-select">
            <el-select v-model="queryParams.teamType" placeholder="全部" clearable @change="handleQuery">
              <template #prefix><el-icon><Filter /></el-icon></template>
              <el-option v-for="d in marketing_team_type" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field">
          <label>团队状态</label>
          <div class="control is-select">
            <el-select v-model="queryParams.teamStatus" placeholder="全部" clearable @change="handleQuery">
              <template #prefix><el-icon><Filter /></el-icon></template>
              <el-option label="启用" value="0" /><el-option label="停用" value="1" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>负责人</label>
          <div class="control">
            <UserPicker v-model="queryParams.leaderId" :multiple="false" placeholder="请选择负责人" @change="handleQuery" />
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>所属部门</label>
          <div class="control">
            <DeptPicker v-model="queryParams.deptId" :multiple="false" placeholder="请选择部门" />
          </div>
        </div>
      </div>
      <div class="filter-actions">
        <div class="filter-info"><el-icon><Filter /></el-icon> 已选 {{ activeFilterCount }} 个条件，支持回车快速搜索</div>
        <div class="filter-buttons">
          <el-button icon="RefreshLeft" @click="resetQuery">重置</el-button>
          <el-button type="primary" icon="Search" @click="handleQuery">搜索</el-button>
        </div>
      </div>
    </div>

    <!-- ===== Table Section ===== -->
    <div class="surface list-surface">
      <div class="toolbar">
        <div class="left">
          <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['marketing:team:add']">新增</el-button>
          <el-button type="danger" plain icon="Delete" :disabled="multiple" @click="handleDelete" v-hasPermi="['marketing:team:remove']">删除</el-button>
          <el-button type="info" plain icon="Upload" @click="handleExport" v-hasPermi="['marketing:team:export']">导出</el-button>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="mk_team_columns" />
        </div>
      </div>

      <el-table ref="tableRef" border stripe v-loading="loading" :data="teamList" @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd">
        <el-table-column type="selection" width="55" align="center" />
        <el-table-column type="index" label="序号" width="85" align="center" />
        <el-table-column label="团队编号" prop="teamNo" key="teamNo" :width="colWidth('teamNo', 160)" resizable align="center" v-if="columns.teamNo.visible" />
        <el-table-column label="团队名称" prop="teamName" key="teamName" :min-width="colWidth('teamName', 160)" resizable show-overflow-tooltip align="center" v-if="columns.teamName.visible">
          <template #default="scope"><a class="link-text" @click="handleView(scope.row)">{{ scope.row.teamName }}</a></template>
        </el-table-column>
        <el-table-column label="团队类型" prop="teamType" key="teamType" :width="colWidth('teamType', 120)" resizable align="center" v-if="columns.teamType.visible">
          <template #default="scope"><span class="badge violet">{{ teamTypeLabel(scope.row.teamType) }}</span></template>
        </el-table-column>
        <el-table-column label="团队负责人" prop="leaderName" key="leaderName" :width="colWidth('leaderName', 110)" resizable align="center" v-if="columns.leaderName.visible" />
        <el-table-column label="所属部门" prop="deptName" key="deptName" :min-width="colWidth('deptName', 130)" resizable show-overflow-tooltip align="center" v-if="columns.deptName.visible" />
        <el-table-column label="成员数量" prop="memberCount" key="memberCount" :width="colWidth('memberCount', 90)" resizable align="center" v-if="columns.memberCount.visible" />
        <el-table-column label="成立日期" prop="beginDate" key="beginDate" :width="colWidth('beginDate', 110)" resizable align="center" v-if="columns.beginDate.visible" />
        <el-table-column label="团队状态" prop="teamStatus" key="teamStatus" :width="colWidth('teamStatus', 90)" resizable align="center" v-if="columns.teamStatus.visible">
          <template #default="scope">
            <span class="badge" :class="scope.row.teamStatus === '0' ? 'green' : 'gray'"><span class="dot"></span>{{ scope.row.teamStatus === '0' ? '正常' : '停用' }}</span>
          </template>
        </el-table-column>
        <el-table-column label="操作" width="140" align="center" fixed="right" class-name="col-action">
          <template #default="scope">
            <div class="action-btn-row">
              <el-button link type="primary" icon="View" @click="handleView(scope.row)" v-hasPermi="['marketing:team:query']">详情</el-button>
              <el-button link type="primary" icon="Edit" @click="handleUpdate(scope.row)" v-hasPermi="['marketing:team:edit']">修改</el-button>
              <el-button link type="primary" icon="CircleCheck" @click="handleStatusChange(scope.row)" v-hasPermi="['marketing:team:edit']">{{ scope.row.teamStatus === '0' ? '停用' : '启用' }}</el-button>
            </div>
          </template>
        </el-table-column>
      </el-table>

      <pagination :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
    </div>

    <!-- 新增/修改弹窗 -->
    <el-dialog v-model="open" width="850px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M23 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/></svg></div>
          <span class="rd-detail-header-title">{{ title }}</span>
        </div>
      </template>
      <el-form ref="teamRef" :model="form" :rules="rules" label-width="110px">
        <div class="rd-page">
          <section class="rd-card">
            <div class="rd-card-header"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/></svg></span>基本信息</div></div>
            <div class="rd-card-body">
              <el-row>
                <el-col :span="12"><el-form-item label="团队编号" prop="teamNo"><el-input v-model="form.teamNo" placeholder="保存后自动生成" disabled /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="团队名称" prop="teamName"><el-input v-model="form.teamName" placeholder="请输入团队名称" /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="团队类型" prop="teamType">
                  <el-select v-model="form.teamType" placeholder="请选择" style="width: 100%"><el-option v-for="d in marketing_team_type" :key="d.value" :label="d.label" :value="d.value" /></el-select>
                </el-form-item></el-col>
                <el-col :span="12"><el-form-item label="成立日期" prop="beginDate"><el-date-picker v-model="form.beginDate" type="date" value-format="YYYY-MM-DD" placeholder="选择日期" style="width: 100%" /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="团队负责人" prop="leaderId">
                  <UserPicker v-model="form.leaderId" :multiple="false" placeholder="请选择负责人" @change="onLeaderChange" />
                </el-form-item></el-col>
                <el-col :span="12"><el-form-item label="所属部门" prop="deptId">
                  <DeptPicker v-model="form.deptId" :multiple="false" placeholder="请选择部门" />
                </el-form-item></el-col>
                <el-col :span="24"><el-form-item label="团队目标" prop="goal"><el-input v-model="form.goal" type="textarea" :rows="2" placeholder="请输入团队目标" /></el-form-item></el-col>
              </el-row>
            </div>
          </section>
          <section class="rd-card">
            <div class="rd-card-header">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/></svg></span>团队成员</div>
              <el-button type="primary" size="small" plain icon="Plus" @click="addMemberRow">添加成员</el-button>
            </div>
            <div class="rd-card-body">
              <el-table :data="form.memberList" border size="small">
                <el-table-column label="序号" type="index" width="55" align="center" />
                <el-table-column label="成员" min-width="180">
                  <template #default="scope"><UserPicker v-model="scope.row.userId" :multiple="false" placeholder="选择成员" /></template>
                </el-table-column>
                <el-table-column label="团队角色" width="120" align="center">
                  <template #default="scope">
                    <el-select v-model="scope.row.memberRole" style="width: 100%">
                      <el-option v-for="d in marketing_team_role" :key="d.value" :label="d.label" :value="d.value" />
                    </el-select>
                  </template>
                </el-table-column>
                <el-table-column label="加入日期" width="150">
                  <template #default="scope"><el-date-picker v-model="scope.row.joinDate" type="date" value-format="YYYY-MM-DD" placeholder="选择日期" style="width: 100%" /></template>
                </el-table-column>
                <el-table-column label="职责分工" min-width="160">
                  <template #default="scope"><el-input v-model="scope.row.duty" placeholder="职责分工" /></template>
                </el-table-column>
                <el-table-column label="操作" width="70" align="center">
                  <template #default="scope"><el-button link type="danger" icon="Delete" @click="form.memberList.splice(scope.$index, 1)" /></template>
                </el-table-column>
              </el-table>
            </div>
          </section>
        </div>
      </el-form>
      <template #footer>
        <div class="dialog-footer">
          <el-button type="primary" @click="submitForm">确 定</el-button>
          <el-button @click="cancel">取 消</el-button>
        </div>
      </template>
    </el-dialog>

    <!-- 详情弹窗 -->
    <el-dialog v-model="viewOpen" width="900px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"/><circle cx="12" cy="12" r="3"/></svg></div>
          <span class="rd-detail-header-title">团队详情</span>
        </div>
      </template>
      <div class="rd-page">
        <section class="rd-card">
          <div class="rd-card-header"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/></svg></span>基本信息</div></div>
          <div class="rd-card-body">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">团队编号</span><div class="rd-value">{{ viewForm.teamNo }}</div></div>
              <div class="rd-item"><span class="rd-label">团队名称</span><div class="rd-value">{{ viewForm.teamName }}</div></div>
              <div class="rd-item"><span class="rd-label">团队类型</span><div class="rd-value"><dict-tag :options="marketing_team_type" :value="viewForm.teamType" /></div></div>
              <div class="rd-item"><span class="rd-label">团队负责人</span><div class="rd-value">{{ viewForm.leaderName || '暂无' }}</div></div>
              <div class="rd-item"><span class="rd-label">所属部门</span><div class="rd-value">{{ viewForm.deptName || '暂无' }}</div></div>
              <div class="rd-item"><span class="rd-label">成员数量</span><div class="rd-value">{{ viewForm.memberCount }}</div></div>
              <div class="rd-item"><span class="rd-label">成立日期</span><div class="rd-value">{{ viewForm.beginDate || '暂无' }}</div></div>
              <div class="rd-item rd-item--full"><span class="rd-label">团队目标</span><div class="rd-value" :class="{ 'rd-value--muted': !viewForm.goal }">{{ viewForm.goal || '暂无' }}</div></div>
            </div>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/></svg></span>团队成员</div></div>
          <div class="rd-card-body">
            <el-table :data="viewForm.memberList || []" border size="small">
              <el-table-column label="成员" prop="userName" min-width="120" />
              <el-table-column label="团队角色" width="100" align="center">
                <template #default="scope"><dict-tag :options="marketing_team_role" :value="scope.row.memberRole" /></template>
              </el-table-column>
              <el-table-column label="加入日期" prop="joinDate" width="110" align="center" />
              <el-table-column label="职责分工" prop="duty" min-width="150" />
            </el-table>
          </div>
        </section>
      </div>
      <template #footer><div class="dialog-footer"><el-button @click="viewOpen = false">关 闭</el-button></div></template>
    </el-dialog>
  </div>
</template>

<script setup name="MkTeam">
import { ArrowDown } from '@element-plus/icons-vue'
import { listTeam, getTeam, addTeam, updateTeam, delTeam } from '@/api/mk/team'
import UserPicker from '@/components/UserPicker/index.vue'
import DeptPicker from '@/components/DeptPicker/index.vue'
import { checkPermi } from '@/utils/permission'
import { useColumnResize } from '@/composables/useColumnResize'

const { proxy } = getCurrentInstance()
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('mk_team_index')
const { marketing_team_type, marketing_team_role } = proxy.useDict('marketing_team_type', 'marketing_team_role')

const teamList = ref([])
const open = ref(false)
const viewOpen = ref(false)
const loading = ref(true)
const showSearch = ref(true)
const showAdvanced = ref(false)
const ids = ref([])
const multiple = ref(true)
const total = ref(0)
const title = ref('')
const viewForm = ref({})

const data = reactive({
  form: {},
  queryParams: {
    pageNum: 1,
    pageSize: 10,
    teamNo: undefined,
    teamName: undefined,
    teamType: undefined,
    teamStatus: undefined,
    leaderId: undefined,
    deptId: undefined
  },
  rules: {
    teamName: [{ required: true, message: '团队名称不能为空', trigger: 'blur' }],
    teamType: [{ required: true, message: '团队类型不能为空', trigger: 'change' }]
  }
})

const { queryParams, form, rules } = toRefs(data)

// 列显隐配置 - 从 localStorage 恢复保存的设置
const defaultColumns = {
  teamNo: { label: '团队编号', visible: true },
  teamName: { label: '团队名称', visible: true },
  teamType: { label: '团队类型', visible: true },
  leaderName: { label: '团队负责人', visible: true },
  deptName: { label: '所属部门', visible: true },
  memberCount: { label: '成员数量', visible: true },
  beginDate: { label: '成立日期', visible: true },
  teamStatus: { label: '团队状态', visible: true }
}

function loadColumnVisibility() {
  try {
    const saved = localStorage.getItem('mk_team_columns')
    if (saved) {
      const parsed = JSON.parse(saved)
      const result = {}
      Object.keys(defaultColumns).forEach(key => {
        result[key] = {
          label: defaultColumns[key].label,
          visible: parsed[key] !== undefined ? parsed[key] : defaultColumns[key].visible
        }
      })
      return result
    }
  } catch (e) {}
  return { ...defaultColumns }
}

const columns = ref(loadColumnVisibility())

const activeFilterCount = computed(() => {
  return ['teamNo', 'teamName', 'teamType', 'teamStatus', 'leaderId', 'deptId'].filter(k => queryParams.value[k]).length
})

/** 字典徽章 label 函数 */
function teamTypeLabel(v) { const item = marketing_team_type.value.find(d => d.value == v); return item ? item.label : '-' }

function getList() {
  loading.value = true
  listTeam(queryParams.value).then(response => {
    teamList.value = response.rows
    total.value = response.total
    loading.value = false
    applySavedWidths()
  })
}

function reset() {
  form.value = {
    teamId: undefined, teamNo: null, teamName: null, teamType: '0',
    leaderId: null, deptId: null, beginDate: null, goal: null,
    teamStatus: '0', memberList: []
  }
  proxy.resetForm('teamRef')
}

function handleQuery() { queryParams.value.pageNum = 1; getList() }
function resetQuery() {
  queryParams.value = {
    pageNum: 1,
    pageSize: queryParams.value.pageSize,
    teamNo: undefined,
    teamName: undefined,
    teamType: undefined,
    teamStatus: undefined,
    leaderId: undefined,
    deptId: undefined,
    params: {}
  }
  handleQuery()
}
function handleSelectionChange(selection) { ids.value = selection.map(item => item.teamId); multiple.value = !selection.length }

function handleAdd() { reset(); open.value = true; title.value = '新增销售团队' }

function handleUpdate(row) {
  reset()
  const teamId = row.teamId || ids.value[0]
  getTeam(teamId).then(response => {
    form.value = response.data
    if (!form.value.memberList) form.value.memberList = []
    open.value = true
    title.value = '修改销售团队'
  })
}

function handleView(row) {
  getTeam(row.teamId).then(response => { viewForm.value = response.data; viewOpen.value = true })
}

function submitForm() {
  proxy.$refs['teamRef'].validate(valid => {
    if (valid) {
      if (form.value.teamId != null) {
        updateTeam(form.value).then(() => { proxy.$modal.msgSuccess('修改成功'); open.value = false; getList() })
      } else {
        addTeam(form.value).then(() => { proxy.$modal.msgSuccess('新增成功'); open.value = false; getList() })
      }
    }
  })
}

function handleDelete(row) {
  const teamIds = row.teamId || ids.value
  proxy.$modal.confirm('是否确认删除团队编号为"' + teamIds + '"的数据项？').then(() => delTeam(teamIds)).then(() => { getList(); proxy.$modal.msgSuccess('删除成功') }).catch(() => {})
}

function handleExport() {
  proxy.download('mk/team/export', { ...queryParams.value }, `team_${new Date().getTime()}.xlsx`)
}

function handleStatusChange(row) {
  const target = row.teamStatus === '0' ? '1' : '0'
  const text = target === '0' ? '启用' : '停用'
  proxy.$modal.confirm('确认要' + text + '团队"' + row.teamName + '"吗？').then(() => {
    return updateTeam({ teamId: row.teamId, teamStatus: target })
  }).then(() => {
    proxy.$modal.msgSuccess(text + '成功')
    getList()
  }).catch(() => {})
}

function onLeaderChange(user) {
  if (user && user.deptId && !form.value.deptId) {
    form.value.deptId = user.deptId
  }
}

function addMemberRow() {
  if (!form.value.memberList) form.value.memberList = []
  form.value.memberList.push({ userId: null, memberRole: '1', joinDate: null, duty: '' })
}

function cancel() { open.value = false; reset() }

getList()
</script>
