<template>
  <div class="app-container tree-sidebar-manage-wrap sys-user-page">
    <tree-panel title="组织机构" :tree-data="deptOptions" search-placeholder="请输入部门名称" storage-key="dept-sidebar-width" :defaultExpandAll="true" @node-click="handleNodeClick" @refresh="getDeptTree" ref="deptTreeRef" />
    <div class="tree-sidebar-content">
      <div class="content-inner">
        <!-- Filter Card -->
        <div class="surface filter-card" v-show="showSearch">
          <div class="filter-head">
            <div class="filter-title"><span class="glyph"></span> 筛选条件</div>
          </div>
          <div class="filter-bar">
            <div class="field"><div class="control">
                <el-input v-model="queryParams.userName" placeholder="用户名称" clearable @keyup.enter="handleQuery">
                  <template #prefix><el-icon><Search /></el-icon></template>
                </el-input>
              </div>
            </div>
            <div class="field"><div class="control">
                <el-input v-model="queryParams.phonenumber" placeholder="手机号码" clearable @keyup.enter="handleQuery">
                  <template #prefix><el-icon><Iphone /></el-icon></template>
                </el-input>
              </div>
            </div>
            <div class="field"><div class="control is-select">
                <el-select v-model="queryParams.status" placeholder="状态" clearable @change="handleQuery">
                  <el-option v-for="dict in sys_normal_disable" :key="dict.value" :label="dict.label" :value="dict.value" />
                </el-select>
              </div>
            </div>
            <div class="field"><div class="control">
                <el-date-picker v-model="dateRange" value-format="YYYY-MM-DD" type="daterange" range-separator="-" start-placeholder="创建时间起" end-placeholder="创建时间止" style="width: 100%" />
              </div>
            </div>
          </div>
          <div class="filter-actions">
            <div class="filter-info">
              <el-icon><Filter /></el-icon> 已选 {{ activeFilterCount }} 个条件，支持回车快速搜索
            </div>
            <div class="filter-buttons">
              <el-button icon="RefreshLeft" @click="resetQuery">重置</el-button>
              <el-button type="primary" icon="Search" @click="handleQuery">搜索</el-button>
            </div>
          </div>
        </div>

        <!-- Table Section -->
        <div class="surface">
          <div class="toolbar">
            <div class="left">
              <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['system:user:add']">新增</el-button>
              <button type="button" class="btn-soft is-outline" :disabled="single" @click="handleUpdate" v-hasPermi="['system:user:edit']">
                <el-icon><Edit /></el-icon> 修改
              </button>
              <button type="button" class="btn-soft is-danger-outline" :disabled="multiple" @click="handleDelete" v-hasPermi="['system:user:remove']">
                <el-icon><Delete /></el-icon> 删除
              </button>
              <div class="toolbar-divider"></div>
              <button type="button" class="btn-soft is-outline" @click="handleImport" v-hasPermi="['system:user:import']">
                <el-icon><Upload /></el-icon> 导入
              </button>
              <button type="button" class="btn-soft is-outline" @click="handleExport" v-hasPermi="['system:user:export']">
                <el-icon><Download /></el-icon> 导出
              </button>
            </div>
            <div class="right">
              <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="sys_user_columns" />
            </div>
          </div>

          <div class="table-wrap">
          <el-table ref="tableRef" v-loading="loading" :data="userList" @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd" border class="app-table">
