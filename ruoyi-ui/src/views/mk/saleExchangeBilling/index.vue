<template>
  <div class="app-container mk-list-page">
    <div>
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
          <div class="control">
            <el-input v-model="queryParams.exchangeNo" placeholder="换货单号" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <div class="control">
            <el-input v-model="queryParams.customerName" placeholder="客户名称" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <div class="control">
            <el-input v-model="queryParams.orderNo" placeholder="关联订单" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <div class="control is-select">
            <el-select v-model="queryParams.status" placeholder="状态" clearable @change="onQueryStatusChange">
              <template #prefix><el-icon><Filter /></el-icon></template>
              <el-option v-for="s in statusTabList" :key="s.value" :label="s.label" :value="s.value" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <div class="control">
            <el-input v-model="queryParams.approveBy" placeholder="审批人" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <div class="control">
            <el-date-picker v-model="dateRange" type="daterange" range-separator="-" start-placeholder="创建时间起" end-placeholder="创建时间止" value-format="YYYY-MM-DD" style="width: 100%" @change="handleQuery" />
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

    <!-- ===== Table Section ===== -->
    <div class="surface">
      <!-- Status Tabs + Tip Pill -->
      <div class="status-tabs">
        <div class="tabs-track">
          <button class="status-tab" :class="{ 'is-active': activeStatusTab === 'all' }" @click="handleStatusTabClick('all')">
            <span class="dot"></span><span>全部</span><span class="count">{{ statusCounts.all }}</span>
          </button>
          <button v-for="s in statusTabList" :key="s.value"
            class="status-tab"
            :class="[s.cls, { 'is-active': activeStatusTab === s.value }]"
            @click="handleStatusTabClick(s.value)">
            <span class="dot"></span><span>{{ s.label }}</span><span class="count">{{ statusCounts[s.value] || 0 }}</span>
          </button>
        </div>
        <button class="tip-pill" @click="showStatusHelp = true">
          <el-icon><QuestionFilled /></el-icon>
          <span>业务操作说明</span>
        </button>
      </div>

      <!-- Toolbar -->
      <div class="toolbar">
        <div class="left">
          <button type="button" class="btn-soft is-primary" @click="openExchangeDialog">
            <el-icon><Plus /></el-icon> 发起换货
          </button>
          <button type="button" class="btn-soft is-danger-outline" :disabled="multiple" @click="handleBatchDelete">
            <el-icon><Delete /></el-icon> 删除
          </button>
          <div class="toolbar-divider"></div>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="mk_sale_exchange_columns" />
        </div>
      </div>

      <!-- Table -->
      <div class="table-wrap">
        <el-table ref="tableRef" border v-loading="loading" :data="pagedList" @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd" class="app-table">
          <el-table-column type="selection" width="55" align="center" />
          <el-table-column type="index" label="序号" :index="indexMethod" key="序号" :width="colWidth('序号', 70)" align="center" resizable />
          <el-table-column label="换货单号" prop="exchangeNo" key="exchangeNo" :width="colWidth('exchangeNo', 165)" resizable v-if="columns.exchangeNo.visible" class-name="col-mono">
            <template #default="scope"><span class="mono">{{ scope.row.exchangeNo }}</span></template>
          </el-table-column>
          <el-table-column label="关联订单" prop="orderNo" key="orderNo" :width="colWidth('orderNo', 165)" resizable v-if="columns.orderNo.visible" class-name="col-mono">
            <template #default="scope"><span class="mono">{{ scope.row.orderNo || '-' }}</span></template>
          </el-table-column>
          <el-table-column label="客户名称" prop="customerName" key="customerName" :min-width="colWidth('customerName', 180)" resizable show-overflow-tooltip v-if="columns.customerName.visible" />
          <el-table-column label="换回仓库" prop="outWarehouseName" key="outWarehouseName" :width="colWidth('outWarehouseName', 100)" resizable align="center" v-if="columns.outWarehouseName.visible" />
          <el-table-column label="换发仓库" prop="inWarehouseName" key="inWarehouseName" :width="colWidth('inWarehouseName', 100)" resizable align="center" v-if="columns.inWarehouseName.visible" />
          <el-table-column label="换回金额" prop="outAmount" key="outAmount" :width="colWidth('outAmount', 110)" resizable align="right" v-if="columns.outAmount.visible">
            <template #default="scope"><span class="rd-amount">￥{{ formatAmount(scope.row.outAmount) }}</span></template>
          </el-table-column>
          <el-table-column label="换发金额" prop="inAmount" key="inAmount" :width="colWidth('inAmount', 110)" resizable align="right" v-if="columns.inAmount.visible">
            <template #default="scope"><span class="rd-amount">￥{{ formatAmount(scope.row.inAmount) }}</span></template>
          </el-table-column>
          <el-table-column label="差额" prop="diffAmount" key="diffAmount" :width="colWidth('diffAmount', 120)" resizable align="right" v-if="columns.diffAmount.visible">
            <template #default="scope">
              <template v-if="Number(scope.row.diffAmount) > 0">
                <span class="diff-in">应收 {{ formatAmount(scope.row.diffAmount) }}</span>
              </template>
              <template v-else-if="Number(scope.row.diffAmount) < 0">
                <span class="diff-out">应付 {{ formatAmount(-Number(scope.row.diffAmount)) }}</span>
                <div v-if="String(scope.row.status) === '3'">
                  <el-tag v-if="String(scope.row.refundStatus) === '1'" size="small" type="info">已退款</el-tag>
                  <el-tag v-else-if="Number(scope.row.refundedAmount) > 0" size="small" type="warning">部分退款</el-tag>
                </div>
              </template>
              <span v-else>-</span>
            </template>
          </el-table-column>
          <el-table-column label="状态" prop="status" key="status" :width="colWidth('status', 100)" resizable align="center" v-if="columns.status.visible">
            <template #default="scope">
              <span class="badge" :class="badgeClass(scope.row)">
                <span class="dot"></span>{{ statusLabel(scope.row) }}
              </span>
            </template>
          </el-table-column>
          <el-table-column label="审批人" prop="approveBy" key="approveBy" :width="colWidth('approveBy', 95)" resizable align="center" v-if="columns.approveBy.visible">
            <template #default="scope">{{ scope.row.approveBy || '-' }}</template>
          </el-table-column>
          <el-table-column label="摘要" prop="summary" key="summary" :min-width="colWidth('summary', 160)" resizable show-overflow-tooltip v-if="columns.summary.visible">
            <template #default="scope">{{ scope.row.summary || '-' }}</template>
          </el-table-column>
          <el-table-column label="创建时间" prop="createTime" key="createTime" :width="colWidth('createTime', 150)" resizable align="center" v-if="columns.createTime.visible">
            <template #default="scope">{{ (scope.row.createTime || '').substring(0, 16) }}</template>
          </el-table-column>
          <el-table-column label="操作" :width="colWidth('操作', 390)" resizable align="center" fixed="right" class-name="col-action">
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="primary" icon="View" @click="handleView(scope.row)">详情</el-button>
                <el-button v-if="canVoid(scope.row)" link type="danger" icon="CircleClose" @click="handleVoidExchange(scope.row)" v-hasPermi="['marketing:exchange:approve']">作废</el-button>
                <el-button v-if="isEditable(scope.row)" link type="primary" icon="Edit" @click="editDraft(scope.row)">{{ isRejected(scope.row) ? '重新编辑' : '修改' }}</el-button>
                <el-button v-if="isEditable(scope.row)" link type="success" icon="Promotion" @click="handleSubmitApproval(scope.row)">提交审批</el-button>
                <el-button v-if="'0' === String(scope.row.status)" link type="warning" icon="Stamp" @click="handleApprove(scope.row)" v-hasPermi="['marketing:exchange:approve']">审批</el-button>
                <el-button v-if="canPost(scope.row)" link type="success" icon="Promotion" @click="handlePostExchange(scope.row)" v-hasPermi="['marketing:exchange:approve']">一键换货</el-button>
                <el-button v-if="canRefund(scope.row)" link type="danger" icon="RefreshLeft" @click="handleExchangeRefund(scope.row)" v-hasPermi="['marketing:exchange:approve', 'marketing:payment:edit']">退款</el-button>
                <el-button v-if="canPrintExchange(scope.row)" link type="warning" icon="Printer" @click="handlePrintExchange(scope.row)">打印换货单</el-button>
                <el-button v-if="isEditable(scope.row)" link type="danger" icon="Delete" @click="handleDeleteDraft(scope.row)">删除</el-button>
              </div>
            </template>
          </el-table-column>
        </el-table>
      </div>

      <pagination v-show="total > 0" :total="total" v-model:page="pageNum" v-model:limit="pageSize" />
    </div>
    </div><!-- /换货列表视图 -->

    <!-- ===== 状态流转帮助对话框 ===== -->
    <el-dialog v-model="showStatusHelp" title="销售换货业务操作说明" width="864px" append-to-body>
      <div class="status-help-content">
        <h4>一、业务状态流转图</h4>
        <div class="status-flow">
          <div class="flow-item">
            <el-tag type="info">草稿</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
          </div>
          <div class="flow-item">
            <el-tag type="primary">待审批</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
          </div>
          <div class="flow-item">
            <el-tag type="primary">审批通过</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
          </div>
          <div class="flow-item">
            <el-tag type="success">已完成</el-tag>
          </div>
        </div>
        <div class="status-flow" style="margin-top: 8px;">
          <div class="flow-item">
            <el-tag type="primary">待审批</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
          </div>
          <div class="flow-item">
            <el-tag type="danger">已驳回</el-tag>
            <el-tag size="small" type="info">修改后重提</el-tag>
          </div>
        </div>

        <h4>二、各状态说明</h4>
        <el-descriptions :column="1" border>
          <el-descriptions-item label="草稿">换货弹窗「保存（草稿）」后的状态，可修改、删除、提交审批</el-descriptions-item>
          <el-descriptions-item label="待审批">已提交审批，等待审批人审核。提交时系统校验换回/换发明细完整性</el-descriptions-item>
          <el-descriptions-item label="已驳回">审批未通过，可根据审批意见修改后重新提交</el-descriptions-item>
          <el-descriptions-item label="审批通过">审批通过，状态变为「审批通过」，此时库存未动；在列表对单据点「一键换货」才会换回入库、换发出库</el-descriptions-item>
          <el-descriptions-item label="已完成">已执行一键换货，换回已入库、换发已出库，单据转为「已完成」，不再显示「一键换货」按钮</el-descriptions-item>
        </el-descriptions>

        <h4>三、重点业务规则</h4>
        <div class="highlight-card">
          <p>• <strong>订单驱动：</strong>发起换货时选择已下单订单，自动带出客户与换回商品明细（原订单商品退回），可调整数量与单价；换发商品手动搜索添加，按商品默认售价带价</p>
          <p>• <strong>状态流转：</strong>草稿 → 待审批 →（审批通过）→ 一键换货 → 已完成。审批通过仅改状态、库存不动；只有「审批通过」状态才显示「一键换货」按钮，执行后单据转「已完成」并隐藏按钮，重复点击自动拦截</p>
          <p>• <strong>换回如何入库：</strong>点「一键换货」后，按「换回仓库」逐行入库，只需选仓库不用选库位，系统按「商品 + 仓库 + 空批次」聚合：同仓同批次已有库存行则累加数量，没有则新建一行</p>
          <p>• <strong>换发如何出库：</strong>按「换发仓库」逐行扣库：优先扣有货批次（按库存行顺序，空批次行最后），可用量 = 库存数量 − 锁定数量；库存不足部分扣入空批次行并允许为负（先出货后补货），无空批次行则自动新建负数库存行。换回、换发在同一事务内完成，要么全成要么全退</p>
          <p>• <strong>出入库流水：</strong>一键换货后可在「库存管理 → 出入库流水」看到成对记录：换回为「销售换货入库」（正数）、换发为「销售换货出库」（负数），均带变动前后库存和换货单号，点单号可跳回换货单</p>
          <p>• <strong>差额处理：</strong>换回与换发金额不等时自动计算差额，正数应收、负数应付</p>
          <p>• <strong>负库存政策：</strong>换发商品库存不足时先出货后补货（空批次欠货），不阻断业务</p>
          <p>• <strong>审批权限：</strong>审批操作需要「换货审批」权限（营销总监/管理员）</p>
        </div>
      </div>
      <template #footer>
        <el-button type="primary" @click="showStatusHelp = false">我知道了</el-button>
      </template>
    </el-dialog>

    <!-- ===== 换货弹窗（新增/编辑） ===== -->
    <el-dialog v-model="dialogOpen" width="1150px" append-to-body destroy-on-close draggable class="rd-dialog exchange-form-dialog" @close="resetDialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <path d="M17 2.1l4 4-4 4"/><path d="M3 11.9v-1a4 4 0 0 1 4-4h14"/><path d="M7 21.9l-4-4 4-4"/><path d="M21 12.1v1a4 4 0 0 1-4 4H3"/>
            </svg>
          </div>
          <span class="rd-detail-header-title">{{ dialogTitle }}</span>
          <div class="rd-detail-header-sub" v-if="exForm.exchangeNo">
            <span class="rd-detail-header-divider"></span>
            <span class="rd-detail-header-no">编号：{{ exForm.exchangeNo }}</span>
          </div>
        </div>
      </template>

      <el-form ref="exFormRef" :model="exForm" label-width="95px">
        <div class="rd-page">
          <!-- 换货基本信息 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('basic')">
              <div class="rd-card-title">
                <span class="rd-card-icon">
                  <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/></svg>
                </span>
                换货基本信息
              </div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.basic }" aria-label="折叠">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
              </button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.basic">
              <el-row :gutter="16">
                <el-col :span="8">
                  <el-form-item label="选择订单" prop="orderNo" required>
                    <el-input :model-value="exForm.orderNo" readonly placeholder="请选择订单" style="width:100%" @click="openOrderPicker">
                      <template #append><el-button icon="Search" @click="openOrderPicker" /></template>
                    </el-input>
                  </el-form-item>
                </el-col>
                <el-col :span="8">
                  <el-form-item label="客户">
                    <el-input :model-value="exForm.customerName" disabled placeholder="选择订单后自动带出" style="width:100%" />
                  </el-form-item>
                </el-col>
                <el-col :span="8">
                  <el-form-item label="换回仓库" required>
                    <el-select v-model="exForm.outWarehouseId" placeholder="选择退回入库仓库" style="width:100%">
                      <el-option v-for="w in warehouseOptions" :key="w.warehouseId" :label="w.warehouseName" :value="w.warehouseId" />
                    </el-select>
                  </el-form-item>
                </el-col>
                <el-col :span="8">
                  <el-form-item label="换发仓库" required>
                    <el-select v-model="exForm.inWarehouseId" placeholder="选择换发出库仓库" style="width:100%">
                      <el-option v-for="w in warehouseOptions" :key="w.warehouseId" :label="w.warehouseName" :value="w.warehouseId" />
                    </el-select>
                  </el-form-item>
                </el-col>
                <el-col :span="16">
                  <el-form-item label="摘要">
                    <el-input v-model="exForm.summary" placeholder="如：换货【口味调换】" style="width:100%" />
                  </el-form-item>
                </el-col>
              </el-row>
              <div class="rd-card-tip">换回商品由所选订单自动带出（原订单商品退回入库），可换数量 = 已发货 − 已退货 − 已换回，不可修改；换发商品从商品列表选择添加；提交审批后由审批人审核，通过后需在列表点「一键换货」才会过账</div>
            </div>
          </section>

          <!-- 换回商品 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('out')">
              <div class="rd-card-title">
                <span class="rd-card-icon">
                  <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="8" y1="6" x2="21" y2="6"/><line x1="8" y1="12" x2="21" y2="12"/><line x1="8" y1="18" x2="21" y2="18"/><line x1="3" y1="6" x2="3.01" y2="6"/><line x1="3" y1="12" x2="3.01" y2="12"/><line x1="3" y1="18" x2="3.01" y2="18"/></svg>
                </span>
                换回商品（退回入库 · 来自订单 {{ exForm.orderNo || '-' }}）
              </div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.out }" aria-label="折叠">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
              </button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.out">
              <el-table :data="exForm.outItems" border size="small" show-summary :summary-method="getSummary">
                <el-table-column type="index" label="序号" width="55" align="center" />
                <el-table-column prop="materialCode" label="商品编码" width="130">
                  <template #default="scope"><span class="mono">{{ scope.row.materialCode }}</span></template>
                </el-table-column>
                <el-table-column prop="materialName" label="商品名称" min-width="180" show-overflow-tooltip />
                <el-table-column prop="specModel" label="规格" min-width="95" show-overflow-tooltip />
                <el-table-column label="单位" width="70" align="center">
                  <template #default="scope">{{ unitLabel(scope.row.unit) }}</template>
                </el-table-column>
                <el-table-column label="可换数量" width="90" align="center">
                  <template #default="scope">{{ scope.row.orderQty != null ? scope.row.orderQty : '-' }}</template>
                </el-table-column>
                <el-table-column width="145" align="center">
                  <template #header><span>换回数量<i class="req-mark">*</i></span></template>
                  <template #default="scope">
                    <el-input-number v-model="scope.row.quantity" :min="1" :max="scope.row.orderQty != null ? scope.row.orderQty : undefined" :precision="0" controls-position="right" size="small" style="width:115px" @change="recalc(scope.row)" />
                  </template>
                </el-table-column>
                <el-table-column label="单价" width="120" align="center">
                  <template #default="scope">{{ formatAmount(scope.row.unitPrice) }}</template>
                </el-table-column>
                <el-table-column prop="subtotal" label="金额" width="100" align="right">
                  <template #default="scope">{{ formatAmount(scope.row.subtotal) }}</template>
                </el-table-column>
                <el-table-column label="操作" width="65" align="center">
                  <template #default="scope"><el-button link type="danger" icon="Delete" size="small" @click="exForm.outItems.splice(scope.$index, 1)">删除</el-button></template>
                </el-table-column>
              </el-table>
            </div>
          </section>

          <!-- 换发商品 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('in')">
              <div class="rd-card-title">
                <span class="rd-card-icon">
                  <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="18" height="18" rx="2" ry="2"/><line x1="12" y1="8" x2="12" y2="16"/><line x1="8" y1="12" x2="16" y2="12"/></svg>
                </span>
                换发商品（换发出库 · 手动录入）
              </div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.in }" aria-label="折叠">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
              </button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.in">
              <div class="add-row">
                <el-button type="primary" plain icon="Plus" @click="openInMaterialPicker">选择商品</el-button>
                <span class="add-row-tip">从商品明细列表选择需要换发的商品，选后按客户默认售价带出单价，未配置时默认取换回商品单价，可修改</span>
              </div>
              <el-table :data="exForm.inItems" border size="small" show-summary :summary-method="getSummary" style="margin-top:12px">
                <el-table-column type="index" label="序号" width="55" align="center" />
                <el-table-column prop="materialCode" label="商品编码" width="130">
                  <template #default="scope"><span class="mono">{{ scope.row.materialCode }}</span></template>
                </el-table-column>
                <el-table-column prop="materialName" label="商品名称" min-width="180" show-overflow-tooltip />
                <el-table-column prop="specModel" label="规格" min-width="95" show-overflow-tooltip />
                <el-table-column label="单位" width="70" align="center">
                  <template #default="scope">{{ unitLabel(scope.row.unit) }}</template>
                </el-table-column>
                <el-table-column width="130" align="center">
                  <template #header><span>数量<i class="req-mark">*</i></span></template>
                  <template #default="scope">
                    <el-input-number v-model="scope.row.quantity" :min="1" :precision="0" controls-position="right" size="small" style="width:105px" @change="recalc(scope.row)" />
                  </template>
                </el-table-column>
                <el-table-column label="单价" width="140" align="center">
                  <template #default="scope">
                    <el-input-number v-model="scope.row.unitPrice" :min="0" :precision="2" :controls="false" size="small" style="width:115px" @change="recalc(scope.row)" />
                  </template>
                </el-table-column>
                <el-table-column prop="subtotal" label="金额" width="100" align="right">
                  <template #default="scope">{{ formatAmount(scope.row.subtotal) }}</template>
                </el-table-column>
                <el-table-column label="操作" width="65" align="center">
                  <template #default="scope"><el-button link type="danger" icon="Delete" size="small" @click="exForm.inItems.splice(scope.$index, 1)">删除</el-button></template>
                </el-table-column>
              </el-table>
            </div>
          </section>

          <!-- 审批记录（驳回提示） -->
          <section class="rd-card" v-if="exForm.approveLogList && exForm.approveLogList.length">
            <div class="rd-card-header" @click="toggleCard('formAudit')">
              <div class="rd-card-title">
                <span class="rd-card-icon">
                  <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 11l3 3L22 4"/><path d="M21 12v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11"/></svg>
                </span>
                审批记录
              </div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.formAudit }" aria-label="折叠">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
              </button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.formAudit" style="display:block">
              <el-alert v-if="isRejected({ status: exForm.status })" type="warning" :closable="false" show-icon class="reject-alert">
                <template #title>该换货单已被驳回，请根据审批意见修改后重新提交</template>
              </el-alert>
              <div class="rd-timeline">
                <div class="rd-timeline-item" v-for="log in exForm.approveLogList" :key="log.logId">
                  <div class="rd-timeline-dot" :class="{ 'rd-timeline-dot--success': log.actionType === '2', 'rd-timeline-dot--error': log.actionType === '3' }"></div>
                  <div class="rd-timeline-content">
                    <div class="rd-timeline-header">
                      <span class="rd-timeline-title">
                        <el-tag v-if="log.actionType === '1'" type="primary" size="small" effect="light" round>提交审批</el-tag>
                        <el-tag v-else-if="log.actionType === '2'" type="success" size="small" effect="light" round>审批通过</el-tag>
                        <el-tag v-else-if="log.actionType === '3'" type="danger" size="small" effect="light" round>审批驳回</el-tag>
                      <el-tag v-else-if="log.actionType === '4'" type="info" size="small" effect="light" round>作废</el-tag>
                        <el-tag v-else-if="log.actionType === '4'" type="info" size="small" effect="light" round>作废</el-tag>
                      </span>
                      <span class="rd-timeline-time">{{ log.approveTime }}</span>
                    </div>
                    <div class="rd-timeline-body">
                      <div class="rd-item"><span class="rd-label">操作人</span><div class="rd-value">{{ log.approveBy || '-' }}</div></div>
                    </div>
                    <div class="rd-timeline-comment" v-if="log.approveOpinion">
                      <strong>审批意见：</strong>{{ log.approveOpinion }}
                    </div>
                  </div>
                </div>
              </div>
            </div>
          </section>
        </div>
      </el-form>

      <template #footer>
        <div class="dialog-footer">
          <div class="diff-line" v-if="exForm.outItems.length > 0 || exForm.inItems.length > 0">
            <span>换回合计：<b>￥{{ formatAmount(outTotal) }}</b></span>
            <span>换发合计：<b>￥{{ formatAmount(inTotal) }}</b></span>
            <span v-if="diffAmount !== 0">
              换货差额：<b :class="diffAmount > 0 ? 'diff-in' : 'diff-out'">{{ diffAmount > 0 ? '应收 ' + formatAmount(diffAmount) : '应付 ' + formatAmount(-diffAmount) }}</b>
            </span>
            <span class="tip" v-else>换回与换发金额相等，无差额</span>
          </div>
          <div class="footer-buttons">
            <el-button @click="dialogOpen = false">取 消</el-button>
            <el-button icon="Document" :loading="saving" @click="handleSaveDraft">保存（草稿）</el-button>
            <el-button type="primary" icon="Promotion" :loading="submitting" @click="handleSubmit">提交审批</el-button>
          </div>
        </div>
      </template>
    </el-dialog>

    <!-- ===== 审批弹窗 ===== -->
    <el-dialog v-model="approveOpen" width="1152px" append-to-body destroy-on-close draggable class="rd-dialog exchange-approve-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 11l3 3L22 4"/><path d="M21 12v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11"/></svg>
          </div>
          <span class="rd-detail-header-title">审批换货</span>
          <div class="rd-detail-header-sub" v-if="approveForm.exchangeNo">
            <span class="rd-detail-header-divider"></span>
            <span class="rd-detail-header-no">编号：{{ approveForm.exchangeNo }}</span>
          </div>
        </div>
      </template>

      <div class="rd-page">
        <!-- 单据信息 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('approveBasic')">
            <div class="rd-card-title">
              <span class="rd-card-icon">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/></svg>
              </span>
              单据信息
            </div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.approveBasic }" aria-label="折叠">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
            </button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.approveBasic">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">换货单号</span><div class="rd-value mono">{{ approveForm.exchangeNo || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">关联订单</span><div class="rd-value mono">{{ approveForm.orderNo || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">客户名称</span><div class="rd-value">{{ approveForm.customerName || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">换回仓库</span><div class="rd-value">{{ approveForm.outWarehouseName || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">换发仓库</span><div class="rd-value">{{ approveForm.inWarehouseName || '-' }}</div></div>
              <div class="rd-item">
                <span class="rd-label">换货差额</span>
                <div class="rd-value rd-value--large">
                  <span v-if="Number(approveForm.diffAmount) > 0" class="diff-in">应收 {{ formatAmount(approveForm.diffAmount) }}</span>
                  <span v-else-if="Number(approveForm.diffAmount) < 0" class="diff-out">应付 {{ formatAmount(-Number(approveForm.diffAmount)) }}</span>
                  <span v-else>无差额</span>
                </div>
              </div>
              <div class="rd-item rd-item--full" v-if="approveForm.summary"><span class="rd-label">摘要</span><div class="rd-value">{{ approveForm.summary }}</div></div>
            </div>
          </div>
        </section>

        <!-- 换回明细 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('approveOut')">
            <div class="rd-card-title">
              <span class="rd-card-icon">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="8" y1="6" x2="21" y2="6"/><line x1="8" y1="12" x2="21" y2="12"/><line x1="8" y1="18" x2="21" y2="18"/><line x1="3" y1="6" x2="3.01" y2="6"/><line x1="3" y1="12" x2="3.01" y2="12"/><line x1="3" y1="18" x2="3.01" y2="18"/></svg>
              </span>
              换回商品（一键换货时入库）
            </div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.approveOut }" aria-label="折叠">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
            </button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.approveOut">
            <el-table :data="approveForm.outItems" border size="small" show-summary :summary-method="getSummary">
              <el-table-column type="index" label="序号" width="55" align="center" />
              <el-table-column prop="materialCode" label="商品编码" width="130"><template #default="s"><span class="mono">{{ s.row.materialCode }}</span></template></el-table-column>
              <el-table-column prop="materialName" label="商品名称" min-width="170" show-overflow-tooltip />
              <el-table-column prop="specModel" label="规格" min-width="90" show-overflow-tooltip />
              <el-table-column label="单位" width="65" align="center"><template #default="s">{{ unitLabel(s.row.unit) }}</template></el-table-column>
              <el-table-column prop="quantity" label="数量" width="80" align="center" />
              <el-table-column label="单价" width="95" align="right"><template #default="s">{{ formatAmount(s.row.unitPrice) }}</template></el-table-column>
              <el-table-column label="金额" width="100" align="right"><template #default="s">{{ formatAmount(s.row.subtotal) }}</template></el-table-column>
            </el-table>
          </div>
        </section>

        <!-- 换发明细 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('approveIn')">
            <div class="rd-card-title">
              <span class="rd-card-icon">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="18" height="18" rx="2" ry="2"/><line x1="12" y1="8" x2="12" y2="16"/><line x1="8" y1="12" x2="16" y2="12"/></svg>
              </span>
              换发商品（一键换货时出库）
            </div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.approveIn }" aria-label="折叠">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
            </button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.approveIn">
            <el-table :data="approveForm.inItems" border size="small" show-summary :summary-method="getSummary">
              <el-table-column type="index" label="序号" width="55" align="center" />
              <el-table-column prop="materialCode" label="商品编码" width="130"><template #default="s"><span class="mono">{{ s.row.materialCode }}</span></template></el-table-column>
              <el-table-column prop="materialName" label="商品名称" min-width="170" show-overflow-tooltip />
              <el-table-column prop="specModel" label="规格" min-width="90" show-overflow-tooltip />
              <el-table-column label="单位" width="65" align="center"><template #default="s">{{ unitLabel(s.row.unit) }}</template></el-table-column>
              <el-table-column prop="quantity" label="数量" width="80" align="center" />
              <el-table-column label="单价" width="95" align="right"><template #default="s">{{ formatAmount(s.row.unitPrice) }}</template></el-table-column>
              <el-table-column label="金额" width="100" align="right"><template #default="s">{{ formatAmount(s.row.subtotal) }}</template></el-table-column>
            </el-table>
          </div>
        </section>

        <!-- 审批记录 -->
        <section class="rd-card" v-if="approveForm.approveLogList && approveForm.approveLogList.length">
          <div class="rd-card-header" @click="toggleCard('approveLog')">
            <div class="rd-card-title">
              <span class="rd-card-icon">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 11l3 3L22 4"/><path d="M21 12v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11"/></svg>
              </span>
              审批记录
            </div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.approveLog }" aria-label="折叠">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
            </button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.approveLog" style="display:block">
            <div class="rd-timeline">
              <div class="rd-timeline-item" v-for="log in approveForm.approveLogList" :key="log.logId">
                <div class="rd-timeline-dot" :class="{ 'rd-timeline-dot--success': log.actionType === '2', 'rd-timeline-dot--error': log.actionType === '3' }"></div>
                <div class="rd-timeline-content">
                  <div class="rd-timeline-header">
                    <span class="rd-timeline-title">
                      <el-tag v-if="log.actionType === '1'" type="primary" size="small" effect="light" round>提交审批</el-tag>
                      <el-tag v-else-if="log.actionType === '2'" type="success" size="small" effect="light" round>审批通过</el-tag>
                      <el-tag v-else-if="log.actionType === '3'" type="danger" size="small" effect="light" round>审批驳回</el-tag>
                      <el-tag v-else-if="log.actionType === '4'" type="info" size="small" effect="light" round>作废</el-tag>
                    </span>
                    <span class="rd-timeline-time">{{ log.approveTime }}</span>
                  </div>
                  <div class="rd-timeline-body">
                    <div class="rd-item"><span class="rd-label">操作人</span><div class="rd-value">{{ log.approveBy || '-' }}</div></div>
                  </div>
                  <div class="rd-timeline-comment" v-if="log.approveOpinion">
                    <strong>审批意见：</strong>{{ log.approveOpinion }}
                  </div>
                </div>
              </div>
            </div>
          </div>
        </section>

        <!-- 审批意见 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('approveOpinionCard')">
            <div class="rd-card-title">
              <span class="rd-card-icon">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><path d="M9 15l2 2 4-4"/></svg>
              </span>
              审批意见
            </div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.approveOpinionCard }" aria-label="折叠">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
            </button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.approveOpinionCard">
            <el-form label-width="95px">
              <el-form-item label="审批意见">
                <el-input v-model="approveOpinion" type="textarea" :rows="3" maxlength="500" show-word-limit
                  placeholder="可选填；通过时默认记录「审批通过」，驳回建议填写原因，便于修改后重新提交" />
              </el-form-item>
            </el-form>
          </div>
        </section>
      </div>

      <template #footer>
        <el-button type="success" icon="Check" :loading="approving" @click="submitApprove(true)">通 过</el-button>
        <el-button type="danger" icon="Close" :loading="approving" @click="submitApprove(false)">驳 回</el-button>
        <el-button @click="approveOpen = false">取 消</el-button>
      </template>
    </el-dialog>

    <!-- ===== 查看详情弹窗 ===== -->
    <el-dialog v-model="viewOpen" width="1150px" append-to-body destroy-on-close draggable class="rd-dialog exchange-detail-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"/><circle cx="12" cy="12" r="3"/>
            </svg>
          </div>
          <span class="rd-detail-header-title">换货详情</span>
          <div class="rd-detail-header-sub" v-if="viewForm.exchangeNo">
            <span class="rd-detail-header-divider"></span>
            <span class="rd-detail-header-no">编号：{{ viewForm.exchangeNo }}</span>
            <span class="badge" :class="badgeClass(viewForm)"><span class="dot"></span>{{ statusLabel(viewForm) }}</span>
          </div>
        </div>
      </template>

      <div class="rd-page">
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('viewBasic')">
            <div class="rd-card-title">
              <span class="rd-card-icon">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/></svg>
              </span>
              基本信息
            </div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.viewBasic }" aria-label="折叠">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
            </button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.viewBasic">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">换货单号</span><div class="rd-value mono">{{ viewForm.exchangeNo || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">关联订单</span><div class="rd-value mono">{{ viewForm.orderNo || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">客户名称</span><div class="rd-value">{{ viewForm.customerName || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">换回仓库</span><div class="rd-value">{{ viewForm.outWarehouseName || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">换发仓库</span><div class="rd-value">{{ viewForm.inWarehouseName || '-' }}</div></div>
              <div class="rd-item">
                <span class="rd-label">换货差额</span>
                <div class="rd-value rd-value--large">
                  <span v-if="Number(viewForm.diffAmount) > 0" class="diff-in">应收 {{ formatAmount(viewForm.diffAmount) }}</span>
                  <span v-else-if="Number(viewForm.diffAmount) < 0" class="diff-out">应付 {{ formatAmount(-Number(viewForm.diffAmount)) }}</span>
                  <span v-else>无差额</span>
                </div>
              </div>
              <div class="rd-item" v-if="viewForm.approveBy"><span class="rd-label">审批人</span><div class="rd-value">{{ viewForm.approveBy }}</div></div>
              <div class="rd-item" v-if="viewForm.approveTime"><span class="rd-label">审批时间</span><div class="rd-value">{{ viewForm.approveTime }}</div></div>
              <div class="rd-item"><span class="rd-label">创建人</span><div class="rd-value">{{ viewForm.createBy || '-' }}</div></div>
              <div class="rd-item rd-item--full" v-if="viewForm.summary"><span class="rd-label">摘要</span><div class="rd-value">{{ viewForm.summary }}</div></div>
            </div>
          </div>
        </section>

        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('viewOut')">
            <div class="rd-card-title">
              <span class="rd-card-icon">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="8" y1="6" x2="21" y2="6"/><line x1="8" y1="12" x2="21" y2="12"/><line x1="8" y1="18" x2="21" y2="18"/><line x1="3" y1="6" x2="3.01" y2="6"/><line x1="3" y1="12" x2="3.01" y2="12"/><line x1="3" y1="18" x2="3.01" y2="18"/></svg>
              </span>
              换回商品（入库）
            </div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.viewOut }" aria-label="折叠">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
            </button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.viewOut">
            <el-table :data="viewForm.outItems" border size="small" show-summary :summary-method="getSummary">
              <el-table-column type="index" label="序号" width="55" align="center" />
              <el-table-column prop="materialCode" label="商品编码" width="130"><template #default="s"><span class="mono">{{ s.row.materialCode }}</span></template></el-table-column>
              <el-table-column prop="materialName" label="商品名称" min-width="170" show-overflow-tooltip />
              <el-table-column prop="specModel" label="规格" min-width="90" show-overflow-tooltip />
              <el-table-column label="单位" width="65" align="center"><template #default="s">{{ unitLabel(s.row.unit) }}</template></el-table-column>
              <el-table-column prop="quantity" label="数量" width="80" align="center" />
              <el-table-column label="单价" width="95" align="right"><template #default="s">{{ formatAmount(s.row.unitPrice) }}</template></el-table-column>
              <el-table-column label="金额" width="100" align="right"><template #default="s">{{ formatAmount(s.row.subtotal) }}</template></el-table-column>
            </el-table>
          </div>
        </section>

        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('viewIn')">
            <div class="rd-card-title">
              <span class="rd-card-icon">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="18" height="18" rx="2" ry="2"/><line x1="12" y1="8" x2="12" y2="16"/><line x1="8" y1="12" x2="16" y2="12"/></svg>
              </span>
              换发商品（出库）
            </div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.viewIn }" aria-label="折叠">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
            </button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.viewIn">
            <el-table :data="viewForm.inItems" border size="small" show-summary :summary-method="getSummary">
              <el-table-column type="index" label="序号" width="55" align="center" />
              <el-table-column prop="materialCode" label="商品编码" width="130"><template #default="s"><span class="mono">{{ s.row.materialCode }}</span></template></el-table-column>
              <el-table-column prop="materialName" label="商品名称" min-width="170" show-overflow-tooltip />
              <el-table-column prop="specModel" label="规格" min-width="90" show-overflow-tooltip />
              <el-table-column label="单位" width="65" align="center"><template #default="s">{{ unitLabel(s.row.unit) }}</template></el-table-column>
              <el-table-column prop="quantity" label="数量" width="80" align="center" />
              <el-table-column label="单价" width="95" align="right"><template #default="s">{{ formatAmount(s.row.unitPrice) }}</template></el-table-column>
              <el-table-column label="金额" width="100" align="right"><template #default="s">{{ formatAmount(s.row.subtotal) }}</template></el-table-column>
            </el-table>
          </div>
        </section>

        <section class="rd-card" v-if="viewForm.approveLogList && viewForm.approveLogList.length">
          <div class="rd-card-header" @click="toggleCard('viewAudit')">
            <div class="rd-card-title">
              <span class="rd-card-icon">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 11l3 3L22 4"/><path d="M21 12v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11"/></svg>
              </span>
              审批记录
            </div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.viewAudit }" aria-label="折叠">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
            </button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.viewAudit" style="display:block">
            <div class="rd-timeline">
              <div class="rd-timeline-item" v-for="log in viewForm.approveLogList" :key="log.logId">
                <div class="rd-timeline-dot" :class="{ 'rd-timeline-dot--success': log.actionType === '2', 'rd-timeline-dot--error': log.actionType === '3' }"></div>
                <div class="rd-timeline-content">
                  <div class="rd-timeline-header">
                    <span class="rd-timeline-title">
                      <el-tag v-if="log.actionType === '1'" type="primary" size="small" effect="light" round>提交审批</el-tag>
                      <el-tag v-else-if="log.actionType === '2'" type="success" size="small" effect="light" round>审批通过</el-tag>
                      <el-tag v-else-if="log.actionType === '3'" type="danger" size="small" effect="light" round>审批驳回</el-tag>
                      <el-tag v-else-if="log.actionType === '4'" type="info" size="small" effect="light" round>作废</el-tag>
                    </span>
                    <span class="rd-timeline-time">{{ log.approveTime }}</span>
                  </div>
                  <div class="rd-timeline-body">
                    <div class="rd-item"><span class="rd-label">操作人</span><div class="rd-value">{{ log.approveBy || '-' }}</div></div>
                  </div>
                  <div class="rd-timeline-comment" v-if="log.approveOpinion">
                    <strong>审批意见：</strong>{{ log.approveOpinion }}
                  </div>
                </div>
              </div>
            </div>
          </div>
        </section>
      </div>

      <template #footer>
        <el-button @click="viewOpen = false">关 闭</el-button>
      </template>
    </el-dialog>

    <!-- 销售换货单打印预览（列表打印） -->
    <el-dialog v-model="printExchangeOpen" title="销售换货单" width="920px" append-to-body class="rd-dialog">
      <div id="exchange-bill-print" style="font-family:'Microsoft YaHei',sans-serif;padding:16px;color:#111;">
        <div style="text-align:center;font-size:24px;font-weight:700;letter-spacing:8px;margin-bottom:14px;">销 售 换 货 单</div>
        <div style="font-size:14px;line-height:2;margin-bottom:6px;">
          <span style="margin-right:28px;">单据编号：{{ printExchange.exchangeNo }}</span>
          <span>录单日期：{{ printExchange.date }}</span>
        </div>
        <div style="font-size:14px;line-height:2;margin-bottom:10px;">
          <span style="margin-right:24px;">换回仓库：{{ printExchange.outWarehouseName }}</span>
          <span style="margin-right:24px;">换发仓库：{{ printExchange.inWarehouseName }}</span>
          <span style="margin-right:24px;">客户名称：{{ printExchange.customerName }}</span>
          <span>摘要：{{ printExchange.summary || '-' }}</span>
        </div>
        <table style="width:100%;border-collapse:collapse;font-size:14px;">
          <thead>
            <tr>
              <th style="border:1px solid #444;padding:6px 10px;background:#eef3f9;">类别</th>
              <th style="border:1px solid #444;padding:6px 10px;background:#eef3f9;">商品名称</th>
              <th style="border:1px solid #444;padding:6px 10px;background:#eef3f9;">规格</th>
              <th style="border:1px solid #444;padding:6px 10px;background:#eef3f9;">单位</th>
              <th style="border:1px solid #444;padding:6px 10px;background:#eef3f9;">数量</th>
              <th style="border:1px solid #444;padding:6px 10px;background:#eef3f9;">单价</th>
              <th style="border:1px solid #444;padding:6px 10px;background:#eef3f9;">金额</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="(it, idx) in printExchange.items" :key="idx">
              <td style="border:1px solid #444;padding:6px 10px;text-align:center;">{{ it.type }}</td>
              <td style="border:1px solid #444;padding:6px 10px;">{{ it.name }}</td>
              <td style="border:1px solid #444;padding:6px 10px;">{{ it.spec || '-' }}</td>
              <td style="border:1px solid #444;padding:6px 10px;text-align:center;">{{ it.unit }}</td>
              <td style="border:1px solid #444;padding:6px 10px;text-align:right;">{{ it.quantity }}</td>
              <td style="border:1px solid #444;padding:6px 10px;text-align:right;">{{ formatAmount(it.unitPrice) }}</td>
              <td style="border:1px solid #444;padding:6px 10px;text-align:right;">{{ formatAmount(it.subtotal) }}</td>
            </tr>
          </tbody>
        </table>
        <div style="font-size:14px;font-weight:700;line-height:2;margin-top:10px;">
          换货差额：{{ printExchange.diffText }}　　收款金额：￥{{ formatAmount(printExchange.payAmount) }}　　总计大写：{{ printExchange.amountCN }}
        </div>
        <div style="font-size:13px;margin-top:12px;">制单人：{{ printExchange.createBy }}　　经办人：{{ printExchange.approveBy || printExchange.createBy }}　　打印日期：{{ printExchange.date }}</div>
        <div style="font-size:13px;margin-top:8px;">业务员：{{ printExchange.businessName || '—' }}　　收货人签字：{{ printExchange.receiverName ? printExchange.receiverName + '　' : '' }}＿＿＿＿＿＿</div>
      </div>
      <template #footer>
        <el-button @click="printExchangeOpen = false">关 闭</el-button>
        <el-button type="primary" @click="printExchangeBill">打 印</el-button>
      </template>
    </el-dialog>

    <!-- 换货差额退款对话框 -->
    <el-dialog v-model="refundOpen" width="840px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <rect x="2" y="6" width="20" height="12" rx="2"/>
              <circle cx="12" cy="12" r="2"/>
              <path d="M6 12h.01M18 12h.01"/>
            </svg>
          </div>
          <span class="rd-detail-header-title">退款</span>
          <div class="rd-detail-header-sub" v-if="refundSource.exchangeNo">
            <span class="rd-detail-header-divider"></span>
            <span class="rd-detail-header-no">编号：{{ refundSource.exchangeNo }}</span>
          </div>
        </div>
      </template>
      <el-form ref="refundFormRef" :model="refundFormData" :rules="refundRules" label-width="100px">
        <div class="rd-page">
          <!-- 换货信息 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('refundExchange')">
              <div class="rd-card-title">
                <span class="rd-card-icon">
                  <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/>
                    <polyline points="14 2 14 8 20 8"/>
                    <line x1="16" y1="13" x2="8" y2="13"/>
                    <line x1="16" y1="17" x2="8" y2="17"/>
                  </svg>
                </span>
                换货信息
              </div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.refundExchange }" aria-label="折叠">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
              </button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.refundExchange">
              <div class="rd-grid">
                <div class="rd-item"><span class="rd-label">换货单号</span><div class="rd-value">{{ refundSource.exchangeNo }}</div></div>
                <div class="rd-item"><span class="rd-label">客户名称</span><div class="rd-value">{{ refundSource.customerName || '-' }}</div></div>
                <div class="rd-item"><span class="rd-label">应付差额</span><div class="rd-value rd-value--large rd-amount">￥{{ formatAmount(-Number(refundSource.diffAmount || 0)) }}</div></div>
                <div class="rd-item"><span class="rd-label">已退金额</span><div class="rd-value rd-value--large rd-amount">￥{{ formatAmount(refundSource.refundedAmount || 0) }}</div></div>
              </div>
            </div>
          </section>

          <!-- 退款信息 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('refundInfo')">
              <div class="rd-card-title">
                <span class="rd-card-icon">
                  <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <rect x="2" y="6" width="20" height="12" rx="2"/>
                    <circle cx="12" cy="12" r="2"/>
                    <path d="M6 12h.01M18 12h.01"/>
                  </svg>
                </span>
                退款信息
              </div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.refundInfo }" aria-label="折叠">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
              </button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.refundInfo">
              <div v-if="Number(refundSource.refundedAmount || 0) > 0" style="margin-bottom: 10px; color: #909399; font-size: 13px;">
                已退 ￥{{ formatAmount(refundSource.refundedAmount) }}，本次最多可退 ￥{{ formatAmount(refundRemaining) }}
              </div>
              <el-row>
                <el-col :span="12"><el-form-item label="本次退款金额" prop="refundAmount"><el-input-number v-model="refundFormData.refundAmount" :min="0.01" :max="refundRemaining" :precision="2" :controls="false" style="width: 100%" /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="退款日期" prop="refundDate"><el-date-picker v-model="refundFormData.refundDate" type="date" value-format="YYYY-MM-DD" placeholder="选择日期" style="width: 100%" /></el-form-item></el-col>
              </el-row>
              <el-row>
                <el-col :span="12"><el-form-item label="退款方式" prop="paymentMethod"><el-select v-model="refundFormData.paymentMethod" placeholder="请选择退款方式" style="width: 100%"><el-option v-for="d in marketing_payment_method" :key="d.value" :label="d.label" :value="d.value" /></el-select></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="退款账户"><el-input v-model="refundFormData.bankAccount" placeholder="请输入退款账户" /></el-form-item></el-col>
              </el-row>
              <el-row>
                <el-col :span="24"><el-form-item label="凭证"><file-upload v-model="refundFormData.receiptAttachment" :fileSize="20" /></el-form-item></el-col>
              </el-row>
              <el-form-item label="备注">
                <el-input v-model="refundFormData.remark" type="textarea" :rows="2" placeholder="请输入备注" />
              </el-form-item>
            </div>
          </section>
        </div>
      </el-form>
      <template #footer>
        <el-button type="primary" @click="submitExchangeRefund">确认退款</el-button>
        <el-button @click="refundOpen = false">取 消</el-button>
      </template>
    </el-dialog>

    <!-- 换货单作废对话框 -->
    <el-dialog v-model="voidOpen" width="680px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <circle cx="12" cy="12" r="10"/>
              <line x1="15" y1="9" x2="9" y2="15"/>
              <line x1="9" y1="9" x2="15" y2="15"/>
            </svg>
          </div>
          <span class="rd-detail-header-title">作废换货单</span>
          <div class="rd-detail-header-sub" v-if="voidSource.exchangeNo">
            <span class="rd-detail-header-divider"></span>
            <span class="rd-detail-header-no">编号：{{ voidSource.exchangeNo }}</span>
          </div>
        </div>
      </template>
      <el-form ref="voidFormRef" :model="voidFormData" :rules="voidRules" label-width="100px">
        <div class="rd-page">
          <!-- 单据信息 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('voidBasic')">
              <div class="rd-card-title">
                <span class="rd-card-icon">
                  <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/>
                    <polyline points="14 2 14 8 20 8"/>
                    <line x1="16" y1="13" x2="8" y2="13"/>
                    <line x1="16" y1="17" x2="8" y2="17"/>
                  </svg>
                </span>
                单据信息
              </div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.voidBasic }" aria-label="折叠">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
              </button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.voidBasic">
              <div class="rd-grid">
                <div class="rd-item"><span class="rd-label">换货单号</span><div class="rd-value">{{ voidSource.exchangeNo || '-' }}</div></div>
                <div class="rd-item"><span class="rd-label">关联订单</span><div class="rd-value">{{ voidSource.orderNo || '-' }}</div></div>
                <div class="rd-item"><span class="rd-label">客户名称</span><div class="rd-value">{{ voidSource.customerName || '-' }}</div></div>
                <div class="rd-item"><span class="rd-label">当前状态</span><div class="rd-value">{{ statusLabel(voidSource) }}</div></div>
                <div class="rd-item"><span class="rd-label">换回仓库</span><div class="rd-value">{{ voidSource.outWarehouseName || '-' }}</div></div>
                <div class="rd-item"><span class="rd-label">换发仓库</span><div class="rd-value">{{ voidSource.inWarehouseName || '-' }}</div></div>
                <div class="rd-item"><span class="rd-label">应付差额</span><div class="rd-value rd-value--large rd-amount">￥{{ formatAmount(-Number(voidSource.diffAmount || 0)) }}</div></div>
                <div class="rd-item"><span class="rd-label">已退金额</span><div class="rd-value rd-value--large rd-amount">￥{{ formatAmount(voidSource.refundedAmount || 0) }}</div></div>
              </div>
            </div>
          </section>

          <!-- 作废信息 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('voidInfo')">
              <div class="rd-card-title">
                <span class="rd-card-icon">
                  <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <path d="M10.29 3.86L1.82 18a2 2 0 0 0 1.71 3h16.94a2 2 0 0 0 1.71-3L13.71 3.86a2 2 0 0 0-3.42 0z"/>
                    <line x1="12" y1="9" x2="12" y2="13"/>
                    <line x1="12" y1="17" x2="12.01" y2="17"/>
                  </svg>
                </span>
                作废信息
              </div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.voidInfo }" aria-label="折叠">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
              </button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.voidInfo">
              <el-alert v-if="String(voidSource.status) === '3'" type="warning" :closable="false" show-icon style="margin-bottom: 12px;"
                title="该换货单已完成，作废将反向过账：换回商品扣回库存、换发商品回补库存，并回滚换货差额；库存不足时按库存政策 wms.stock.allowNegative 处理（不允许负库存则拦截，允许则记负库存欠货）。" />
              <el-form-item label="作废原因" prop="voidReason">
                <el-input v-model="voidFormData.voidReason" type="textarea" :rows="3" maxlength="200" show-word-limit placeholder="请填写作废原因" />
              </el-form-item>
            </div>
          </section>
        </div>
      </el-form>
      <template #footer>
        <el-button type="primary" :loading="voidSubmitting" @click="submitVoidExchange">确认作废</el-button>
        <el-button @click="voidOpen = false">取 消</el-button>
      </template>
    </el-dialog>

    <!-- 订单选择弹窗 -->
    <order-picker ref="orderPickerRef" title="选择换货订单" biz-type="mk" :statuses="['3','4']" :request="fetchExchangeOrders" hint="仅显示部分出库 / 已出库且仍有可换商品的订单（已全部退回的订单不在列表中）" @confirm="onOrderPicked" />
    <!-- 换发商品选择弹窗 -->
    <material-picker ref="inMaterialPickerRef" term="商品" title="选择商品" :material-type-labels="['成品']" @confirm="onInMaterialConfirm" />
  </div>
