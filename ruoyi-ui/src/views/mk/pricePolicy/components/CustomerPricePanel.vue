<template>
  <!-- 客户价格工具组件（无可见列表）：价格政策页提供 Excel 导入 / 单条价格变更日志两个弹窗，
       由父页面通过 ref 调用 openImport / openLog 打开；列表能力已融合进价格政策主表格 -->
  <div class="customer-price-tools">
    <!-- ===== Excel 导入对话框 ===== -->
    <excel-import-dialog
      ref="importRef"
      title="客户商品价格导入"
      action="/mk/customerPrice/importData"
      :tips="importTips"
      :column-labels="{ customerName: '客户名称', materialCode: '商品编码', materialName: '商品名称', defaultPrice: '默认单价', priceLocked: '价格锁定', effectiveDate: '生效日期' }"
      @success="onImportSuccess"
    />

    <!-- ===== 价格变更日志对话框（按单条政策的客户×商品查询价格变动轨迹） ===== -->
    <el-dialog v-model="logOpen" width="1164px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <path d="M3 3v5h5"/><path d="M3.05 13A9 9 0 1 0 6 5.3L3 8"/><path d="M12 7v5l4 2"/>
            </svg>
          </div>
          <span class="rd-detail-header-title">价格变更日志</span>
          <div class="rd-detail-header-sub" v-if="logFilter.customerName || logFilter.materialName">
            <div class="rd-detail-header-divider"></div>
            <span class="rd-detail-header-no" v-if="logFilter.customerName">客户：{{ logFilter.customerName }}</span>
            <div class="rd-detail-header-divider" v-if="logFilter.customerName && logFilter.materialName"></div>
            <span class="rd-detail-header-no" v-if="logFilter.materialName">商品：{{ logFilter.materialName }}</span>
          </div>
        </div>
      </template>

      <!-- 查询条件 -->
      <section class="rd-card log-filter-card">
        <div class="rd-card-body">
          <div class="log-filter-bar">
            <el-input v-model="logQuery.orderNo" placeholder="单据编号" clearable @keyup.enter="loadLogs" @clear="loadLogs">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
            <el-select v-model="logQuery.changeType" placeholder="全部类型" clearable @change="loadLogs">
              <el-option label="手工维护" value="manual" />
              <el-option label="开单回写" value="order_writeback" />
            </el-select>
            <el-button type="primary" icon="Search" @click="loadLogs">查询</el-button>
          </div>
        </div>
      </section>

      <!-- 变更记录 -->
      <section class="rd-card">
        <div class="rd-card-header">
          <div class="rd-card-title">
            <span class="rd-card-icon">
              <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <line x1="8" y1="6" x2="21" y2="6"/><line x1="8" y1="12" x2="21" y2="12"/><line x1="8" y1="18" x2="21" y2="18"/>
                <line x1="3" y1="6" x2="3.01" y2="6"/><line x1="3" y1="12" x2="3.01" y2="12"/><line x1="3" y1="18" x2="3.01" y2="18"/>
              </svg>
            </span>变更记录
          </div>
          <div class="rd-card-actions"><span class="log-count-tip">共 {{ logList.length }} 条</span></div>
        </div>
        <div class="rd-card-body log-table-body">
          <el-table v-loading="logLoading" :data="logList" border class="app-table" max-height="400">
            <el-table-column type="index" label="#" width="56" align="center" />
            <el-table-column prop="customerName" label="客户" min-width="150" show-overflow-tooltip />
            <el-table-column prop="materialName" label="商品" min-width="160" show-overflow-tooltip />
            <el-table-column label="原价" width="100" align="right">
              <template #default="scope">
                <span v-if="scope.row.oldPrice != null" class="log-price-old">￥{{ formatAmount(scope.row.oldPrice) }}</span>
                <span v-else class="log-price-new-tag">新增</span>
              </template>
            </el-table-column>
            <el-table-column label="新价" width="100" align="right">
              <template #default="scope"><span class="log-price-new">￥{{ formatAmount(scope.row.newPrice) }}</span></template>
            </el-table-column>
            <el-table-column label="变更类型" width="100" align="center">
              <template #default="scope">
                <el-tag v-if="scope.row.changeType === 'manual'" size="small" type="info">手工维护</el-tag>
                <el-tag v-else-if="scope.row.changeType === 'order_writeback'" size="small" type="warning">开单回写</el-tag>
                <el-tag v-else size="small">{{ scope.row.changeType }}</el-tag>
              </template>
            </el-table-column>
            <el-table-column prop="orderNo" label="关联单据" min-width="150" show-overflow-tooltip>
              <template #default="scope"><span class="mono">{{ scope.row.orderNo || '—' }}</span></template>
            </el-table-column>
            <el-table-column prop="createBy" label="操作人" width="100" show-overflow-tooltip />
            <el-table-column prop="createTime" label="变更时间" width="165" align="center">
              <template #default="scope">{{ parseTime(scope.row.createTime) }}</template>
            </el-table-column>
          </el-table>
        </div>
      </section>

      <template #footer>
        <el-button @click="logOpen = false">关 闭</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup name="CustomerPricePanel">
