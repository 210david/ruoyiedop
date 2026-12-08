<template>
  <div class="app-container pms-order-page">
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
            <el-input v-model="queryParams.orderNo" placeholder="采购单号" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <div class="control">
            <el-input v-model="queryParams.supplierName" placeholder="供应商" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
        <div class="field">
          <div class="control is-select">
            <el-select v-model="queryParams.status" placeholder="状态" clearable @change="handleQuery">
              <el-option v-for="d in pms_order_status" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field">
          <div class="control">
            <el-input v-model="queryParams.contractNo" placeholder="关联合同" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <div class="control">
            <el-input v-model="queryParams.requestNo" placeholder="关联申请" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <div class="control is-select">
            <el-select v-model="queryParams.paymentMethod" placeholder="付款方式" clearable @change="handleQuery">
              <el-option v-for="d in wms_settlement_type" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <div class="control">
            <el-input v-model="queryParams.buyerName" placeholder="采购员" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <div class="control is-select">
            <el-select v-model="queryParams.settlementType" placeholder="结算方式" clearable @change="handleQuery">
              <el-option v-for="d in wms_payment_method" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <div class="control">
            <el-date-picker v-model="dateRange" type="daterange" range-separator="-" start-placeholder="预计到货日期起" end-placeholder="预计到货日期止" value-format="YYYY-MM-DD" style="width: 100%" />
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
      <!-- 状态标签栏 -->
      <div class="status-tabs">
        <div class="tabs-track">
          <button class="status-tab" :class="{ 'is-active': activeStatusTab === 'all' }" @click="handleStatusTabClick('all')">
            <span class="dot"></span>
            <span>全部</span>
            <span class="count">{{ statusCounts.all }}</span>
          </button>
          <button v-for="s in statusTabList" :key="s.value"
            class="status-tab"
            :class="[statusTabClass(s.value), { 'is-active': activeStatusTab === s.value }]"
            @click="handleStatusTabClick(s.value)">
            <span class="dot"></span>
            <span>{{ s.label }}</span>
            <span class="count">{{ statusCounts[s.value] || 0 }}</span>
          </button>
        </div>
        <button class="tip-pill" @click="showStatusHelp = true">
          <el-icon><WarningFilled /></el-icon>
          <span>业务操作说明</span>
        </button>
      </div>

      <!-- Toolbar -->
      <div class="toolbar">
        <div class="left">
          <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['pms:order:add']">新增</el-button>
          <button type="button" class="btn-soft is-danger-outline" :disabled="multiple" @click="handleDelete" v-hasPermi="['pms:order:remove']">
            <el-icon><Delete /></el-icon> 删除
          </button>
          <div class="toolbar-divider"></div>
          <button type="button" class="btn-soft is-outline" @click="handleExport" v-hasPermi="['pms:order:export']">
            <el-icon><Download /></el-icon> 导出
          </button>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="pms_order_columns" />
        </div>
      </div>

      <!-- Table -->
      <div class="table-wrap">
        <el-table ref="tableRef" border v-loading="loading" :data="list" @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd" @sort-change="handleSortChange" class="app-table">
          <el-table-column type="selection" width="55" align="center" />
          <el-table-column label="序号" type="index" key="序号" :width="colWidth('序号', 55)" resizable align="center" />
          <el-table-column label="采购单号" prop="orderNo" key="orderNo" :width="colWidth('orderNo', 180)" resizable sortable="custom" v-if="columns.orderNo.visible" />
          <el-table-column label="关联合同" prop="contractNo" key="contractNo" :width="colWidth('contractNo', 140)" resizable v-if="columns.contractNo.visible" />
          <el-table-column label="关联申请单号" prop="requestNo" key="requestNo" :width="colWidth('requestNo', 140)" resizable v-if="columns.requestNo.visible" />
          <el-table-column label="供应商" prop="supplierName" key="supplierName" :min-width="colWidth('supplierName', 240)" resizable show-overflow-tooltip v-if="columns.supplierName.visible" />
          <el-table-column label="状态" prop="status" key="status" :width="colWidth('status', 120)" resizable align="center" sortable="custom" v-if="columns.status.visible">
            <template #default="scope"><span class="badge" :class="badgeClass(scope.row.status)"><span class="dot"></span>{{ statusLabel(scope.row.status) }}</span></template>
          </el-table-column>
          <el-table-column label="采购类型" prop="purchaseType" key="purchaseType" :width="colWidth('purchaseType', 100)" resizable align="center" v-if="columns.purchaseType.visible">
            <template #default="scope">
              <span class="badge" :class="scope.row.purchaseType === '2' ? 'violet' : 'blue'">{{ scope.row.purchaseType === '2' ? '零散采购' : '正常采购' }}</span>
            </template>
          </el-table-column>
          <el-table-column label="预计到货日期" prop="orderDate" key="orderDate" :width="colWidth('orderDate', 130)" resizable align="center" sortable="custom" v-if="columns.orderDate.visible" />
          <el-table-column label="总数量" prop="totalQty" key="totalQty" :width="colWidth('totalQty', 110)" resizable align="right" sortable="custom" v-if="columns.totalQty.visible" />
          <el-table-column label="总金额" prop="totalAmount" key="totalAmount" :width="colWidth('totalAmount', 130)" resizable align="right" sortable="custom" v-if="columns.totalAmount.visible">
            <template #default="scope"><span class="rd-amount">{{ formatMoney(scope.row.totalAmount) }}</span></template>
          </el-table-column>
          <el-table-column label="已收货金额" prop="receivedAmount" key="receivedAmount" :width="colWidth('receivedAmount', 130)" resizable align="right" v-if="columns.receivedAmount.visible">
            <template #default="scope"><span class="rd-amount">{{ formatMoney(scope.row.receivedAmount) }}</span></template>
          </el-table-column>
          <el-table-column label="已付金额" prop="paidAmount" key="paidAmount" :width="colWidth('paidAmount', 130)" resizable align="right" v-if="columns.paidAmount.visible">
            <template #default="scope"><span class="rd-amount" :style="{ color: scope.row.paidAmount > 0 ? '#67c23a' : '' }">{{ formatMoney(scope.row.paidAmount) }}</span></template>
          </el-table-column>
          <el-table-column label="未付金额" prop="orderUnpaidAmount" key="orderUnpaidAmount" :width="colWidth('orderUnpaidAmount', 130)" resizable align="right" v-if="columns.orderUnpaidAmount.visible">
            <template #default="scope"><span class="rd-amount" :style="{ color: (scope.row.totalAmount - scope.row.paidAmount) > 0 ? '#f56c6c' : '#67c23a' }">{{ formatMoney((scope.row.totalAmount || 0) - (scope.row.paidAmount || 0)) }}</span></template>
          </el-table-column>
          <el-table-column label="采购员" prop="buyerName" key="buyerName" :width="colWidth('buyerName', 120)" resizable v-if="columns.buyerName.visible" />
          <el-table-column label="关联项目" prop="sourceProjectNo" key="sourceProjectNo" :width="colWidth('sourceProjectNo', 150)" resizable show-overflow-tooltip v-if="columns.sourceProjectNo.visible">
            <template #default="scope">
              <span v-if="scope.row.sourceProjectNo" class="col-mono">{{ scope.row.sourceProjectNo }}</span>
              <span v-else class="muted-dash">—</span>
            </template>
          </el-table-column>
          <el-table-column label="付款方式" prop="paymentMethod" key="paymentMethod" :width="colWidth('paymentMethod', 120)" resizable align="center" v-if="columns.paymentMethod.visible">
            <template #default="scope"><span class="badge blue">{{ paymentMethodLabel(scope.row.paymentMethod) }}</span></template>
          </el-table-column>
          <el-table-column label="创建时间" prop="createTime" key="createTime" :width="colWidth('createTime', 180)" resizable align="center" sortable="custom" v-if="columns.createTime.visible" />
          <el-table-column label="操作" width="175" align="center" fixed="right" class-name="col-action">
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="primary" icon="View" @click="handleView(scope.row)">查看</el-button>
                <el-button link type="warning" icon="Printer" @click="handlePrint(scope.row)" v-if="['3','4','5'].includes(String(scope.row.status))">打印</el-button>
                <el-button link type="primary" icon="Edit" @click="handleUpdate(scope.row)" v-hasPermi="['pms:order:edit']" v-if="scope.row.status === '0' || scope.row.status === '7'">修改</el-button>
                <el-button link type="primary" icon="Promotion" @click="handleSubmit(scope.row)" v-hasPermi="['pms:order:edit']" v-if="scope.row.status === '0' || scope.row.status === '7'">提交</el-button>
                <el-button link type="primary" icon="Check" @click="handleAudit(scope.row)" v-hasPermi="['pms:order:approve']" v-if="scope.row.status === '1'">审批</el-button>
                <el-button link type="success" icon="Box" @click="handleStockIn(scope.row)" v-hasPermi="['pms:order:edit']" v-if="scope.row.status === '3' || scope.row.status === '4'">一键入库</el-button>
                <el-button link type="danger" icon="RefreshLeft" @click="handleRedReverse(scope.row)" v-hasPermi="['pms:order:red']" v-if="scope.row.status === '4' || scope.row.status === '5'">冲红</el-button>
                <el-button link type="danger" icon="Delete" @click="handleDelete(scope.row)" v-hasPermi="['pms:order:remove']" v-if="scope.row.status === '0'">删除</el-button>
              </div>
            </template>
          </el-table-column>
        </el-table>
      </div>

      <!-- Pagination -->
      <pagination v-show="total > 0" :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
    </div>

    <!-- 采购进货单打印预览 -->
    <el-dialog v-model="printOpen" title="采购进货单" width="880px" append-to-body class="rd-dialog">
      <div id="pms-order-bill-print" style="font-family:'Microsoft YaHei',sans-serif;padding:16px;color:#111;">
        <div style="text-align:center;font-size:24px;font-weight:700;letter-spacing:8px;margin-bottom:14px;">采 购 进 货 单</div>
        <div style="font-size:14px;line-height:2;margin-bottom:6px;">
          <span style="margin-right:28px;">单据编号：{{ printOrder.orderNo }}</span>
          <span style="margin-right:28px;">录单日期：{{ printOrder.date }}</span>
          <span>预计到货：{{ printOrder.orderDate || '-' }}</span>
        </div>
        <div style="font-size:14px;line-height:2;margin-bottom:10px;">
          <span style="margin-right:24px;">供应商：{{ printOrder.supplierName || '-' }}</span>
          <span style="margin-right:24px;">采购员：{{ printOrder.buyerName || '-' }}</span>
          <span>付款方式：{{ printOrder.paymentMethod || '-' }}</span>
        </div>
        <table style="width:100%;border-collapse:collapse;font-size:14px;">
          <thead>
            <tr>
              <th style="border:1px solid #444;padding:6px 10px;background:#eef3f9;">序号</th>
              <th style="border:1px solid #444;padding:6px 10px;background:#eef3f9;">物料编码</th>
              <th style="border:1px solid #444;padding:6px 10px;background:#eef3f9;">物料名称</th>
              <th style="border:1px solid #444;padding:6px 10px;background:#eef3f9;">规格型号</th>
              <th style="border:1px solid #444;padding:6px 10px;background:#eef3f9;">单位</th>
              <th style="border:1px solid #444;padding:6px 10px;background:#eef3f9;">数量</th>
              <th style="border:1px solid #444;padding:6px 10px;background:#eef3f9;">单价</th>
              <th style="border:1px solid #444;padding:6px 10px;background:#eef3f9;">金额</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="(it, idx) in printOrder.items" :key="idx">
              <td style="border:1px solid #444;padding:6px 10px;text-align:center;">{{ idx + 1 }}</td>
              <td style="border:1px solid #444;padding:6px 10px;">{{ it.materialCode || '-' }}</td>
              <td style="border:1px solid #444;padding:6px 10px;">{{ it.materialName }}</td>
              <td style="border:1px solid #444;padding:6px 10px;">{{ it.specModel || '-' }}</td>
              <td style="border:1px solid #444;padding:6px 10px;text-align:center;">{{ unitLabel(it.unit) }}</td>
              <td style="border:1px solid #444;padding:6px 10px;text-align:right;">{{ it.qty }}</td>
              <td style="border:1px solid #444;padding:6px 10px;text-align:right;">{{ formatMoney(it.unitPrice) }}</td>
              <td style="border:1px solid #444;padding:6px 10px;text-align:right;">{{ formatMoney(it.amount) }}</td>
            </tr>
          </tbody>
          <tfoot>
            <tr><td colspan="8" style="border:1px solid #444;padding:6px 10px;font-weight:700;">合计数量：{{ printOrder.totalQty }}　　小计：￥{{ formatMoney(printOrder.totalAmount) }}　　总计大写：{{ printOrder.amountCN }}</td></tr>
          </tfoot>
        </table>
        <div style="font-size:13px;margin-top:14px;">制单人：{{ printOrder.operName }}　　采购员：{{ printOrder.buyerName || '—' }}　　供应商签字：＿＿＿＿＿＿　　收货人签字：＿＿＿＿＿＿　　打印日期：{{ printOrder.printDate }}</div>
      </div>
      <template #footer>
        <el-button @click="printOpen = false">关 闭</el-button>
        <el-button type="primary" @click="printOrderBill">打 印</el-button>
      </template>
    </el-dialog>

    <!-- 添加/修改对话框 -->
    <el-dialog v-model="open" width="1166px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M6 2L3 6v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V6l-3-4z"/><line x1="3" y1="6" x2="21" y2="6"/><path d="M16 10a4 4 0 0 1-8 0"/></svg>
          </div>
          <span class="rd-detail-header-title">{{ title }}</span>
          <div class="rd-detail-header-sub" v-if="form.orderNo">
            <div class="rd-detail-header-divider"></div>
            <span class="rd-detail-header-no">编号：{{ form.orderNo }}</span>
          </div>
        </div>
      </template>
      <el-form ref="orderRef" :model="form" :rules="rules" label-width="110px">
        <div class="rd-page">
          <!-- 基本信息 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('c1')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/></svg></span>基本信息</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c1 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.c1">
              <el-row :gutter="20">
                <el-col :span="12">
                  <el-form-item label="采购单号" prop="orderNo">
                    <el-input v-model="form.orderNo" placeholder="保存后自动生成" disabled />
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="预计到货日期" prop="orderDate">
                    <el-date-picker v-model="form.orderDate" type="date" placeholder="请选择" value-format="YYYY-MM-DD" style="width: 100%" />
                  </el-form-item>
                </el-col>
              </el-row>
              <el-row :gutter="20">
                <el-col :span="12">
                  <el-form-item prop="contractId">
                    <template #label>
                      <span>关联合同</span>
                      <el-tooltip content="仅可选择审批通过且已生效的合同" placement="top">
                        <el-icon class="rd-form-tip"><question-filled /></el-icon>
                      </el-tooltip>
                    </template>
                    <el-input v-model="form.contractNo" readonly placeholder="请选择合同" style="width: 100%" @click="openContractPicker">
                      <template v-if="form.contractNo" #append><el-button icon="CircleClose" @click.stop="clearContract" /></template>
                      <template v-else #append><el-button icon="Search" @click="openContractPicker" /></template>
                    </el-input>
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item prop="requestId" label-width="130px">
                    <template #label>
                      <span>关联申请单号</span>
                      <el-tooltip content="仅可选择审批通过的采购申请；选择后将自动带出申请物料明细" placement="top">
                        <el-icon class="rd-form-tip"><question-filled /></el-icon>
                      </el-tooltip>
                    </template>
                    <el-input v-model="form.requestNo" readonly placeholder="可选，选择后自动带出明细" style="width: 100%" @click="openRequestPicker">
                      <template v-if="form.requestNo" #append><el-button icon="CircleClose" @click.stop="clearRequest" /></template>
                      <template v-else #append><el-button icon="Search" @click="openRequestPicker" /></template>
                    </el-input>
                  </el-form-item>
                </el-col>
              </el-row>
            </div>
          </section>
          <!-- 供应商与采购员 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('c5')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M23 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/></svg></span>供应商与采购员</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c5 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.c5">
              <el-row :gutter="20">
                <el-col :span="12">
                  <el-form-item label="供应商" prop="supplierName">
                    <el-input v-model="form.supplierName" readonly placeholder="请选择供应商" style="width: 100%" @click="openSupplierPicker">
                      <template #append>
                        <el-button icon="Search" @click="openSupplierPicker" />
                      </template>
                      <template #suffix>
                        <el-icon v-if="form.supplierName" class="clear-icon" @click.stop="clearSupplier"><CircleClose /></el-icon>
                      </template>
                    </el-input>
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="采购员" prop="buyerName">
                    <el-input v-model="form.buyerName" readonly placeholder="请选择采购员" style="width: 100%" @click="openUserPicker">
                      <template #append>
                        <el-button icon="Search" @click="openUserPicker" />
                      </template>
                      <template #suffix>
                        <el-icon v-if="form.buyerName" class="clear-icon" @click.stop="clearBuyer"><CircleClose /></el-icon>
                      </template>
                    </el-input>
                  </el-form-item>
                </el-col>
              </el-row>
            </div>
          </section>
          <!-- 采购明细 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('c2')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="8" y1="6" x2="21" y2="6"/><line x1="8" y1="12" x2="21" y2="12"/><line x1="8" y1="18" x2="21" y2="18"/><line x1="3" y1="6" x2="3.01" y2="6"/><line x1="3" y1="12" x2="3.01" y2="12"/><line x1="3" y1="18" x2="3.01" y2="18"/></svg></span>采购明细</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c2 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.c2">
              <el-row :gutter="10" class="mb8">
                <el-col :span="1.5"><el-button type="primary" plain icon="Plus" size="small" @click="handleAddDetail">添加明细</el-button></el-col>
              </el-row>
              <el-table :data="form.detailList" border size="small">
                <el-table-column label="序号" type="index" key="序号" :width="colWidth('序号', 85)" align="center" resizable />
                <el-table-column prop="materialId" min-width="200">
                  <template #header><span>物料<i class="req-mark">*</i></span></template>
                  <template #default="scope">
                    <el-input :model-value="scope.row.materialCode ? scope.row.materialCode + ' - ' + scope.row.materialName : ''" readonly size="small" placeholder="请选择物料" style="width: 100%" @click="openMaterialPicker(scope.$index)">
                      <template v-if="scope.row.materialCode" #append><el-button icon="CircleClose" size="small" @click.stop="clearMaterial(scope.$index)" /></template>
                      <template v-else #append><el-button icon="Search" size="small" @click="openMaterialPicker(scope.$index)" /></template>
                    </el-input>
                  </template>
                </el-table-column>
                <el-table-column label="规格型号" prop="specModel" min-width="120">
                  <template #default="scope"><span>{{ scope.row.specModel }}</span></template>
                </el-table-column>
                <el-table-column label="单位" prop="unit" width="90">
                  <template #default="scope">
                    <el-select v-model="scope.row.unit" size="small" placeholder="单位" style="width: 100%">
                      <el-option v-for="d in wms_unit" :key="d.value" :label="d.label" :value="d.value" />
                    </el-select>
                  </template>
                </el-table-column>
                <el-table-column prop="qty" width="100">
                  <template #header><span>数量<i class="req-mark">*</i></span></template>
                  <template #default="scope"><el-input-number v-model="scope.row.qty" :precision="2" :min="0" :controls="false" size="small" style="width: 90px" @change="calcDetailAmount(scope.row)" /></template>
                </el-table-column>
                <el-table-column prop="unitPrice" width="110">
                  <template #header><span>单价<i class="req-mark">*</i></span></template>
                  <template #default="scope"><el-input-number v-model="scope.row.unitPrice" :precision="2" :min="0" :controls="false" size="small" style="width: 100px" @change="calcDetailAmount(scope.row)" /></template>
                </el-table-column>
                <el-table-column label="金额" prop="amount" width="110" align="right">
                  <template #default="scope"><span class="rd-amount">{{ formatMoney(scope.row.amount) }}</span></template>
                </el-table-column>
                <el-table-column label="操作" width="80" align="center">
                  <template #default="scope"><el-button link type="danger" icon="Delete" size="small" @click="handleDeleteDetail(scope.$index)">删除</el-button></template>
                </el-table-column>
              </el-table>
              <div class="detail-summary" v-if="form.detailList && form.detailList.length > 0">
                <span>合计：总数量 {{ totalQuantity }} | 总金额 <span class="rd-amount">{{ formatMoney(totalAmount) }}</span></span>
              </div>
            </div>
          </section>
          <!-- 付款与结算 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('c6')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="1" y="4" width="22" height="16" rx="2" ry="2"/><line x1="1" y1="10" x2="23" y2="10"/></svg></span>付款与结算</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c6 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.c6">
              <el-row :gutter="20">
                <el-col :span="12">
                  <el-form-item label="付款方式" prop="paymentMethod">
                    <el-select v-model="form.paymentMethod" placeholder="请选择" style="width: 100%">
                      <el-option v-for="d in wms_settlement_type" :key="d.value" :label="d.label" :value="d.value" />
                    </el-select>
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="账期天数" prop="paymentDays">
                    <el-input-number v-model="form.paymentDays" :min="0" :max="365" style="width: 100%" />
                  </el-form-item>
                </el-col>
              </el-row>
              <el-row :gutter="20">
                <el-col :span="12">
                  <el-form-item label="结算方式" prop="settlementType">
                    <el-select v-model="form.settlementType" placeholder="请选择" style="width: 100%" @change="onSettlementTypeChange">
                      <el-option v-for="d in wms_payment_method" :key="d.value" :label="d.label" :value="d.value" />
                    </el-select>
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="总金额" prop="totalAmount">
                    <el-input-number v-model="form.totalAmount" :precision="2" :min="0" disabled style="width: 100%" />
                  </el-form-item>
                </el-col>
              </el-row>
            </div>
          </section>
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('c0')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="12" y1="16" x2="12" y2="12"/><line x1="12" y1="8" x2="12.01" y2="8"/></svg></span>其他信息</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c0 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.c0">
              <el-row :gutter="20">
                <el-col :span="24">
                  <el-form-item label="备注" prop="remark">
                    <el-input v-model="form.remark" type="textarea" placeholder="请输入" />
                  </el-form-item>
                </el-col>
              </el-row>
            </div>
          </section>
          <!-- 审核记录（含驳回提示） -->
          <section class="rd-card" v-if="form.auditLogList && form.auditLogList.length">
            <div class="rd-card-header" @click="toggleCard('c7')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 11l3 3L22 4"/><path d="M21 12v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11"/></svg></span>审核记录</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c7 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
            <div class="rd-card-body" v-show="!collapsedCards.c7" style="display:block">
              <el-alert v-if="form.status === '7'" type="warning" :closable="false" show-icon class="reject-alert">
                <template #title>该订单已被驳回，请根据审核意见修改后重新提交</template>
              </el-alert>
              <div class="rd-timeline">
                <div class="rd-timeline-item" v-for="log in form.auditLogList" :key="log.logId">
                  <div class="rd-timeline-dot" :class="{ 'rd-timeline-dot--success': log.auditAction === '1', 'rd-timeline-dot--error': log.auditAction === '2' }"></div>
                  <div class="rd-timeline-content">
                    <div class="rd-timeline-header">
                      <span class="rd-timeline-title">
                        <el-tag v-if="log.auditAction === '1'" type="success" size="small" effect="light" round>审核通过</el-tag>
                        <el-tag v-else-if="log.auditAction === '2'" type="danger" size="small" effect="light" round>审核驳回</el-tag>
                      </span>
                      <span class="rd-timeline-time">{{ log.auditTime }}</span>
                    </div>
                    <div class="rd-timeline-body">
                      <div class="rd-item"><span class="rd-label">审核人</span><div class="rd-value">{{ log.auditBy || '-' }}</div></div>
                    </div>
                    <div class="rd-timeline-comment" v-if="log.auditRemark">
                      <strong>审核意见：</strong>{{ log.auditRemark }}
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
          <template v-if="form.orderId == undefined">
            <el-button type="primary" plain icon="Document" @click="submitForm('draft')">保存草稿</el-button>
            <el-button type="primary" plain icon="Promotion" @click="submitForm('submit')">提交审批</el-button>
            <el-button @click="cancel">取消</el-button>
          </template>
          <template v-else>
            <el-button type="primary" @click="submitForm()">确 定</el-button>
            <el-button @click="cancel">取 消</el-button>
          </template>
        </div>
      </template>
    </el-dialog>

    <!-- 查看对话框 -->
    <el-dialog v-model="viewOpen" width="1166px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M6 2L3 6v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V6l-3-4z"/><line x1="3" y1="6" x2="21" y2="6"/><path d="M16 10a4 4 0 0 1-8 0"/></svg>
          </div>
          <span class="rd-detail-header-title">采购订单详情</span>
          <div class="rd-detail-header-sub" v-if="viewData.orderNo">
            <div class="rd-detail-header-divider"></div>
            <span class="rd-detail-header-no">编号：{{ viewData.orderNo }}</span>
          </div>
        </div>
      </template>
      <div class="rd-page">
        <!-- 基本信息 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('v1')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/></svg></span>基本信息</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v1 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.v1">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">采购单号</span><div class="rd-value">{{ viewData.orderNo || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">状态</span><div class="rd-value"><dict-tag :options="pms_order_status" :value="viewData.status" /></div></div>
              <div class="rd-item"><span class="rd-label">预计到货日期</span><div class="rd-value">{{ viewData.orderDate || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">关联合同</span><div class="rd-value">{{ viewData.contractNo || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">关联申请单号</span><div class="rd-value">{{ viewData.requestNo || '-' }}</div></div>
            </div>
          </div>
        </section>
        <!-- 供应商与采购员 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('v4')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M23 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/></svg></span>供应商与采购员</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v4 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.v4">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">供应商</span><div class="rd-value">{{ viewData.supplierName || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">采购员</span><div class="rd-value">{{ viewData.buyerName || '-' }}</div></div>
            </div>
          </div>
        </section>
        <!-- 采购明细 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('v2')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="8" y1="6" x2="21" y2="6"/><line x1="8" y1="12" x2="21" y2="12"/><line x1="8" y1="18" x2="21" y2="18"/><line x1="3" y1="6" x2="3.01" y2="6"/><line x1="3" y1="12" x2="3.01" y2="12"/><line x1="3" y1="18" x2="3.01" y2="18"/></svg></span>采购明细</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v2 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.v2">
            <el-table :data="viewData.detailList" border size="small">
              <el-table-column label="序号" type="index" key="序号" :width="colWidth('序号', 85)" align="center" resizable />
              <el-table-column label="物料编码" prop="materialCode" min-width="120" />
              <el-table-column label="物料名称" prop="materialName" min-width="150" show-overflow-tooltip />
              <el-table-column label="规格型号" prop="specModel" min-width="120" show-overflow-tooltip />
              <el-table-column label="单位" prop="unit" width="80" align="center"><template #default="scope"><dict-tag :options="wms_unit" :value="scope.row.unit" /></template></el-table-column>
              <el-table-column label="采购数量" prop="qty" width="100" align="right" />
              <el-table-column label="单价" prop="unitPrice" width="110" align="right" />
              <el-table-column label="金额" prop="amount" width="120" align="right"><template #default="scope"><span class="rd-amount">{{ formatMoney(scope.row.amount) }}</span></template></el-table-column>
              <el-table-column label="已收数量" prop="receivedQty" width="100" align="right" />
            </el-table>
          </div>
        </section>
        <!-- 金额与结算 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('v5')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="1" y="4" width="22" height="16" rx="2" ry="2"/><line x1="1" y1="10" x2="23" y2="10"/></svg></span>金额与结算</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v5 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.v5">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">总数量</span><div class="rd-value">{{ viewData.totalQty || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">总金额</span><div class="rd-value rd-amount">{{ formatMoney(viewData.totalAmount) }}</div></div>
              <div class="rd-item"><span class="rd-label">已收货金额</span><div class="rd-value rd-amount">{{ formatMoney(viewData.receivedAmount) }}</div></div>
              <div class="rd-item"><span class="rd-label">已付金额</span><div class="rd-value rd-amount" :style="{ color: viewData.paidAmount > 0 ? '#67c23a' : '' }">{{ formatMoney(viewData.paidAmount) }}</div></div>
              <div class="rd-item"><span class="rd-label">未付金额</span><div class="rd-value rd-amount" :style="{ color: (viewData.totalAmount - viewData.paidAmount) > 0 ? '#f56c6c' : '#67c23a' }">{{ formatMoney((viewData.totalAmount || 0) - (viewData.paidAmount || 0)) }}</div></div>
              <div class="rd-item"><span class="rd-label">付款方式</span><div class="rd-value"><dict-tag :options="wms_settlement_type" :value="viewData.paymentMethod" /></div></div>
              <div class="rd-item"><span class="rd-label">账期天数</span><div class="rd-value">{{ viewData.paymentDays != null ? viewData.paymentDays + '天' : '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">结算方式</span><div class="rd-value"><dict-tag :options="wms_payment_method" :value="viewData.settlementType" /></div></div>
            </div>
          </div>
        </section>
        <!-- 收货明细 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('v6')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 3v18h18"/><path d="M7 12l3 3 7-7"/></svg></span>收货明细</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v6 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.v6">
            <div v-if="receiveList.length === 0" class="rd-empty-text">暂无收货记录</div>
            <el-table v-else :data="receiveDetailList" border size="small">
              <el-table-column label="收货单号" prop="receiveNo" min-width="140" />
              <el-table-column label="物料编码" prop="materialCode" min-width="120" />
              <el-table-column label="物料名称" prop="materialName" min-width="150" show-overflow-tooltip />
              <el-table-column label="规格型号" prop="specModel" min-width="120" show-overflow-tooltip />
              <el-table-column label="单位" prop="unit" width="80" align="center"><template #default="scope"><dict-tag :options="wms_unit" :value="scope.row.unit" /></template></el-table-column>
              <el-table-column label="应收数量" prop="receiveQty" width="100" align="right" />
              <el-table-column label="合格数量" prop="qualifiedQty" width="100" align="right"><template #default="scope"><span :style="{ color: scope.row.qualifiedQty > 0 ? '#67c23a' : '' }">{{ scope.row.qualifiedQty }}</span></template></el-table-column>
              <el-table-column label="不合格数量" prop="unqualifiedQty" width="100" align="right"><template #default="scope"><span :style="{ color: scope.row.unqualifiedQty > 0 ? '#f56c6c' : '' }">{{ scope.row.unqualifiedQty }}</span></template></el-table-column>
              <el-table-column label="收货日期" prop="receiveDate" width="110" align="center" />
              <el-table-column label="状态" prop="status" width="100" align="center"><template #default="scope"><dict-tag :options="pms_receive_status" :value="scope.row.status" /></template></el-table-column>
              <el-table-column label="验收人" prop="inspectorName" width="100" align="center" />
            </el-table>
            <!-- 收货汇总 -->
            <div class="receive-summary" v-if="receiveDetailList.length > 0">
              <span>收货次数：{{ receiveList.length }} 次</span>
              <span>合格总量：<strong>{{ receiveDetailList.reduce((s, r) => s + (Number(r.qualifiedQty) || 0), 0) }}</strong></span>
              <span>不合格总量：<strong class="unqualified-total">{{ receiveDetailList.reduce((s, r) => s + (Number(r.unqualifiedQty) || 0), 0) }}</strong></span>
            </div>
          </div>
        </section>
        <!-- 发票结算明细 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('v8')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="1" y="4" width="22" height="16" rx="2" ry="2"/><line x1="1" y1="10" x2="23" y2="10"/></svg></span>发票结算</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v8 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.v8">
            <div v-if="invoiceList.length === 0" class="rd-empty-text">暂无发票结算记录</div>
            <el-table v-else :data="invoiceList" border size="small">
              <el-table-column label="结算单号" prop="invoiceNo" min-width="140" />
              <el-table-column label="状态" prop="status" width="100" align="center"><template #default="scope"><dict-tag :options="pms_invoice_status" :value="scope.row.status" /></template></el-table-column>
              <el-table-column label="发票号码" prop="invoiceNumber" width="130" />
              <el-table-column label="开票日期" prop="invoiceDate" width="110" align="center" />
              <el-table-column label="开票金额" prop="totalAmount" width="120" align="right"><template #default="scope"><span class="rd-amount">{{ formatMoney(scope.row.totalAmount) }}</span></template></el-table-column>
              <el-table-column label="已付金额" prop="paymentAmount" width="120" align="right"><template #default="scope"><span class="rd-amount" :style="{ color: scope.row.paymentAmount > 0 ? '#67c23a' : '' }">{{ formatMoney(scope.row.paymentAmount) }}</span></template></el-table-column>
              <el-table-column label="付款日期" prop="paymentDate" width="110" align="center" />
              <el-table-column label="审核人" prop="auditBy" width="100" align="center" />
            </el-table>
            <!-- 发票汇总 -->
            <div class="receive-summary" v-if="invoiceList.length > 0">
              <span>发票数量：{{ invoiceList.length }} 张</span>
              <span>开票金额：<strong>{{ formatMoney(invoiceList.reduce((s, r) => s + (Number(r.totalAmount) || 0), 0)) }}</strong></span>
              <span>已付总额：<strong class="paid-total">{{ formatMoney(invoiceList.reduce((s, r) => s + (Number(r.paymentAmount) || 0), 0)) }}</strong></span>
            </div>
          </div>
        </section>
        <!-- 其他信息 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('v7')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="12" y1="16" x2="12" y2="12"/><line x1="12" y1="8" x2="12.01" y2="8"/></svg></span>其他信息</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v7 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.v7">
            <div class="rd-grid">
              <div class="rd-item rd-item--full"><span class="rd-label">备注</span><div class="rd-value">{{ viewData.remark || '-' }}</div></div>
            </div>
          </div>
        </section>
        <!-- 审核记录 -->
        <section class="rd-card" v-if="viewData.auditLogList && viewData.auditLogList.length">
          <div class="rd-card-header" @click="toggleCard('v9')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 11l3 3L22 4"/><path d="M21 12v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11"/></svg></span>审核记录</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v9 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
          <div class="rd-card-body" v-show="!collapsedCards.v9" style="display:block">
            <div class="rd-timeline">
              <div class="rd-timeline-item" v-for="log in viewData.auditLogList" :key="log.logId">
                <div class="rd-timeline-dot" :class="{ 'rd-timeline-dot--success': log.auditAction === '1', 'rd-timeline-dot--error': log.auditAction === '2' }"></div>
                <div class="rd-timeline-content">
                  <div class="rd-timeline-header">
                    <span class="rd-timeline-title">
                      <el-tag v-if="log.auditAction === '1'" type="success" size="small" effect="light" round>审核通过</el-tag>
                      <el-tag v-else-if="log.auditAction === '2'" type="danger" size="small" effect="light" round>审核驳回</el-tag>
                    </span>
                    <span class="rd-timeline-time">{{ log.auditTime }}</span>
                  </div>
                  <div class="rd-timeline-body">
                    <div class="rd-item"><span class="rd-label">审核人</span><div class="rd-value">{{ log.auditBy || '-' }}</div></div>
                  </div>
                  <div class="rd-timeline-comment" v-if="log.auditRemark">
                    <strong>审核意见：</strong>{{ log.auditRemark }}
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

    <!-- 审核对话框 -->
    <el-dialog v-model="auditOpen" width="960px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 11l3 3L22 4"/><path d="M21 12v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11"/></svg></div>
          <span class="rd-detail-header-title">采购订单审核</span>
          <div class="rd-detail-header-sub" v-if="auditData.orderNo">
            <div class="rd-detail-header-divider"></div>
            <span class="rd-detail-header-no">编号：{{ auditData.orderNo }}</span>
          </div>
        </div>
      </template>
      <div class="rd-page">
        <!-- 订单信息摘要 -->
        <section class="rd-card">
          <div class="rd-card-header"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M6 2L3 6v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V6l-3-4z"/><line x1="3" y1="6" x2="21" y2="6"/><path d="M16 10a4 4 0 0 1-8 0"/></svg></span>订单信息</div></div>
          <div class="rd-card-body" style="display:block">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">采购单号</span><div class="rd-value">{{ auditData.orderNo || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">关联合同</span><div class="rd-value">{{ auditData.contractNo || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">关联申请单号</span><div class="rd-value">{{ auditData.requestNo || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">供应商</span><div class="rd-value">{{ auditData.supplierName || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">预计到货日期</span><div class="rd-value">{{ auditData.orderDate || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">状态</span><div class="rd-value"><dict-tag :options="pms_order_status" :value="auditData.status" /></div></div>
              <div class="rd-item"><span class="rd-label">采购员</span><div class="rd-value">{{ auditData.buyerName || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">总数量</span><div class="rd-value">{{ auditData.totalQty || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">总金额</span><div class="rd-value rd-amount">{{ formatMoney(auditData.totalAmount) }}</div></div>
              <div class="rd-item rd-item--full"><span class="rd-label">备注</span><div class="rd-value">{{ auditData.remark || '-' }}</div></div>
            </div>
          </div>
        </section>
        <!-- 订单明细 -->
        <section class="rd-card">
          <div class="rd-card-header"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="8" y1="6" x2="21" y2="6"/><line x1="8" y1="12" x2="21" y2="12"/><line x1="8" y1="18" x2="21" y2="18"/><line x1="3" y1="6" x2="3.01" y2="6"/><line x1="3" y1="12" x2="3.01" y2="12"/><line x1="3" y1="18" x2="3.01" y2="18"/></svg></span>订单明细</div></div>
          <div class="rd-card-body" style="display:block">
            <el-table :data="auditData.detailList" border size="small">
              <el-table-column label="序号" type="index" key="序号" :width="colWidth('序号', 85)" align="center" resizable />
              <el-table-column label="物料编码" prop="materialCode" min-width="120" />
              <el-table-column label="物料名称" prop="materialName" min-width="150" show-overflow-tooltip />
              <el-table-column label="规格型号" prop="specModel" min-width="120" show-overflow-tooltip />
              <el-table-column label="单位" prop="unit" width="80" align="center"><template #default="scope"><dict-tag :options="wms_unit" :value="scope.row.unit" /></template></el-table-column>
              <el-table-column label="采购数量" prop="qty" width="100" align="right" />
              <el-table-column label="单价" prop="unitPrice" width="110" align="right" />
              <el-table-column label="金额" prop="amount" width="120" align="right"><template #default="scope"><span class="rd-amount">{{ formatMoney(scope.row.amount) }}</span></template></el-table-column>
            </el-table>
          </div>
        </section>
        <!-- 历史审核记录 -->
        <section class="rd-card" v-if="auditData.auditLogList && auditData.auditLogList.length">
          <div class="rd-card-header" @click="toggleCard('a1')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 11l3 3L22 4"/><path d="M21 12v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11"/></svg></span>审核记录</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.a1 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
          <div class="rd-card-body" v-show="!collapsedCards.a1" style="display:block">
            <div class="rd-timeline">
              <div class="rd-timeline-item" v-for="log in auditData.auditLogList" :key="log.logId">
                <div class="rd-timeline-dot" :class="{ 'rd-timeline-dot--success': log.auditAction === '1', 'rd-timeline-dot--error': log.auditAction === '2' }"></div>
                <div class="rd-timeline-content">
                  <div class="rd-timeline-header">
                    <span class="rd-timeline-title">
                      <el-tag v-if="log.auditAction === '1'" type="success" size="small" effect="light" round>审核通过</el-tag>
                      <el-tag v-else-if="log.auditAction === '2'" type="danger" size="small" effect="light" round>审核驳回</el-tag>
                    </span>
                    <span class="rd-timeline-time">{{ log.auditTime }}</span>
                  </div>
                  <div class="rd-timeline-body">
                    <div class="rd-item"><span class="rd-label">审核人</span><div class="rd-value">{{ log.auditBy || '-' }}</div></div>
                  </div>
                  <div class="rd-timeline-comment" v-if="log.auditRemark">
                    <strong>审核意见：</strong>{{ log.auditRemark }}
                  </div>
                </div>
              </div>
            </div>
          </div>
        </section>
        <!-- 审批意见 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('c3')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><path d="M9 15l2 2 4-4"/></svg></span>审批意见</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c3 }" type="button"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
          <div class="rd-card-body" v-show="!collapsedCards.c3">
            <el-form ref="auditRef" :model="auditForm" :rules="auditRules" label-width="100px">
              <el-form-item label="审批意见" prop="auditOpinion">
                <el-input v-model="auditForm.auditOpinion" type="textarea" :rows="4" placeholder="请输入审批意见" show-word-limit maxlength="500" />
              </el-form-item>
            </el-form>
          </div>
        </section>
      </div>
      <template #footer>
        <el-button type="success" @click="submitAudit(true)">通 过</el-button>
        <el-button type="danger" @click="submitAudit(false)">驳 回</el-button>
        <el-button @click="auditOpen = false">取 消</el-button>
      </template>
    </el-dialog>

    <!-- 冲红对话框（红字反冲，参考销售开单冲红） -->
    <el-dialog v-model="redOpen" width="760px" append-to-body draggable class="rd-dialog" :close-on-click-modal="false">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 12a9 9 0 1 0 3-6.7L3 8"/><path d="M3 3v5h5"/></svg></div>
          <span class="rd-detail-header-title">采购订单冲红</span>
          <div class="rd-detail-header-sub" v-if="redData.orderNo">
            <div class="rd-detail-header-divider"></div>
            <span class="rd-detail-header-no">编号：{{ redData.orderNo }}</span>
          </div>
        </div>
      </template>
      <div class="rd-page">
        <el-alert type="warning" :closable="false" show-icon style="margin-bottom: 12px;">
          <template #title>冲红说明</template>
          <div style="line-height: 1.8;">
            冲红将对该订单的全部入库单生成镜像负数红字入库单，<strong style="color: #e6a23c;">库存按批次回退、供应商应付冲减</strong>，关联收货单作废、订单已收数量清零，订单回到"已下单"状态可重新收货更正。原入库单保留不动，冲红单可在入库单列表中追溯。存在采购退货单或进行中收货单时禁止冲红。
          </div>
        </el-alert>
        <section class="rd-card">
          <div class="rd-card-header"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M6 2L3 6v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V6l-3-4z"/><line x1="3" y1="6" x2="21" y2="6"/><path d="M16 10a4 4 0 0 1-8 0"/></svg></span>订单信息</div></div>
          <div class="rd-card-body" style="display:block">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">采购单号</span><div class="rd-value">{{ redData.orderNo || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">供应商</span><div class="rd-value">{{ redData.supplierName || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">总数量</span><div class="rd-value">{{ redData.totalQty || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">总金额</span><div class="rd-value rd-amount">{{ formatMoney(redData.totalAmount) }}</div></div>
            </div>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><path d="M9 15l2 2 4-4"/></svg></span>冲红原因（必填）</div></div>
          <div class="rd-card-body">
            <el-form ref="redRef" :model="redForm" :rules="redRules" label-width="100px">
              <el-form-item label="冲红原因" prop="redReason">
                <el-input v-model="redForm.redReason" type="textarea" :rows="4" placeholder="请输入冲红原因（开错数量/开错价格/订单取消等）" show-word-limit maxlength="500" />
              </el-form-item>
            </el-form>
          </div>
        </section>
      </div>
      <template #footer>
        <el-button type="danger" :loading="redSubmitting" @click="submitRedReverse">确认冲红</el-button>
        <el-button @click="redOpen = false" :disabled="redSubmitting">取 消</el-button>
      </template>
    </el-dialog>

    <!-- 已下单订单：一键入库（支持部分入库，仿销售开单出库） -->
    <el-dialog v-model="stockInOpen" width="900px" append-to-body class="rd-dialog ob-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <path d="M21 8v13H3V8"/><path d="M1 3h22v5H1z"/><path d="M10 12h4"/>
            </svg>
          </div>
          <span class="rd-detail-header-title">一键入库</span>
          <div class="rd-detail-header-sub">
            <span class="rd-detail-header-divider"></span>
            <span class="rd-detail-header-no">订单编号：{{ stockInForm.orderNo }}</span>
          </div>
        </div>
      </template>

      <!-- 订单概要条 -->
      <div class="ob-summary">
        <div class="ob-summary-item">
          <div class="ob-summary-icon is-brand">
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/></svg>
          </div>
          <div class="ob-summary-meta">
            <div class="ob-summary-label">供应商</div>
            <div class="ob-summary-value">{{ stockInForm.supplierName || '-' }}</div>
          </div>
        </div>
        <div class="ob-summary-item">
          <div class="ob-summary-icon is-amber">
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="12" y1="1" x2="12" y2="23"/><path d="M17 5H9.5a3.5 3.5 0 0 0 0 7h5a3.5 3.5 0 0 1 0 7H6"/></svg>
          </div>
          <div class="ob-summary-meta">
            <div class="ob-summary-label">订单金额</div>
            <div class="ob-summary-value is-amount">￥{{ formatMoney(stockInForm.orderAmount) }}</div>
          </div>
        </div>
        <div class="ob-summary-item">
          <div class="ob-summary-icon is-green">
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="9 11 12 14 22 4"/><path d="M21 12v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11"/></svg>
          </div>
          <div class="ob-summary-meta">
            <div class="ob-summary-label">本次入库合计</div>
            <div class="ob-summary-value is-amount">{{ stockInTotalQty }}</div>
          </div>
        </div>
      </div>

      <!-- 入库仓库 -->
      <section class="rd-card">
        <div class="rd-card-header ob-card-header">
          <div class="rd-card-title ob-card-title">
            <span class="rd-card-icon ob-card-icon">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 8v13H3V8"/><path d="M1 3h22v5H1z"/><path d="M10 12h4"/></svg>
            </span>
            入库仓库
          </div>
        </div>
        <div class="rd-card-body">
          <el-select v-model="stockInForm.warehouseId" filterable placeholder="请选择入库仓库" style="width:100%">
            <el-option v-for="w in warehouseOptions" :key="w.warehouseId" :label="w.warehouseName" :value="w.warehouseId" />
          </el-select>
          <div class="ob-field-hint">入库后将增加所选仓库库存，并累加订单已收数量、生成已完成入库单与收货验收单</div>
        </div>
      </section>

      <!-- 本次入库明细 -->
      <section class="rd-card">
        <div class="rd-card-header ob-card-header">
          <div class="rd-card-title ob-card-title">
            <span class="rd-card-icon ob-card-icon">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="8" y1="6" x2="21" y2="6"/><line x1="8" y1="12" x2="21" y2="12"/><line x1="8" y1="18" x2="21" y2="18"/><line x1="3" y1="6" x2="3.01" y2="6"/><line x1="3" y1="12" x2="3.01" y2="12"/><line x1="3" y1="18" x2="3.01" y2="18"/></svg>
            </span>
            本次入库明细
            <el-tag size="small" effect="plain" type="info">{{ stockInForm.items.length }} 行物料</el-tag>
          </div>
          <span class="ob-header-stat">可入库总计：<b>{{ stockInLeftTotal }}</b></span>
        </div>
        <div class="rd-card-body ob-table-body">
          <el-table :data="stockInForm.items" border size="small" max-height="300" v-loading="stockInLoading" class="ob-table">
            <el-table-column label="物料名称" prop="materialName" min-width="170" show-overflow-tooltip />
            <el-table-column label="规格型号" prop="specModel" width="120" show-overflow-tooltip />
            <el-table-column label="订单数量" prop="qty" width="95" align="right" />
            <el-table-column label="已入库" prop="receivedQty" width="95" align="right" />
            <el-table-column label="可入库" prop="left" width="95" align="right" />
            <el-table-column label="本次入库" width="160" align="right">
              <template #default="scope">
                <el-input-number v-model="scope.row.thisQty" :min="0" :max="scope.row.left" :precision="2" :step="1" size="small" controls-position="right" style="width:140px" />
              </template>
            </el-table-column>
          </el-table>
          <div class="ob-rule-tip">
            <el-icon class="ob-rule-tip-icon"><InfoFilled /></el-icon>
            <span>本次入库等于「可入库」时订单转为<b>已完成</b>；小于「可入库」时转为<b>部分到货</b>，剩余可再次入库。系统同步增加库存、累加已收数量，并生成<b>入库单</b>与<b>收货验收单</b>（货已入库，验收直接以"已入库"归档，无需再到收货验收模块重复录入）。</span>
          </div>
        </div>
      </section>

      <template #footer>
        <div class="ob-footer">
          <span class="ob-footer-stat">本次入库 <b class="ob-footer-num">{{ stockInTotalQty }}</b> 件 / {{ stockInValidLines }} 行</span>
          <span class="ob-footer-actions">
            <el-button @click="stockInOpen = false">取 消</el-button>
            <el-button type="success" :loading="stockInSubmitting" @click="submitStockIn">
              <el-icon style="margin-right:4px"><CircleCheck /></el-icon>确认入库
            </el-button>
          </span>
        </div>
      </template>
    </el-dialog>

    <!-- 状态流转帮助对话框 -->
    <el-dialog v-model="showStatusHelp" title="采购订单业务状态流转说明" width="700px" append-to-body>
      <div class="status-help-content">
        <h4>一、状态流转图</h4>
        <div class="status-flow">
          <div class="flow-item">
            <el-tag type="info">草稿</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
          </div>
          <div class="flow-item">
            <el-tag type="warning">待审批</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
          </div>
          <div class="flow-item">
            <el-tag type="primary">已下单</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
          </div>
          <div class="flow-item">
            <el-tag type="warning">部分到货</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
          </div>
          <div class="flow-item">
            <el-tag type="success">已完成</el-tag>
          </div>
        </div>
        <div class="status-flow" style="margin-top: 8px;">
          <div class="flow-item">
            <el-tag type="warning">待审批</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
          </div>
          <div class="flow-item">
            <el-tag type="danger">已驳回</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
          </div>
          <div class="flow-item">
            <el-tag type="info">草稿</el-tag>
            <el-tag size="small" type="info">修改后重置</el-tag>
          </div>
        </div>
        
        <h4>二、各状态说明</h4>
        <el-descriptions :column="1" border>
          <el-descriptions-item label="草稿">
            新建采购订单后的初始状态，可编辑、删除、提交审批
          </el-descriptions-item>
          <el-descriptions-item label="待审批">
            已提交审批，等待审批人审核。审批人可【通过】或【驳回】
          </el-descriptions-item>
          <el-descriptions-item label="已驳回">
            审批未通过，可根据审批意见修改后重新提交
          </el-descriptions-item>
          <el-descriptions-item label="已下单">
            审批通过，订单已正式下发给供应商，等待收货
          </el-descriptions-item>
          <el-descriptions-item label="部分到货">
            通过收货验收审核后，部分合格物料已到货入库，订单仍在进行中
          </el-descriptions-item>
          <el-descriptions-item label="已完成">
            全部物料已到货验收审核通过并入库完成，订单结束
          </el-descriptions-item>
          <el-descriptions-item label="已作废">
            草稿状态的订单被删除（软删除）
          </el-descriptions-item>
        </el-descriptions>
        
        <h4>三、业务触发说明</h4>
        <el-timeline>
          <el-timeline-item type="primary" :hollow="true">
            <strong>提交审批：</strong>草稿状态点击"提交"按钮，变为待审批
          </el-timeline-item>
          <el-timeline-item type="success" :hollow="true">
            <strong>审批通过：</strong>审批人点击"通过"，变为已下单状态
          </el-timeline-item>
          <el-timeline-item type="danger" :hollow="true">
            <strong>审批驳回：</strong>审批人点击"驳回"，变为已驳回状态，可修改后重新提交
          </el-timeline-item>
          <el-timeline-item type="warning" :hollow="true">
            <strong>收货验收（两种方式）：</strong>①在【采购订单执行/收货验收】模块创建收货单，填写合格数量后提交审核，审核通过后系统<strong style="color: #67c23a;">自动生成采购入库单</strong>（合格品和不合格品均入库，不合格品标记待退）；②在【进货开单】列表直接点「一键入库」，系统按本次入库数量<strong style="color: #67c23a;">同步生成收货验收单（状态：已入库）</strong>与已完成入库单。两种方式均自动更新订单已收数量和状态
          </el-timeline-item>
          <el-timeline-item type="success" :hollow="true">
            <strong>自动完成：</strong>当累计合格收货数量 ≥ 采购数量时，订单自动变为已完成
          </el-timeline-item>
          <el-timeline-item type="danger" :hollow="true">
            <strong>发起退货：</strong>存在不合格品的收货单，可在收货验收页面点击"发起退货"创建退货单，退货审批通过后自动生成退货出库单，将不合格品退回供应商
          </el-timeline-item>
        </el-timeline>
      </div>
      <template #footer>
        <el-button type="primary" @click="showStatusHelp = false">我知道了</el-button>
      </template>
    </el-dialog>

    <!-- 采购员选择弹窗 -->
    <user-picker ref="userPickerRef" title="选择采购员" @confirm="onUserPickerConfirm" />
    <supplier-picker ref="supplierPickerRef" title="选择供应商" @confirm="onSupplierPickerConfirm" />
    <!-- 物料选择弹框 -->
    <material-picker ref="materialPickerRef" title="选择物料" @confirm="onMaterialPickerConfirm" />
    <!-- 采购合同选择弹框 -->
    <contract-picker ref="contractPickerRef" title="选择采购合同" :statuses="['1','2','3']" hint="仅显示已签订 / 变更审批中 / 已到期的采购合同（不含草稿 / 待审核 / 已终止）" @confirm="onContractPickerConfirm" />
    <!-- 采购申请单选择弹框 -->
    <request-picker ref="requestPickerRef" title="选择采购申请单" status="2" @confirm="onRequestPickerConfirm" />
  </div>
</template>

<script setup name="PmsOrder">
import { listOrder, getOrder, addOrder, updateOrder, delOrder, submitOrder, auditOrder, redReverseOrder, stockInOrder } from '@/api/pms/order'
import { listWarehouses } from '@/api/mk/saleBilling'
import { getRequest } from '@/api/pms/request'
import { listReceive, getReceive } from '@/api/pms/receive'
import { listInvoice } from '@/api/pms/invoice'
import { listProject } from '@/api/pjm/project'
import { useColumnResize } from '@/composables/useColumnResize'
import { useDetailCard, formatAmount, formatMoney } from '@/composables/useDetailCard'
import { toRmbUpper } from '@/utils/rmb'
import { useRoute } from 'vue-router'
import useUserStore from '@/store/modules/user'
import UserPicker from '@/components/UserPicker/index.vue'
import SupplierPicker from '@/components/SupplierPicker/index.vue'
import MaterialPicker from '@/components/MaterialPicker/index.vue'
import ContractPicker from '@/components/ContractPicker/index.vue'
import RequestPicker from '@/components/RequestPicker/index.vue'
import { CircleClose, ArrowRight, ArrowDown, QuestionFilled, Search, Filter, WarningFilled, Edit, Delete, Download, InfoFilled, CircleCheck } from '@element-plus/icons-vue'

const { proxy } = getCurrentInstance()
const userStore = useUserStore()
const { pms_order_status, pms_receive_status, pms_invoice_status, wms_payment_method, wms_settlement_type, wms_unit } = proxy.useDict('pms_order_status', 'pms_receive_status', 'pms_invoice_status', 'wms_payment_method', 'wms_settlement_type', 'wms_unit')

const { collapsedCards, toggleCard } = useDetailCard(["c1", "c4", "c5", "c6", "c2", "c0", "c3", "c7", "v1", "v3", "v4", "v5", "v6", "v8", "v7", "v2", "v9", "a1"])
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('pms_order_index')

// 列显隐配置 - 从 localStorage 恢复保存的设置
const defaultColumns = {
  orderNo: { label: '采购单号', visible: true },
  contractNo: { label: '关联合同', visible: true },
  requestNo: { label: '关联申请单号', visible: true },
  supplierName: { label: '供应商', visible: true },
  status: { label: '状态', visible: true },
  purchaseType: { label: '采购类型', visible: true },
  orderDate: { label: '预计到货日期', visible: true },
  totalQty: { label: '总数量', visible: true },
  totalAmount: { label: '总金额', visible: true },
  receivedAmount: { label: '已收货金额', visible: true },
  paidAmount: { label: '已付金额', visible: true },
  orderUnpaidAmount: { label: '未付金额', visible: true },
  buyerName: { label: '采购员', visible: true },
  sourceProjectNo: { label: '关联项目', visible: true },
  paymentMethod: { label: '付款方式', visible: true },
  createTime: { label: '创建时间', visible: true }
}
function loadColumnVisibility() {
  try {
    const saved = localStorage.getItem('pms_order_columns')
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
const activeStatusTab = ref('all')
const statusTabList = computed(() => pms_order_status.value.map(d => ({ label: d.label, value: d.value })))
const statusCounts = ref({ all: 0 })
function loadStatusCounts() {
  listOrder({ pageNum: 1, pageSize: 999 }).then(res => {
    const counts = { all: res.total }
    pms_order_status.value.forEach(d => { counts[d.value] = 0 })
    ;(res.rows || []).forEach(r => { if (counts[r.status] !== undefined) counts[r.status]++ })
    statusCounts.value = counts
  }).catch(() => {})
}
function statusTabClass(value) {
  const map = { '0': 'tab-draft', '1': 'tab-audit', '2': 'tab-approved', '3': 'tab-approved', '4': 'tab-partial', '5': 'tab-done', '6': 'tab-void', '7': 'tab-reject' }
  return map[value] || ''
}
function badgeClass(status) {
  const map = { '0': 'amber', '1': 'blue', '2': 'green', '3': 'violet', '4': 'violet', '5': 'green', '6': 'gray', '7': 'red' }
  return map[status] || 'gray'
}
/* ===== 采购进货单打印 ===== */
const printOpen = ref(false)
const printOrder = ref({})
/** 已下单/部分到货/已完成的采购单可打印进货单 */
function handlePrint(row) {
  getOrder(row.orderId).then(res => {
    const d = res.data || {}
    const total = d.totalAmount != null ? d.totalAmount : (row.totalAmount || 0)
    printOrder.value = {
      orderNo: d.orderNo || row.orderNo,
      supplierName: d.supplierName || row.supplierName || '',
      orderDate: d.orderDate || row.orderDate || '',
      paymentMethod: paymentMethodLabel(d.paymentMethod || row.paymentMethod),
      buyerName: d.buyerName || row.buyerName || '',
      operName: d.createBy || row.createBy || '-',
      date: (d.createTime || new Date().toISOString()).slice(0, 10),
      printDate: new Date().toISOString().slice(0, 10),
      items: d.detailList || [],
      totalQty: d.totalQty != null ? d.totalQty : row.totalQty,
      totalAmount: total,
      amountCN: toRmbUpper(total)
    }
    printOpen.value = true
  })
}
/** 单位字典转显示文本（打印用） */
function unitLabel(u) {
  const item = wms_unit.value.find(d => d.value == u)
  return item ? item.label : (u || '-')
}
function printOrderBill() {
  const el = document.getElementById('pms-order-bill-print')
  if (!el) return
  const w = window.open('', '_blank')
  w.document.write('<html><head><title>采购进货单</title><style>body{font-family:"Microsoft YaHei",sans-serif;padding:24px}table{width:100%;border-collapse:collapse;font-size:14px}th,td{border:1px solid #444;padding:6px 10px}th{background:#eef3f9}tfoot td{font-weight:bold}</style></head><body>' + el.innerHTML + '</body></html>')
  w.document.close()
  w.print()
}

function statusLabel(status) {
  const item = pms_order_status.value.find(d => d.value == status)
  return item ? item.label : '-'
}
function paymentMethodLabel(method) {
  const item = wms_settlement_type.value.find(d => d.value == method)
  return item ? item.label : '-'
}
function handleStatusTabClick(tab) {
  activeStatusTab.value = tab
  queryParams.value.status = tab === 'all' ? undefined : tab
  handleQuery()
}
const activeFilterCount = computed(() => {
  let count = 0
  if (queryParams.value.orderNo) count++
  if (queryParams.value.supplierName) count++
  if (queryParams.value.status) count++
  if (queryParams.value.contractNo) count++
  if (queryParams.value.requestNo) count++
  if (queryParams.value.paymentMethod) count++
  if (queryParams.value.buyerName) count++
  if (queryParams.value.settlementType) count++
  return count
})

const list = ref([])
const open = ref(false)
const viewOpen = ref(false)
const viewData = ref({})
const receiveList = ref([])
const receiveDetailList = ref([])
const invoiceList = ref([])
const auditOpen = ref(false)
const auditData = ref({})
const redOpen = ref(false)
const redData = ref({})
const redForm = ref({ redReason: null })
const redRules = { redReason: [{ required: true, message: '冲红原因不能为空', trigger: 'blur' }] }
const redSubmitting = ref(false)
const loading = ref(true)
const showSearch = ref(true)
const showAdvanced = ref(false)
const showStatusHelp = ref(false)
const ids = ref([])
const single = ref(true)
const multiple = ref(true)
const total = ref(0)
const title = ref('')
const dateRange = ref([])
const contractPickerRef = ref(null)
const requestPickerRef = ref(null)
const materialPickerRef = ref(null)
const currentDetailIndex = ref(-1)

const data = reactive({
  form: {},
  queryParams: {
    pageNum: 1,
    pageSize: 10,
    orderNo: undefined,
    supplierName: undefined,
    status: undefined,
    contractNo: undefined,
    requestNo: undefined,
    paymentMethod: undefined,
    buyerName: undefined,
    settlementType: undefined,
    params: {}
  },
  auditForm: {
    orderId: null,
    auditOpinion: null
  },
  rules: {
    orderDate: [{ required: true, message: '预计到货日期不能为空', trigger: 'change' }],
    buyerName: [{ required: true, message: '采购员不能为空', trigger: 'change' }],
    supplierName: [{ required: true, message: '请选择供应商', trigger: 'change' }]
  },
  auditRules: {
    auditOpinion: [{ required: true, message: '请输入审批意见', trigger: 'blur' }]
  }
})
const { queryParams, form, rules, auditForm, auditRules } = toRefs(data)

// 计算属性
const totalQuantity = computed(() => {
  if (!form.value.detailList) return 0
  return form.value.detailList.reduce((sum, item) => sum + (Number(item.qty) || 0), 0).toFixed(2)
})

const totalAmount = computed(() => {
  if (!form.value.detailList) return 0
  return form.value.detailList.reduce((sum, item) => sum + (Number(item.amount) || 0), 0)
})

function getList() {
  loading.value = true
  listOrder(queryParams.value).then(res => {
    list.value = res.rows
    total.value = res.total
    loading.value = false
    loadStatusCounts()
    applySavedWidths()
  })
}

function handleQuery() {
  showAdvanced.value = false
  proxy.addDateRange(queryParams.value, dateRange.value, 'Date')
  queryParams.value.pageNum = 1
  getList()
}

function resetQuery() {
queryParams.value.orderNo = undefined
queryParams.value.supplierName = undefined
queryParams.value.status = undefined
queryParams.value.contractNo = undefined
queryParams.value.requestNo = undefined
queryParams.value.paymentMethod = undefined
queryParams.value.buyerName = undefined
queryParams.value.settlementType = undefined
dateRange.value = []
queryParams.value.params = {}
activeStatusTab.value = 'all'
if (tableRef.value) tableRef.value.clearSort()
handleQuery()
}

function handleSortChange(column) {
  if (column.prop && column.order) {
    queryParams.value.params.orderByColumn = column.prop
    queryParams.value.params.isAsc = column.order === 'ascending' ? 'asc' : 'desc'
  } else {
    queryParams.value.params.orderByColumn = undefined
    queryParams.value.params.isAsc = undefined
  }
  getList()
}

function handleSelectionChange(selection) {
  ids.value = selection.map(i => i.orderId)
  single.value = selection.length !== 1
  multiple.value = !selection.length
}

function reset() {
  form.value = {
    orderId: undefined,
    orderNo: undefined,
    requestId: undefined,
    requestNo: undefined,
    purchaseType: '1',
    sourceProjectId: undefined,
    sourceProjectNo: undefined,
    contractId: undefined,
    contractNo: undefined,
    supplierId: undefined,
    supplierName: undefined,
    status: '0',
    orderDate: undefined,
    totalQty: 0,
    totalAmount: 0,
    receivedAmount: 0,
    buyerId: undefined,
    buyerName: undefined,
    deptId: undefined,
    deptName: undefined,
    paymentMethod: '0',
    paymentDays: 0,
    settlementType: '0',
    remark: undefined,
    detailList: []
  }
  proxy.resetForm('orderRef')
}

// 关联项目选项
const projectOptions = ref([])
function loadProjectOptions() {
  listProject({ pageNum: 1, pageSize: 999 }).then(res => { projectOptions.value = res.rows || [] })
}
function onProjectChange(projectId) {
  const p = projectOptions.value.find(i => i.projectId === projectId)
  form.value.sourceProjectNo = p ? p.projectNo : undefined
  if (!projectId) form.value.sourceProjectId = undefined
}
loadProjectOptions()

function handleAdd() {
  reset()
  // 采购员默认取当前登录用户
  if (userStore.id) {
    form.value.buyerId = userStore.id
    form.value.buyerName = userStore.nickName
  }
  open.value = true
  title.value = '添加采购订单'
}

function handleUpdate(row) {
  reset()
  getOrder(row.orderId || ids.value[0]).then(res => {
    form.value = res.data
    if (!form.value.detailList) form.value.detailList = []
    open.value = true
    title.value = '修改采购订单'
  })
}

function handleView(row) {
  getOrder(row.orderId).then(res => {
    viewData.value = res.data
    viewOpen.value = true
    // 根据数据情况自动折叠无数据的卡片
    autoCollapseViewCards(res.data)
    // 加载该订单的收货记录
    loadReceiveList(row.orderId)
    // 加载该订单的发票结算记录
    loadInvoiceList(row.orderId)
  })
}

/** 详情页：自动折叠无数据的卡片 */
function autoCollapseViewCards(data) {
  // 关联单据：无合同且无申请单号
  collapsedCards.v3 = !data.contractNo && !data.requestNo
  // 供应商与采购员：三者都为空
  collapsedCards.v4 = !data.supplierName && !data.buyerName && !data.deptName
  // 采购明细：无明细列表
  collapsedCards.v2 = !data.detailList || data.detailList.length === 0
  // 其他信息：无备注
  collapsedCards.v7 = !data.remark
}

/** 加载订单关联的收货记录，并展开物料明细 */
function loadReceiveList(orderId) {
  receiveList.value = []
  receiveDetailList.value = []
  if (!orderId) return
  listReceive({ orderId: orderId, pageNum: 1, pageSize: 999 }).then(res => {
    const records = res.rows || []
    receiveList.value = records
    // 无收货记录时自动折叠
    collapsedCards.v6 = records.length === 0
    // 获取每条收货记录的明细，展平为物料级列表
    if (records.length === 0) return
    Promise.all(records.map(r => getReceive(r.receiveId))).then(results => {
      const details = []
      results.forEach(item => {
        const rec = item.data
        if (rec.detailList && rec.detailList.length > 0) {
          rec.detailList.forEach(d => {
            details.push({
              receiveNo: rec.receiveNo,
              receiveDate: rec.receiveDate,
              status: rec.status,
              inspectorName: rec.inspectorName,
              materialCode: d.materialCode,
              materialName: d.materialName,
              specModel: d.specModel,
              unit: d.unit,
              receiveQty: d.receiveQty,
              qualifiedQty: d.qualifiedQty,
              unqualifiedQty: d.unqualifiedQty
            })
          })
        }
      })
      receiveDetailList.value = details
    })
  })
}

/** 加载订单关联的发票结算记录 */
function loadInvoiceList(orderId) {
  invoiceList.value = []
  if (!orderId) return
  listInvoice({ orderId: orderId, pageNum: 1, pageSize: 999 }).then(res => {
    invoiceList.value = res.rows || []
    // 无发票记录时自动折叠
    collapsedCards.v8 = invoiceList.value.length === 0
  })
}

function calcDetailAmount(row) {
  if (row.qty != null && row.unitPrice != null) {
    row.amount = parseFloat((row.qty * row.unitPrice).toFixed(2))
  }
  let total = 0, qty = 0
  form.value.detailList.forEach(d => {
    if (d.amount != null) total += d.amount
    if (d.qty != null) qty += d.qty
  })
  form.value.totalAmount = parseFloat(total.toFixed(2))
  form.value.totalQty = parseFloat(qty.toFixed(2))
}

function handleAddDetail() {
  if (!form.value.detailList) form.value.detailList = []
  form.value.detailList.push({
    materialId: null,
    materialCode: '',
    materialName: '',
    specModel: '',
    unit: '',
    qty: 0,
    unitPrice: 0,
    amount: 0
  })
}

function handleDeleteDetail(index) {
  form.value.detailList.splice(index, 1)
  calcDetailAmount({})
}

/** 选择物料后自动带出物料信息 */
function openMaterialPicker(index) {
  currentDetailIndex.value = index
  materialPickerRef.value.open(form.value.detailList[index].materialId)
}
function onMaterialPickerConfirm(material) {
  if (currentDetailIndex.value >= 0) {
    const d = form.value.detailList[currentDetailIndex.value]
    d.materialId = material.materialId
    d.materialCode = material.materialCode
    d.materialName = material.materialName
    d.specModel = material.specModel || ''
    d.unit = material.unit || ''
  }
}
function clearMaterial(index) {
  const d = form.value.detailList[index]
  d.materialId = null
  d.materialCode = ''
  d.materialName = ''
  d.specModel = ''
  d.unit = ''
}

/** 打开合同选择弹窗 */
function openContractPicker() {
  contractPickerRef.value.open(form.value.contractId)
}

/** 合同选择确认回调 — 带出供应商及关联申请单号、物料明细 */
function onContractPickerConfirm(contract) {
  form.value.contractId = contract.contractId
  form.value.contractNo = contract.contractNo
  // 带出供应商
  if (contract.supplierId) {
    form.value.supplierId = contract.supplierId
    form.value.supplierName = contract.supplierName
  }
  // 带出关联申请单号及物料明细
  if (contract.orderId) {
    form.value.requestId = contract.orderId
    form.value.requestNo = contract.orderNo
    applyRequestDetail(contract.orderId)
  }
}

/** 清除合同 */
function clearContract() {
  form.value.contractId = undefined
  form.value.contractNo = undefined
}

/** 打开采购申请选择弹窗 */
function openRequestPicker() {
  requestPickerRef.value.open(form.value.requestId)
}

/** 采购申请选择确认回调 — 带出申请单号和物料明细 */
function onRequestPickerConfirm(request) {
  form.value.requestId = request.requestId
  form.value.requestNo = request.requestNo
  form.value.purchaseType = request.purchaseType || '1'
  applyRequestDetail(request.requestId)
}

/** 清除采购申请 */
function clearRequest() {
  form.value.requestId = undefined
  form.value.requestNo = undefined
  form.value.purchaseType = '1'
}

/** 获取采购申请详情，带出物料明细 */
function applyRequestDetail(requestId) {
  if (!requestId) return
  getRequest(requestId).then(res => {
    const requestData = res.data
    form.value.purchaseType = requestData.purchaseType || form.value.purchaseType || '1'
    if (requestData.detailList && requestData.detailList.length > 0) {
      // 如果已有明细，提示用户是否覆盖
      if (form.value.detailList && form.value.detailList.length > 0) {
        proxy.$modal.confirm('选择采购申请将覆盖当前已有的采购明细，是否继续？').then(() => {
          fillDetailFromRequest(requestData.detailList)
        }).catch(() => {})
      } else {
        fillDetailFromRequest(requestData.detailList)
      }
    }
  })
}

/** 将采购申请明细填充到采购订单明细 */
function fillDetailFromRequest(detailList) {
  form.value.detailList = detailList.map(d => ({
    materialId: d.materialId,
    materialCode: d.materialCode,
    materialName: d.materialName,
    specModel: d.specModel,
    unit: d.unit,
    qty: d.qty,
    unitPrice: d.estimatedPrice,
    amount: d.estimatedAmount
  }))
  calcDetailAmount({})
}

/** 结算方式变更时自动设置账期天数默认值 */
function onSettlementTypeChange(val) {
  // 根据结算方式（现结/月结/预付）设置默认账期天数
  switch (val) {
    case '0': // 现结
      form.value.paymentDays = 0
      break
    case '1': // 月结
      form.value.paymentDays = 30 // 默认月结30天
      break
    case '2': // 预付
      form.value.paymentDays = 0
      break
    default:
      form.value.paymentDays = 0
  }
}

function submitForm(mode) {
  proxy.$refs['orderRef'].validate(valid => {
    if (valid) {
      // 采购明细必填校验：物料、数量、单价（单价必须大于0）
      const details = form.value.detailList || []
      if (!details.length) {
        proxy.$modal.msgWarning('请至少填写一条采购明细')
        return
      }
      for (let i = 0; i < details.length; i++) {
        const d = details[i]
        if (!d.materialId) { proxy.$modal.msgWarning('第 ' + (i + 1) + ' 行明细请选择物料'); return }
        if (!d.qty || Number(d.qty) <= 0) { proxy.$modal.msgWarning('第 ' + (i + 1) + ' 行明细请填写采购数量'); return }
        if (d.unitPrice == null || d.unitPrice === '' || Number(d.unitPrice) <= 0) { proxy.$modal.msgWarning('第 ' + (i + 1) + ' 行明细请填写单价，单价必须大于0'); return }
      }
      form.value.totalAmount = totalAmount.value
      const afterSuccess = () => { open.value = false; getList(); loadStatusCounts() }
      if (form.value.orderId != undefined) {
        updateOrder(form.value).then(() => {
          proxy.$modal.msgSuccess('修改成功')
          afterSuccess()
        })
      } else if (mode === 'submit') {
        addOrder(form.value).then(res => submitOrder(res.data)).then(() => {
          proxy.$modal.msgSuccess('提交成功，已进入待审批')
          afterSuccess()
        })
      } else {
        addOrder(form.value).then(() => {
          proxy.$modal.msgSuccess('保存成功（草稿）')
          afterSuccess()
        })
      }
    }
  })
}

function handleDelete(row) {
  const orderIds = row.orderId || ids.value
  proxy.$modal.confirm('确认删除？').then(() => delOrder(orderIds)).then(() => {
    getList(); loadStatusCounts()
    proxy.$modal.msgSuccess('删除成功')
  }).catch(() => {})
}

function handleSubmit(row) {
  proxy.$modal.confirm('确认提交编号为"' + row.orderNo + '"的采购订单？').then(() => submitOrder(row.orderId)).then(() => {
    getList(); loadStatusCounts()
    proxy.$modal.msgSuccess('提交成功')
  }).catch(() => {})
}

/** 审核按钮操作 */
async function handleAudit(row) {
  const response = await getOrder(row.orderId)
  auditData.value = response.data
  auditForm.value = {
    orderId: row.orderId,
    auditOpinion: null
  }
  auditOpen.value = true
}

/** 冲红按钮操作 */
async function handleRedReverse(row) {
  const response = await getOrder(row.orderId)
  redData.value = response.data
  redForm.value = { redReason: null }
  redOpen.value = true
}

/** 提交冲红 */
function submitRedReverse() {
  proxy.$refs['redRef'].validate(valid => {
    if (valid) {
      proxy.$modal.confirm('确认冲红该采购订单？冲红后库存回退、应付冲减，订单回到已下单状态。').then(() => {
        redSubmitting.value = true
        return redReverseOrder(redData.value.orderId, redForm.value.redReason)
      }).then(res => {
        proxy.$modal.msgSuccess(res.data && res.data.message ? res.data.message : '冲红成功')
        redOpen.value = false
        getList(); loadStatusCounts()
      }).catch(() => {}).finally(() => { redSubmitting.value = false })
    }
  })
}

// ==================== 一键入库（仿销售开单出库） ====================
const stockInOpen = ref(false)
const stockInLoading = ref(false)
const stockInSubmitting = ref(false)
const stockInForm = ref({ orderId: null, orderNo: '', supplierName: '', orderAmount: 0, warehouseId: null, items: [] })
const warehouseOptions = ref([])
const stockInTotalQty = computed(() => stockInForm.value.items.reduce((s, it) => s + Number(it.thisQty || 0), 0).toFixed(2))
const stockInLeftTotal = computed(() => stockInForm.value.items.reduce((s, it) => s + Number(it.left || 0), 0).toFixed(2))
const stockInValidLines = computed(() => stockInForm.value.items.filter(it => Number(it.thisQty) > 0).length)

/** 一键入库按钮：已下单(3)/部分到货(4)的订单可直接入库 */
function handleStockIn(row) {
  stockInForm.value = {
    orderId: row.orderId,
    orderNo: row.orderNo,
    supplierName: row.supplierName,
    orderAmount: row.totalAmount,
    warehouseId: null,
    items: []
  }
  if (!warehouseOptions.value.length) {
    listWarehouses({ pageNum: 1, pageSize: 99, status: '0' }).then(res => {
      warehouseOptions.value = res.rows || res.data || []
      applyDefaultStockInWarehouse()
    }).catch(() => {})
  } else {
    applyDefaultStockInWarehouse()
  }
  stockInOpen.value = true
  stockInLoading.value = true
  getOrder(row.orderId).then(res => {
    const list = (res.data && res.data.detailList) || []
    stockInForm.value.items = list.map(it => {
      const qty = Number(it.qty || 0)
      const received = Number(it.receivedQty || 0)
      const left = Math.max(0, Number((qty - received).toFixed(2)))
      return {
        detailId: it.detailId, materialName: it.materialName, specModel: it.specModel,
        qty: qty, receivedQty: received, left: left, thisQty: left
      }
    })
    stockInLoading.value = false
  }).catch(() => { stockInLoading.value = false })
}

/** 入库默认仓库：优先原料库，未配置时保持空由用户选择 */
function applyDefaultStockInWarehouse() {
  if (stockInForm.value.warehouseId) return
  const raw = warehouseOptions.value.find(w => w.warehouseCode === 'YLK001')
    || warehouseOptions.value.find(w => (w.warehouseName || '').includes('原料') || (w.warehouseName || '').includes('原材料'))
  if (raw) stockInForm.value.warehouseId = raw.warehouseId
}

function submitStockIn() {
  if (!stockInForm.value.warehouseId) { proxy.$modal.msgWarning('请选择入库仓库'); return }
  const items = stockInForm.value.items.filter(it => Number(it.thisQty) > 0)
    .map(it => ({ itemId: it.detailId, quantity: Number(it.thisQty) }))
  if (!items.length) { proxy.$modal.msgWarning('请填写本次入库数量'); return }
  const id = stockInForm.value.orderId
  stockInSubmitting.value = true
  stockInOrder(id, stockInForm.value.warehouseId, items).then(res => {
    const out = res.data || {}
    stockInSubmitting.value = false
    stockInOpen.value = false
    const label = out.orderStatus === '5' ? '已完成' : '部分到货'
    const receiveTxt = out.receiveNo ? '，收货验收单：' + out.receiveNo : ''
    proxy.$modal.msgSuccess('一键入库成功（' + label + '），入库单：' + (out.inboundNo || '') + receiveTxt)
    getList(); loadStatusCounts()
  }).catch(() => { stockInSubmitting.value = false })
}

/** 提交审核 */
function submitAudit(passed) {
  proxy.$refs['auditRef'].validate(valid => {
    if (valid) {
      const status = passed ? '2' : '7'
      const actionText = passed ? '通过' : '驳回'
      proxy.$modal.confirm(`确认${actionText}该采购订单？`).then(() => {
        return auditOrder(auditForm.value.orderId, status, auditForm.value.auditOpinion)
      }).then(() => {
        proxy.$modal.msgSuccess('审批成功')
        auditOpen.value = false
        getList(); loadStatusCounts()
      }).catch(() => {})
    }
  })
}

function handleExport() {
  proxy.download('pms/order/export', proxy.withExportIds({ ...proxy.addDateRange(queryParams.value, dateRange.value, 'Date') }, ids.value, 'orderId'), `purchase_order_${new Date().getTime()}.xlsx`)
}

function cancel() {
  open.value = false
  reset()
}

/** 打开采购员选择弹窗 */
function openUserPicker() {
  proxy.$refs.userPickerRef.open(form.value.buyerId)
}

/** 采购员选择确认回调 — 自动带出所在部门 */
function onUserPickerConfirm(user) {
  form.value.buyerId = user.userId
  form.value.buyerName = user.nickName
  if (user.deptId) {
    form.value.deptId = user.deptId
    form.value.deptName = user.deptName
  }
}

/** 清除采购员 */
function clearBuyer() {
  form.value.buyerId = undefined
  form.value.buyerName = undefined
  form.value.deptId = undefined
  form.value.deptName = undefined
}

/** 打开供应商选择弹窗 */
function openSupplierPicker() {
  proxy.$refs.supplierPickerRef.open(form.value.supplierId)
}

/** 供应商选择确认回调 */
function onSupplierPickerConfirm(supplier) {
  form.value.supplierId = supplier.supplierId
  form.value.supplierName = supplier.supplierName
}

/** 清除供应商 */
function clearSupplier() {
  form.value.supplierId = undefined
  form.value.supplierName = undefined
}

// 支持经营流水等页面通过 orderNo 查询参数直达本页（自动过滤定位）
const route = useRoute()
if (route.query.orderNo) { queryParams.value.orderNo = route.query.orderNo }
getList()
onActivated(() => { getList() })
</script>

<style scoped>
/* ===== Design Tokens ===== */
.pms-order-page {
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
.pms-order-page .surface { background:#fff; border:1px solid var(--ink-200); border-radius:var(--r-lg); box-shadow:var(--shadow-card); overflow:hidden; margin-bottom:8px; }
.pms-order-page .filter-card { padding:14px 20px 16px; }
.pms-order-page .filter-card .filter-head { display:flex; align-items:center; justify-content:space-between; margin-bottom:12px; }
.pms-order-page .filter-card .filter-title { display:flex; align-items:center; gap:8px; font-size:14px; font-weight:600; color:var(--ink-700); }
.pms-order-page .filter-card .filter-title .glyph { width:4px; height:14px; background:var(--brand-600); border-radius:2px; }
.pms-order-page .filter-card .adv-link { font-size:14px; color:var(--ink-500); text-decoration:none; display:flex; align-items:center; gap:4px; transition:color .15s; cursor:pointer; }
.pms-order-page .filter-card .adv-link:hover { color:var(--brand-600); }
.pms-order-page .filter-card .adv-link .chev { transition:transform .2s var(--ease-out); }
.pms-order-page .filter-card .adv-link.is-open .chev { transform:rotate(180deg); }
.pms-order-page .filter-card .filter-bar { display:grid; grid-template-columns:repeat(4, minmax(0,1fr)); gap:12px 16px; }
.pms-order-page .filter-card .filter-actions { display:flex; align-items:center; justify-content:space-between; margin-top:14px; padding-top:14px; border-top:1px dashed var(--ink-200); }
.pms-order-page .filter-card .filter-info { font-size:13px; color:var(--ink-500); display:flex; align-items:center; gap:6px; }
.pms-order-page .filter-card .filter-buttons { display:flex; gap:8px; }
.pms-order-page .field { display:flex; flex-direction:column; gap:6px; }
.pms-order-page .field label { font-size:14px; font-weight:500; color:var(--ink-700); display:flex; align-items:center; gap:6px; }
.pms-order-page .field .control { display:flex; align-items:center; height:36px; padding:0 12px; background:#fff; border:1px solid var(--ink-200); border-radius:var(--r-sm); transition:border-color .15s var(--ease-out), box-shadow .15s var(--ease-out); }
.pms-order-page .field .control:focus-within { border-color:var(--brand-500); box-shadow:0 0 0 3px rgba(99,102,241,.15); }
.pms-order-page .field .control :deep(.el-input__wrapper) { box-shadow:none !important; background:transparent !important; padding:0; height:34px; }
.pms-order-page .field .control :deep(.el-input__inner) { border:0; background:transparent; font-size:14px; color:var(--ink-900); height:34px; line-height:34px; }
.pms-order-page .field .control :deep(.el-input__inner::placeholder) { color:var(--ink-400); }
.pms-order-page .field .control :deep(.el-input__prefix) { color:var(--ink-400); margin-right:4px; }
.pms-order-page .field .control :deep(.el-input__prefix .el-icon) { font-size:14px; }
.pms-order-page .field .control :deep(.el-select) { width:100%; }
.pms-order-page .field .control :deep(.el-select .el-select__wrapper) { box-shadow:none !important; background:transparent !important; padding:0; min-height:34px; height:34px; }
.pms-order-page .field .control :deep(.el-select .el-select__wrapper .el-select__placeholder) { font-size:14px; color:var(--ink-900); }
.pms-order-page .field .control :deep(.el-select .el-select__wrapper.is-focused) { box-shadow:none !important; }
.pms-order-page .status-tabs { display:flex; align-items:center; gap:12px; padding:6px 10px 6px 12px; border-bottom:1px solid var(--ink-200); background:#fff; }
.pms-order-page .tabs-track { display:flex; align-items:center; gap:4px; flex:1; min-width:0; overflow-x:auto; scrollbar-width:none; }
.pms-order-page .tabs-track::-webkit-scrollbar { display:none; }
.pms-order-page .status-tab { display:inline-flex; align-items:center; gap:6px; height:32px; padding:0 12px; border-radius:var(--r-sm); font-size:14px; color:var(--ink-500); cursor:pointer; user-select:none; transition:all .15s var(--ease-out); white-space:nowrap; border:1px solid transparent; background:transparent; }
.pms-order-page .status-tab .dot { width:6px; height:6px; border-radius:50%; background:var(--ink-300); }
.pms-order-page .status-tab .count { font-size:12px; font-weight:600; padding:1px 6px; border-radius:999px; background:var(--ink-100); color:var(--ink-500); min-width:18px; text-align:center; line-height:1.4; font-feature-settings:"tnum" 1; }
.pms-order-page .status-tab:hover { background:var(--ink-50); color:var(--ink-700); }
.pms-order-page .status-tab.is-active { background:var(--brand-50); color:var(--brand-700); font-weight:600; border-color:var(--brand-200); }
.pms-order-page .status-tab.is-active .count { background:var(--brand-600); color:#fff; }
.pms-order-page .status-tab.is-active .dot { background:var(--brand-500); }
.pms-order-page .status-tab.tab-draft .dot { background:var(--amber-500); }
.pms-order-page .status-tab.tab-draft .count { background:var(--amber-50); color:var(--amber-700); }
.pms-order-page .status-tab.is-active.tab-draft .count { background:var(--amber-500); color:#fff; }
.pms-order-page .status-tab.tab-audit .dot { background:var(--blue-500); }
.pms-order-page .status-tab.tab-audit .count { background:var(--blue-50); color:var(--blue-700); }
.pms-order-page .status-tab.is-active.tab-audit .count { background:var(--blue-500); color:#fff; }
.pms-order-page .status-tab.tab-approved .dot, .pms-order-page .status-tab.tab-done .dot { background:var(--green-500); }
.pms-order-page .status-tab.tab-approved .count, .pms-order-page .status-tab.tab-done .count { background:var(--green-50); color:var(--green-700); }
.pms-order-page .status-tab.is-active.tab-approved .count, .pms-order-page .status-tab.is-active.tab-done .count { background:var(--green-500); color:#fff; }
.pms-order-page .status-tab.tab-reject .dot { background:var(--red-500); }
.pms-order-page .status-tab.tab-reject .count { background:var(--red-50); color:var(--red-700); }
.pms-order-page .status-tab.is-active.tab-reject .count { background:var(--red-500); color:#fff; }
.pms-order-page .status-tab.tab-void .dot { background:var(--ink-400); }
.pms-order-page .status-tab.tab-partial .dot { background:var(--violet-500, #8b5cf6); }
.pms-order-page .status-tab.tab-partial .count { background:var(--violet-50); color:#7c3aed; }
.pms-order-page .status-tab.is-active.tab-partial .count { background:var(--violet-500, #8b5cf6); color:#fff; }
.pms-order-page .tip-pill { display:inline-flex; align-items:center; gap:6px; height:30px; padding:0 12px; border-radius:999px; border:1px solid var(--ink-200); background:#fff; font-size:13px; color:var(--ink-500); cursor:pointer; transition:all .15s var(--ease-out); white-space:nowrap; }
.pms-order-page .tip-pill:hover { border-color:var(--brand-200); color:var(--brand-700); background:var(--brand-50); }
.pms-order-page .toolbar { display:flex; align-items:center; justify-content:space-between; padding:12px 20px; border-bottom:1px solid var(--ink-200); background:var(--ink-50); }
.pms-order-page .toolbar .left { display:flex; gap:8px; align-items:center; }
.pms-order-page .toolbar .right { display:flex; gap:8px; align-items:center; }
.pms-order-page .toolbar-divider { width:1px; height:18px; background:var(--ink-200); margin:0 4px; }
.pms-order-page .btn-soft { display:inline-flex; align-items:center; gap:6px; height:32px; padding:0 12px; font-size:14px; font-weight:500; border-radius:var(--r-sm); border:1px solid transparent; cursor:pointer; user-select:none; transition:all .15s var(--ease-out); }
.pms-order-page .btn-soft .el-icon { font-size:14px; }
.pms-order-page .btn-soft.is-outline { background:#fff; color:var(--ink-700); border-color:var(--ink-200); }
.pms-order-page .btn-soft.is-outline:hover { background:var(--ink-50); border-color:var(--ink-300); color:var(--ink-900); }
.pms-order-page .btn-soft.is-danger-outline { background:#fff; color:var(--red-700); border-color:#fecaca; }
.pms-order-page .btn-soft.is-danger-outline:hover { background:var(--red-50); border-color:var(--red-500); }
.pms-order-page .btn-soft:disabled { opacity:.5; cursor:not-allowed; }
.pms-order-page .btn-soft:disabled:hover { transform:none; box-shadow:none; }
.pms-order-page .table-wrap { overflow-x:auto; }
.pms-order-page .app-table { --el-table-bg-color:#fff; --el-table-header-bg-color:var(--ink-50); --el-table-row-hover-bg-color:#fafbff; --el-table-border-color:transparent; --el-table-text-color:var(--ink-700); --el-table-header-text-color:var(--ink-500); }
.pms-order-page .app-table :deep(.el-table__body td) { border-right-color:transparent !important; }
.pms-order-page .app-table :deep(.el-table__header th) { border-right-color:transparent !important; }
.pms-order-page .app-table :deep(.el-table__header th:hover) { border-right-color:var(--ink-200) !important; }
.pms-order-page .app-table :deep(.el-table__header th) { background:var(--ink-50) !important; color:var(--ink-500); font-weight:600; font-size:14px; letter-spacing:.02em; padding:12px 16px; border-bottom:1px solid var(--ink-200); }
.pms-order-page .app-table :deep(.el-table__body td) { padding:14px 16px; border-bottom:1px solid var(--ink-100); color:var(--ink-700); }
.pms-order-page .app-table :deep(.el-table__row:hover > td) { background:#fafbff !important; }
.pms-order-page .app-table :deep(.el-table__inner-wrapper::before) { display:none; }
.pms-order-page .app-table :deep(.el-table__border-left-patch) { display:none; }
.pms-order-page .app-table .rd-amount { font-feature-settings:"tnum" 1; font-variant-numeric:tabular-nums; color:var(--ink-900); font-weight:500; }
/* ===== Badges ===== */
.pms-order-page .badge { display:inline-flex; align-items:center; gap:5px; padding:3px 9px; border-radius:999px; font-size:13px; font-weight:600; line-height:1; border:1px solid transparent; }
.pms-order-page .badge .dot { width:6px; height:6px; border-radius:50%; }
.pms-order-page .badge.amber { background:var(--amber-50); color:var(--amber-700); border-color:#fde68a; }
.pms-order-page .badge.amber .dot { background:var(--amber-500); }
.pms-order-page .badge.blue { background:var(--blue-50); color:var(--blue-700); border-color:#bfdbfe; }
.pms-order-page .badge.blue .dot { background:var(--blue-500); }
.pms-order-page .badge.green { background:var(--green-50); color:var(--green-700); border-color:#a7f3d0; }
.pms-order-page .badge.green .dot { background:var(--green-500); }
.pms-order-page .badge.red { background:var(--red-50); color:var(--red-700); border-color:#fecaca; }
.pms-order-page .badge.red .dot { background:var(--red-500); }
.pms-order-page .badge.violet { background:var(--violet-50); color:var(--brand-700); border-color:var(--brand-200); }
.pms-order-page .badge.gray { background:var(--ink-100); color:var(--ink-500); border-color:var(--ink-200); }
.pms-order-page .badge.gray .dot { background:var(--ink-400); }
.pms-order-page .pagination-container { display:flex; align-items:center; justify-content:flex-end; padding:14px 20px; font-size:14px; color:var(--ink-500); background:#fff; border-top:1px solid transparent; }
.pms-order-page .pagination-container :deep(.el-pagination) { justify-content:flex-end; }
.pms-order-page .pagination-container :deep(.el-pagination .el-pager li) { border-radius:6px; border:1px solid var(--ink-200); background:#fff; min-width:32px; height:32px; line-height:32px; font-size:14px; color:var(--ink-700); margin:0 2px; }
.pms-order-page .pagination-container :deep(.el-pagination .el-pager li.is-active) { background:var(--brand-600); border-color:var(--brand-600); color:#fff; font-weight:600; box-shadow:0 4px 10px -2px rgba(79,70,229,.4); }
.pms-order-page .pagination-container :deep(.el-pagination .btn-prev), .pms-order-page .pagination-container :deep(.el-pagination .btn-next) { border-radius:6px; border:1px solid var(--ink-200); background:#fff; min-width:32px; height:32px; }
.pms-order-page .pagination-container :deep(.el-pagination .btn-prev:hover), .pms-order-page .pagination-container :deep(.el-pagination .btn-next:hover) { border-color:var(--brand-200); color:var(--brand-700); }
.pms-order-page .pagination-container :deep(.el-pagination .el-pagination__sizes .el-select__wrapper) { border-radius:6px; box-shadow:0 0 0 1px var(--ink-200) inset; }
@media (max-width:1100px) { .pms-order-page .filter-card .filter-bar { grid-template-columns:repeat(2,1fr); } }
@media (max-width:720px) { .pms-order-page .filter-card .filter-bar { grid-template-columns:1fr; } .pms-order-page .toolbar { flex-wrap:wrap; gap:10px; } }

.detail-summary {
  text-align: right;
  padding: 10px;
  background-color: #f5f7fa;
  border: 1px solid #e4e7ed;
  border-top: none;
  font-weight: bold;
}
.clear-icon {
  cursor: pointer;
  color: #c0c4cc;
  font-size: 14px;
}
.clear-icon:hover {
  color: #909399;
}
/* 必填标识（参照流程模块流程表单：红色星号） */
.req-mark {
  color: #f56c6c;
  font-style: normal;
  margin-left: 2px;
  font-weight: 600;
}
/* 表单必填项星号与流程表单保持一致 */
:deep(.el-form-item.is-required:not(.is-no-asterisk)) > .el-form-item__label:before {
  color: #f56c6c;
  font-weight: 600;
}
.rd-form-tip {
  margin-left: 4px;
  color: #c0c4cc;
  font-size: 14px;
  vertical-align: middle;
  cursor: help;
}
.rd-form-tip:hover {
  color: #909399;
}
.rd-select-empty {
  padding: 10px 0;
  text-align: center;
  color: #909399;
  font-size: 13px;
}
.reject-alert {
  margin-bottom: 16px;
}

.rd-empty-text {
  text-align: center;
  color: #909399;
  padding: 24px 0;
  font-size: 13px;
}

.receive-summary {
  display: flex;
  gap: 24px;
  padding: 10px 16px;
  background: #f5f7fa;
  border: 1px solid #e4e7ed;
  border-top: none;
  font-size: 13px;
}

.receive-summary .unqualified-total {
  color: #f56c6c;
}

.receive-summary .paid-total {
  color: #67c23a;
}

.status-help-content {
  max-height: 500px;
  overflow-y: auto;
  padding-right: 10px;
}

.status-help-content h4 {
  margin: 20px 0 12px 0;
  color: #303133;
  font-weight: 600;
  border-left: 4px solid #409eff;
  padding-left: 10px;
}

.status-help-content h4:first-child {
  margin-top: 0;
}

.status-flow {
  display: flex;
  align-items: center;
  flex-wrap: wrap;
  gap: 8px;
  padding: 16px;
  background-color: #f5f7fa;
  border-radius: 8px;
  margin-bottom: 8px;
}

.flow-item {
  display: flex;
  align-items: center;
  gap: 8px;
}

.flow-arrow {
  color: #909399;
  font-size: 16px;
}

:deep(.el-timeline-item__node) {
  background-color: transparent;
  border: 2px solid;
}

:deep(.el-timeline-item__node--primary) {
  border-color: #409eff;
}

:deep(.el-timeline-item__node--success) {
  border-color: #67c23a;
}

:deep(.el-timeline-item__node--warning) {
  border-color: #e6a23c;
}

:deep(.el-timeline-item__node--danger) {
  border-color: #f56c6c;
}

/* 操作列按钮对齐：每行2个按钮，flex-wrap 自动换行，按钮自适应内容宽度 */
:deep(.col-action) { padding: 6px 4px !important; }
:deep(.col-action .cell) { display: flex; justify-content: center; padding: 0; }
.action-btn-row { display: inline-flex; flex-wrap: wrap; justify-content: center; gap: 0; }
:deep(.col-action .el-button) { padding: 2px 4px; margin: 0 2px; white-space: nowrap; justify-content: center; }
:deep(.col-action .el-button + .el-button) { margin-left: 2px; }

/* ===== 一键入库弹窗（仿销售开单出库） ===== */
.ob-summary { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 10px; margin-bottom: 12px; }
.ob-summary-item { display: flex; align-items: center; gap: 10px; padding: 10px 14px; background: #f9fafb; border: 1px solid #e5e7eb; border-radius: 10px; }
.ob-summary-icon { display: flex; align-items: center; justify-content: center; width: 34px; height: 34px; border-radius: 8px; flex-shrink: 0; }
.ob-summary-icon.is-brand { background: #eff6ff; color: #2563eb; border: 1px solid #dbeafe; }
.ob-summary-icon.is-amber { background: #fffbeb; color: #d97706; border: 1px solid #fde68a; }
.ob-summary-icon.is-green { background: #ecfdf5; color: #10b981; border: 1px solid #a7f3d0; }
.ob-summary-meta { min-width: 0; }
.ob-summary-label { font-size: 12px; color: #6b7280; line-height: 1.4; }
.ob-summary-value { font-size: 14px; font-weight: 700; color: #111827; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
.ob-summary-value.is-amount { font-variant-numeric: tabular-nums; }
.ob-card-header { padding: 8px 14px; }
.ob-card-title { font-size: 14px; gap: 8px; }
.ob-card-icon { width: 28px; height: 28px; }
.ob-card-icon svg { width: 15px; height: 15px; }
.ob-header-stat { font-size: 12px; color: #6b7280; }
.ob-header-stat b { font-variant-numeric: tabular-nums; color: #2563eb; }
.ob-field-hint { margin-top: 6px; font-size: 12px; color: #9ca3af; line-height: 1.5; }
.ob-table-body { padding-top: 10px; }
.ob-table :deep(.el-table__header th) { background: #f9fafb; color: #4b5563; font-weight: 600; }
.ob-rule-tip { display: flex; align-items: flex-start; gap: 8px; margin-top: 10px; padding: 9px 12px; background: #eff6ff; border: 1px solid #dbeafe; border-radius: 8px; font-size: 12px; color: #4b5563; line-height: 1.7; }
.ob-rule-tip-icon { flex-shrink: 0; margin-top: 2px; color: #3b82f6; }
.ob-footer { display: flex; align-items: center; justify-content: space-between; }
.ob-footer-stat { font-size: 13px; color: #6b7280; }
.ob-footer-num { font-size: 16px; font-weight: 700; color: #059669; font-variant-numeric: tabular-nums; }
.ob-footer-actions { display: flex; gap: 8px; }
</style>