</template>

<script setup name="MkSaleExchangeBilling">
import { ArrowDown, ArrowRight, QuestionFilled, Plus, Delete } from '@element-plus/icons-vue'
import { listExchange, getExchange, saveExchangeDraft, submitExchangeDraft, approveExchange, postExchange, deleteExchangeDraft, getDefaultPrice, listWarehouses, refundExchange, voidExchange } from '@/api/mk/tradeBilling'
import { getOrder, getOrderReturnableItems, listOrder, listBizOrderOptions } from '@/api/mk/order'
import { getCustomer } from '@/api/mk/customer'
import { listShipment } from '@/api/mk/shipment'
import OrderPicker from '@/components/OrderPicker/index.vue'
import MaterialPicker from '@/components/MaterialPicker/index.vue'
import { toRmbUpper } from '@/utils/rmb'
import { useColumnResize } from '@/composables/useColumnResize'
import { useRoute } from 'vue-router'

const route = useRoute()

const { proxy } = getCurrentInstance()
const { wms_unit, marketing_payment_method } = proxy.useDict('wms_unit', 'marketing_payment_method')
function unitLabel(unit) {
  if (unit == null || unit === '') return '-'
  const item = wms_unit.value.find(d => d.value == unit) || wms_unit.value.find(d => d.label == unit)
  if (item) return item.label
  return String(unit).trim() === '' ? '-' : unit
}

