<!-- 采购付款管理：应付信息 + 实际付款登记（样式对齐营销收款管理） -->
<template>
  <div class="app-container pms-payment-page">
    <!-- 应付统计卡片 -->
    <div class="stat-row" v-if="stats">
      <div class="stat-card">
        <div class="stat-label">订单金额</div>
        <div class="stat-value">{{ formatMoney(stats.totalOrderAmount) }}</div>
        <div class="stat-sub">采购订单签约总额</div>
      </div>
      <div class="stat-card">
        <div class="stat-label">应付净额</div>
        <div class="stat-value">{{ formatMoney(stats.totalNetPayable) }}</div>
        <div class="stat-sub">订单金额 - 退货冲减</div>
      </div>
      <div class="stat-card stat-success">
        <div class="stat-label">已付金额</div>
        <div class="stat-value">{{ formatMoney(stats.totalActualAmount) }}</div>
      </div>
      <div class="stat-card stat-warning">
        <div class="stat-label">未付金额</div>
        <div class="stat-value">{{ formatMoney(stats.totalUnpaidAmount) }}</div>
      </div>
      <div class="stat-card">
        <div class="stat-label">付款率</div>
        <div class="stat-value">{{ paymentRate }}%</div>
        <div class="stat-sub">已付 / 净应付</div>
      </div>
      <div class="stat-card stat-success">
        <div class="stat-label">退货冲减</div>
        <div class="stat-value stat-value--minus">-{{ formatMoney(stats.totalReturnAmount) }}</div>
        <div class="stat-sub">已审批退货冲减</div>
      </div>
      <div class="stat-card stat-danger" v-if="Number(stats.totalRefundPending || 0) > 0">
        <div class="stat-label">多付待退</div>
        <div class="stat-value">{{ formatMoney(stats.totalRefundPending) }}</div>
        <div class="stat-sub">已付超出净应付，供应商应退</div>
      </div>
    </div>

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
        <div class="field">
          <div class="control">
            <el-input v-model="queryParams.orderNo" placeholder="采购单号" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <div class="control">
            <el-input v-model="queryParams.supplierName" placeholder="供应商" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <div class="control is-select">
            <el-select v-model="queryParams.paymentStatus" placeholder="付款状态" clearable @change="handleQuery">
              <template #prefix><el-icon><Filter /></el-icon></template>
              <el-option v-for="d in pms_payment_status" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field">
          <div class="control is-select">
            <el-select v-model="queryParams.overdueFlag" placeholder="逾期" clearable @change="handleQuery">
              <template #prefix><el-icon><Filter /></el-icon></template>
              <el-option label="未逾期" value="0" />
              <el-option label="已逾期" value="1" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <div class="control is-select">
            <el-select v-model="queryParams.paymentMethod" placeholder="付款方式" clearable @change="handleQuery">
              <template #prefix><el-icon><Filter /></el-icon></template>
              <el-option v-for="d in marketing_payment_method" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <div class="control">
            <el-date-picker v-model="dateRange" type="daterange" range-separator="-" start-placeholder="应付日期起" end-placeholder="应付日期止" value-format="YYYY-MM-DD" style="width: 100%" />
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

    <!-- ===== 列表区域 ===== -->
    <div class="surface">
      <!-- 状态页签 + 业务说明 -->
      <div class="status-tabs">
        <div class="tabs-track">
          <button class="status-tab" :class="{ 'is-active': activeStatusTab === 'all' }" @click="handleStatusTabClick('all')">
            <span class="dot"></span><span>全部</span><span class="count">{{ statusCounts.all }}</span>
          </button>
          <button v-for="s in statusTabList" :key="s.value"
            class="status-tab"
            :class="[statusTabClass(s.value), { 'is-active': activeStatusTab === s.value }]"
            @click="handleStatusTabClick(s.value)">
            <span class="dot"></span><span>{{ s.label }}</span><span class="count">{{ statusCounts[s.value] || 0 }}</span>
          </button>
        </div>
        <button class="tip-pill" @click="showStatusHelp = true">
          <el-icon><WarningFilled /></el-icon>
          <span>业务操作说明</span>
        </button>
      </div>

      <!-- 工具栏 -->
      <div class="toolbar">
        <div class="left">
          <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['pms:payment:add']">新增应付</el-button>
          <button type="button" class="btn-soft is-danger-outline" :disabled="multiple" @click="handleDelete" v-hasPermi="['pms:payment:remove']">
            <el-icon><Delete /></el-icon> 删除
          </button>
          <div class="toolbar-divider"></div>
          <button type="button" class="btn-soft is-outline" @click="handleExport" v-hasPermi="['pms:payment:export']">
            <el-icon><Download /></el-icon> 导出
          </button>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="pms_payment_columns" />
        </div>
      </div>

      <!-- 应付列表 -->
      <div class="table-wrap">
        <el-table ref="tableRef" v-loading="loading" :data="list" border @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd" class="app-table">
          <el-table-column type="selection" width="55" align="center" />
          <el-table-column type="index" label="序号" key="序号" :width="colWidth('序号', 70)" align="center" resizable />
          <el-table-column label="采购单号" prop="orderNo" key="orderNo" :width="colWidth('orderNo', 160)" resizable v-if="columns.orderNo.visible">
            <template #default="scope"><span class="col-mono">{{ scope.row.orderNo }}</span></template>
          </el-table-column>
          <el-table-column label="合同编号" prop="contractNo" key="contractNo" :width="colWidth('contractNo', 150)" resizable v-if="columns.contractNo.visible">
            <template #default="scope"><span class="col-mono">{{ scope.row.contractNo || '-' }}</span></template>
          </el-table-column>
          <el-table-column label="供应商" prop="supplierName" key="supplierName" :min-width="colWidth('supplierName', 180)" resizable show-overflow-tooltip v-if="columns.supplierName.visible" />
          <el-table-column label="商品明细" prop="productDetail" key="productDetail" :min-width="colWidth('productDetail', 200)" resizable show-overflow-tooltip v-if="columns.productDetail.visible" />
          <el-table-column label="订单金额" prop="orderAmount" key="orderAmount" :width="colWidth('orderAmount', 130)" resizable align="right" class-name="col-num" v-if="columns.orderAmount.visible">
            <template #default="scope"><span class="rd-amount">{{ formatMoney(scope.row.orderAmount ?? scope.row.planAmount) }}</span></template>
          </el-table-column>
          <el-table-column label="退货冲减" prop="returnAmount" key="returnAmount" :width="colWidth('returnAmount', 110)" resizable align="right" class-name="col-num" v-if="columns.returnAmount.visible">
            <template #default="scope">
              <span v-if="Number(scope.row.returnAmount || 0) > 0" class="rd-amount" style="color:#059669">-{{ formatMoney(scope.row.returnAmount) }}</span>
              <span v-else style="color: var(--ink-400)">-</span>
            </template>
          </el-table-column>
          <el-table-column label="应付净额" prop="netPayable" key="netPayable" :width="colWidth('netPayable', 120)" resizable align="right" class-name="col-num" v-if="columns.netPayable.visible">
            <template #default="scope"><span class="rd-amount">{{ formatMoney(netPayableOf(scope.row)) }}</span></template>
          </el-table-column>
          <el-table-column label="已付金额" prop="actualAmount" key="actualAmount" :width="colWidth('actualAmount', 120)" resizable align="right" class-name="col-num" v-if="columns.actualAmount.visible">
            <template #default="scope"><span class="rd-amount">{{ formatMoney(scope.row.actualAmount) }}</span></template>
          </el-table-column>
          <el-table-column label="未付金额" prop="unpaidAmount" key="unpaidAmount" :width="colWidth('unpaidAmount', 120)" resizable align="right" class-name="col-num" v-if="columns.unpaidAmount.visible">
            <template #default="scope"><span class="rd-amount" :style="unpaidOf(scope.row) > 0 ? 'color:#b45309' : ''">{{ formatMoney(unpaidOf(scope.row)) }}</span></template>
          </el-table-column>
          <el-table-column label="多付待退" prop="refundPending" key="refundPending" :width="colWidth('refundPending', 120)" resizable align="right" class-name="col-num" v-if="columns.refundPending.visible">
            <template #default="scope">
              <span v-if="refundPendingOf(scope.row) > 0" class="rd-amount" style="color:#dc2626">{{ formatMoney(refundPendingOf(scope.row)) }}</span>
              <span v-else style="color: var(--ink-400)">-</span>
            </template>
          </el-table-column>
          <el-table-column label="应付日期" prop="planDate" key="planDate" :width="colWidth('planDate', 120)" resizable align="center" v-if="columns.planDate.visible" />
          <el-table-column label="付款方式" prop="paymentMethod" key="paymentMethod" :width="colWidth('paymentMethod', 100)" resizable align="center" v-if="columns.paymentMethod.visible">
            <template #default="scope">
              <span class="badge violet" v-if="scope.row.paymentMethod">{{ methodLabel(scope.row.paymentMethod) }}</span>
              <span v-else style="color: var(--ink-400)">-</span>
            </template>
          </el-table-column>
          <el-table-column label="状态" prop="paymentStatus" key="paymentStatus" :width="colWidth('paymentStatus', 100)" resizable align="center" v-if="columns.paymentStatus.visible">
            <template #default="scope">
              <span class="badge" :class="payStatusBadgeClass(scope.row)">
                <span class="dot"></span>{{ payStatusText(scope.row) }}
              </span>
            </template>
          </el-table-column>
          <el-table-column label="逾期" prop="overdueFlag" key="overdueFlag" :width="colWidth('overdueFlag', 80)" resizable align="center" v-if="columns.overdueFlag.visible">
            <template #default="scope">
              <span class="badge red" v-if="scope.row.overdueFlag === '1'">逾期</span>
              <span v-else style="color: var(--ink-400)">-</span>
            </template>
          </el-table-column>
          <el-table-column label="备注" prop="remark" key="remark" :min-width="colWidth('remark', 160)" resizable show-overflow-tooltip v-if="columns.remark.visible" />
          <el-table-column label="操作" width="180" align="center" fixed="right" class-name="col-action">
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="primary" icon="View" @click="handleView(scope.row)">详情</el-button>
                <el-button link type="success" icon="Money" @click="handleRecord(scope.row)" v-if="unpaidOf(scope.row) > 0 && !scope.row.pendingFlag" v-hasPermi="['pms:payment:record']">登记</el-button>
                <el-button link type="warning" icon="Check" @click="handleConfirm(scope.row)" v-if="scope.row.pendingFlag" v-hasPermi="['pms:payment:confirm']">确认</el-button>
              </div>
            </template>
          </el-table-column>
        </el-table>
      </div>

      <!-- 分页 -->
      <pagination v-show="total > 0" :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
    </div>

    <!-- 选择采购订单 -->
    <OrderPicker ref="orderPickerRef" title="选择采购订单" hint="仅显示已审批通过（已下单/部分到货/已完成）且未生成应付的采购订单" :request="fetchPayableOrders" @confirm="onOrderPicked" />

    <!-- 新增应付对话框 -->
    <el-dialog v-model="addOpen" width="960px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <line x1="12" y1="1" x2="12" y2="23"/>
              <path d="M17 5H9.5a3.5 3.5 0 0 0 0 7h5a3.5 3.5 0 0 1 0 7H6"/>
            </svg>
          </div>
          <span class="rd-detail-header-title">新增应付</span>
        </div>
      </template>
      <el-form ref="addRef" :model="addForm" :rules="addRules" label-width="100px">
        <div class="rd-page">
          <!-- 关联采购订单 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('addRelation')">
              <div class="rd-card-title">
                <span class="rd-card-icon">
                  <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <path d="M10 13a5 5 0 0 0 7.54.54l3-3a5 5 0 0 0-7.07-7.07l-1.72 1.71"/>
                    <path d="M14 11a5 5 0 0 0-7.54-.54l-3 3a5 5 0 0 0 7.07 7.07l1.71-1.71"/>
                  </svg>
                </span>
                订单信息
              </div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.addRelation }" aria-label="折叠">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
              </button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.addRelation">
              <el-row>
                <el-col :span="12"><el-form-item label="关联订单" prop="orderId">
                  <el-input v-model="addForm.orderNo" readonly placeholder="请选择采购订单" style="width: 100%" @click="openOrderPicker">
                    <template #append><el-button icon="Search" @click="openOrderPicker" /></template>
                    <template #suffix>
                      <el-icon v-if="addForm.orderNo" class="clear-icon" @click.stop="clearOrder"><CircleClose /></el-icon>
                    </template>
                  </el-input>
                </el-form-item></el-col>
                <el-col :span="12"><el-form-item label="供应商">
                  <el-input v-model="addForm.supplierName" readonly placeholder="选择订单后自动带出" style="width: 100%" />
                </el-form-item></el-col>
              </el-row>
            </div>
          </section>

          <!-- 应付金额 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('addAmount')">
              <div class="rd-card-title">
                <span class="rd-card-icon">
                  <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <line x1="12" y1="1" x2="12" y2="23"/>
                    <path d="M17 5H9.5a3.5 3.5 0 0 0 0 7h5a3.5 3.5 0 0 1 0 7H6"/>
                  </svg>
                </span>
                应付金额
              </div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.addAmount }" aria-label="折叠">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
              </button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.addAmount">
              <el-row>
                <el-col :span="8"><el-form-item label="订单金额"><el-input :model-value="formatMoney(addForm.totalAmount)" readonly /></el-form-item></el-col>
                <el-col :span="8"><el-form-item label="应付金额" prop="planAmount"><el-input-number v-model="addForm.planAmount" :min="0.01" :precision="2" style="width: 100%" /></el-form-item></el-col>
                <el-col :span="8"><el-form-item label="应付日期" prop="planDate"><el-date-picker v-model="addForm.planDate" type="date" value-format="YYYY-MM-DD" placeholder="默认取订单日期" style="width: 100%" /></el-form-item></el-col>
              </el-row>
              <div style="margin-top:2px;font-size:12px;color:#9ca3af;line-height:1.6">应付金额默认取订单签约总额；退货审批通过后系统会自动扣减排「退货冲减」，实际应付以「应付净额 = 订单金额 - 退货冲减」为准。</div>
            </div>
          </section>

          <!-- 其他信息 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('addOther')">
              <div class="rd-card-title">
                <span class="rd-card-icon">
                  <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <circle cx="12" cy="12" r="10"/>
                    <line x1="12" y1="16" x2="12" y2="12"/>
                    <line x1="12" y1="8" x2="12.01" y2="8"/>
                  </svg>
                </span>
                其他信息
              </div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.addOther }" aria-label="折叠">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
              </button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.addOther">
              <el-form-item label="备注" prop="remark"><el-input v-model="addForm.remark" type="textarea" :rows="2" placeholder="请输入备注" /></el-form-item>
            </div>
          </section>
        </div>
      </el-form>
      <template #footer>
        <el-button type="primary" @click="submitAdd">确 定</el-button>
        <el-button @click="addOpen = false">取 消</el-button>
      </template>
    </el-dialog>

    <!-- 付款登记对话框 -->
    <el-dialog v-model="recordOpen" width="1000px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <rect x="2" y="5" width="20" height="14" rx="2"/>
              <line x1="2" y1="10" x2="22" y2="10"/>
            </svg>
          </div>
          <span class="rd-detail-header-title">付款登记</span>
          <div class="rd-detail-header-sub" v-if="recordPlan.orderNo">
            <span class="rd-detail-header-divider"></span>
            <span class="rd-detail-header-no">订单：{{ recordPlan.orderNo }}</span>
          </div>
        </div>
      </template>
      <div class="rd-page">
        <!-- 应付信息 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('recordPlan')">
            <div class="rd-card-title">
              <span class="rd-card-icon">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                  <rect x="3" y="4" width="18" height="18" rx="2" ry="2"/>
                  <line x1="16" y1="2" x2="16" y2="6"/>
                  <line x1="8" y1="2" x2="8" y2="6"/>
                  <line x1="3" y1="10" x2="21" y2="10"/>
                </svg>
              </span>
              应付信息
            </div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.recordPlan }" aria-label="折叠">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
            </button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.recordPlan">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">采购单号</span><div class="rd-value">{{ recordPlan.orderNo }}</div></div>
              <div class="rd-item"><span class="rd-label">供应商</span><div class="rd-value">{{ recordPlan.supplierName }}</div></div>
              <div class="rd-item rd-item--full"><span class="rd-label">商品明细</span><div class="rd-value">{{ recordPlan.productDetail || '—' }}</div></div>
              <div class="rd-item"><span class="rd-label">应付金额</span><div class="rd-value rd-amount">{{ formatMoney(recordPlan.planAmount) }}</div></div>
              <div class="rd-item"><span class="rd-label">已付金额</span><div class="rd-value rd-amount">{{ formatMoney(recordPlan.actualAmount) }}</div></div>
              <div class="rd-item"><span class="rd-label">未付金额</span><div class="rd-value rd-value--large rd-amount">{{ formatMoney(unpaidOf(recordPlan)) }}</div></div>
              <div class="rd-item"><span class="rd-label">应付日期</span><div class="rd-value">{{ recordPlan.planDate }}</div></div>
            </div>
          </div>
        </section>

        <!-- 登记本次付款 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('recordForm')">
            <div class="rd-card-title">
              <span class="rd-card-icon">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                  <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/>
                  <polyline points="14 2 14 8 20 8"/>
                  <line x1="12" y1="18" x2="12" y2="12"/>
                  <line x1="9" y1="15" x2="15" y2="15"/>
                </svg>
              </span>
              登记本次付款
            </div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.recordForm }" aria-label="折叠">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
            </button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.recordForm">
            <el-form ref="recordFormRef" :model="recordFormData" :rules="recordRules" label-width="100px">
              <el-row :gutter="16">
                <el-col :span="8">
                  <el-form-item label="付款金额" prop="thisAmount">
                    <el-input-number v-model="recordFormData.thisAmount" :min="0.01" :precision="2" :controls="true" style="width: 100%" />
                  </el-form-item>
                </el-col>
                <el-col :span="8">
                  <el-form-item label="付款日期" prop="paymentDate">
                    <el-date-picker v-model="recordFormData.paymentDate" type="date" value-format="YYYY-MM-DD" placeholder="选择日期" style="width: 100%" />
                  </el-form-item>
                </el-col>
                <el-col :span="8">
                  <el-form-item label="付款方式" prop="paymentMethod">
                    <el-select v-model="recordFormData.paymentMethod" placeholder="请选择" style="width: 100%">
                      <el-option v-for="d in marketing_payment_method" :key="d.value" :label="d.label" :value="d.value" />
                    </el-select>
                  </el-form-item>
                </el-col>
                <el-col :span="24">
                  <el-form-item label="银行账户" prop="bankAccount">
                    <el-input v-model="recordFormData.bankAccount" placeholder="请输入银行账户" />
                  </el-form-item>
                </el-col>
                <el-col :span="24">
                  <el-form-item label="付款凭证" prop="payAttachment">
                    <file-upload v-model="recordFormData.payAttachment" :fileSize="20" />
                  </el-form-item>
                </el-col>
                <el-col :span="24">
                  <el-form-item label="备注" prop="remark">
                    <el-input v-model="recordFormData.remark" type="textarea" :rows="2" placeholder="请输入备注" />
                  </el-form-item>
                </el-col>
              </el-row>
            </el-form>
          </div>
        </section>

        <!-- 付款记录 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('recordHistory')">
            <div class="rd-card-title">
              <span class="rd-card-icon">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                  <path d="M3 3v5h5"/>
                  <path d="M3.05 13A9 9 0 1 0 6 5.3L3 8"/>
                  <path d="M12 7v5l4 2"/>
                </svg>
              </span>
              付款记录
            </div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.recordHistory }" aria-label="折叠">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
            </button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.recordHistory">
            <el-table border :data="recordList" size="small" v-if="recordList.length > 0">
              <el-table-column label="付款金额" prop="thisAmount" min-width="120" align="center">
                <template #default="scope"><span class="rd-amount">{{ formatMoney(scope.row.thisAmount) }}</span></template>
              </el-table-column>
              <el-table-column label="付款日期" prop="paymentDate" min-width="120" align="center" />
              <el-table-column label="付款方式" min-width="110" align="center">
                <template #default="scope"><dict-tag :options="marketing_payment_method" :value="scope.row.paymentMethod" /></template>
              </el-table-column>
              <el-table-column label="确认状态" min-width="100" align="center">
                <template #default="scope"><span class="badge" :class="confirmBadgeClass(scope.row.confirmStatus)"><span class="dot"></span>{{ confirmLabel(scope.row.confirmStatus) }}</span></template>
              </el-table-column>
              <el-table-column label="备注" prop="remark" show-overflow-tooltip />
            </el-table>
            <div class="rd-empty" v-else>
              <svg class="rd-empty-icon" width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="12" y1="8" x2="12" y2="12"/><line x1="12" y1="16" x2="12.01" y2="16"/></svg>
              <p class="rd-empty-text">暂无付款记录</p>
            </div>
          </div>
        </section>
      </div>
      <template #footer>
        <el-button type="primary" @click="submitRecord" v-hasPermi="['pms:payment:record']">提交付款</el-button>
        <el-button @click="recordOpen = false">关 闭</el-button>
      </template>
    </el-dialog>

    <!-- 付款确认对话框 -->
    <el-dialog v-model="confirmOpen" width="700px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <path d="M9 11l3 3L22 4"/>
              <path d="M21 12v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11"/>
            </svg>
          </div>
          <span class="rd-detail-header-title">付款确认</span>
          <div class="rd-detail-header-sub" v-if="confirmPlan.orderNo">
            <span class="rd-detail-header-divider"></span>
            <span class="rd-detail-header-no">订单：{{ confirmPlan.orderNo }}</span>
          </div>
        </div>
      </template>
      <div class="rd-page">
        <!-- 应付信息 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('confirmPlan')">
            <div class="rd-card-title">
              <span class="rd-card-icon">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                  <rect x="3" y="4" width="18" height="18" rx="2" ry="2"/>
                  <line x1="16" y1="2" x2="16" y2="6"/>
                  <line x1="8" y1="2" x2="8" y2="6"/>
                  <line x1="3" y1="10" x2="21" y2="10"/>
                </svg>
              </span>
              应付信息
            </div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.confirmPlan }" aria-label="折叠">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
            </button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.confirmPlan">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">采购单号</span><div class="rd-value">{{ confirmPlan.orderNo }}</div></div>
              <div class="rd-item"><span class="rd-label">供应商</span><div class="rd-value">{{ confirmPlan.supplierName }}</div></div>
              <div class="rd-item"><span class="rd-label">应付金额</span><div class="rd-value rd-value--large rd-amount">{{ formatMoney(confirmPlan.planAmount) }}</div></div>
              <div class="rd-item"><span class="rd-label">已付金额</span><div class="rd-value rd-amount">{{ formatMoney(confirmPlan.actualAmount) }}</div></div>
              <div class="rd-item"><span class="rd-label">未付金额</span><div class="rd-value rd-value--large rd-amount">{{ formatMoney(unpaidOf(confirmPlan)) }}</div></div>
              <div class="rd-item"><span class="rd-label">应付日期</span><div class="rd-value">{{ confirmPlan.planDate }}</div></div>
            </div>
          </div>
        </section>

        <!-- 待确认付款信息 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('confirmRecord')">
            <div class="rd-card-title">
              <span class="rd-card-icon">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                  <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/>
                  <polyline points="14 2 14 8 20 8"/>
                  <line x1="12" y1="18" x2="12" y2="12"/>
                  <line x1="9" y1="15" x2="15" y2="15"/>
                </svg>
              </span>
              待确认付款信息
            </div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.confirmRecord }" aria-label="折叠">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
            </button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.confirmRecord">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">本次付款金额</span><div class="rd-value rd-value--large rd-amount">{{ formatMoney(confirmRecord.thisAmount) }}</div></div>
              <div class="rd-item"><span class="rd-label">付款日期</span><div class="rd-value">{{ confirmRecord.paymentDate }}</div></div>
              <div class="rd-item"><span class="rd-label">付款方式</span><div class="rd-value"><dict-tag :options="marketing_payment_method" :value="confirmRecord.paymentMethod" /></div></div>
              <div class="rd-item"><span class="rd-label">银行账户</span><div class="rd-value">{{ confirmRecord.bankAccount || '—' }}</div></div>
              <div class="rd-item rd-item--full"><span class="rd-label">付款凭证</span><div class="rd-value"><template v-if="confirmRecord.payAttachment"><el-link :underline="false" type="primary" @click="handleFileDownload(confirmRecord.payAttachment)">查看凭证</el-link></template><span v-else style="color: #c0c4cc">-</span></div></div>
              <div class="rd-item rd-item--full"><span class="rd-label">备注</span><div class="rd-value" :class="{ 'rd-value--muted': !confirmRecord.remark }">{{ confirmRecord.remark || '暂无' }}</div></div>
            </div>
          </div>
        </section>
      </div>
      <template #footer>
        <el-button type="success" @click="submitConfirm('1')" v-hasPermi="['pms:payment:confirm']">确认付款</el-button>
        <el-button type="danger" @click="submitConfirm('2')" v-hasPermi="['pms:payment:confirm']">驳 回</el-button>
        <el-button @click="confirmOpen = false">关 闭</el-button>
      </template>
    </el-dialog>

    <!-- 应付详情对话框 -->
    <el-dialog v-model="viewOpen" width="900px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <line x1="12" y1="1" x2="12" y2="23"/>
              <path d="M17 5H9.5a3.5 3.5 0 0 0 0 7h5a3.5 3.5 0 0 1 0 7H6"/>
            </svg>
          </div>
          <span class="rd-detail-header-title">应付详情</span>
          <div class="rd-detail-header-sub" v-if="viewForm.orderNo">
            <span class="rd-detail-header-divider"></span>
            <span class="rd-detail-header-no">订单：{{ viewForm.orderNo }}</span>
          </div>
        </div>
      </template>
      <div class="rd-page">
        <!-- 关联采购订单 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('viewOrder')">
            <div class="rd-card-title">
              <span class="rd-card-icon">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                  <path d="M10 13a5 5 0 0 0 7.54.54l3-3a5 5 0 0 0-7.07-7.07l-1.72 1.71"/>
                  <path d="M14 11a5 5 0 0 0-7.54-.54l-3 3a5 5 0 0 0 7.07 7.07l1.71-1.71"/>
                </svg>
              </span>
              关联采购订单
            </div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.viewOrder }" aria-label="折叠">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
            </button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.viewOrder">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">采购单号</span><div class="rd-value">{{ viewForm.orderNo }}</div></div>
              <div class="rd-item"><span class="rd-label">合同编号</span><div class="rd-value">{{ viewForm.contractNo || '—' }}</div></div>
              <div class="rd-item"><span class="rd-label">供应商</span><div class="rd-value">{{ viewForm.supplierName }}</div></div>
              <div class="rd-item rd-item--full"><span class="rd-label">商品明细</span><div class="rd-value">{{ viewForm.productDetail || '—' }}</div></div>
            </div>
          </div>
        </section>

        <!-- 应付计划信息 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('viewPlan')">
            <div class="rd-card-title">
              <span class="rd-card-icon">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                  <rect x="3" y="4" width="18" height="18" rx="2" ry="2"/>
                  <line x1="16" y1="2" x2="16" y2="6"/>
                  <line x1="8" y1="2" x2="8" y2="6"/>
                  <line x1="3" y1="10" x2="21" y2="10"/>
                </svg>
              </span>
              应付计划信息
            </div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.viewPlan }" aria-label="折叠">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
            </button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.viewPlan">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">应付金额</span><div class="rd-value rd-value--large rd-amount">{{ formatMoney(viewForm.planAmount) }}</div></div>
              <div class="rd-item"><span class="rd-label">净应付</span><div class="rd-value rd-amount">{{ formatMoney(netPayableOf(viewForm)) }}</div></div>
              <div class="rd-item"><span class="rd-label">已付金额</span><div class="rd-value rd-amount">{{ formatMoney(viewForm.actualAmount) }}</div></div>
              <div class="rd-item"><span class="rd-label">未付金额</span><div class="rd-value rd-amount">{{ formatMoney(unpaidOf(viewForm)) }}</div></div>
              <div class="rd-item"><span class="rd-label">应付日期</span><div class="rd-value">{{ viewForm.planDate }}</div></div>
              <div class="rd-item"><span class="rd-label">付款方式</span><div class="rd-value"><dict-tag v-if="viewForm.paymentMethod" :options="marketing_payment_method" :value="viewForm.paymentMethod" /><span v-else>—</span></div></div>
              <div class="rd-item"><span class="rd-label">付款银行账户</span><div class="rd-value">{{ viewForm.bankAccount || '—' }}</div></div>
              <div class="rd-item"><span class="rd-label">逾期标志</span><div class="rd-value"><el-tag v-if="viewForm.overdueFlag === '1'" type="danger" size="small">已逾期</el-tag><span v-else>未逾期</span></div></div>
            </div>
          </div>
        </section>

        <!-- 退货冲减信息 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('viewReturn')">
            <div class="rd-card-title">
              <span class="rd-card-icon">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="9 14 4 9 9 4"/><path d="M20 20v-7a4 4 0 0 0-4-4H4"/></svg>
              </span>
              退货冲减信息
            </div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.viewReturn }" aria-label="折叠">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
            </button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.viewReturn">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">退货冲减金额</span><div class="rd-value rd-amount" style="color:#059669">{{ Number(viewForm.returnAmount || 0) > 0 ? '-' + formatMoney(viewForm.returnAmount) : '—' }}</div></div>
              <div class="rd-item"><span class="rd-label">冲减后净应付</span><div class="rd-value rd-amount">{{ formatMoney(netPayableOf(viewForm)) }}</div></div>
              <div class="rd-item"><span class="rd-label">冲减来源</span><div class="rd-value">{{ Number(viewForm.returnAmount || 0) > 0 ? '采购退货单（已审批/已退货）' : '—' }}</div></div>
            </div>
          </div>
        </section>

        <!-- 实际付款信息 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('viewActual')">
            <div class="rd-card-title">
              <span class="rd-card-icon">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                  <path d="M22 11.08V12a10 10 0 1 1-5.93-9.14"/>
                  <polyline points="22 4 12 14.01 9 11.01"/>
                </svg>
              </span>
              实际付款信息
            </div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.viewActual }" aria-label="折叠">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
            </button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.viewActual">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">实际付款金额</span><div class="rd-value rd-value--large rd-amount">{{ formatMoney(viewForm.actualAmount) }}</div></div>
              <div class="rd-item"><span class="rd-label">实际付款日期</span><div class="rd-value">{{ viewForm.actualDate || '—' }}</div></div>
              <div class="rd-item"><span class="rd-label">付款状态</span><div class="rd-value"><dict-tag :options="pms_payment_status" :value="viewForm.paymentStatus" /></div></div>
            </div>
          </div>
        </section>

        <!-- 付款记录明细 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('viewRecords')">
            <div class="rd-card-title">
              <span class="rd-card-icon">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                  <path d="M3 3v5h5"/>
                  <path d="M3.05 13A9 9 0 1 0 6 5.3L3 8"/>
                  <path d="M12 7v5l4 2"/>
                </svg>
              </span>
              付款记录明细
            </div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.viewRecords }" aria-label="折叠">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
            </button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.viewRecords">
            <el-table border :data="viewForm.recordList" size="small" v-if="viewForm.recordList && viewForm.recordList.length > 0">
              <el-table-column label="付款金额" prop="thisAmount" min-width="120" align="center">
                <template #default="scope"><span class="rd-amount">{{ formatMoney(scope.row.thisAmount) }}</span></template>
              </el-table-column>
              <el-table-column label="付款日期" prop="paymentDate" min-width="120" align="center" />
              <el-table-column label="付款方式" min-width="110" align="center">
                <template #default="scope"><dict-tag :options="marketing_payment_method" :value="scope.row.paymentMethod" /></template>
              </el-table-column>
              <el-table-column label="银行账户" prop="bankAccount" min-width="120" show-overflow-tooltip />
              <el-table-column label="确认状态" min-width="100" align="center">
                <template #default="scope"><span class="badge" :class="confirmBadgeClass(scope.row.confirmStatus)"><span class="dot"></span>{{ confirmLabel(scope.row.confirmStatus) }}</span></template>
              </el-table-column>
              <el-table-column label="凭证" min-width="100" align="center">
                <template #default="scope">
                  <el-link v-if="scope.row.payAttachment" :underline="false" type="primary" @click="handleFileDownload(scope.row.payAttachment)">查看</el-link>
                  <span v-else style="color: #c0c4cc">-</span>
                </template>
              </el-table-column>
              <el-table-column label="备注" prop="remark" show-overflow-tooltip />
            </el-table>
            <div class="rd-empty" v-else>
              <svg class="rd-empty-icon" width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="12" y1="8" x2="12" y2="12"/><line x1="12" y1="16" x2="12.01" y2="16"/></svg>
              <p class="rd-empty-text">暂无付款记录</p>
            </div>
          </div>
        </section>

        <!-- 其他信息 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('viewOther')">
            <div class="rd-card-title">
              <span class="rd-card-icon">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                  <circle cx="12" cy="12" r="10"/>
                  <line x1="12" y1="16" x2="12" y2="12"/>
                  <line x1="12" y1="8" x2="12.01" y2="8"/>
                </svg>
              </span>
              其他信息
            </div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.viewOther }" aria-label="折叠">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
            </button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.viewOther">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">创建人</span><div class="rd-value">{{ viewForm.createBy || '—' }}</div></div>
              <div class="rd-item"><span class="rd-label">创建时间</span><div class="rd-value">{{ viewForm.createTime || '—' }}</div></div>
              <div class="rd-item rd-item--full"><span class="rd-label">备注</span><div class="rd-value" :class="{ 'rd-value--muted': !viewForm.remark }">{{ viewForm.remark || '暂无备注' }}</div></div>
            </div>
          </div>
        </section>
      </div>
      <template #footer>
        <el-button @click="viewOpen = false">关 闭</el-button>
      </template>
    </el-dialog>

    <!-- 业务操作说明对话框 -->
    <el-dialog v-model="showStatusHelp" title="付款管理业务操作说明" width="720px" append-to-body>
      <div class="status-help-content">
        <h4>一、应付付款状态流转</h4>
        <div class="status-flow">
          <div class="flow-item">
            <el-tag type="info">待付款</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
          </div>
          <div class="flow-item">
            <el-tag type="warning">部分付款</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
          </div>
          <div class="flow-item">
            <el-tag type="success">已付款</el-tag>
          </div>
        </div>
        <h4>二、业务操作说明</h4>
        <ul>
          <li>应付信息在采购订单审批通过后自动生成，也可手工新增（仅可选择已审批通过且未生成应付的订单）；</li>
          <li>点击「登记」进行实际付款登记，付款登记后需财务「确认」，确认后才计入已付金额；</li>
          <li>存在待确认付款记录时不可重复登记，需先确认或删除该笔待确认记录；</li>
          <li>应付日期已过且未付清的应付将标记为「逾期」；</li>
          <li>已存在确认付款记录的应付不可删除，未付款且无确认记录的应付可删除。</li>
        </ul>
      </div>
      <template #footer>
        <el-button type="primary" @click="showStatusHelp = false">我知道了</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup name="PmsPayment">