import { listPriceLog } from '@/api/mk/customerPrice'
import { formatAmount } from '@/composables/useDetailCard'
import ExcelImportDialog from '@/components/ExcelImportDialog'

defineProps({ customer: { type: Object, default: null } })
const emit = defineEmits(['saved'])

const importRef = ref(null)
const importTips = [
  'Excel 列：客户名称（必填，与客户档案名称一致）、商品编码（必填，与商品档案编码一致）、默认单价（必填）、生效日期（可选）、价格锁定（可选，填“锁定”或“1”）、备注（可选）。',
  '已存在的客户×商品价格将被更新；商品按编码匹配，客户按名称精确匹配。'
]

/** 导入成功：通知父页面刷新政策列表 */
function onImportSuccess() {
  emit('saved')
}

/** 对外暴露：打开 Excel 导入 / 单条价格日志 */
defineExpose({
  openImport() { importRef.value && importRef.value.open() },
  openLog
})

// ==================== 价格变更日志（单条政策：客户+商品维度） ====================
const logOpen = ref(false)
const logLoading = ref(false)
const logList = ref([])
const logQuery = ref({ orderNo: undefined, changeType: undefined })
const logFilter = ref({ customerId: null, customerName: '', materialId: null, materialName: '' })

/** 打开某条政策的价格变更日志 */
function openLog(row) {
  logFilter.value = {
    customerId: row && row.customerId ? row.customerId : null,
    customerName: row && row.customerName ? row.customerName : '',
    materialId: row && row.materialId ? row.materialId : null,
    materialName: row && row.materialName ? row.materialName : ''
  }
  logQuery.value.orderNo = undefined
  logQuery.value.changeType = undefined
  logOpen.value = true
  loadLogs()
}

function loadLogs() {
  logLoading.value = true
  listPriceLog({
    pageNum: 1,
    pageSize: 200,
    customerId: logFilter.value.customerId || undefined,
    materialId: logFilter.value.materialId || undefined,
    orderNo: logQuery.value.orderNo,
    changeType: logQuery.value.changeType
  }).then(res => {
    logList.value = res.rows || []
    logLoading.value = false
  }).catch(() => { logLoading.value = false })
}
</script>

<style scoped>
/* 查询条件卡片：压缩内边距，与记录卡片保持间距 */
.log-filter-card { margin-bottom: 8px; }
.log-filter-card .rd-card-body { padding: 12px 16px; }
.log-filter-bar { display: flex; align-items: center; gap: 12px; flex-wrap: wrap; }
.log-filter-bar .el-input { width: 220px; }
.log-filter-bar .el-select { width: 160px; }
.log-count-tip { font-size: 13px; color: #6b7280; }
.log-table-body { padding: 12px 16px 16px; }
.log-price-old { color: #6b7280; font-variant-numeric: tabular-nums; }
.log-price-new { color: #dc2626; font-weight: 700; font-variant-numeric: tabular-nums; }
.log-price-new-tag { color: #9ca3af; }
</style>