const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('mk_sale_exchange_index')

// ===== 列显隐配置（localStorage 持久化） =====
const defaultColumns = {
  exchangeNo: { label: '换货单号', visible: true },
  orderNo: { label: '关联订单', visible: true },
  customerName: { label: '客户名称', visible: true },
  outWarehouseName: { label: '换回仓库', visible: true },
  inWarehouseName: { label: '换发仓库', visible: true },
  outAmount: { label: '换回金额', visible: true },
  inAmount: { label: '换发金额', visible: true },
  diffAmount: { label: '差额', visible: true },
  status: { label: '状态', visible: true },
  approveBy: { label: '审批人', visible: true },
  summary: { label: '摘要', visible: true },
  createTime: { label: '创建时间', visible: true }
}
function loadColumnVisibility() {
  try {
    const saved = localStorage.getItem('mk_sale_exchange_columns')
    if (saved) {
      const parsed = JSON.parse(saved)
      const result = {}
      Object.keys(defaultColumns).forEach(key => {
        result[key] = { label: defaultColumns[key].label, visible: parsed[key] !== undefined ? parsed[key] : defaultColumns[key].visible }
      })
      return result
    }
  } catch (e) {}
  return { ...defaultColumns }
}
const columns = ref(loadColumnVisibility())

// ===== 列表与筛选 =====
const showSearch = ref(true)
const showAdvanced = ref(false)
const loading = ref(false)
const exchangeList = ref([])
const ids = ref([])
const multiple = ref(true)
const queryParams = reactive({ exchangeNo: undefined, customerName: undefined, orderNo: undefined, status: undefined, approveBy: undefined })
const dateRange = ref([])
const activeFilterCount = computed(() => {
  let count = 0
  if (queryParams.exchangeNo) count++
  if (queryParams.customerName) count++
  if (queryParams.orderNo) count++
  if (queryParams.status) count++
  if (queryParams.approveBy) count++
  if (dateRange.value && dateRange.value.length === 2) count++
  return count
})

