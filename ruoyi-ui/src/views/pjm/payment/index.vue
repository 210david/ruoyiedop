<template>
  <div class="app-container pjm-list-page pjm-payment-page">
    <!-- ===== 筛选卡片 ===== -->
    <div class="surface filter-card" v-show="showSearch">
      <div class="filter-head">
        <div class="filter-title"><span class="glyph"></span> 筛选条件</div>
        <a class="adv-link" :class="{ 'is-open': showAdvanced }" @click.prevent="showAdvanced = !showAdvanced">
          <span>{{ showAdvanced ? '收起' : '高级筛选' }}</span>
          <el-icon class="chev"><ArrowDown /></el-icon>
        </a>
      </div>
      <div class="filter-bar">
        <div class="field" style="grid-column: span 2"><div class="control">
            <el-input :model-value="selectedProjectLabel" placeholder="选择项目" readonly style="cursor:pointer" @click="openProjectPicker">
              <template #append><el-button icon="Search" @click.stop="openProjectPicker" /></template>
            </el-input>
          </div>
        </div>
        <div class="field"><div class="control">
            <el-input v-model="queryParams.paymentNo" placeholder="收款单号" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
        <div class="field"><div class="control">
            <el-select v-model="queryParams.receiptType" placeholder="款项类型" clearable @change="handleQuery" style="width:100%">
              <el-option label="工程进度款" value="1" />
              <el-option label="质保金收回" value="2" />
              <el-option label="其他" value="3" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced"><div class="control">
            <el-input v-model="queryParams.periodNo" placeholder="期次" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
        <div class="field" v-show="showAdvanced"><div class="control">
            <el-input v-model="queryParams.payer" placeholder="付款方" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
        <div class="field" v-show="showAdvanced" style="grid-column: span 2"><div class="control">
            <el-date-picker v-model="paymentDateRange" type="daterange" value-format="YYYY-MM-DD" range-separator="至" start-placeholder="收款日期起" end-placeholder="收款日期止" style="width:100%" @change="onPaymentDateRangeChange" />
          </div>
        </div>
      </div>
      <div class="filter-actions">
        <div class="filter-info">
          <el-icon><Filter /></el-icon> 已选 {{ activeFilterCount }} 个条件
        </div>
        <div class="filter-buttons">
          <el-button icon="RefreshLeft" @click="resetQuery">重置</el-button>
          <el-button type="primary" icon="Search" @click="handleQuery">搜索</el-button>
        </div>
      </div>
    </div>

    <!-- ===== 回款汇总 ===== -->
    <div class="surface">
      <div class="status-tabs">
        <div class="tabs-track"><span class="tree-label">项目回款汇总</span></div>
        <span class="badge green" v-if="currentSummary">
          回款比例 {{ payRatio(currentSummary) }}
        </span>
      </div>

      <div class="table-wrap" v-if="!queryParams.projectId">
        <el-table v-loading="summaryLoading" :data="summaryList" border class="app-table" ref="tableRef" @header-dragend="onHeaderDragEnd">
          <el-table-column type="index" label="序号" width="70" align="center" />
          <el-table-column label="项目编号" prop="projectNo" :min-width="colWidth('projectNo', 150)" align="center" resizable>
            <template #default="scope"><span class="col-mono">{{ scope.row.projectNo }}</span></template>
          </el-table-column>
          <el-table-column label="项目名称" prop="projectName" :min-width="colWidth('projectName', 220)" show-overflow-tooltip resizable />
          <el-table-column label="合同总额(元)" :min-width="colWidth('合同总额(元)', 150)" align="right" class-name="col-num" resizable>
            <template #default="scope"><span class="col-amt">{{ money(scope.row.contractAmount) }}</span></template>
          </el-table-column>
          <el-table-column label="实际结算(元)" :min-width="colWidth('实际结算(元)', 150)" align="right" class-name="col-num" resizable>
            <template #default="scope"><span class="col-amt">{{ money(scope.row.settlementAmount) }}</span></template>
          </el-table-column>
          <el-table-column label="质保金额(元)" :min-width="colWidth('质保金额(元)', 150)" align="right" class-name="col-num" resizable>
            <template #default="scope"><span class="col-amt">{{ money(scope.row.warrantyAmount) }}</span></template>
          </el-table-column>
          <el-table-column label="质保金比例" :width="colWidth('质保金比例', 110)" align="center" resizable>
            <template #default="scope">{{ Number(scope.row.warrantyPercent || 0).toFixed(2) }}%</template>
          </el-table-column>
          <el-table-column label="已收工程款(元)" :min-width="colWidth('已收工程款(元)', 150)" align="right" class-name="col-num" resizable>
            <template #default="scope"><span class="col-amt">{{ money(progressReceived(scope.row)) }}</span></template>
          </el-table-column>
          <el-table-column label="已收质保金(元)" :min-width="colWidth('已收质保金(元)', 150)" align="right" class-name="col-num" resizable>
            <template #default="scope"><span class="col-amt">{{ money(warrantyReceived(scope.row)) }}</span></template>
          </el-table-column>
          <el-table-column label="质保金状态" :width="colWidth('质保金状态', 120)" align="center" resizable>
            <template #default="scope">
              <el-tag size="small" :type="warrantyStatusType(scope.row)" effect="light">{{ warrantyStatus(scope.row) }}</el-tag>
            </template>
          </el-table-column>
          <el-table-column label="已开票(元)" :min-width="colWidth('已开票(元)', 150)" align="right" class-name="col-num" resizable>
            <template #default="scope"><span class="col-amt">{{ money(scope.row.invoicedAmount) }}</span></template>
          </el-table-column>
          <el-table-column label="待收工程款(元)" :min-width="colWidth('待收工程款(元)', 150)" align="right" class-name="col-num" resizable>
            <template #default="scope"><span class="col-amt">{{ money(pendingProgress(scope.row)) }}</span></template>
          </el-table-column>
          <el-table-column label="待收质保金(元)" :min-width="colWidth('待收质保金(元)', 150)" align="right" class-name="col-num" resizable>
            <template #default="scope"><span class="col-amt">{{ money(pendingWarranty(scope.row)) }}</span></template>
          </el-table-column>
          <el-table-column label="工程款回款比例" :min-width="colWidth('工程款回款比例', 180)" resizable>
            <template #default="scope">
              <div class="pbar-wrap">
                <div class="pbar">
                  <div class="pbar-fill" :class="{ 'is-done': progressRatioNum(scope.row) >= 100 }" :style="{ width: payRatio(scope.row) }"></div>
                </div>
                <span class="pbar-txt">{{ payRatio(scope.row) }}</span>
              </div>
            </template>
          </el-table-column>
          <el-table-column label="操作" width="120" align="center" fixed="right" class-name="col-action">
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="primary" icon="View" @click="viewProject(scope.row)">明细</el-button>
              </div>
            </template>
          </el-table-column>
        </el-table>
        <pagination v-show="summaryTotal > 0" :total="summaryTotal" v-model:page="summaryQuery.pageNum" v-model:limit="summaryQuery.pageSize" @pagination="loadSummary" />
      </div>

      <!-- 单项目汇总卡片 -->
      <div class="stat-grid" v-else-if="currentSummary">
        <div class="stat-card is-brand">
          <div class="stat-label">合同总额</div>
          <div class="stat-value">¥{{ money(currentSummary.contractAmount) }}</div>
        </div>
        <div class="stat-card">
          <div class="stat-label">实际结算金额</div>
          <div class="stat-value">¥{{ money(currentSummary.settlementAmount) }}</div>
        </div>
        <div class="stat-card">
          <div class="stat-label">合同质保金额</div>
          <div class="stat-value">¥{{ money(currentSummary.warrantyAmount) }}</div>
          <div class="stat-sub">质保金比例 {{ Number(currentSummary.warrantyPercent || 0).toFixed(2) }}%</div>
        </div>
        <div class="stat-card">
          <div class="stat-label">已收工程款</div>
          <div class="stat-value">¥{{ money(progressReceived(currentSummary)) }}</div>
          <div class="stat-sub">工程款回款比例 {{ payRatio(currentSummary) }}</div>
        </div>
        <div class="stat-card">
          <div class="stat-label">待收工程款</div>
          <div class="stat-value">¥{{ money(pendingProgress(currentSummary)) }}</div>
        </div>
        <div class="stat-card">
          <div class="stat-label">已收质保金</div>
          <div class="stat-value">¥{{ money(warrantyReceived(currentSummary)) }}</div>
          <div class="stat-sub">待收质保金 ¥{{ money(pendingWarranty(currentSummary)) }} · {{ warrantyStatus(currentSummary) }}</div>
        </div>
        <div class="stat-card">
          <div class="stat-label">已开票</div>
          <div class="stat-value">¥{{ money(currentSummary.invoicedAmount) }}</div>
        </div>
      </div>
      <el-empty v-else description="该项目暂无回款数据" class="tree-empty" />
    </div>

    <!-- ===== 收款明细 ===== -->
    <div class="surface" v-if="queryParams.projectId">
      <div class="status-tabs">
        <div class="tabs-track"><span class="tree-label">收款明细</span></div>
      </div>

      <div class="toolbar">
        <div class="left">
          <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['pjm:payment:add']">登记回款</el-button>
          <button type="button" class="btn-soft is-outline" :disabled="single" @click="handleEdit()" v-hasPermi="['pjm:payment:edit']">
            <el-icon><Edit /></el-icon> 修改
          </button>
          <button type="button" class="btn-soft is-danger-outline" :disabled="multiple" @click="handleDelete()" v-hasPermi="['pjm:payment:remove']">
            <el-icon><Delete /></el-icon> 删除
          </button>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="pjm_payment_columns" />
        </div>
      </div>

      <div class="table-wrap">
        <el-table ref="tableRef" v-loading="loading" :data="paymentList" border class="app-table"
                  @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd">
          <el-table-column type="selection" width="55" align="center" />
          <el-table-column type="index" label="序号" key="序号" :width="colWidth('序号', 70)" resizable align="center" />
          <el-table-column label="收款单号" prop="paymentNo" key="paymentNo" :width="colWidth('paymentNo', 170)" resizable v-if="columns.paymentNo.visible">
            <template #default="scope"><span class="col-mono">{{ scope.row.paymentNo }}</span></template>
          </el-table-column>
          <el-table-column label="期次" prop="periodNo" key="periodNo" :width="colWidth('periodNo', 80)" resizable align="center" v-if="columns.periodNo.visible">
            <template #default="scope">{{ scope.row.periodNo ? '第' + scope.row.periodNo + '期' : '-' }}</template>
          </el-table-column>
          <el-table-column label="款项类型" prop="receiptType" key="receiptType" :width="colWidth('receiptType', 120)" resizable align="center" v-if="columns.receiptType.visible">
            <template #default="scope">
              <el-tag size="small" :type="receiptTypeTag(scope.row.receiptType)" effect="light">{{ receiptTypeLabel(scope.row.receiptType) }}</el-tag>
            </template>
          </el-table-column>
          <el-table-column label="收款金额(元)" prop="amount" key="amount" :width="colWidth('amount', 140)" resizable align="right" class-name="col-num" v-if="columns.amount.visible">
            <template #default="scope"><span class="col-amt">{{ money(scope.row.amount) }}</span></template>
          </el-table-column>
          <el-table-column label="收款日期" prop="paymentDate" key="paymentDate" :width="colWidth('paymentDate', 120)" resizable align="center" v-if="columns.paymentDate.visible">
            <template #default="scope">{{ scope.row.paymentDate || '-' }}</template>
          </el-table-column>
          <el-table-column label="付款方" prop="payer" key="payer" :min-width="colWidth('payer', 160)" resizable show-overflow-tooltip v-if="columns.payer.visible">
            <template #default="scope">{{ scope.row.payer || '-' }}</template>
          </el-table-column>
          <el-table-column label="备注" prop="remark" key="remark" :min-width="colWidth('remark', 160)" resizable show-overflow-tooltip v-if="columns.remark.visible">
            <template #default="scope">{{ scope.row.remark || '-' }}</template>
          </el-table-column>
          <el-table-column label="操作" width="160" align="center" fixed="right" class-name="col-action">
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="primary" icon="View" @click="handleDetail(scope.row)" v-hasPermi="['pjm:payment:query']">详情</el-button>
                <el-button link type="primary" icon="Edit" @click="handleEdit(scope.row)" v-hasPermi="['pjm:payment:edit']">修改</el-button>
                <el-button link type="danger" icon="Delete" @click="handleDelete(scope.row)" v-hasPermi="['pjm:payment:remove']">删除</el-button>
              </div>
            </template>
          </el-table-column>
        </el-table>
      </div>
      <pagination v-show="total > 0" :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
    </div>

    <!-- ===== 新增/修改弹框 ===== -->
    <el-dialog v-model="open" width="640px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><el-icon :size="18"><Money /></el-icon></div>
          <span class="rd-detail-header-title">{{ title }}</span>
        </div>
      </template>
      <el-form ref="paymentRef" :model="form" :rules="rules" label-width="100px">
        <div class="rd-page">
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('c1')">
              <div class="rd-card-title">
                <span class="rd-card-icon"><el-icon><Tickets /></el-icon></span>收款信息
              </div>
              <button type="button" class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c1 }">
                <el-icon><ArrowDown /></el-icon>
              </button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.c1">
              <el-row :gutter="20">
                <el-col :span="24">
                  <el-form-item label="所属项目" prop="projectId">
                    <el-input :model-value="formProjectLabel" readonly placeholder="从项目进入自动带入" />
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="期次">
                    <el-input-number v-model="form.periodNo" :min="1" :max="99" controls-position="right" style="width:100%" />
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="款项类型" prop="receiptType">
                    <el-select v-model="form.receiptType" style="width:100%">
                      <el-option label="工程进度款" value="1" />
                      <el-option label="质保金收回" value="2" />
                      <el-option label="其他" value="3" />
                    </el-select>
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="收款金额" prop="amount">
                    <el-input-number v-model="form.amount" :min="0.01" :precision="2" controls-position="right" style="width:100%" />
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="收款日期" prop="paymentDate">
                    <el-date-picker v-model="form.paymentDate" type="date" value-format="YYYY-MM-DD" style="width:100%" />
                  </el-form-item>
                </el-col>
                <el-col :span="24">
                  <el-form-item label="付款方">
                    <el-input v-model="form.payer" placeholder="付款单位名称（默认为业主单位）" />
                  </el-form-item>
                </el-col>
              </el-row>
            </div>
          </section>

          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('c2')">
              <div class="rd-card-title">
                <span class="rd-card-icon"><el-icon><Document /></el-icon></span>其他信息
              </div>
              <button type="button" class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c2 }">
                <el-icon><ArrowDown /></el-icon>
              </button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.c2">
              <el-row :gutter="20">
                <el-col :span="24">
                  <el-form-item label="备注">
                    <el-input v-model="form.remark" type="textarea" :rows="2" placeholder="凭证号、付款说明等" />
                  </el-form-item>
                </el-col>
              </el-row>
            </div>
          </section>

          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('c3')">
              <div class="rd-card-title">
                <span class="rd-card-icon"><el-icon><Paperclip /></el-icon></span>回款凭证
              </div>
              <button type="button" class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c3 }">
                <el-icon><ArrowDown /></el-icon>
              </button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.c3">
              <el-form-item label="回款凭证">
                <UploadFile
                  :model-value="form.voucherUrls"
                  @update:model-value="v => form.voucherUrls = v"
                  :limit="5" :fileSize="50"
                  :fileType="['pdf', 'jpg', 'jpeg', 'png', 'zip', 'rar', 'doc', 'docx']" />
              </el-form-item>
            </div>
          </section>
        </div>
      </el-form>
      <template #footer>
        <el-button @click="open = false">取 消</el-button>
        <el-button type="primary" @click="submitForm">确 定</el-button>
      </template>
    </el-dialog>

    <!-- 回款详情弹窗（规范第十节：只读布局） -->
    <el-dialog v-model="detailOpen" width="880px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><el-icon :size="18"><Money /></el-icon></div>
          <span class="rd-detail-header-title">回款详情</span>
          <div class="rd-detail-header-sub" v-if="detailData.paymentNo">
            <span class="rd-detail-header-divider"></span>
            <span class="rd-detail-header-no">{{ detailData.paymentNo }}</span>
          </div>
        </div>
      </template>
      <div class="rd-page">
        <section class="rd-card">
          <div class="rd-card-header">
            <div class="rd-card-title"><span class="rd-card-icon"><el-icon><Tickets /></el-icon></span>收款信息</div>
          </div>
          <div class="rd-card-body" style="display:block">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">所属项目</span><div class="rd-value">{{ detailData.projectNo || '-' }} {{ detailData.projectName || '' }}</div></div>
              <div class="rd-item"><span class="rd-label">收款单号</span><div class="rd-value">{{ detailData.paymentNo || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">期次</span><div class="rd-value">{{ detailData.periodNo ? '第' + detailData.periodNo + '期' : '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">收款金额</span><div class="rd-value rd-amount">{{ detailData.amount != null ? '¥' + money(detailData.amount) : '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">收款日期</span><div class="rd-value">{{ detailData.paymentDate || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">付款方</span><div class="rd-value">{{ detailData.payer || '-' }}</div></div>
            </div>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header">
            <div class="rd-card-title"><span class="rd-card-icon"><el-icon><Money /></el-icon></span>项目金额信息</div>
          </div>
          <div class="rd-card-body" style="display:block">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">实际结算金额</span><div class="rd-value rd-amount">{{ detailData.settlementAmount != null ? '¥' + money(detailData.settlementAmount) : '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">合同质保金额</span><div class="rd-value rd-amount">{{ detailData.warrantyAmount != null ? '¥' + money(detailData.warrantyAmount) : '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">质保金比例</span><div class="rd-value">{{ detailData.warrantyPercent != null ? Number(detailData.warrantyPercent).toFixed(2) + '%' : '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">质保到期日</span><div class="rd-value">{{ detailData.warrantyEndDate || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">质保金状态</span><div class="rd-value">{{ warrantyStatus(currentSummary || {}) }}</div></div>
            </div>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header">
            <div class="rd-card-title"><span class="rd-card-icon"><el-icon><Document /></el-icon></span>其他信息</div>
          </div>
          <div class="rd-card-body" style="display:block">
            <div class="rd-grid">
              <div class="rd-item rd-item--full"><span class="rd-label">备注</span><div class="rd-value">{{ detailData.remark || '-' }}</div></div>
            </div>
          </div>
        </section>
        <section class="rd-card" v-if="voucherList.length > 0">
          <div class="rd-card-header">
            <div class="rd-card-title"><span class="rd-card-icon"><el-icon><Paperclip /></el-icon></span>回款凭证</div>
          </div>
          <div class="rd-card-body" style="display:block">
            <div class="rd-grid">
              <div class="rd-item" v-for="(url, i) in voucherList" :key="i">
                <span class="rd-label">凭证{{ i + 1 }}</span>
                <div class="rd-value"><el-link type="primary" underline="never" @click="previewVoucher(url)">点击预览</el-link></div>
              </div>
            </div>
          </div>
        </section>
      </div>
      <template #footer>
        <el-button @click="detailOpen = false">关 闭</el-button>
      </template>
    </el-dialog>

    <!-- 附件预览（全站统一 FilePreview 组件） -->
    <file-preview ref="detailFilePreviewRef" />
    <ProjectPicker ref="projectPickerRef" @confirm="onProjectPickerConfirm" />
  </div>
</template>

<script setup name="PjmPayment">
import { ref, reactive, computed, onMounted } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { listPayment, summaryPayment, getPayment, addPayment, updatePayment, delPayment } from '@/api/pjm/payment'
import { listProject } from '@/api/pjm/project'
import { useColumnResize } from '@/composables/useColumnResize'
import { useDetailCard } from '@/composables/useDetailCard'
import ProjectPicker from '@/components/ProjectPicker/index.vue'
import UploadFile from '@/components/FileUpload/index.vue'

const { collapsedCards, toggleCard } = useDetailCard(['c1', 'c2', 'c3'])
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('pjm_payment_index')

const loading = ref(false)
const summaryLoading = ref(false)
const paymentList = ref([])
const summaryList = ref([])
const total = ref(0)
const summaryTotal = ref(0)
const projectOptions = ref([])
const open = ref(false)
const title = ref('')
const paymentRef = ref()
const showSearch = ref(true)
const showAdvanced = ref(false)
const ids = ref([])
const single = ref(true)
const multiple = ref(true)
const currentSummary = ref(null)

const columns = ref({
  paymentNo: { label: '收款单号', visible: true },
  periodNo: { label: '期次', visible: true },
  receiptType: { label: '款项类型', visible: true },
  amount: { label: '收款金额(元)', visible: true },
  paymentDate: { label: '收款日期', visible: true },
  payer: { label: '付款方', visible: true },
  remark: { label: '备注', visible: true }
})

const queryParams = reactive({ pageNum: 1, pageSize: 10, projectId: null, paymentNo: null, receiptType: null, periodNo: null, payer: null, params: { beginPaymentDate: '', endPaymentDate: '' } })
const paymentDateRange = ref([])
const projectPickerRef = ref()
const selectedProjectLabel = computed(() => {
  const p = projectOptions.value.find(x => String(x.projectId) === String(queryParams.projectId))
  return p ? p.projectNo + ' ' + p.projectName : ''
})
function openProjectPicker() { projectPickerRef.value?.open(queryParams.projectId) }
function onProjectPickerConfirm(p) {
  if (!p || !p.projectId) return
  if (!projectOptions.value.some(x => String(x.projectId) === String(p.projectId))) projectOptions.value.push(p)
  queryParams.projectId = p.projectId
  onProjectChange()
}
const summaryQuery = reactive({ pageNum: 1, pageSize: 10 })
const form = ref({})
const formProjectLabel = computed(() => {
  const p = projectOptions.value.find(x => String(x.projectId) === String(form.value.projectId))
  return p ? p.projectNo + ' ' + p.projectName : ''
})
const rules = {
  projectId: [{ required: true, message: '请选择项目', trigger: 'change' }],
  receiptType: [{ required: true, message: '请选择款项类型', trigger: 'change' }],
  amount: [{ required: true, message: '请输入收款金额', trigger: 'blur' }],
  paymentDate: [{ required: true, message: '请选择收款日期', trigger: 'change' }]
}

const activeFilterCount = computed(() => {
  let count = 0
  if (queryParams.projectId) count++
  if (queryParams.paymentNo) count++
  if (queryParams.receiptType) count++
  if (queryParams.periodNo) count++
  if (queryParams.payer) count++
  if (paymentDateRange.value && paymentDateRange.value.length) count++
  return count
})

function onPaymentDateRangeChange(range) {
  queryParams.params.beginPaymentDate = (range && range[0]) || ''
  queryParams.params.endPaymentDate = (range && range[1]) || ''
}

function money(v) {
  if (v == null) return '0.00'
  return Number(v).toLocaleString('zh-CN', { minimumFractionDigits: 2, maximumFractionDigits: 2 })
}

/** 已收工程进度款 / 已收质保金 */
function progressReceived(row) { return Number(row?.progressReceivedAmount || 0) }
function warrantyReceived(row) { return Number(row?.warrantyReceivedAmount || 0) }

/** 工程款应收基数：优先实际结算金额，无结算时用合同总额，再扣除质保金 */
function receivableProgress(row) {
  const settlement = Number(row?.settlementAmount || 0)
  const contract = Number(row?.contractAmount || 0)
  const warranty = Number(row?.warrantyAmount || 0)
  return Math.max((settlement > 0 ? settlement : contract) - warranty, 0)
}
function pendingProgress(row) { return Math.max(receivableProgress(row) - progressReceived(row), 0) }
function pendingWarranty(row) { return Math.max(Number(row?.warrantyAmount || 0) - warrantyReceived(row), 0) }

/** 工程款回款比例（不含质保金） */
function progressRatioNum(row) {
  const base = receivableProgress(row)
  if (!base) return 0
  return Math.min(progressReceived(row) / base * 100, 100)
}
function payRatio(row) { return progressRatioNum(row).toFixed(1) + '%' }

function receiptTypeLabel(v) {
  return { '1': '工程进度款', '2': '质保金收回', '3': '其他' }[v] || '工程进度款'
}
function receiptTypeTag(v) {
  return { '1': 'primary', '2': 'warning', '3': 'info' }[v] || 'primary'
}

/** 质保金状态：未到期 / 到期可收回 / 部分收回 / 已收回 */
function warrantyStatus(row) {
  const due = Number(row?.warrantyAmount || 0)
  if (due <= 0) return '-'
  const received = warrantyReceived(row)
  if (received >= due) return '已收回'
  const end = row?.warrantyEndDate
  const today = new Date().toISOString().slice(0, 10)
  if (end && end > today) return received > 0 ? '部分收回' : '未到期'
  return received > 0 ? '部分收回' : '到期可收回'
}
function warrantyStatusType(row) {
  const status = warrantyStatus(row)
  if (status === '已收回') return 'success'
  if (status === '到期可收回') return 'danger'
  if (status === '部分收回') return 'warning'
  return 'info'
}

function loadProjects() {
  listProject({ pageNum: 1, pageSize: 200 }).then(res => { projectOptions.value = res.rows || [] })
}

/** 汇总：无项目时列表视图；有项目时取单项目汇总 */
function loadSummary() {
  summaryLoading.value = true
  const q = queryParams.projectId
    ? { projectId: queryParams.projectId, pageNum: 1, pageSize: 1 }
    : summaryQuery
  summaryPayment(q).then(res => {
    if (queryParams.projectId) {
      currentSummary.value = (res.rows || [])[0] || null
    } else {
      summaryList.value = res.rows || []
      summaryTotal.value = res.total || 0
    }
    summaryLoading.value = false
  }).catch(() => { summaryLoading.value = false })
}

function getList() {
  if (!queryParams.projectId) { paymentList.value = []; total.value = 0; return }
  loading.value = true
  listPayment(queryParams).then(res => {
    paymentList.value = res.rows || []
    total.value = res.total || 0
    loading.value = false
    applySavedWidths()
  }).catch(() => { loading.value = false })
}

function onProjectChange() {
  queryParams.pageNum = 1
  currentSummary.value = null
  loadSummary()
  getList()
}

function viewProject(row) {
  queryParams.projectId = row.projectId
  queryParams.pageNum = 1
  loadSummary()
  getList()
}

function handleQuery() {
  queryParams.pageNum = 1
  getList()
}

function resetQuery() {
  queryParams.projectId = null
  queryParams.paymentNo = null
  queryParams.receiptType = null
  queryParams.periodNo = null
  queryParams.payer = null
  paymentDateRange.value = []
  queryParams.params.beginPaymentDate = ''
  queryParams.params.endPaymentDate = ''
  currentSummary.value = null
  paymentList.value = []
  total.value = 0
  loadSummary()
}

function handleSelectionChange(selection) {
  ids.value = selection.map(item => item.paymentId)
  single.value = selection.length !== 1
  multiple.value = !selection.length
}

function reset() {
  const proj = projectOptions.value.find(p => p.projectId === queryParams.projectId)
  form.value = {
    paymentId: null, projectId: queryParams.projectId, periodNo: null,
    receiptType: queryParams.receiptType || '1',
    amount: null, paymentDate: new Date().toISOString().slice(0, 10),
    payer: proj?.ownerUnit || proj?.customer || null, remark: null, voucherUrls: null
  }
}

function handleAdd() {
  reset()
  title.value = '登记回款'
  open.value = true
}

function handleEdit(row) {
  const paymentId = row?.paymentId || ids.value[0]
  getPayment(paymentId).then(res => {
    form.value = res.data
    title.value = '修改收款记录'
    open.value = true
  })
}

function submitForm() {
  paymentRef.value.validate(valid => {
    if (!valid) return
    const action = form.value.paymentId ? updatePayment(form.value) : addPayment(form.value)
    action.then(() => {
      ElMessage.success(form.value.paymentId ? '修改成功' : '登记成功')
      open.value = false
      getList()
      loadSummary()
    })
  })
}

function handleDelete(row) {
  const paymentIds = row?.paymentId ? [row.paymentId] : ids.value
  ElMessageBox.confirm('确认删除该收款记录吗？', '提示', { type: 'warning' }).then(() => {
    delPayment(paymentIds.join(',')).then(() => {
      ElMessage.success('删除成功')
      getList()
      loadSummary()
    })
  }).catch(() => {})
}

/** 回款详情弹窗（规范第十节：只读布局） */
const detailOpen = ref(false)
const detailData = ref({})
const detailFilePreviewRef = ref(null)
const voucherList = computed(() => String(detailData.value.voucherUrls || '').split(',').map(u => u.trim()).filter(Boolean))

function handleDetail(row) {
  getPayment(row.paymentId).then(res => {
    detailData.value = res.data || {}
    detailOpen.value = true
  })
}

function previewVoucher(url) {
  detailFilePreviewRef.value?.open(url, url.split('/').pop() || '回款凭证')
}

onMounted(() => {
  loadProjects()
  loadSummary()
})
</script>

<style scoped>
.pjm-payment-page .tree-empty { padding: 24px 0; }
</style>