<el-table-column type="selection" width="50" align="center" />
<el-table-column type="index" label="序号" key="序号" :width="colWidth('序号', 85)" align="center" resizable />
<el-table-column label="用户编号" align="center" key="userId" prop="userId" :width="colWidth('userId', 120)" v-if="columns.userId.visible" />
          <el-table-column label="用户名称" align="center" key="userName" prop="userName" v-if="columns.userName.visible" :show-overflow-tooltip="true" :min-width="colWidth('userName', 140)">
            <template #default="scope">
              <a class="link-type" style="cursor:pointer" @click="handleViewData(scope.row)">{{ scope.row.userName }}</a>
            </template>
         </el-table-column>
          <el-table-column label="用户昵称" align="center" key="nickName" prop="nickName" v-if="columns.nickName.visible" :show-overflow-tooltip="true" :width="colWidth('nickName', 140)" />
          <el-table-column label="部门" align="center" key="deptName" prop="dept.deptName" v-if="columns.deptName.visible" :show-overflow-tooltip="true" :width="colWidth('dept.deptName', 140)" />
          <el-table-column label="岗位" align="center" key="postName" prop="postName" v-if="columns.postName.visible" :show-overflow-tooltip="true" :width="colWidth('postName', 120)" />
          <el-table-column label="手机号码" align="center" key="phonenumber" prop="phonenumber" v-if="columns.phonenumber.visible" :width="colWidth('phonenumber', 120)" />
          <el-table-column label="状态" align="center" key="status" prop="status" v-if="columns.status.visible" :width="colWidth('status', 90)">
            <template #default="scope">
              <el-switch
                v-model="scope.row.status"
                active-value="0"
                inactive-value="1"
                :disabled="scope.row.userId === 1"
                @change="handleStatusChange(scope.row)"
              ></el-switch>
            </template>
          </el-table-column>
          <el-table-column label="创建时间" align="center" prop="createTime" v-if="columns.createTime.visible" :width="colWidth('createTime', 160)">
            <template #default="scope">
              <span>{{ parseTime(scope.row.createTime) }}</span>
            </template>
          </el-table-column>
          <el-table-column label="操作" width="140" align="center" fixed="right" class-name="col-action">
            <template #default="scope">
                <div class="action-btn-row">
              <el-tooltip content="修改" placement="top" v-if="scope.row.userId !== 1">
                <el-button link type="primary" icon="Edit" @click="handleUpdate(scope.row)" v-hasPermi="['system:user:edit']"></el-button>
              </el-tooltip>
              <el-tooltip content="删除" placement="top" v-if="scope.row.userId !== 1">
                <el-button link type="primary" icon="Delete" @click="handleDelete(scope.row)" v-hasPermi="['system:user:remove']"></el-button>
              </el-tooltip>
              <el-tooltip content="重置密码" placement="top" v-if="scope.row.userId !== 1">
                <el-button link type="primary" icon="Key" @click="handleResetPwd(scope.row)" v-hasPermi="['system:user:resetPwd']"></el-button>
              </el-tooltip>
              <el-tooltip content="分配角色" placement="top" v-if="scope.row.userId !== 1">
                <el-button link type="primary" icon="CircleCheck" @click="handleAuthRole(scope.row)" v-hasPermi="['system:user:edit']"></el-button>
              </el-tooltip>
                            </div>
            </template>
          </el-table-column>
          </el-table>
          </div>

          <pagination v-show="total > 0" :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
        </div>
      </div>
    </div>

    <!-- 添加或修改用户配置对话框 -->
    <el-dialog v-model="open" width="860px" append-to-body draggable :close-on-click-modal="false" class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor"
              stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2" />
              <circle cx="12" cy="7" r="4" />
            </svg>
          </div>
          <span class="rd-detail-header-title">{{ title }}</span>
          <div class="rd-detail-header-sub" v-if="form.userId">
            <div class="rd-detail-header-divider"></div>
            <span class="rd-detail-header-no">编号：{{ form.userId }}</span>
          </div>
        </div>
      </template>
      <el-form :model="form" :rules="rules" ref="userRef" label-width="80px">
        <section class="rd-card">
          <div class="rd-card-header">
            <div class="rd-card-title">
              <span class="rd-card-icon">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor"
                  stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                  <path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2" />
                  <circle cx="12" cy="7" r="4" />
                </svg>
              </span>
              基本信息
            </div>
          </div>
          <div class="rd-card-body">
            <el-row :gutter="16">
              <el-col :span="12">
                <el-form-item label="用户昵称" prop="nickName">
                  <el-input v-model="form.nickName" placeholder="请输入用户昵称" maxlength="30" />
                </el-form-item>
              </el-col>
              <el-col :span="12">
                <el-form-item label="归属部门" prop="deptId">
                  <el-input v-model="form.deptName" readonly placeholder="请选择归属部门" style="width: 100%" @click="onDeptFieldClick">
                    <template #append>
                      <el-button v-if="form.deptId" icon="CircleClose" @click="onDeptFieldClick" />
                      <el-button v-else icon="Search" @click="onDeptFieldClick" />
                    </template>
                  </el-input>
                </el-form-item>
              </el-col>
            </el-row>
            <el-row :gutter="16">
              <el-col :span="12">
                <el-form-item label="手机号码" prop="phonenumber">
                  <el-input v-model="form.phonenumber" placeholder="请输入手机号码" maxlength="11" />
                </el-form-item>
              </el-col>
              <el-col :span="12">
                <el-form-item label="邮箱" prop="email">
                  <el-input v-model="form.email" placeholder="请输入邮箱" maxlength="50" />
                </el-form-item>
              </el-col>
            </el-row>
            <el-row :gutter="16">
              <el-col :span="12">
                <el-form-item label="部门领导" prop="superiorLeaderId">
                  <el-input v-model="form.superiorLeaderName" readonly placeholder="请选择部门领导" style="width: 100%" @click="onSuperiorLeaderFieldClick">
                    <template #append>
                      <el-button v-if="form.superiorLeaderName" icon="CircleClose" @click="onSuperiorLeaderFieldClick" />
                      <el-button v-else icon="Search" @click="onSuperiorLeaderFieldClick" />
                    </template>
                  </el-input>
                </el-form-item>
              </el-col>
              <el-col :span="12">
                <el-form-item label="分管领导" prop="chargeLeaderId">
                  <el-input v-model="form.chargeLeaderName" readonly placeholder="请选择分管领导" style="width: 100%" @click="onChargeLeaderFieldClick">
                    <template #append>
                      <el-button v-if="form.chargeLeaderName" icon="CircleClose" @click="onChargeLeaderFieldClick" />
                      <el-button v-else icon="Search" @click="onChargeLeaderFieldClick" />
                    </template>
                  </el-input>
                </el-form-item>
              </el-col>
            </el-row>
            <el-row :gutter="16">
              <el-col :span="form.userId == undefined ? 12 : 24">
                <el-form-item label="用户名称" prop="userName">
                  <el-input v-model="form.userName" :placeholder="form.userId === 1 ? '超级管理员登录名不可修改' : '请输入登录名（用于登录系统）'" maxlength="30" :disabled="form.userId === 1" />
                  <div v-if="form.userId != undefined" class="field-tip">
                    <template v-if="form.userId === 1">超级管理员登录名固定为 admin，不允许修改。</template>
                    <template v-else>登录名即登录账号，修改后该用户需使用新登录名重新登录，登录密码不变。</template>
                  </div>
                </el-form-item>
              </el-col>
              <el-col :span="12" v-if="form.userId == undefined">
                <el-form-item label="用户密码" prop="password" :rules="pwdValidator">
                  <el-input v-model="form.password" placeholder="请输入用户密码" type="password" maxlength="20" show-password />
                </el-form-item>
              </el-col>
            </el-row>
            <el-row :gutter="16">
              <el-col :span="12">
                <el-form-item label="用户性别">
                  <el-select v-model="form.sex" placeholder="请选择">
                    <el-option v-for="dict in sys_user_sex" :key="dict.value" :label="dict.label" :value="dict.value" />
                  </el-select>
                </el-form-item>
              </el-col>
              <el-col :span="12">
                <el-form-item label="状态">
                  <el-radio-group v-model="form.status">
                    <el-radio v-for="dict in sys_normal_disable" :key="dict.value" :value="dict.value">{{ dict.label }}</el-radio>
                  </el-radio-group>
                </el-form-item>
              </el-col>
            </el-row>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header">
            <div class="rd-card-title">
              <span class="rd-card-icon">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor"
                  stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                  <path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2" />
                  <circle cx="9" cy="7" r="4" />
                  <path d="M22 21v-2a4 4 0 0 0-3-3.87" />
                  <path d="M16 3.13a4 4 0 0 1 0 7.75" />
                </svg>
              </span>
              岗位与角色
            </div>
          </div>
          <div class="rd-card-body">
            <el-row :gutter="16">
              <el-col :span="12">
                <el-form-item label="岗位">
                  <el-input :model-value="postNames" readonly placeholder="请选择岗位（可多选）" style="width: 100%" @click="onPostFieldClick">
                    <template #append>
                      <el-button v-if="form.postIds && form.postIds.length" icon="CircleClose" @click="onPostFieldClick" />
                      <el-button v-else icon="Search" @click="onPostFieldClick" />
                    </template>
                  </el-input>
                </el-form-item>
              </el-col>
              <el-col :span="12">
                <el-form-item label="角色">
                  <el-input :model-value="roleNames" readonly placeholder="请选择角色（可多选）" style="width: 100%" @click="onRoleFieldClick">
                    <template #append>
                      <el-button v-if="form.roleIds && form.roleIds.length" icon="CircleClose" @click="onRoleFieldClick" />
                      <el-button v-else icon="Search" @click="onRoleFieldClick" />
                    </template>
                  </el-input>
                </el-form-item>
              </el-col>
            </el-row>
            <el-row :gutter="16">
              <el-col :span="24">
                <el-form-item label="备注">
                  <el-input v-model="form.remark" type="textarea" placeholder="请输入内容" :rows="3"></el-input>
                </el-form-item>
              </el-col>
            </el-row>
          </div>
        </section>
      </el-form>
      <template #footer>
        <el-button type="primary" @click="submitForm">确 定</el-button>
        <el-button @click="cancel">取 消</el-button>
      </template>
    </el-dialog>

    <!-- 部门选择弹窗 -->
    <dept-picker ref="deptPickerRef" title="选择归属部门" :disabled-ids="[100]" @confirm="onDeptPickerConfirm" />
    <!-- 部门领导选择弹窗 -->
    <user-picker ref="superiorLeaderPickerRef" title="选择部门领导" @confirm="onSuperiorLeaderPickerConfirm" />
    <!-- 分管领导选择弹窗 -->
    <user-picker ref="chargeLeaderPickerRef" title="选择分管领导" @confirm="onChargeLeaderPickerConfirm" />
    <!-- 岗位选择弹窗（多选） -->
    <position-picker ref="positionPickerRef" :multiple="true" title="选择岗位" @confirm="onPositionPickerConfirm" />
    <!-- 角色选择弹窗（多选） -->
    <role-picker ref="rolePickerRef" title="选择角色" @confirm="onRolePickerConfirm" />

    <!-- 用户详情抽屉 -->
    <user-view-drawer ref="userViewRef" />
    <!-- 用户导入对话框 -->
    <excel-import-dialog ref="importUserRef" title="用户导入" action="/system/user/importData" template-action="/system/user/importTemplate" template-file-name="user_template" update-support-label="是否更新已经存在的用户数据" :tips="importTips" @success="getList" />
  </div>