// ===== 状态卡片统计 =====
const showStatusHelp = ref(false)
const activeStatusTab = ref('all')
const statusTabList = [
  { value: '4', label: '草稿', cls: 'tab-draft' },
  { value: '0', label: '待审批', cls: 'tab-audit' },
  { value: '1', label: '审批通过', cls: 'tab-approved' },
  { value: '3', label: '已完成', cls: 'tab-done' },
  { value: '2', label: '已驳回', cls: 'tab-reject' },
  { value: '9', label: '已作废', cls: 'tab-reject' }
]
const statusCounts = ref({ all: 0, '4': 0, '0': 0, '1': 0, '3': 0, '2': 0, '9': 0 })
function loadStatusCounts() {
  // 剔除状态条件统计全量，避免仅统计当前筛选结果
  const query = { ...queryParams, status: undefined }
  listExchange(query).then(res => {
    const counts = { all: 0, '4': 0, '0': 0, '1': 0, '3': 0, '2': 0, '9': 0 }
    const rows = res.data || []
    rows.forEach(row => {
      const s = String(row.status)
      if (counts[s] !== undefined) counts[s]++
    })
    counts.all = rows.length
    statusCounts.value = counts
  }).catch(() => { statusCounts.value = { all: 0 } })
}
function handleStatusTabClick(status) {
  activeStatusTab.value = status
  queryParams.status = status === 'all' ? undefined : status
  handleQuery()
}
function onQueryStatusChange() {
  activeStatusTab.value = queryParams.status || 'all'
  handleQuery()
}

