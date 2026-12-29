<template>
  <div class="app-container aps-page">
    <!-- ===== Filter Card ===== -->
    <div class="surface filter-card">
      <div class="filter-head">
        <div class="filter-title"><span class="glyph"></span> 筛选条件</div>
      </div>
      <div class="filter-bar">
        <div class="field"><div class="control">
            <el-input v-model="queryParams.bizNo" placeholder="业务编号（计划号/工单号）" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field"><div class="control">
            <el-select v-model="queryParams.bizType" placeholder="业务类型" clearable style="width: 100%">
              <el-option v-for="d in aps_change_biz" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field"><div class="control">
            <el-select v-model="queryParams.changeType" placeholder="变更类型" clearable style="width: 100%">
              <el-option v-for="d in aps_change_type" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field"><div class="control">
            <el-button type="primary" icon="Search" @click="handleQuery" style="width:100%">查询</el-button>
          </div>
        </div>
      </div>
    </div>

    <!-- ===== Table Section ===== -->
    <div class="surface">
      <div class="toolbar">
        <div class="left">
          <el-tag type="info" effect="plain">计划与工单的全部变更自动留痕，只读查询</el-tag>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="aps_change_columns" />
        </div>
      </div>
      <div class="table-wrap">
        <el-table v-loading="loading" :data="changeList" border class="app-table">
          <el-table-column type="index" label="序号" width="60" align="center" />
          <el-table-column label="业务类型" prop="bizType" width="100" align="center">
            <template #default="scope"><dict-tag :options="aps_change_biz" :value="scope.row.bizType" /></template>
          </el-table-column>
          <el-table-column label="业务编号" prop="bizNo" width="170">
            <template #default="scope"><span class="col-mono">{{ scope.row.bizNo }}</span></template>
          </el-table-column>
          <el-table-column label="变更类型" prop="changeType" width="100" align="center">
            <template #default="scope"><dict-tag :options="aps_change_type" :value="scope.row.changeType" /></template>
          </el-table-column>
          <el-table-column label="变更前" prop="changeBefore" min-width="180" show-overflow-tooltip />
          <el-table-column label="变更后" prop="changeAfter" min-width="180" show-overflow-tooltip />
          <el-table-column label="变更原因" prop="changeReason" min-width="140" show-overflow-tooltip />
          <el-table-column label="变更人" prop="createBy" width="90" align="center" />
          <el-table-column label="变更时间" prop="createTime" width="160" align="center" />
        </el-table>
      </div>
      <pagination v-show="total > 0" :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
    </div>
  </div>
</template>

<script setup name="ApsChange">
import { listChange } from '@/api/aps/index'
import { Search } from '@element-plus/icons-vue'

const { proxy } = getCurrentInstance()
const { aps_change_biz, aps_change_type } = proxy.useDict('aps_change_biz', 'aps_change_type')

const changeList = ref([])
const loading = ref(true)
const showSearch = ref(true)
const total = ref(0)

const columns = ref({})
const data = reactive({
  queryParams: { pageNum: 1, pageSize: 10, bizNo: undefined, bizType: undefined, changeType: undefined, params: {} }
})
const { queryParams } = toRefs(data)

function getList() {
  loading.value = true
  listChange(queryParams.value).then(response => {
    changeList.value = response.rows
    total.value = response.total
    loading.value = false
  })
}

function handleQuery() { queryParams.value.pageNum = 1; getList() }

getList()
</script>

<style src="@/composables/mms-list-styles.scss" lang="scss" scoped></style>
<style scoped>
@import '../aps-page.css';
</style>
