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
    <el-dialog v-model="logOpen" title="价格变更日志" width="880px" append-to-body>
      <div class="log-context" v-if="logFilter.customerName || logFilter.materialName">
        <el-tag v-if="logFilter.customerName" size="small" effect="plain" type="primary">{{ logFilter.customerName }}</el-tag>
        <el-tag v-if="logFilter.materialName" size="small" effect="plain">{{ logFilter.materialName }}</el-tag>
      </div>
      <div class="pg-tipbar" style="margin-bottom:10px;">
        <el-input v-model="logQuery.orderNo" placeholder="单据编号" clearable style="width:170px" @keyup.enter="loadLogs" @clear="loadLogs" />
        <el-select v-model="logQuery.changeType" placeholder="全部类型" clearable style="width:130px" @change="loadLogs">
          <el-option label="手工维护" value="manual" />
          <el-option label="开单回写" value="order_writeback" />
        </el-select>
        <el-button type="primary" size="small" @click="loadLogs">查询</el-button>
      </div>
      <el-table v-loading="logLoading" :data="logList" border stripe max-height="420" size="small">
        <el-table-column type="index" label="#" width="50" align="center" />
        <el-table-column prop="customerName" label="客户" min-width="140" show-overflow-tooltip />
        <el-table-column prop="materialName" label="商品" min-width="150" show-overflow-tooltip />
        <el-table-column label="原价" width="85" align="right">
          <template #default="scope"><span v-if="scope.row.oldPrice != null">{{ scope.row.oldPrice }}</span><span v-else style="color:#c0c4cc">新增</span></template>
        </el-table-column>
        <el-table-column label="新价" width="85" align="right">
          <template #default="scope"><span style="color:#1f4e79;font-weight:bold;">{{ scope.row.newPrice }}</span></template>
        </el-table-column>
        <el-table-column label="变更类型" width="95" align="center">
          <template #default="scope">
            <el-tag v-if="scope.row.changeType === 'manual'" size="small" type="info">手工维护</el-tag>
            <el-tag v-else-if="scope.row.changeType === 'order_writeback'" size="small" type="warning">开单回写</el-tag>
            <el-tag v-else size="small">{{ scope.row.changeType }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="orderNo" label="关联单据" width="125" show-overflow-tooltip>
          <template #default="scope">{{ scope.row.orderNo || '—' }}</template>
        </el-table-column>
        <el-table-column prop="createBy" label="操作人" width="95" show-overflow-tooltip />
        <el-table-column prop="createTime" label="变更时间" width="155" align="center">
          <template #default="scope">{{ parseTime(scope.row.createTime) }}</template>
        </el-table-column>
      </el-table>
      <template #footer>
        <el-button @click="logOpen = false">关 闭</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup name="CustomerPricePanel">
import { listPriceLog } from '@/api/mk/customerPrice'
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
.pg-tipbar { display: flex; align-items: center; gap: 12px; margin-bottom: 10px; }
.log-context { display: flex; align-items: center; gap: 8px; margin-bottom: 10px; }
</style>