function badgeClass(row) {
  if ('1' === String(row.isReversed)) return 'red'
  const map = { '4': 'amber', '0': 'blue', '1': 'blue', '3': 'green', '2': 'red' }
  return map[String(row.status)] || 'gray'
}
function statusLabel(row) {
  if ('1' === String(row.isReversed)) return '已冲红'
  const map = { '4': '草稿', '0': '待审批', '1': '审批通过', '3': '已完成', '2': '已驳回', '9': '已作废' }
  return map[String(row.status)] || '-'
}
/** 可作废：草稿/待审批/已驳回/审批通过/已完成，且未冲红、未发生差额退款 */
function canVoid(row) {
  if (!['0', '1', '2', '3', '4'].includes(String(row.status))) return false
  if ('1' === String(row.isReversed)) return false
  return !(row.refundedAmount && Number(row.refundedAmount) > 0)
}
/** 仅「审批通过」(status=1) 且未冲红可一键换货；过账后 status=3 自动隐藏按钮 */
function canPost(row) { return '1' === String(row.status) && '1' !== String(row.isReversed) }
/** 已完成且差额为应付（换回<换发）时可退款，全部退完后隐藏 */
function canRefund(row) {
  return '3' === String(row.status) && '1' !== String(row.isReversed)
    && Number(row.diffAmount) < 0 && String(row.refundStatus) !== '1'
}
/** 审批通过/已完成的换货单都允许打印（含已冲红单据） */
function canPrintExchange(row) { return ['1', '3'].indexOf(String(row.status)) >= 0 }
function isRejected(row) { return '2' === String(row.status) }
function isEditable(row) { return '4' === String(row.status) || '2' === String(row.status) }