</template>

<script setup name="User">
import TreePanel from "@/components/TreePanel"
import ExcelImportDialog from "@/components/ExcelImportDialog"
import DeptPicker from "@/components/DeptPicker"
import UserPicker from "@/components/UserPicker"
import PositionPicker from "@/components/PositionPicker"
import RolePicker from "@/components/RolePicker"
import UserViewDrawer from "./view"
import { usePasswordRule } from "@/utils/passwordRule"
import { useColumnResize } from '@/composables/useColumnResize'
import { changeUserStatus, listUser, resetUserPwd, delUser, getUser, updateUser, addUser, deptTreeSelect } from "@/api/system/user"
import { Search, Iphone, Filter, Edit, Delete, Upload, Download, RefreshLeft, CircleClose } from '@element-plus/icons-vue'

const router = useRouter()
const route = useRoute()
const { proxy } = getCurrentInstance()
const { pwdValidator, pwdPromptValidator } = usePasswordRule()
const { sys_normal_disable, sys_user_sex } = useDict("sys_normal_disable", "sys_user_sex")
// 列宽拖拽持久化
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('sys_user_index')

const userList = ref([])
const open = ref(false)
const loading = ref(true)
const showSearch = ref(true)
const ids = ref([])
const single = ref(true)
const multiple = ref(true)
const total = ref(0)
const title = ref("")
const dateRange = ref([])
const deptOptions = ref(undefined)
const initPassword = ref(undefined)
const postOptions = ref([])
const roleOptions = ref([])
// 列显隐信息
const columns = ref({
  userId: { label: '用户编号', visible: true },
  userName: { label: '用户名称', visible: true },
  nickName: { label: '用户昵称', visible: true },
  deptName: { label: '部门', visible: true },
  postName: { label: '岗位', visible: true },
  phonenumber: { label: '手机号码', visible: true },
  status: { label: '状态', visible: true },
  createTime: { label: '创建时间', visible: true }
})