import { listPaymentPlan, getPaymentPlan, addPaymentPlan, delPaymentPlan, paymentStatistics, listPaymentRecord, addPaymentRecord, confirmPaymentRecord, payableOrderOptions } from '@/api/pms/payment'
import OrderPicker from '@/components/OrderPicker/index.vue'
import { useColumnResize } from '@/composables/useColumnResize'
import { useDetailCard, formatMoney } from '@/composables/useDetailCard'
import { downloadFile } from '@/utils/downloadFile'
import { ArrowRight, ArrowDown, Search, CircleClose, Filter, WarningFilled, Delete, Download, RefreshLeft } from '@element-plus/icons-vue'

const { proxy } = getCurrentInstance()
const { pms_payment_status, marketing_payment_method } = proxy.useDict('pms_payment_status', 'marketing_payment_method')

const { collapsedCards, toggleCard } = useDetailCard(["addRelation","addAmount","addOther","recordPlan","recordForm","recordHistory","confirmPlan","confirmRecord","viewOrder","viewPlan","viewReturn","viewActual","viewRecords","viewOther"])
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('pms_payment_index')

const list = ref([])
const addOpen = ref(false)
const recordOpen = ref(false)
const viewOpen = ref(false)
const showStatusHelp = ref(false)
const confirmOpen = ref(false)
const loading = ref(true)
const showSearch = ref(true)
const showAdvanced = ref(false)
const ids = ref([])
const multiple = ref(true)
const total = ref(0)
const viewForm = ref({})
const stats = ref(null)
const orderPickerRef = ref()
const recordPlan = ref({})
const recordFormData = ref({})
const recordList = ref([])
const confirmPlan = ref({})
const confirmRecord = ref({})
const activeStatusTab = ref('all')
const statusCounts = ref({ all: 0 })