// ===== 客户端分页 =====
const pageNum = ref(1)
const pageSize = ref(10)
const total = computed(() => exchangeList.value.length)
const pagedList = computed(() => {
  const start = (pageNum.value - 1) * pageSize.value
  return exchangeList.value.slice(start, start + pageSize.value)
})
function indexMethod(index) { return (pageNum.value - 1) * pageSize.value + index + 1 }

function formatAmount(val) {
  if (val == null || val === '') return '-'
  return Number(val).toLocaleString('zh-CN', { minimumFractionDigits: 2, maximumFractionDigits: 2 })
}

function getList() {
  loading.value = true
  const params = { ...queryParams }
  if (dateRange.value && dateRange.value.length === 2) {
    params.beginTime = dateRange.value[0]
    params.endTime = dateRange.value[1]
  }
  listExchange(params).then(res => {
    exchangeList.value = res.data || []
    loading.value = false
    applySavedWidths()
  }).catch(() => loading.value = false)
  loadStatusCounts()
}
function handleQuery() { pageNum.value = 1; getList() }
function resetQuery() {
  queryParams.exchangeNo = undefined
  queryParams.customerName = undefined
  queryParams.orderNo = undefined
  queryParams.status = undefined
  queryParams.approveBy = undefined
  dateRange.value = []
  activeStatusTab.value = 'all'
  handleQuery()
}

function handleSelectionChange(selection) { ids.value = selection.map(i => i.exchangeId); multiple.value = !selection.length }

// ===== 换货弹窗 =====
const dialogOpen = ref(false)
const dialogTitle = ref('发起换货')
const editingExchangeId = ref(null)
const exFormRef = ref(null)
const exForm = reactive({ exchangeId: null, exchangeNo: undefined, status: undefined, orderId: undefined, orderNo: undefined, customerId: undefined, customerName: undefined, outWarehouseId: undefined, inWarehouseId: undefined, summary: undefined, outItems: [], inItems: [], approveLogList: [] })
const inMaterialPickerRef = ref(null)
const warehouseOptions = ref([])
const saving = ref(false); const submitting = ref(false)
const collapsedCards = reactive({ basic: false, out: false, in: false, formAudit: false, approveBasic: false, approveOut: false, approveIn: false, approveLog: false, approveOpinionCard: false, viewBasic: false, viewOut: false, viewIn: false, viewAudit: false, refundExchange: false, refundInfo: false, voidBasic: false, voidInfo: false })
function toggleCard(name) { collapsedCards[name] = !collapsedCards[name] }

const outTotal = computed(() => exForm.outItems.reduce((s, r) => s + (r.unitPrice || 0) * (r.quantity || 0), 0))
const inTotal = computed(() => exForm.inItems.reduce((s, r) => s + (r.unitPrice || 0) * (r.quantity || 0), 0))
/** 差额 = 换发金额 − 换回金额（正数客户应付/应收，负数我方应退） */
const diffAmount = computed(() => inTotal.value - outTotal.value)

// ===== 订单选择与带出 =====
/** 换货订单弹框数据源：后端已过滤为部分出库/已出库且仍有可换商品 */
function fetchExchangeOrders(params) {
  return listBizOrderOptions('exchange').then(res => {
    let rows = res.data || []
    if (params && params.orderNo) rows = rows.filter(o => (o.orderNo || '').indexOf(params.orderNo) > -1)
    if (params && params.customerName) rows = rows.filter(o => (o.customerName || '').indexOf(params.customerName) > -1)
    return { rows }
  })
}

/** 打开订单选择弹框 */
function openOrderPicker() {
  proxy.$refs.orderPickerRef.open(exForm.orderId)
}

/** 选订单后带出客户与原订单明细作为换回商品 */
function onOrderPicked(order) {
  if (!order || !order.orderId) return
  if (exForm.outItems.length > 0 && editingExchangeId.value == null) {
    proxy.$modal.confirm('切换订单将重置换回明细，是否继续？').then(() => loadOrder(order.orderId)).catch(() => {})
    return
  }
  loadOrder(order.orderId)
}

function loadOrder(orderId) {
  getOrder(orderId).then(res => {
    const o = res.data || {}
    exForm.orderId = o.orderId
    exForm.orderNo = o.orderNo
    exForm.customerId = o.customerId
    exForm.customerName = o.customerName
    return getOrderReturnableItems(orderId)
  }).then(res => {
    const rows = (res && res.data) || []
    exForm.outItems = rows.filter(it => Number(it.returnableQty || 0) > 0).map(it => ({
      materialId: it.materialId,
      materialCode: it.materialCode,
      materialName: it.productName,
      specModel: it.productSpec,
      unit: it.unit,
      orderQty: Number(it.returnableQty || 0),
      quantity: Number(it.returnableQty || 0),
      unitPrice: it.unitPrice != null ? Number(it.unitPrice) : 0,
      subtotal: 0
    }))
    if (exForm.outItems.length === 0) proxy.$modal.msgWarning('该订单已无可换商品（已全部退货或换回）')
    exForm.outItems.forEach(recalc)
  })
}