const data = reactive({
  form: {},
  queryParams: {
    pageNum: 1,
    pageSize: 10,
    userName: undefined,
    phonenumber: undefined,
    status: undefined,
    deptId: undefined
  },
  rules: {
    userName: [{ required: true, message: "用户名称不能为空", trigger: "blur" }, { min: 2, max: 20, message: "用户名称长度必须介于 2 和 20 之间", trigger: "blur" }],
    deptId: [{ required: true, message: "归属部门不能为空", trigger: "change" }],
    nickName: [{ required: true, message: "用户昵称不能为空", trigger: "blur" }],
    email: [{ type: "email", message: "请输入正确的邮箱地址", trigger: ["blur", "change"] }],
    phonenumber: [{ pattern: /^1[3|4|5|6|7|8|9][0-9]\d{8}$/, message: "请输入正确的手机号码", trigger: "blur" }]
  }
})

const { queryParams, form, rules } = toRefs(data)

const activeFilterCount = computed(() => {
  let count = 0
  if (queryParams.value.userName) count++
  if (queryParams.value.phonenumber) count++
  if (queryParams.value.status) count++
  if (dateRange.value && dateRange.value.length > 0) count++
  return count
})

/** 岗位名称回显（多选） */
const postNames = computed(() => {
  if (!form.value.postIds || !form.value.postIds.length) return ''
  return form.value.postIds.map(id => {
    const p = postOptions.value.find(x => x.postId === id)
    return p ? p.postName : ('岗位' + id)
  }).join('、')
})

/** 角色名称回显（多选） */
const roleNames = computed(() => {
  if (!form.value.roleIds || !form.value.roleIds.length) return ''
  return form.value.roleIds.map(id => {
    const r = roleOptions.value.find(x => x.roleId === id)
    return r ? r.roleName : ('角色' + id)
  }).join('、')
})

/** ===== 部门弹框选择 ===== */
function openDeptPicker() {
  proxy.$refs.deptPickerRef.open(form.value.deptId)
}
function onDeptPickerConfirm(dept) {
  form.value.deptId = dept.deptId
  form.value.deptName = dept.deptName
  proxy.$refs.userRef && proxy.$refs.userRef.validateField('deptId')
}
function clearDept() {
  form.value.deptId = undefined
  form.value.deptName = undefined
}
function onDeptFieldClick(e) {
  if (e && e.target && e.target.closest && e.target.closest('.el-input-group__append')) {
    if (form.value.deptId) { clearDept(); } else { openDeptPicker(); }
    return
  }
  openDeptPicker()
}