// 列显隐配置 - 从 localStorage 恢复保存的设置
const defaultColumns = {
  orderNo: { label: '采购单号', visible: true },
  contractNo: { label: '合同编号', visible: true },
  supplierName: { label: '供应商', visible: true },
  productDetail: { label: '商品明细', visible: true },
  orderAmount: { label: '订单金额', visible: true },
  planAmount: { label: '应付金额', visible: false },
  actualAmount: { label: '已付金额', visible: true },
  unpaidAmount: { label: '未付金额', visible: true },
  returnAmount: { label: '退货冲减', visible: true },
  netPayable: { label: '应付净额', visible: true },
  refundPending: { label: '多付待退', visible: true },
  planDate: { label: '应付日期', visible: true },
  paymentMethod: { label: '付款方式', visible: true },
  paymentStatus: { label: '状态', visible: true },
  overdueFlag: { label: '逾期', visible: true },
  remark: { label: '备注', visible: true }
}

function loadColumnVisibility() {
  try {
    const saved = localStorage.getItem('pms_payment_columns')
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

const data = reactive({
  addForm: {},
  queryParams: { pageNum: 1, pageSize: 10, orderNo: undefined, supplierName: undefined, paymentStatus: undefined, overdueFlag: undefined, paymentMethod: undefined, params: {} },
  addRules: {
    orderId: [{ required: true, message: '请选择关联采购订单', trigger: 'change' }],
    planAmount: [{ required: true, message: '应付金额不能为空', trigger: 'blur' }],
    planDate: [{ required: true, message: '请选择应付日期', trigger: 'change' }]
  },
  recordRules: {
    thisAmount: [{ required: true, message: '付款金额不能为空', trigger: 'blur' }],
    paymentDate: [{ required: true, message: '请选择付款日期', trigger: 'change' }],
    paymentMethod: [{ required: true, message: '请选择付款方式', trigger: 'change' }]
  }
})
const { queryParams, addForm, addRules, recordRules } = toRefs(data)

const statusTabList = computed(() => pms_payment_status.value)
const dateRange = ref([])
const activeFilterCount = computed(() => {
  let count = 0
  if (queryParams.value.orderNo) count++
  if (queryParams.value.supplierName) count++
  if (queryParams.value.paymentStatus) count++
  if (queryParams.value.overdueFlag) count++
  if (queryParams.value.paymentMethod) count++
  if (dateRange.value && dateRange.value.length === 2) count++
  return count
})
const paymentRate = computed(() => {
  // 分母取「净应付」（应付总额 - 退货冲减），退货后付款率才不会被稀释
  const net = Number(stats.value?.totalNetPayable ?? 0)
  const paid = Number(stats.value?.totalActualAmount || 0)
  if (net <= 0) return paid > 0 ? 100 : 0
  return Math.round((paid / net) * 1000) / 10
})

// badge样式方法
function methodLabel(method) {
  const item = marketing_payment_method.value.find(d => d.value == method)
  return item ? item.label : '-'
}
function payStatusBadgeClass(row) {
  const net = netPayableOf(row)
  const paid = Number(row.actualAmount || 0)
  if (net <= 0) return 'green'          // 退货全额冲减：视为已结清
  if (paid >= net && net > 0) return 'green'
  if (paid > 0) return 'violet'
  if (row.overdueFlag === '1') return 'red'
  return 'amber'
}
function payStatusText(row) {
  const net = netPayableOf(row)
  const paid = Number(row.actualAmount || 0)
  if (net <= 0) return paid > 0 ? '已付超净额(待退)' : '已结清'
  if (paid >= net) return '已付款'
  if (Number(row.actualAmount || 0) > 0) return '部分付款'
  if (row.overdueFlag === '1') return '已逾期'
  return '待付款'
}
function confirmLabel(status) {
  return { '0': '待确认', '1': '已确认', '2': '已驳回' }[status] || '待确认'
}
function confirmBadgeClass(status) {
  return { '0': 'amber', '1': 'green', '2': 'red' }[status] || 'gray'
}
function statusTabClass(value) {
  const map = { '0': 'tab-draft', '1': 'tab-done', '3': 'tab-partial', '2': 'tab-overdue' }
  return map[value] || ''
}
/** 应付基数：优先取采购订单金额（订单签约总额），无关联订单时回退应付金额 */
function payableBaseOf(row) {
  return Number(row?.orderAmount ?? row?.planAmount ?? 0)
}
/** 未付金额 = 应付净额 - 已付 */
function unpaidOf(row) {
  const base = payableBaseOf(row)
  const paid = Number(row?.actualAmount || 0)
  const ret = Number(row?.returnAmount || 0)
  return Math.max(0, base - ret - paid)
}
/** 应付净额 = 订单金额 - 退货冲减 */
function netPayableOf(row) {
  const base = payableBaseOf(row)
  const ret = Number(row?.returnAmount || 0)
  return Math.max(0, base - ret)
}
/** 多付待退 = 已付 - 应付净额（>0 表示供应商应退款） */
function refundPendingOf(row) {
  return Math.max(0, Number(row?.actualAmount || 0) - netPayableOf(row))
}

/** 付款凭证下载 */
function handleFileDownload(url) { downloadFile(url) }

function getList() {
  loading.value = true
  listPaymentPlan(queryParams.value).then(res => {
    list.value = res.rows
    total.value = res.total
    loading.value = false
    loadStatusCounts()
    applySavedWidths()
  }).catch(() => { loading.value = false })
}

function loadStatusCounts() {
  // 基于当前筛选条件（剔除状态与分页）拉取全量数据统计，与列表筛选保持一致
  const query = { ...queryParams.value, pageNum: 1, pageSize: 9999, paymentStatus: undefined, params: { ...queryParams.value.params } }
  listPaymentPlan(query).then(res => {
    const counts = { all: 0 }
    pms_payment_status.value.forEach(d => { counts[d.value] = 0 })
    const rows = res.rows || []
    rows.forEach(r => {
      const st = payStatusText(r) === '已付款' ? '1' : (payStatusText(r) === '部分付款' ? '3' : (r.overdueFlag === '1' && payStatusText(r) === '已逾期' ? '2' : '0'))
      if (counts[st] !== undefined) counts[st]++
    })
    counts.all = rows.length
    statusCounts.value = counts
  }).catch(() => { statusCounts.value = { all: 0 } })
}

function loadStats() {
  paymentStatistics().then(res => { stats.value = res.data }).catch(e => { proxy.$modal.msgWarning('付款统计加载失败：' + (e?.message || e)) })
}

/** 订单弹框数据源：仅返回可生成应付的订单（后端已过滤状态不符、已有应付的订单） */
function fetchPayableOrders(params) {
  return payableOrderOptions(params).then(res => {
    let rows = res.rows || []
    if (params && params.orderNo) {
      rows = rows.filter(o => (o.orderNo || '').indexOf(params.orderNo) > -1)
    }
    if (params && params.supplierName) {
      rows = rows.filter(o => (o.supplierName || '').indexOf(params.supplierName) > -1)
    }
    return { rows }
  })
}
/** 打开订单选择弹框 */
function openOrderPicker() {
  orderPickerRef.value.open(addForm.value.orderId)
}
/** 选择订单后自动带出供应商、订单金额、应付金额、应付日期 */
function onOrderPicked(order) {
  addForm.value.orderId = order.orderId
  addForm.value.orderNo = order.orderNo
  addForm.value.supplierId = order.supplierId
  addForm.value.supplierName = order.supplierName
  addForm.value.totalAmount = order.totalAmount != null ? order.totalAmount : order.planAmount
  addForm.value.planAmount = order.totalAmount != null ? order.totalAmount : order.planAmount
  addForm.value.planDate = order.orderDate || order.planDate || undefined
}
/** 清除已选订单 */
function clearOrder() {
  addForm.value.orderId = undefined
  addForm.value.orderNo = undefined
  addForm.value.supplierId = undefined
  addForm.value.supplierName = undefined
  addForm.value.totalAmount = 0
  addForm.value.planAmount = undefined
  addForm.value.planDate = undefined
}

function handleQuery() {
  showAdvanced.value = false
  queryParams.value.params = proxy.addDateRange(queryParams.value.params, dateRange.value, 'PlanDate')
  queryParams.value.pageNum = 1
  getList()
}
function resetQuery() {
  queryParams.value.orderNo = undefined
  queryParams.value.supplierName = undefined
  queryParams.value.paymentStatus = undefined
  queryParams.value.overdueFlag = undefined
  queryParams.value.paymentMethod = undefined
  dateRange.value = []
  queryParams.value.params = {}
  activeStatusTab.value = 'all'
  handleQuery()
}
function handleStatusTabClick(status) {
  activeStatusTab.value = status
  queryParams.value.paymentStatus = status === 'all' ? undefined : status
  handleQuery()
}
function handleSelectionChange(selection) { ids.value = selection.map(i => i.planId); multiple.value = !selection.length }

function handleAdd() {
  addForm.value = { supplierId: undefined, supplierName: undefined, orderId: undefined, orderNo: undefined, totalAmount: 0, planAmount: undefined, planDate: undefined, remark: undefined }
  proxy.resetForm('addRef')
  addOpen.value = true
}

function submitAdd() {
  proxy.$refs['addRef'].validate(valid => {
    if (valid) {
      addPaymentPlan(addForm.value).then(() => {
        proxy.$modal.msgSuccess('新增应付成功')
        addOpen.value = false
        getList()
        loadStats()
      })
    }
  })
}

function handleDelete(row) {
  const planIds = row.planId || ids.value
  proxy.$modal.confirm('确认删除选中的应付信息？已存在确认付款的应付不可删除。').then(() => delPaymentPlan(planIds)).then(() => { getList(); loadStats(); proxy.$modal.msgSuccess('删除成功') }).catch(e => { if (e !== 'cancel' && e !== 'close') proxy.$modal.msgError('删除失败：' + (e?.message || e)) })
}

function handleView(row) {
  getPaymentPlan(row.planId).then(res => { viewForm.value = res.data; viewOpen.value = true })
}

function handleRecord(row) {
  getPaymentPlan(row.planId).then(res => {
    recordPlan.value = res.data
    recordList.value = res.data.recordList || []
    const unpaid = unpaidOf(res.data)
    recordFormData.value = {
      planId: res.data.planId,
      thisAmount: unpaid > 0 ? unpaid : 0,
      paymentDate: undefined,
      paymentMethod: res.data.paymentMethod || '0',
      bankAccount: res.data.bankAccount,
      payAttachment: undefined,
      remark: undefined
    }
    proxy.resetForm('recordFormRef')
    recordOpen.value = true
  })
}

function submitRecord() {
  proxy.$refs['recordFormRef'].validate(valid => {
    if (!valid) return
    const data = { ...recordFormData.value }
    if (!data.thisAmount || data.thisAmount <= 0) {
      proxy.$modal.msgWarning('付款金额必须大于0')
      return
    }
    addPaymentRecord(data).then(() => {
      proxy.$modal.msgSuccess('付款登记成功，请等待确认后再登记下一笔')
      getList()
      loadStats()
      recordOpen.value = false
    })
  })
}

/** 打开付款确认对话框 */
function handleConfirm(row) {
  getPaymentPlan(row.planId).then(res => {
    confirmPlan.value = res.data
    const pending = (res.data.recordList || []).find(r => r.confirmStatus === '0')
    confirmRecord.value = pending || {}
    confirmOpen.value = true
  })
}

/** 提交确认/驳回 */
function submitConfirm(confirmStatus) {
  const msg = confirmStatus === '1' ? '确认' : '驳回'
  proxy.$modal.confirm('确认' + msg + '该笔付款记录？').then(() => {
    return confirmPaymentRecord(confirmRecord.value.recordId, confirmStatus, '')
  }).then(() => {
    proxy.$modal.msgSuccess(msg + '成功')
    confirmOpen.value = false
    getList()
    loadStats()
  }).catch(e => { if (e !== 'cancel' && e !== 'close') proxy.$modal.msgError('操作失败：' + (e?.message || e)) })
}

function handleExport() {
  const selected = ids.value && ids.value.length
  proxy.$modal.confirm(selected ? `已勾选 ${ids.value.length} 条，是否仅导出勾选的应付信息？` : '未勾选数据，将按当前查询条件导出全部应付信息，是否继续？').then(() => {
    const planIds = selected ? ids.value.join(',') : undefined
    proxy.download('pms/payment/export', { ...proxy.addDateRange(queryParams.value, dateRange.value, 'PlanDate'), planIds }, `应付信息_${new Date().getTime()}.xlsx`)
  }).catch(e => { if (e !== 'cancel' && e !== 'close') proxy.$modal.msgError('导出失败：' + (e?.message || e)) })
}

getList()
loadStats()
onActivated(() => { getList() })
</script>

<style scoped>
/* ===== Design Tokens ===== */
.pms-payment-page {
  padding-top: 10px;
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

/* ===== Stat Cards ===== */
.pms-payment-page .stat-row {
  display:grid;
  grid-template-columns:repeat(auto-fit, minmax(140px, 1fr));
  gap:12px;
  margin-bottom:8px;
}
.pms-payment-page .stat-card {
  background:#fff;
  border:1px solid var(--ink-200);
  border-radius:var(--r-lg);
  box-shadow:var(--shadow-card);
  padding:16px 18px;
  text-align:center;
  transition:all .15s var(--ease-out);
}
.pms-payment-page .stat-card:hover {
  border-color:var(--brand-200);
  box-shadow:0 4px 12px -2px rgba(99,102,241,.12);
}
.pms-payment-page .stat-card .stat-label { font-size:13px; color:var(--ink-500); margin-bottom:8px; }
.pms-payment-page .stat-card .stat-value { font-size:22px; font-weight:700; color:var(--ink-900); font-feature-settings:"tnum" 1; font-variant-numeric:tabular-nums; }
.pms-payment-page .stat-card.stat-success .stat-value { color:var(--green-500); }
.pms-payment-page .stat-card.stat-warning .stat-value { color:var(--amber-500); }
.pms-payment-page .stat-card.stat-danger .stat-value { color:var(--red-500); }
.pms-payment-page .stat-card .stat-value--minus { color:var(--green-600, #059669); }
.pms-payment-page .stat-card .stat-sub { margin-top:4px; font-size:11px; color:var(--ink-400); line-height:1.4; overflow:hidden; }

/* ===== Surface Card ===== */
.pms-payment-page .surface { background:#fff; border:1px solid var(--ink-200); border-radius:var(--r-lg); box-shadow:var(--shadow-card); overflow:hidden; margin-bottom:8px; }

/* ===== Filter Card ===== */
.pms-payment-page .filter-card { padding:14px 20px 16px; }
.pms-payment-page .filter-card .filter-head { display:flex; align-items:center; justify-content:space-between; margin-bottom:12px; }
.pms-payment-page .filter-card .filter-title { display:flex; align-items:center; gap:8px; font-size:14px; font-weight:600; color:var(--ink-700); }
.pms-payment-page .filter-card .filter-title .glyph { width:4px; height:14px; background:var(--brand-600); border-radius:2px; }
.pms-payment-page .filter-card .adv-link { font-size:14px; color:var(--ink-500); text-decoration:none; display:flex; align-items:center; gap:4px; transition:color .15s; cursor:pointer; }
.pms-payment-page .filter-card .adv-link:hover { color:var(--brand-600); }
.pms-payment-page .filter-card .adv-link .chev { transition:transform .2s var(--ease-out); }
.pms-payment-page .filter-card .adv-link.is-open .chev { transform:rotate(180deg); }
.pms-payment-page .filter-card .filter-bar { display:grid; grid-template-columns:repeat(4, minmax(0,1fr)); gap:12px 16px; }
.pms-payment-page .filter-card .filter-actions { display:flex; align-items:center; justify-content:space-between; margin-top:14px; padding-top:14px; border-top:1px dashed var(--ink-200); }
.pms-payment-page .filter-card .filter-info { font-size:13px; color:var(--ink-500); display:flex; align-items:center; gap:6px; }
.pms-payment-page .filter-card .filter-buttons { display:flex; gap:8px; }

/* ===== Form Field ===== */
.pms-payment-page .field { display:flex; flex-direction:column; gap:6px; }
.pms-payment-page .field .control { display:flex; align-items:center; height:36px; padding:0 12px; background:#fff; border:1px solid var(--ink-200); border-radius:var(--r-sm); transition:border-color .15s var(--ease-out), box-shadow .15s var(--ease-out); }
.pms-payment-page .field .control:focus-within { border-color:var(--brand-500); box-shadow:0 0 0 3px rgba(99,102,241,.15); }

/* el-input transparent inside .control */
.pms-payment-page .field .control :deep(.el-input__wrapper) { box-shadow:none !important; background:transparent !important; padding:0; height:34px; }
.pms-payment-page .field .control :deep(.el-input__inner) { border:0; background:transparent; font-size:14px; color:var(--ink-900); height:34px; line-height:34px; }
.pms-payment-page .field .control :deep(.el-input__inner::placeholder) { color:var(--ink-400); }
.pms-payment-page .field .control :deep(.el-input__prefix) { color:var(--ink-400); margin-right:4px; }

/* el-select transparent inside .control */
.pms-payment-page .field .control :deep(.el-select) { width:100%; }
.pms-payment-page .field .control :deep(.el-select .el-select__wrapper) { box-shadow:none !important; background:transparent !important; padding:0; min-height:34px; height:34px; }
.pms-payment-page .field .control :deep(.el-select .el-select__wrapper.is-focused) { box-shadow:none !important; }

/* ===== Status Tabs ===== */
.pms-payment-page .status-tabs { display:flex; align-items:center; gap:12px; padding:6px 10px 6px 12px; border-bottom:1px solid var(--ink-200); background:#fff; }
.pms-payment-page .tabs-track { display:flex; align-items:center; gap:4px; flex:1; min-width:0; overflow-x:auto; scrollbar-width:none; }
.pms-payment-page .tabs-track::-webkit-scrollbar { display:none; }
.pms-payment-page .status-tab { display:inline-flex; align-items:center; gap:6px; height:32px; padding:0 12px; border-radius:var(--r-sm); font-size:14px; color:var(--ink-500); cursor:pointer; user-select:none; transition:all .15s var(--ease-out); white-space:nowrap; border:1px solid transparent; background:transparent; }
.pms-payment-page .status-tab .dot { width:6px; height:6px; border-radius:50%; background:var(--ink-300); }
.pms-payment-page .status-tab .count { font-size:12px; font-weight:600; padding:1px 6px; border-radius:999px; background:var(--ink-100); color:var(--ink-500); min-width:18px; text-align:center; line-height:1.4; font-feature-settings:"tnum" 1; }
.pms-payment-page .status-tab:hover { background:var(--ink-50); color:var(--ink-700); }
.pms-payment-page .status-tab.is-active { background:var(--brand-50); color:var(--brand-700); font-weight:600; border-color:var(--brand-200); }
.pms-payment-page .status-tab.is-active .count { background:var(--brand-600); color:#fff; }
.pms-payment-page .status-tab.is-active .dot { background:var(--brand-500); }
.pms-payment-page .status-tab.tab-draft .dot { background:var(--amber-500); }
.pms-payment-page .status-tab.tab-draft .count { background:var(--amber-50); color:var(--amber-700); }
.pms-payment-page .status-tab.is-active.tab-draft .count { background:var(--amber-500); color:#fff; }
.pms-payment-page .status-tab.tab-done .dot { background:var(--green-500); }
.pms-payment-page .status-tab.tab-done .count { background:var(--green-50); color:var(--green-700); }
.pms-payment-page .status-tab.is-active.tab-done .count { background:var(--green-500); color:#fff; }
.pms-payment-page .status-tab.tab-partial .dot { background:var(--brand-500); }
.pms-payment-page .status-tab.tab-partial .count { background:var(--violet-50); color:var(--brand-700); }
.pms-payment-page .status-tab.is-active.tab-partial .count { background:var(--brand-500); color:#fff; }
.pms-payment-page .status-tab.tab-overdue .dot { background:var(--red-500); }
.pms-payment-page .status-tab.tab-overdue .count { background:var(--red-50); color:var(--red-700); }
.pms-payment-page .status-tab.is-active.tab-overdue .count { background:var(--red-500); color:#fff; }

/* ===== Tip Pill ===== */
.pms-payment-page .tip-pill { display:inline-flex; align-items:center; gap:5px; height:30px; padding:0 10px; background:#fffaf0; border:1px solid #fde68a; color:#92400e; border-radius:999px; font-size:13px; font-weight:500; cursor:pointer; transition:all .15s var(--ease-out); flex-shrink:0; white-space:nowrap; }
.pms-payment-page .tip-pill:hover { background:var(--amber-50); border-color:var(--amber-500); color:#7c2d12; }
.pms-payment-page .tip-pill .el-icon { font-size:14px; color:var(--amber-700); }

/* ===== Toolbar ===== */
.pms-payment-page .toolbar { display:flex; align-items:center; justify-content:space-between; padding:12px 20px; border-bottom:1px solid var(--ink-200); background:var(--ink-50); }
.pms-payment-page .toolbar .left { display:flex; gap:8px; align-items:center; }
.pms-payment-page .toolbar .right { display:flex; gap:8px; align-items:center; }
.pms-payment-page .toolbar-divider { width:1px; height:18px; background:var(--ink-200); margin:0 4px; }

/* ===== Buttons ===== */
.pms-payment-page .btn-soft { display:inline-flex; align-items:center; gap:6px; height:32px; padding:0 12px; font-size:14px; font-weight:500; border-radius:var(--r-sm); border:1px solid transparent; cursor:pointer; user-select:none; transition:all .15s var(--ease-out); }
.pms-payment-page .btn-soft .el-icon { font-size:14px; }
.pms-payment-page .btn-soft.is-outline { background:#fff; color:var(--ink-700); border-color:var(--ink-200); }
.pms-payment-page .btn-soft.is-outline:hover { background:var(--ink-50); border-color:var(--ink-300); color:var(--ink-900); }
.pms-payment-page .btn-soft.is-danger-outline { background:#fff; color:var(--red-700); border-color:#fecaca; }
.pms-payment-page .btn-soft.is-danger-outline:hover { background:var(--red-50); border-color:var(--red-500); }
.pms-payment-page .btn-soft:disabled { opacity:.5; cursor:not-allowed; }
.pms-payment-page .btn-soft:disabled:hover { transform:none; box-shadow:none; }

/* ===== Table ===== */
.pms-payment-page .table-wrap { overflow-x:auto; }
.pms-payment-page .app-table { --el-table-bg-color:#fff; --el-table-header-bg-color:var(--ink-50); --el-table-row-hover-bg-color:#fafbff; --el-table-border-color:transparent; --el-table-text-color:var(--ink-700); --el-table-header-text-color:var(--ink-500); }
.pms-payment-page .app-table :deep(.el-table__body td) { border-right-color:transparent !important; }
.pms-payment-page .app-table :deep(.el-table__header th) { border-right-color:transparent !important; }
.pms-payment-page .app-table :deep(.el-table__header th:hover) { border-right-color:var(--ink-200) !important; }
.pms-payment-page .app-table :deep(.el-table__header th) { background:var(--ink-50) !important; color:var(--ink-500); font-weight:600; font-size:14px; letter-spacing:.02em; padding:12px 16px; border-bottom:1px solid var(--ink-200); }
.pms-payment-page .app-table :deep(.el-table__body td) { padding:14px 16px; border-bottom:1px solid var(--ink-100); color:var(--ink-700); }
.pms-payment-page .app-table :deep(.el-table__row:hover > td) { background:#fafbff !important; }
.pms-payment-page .app-table :deep(.el-table__inner-wrapper::before) { display:none; }
.pms-payment-page .app-table .col-mono { font-family:ui-monospace,"JetBrains Mono","SF Mono",Menlo,monospace; font-size:14px; color:var(--ink-700); letter-spacing:-.01em; }
.pms-payment-page .app-table :deep(.col-num) { text-align:right; font-feature-settings:"tnum" 1; font-variant-numeric:tabular-nums; }
.pms-payment-page .app-table .rd-amount { font-feature-settings:"tnum" 1; font-variant-numeric:tabular-nums; color:var(--ink-900); font-weight:500; }

/* ===== Badges ===== */
.pms-payment-page .badge { display:inline-flex; align-items:center; gap:5px; padding:3px 9px; border-radius:999px; font-size:13px; font-weight:600; line-height:1; border:1px solid transparent; }
.pms-payment-page .badge .dot { width:6px; height:6px; border-radius:50%; }
.pms-payment-page .badge.amber { background:var(--amber-50); color:var(--amber-700); border-color:#fde68a; }
.pms-payment-page .badge.amber .dot { background:var(--amber-500); }
.pms-payment-page .badge.green { background:var(--green-50); color:var(--green-700); border-color:#a7f3d0; }
.pms-payment-page .badge.green .dot { background:var(--green-500); }
.pms-payment-page .badge.red { background:var(--red-50); color:var(--red-700); border-color:#fecaca; }
.pms-payment-page .badge.red .dot { background:var(--red-500); }
.pms-payment-page .badge.violet { background:var(--violet-50); color:var(--brand-700); border-color:var(--brand-200); }
.pms-payment-page .badge.violet .dot { background:var(--brand-500); }

/* ===== Pagination ===== */
.pms-payment-page .pagination-container { display:flex; align-items:center; justify-content:flex-end; padding:14px 20px; font-size:14px; color:var(--ink-500); background:#fff; }
.pms-payment-page .pagination-container :deep(.el-pagination) { justify-content:flex-end; }
.pms-payment-page .pagination-container :deep(.el-pagination .el-pager li) { border-radius:6px; border:1px solid var(--ink-200); background:#fff; min-width:32px; height:32px; line-height:32px; font-size:14px; color:var(--ink-700); margin:0 2px; }
.pms-payment-page .pagination-container :deep(.el-pagination .el-pager li.is-active) { background:var(--brand-600); border-color:var(--brand-600); color:#fff; font-weight:600; box-shadow:0 4px 10px -2px rgba(79,70,229,.4); }
.pms-payment-page .pagination-container :deep(.el-pagination .btn-prev), .pms-payment-page .pagination-container :deep(.el-pagination .btn-next) { border-radius:6px; border:1px solid var(--ink-200); background:#fff; min-width:32px; height:32px; }
.pms-payment-page .pagination-container :deep(.el-pagination .btn-prev:hover), .pms-payment-page .pagination-container :deep(.el-pagination .btn-next:hover) { border-color:var(--brand-200); color:var(--brand-700); }

/* ===== Responsive ===== */
@media (max-width:1100px) { .pms-payment-page .filter-card .filter-bar { grid-template-columns:repeat(2,1fr); } }
@media (max-width:720px) { .pms-payment-page .filter-card .filter-bar { grid-template-columns:1fr; } .pms-payment-page .toolbar { flex-wrap:wrap; gap:10px; } .pms-payment-page .status-tabs { padding:6px 8px; } }

/* ===== Status Help Dialog ===== */
.status-help-content { max-height:500px; overflow-y:auto; padding-right:10px; }
.status-help-content h4 { margin:20px 0 12px 0; color:#303133; font-weight:600; border-left:4px solid #409eff; padding-left:10px; }
.status-help-content h4:first-child { margin-top:0; }
.status-help-content ul { margin:0; padding-left:20px; color:#606266; font-size:14px; line-height:2; }
.status-flow { display:flex; align-items:center; flex-wrap:wrap; gap:8px; padding:16px; background-color:#f5f7fa; border-radius:8px; margin-bottom:8px; }
.flow-item { display:flex; align-items:center; gap:8px; }
.flow-arrow { color:#909399; font-size:16px; }

/* 卡片式样式使用全局 detail-page.scss */

/* 操作列按钮对齐：每行2个按钮，flex-wrap 自动换行，按钮自适应内容宽度 */
:deep(.col-action) { padding: 6px 4px !important; }
:deep(.col-action .cell) { display: flex; justify-content: center; padding: 0; }
.action-btn-row { display: inline-flex; flex-wrap: wrap; justify-content: center; gap: 0; }
:deep(.col-action .el-button) { padding: 2px 4px; margin: 0 2px; white-space: nowrap; justify-content: center; }
:deep(.col-action .el-button + .el-button) { margin-left: 2px; }
</style>