// ===== 换发商品 =====
function openInMaterialPicker() {
  proxy.$refs.inMaterialPickerRef.open()
}

/** 换发商品初始单价：商品档案售价 → 成本价 → 换回同商品单价 → 换回首行单价，客户默认售价异步返回后再覆盖 */
function initInPrice(m) {
  if (m.salePrice != null) return Number(m.salePrice)
  if (m.costPrice != null) return Number(m.costPrice)
  const same = exForm.outItems.find(i => i.materialId === m.materialId)
  if (same && same.unitPrice != null) return Number(same.unitPrice)
  return exForm.outItems.length > 0 ? Number(exForm.outItems[0].unitPrice || 0) : 0
}

function onInMaterialConfirm(m) {
  if (!m || !m.materialId) return
  if (exForm.inItems.some(i => i.materialId === m.materialId)) { proxy.$modal.msgWarning('该商品已在换发明细中'); return }
  const row = {
    materialId: m.materialId, materialCode: m.materialCode, materialName: m.materialName, specModel: m.specModel, unit: m.unit,
    quantity: 1,
    unitPrice: initInPrice(m),
    subtotal: 0
  }
  exForm.inItems.push(row)
  recalc(row)
  if (exForm.customerId != null) {
    getDefaultPrice(exForm.customerId, m.materialId).then(res => {
      const data = res.data || {}
      if (data.defaultPrice != null) { row.unitPrice = Number(data.defaultPrice); recalc(row) }
    }).catch(() => {})
  }
}

function recalc(row) { row.subtotal = (row.unitPrice || 0) * (row.quantity || 0) }

function getSummary({ columns, data }) {
  const sums = []
  columns.forEach((col, i) => {
    if (i === 0) { sums[i] = '合计'; return }
    if (col.property === 'subtotal') { sums[i] = formatAmount(data.reduce((s, r) => s + (r.subtotal || 0), 0)) } else { sums[i] = '' }
  })
  return sums
}

// ===== 弹窗打开 / 草稿回显 =====
function openExchangeDialog() {
  editingExchangeId.value = null
  dialogTitle.value = '发起换货'
  resetDialog()
  applyDefaultExchangeWarehouses()
  dialogOpen.value = true
}

function editDraft(row) {
  resetDialog()
  getExchange(row.exchangeId).then(res => {
    const d = res.data || {}
    editingExchangeId.value = d.exchangeId
    exForm.exchangeId = d.exchangeId
    exForm.exchangeNo = d.exchangeNo
    exForm.status = d.status
    dialogTitle.value = (isRejected(d) ? '修改换货（已驳回，可修改后重新提交）' : '编辑换货草稿')
    exForm.orderId = null
    exForm.orderNo = d.orderNo
    exForm.customerId = d.customerId
    exForm.customerName = d.customerName
    exForm.outWarehouseId = d.outWarehouseId
    exForm.inWarehouseId = d.inWarehouseId
    exForm.summary = d.summary
    exForm.approveLogList = d.approveLogList || []
    exForm.outItems = (d.outItems || []).map(i => ({
      materialId: i.materialId, materialCode: i.materialCode, materialName: i.materialName, specModel: i.specModel, unit: i.unit,
      orderQty: Number(i.quantity), quantity: Number(i.quantity), unitPrice: Number(i.unitPrice), subtotal: 0
    }))
    exForm.inItems = (d.inItems || []).map(i => ({
      materialId: i.materialId, materialCode: i.materialCode, materialName: i.materialName, specModel: i.specModel, unit: i.unit,
      quantity: Number(i.quantity), unitPrice: Number(i.unitPrice), subtotal: 0
    }))
    exForm.outItems.forEach(recalc)
    exForm.inItems.forEach(recalc)
    // 回显时按订单补全「订单数量」，用于限定换回数量上限
    if (d.orderNo) {
      listOrder({ pageNum: 1, pageSize: 1, orderNo: d.orderNo }).then(r => {
        const o = (r.rows || [])[0]
        if (!o) return
        getOrder(o.orderId).then(gr => {
          const qtyMap = {}
          ;((gr.data || {}).itemList || []).forEach(it => { qtyMap[it.materialId] = Number(it.shippedQty || 0) })
          exForm.outItems.forEach(it => { if (qtyMap[it.materialId] > 0) it.orderQty = qtyMap[it.materialId] })
        })
      }).catch(() => {})
    }
    dialogOpen.value = true
  })
}

function validateDialog() {
  if (exForm.customerId == null) { proxy.$modal.msgWarning('请选择订单（客户由订单带出）'); return false }
  if (exForm.outWarehouseId == null || exForm.inWarehouseId == null) { proxy.$modal.msgWarning('请选择换回与换发仓库'); return false }
  if (exForm.outItems.length === 0 || exForm.inItems.length === 0) { proxy.$modal.msgWarning('换回与换发明细均不能为空'); return false }
  for (const it of [...exForm.outItems, ...exForm.inItems]) {
    if (!it.materialId || !it.quantity || it.quantity <= 0) { proxy.$modal.msgWarning('明细行的商品与数量必须有效'); return false }
  }
  const overIdx = exForm.outItems.findIndex(it => it.orderQty != null && Number(it.quantity) > Number(it.orderQty))
  if (overIdx > -1) { proxy.$modal.msgWarning('第 ' + (overIdx + 1) + ' 行换回数量不能大于可换数量'); return false }
  return true
}

function buildPayload() {
  return {
    exchangeId: editingExchangeId.value,
    customerId: exForm.customerId,
    orderNo: exForm.orderNo,
    outWarehouseId: exForm.outWarehouseId,
    inWarehouseId: exForm.inWarehouseId,
    summary: exForm.summary,
    outItems: exForm.outItems.map(i => ({ materialId: i.materialId, quantity: i.quantity, unitPrice: i.unitPrice })),
    inItems: exForm.inItems.map(i => ({ materialId: i.materialId, quantity: i.quantity, unitPrice: i.unitPrice }))
  }
}

function handleSaveDraft() {
  if (!validateDialog()) return
  saving.value = true
  saveExchangeDraft(buildPayload()).then(res => {
    proxy.$modal.msgSuccess('草稿已保存：' + (res.data && res.data.exchangeNo ? res.data.exchangeNo : ''))
    dialogOpen.value = false
    getList()
  }).catch(() => {}).finally(() => saving.value = false)
}

function handleSubmit() {
  if (!validateDialog()) return
  proxy.$modal.confirm('提交后将进入审批流程，审批通过后在列表执行「一键换货」才会换回入库与换发出库，是否确认？').then(() => {
    submitting.value = true
    if (editingExchangeId.value) {
      return submitExchangeDraft(editingExchangeId.value, buildPayload())
    }
    // 未保存过草稿：先存草稿再提交审批（草稿落库便于追溯）
    return saveExchangeDraft(buildPayload()).then(res => submitExchangeDraft(res.data.exchangeId, buildPayload()))
  }).then(res => {
    const d = res.data || {}
    proxy.$modal.alert(d.message || '已提交审批')
    dialogOpen.value = false
    getList()
  }).catch(() => {}).finally(() => submitting.value = false)
}

/** 列表行直接提交审批（草稿/已驳回）：取详情组装明细后送审 */
function handleSubmitApproval(row) {
  proxy.$modal.confirm('将换货单 ' + row.exchangeNo + ' 提交审批？审批通过后在列表执行一键换货。').then(() => {
    return getExchange(row.exchangeId).then(res => {
      const d = res.data || {}
      const payload = {
        exchangeId: d.exchangeId,
        customerId: d.customerId,
        orderNo: d.orderNo,
        outWarehouseId: d.outWarehouseId,
        inWarehouseId: d.inWarehouseId,
        summary: d.summary,
        outItems: (d.outItems || []).map(i => ({ materialId: i.materialId, quantity: Number(i.quantity), unitPrice: Number(i.unitPrice) })),
        inItems: (d.inItems || []).map(i => ({ materialId: i.materialId, quantity: Number(i.quantity), unitPrice: Number(i.unitPrice) }))
      }
      return submitExchangeDraft(d.exchangeId, payload)
    })
  }).then(res => {
    proxy.$modal.msgSuccess(res.data && res.data.message ? res.data.message : '已提交审批')
    getList()
  }).catch(() => {})
}

// ===== 审批 =====
const approveOpen = ref(false)
const approveForm = ref({})
const approveOpinion = ref('')
const approving = ref(false)

/** 打开审批弹窗 */
function handleApprove(row) {
  approveOpinion.value = ''
  getExchange(row.exchangeId).then(res => {
    approveForm.value = res.data || {}
    approveOpen.value = true
  })
}

/** 提交审批结果：通过（自动过账出入库）/ 驳回 */
function submitApprove(approved) {
  if (!approved && !approveOpinion.value) {
    proxy.$modal.confirm('未填写驳回意见，确定驳回该换货单？').then(() => doApprove(false)).catch(() => {})
    return
  }
  doApprove(approved)
}

function doApprove(approved) {
  approving.value = true
  approveExchange(approveForm.value.exchangeId, approved, approveOpinion.value || '').then(() => {
    proxy.$modal.msgSuccess(approved ? '审批通过，请在列表执行一键换货' : '已驳回，可修改后重新提交审批')
    approveOpen.value = false
    getList()
  }).catch(() => {}).finally(() => approving.value = false)
}

/** 列表操作：审批通过的换货单一键换货 */
function handlePostExchange(row) {
  proxy.$modal.confirm('确认对换货单 ' + row.exchangeNo + ' 执行一键换货？换回商品将退回入库、换发商品将出库。').then(() => {
    postExchange(row.exchangeId).then(() => {
      proxy.$modal.msgSuccess('一键换货成功，换回已入库、换发已出库')
      getList()
    })
  }).catch(e => { if (e !== 'cancel' && e !== 'close') { proxy.$modal.msgError('一键换货失败：' + (e?.message || e)) } })
}