/** ===== 部门领导弹框选择 ===== */
function openSuperiorLeaderPicker() {
  proxy.$refs.superiorLeaderPickerRef.open(form.value.superiorLeaderId)
}
function onSuperiorLeaderPickerConfirm(user) {
  form.value.superiorLeaderId = user.userId
  form.value.superiorLeaderName = user.nickName
}
function clearSuperiorLeader() {
  form.value.superiorLeaderId = undefined
  form.value.superiorLeaderName = undefined
}
function onSuperiorLeaderFieldClick(e) {
  if (e && e.target && e.target.closest && e.target.closest('.el-input-group__append')) {
    if (form.value.superiorLeaderName) { clearSuperiorLeader(); } else { openSuperiorLeaderPicker(); }
    return
  }
  openSuperiorLeaderPicker()
}

/** ===== 分管领导弹框选择 ===== */
function openChargeLeaderPicker() {
  proxy.$refs.chargeLeaderPickerRef.open(form.value.chargeLeaderId)
}
function onChargeLeaderPickerConfirm(user) {
  form.value.chargeLeaderId = user.userId
  form.value.chargeLeaderName = user.nickName
}
function clearChargeLeader() {
  form.value.chargeLeaderId = undefined
  form.value.chargeLeaderName = undefined
}
function onChargeLeaderFieldClick(e) {
  if (e && e.target && e.target.closest && e.target.closest('.el-input-group__append')) {
    if (form.value.chargeLeaderName) { clearChargeLeader(); } else { openChargeLeaderPicker(); }
    return
  }
  openChargeLeaderPicker()
}

/** ===== 岗位弹框选择（多选） ===== */
function openPositionPicker() {
  proxy.$refs.positionPickerRef.open(form.value.postIds || [])
}
function onPositionPickerConfirm(rows) {
  form.value.postIds = rows.map(r => r.postId)
}
function clearPosts() {
  form.value.postIds = []
}
function onPostFieldClick(e) {
  if (e && e.target && e.target.closest && e.target.closest('.el-input-group__append')) {
    if (form.value.postIds && form.value.postIds.length) { clearPosts(); } else { openPositionPicker(); }
    return
  }
  openPositionPicker()
}

/** ===== 角色弹框选择（多选） ===== */
function openRolePicker() {
  proxy.$refs.rolePickerRef.open(form.value.roleIds || [])
}
function onRolePickerConfirm(rows) {
  form.value.roleIds = rows.map(r => r.roleId)
}
function clearRoles() {
  form.value.roleIds = []
}
function onRoleFieldClick(e) {
  if (e && e.target && e.target.closest && e.target.closest('.el-input-group__append')) {
    if (form.value.roleIds && form.value.roleIds.length) { clearRoles(); } else { openRolePicker(); }
    return
  }
  openRolePicker()
}

/** 查询用户列表 */
function getList() {
  loading.value = true
  listUser(proxy.addDateRange(queryParams.value, dateRange.value)).then(res => {
    loading.value = false
    userList.value = res.rows
    total.value = res.total
    applySavedWidths()
  })
}

/** 递归查找部门树节点 */
function findDeptNode(nodes, id) {
  for (const n of nodes) {
    if (n.id === id) return n
    if (n.children && n.children.length) {
      const found = findDeptNode(n.children, id)
      if (found) return found
    }
  }
  return null
}

/** 查询部门下拉树结构 */
function getDeptTree() {
  deptTreeSelect().then(response => {
    deptOptions.value = response.data
  })
}

/** 节点单击事件 */
function handleNodeClick(data) {
  queryParams.value.deptId = data.id
  handleQuery()
}

/** 搜索按钮操作 */
function handleQuery() {
  queryParams.value.pageNum = 1
  getList()
}

/** 重置按钮操作 */
function resetQuery() {
  dateRange.value = []
  queryParams.value.userName = undefined
  queryParams.value.phonenumber = undefined
  queryParams.value.status = undefined
  queryParams.value.deptId = undefined
  proxy.$refs.deptTreeRef.setCurrentKey(null)
  handleQuery()
}

/** 删除按钮操作 */
function handleDelete(row) {
  const userIds = row.userId || ids.value
  proxy.$modal.confirm('是否确认删除选中的用户？').then(function () {
    return delUser(userIds)
  }).then(() => {
    getList()
    proxy.$modal.msgSuccess("删除成功")
  }).catch(() => {})
}

/** 导出按钮操作 */
function handleExport() {
  proxy.download("system/user/export", proxy.withExportIds({
    ...proxy.addDateRange(queryParams.value, dateRange.value),
  }, ids.value, 'userId'),`user_${new Date().getTime()}.xlsx`)
}

/** 用户状态修改  */
function handleStatusChange(row) {
  let text = row.status === "0" ? "启用" : "停用"
  proxy.$modal.confirm('确认要"' + text + '""' + row.userName + '"用户吗?').then(function () {
    return changeUserStatus(row.userId, row.status)
  }).then(() => {
    proxy.$modal.msgSuccess(text + "成功")
  }).catch(function () {
    row.status = row.status === "0" ? "1" : "0"
  })
}

/** 更多操作 */
function handleCommand(command, row) {
  switch (command) {
    case "handleResetPwd":
      handleResetPwd(row)
      break
    case "handleAuthRole":
      handleAuthRole(row)
      break
    default:
      break
  }
}

