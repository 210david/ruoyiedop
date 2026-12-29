<template>
  <div class="app-container aps-page">
    <!-- 统计卡片区 -->
    <el-row :gutter="8" class="stat-row">
      <el-col :span="4" v-for="card in statCards" :key="card.label">
        <div class="surface stat-card">
          <div class="stat-label">{{ card.label }}</div>
          <div class="stat-value" :style="{ color: card.color }">{{ card.value }}</div>
        </div>
      </el-col>
    </el-row>

    <!-- 筛选区 -->
    <div class="surface filter-card">
      <div class="filter-head">
        <div class="filter-title"><span class="glyph"></span> 计划进度（订单/计划维度）</div>
      </div>
      <div class="filter-bar">
        <div class="field"><div class="control">
            <el-input v-model="query.planNo" placeholder="计划编号" clearable @keyup.enter="loadBoard">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field"><div class="control">
            <el-input v-model="query.orderNo" placeholder="订单号" clearable @keyup.enter="loadBoard">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field"><div class="control">
            <el-select v-model="query.isExport" placeholder="订单类型" clearable style="width: 100%" @change="loadBoard">
              <el-option label="出口订单" value="1" /><el-option label="国内订单" value="0" />
            </el-select>
          </div>
        </div>
        <div class="field"><div class="control">
            <el-button type="primary" icon="Search" @click="loadBoard" style="width:100%">查询</el-button>
          </div>
        </div>
      </div>
    </div>

    <!-- 计划进度表 -->
    <div class="surface">
      <div class="table-wrap">
        <el-table v-loading="loading" :data="planRows" border class="app-table">
          <el-table-column type="index" label="序号" width="60" align="center" />
          <el-table-column label="计划编号" prop="plan_no" width="170">
            <template #default="scope"><span class="col-mono">{{ scope.row.plan_no }}</span></template>
          </el-table-column>
          <el-table-column label="订单号" prop="order_no" width="150">
            <template #default="scope"><span class="col-mono">{{ scope.row.order_no || '-' }}</span><el-tag v-if="scope.row.is_export === '1'" size="small" type="warning" style="margin-left:4px">出口</el-tag></template>
          </el-table-column>
          <el-table-column label="产品" min-width="160" show-overflow-tooltip>
            <template #default="scope">{{ scope.row.product_name }}（{{ scope.row.product_code }}）</template>
          </el-table-column>
          <el-table-column label="计划数量" prop="plan_qty" width="95" align="right" />
          <el-table-column label="工单数" prop="woCount" width="80" align="center" />
          <el-table-column label="已完成" prop="finishQty" width="95" align="right" />
          <el-table-column label="完成进度" width="200">
            <template #default="scope">
              <div class="progress-cell">
                <el-progress :percentage="Number(scope.row.progressRate) || 0" :stroke-width="8" :show-text="false" />
                <span class="progress-num">{{ scope.row.progressRate }}%</span>
              </div>
            </template>
          </el-table-column>
          <el-table-column label="计划完工" width="110" align="center">
            <template #default="scope">{{ (scope.row.plan_finish || '-').substring(0, 10) }}</template>
          </el-table-column>
          <el-table-column label="计划状态" width="100" align="center">
            <template #default="scope">
              <span class="badge" :class="planBadge(scope.row.plan_status)"><span class="dot"></span>{{ planStatusLabel(scope.row.plan_status) }}</span>
            </template>
          </el-table-column>
        </el-table>
      </div>
    </div>
  </div>
</template>

<script setup name="ApsBoard">
import { boardOverview, planProgress } from '@/api/aps/index'
import { Search } from '@element-plus/icons-vue'

const { proxy } = getCurrentInstance()
const { aps_plan_status } = proxy.useDict('aps_plan_status')

const loading = ref(false)
const overview = ref({})
const planRows = ref([])
const query = ref({ planNo: undefined, orderNo: undefined, isExport: undefined })

const statCards = computed(() => [
  { label: '待排产需求', value: overview.value.pendingDemandCount ?? 0, color: 'var(--amber-700)' },
  { label: '工单总数', value: overview.value.woTotal ?? 0, color: 'var(--ink-900)' },
  { label: '执行中', value: overview.value.woStatusCount?.['1'] ?? 0, color: 'var(--amber-700)' },
  { label: '已完成', value: overview.value.woStatusCount?.['2'] ?? 0, color: 'var(--green-700)' },
  { label: '逾期未完', value: overview.value.woOverdue ?? 0, color: 'var(--red-700)' },
  { label: '累计完成/计划', value: `${overview.value.woFinishQty ?? 0} / ${overview.value.woPlanQty ?? 0}`, color: 'var(--blue-700)' }
])

function planStatusLabel(v) { const item = aps_plan_status.value.find(d => d.value == v); return item ? item.label : '-' }
function planBadge(v) { const item = aps_plan_status.value.find(d => d.value == v); const map = { 'info': 'gray', 'success': 'green', 'danger': 'red', 'warning': 'amber', 'primary': 'blue' }; return map[item ? item.listClass : ''] || 'gray' }

function loadBoard() {
  loading.value = true
  boardOverview().then(res => { overview.value = res.data || {} }).finally(() => { loading.value = false })
  planProgress(query.value).then(res => { planRows.value = res.data || [] })
}

loadBoard()
</script>

<style src="@/composables/mms-list-styles.scss" lang="scss" scoped></style>
<style scoped>
@import '../aps-page.css';
.stat-row { margin-bottom: 2px; }
.stat-card { padding: 14px 18px; }
.stat-label { font-size: 13px; color: var(--ink-500); margin-bottom: 6px; }
.stat-value { font-size: 22px; font-weight: 700; font-feature-settings: "tnum" 1; }
</style>