// ===== 换货差额退款 =====
const refundOpen = ref(false)
const refundSource = ref({})
const refundFormRef = ref(null)
const refundFormData = ref({})
const refundRemaining = computed(() => {
  const payable = Math.abs(Number(refundSource.value.diffAmount || 0))
  const refunded = Number(refundSource.value.refundedAmount || 0)
  return Math.max(0, Number((payable - refunded).toFixed(2)))
})
const refundRules = {
  refundAmount: [{ required: true, message: '退款金额不能为空', trigger: 'blur' }],
  refundDate: [{ required: true, message: '请选择退款日期', trigger: 'change' }],
  paymentMethod: [{ required: true, message: '请选择退款方式', trigger: 'change' }]
}
function handleExchangeRefund(row) {
  refundSource.value = row
  refundFormData.value = {
    exchangeId: row.exchangeId,
    refundAmount: refundRemaining.value,
    refundDate: undefined,
    paymentMethod: undefined,
    bankAccount: undefined,
    receiptAttachment: undefined,
    remark: undefined
  }
  proxy.resetForm('refundFormRef')
  refundOpen.value = true
}
function submitExchangeRefund() {
  proxy.$refs['refundFormRef'].validate(valid => {
    if (!valid) return
    if (!refundFormData.value.refundAmount || refundFormData.value.refundAmount <= 0) {
      proxy.$modal.msgWarning('退款金额必须大于0')
      return
    }
    if (refundFormData.value.refundAmount > refundRemaining.value) {
      proxy.$modal.msgWarning('退款金额不能大于待退金额 ' + refundRemaining.value)
      return
    }
    refundExchange({ ...refundFormData.value }).then(() => {
      proxy.$modal.msgSuccess('退款登记成功')
      refundOpen.value = false
      getList()
    })
  })
}

// ===== 详情 =====
const viewOpen = ref(false)
const viewForm = ref({})
function handleView(row) {
  getExchange(row.exchangeId).then(res => {
    viewForm.value = res.data || {}
    viewOpen.value = true
  })
}

// ===== 列表打印销售换货单 =====
const printExchangeOpen = ref(false)
const printExchange = ref({})
function handlePrintExchange(row) {
  getExchange(row.exchangeId).then(res => {
    const d = res.data || {}
    const items = []
    const outs = d.outItems || []
    const ins = d.inItems || []
    outs.forEach(it => items.push({
      type: '换回', name: it.materialName || '-', spec: it.specModel, unit: unitLabel(it.unit),
      quantity: it.quantity, unitPrice: it.unitPrice, subtotal: it.subtotal
    }))
    ins.forEach(it => items.push({
      type: '换发', name: it.materialName || '-', spec: it.specModel, unit: unitLabel(it.unit),
      quantity: it.quantity, unitPrice: it.unitPrice, subtotal: it.subtotal
    }))
    const diff = Number(d.diffAmount || 0)
    const wName = (id) => {
      const w = warehouseOptions.value.find(x => x.warehouseId === id)
      return (w && w.warehouseName) || ''
    }
    const orderId = d.orderId || row.orderId
    printExchange.value = {
      exchangeNo: d.exchangeNo || row.exchangeNo,
      date: new Date().toISOString().slice(0, 10),
      outWarehouseName: d.outWarehouseName || row.outWarehouseName || wName(d.outWarehouseId) || '-',
      inWarehouseName: d.inWarehouseName || row.inWarehouseName || wName(d.inWarehouseId) || '-',
      customerName: d.customerName || row.customerName || '-',
      summary: d.summary || row.summary,
      items: items,
      diffText: diff > 0 ? '应收 ' + formatAmount(diff) : (diff < 0 ? '应付 ' + formatAmount(-diff) : '无差额'),
      payAmount: Math.abs(diff),
      amountCN: toRmbUpper(Math.abs(diff)),
      createBy: d.createBy || '-',
      approveBy: d.approveBy || '',
      // 业务员取客户的销售负责人
      businessName: '',
      // 收货人签字取发货单的收货人
      receiverName: ''
    }
    printExchangeOpen.value = true
    const customerId = d.customerId || row.customerId
    if (customerId) {
      getCustomer(customerId).then(cr => {
        printExchange.value.businessName = (cr.data && cr.data.userName) || ''
      }).catch(() => {})
    }
    if (orderId) {
      listShipment({ pageNum: 1, pageSize: 1, orderId }).then(sr => {
        const s = (sr.rows || [])[0]
        printExchange.value.receiverName = (s && s.receiverName) || ''
      }).catch(() => {})
    }
  })
}
function printExchangeBill() {
  const el = document.getElementById('exchange-bill-print')
  if (!el) return
  const w = window.open('', '_blank')
  w.document.write('<html><head><title>销售换货单</title><style>body{font-family:"Microsoft YaHei",sans-serif;}table{border-collapse:collapse;width:100%;}th,td{border:1px solid #444;padding:6px 10px;}</style></head><body>' + el.innerHTML + '</body></html>')
  w.document.close()
  w.print()
}

// ===== 删除 =====
function handleDeleteDraft(row) {
  proxy.$modal.confirm('确认删除换货单 ' + row.exchangeNo + ' ？').then(() => deleteExchangeDraft(row.exchangeId)).then(() => {
    proxy.$modal.msgSuccess('已删除')
    getList()
  }).catch(() => {})
}

function handleBatchDelete() {
  proxy.$modal.confirm('确认删除选中的 ' + ids.value.length + ' 条换货单？仅草稿与已驳回状态可删除。').then(() => {
    return Promise.allSettled(ids.value.map(id => deleteExchangeDraft(id)))
  }).then(results => {
    const ok = results.filter(r => r.status === 'fulfilled').length
    const fail = results.length - ok
    if (fail > 0) { proxy.$modal.msgWarning('已删除 ' + ok + ' 条，' + fail + ' 条失败（仅草稿/已驳回可删除）') }
    else { proxy.$modal.msgSuccess('已删除 ' + ok + ' 条') }
    getList()
  }).catch(() => {})
}

/** 作废换货单：已完成会反向过账回滚库存与差额；已退款由后端拦截 */
const voidOpen = ref(false)
const voidSource = ref({})
const voidFormRef = ref(null)
const voidFormData = ref({ exchangeId: null, voidReason: '' })
const voidSubmitting = ref(false)
const voidRules = {
  voidReason: [{ required: true, message: '请填写作废原因', trigger: 'blur' }]
}
function handleVoidExchange(row) {
  voidSource.value = row || {}
  voidFormData.value = { exchangeId: row.exchangeId, voidReason: '' }
  collapsedCards.voidBasic = false
  collapsedCards.voidInfo = false
  proxy.resetForm('voidFormRef')
  voidOpen.value = true
}
function submitVoidExchange() {
  proxy.$refs['voidFormRef'].validate(valid => {
    if (!valid) return
    voidSubmitting.value = true
    voidExchange(voidFormData.value.exchangeId, voidFormData.value.voidReason.trim()).then(() => {
      proxy.$modal.msgSuccess('作废成功，库存与换货差额已回滚')
      voidOpen.value = false
      getList()
    }).finally(() => {
      voidSubmitting.value = false
    })
  })
}

function resetDialog() {
  exForm.exchangeId = null
  exForm.exchangeNo = undefined
  exForm.status = undefined
  exForm.orderId = undefined
  exForm.orderNo = undefined
  exForm.customerId = undefined
  exForm.customerName = undefined
  exForm.outWarehouseId = undefined
  exForm.inWarehouseId = undefined
  exForm.summary = undefined
  exForm.outItems = []
  exForm.inItems = []
  exForm.approveLogList = []
}

/** 换回/换发仓库默认取成品库 */
function applyDefaultExchangeWarehouses() {
  const fg = warehouseOptions.value.find(w => (w.warehouseName || '').indexOf('成品库') > -1)
  if (!fg) return
  if (exForm.outWarehouseId == null) exForm.outWarehouseId = fg.warehouseId
  if (exForm.inWarehouseId == null) exForm.inWarehouseId = fg.warehouseId
}

listWarehouses({ pageNum: 1, pageSize: 99, status: '0' }).then(r => {
  warehouseOptions.value = r.rows || r.data || []
  applyDefaultExchangeWarehouses()
})
// 支持从库存流水/单据流水按换货单号跳转：自动过滤并打开对应换货单
// 页面被 keep-alive 缓存时不会重新挂载，需同时监听路由参数与 onActivated
const router = useRouter()
let openingExchangeNo = ''
function openExchangeByRoute() {
  const exchangeNo = route.query.exchangeNo ? String(route.query.exchangeNo) : ''
  if (!exchangeNo) { openingExchangeNo = ''; return }
  if (openingExchangeNo === exchangeNo) { return }
  openingExchangeNo = exchangeNo
  queryParams.exchangeNo = exchangeNo
  getList()
  listExchange({ ...queryParams }).then(res => {
    const row = (res.data || []).find(r => r.exchangeNo === exchangeNo)
    if (!row) { return }
    handleView(row)
    router.replace({ path: route.path, query: {} })
  }).catch(() => {})
}
if (route.query.exchangeNo) {
  openExchangeByRoute()
} else {
  getList()
}
watch(() => route.query.exchangeNo, openExchangeByRoute)
onActivated(openExchangeByRoute)
</script>

<style scoped>
/* 必填标识（红色星号） */
.req-mark { color: #f56c6c; font-style: normal; margin-left: 2px; font-weight: 600; }
.mono { font-family: Consolas, ui-monospace, monospace; }
.diff-in { color: #c0392b; font-weight: 600; }
.diff-out { color: #2e8b57; font-weight: 600; }
.dialog-footer { display: flex; justify-content: flex-end; align-items: center; gap: 16px; width: 100%; }
.diff-line { font-size: 13px; display: flex; align-items: center; gap: 20px; margin-right: auto; }
.diff-line b { font-feature-settings: 'tnum' 1; }
.footer-buttons { display: flex; gap: 8px; }
.add-row { display: flex; align-items: center; gap: 12px; margin-bottom: 12px; }
.add-row-tip { font-size: 12px; color: #909399; line-height: 1.5; }
.rd-card-tip { font-size: 12px; color: #909399; margin-bottom: 8px; line-height: 1.6; }
.reject-alert { margin-bottom: 12px; }
.badge { display: inline-flex; align-items: center; gap: 5px; }
.rd-detail-header-sub .badge { margin-left: 10px; }
.status-help-content { max-height: 500px; overflow-y: auto; padding-right: 10px; }
.status-help-content h4 { margin: 20px 0 12px 0; color: #303133; font-weight: 600; border-left: 4px solid #409eff; padding-left: 10px; }
.status-help-content h4:first-child { margin-top: 0; }
.status-help-content .status-flow { display: flex; align-items: center; flex-wrap: wrap; gap: 8px; padding: 16px; background-color: #f5f7fa; border-radius: 8px; margin-bottom: 8px; }
.status-help-content .flow-item { display: flex; align-items: center; gap: 8px; }
.status-help-content .flow-arrow { color: #909399; font-size: 16px; }
.status-help-content .highlight-card { background-color: #ecf5ff; border-radius: 8px; padding: 16px; border-left: 4px solid #409eff; }
.status-help-content .highlight-card p { margin: 6px 0; line-height: 1.6; font-size: 13px; color: #606266; }
</style>