/** 跳转角色分配（携带来源路径，授权页返回时按实际入口路由回跳，避免硬编码路径 404） */
function handleAuthRole(row) {
  const userId = row.userId
  router.push({ path: "/system/user-auth/role/" + userId, query: { from: route.path } })
}

/** 重置密码按钮操作 */
function handleResetPwd(row) {
  proxy.$prompt(`请输入「${row.userName}」的新密码`, "重置密码", {
    confirmButtonText: "确定",
    cancelButtonText: "取消",
    closeOnClickModal: false,
    inputValidator: pwdPromptValidator
  }).then(({ value }) => {
    resetUserPwd(row.userId, value).then(() => {
      proxy.$modal.msgSuccess("修改成功，新密码是：" + value)
    })
  }).catch(() => {})
}

/** 选择条数  */
function handleSelectionChange(selection) {
  ids.value = selection.map(item => item.userId)
  single.value = selection.length != 1
  multiple.value = !selection.length
}

/** 详情按钮操作 */
function handleViewData(row) {
  proxy.$refs["userViewRef"].open(row.userId)
}

/** 导入按钮操作 */
const importTips = [
  '请先下载导入模板，按模板格式填写数据。',
  '登录名称、用户名称、部门编号为必填字段。',
  '性别请填写文字：男、女、未知（或留空）',
  '账号状态请填写文字：正常、停用（或留空，默认为正常）',
  '如勾选更新选项，已存在的用户账号将被覆盖更新。',
  '导入后用户初始密码为系统配置的默认密码。'
]
function handleImport() {
  proxy.$refs["importUserRef"].open()
}

/** 重置操作表单 */
function reset() {
  form.value = {
    userId: undefined,
    deptId: undefined,
    deptName: undefined,
    userName: undefined,
    nickName: undefined,
    password: undefined,
    phonenumber: undefined,
    email: undefined,
    sex: undefined,
    status: "0",
    remark: undefined,
    superiorLeaderId: undefined,
    superiorLeaderName: undefined,
    chargeLeaderId: undefined,
    chargeLeaderName: undefined,
    postIds: [],
    roleIds: []
  }
  proxy.resetForm("userRef")
}

/** 取消按钮 */
function cancel() {
  open.value = false
  reset()
}

/** 新增按钮操作 */
function handleAdd() {
  reset()
  getUser().then(response => {
    postOptions.value = response.posts
    roleOptions.value = response.roles
    open.value = true
    title.value = "添加用户"
    form.value.password = initPassword.value
  })
}

/** 修改按钮操作 */
function handleUpdate(row) {
  reset()
  const userId = row.userId || ids.value
  getUser(userId).then(response => {
    form.value = response.data
    postOptions.value = response.posts
    roleOptions.value = response.roles
    form.value.postIds = response.postIds
    form.value.roleIds = response.roleIds
    // 回显部门名称
    if (form.value.deptId && deptOptions.value) {
      const node = findDeptNode(deptOptions.value, form.value.deptId)
      form.value.deptName = node ? node.label : ''
    }
    open.value = true
    title.value = "修改用户"
    form.value.password = ""
  })
}

/** 提交按钮 */
function submitForm() {
  proxy.$refs["userRef"].validate(valid => {
    if (valid) {
      if (form.value.userId != undefined) {
        updateUser(form.value).then(() => {
          proxy.$modal.msgSuccess("修改成功")
          open.value = false
          getList()
        })
      } else {
        addUser(form.value).then(() => {
          proxy.$modal.msgSuccess("新增成功")
          open.value = false
          getList()
        })
      }
    }
  })
}

onMounted(() => {
  getDeptTree()
  getList()
  proxy.getConfigKey("sys.user.initPassword").then(response => {
    initPassword.value = response.msg
  })
})
</script>

<style scoped>
/* ===== Picker clear icon ===== */
.sys-user-page .clear-icon {
  cursor: pointer;
  color: #c0c4cc;
  font-size: 14px;
}
.sys-user-page .clear-icon:hover {
  color: #909399;
}

/* ===== Design Tokens ===== */
.sys-user-page {
  --brand-50:#eef2ff; --brand-100:#e0e7ff; --brand-200:#c7d2fe; --brand-500:#6366f1; --brand-600:#4f46e5; --brand-700:#4338ca;
  --ink-900:#0f172a; --ink-700:#334155; --ink-500:#64748b; --ink-400:#94a3b8; --ink-300:#cbd5e1; --ink-200:#e2e8f0; --ink-100:#f1f5f9; --ink-50:#f8fafc;
  --amber-50:#fffbeb; --amber-500:#f59e0b; --amber-700:#b45309;
  --blue-50:#eff6ff; --blue-500:#3b82f6; --blue-700:#1d4ed8;
  --green-50:#ecfdf5; --green-500:#10b981; --green-700:#047857;
  --red-50:#fef2f2; --red-500:#ef4444; --red-700:#b91c1c;
  --violet-50:#f5f3ff;
  --r-sm:6px; --r-md:10px; --r-lg:14px;
  --shadow-card:0 1px 0 rgba(15,23,42,.04), 0 1px 2px rgba(15,23,42,.04);
  --ease-out:cubic-bezier(.16,.84,.44,1);
  font-feature-settings:"tnum" 1;
  color: var(--ink-900);
}

/* ===== Surface Card ===== */
.sys-user-page .surface { background:#fff; border:1px solid var(--ink-200); border-radius:var(--r-lg); box-shadow:var(--shadow-card); overflow:hidden; margin-bottom:8px; }

/* ===== Filter Card ===== */
.sys-user-page .filter-card { padding:14px 20px 16px; }
.sys-user-page .filter-card .filter-head { display:flex; align-items:center; justify-content:space-between; margin-bottom:12px; }
.sys-user-page .filter-card .filter-title { display:flex; align-items:center; gap:8px; font-size:14px; font-weight:600; color:var(--ink-700); }
.sys-user-page .filter-card .filter-title .glyph { width:4px; height:14px; background:var(--brand-600); border-radius:2px; }
.sys-user-page .filter-card .filter-bar { display:grid; grid-template-columns:repeat(4, minmax(0,1fr)); gap:12px 16px; }
.sys-user-page .filter-card .filter-actions { display:flex; align-items:center; justify-content:space-between; margin-top:14px; padding-top:14px; border-top:1px dashed var(--ink-200); }
.sys-user-page .filter-card .filter-info { font-size:13px; color:var(--ink-500); display:flex; align-items:center; gap:6px; }
.sys-user-page .filter-card .filter-buttons { display:flex; gap:8px; }

/* ===== Form Field ===== */
.sys-user-page .field { display:flex; flex-direction:column; gap:6px; }
.sys-user-page .field label { font-size:14px; font-weight:500; color:var(--ink-700); display:flex; align-items:center; gap:6px; }
.sys-user-page .field .control { display:flex; align-items:center; height:36px; padding:0 12px; background:#fff; border:1px solid var(--ink-200); border-radius:var(--r-sm); transition:border-color .15s var(--ease-out), box-shadow .15s var(--ease-out); }
.sys-user-page .field .control:focus-within { border-color:var(--brand-500); box-shadow:0 0 0 3px rgba(99,102,241,.15); }

/* el-input transparent inside .control */
.sys-user-page .field .control :deep(.el-input__wrapper) { box-shadow:none !important; background:transparent !important; padding:0; height:34px; }
.sys-user-page .field .control :deep(.el-input__inner) { border:0; background:transparent; font-size:14px; color:var(--ink-900); height:34px; line-height:34px; }
.sys-user-page .field .control :deep(.el-input__inner::placeholder) { color:var(--ink-400); }
.sys-user-page .field .control :deep(.el-input__prefix) { color:var(--ink-400); margin-right:4px; }
.sys-user-page .field .control :deep(.el-input__prefix .el-icon) { font-size:14px; }

/* el-select transparent inside .control */
.sys-user-page .field .control :deep(.el-select) { width:100%; }
.sys-user-page .field .control :deep(.el-select .el-select__wrapper) { box-shadow:none !important; background:transparent !important; padding:0; min-height:34px; height:34px; }
.sys-user-page .field .control :deep(.el-select .el-select__wrapper .el-select__placeholder) { font-size:14px; color:var(--ink-900); }
.sys-user-page .field .control :deep(.el-select .el-select__wrapper.is-focused) { box-shadow:none !important; }

/* el-date-picker transparent inside .control */
.sys-user-page .field .control :deep(.el-date-editor) { width:100%; }
.sys-user-page .field .control :deep(.el-date-editor .el-range-input) { background:transparent; border:0; font-size:14px; color:var(--ink-900); }
.sys-user-page .field .control :deep(.el-date-editor .el-range-separator) { color:var(--ink-400); }
.sys-user-page .field .control :deep(.el-date-editor .el-range__icon) { color:var(--ink-400); }

/* ===== Toolbar ===== */
.sys-user-page .toolbar { display:flex; align-items:center; justify-content:space-between; padding:12px 20px; border-bottom:1px solid var(--ink-200); background:var(--ink-50); }
.sys-user-page .toolbar .left { display:flex; gap:8px; align-items:center; }
.sys-user-page .toolbar .right { display:flex; gap:8px; align-items:center; }
.sys-user-page .toolbar-divider { width:1px; height:18px; background:var(--ink-200); margin:0 4px; }

/* ===== Buttons ===== */
.sys-user-page .btn-soft { display:inline-flex; align-items:center; gap:6px; height:32px; padding:0 12px; font-size:14px; font-weight:500; border-radius:var(--r-sm); border:1px solid transparent; cursor:pointer; user-select:none; transition:all .15s var(--ease-out); }
.sys-user-page .btn-soft .el-icon { font-size:14px; }
.sys-user-page .btn-soft.is-outline { background:#fff; color:var(--ink-700); border-color:var(--ink-200); }
.sys-user-page .btn-soft.is-outline:hover { background:var(--ink-50); border-color:var(--ink-300); color:var(--ink-900); }
.sys-user-page .btn-soft.is-danger-outline { background:#fff; color:var(--red-700); border-color:#fecaca; }
.sys-user-page .btn-soft.is-danger-outline:hover { background:var(--red-50); border-color:var(--red-500); }
.sys-user-page .btn-soft:disabled { opacity:.5; cursor:not-allowed; }
.sys-user-page .btn-soft:disabled:hover { transform:none; box-shadow:none; }
.sys-user-page .btn-soft:focus-visible { outline:2px solid var(--brand-500); outline-offset:2px; }

/* ===== Table ===== */
.sys-user-page .table-wrap { overflow-x:auto; }
.sys-user-page .app-table { --el-table-bg-color:#fff; --el-table-header-bg-color:var(--ink-50); --el-table-row-hover-bg-color:#fafbff; --el-table-border-color:transparent; --el-table-text-color:var(--ink-700); --el-table-header-text-color:var(--ink-500); }
.sys-user-page .app-table :deep(.el-table__body td) { border-right-color:transparent !important; }
.sys-user-page .app-table :deep(.el-table__header th) { border-right-color:transparent !important; }
.sys-user-page .app-table :deep(.el-table__header th:hover) { border-right-color:var(--ink-200) !important; }
.sys-user-page .app-table :deep(.el-table__header th) { background:var(--ink-50) !important; color:var(--ink-500); font-weight:600; font-size:14px; letter-spacing:.02em; padding:12px 16px; border-bottom:1px solid var(--ink-200); }
.sys-user-page .app-table :deep(.el-table__header th .cell) { text-transform:uppercase; }
.sys-user-page .app-table :deep(.el-table__body td) { padding:14px 16px; border-bottom:1px solid var(--ink-100); color:var(--ink-700); }
.sys-user-page .app-table :deep(.el-table__row:hover > td) { background:#fafbff !important; }
.sys-user-page .app-table :deep(.el-table__inner-wrapper::before) { display:none; }
.sys-user-page .app-table :deep(.el-table__border-left-patch) { display:none; }

/* ===== Pagination ===== */
.sys-user-page .pagination-container { display:flex; align-items:center; justify-content:flex-end; padding:14px 20px; font-size:14px; color:var(--ink-500); background:#fff; border-top:1px solid transparent; }
.sys-user-page .pagination-container :deep(.el-pagination) { justify-content:flex-end; }
.sys-user-page .pagination-container :deep(.el-pagination .el-pager li) { border-radius:6px; border:1px solid var(--ink-200); background:#fff; min-width:32px; height:32px; line-height:32px; font-size:14px; color:var(--ink-700); margin:0 2px; }
.sys-user-page .pagination-container :deep(.el-pagination .el-pager li.is-active) { background:var(--brand-600); border-color:var(--brand-600); color:#fff; font-weight:600; box-shadow:0 4px 10px -2px rgba(79,70,229,.4); }
.sys-user-page .pagination-container :deep(.el-pagination .btn-prev), .sys-user-page .pagination-container :deep(.el-pagination .btn-next) { border-radius:6px; border:1px solid var(--ink-200); background:#fff; min-width:32px; height:32px; }
.sys-user-page .pagination-container :deep(.el-pagination .btn-prev:hover), .sys-user-page .pagination-container :deep(.el-pagination .btn-next:hover) { border-color:var(--brand-200); color:var(--brand-700); }
.sys-user-page .pagination-container :deep(.el-pagination .el-pagination__sizes .el-select__wrapper) { border-radius:6px; box-shadow:0 0 0 1px var(--ink-200) inset; }

/* rd-card header cursor default for user page (no collapse on add/edit) */
.sys-user-page .rd-dialog .rd-card .rd-card-header { cursor: default; }

/* 登录名字段提示 */
.sys-user-page .rd-dialog .field-tip { margin-top:4px; font-size:12px; line-height:18px; color:var(--ink-400); }

/* ===== Responsive ===== */
@media (max-width:1100px) { .sys-user-page .filter-card .filter-bar { grid-template-columns:repeat(2,1fr); } }
@media (max-width:720px) { .sys-user-page .filter-card .filter-bar { grid-template-columns:1fr; } .sys-user-page .toolbar { flex-wrap:wrap; gap:10px; } }

/* 操作列按钮对齐：每行2个按钮，flex-wrap 自动换行，按钮自适应内容宽度 */
:deep(.col-action) { padding: 6px 4px !important; }
:deep(.col-action .cell) { display: flex; justify-content: center; padding: 0; }
.action-btn-row { display: inline-flex; flex-wrap: wrap; justify-content: center; gap: 0; }
:deep(.col-action .el-button) { padding: 2px 4px; margin: 0 2px; white-space: nowrap; justify-content: center; }
:deep(.col-action .el-button + .el-button) { margin-left: 2px; }
</style>
