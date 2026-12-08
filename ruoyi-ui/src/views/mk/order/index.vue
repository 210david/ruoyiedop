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
            <el-input v-model="queryParams.orderNo" placeholder="订单编号" clearable @keyup.enter="handleQuery">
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
          <div class="control is-select">
            <el-select v-model="queryParams.orderStatus" placeholder="订单状态" clearable @change="handleQuery">
              <template #prefix><el-icon><Filter /></el-icon></template>
              <el-option v-for="d in orderStatusOptions" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field">
          <div class="control">
            <el-input v-model="queryParams.contractNo" placeholder="合同编号" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <div class="control">
            <el-input v-model="queryParams.userName" placeholder="负责人" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <div class="control">
            <el-date-picker v-model="dateRange" type="daterange" range-separator="-" start-placeholder="创建时间起" end-placeholder="创建时间止" value-format="YYYY-MM-DD" style="width: 100%" />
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
            :class="[statusTabClass(s.value), { 'is-active': activeStatusTab === s.value }]"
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
          <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['marketing:order:add']">新增</el-button>
          <AiAssistButton v-hasPermi="['mk:ai:weeklyReport']" button-text="AI销售周报" :api="aiSalesWeeklyReport" @result="d => onAiText(d, '销售周报')" />
          <button type="button" class="btn-soft is-danger-outline" :disabled="multiple" @click="handleDelete" v-hasPermi="['marketing:order:remove']">
            <el-icon><Delete /></el-icon> 删除
          </button>
          <div class="toolbar-divider"></div>
          <button type="button" class="btn-soft is-outline" @click="handleExport" v-hasPermi="['marketing:order:export']">
            <el-icon><Download /></el-icon> 导出
          </button>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="mk_order_columns" />
        </div>
      </div>

      <!-- Table -->
      <div class="table-wrap">
        <el-table ref="tableRef" border v-loading="loading" :data="list" @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd" @sort-change="handleSortChange" class="app-table">
          <el-table-column type="selection" width="55" align="center" />
          <el-table-column type="index" label="序号" key="序号" :width="colWidth('序号', 85)" align="center" resizable />
          <el-table-column label="订单编号" prop="orderNo" key="orderNo" :width="colWidth('orderNo', 150)" resizable v-if="columns.orderNo.visible" />
          <el-table-column label="合同编号" prop="contractNo" key="contractNo" :width="colWidth('contractNo', 150)" resizable v-if="columns.contractNo.visible" />
          <el-table-column label="客户名称" prop="customerName" key="customerName" :min-width="colWidth('customerName', 180)" resizable show-overflow-tooltip v-if="columns.customerName.visible" />
          <el-table-column label="订单金额" prop="orderAmount" key="orderAmount" :width="colWidth('orderAmount', 120)" resizable align="right" v-if="columns.orderAmount.visible">
            <template #default="scope"><span class="rd-amount">￥{{ scope.row.orderAmount }}</span></template>
          </el-table-column>
          <el-table-column label="订单状态" prop="orderStatus" key="orderStatus" :width="colWidth('orderStatus', 100)" resizable align="center" v-if="columns.orderStatus.visible">
            <template #default="scope">
              <span class="badge" :class="badgeClass(scope.row.orderStatus)">
                <span class="dot"></span>{{ statusLabel(scope.row.orderStatus) }}
              </span>
            </template>
          </el-table-column>
          <el-table-column label="售后" :width="colWidth('售后', 110)" align="center" resizable>
            <template #default="scope">
              <el-tag v-if="Number(scope.row.hasReturn) > 0" size="small" type="warning" effect="light" style="margin-right:4px;">退货</el-tag>
              <el-tag v-if="Number(scope.row.hasExchange) > 0" size="small" type="info" effect="light">换货</el-tag>
              <span v-if="!Number(scope.row.hasReturn) && !Number(scope.row.hasExchange)" style="color:#94a3b8;">—</span>
            </template>
          </el-table-column>
          <el-table-column label="结算方式" prop="settleType" key="settleType" :width="colWidth('settleType', 100)" resizable align="center" v-if="columns.settleType.visible">
            <template #default="scope">
              <el-tag :type="scope.row.settleType === '0' ? 'warning' : 'info'" effect="light">{{ settleLabel(scope.row.settleType) }}</el-tag>
            </template>
          </el-table-column>
          <el-table-column label="负责人" prop="userName" key="userName" :width="colWidth('userName', 100)" resizable v-if="columns.userName.visible" />
          <el-table-column label="操作" :width="colWidth('操作', 240)" resizable align="center" fixed="right" class-name="col-action">
        <template #default="scope">
          <div class="action-btn-row">
          <el-button link type="primary" icon="View" @click="handleView(scope.row)">详情</el-button>
          <!-- 已审核 / 部分出库发货：开单出库 -->
          <el-button v-if="scope.row.orderStatus === '2' || scope.row.orderStatus === '3'" link type="success" icon="Promotion" @click="handleOutbound(scope.row)" v-hasPermi="['marketing:order:edit']">开单出库</el-button>
          <!-- 销货清单打印：已审核 / 部分出库发货 / 已完成 -->
          <el-button v-if="['2','3','4'].includes(scope.row.orderStatus)" link type="warning" icon="Printer" @click="handlePrintOrder(scope.row)">打印</el-button>
          <!-- 草稿/已驳回：提交 -->
          <el-button v-if="scope.row.orderStatus === '0' || scope.row.orderStatus === '5'" link type="success" icon="Promotion" @click="handleSubmit(scope.row)" v-hasPermi="['marketing:order:edit']">提交</el-button>
          <!-- 待审核：审核 -->
          <el-button v-if="scope.row.orderStatus === '1'" link type="primary" icon="Check" @click="handleAudit(scope.row)" v-hasPermi="['marketing:order:approve']">审核</el-button>
          <!-- 草稿/已驳回：修改 -->
          <el-button v-if="scope.row.orderStatus === '0' || scope.row.orderStatus === '5'" link type="primary" icon="Edit" @click="handleUpdate(scope.row)" v-hasPermi="['marketing:order:edit']">修改</el-button>
          <!-- 草稿/待审核/已审核（未出库）：作废 -->
          <el-button v-if="scope.row.orderStatus === '0' || scope.row.orderStatus === '1' || scope.row.orderStatus === '2'" link type="danger" icon="CircleClose" @click="handleVoid(scope.row)" v-hasPermi="['marketing:order:cancel']">作废</el-button>
          <!-- 部分出库发货/已出库发货：冲红（红字反冲，库存回补，订单回到已审核）；有售后单据时置灰并提示 -->
          <template v-if="scope.row.orderStatus === '3' || scope.row.orderStatus === '4'">
            <el-tooltip v-if="hasAfterSale(scope.row)" :content="afterSaleTip(scope.row)" placement="top">
              <span><el-button link type="danger" icon="RefreshLeft" disabled v-hasPermi="['marketing:order:red']">冲红</el-button></span>
            </el-tooltip>
            <el-button v-else link type="danger" icon="RefreshLeft" @click="handleRedReverse(scope.row)" v-hasPermi="['marketing:order:red']">冲红</el-button>
          </template>
          </div>
        </template>
      </el-table-column>
    </el-table>
      </div>

      <!-- Pagination -->
      <AiResultPanel :visible="aiPanelVisible" :content="aiPanelText" :latency-ms="aiLatency" @close="aiPanelVisible = false" />
      <pagination v-show="total > 0" :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
    </div>
    </div><!-- /订单列表视图 -->

    <!-- 销货清单打印预览（订单列表快捷打印） -->
    <el-dialog v-model="printOpen" title="销货清单" width="820px" append-to-body class="rd-dialog">
      <div id="order-bill-print" style="font-family:'Microsoft YaHei',sans-serif;padding:16px;color:#111;">
        <div style="text-align:center;font-size:22px;font-weight:700;letter-spacing:6px;margin-bottom:14px;">销 货 清 单</div>
        <div style="font-size:14px;line-height:2.2;display:flex;align-items:baseline;">
          <span style="flex:1;">单据编号：{{ printOrder.orderNo }}</span>
          <span style="flex:1;">录单日期：{{ printOrder.date }}</span>
        </div>
        <div style="font-size:14px;line-height:2.2;display:flex;align-items:baseline;margin-bottom:8px;">
          <span style="width:40%;">客户名称：{{ printOrder.customerName }}</span>
          <span style="width:30%;">联系人：{{ printOrder.contactName || '' }}</span>
          <span style="width:30%;">联系电话：{{ printOrder.contactPhone || '' }}</span>
        </div>
        <table style="width:100%;border-collapse:collapse;font-size:14px;">
          <thead>
            <tr>
              <th style="border:1px solid #444;padding:6px 10px;background:#f0f0f0;">序号</th>
              <th style="border:1px solid #444;padding:6px 10px;background:#f0f0f0;">商品名称</th>
              <th style="border:1px solid #444;padding:6px 10px;background:#f0f0f0;">规格</th>
              <th style="border:1px solid #444;padding:6px 10px;background:#f0f0f0;">单位</th>
              <th style="border:1px solid #444;padding:6px 10px;background:#f0f0f0;">数量</th>
              <th style="border:1px solid #444;padding:6px 10px;background:#f0f0f0;">单价</th>
              <th style="border:1px solid #444;padding:6px 10px;background:#f0f0f0;">金额</th>
              <th :style="'border:1px solid #444;padding:6px 10px;background:#f0f0f0;width:' + remarkColWidth">备注</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="(it, idx) in printOrder.items" :key="idx">
              <td style="border:1px solid #444;padding:6px 10px;text-align:center;">{{ idx + 1 }}</td>
              <td style="border:1px solid #444;padding:6px 10px;">{{ it.productName }}</td>
              <td style="border:1px solid #444;padding:6px 10px;">{{ it.productSpec }}</td>
              <td style="border:1px solid #444;padding:6px 10px;text-align:center;">{{ unitLabel(it.unit) }}</td>
              <td style="border:1px solid #444;padding:6px 10px;text-align:center;">{{ it.quantity }}</td>
              <td style="border:1px solid #444;padding:6px 10px;text-align:right;">{{ formatAmount(it.unitPrice) }}</td>
              <td style="border:1px solid #444;padding:6px 10px;text-align:right;">{{ formatAmount(it.subtotal) }}</td>
              <td style="border:1px solid #444;padding:6px 10px;word-break:break-all;line-height:1.6;">{{ it.remark }}</td>
            </tr>
          </tbody>
          <tfoot>
            <tr><td colspan="8" style="border:1px solid #444;padding:6px 10px;font-weight:700;">小计：￥{{ formatAmount(printOrder.totalAmount) }}　　总计大写：{{ toChineseNumber(printOrder.totalAmount) }}</td></tr>
          </tfoot>
        </table>
        <div style="font-size:13px;margin-top:14px;display:flex;justify-content:space-between;">
          <span>制单人：{{ printOrder.operName }}</span>
          <span>业务员：{{ printOrder.businessName || '—' }}</span>
          <span>收货人签字：{{ printOrder.receiverName ? printOrder.receiverName + '　' : '' }}＿＿＿＿＿＿</span>
          <span>打印日期：{{ printOrder.date }}</span>
        </div>
        <div style="font-size:13px;margin-top:10px;border-top:1px solid #444;padding-top:8px;">
          <div style="display:flex;margin-bottom:6px;">
            <span style="width:40%;">公司地址：曲靖市陆良县青山工业园区</span>
            <span style="width:30%;">公司电话：0874-6992723</span>
            <span style="width:30%;text-align:right;">业务：赵治强 13988925569</span>
          </div>
          <div style="margin:4px 0;">往来款项必须汇至以下全称银行账户：</div>
          <div style="display:flex;margin:2px 0;"><span style="width:40%;">中国工商银行陆良支行</span><span style="width:30%;text-align:center;">云南滇味鲜调味品有限公司</span><span style="width:30%;text-align:right;">250506400920006852</span></div>
          <div style="display:flex;margin:2px 0;"><span style="width:40%;">云南农村信用社（陆良县农村信用社）</span><span style="width:30%;text-align:center;">赵树明</span><span style="width:30%;text-align:right;">6231900022511384307</span></div>
        </div>
      </div>
      <template #footer>
        <el-button @click="printOpen = false">关 闭</el-button>
        <el-button type="primary" @click="printOrderBill">打 印</el-button>
      </template>
    </el-dialog>

    <!-- 已审核订单：开单出库（支持部分出库、明细级仓库） -->
    <el-dialog v-model="outboundOpen" width="1296px" append-to-body class="rd-dialog ob-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <path d="M1 3h13v13H1z"/>
              <path d="M14 8h4l3 3v5h-7V8z"/>
              <circle cx="5.5" cy="18.5" r="2.5"/>
              <circle cx="17.5" cy="18.5" r="2.5"/>
            </svg>
          </div>
          <span class="rd-detail-header-title">开单出库</span>
          <div class="rd-detail-header-sub">
            <span class="rd-detail-header-divider"></span>
            <span class="rd-detail-header-no">订单编号：{{ outboundForm.orderNo }}</span>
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
            <div class="ob-summary-label">客户名称</div>
            <div class="ob-summary-value">{{ outboundForm.customerName || '-' }}</div>
          </div>
        </div>
        <div class="ob-summary-item">
          <div class="ob-summary-icon is-amber">
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="12" y1="1" x2="12" y2="23"/><path d="M17 5H9.5a3.5 3.5 0 0 0 0 7h5a3.5 3.5 0 0 1 0 7H6"/></svg>
          </div>
          <div class="ob-summary-meta">
            <div class="ob-summary-label">订单金额</div>
            <div class="ob-summary-value is-amount">￥{{ formatAmount(outboundForm.orderAmount) }}</div>
          </div>
        </div>
        <div class="ob-summary-item">
          <div class="ob-summary-icon is-green">
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="9 11 12 14 22 4"/><path d="M21 12v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11"/></svg>
          </div>
          <div class="ob-summary-meta">
            <div class="ob-summary-label">本次出库合计</div>
            <div class="ob-summary-value is-amount">{{ outboundTotalQty }}</div>
          </div>
        </div>
      </div>

      <!-- 发货仓库：按明细逐行选择（默认一楼成品库），不同商品可发不同仓库 -->
      <section class="rd-card">
        <div class="rd-card-header ob-card-header">
          <div class="rd-card-title ob-card-title">
            <span class="rd-card-icon ob-card-icon">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M1 3h13v13H1z"/><path d="M14 8h4l3 3v5h-7V8z"/><circle cx="5.5" cy="18.5" r="2.5"/><circle cx="17.5" cy="18.5" r="2.5"/></svg>
            </span>
            本次出库明细
            <el-tag size="small" effect="plain" type="info">{{ outboundForm.items.length }} 行商品</el-tag>
          </div>
          <span class="ob-header-stat">可用库存合计：<b>{{ outboundStockTotal }}</b></span>
        </div>
        <div class="rd-card-body ob-table-body">
          <el-table :data="outboundForm.items" border size="small" max-height="360" v-loading="outboundLoading" class="ob-table">
            <el-table-column label="商品名称" prop="productName" min-width="150" show-overflow-tooltip />
            <el-table-column label="规格型号" prop="productSpec" width="110" show-overflow-tooltip />
            <el-table-column label="订单数量" prop="quantity" width="85" align="right" />
            <el-table-column label="已出库" prop="shippedQty" width="85" align="right" />
            <el-table-column width="110" align="right">
              <template #header><span>可用库存</span></template>
              <template #default="scope">
                <el-tooltip placement="top" :content="'订单剩余未出库 ' + scope.row.orderLeft + '；所选仓库可用库存 ' + (scope.row.stockAvail ?? '未知')">
                  <span :style="{ color: scope.row.stockAvail != null && scope.row.stockAvail < scope.row.orderLeft ? '#e6a23c' : '#67c23a', fontWeight: 600 }">
                    {{ scope.row.stockAvail ?? '—' }}
                  </span>
                </el-tooltip>
              </template>
            </el-table-column>
            <el-table-column width="200">
              <template #header><span>发货仓库<i class="req-mark">*</i>（可多选）</span></template>
              <template #default="scope">
                <el-select v-model="scope.row.warehouseIds" multiple collapse-tags filterable placeholder="请选择仓库" size="small" style="width:100%" @change="onOutboundWhChange(scope.row)">
                  <el-option v-for="w in warehouseOptions" :key="w.warehouseId" :label="w.warehouseName" :value="w.warehouseId">
                    <span style="float:left">{{ w.warehouseName }}</span>
                    <span style="float:right;color:#8492a6;font-size:12px">{{ (outboundStockMap[scope.row.materialId] || {})[w.warehouseId] ?? 0 }}</span>
                  </el-option>
                </el-select>
              </template>
            </el-table-column>
            <el-table-column width="160">
              <template #header><span>备注</span></template>
              <template #default="scope">
                <el-input v-model="scope.row.remark" size="small" maxlength="500" placeholder="明细备注（可编辑）" />
              </template>
            </el-table-column>
            <el-table-column label="本次出库" width="150" align="right">
              <template #default="scope">
                <el-input-number v-model="scope.row.thisQty" :min="0.01" :max="scope.row.orderLeft" :precision="2" :step="1" size="small" controls-position="right" :class="{ 'ob-qty-shortage': isShortage(scope.row) }" style="width:130px" />
              </template>
            </el-table-column>
            <el-table-column label="操作" width="70" align="center">
              <template #default="scope">
                <el-button link type="danger" icon="Delete" size="small" @click="removeOutboundLine(scope.$index)">删除</el-button>
              </template>
            </el-table-column>
          </el-table>
          <div class="ob-rule-tip">
            <el-icon class="ob-rule-tip-icon"><InfoFilled /></el-icon>
            <span>本次出库数量默认等于<b>订单剩余未出库数量</b>，可修改但不得超过它；不出的行请点击「删除」移除（出库数量不能为 0）。可用库存 = 所选仓库结存数量 - 锁定数量，<b>出库量超过可用库存时该行标红，提交时拦截提示</b>，请补货、加选仓库或调减数量。发货仓库默认<b>一楼成品库</b>，<b>支持多选</b>：单仓够发时只选一个仓库即可，提交后<b>按选择顺序优先从第一个仓库出完，不够再依次从后续仓库补</b>，各仓库分别生成出库单与发货单；备注可编辑并回写订单明细。本次出库合计等于订单剩余时订单转为<b>已出库发货</b>，小于时转为<b>部分出库发货</b>，剩余可再次出库。</span>
          </div>
        </div>
      </section>

      <template #footer>
        <div class="ob-footer">
          <span class="ob-footer-stat">本次出库 <b class="ob-footer-num">{{ outboundTotalQty }}</b> 件 / {{ outboundValidLines }} 行</span>
          <span class="ob-footer-actions">
            <el-button @click="outboundOpen = false">取 消</el-button>
            <el-button type="success" :loading="outboundSubmitting" @click="submitOutbound">
              <el-icon style="margin-right:4px"><CircleCheck /></el-icon>确认出库
            </el-button>
          </span>
        </div>
      </template>
    </el-dialog>

    <!-- 新增/修改对话框 -->
    <el-dialog v-model="open" width="1380px" append-to-body draggable class="rd-dialog order-form-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <path d="M9 11H3a1 1 0 0 0-1 1v10a1 1 0 0 0 1 1h18a1 1 0 0 0 1-1V3a1 1 0 0 0-1-1h-7"/>
              <path d="M9 3V1h4v2"/>
              <path d="M9 3v6h4V3"/>
              <path d="M3 15h6v3H3z"/>
              <path d="M15 15h6v3h-6z"/>
            </svg>
          </div>
          <span class="rd-detail-header-title">{{ title }}</span>
          <div class="rd-detail-header-sub" v-if="form.orderNo">
            <span class="rd-detail-header-divider"></span>
            <span class="rd-detail-header-no">编号：{{ form.orderNo }}</span>
          </div>
        </div>
      </template>
      <el-form ref="orderRef" :model="form" :rules="rules" label-width="100px">
        <div class="rd-page rd-page--wide">
          <!-- 订单基本信息 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('basic')">
              <div class="rd-card-title">
                <span class="rd-card-icon">
                  <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/>
                    <polyline points="14 2 14 8 20 8"/>
                    <line x1="16" y1="13" x2="8" y2="13"/>
                    <line x1="16" y1="17" x2="8" y2="17"/>
                  </svg>
                </span>
                订单基本信息
              </div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.basic }" aria-label="折叠">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
              </button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.basic">
              <el-row>
                <el-col :span="8"><el-form-item label="订单编号" prop="orderNo"><el-input v-model="form.orderNo" placeholder="保存后自动生成" disabled /></el-form-item></el-col>
                <el-col :span="8"><el-form-item prop="contractId">
                  <template #label>
                    <span>关联合同</span>
                    <el-tooltip content="仅可选择审批通过且已生效的合同" placement="top">
                      <el-icon class="rd-form-tip"><question-filled /></el-icon>
                    </el-tooltip>
                  </template>
                  <el-input v-model="form.contractNo" readonly placeholder="请选择合同" style="width: 100%" @click="openContractPicker">
                    <template #append><el-button icon="Search" @click="openContractPicker" /></template>
                    <template #suffix>
                      <el-icon v-if="form.contractNo" class="clear-icon" @click.stop="clearContract"><CircleClose /></el-icon>
                    </template>
                  </el-input>
                </el-form-item></el-col>
                <el-col :span="8"><el-form-item label="关联客户" prop="customerId">
                  <el-input v-model="form.customerName" readonly placeholder="请选择客户" style="width: 100%" @click="openCustomerPicker">
                    <template v-if="form.customerName" #append>
                      <el-button icon="CircleClose" @click.stop="clearCustomer" />
                    </template>
                    <template v-else #append>
                      <el-button icon="Search" @click="openCustomerPicker" />
                    </template>
                  </el-input>
                </el-form-item></el-col>
                <el-col :span="8"><el-form-item prop="orderAmount">
                  <template #label>
                    <span>订单金额</span>
                    <el-tooltip content="根据订单明细自动计算" placement="top">
                      <el-icon class="rd-form-tip"><question-filled /></el-icon>
                    </el-tooltip>
                  </template>
                  <el-input-number v-model="form.orderAmount" :min="0" :precision="2" controls-position="right" disabled style="width: 100%" />
                </el-form-item></el-col>
                <el-col :span="8"><el-form-item label="订单状态" prop="orderStatus">
                  <el-select v-model="form.orderStatus" disabled style="width: 100%">
                    <el-option v-for="d in orderStatusOptions" :key="d.value" :label="d.label" :value="d.value" />
                  </el-select>
                </el-form-item></el-col>
                <el-col :span="8"><el-form-item prop="settleType">
                  <template #label>
                    <span>结算方式</span>
                    <el-tooltip content="个人客户强制现结，下单与审核双节点拦截" placement="top">
                      <el-icon class="rd-form-tip"><question-filled /></el-icon>
                    </el-tooltip>
                  </template>
                  <el-select v-model="form.settleType" :disabled="isPersonalOrder" style="width: 100%">
                    <el-option v-for="d in mk_settle_type" :key="d.value" :label="d.label" :value="d.value" />
                  </el-select>
                </el-form-item></el-col>
              </el-row>
            </div>
          </section>

          <!-- 订单明细 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('items')">
              <div class="rd-card-title">
                <span class="rd-card-icon">
                  <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <line x1="8" y1="6" x2="21" y2="6"/>
                    <line x1="8" y1="12" x2="21" y2="12"/>
                    <line x1="8" y1="18" x2="21" y2="18"/>
                    <line x1="3" y1="6" x2="3.01" y2="6"/>
                    <line x1="3" y1="12" x2="3.01" y2="12"/>
                    <line x1="3" y1="18" x2="3.01" y2="18"/>
                  </svg>
                </span>
                订单明细
              </div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.items }" aria-label="折叠">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
              </button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.items">
              <div style="font-size:12px;color:#909399;margin-bottom:8px;">选客户后选商品自动带出「客户×商品」约定价；明细可填备注（赠品说明等），允许赠品行单价为 0，但所有明细不能全部为 0（0 价不回写价格政策）；保存草稿或提交审批后，在列表对已审核订单执行「开单出库」。</div>
              <el-row :gutter="10" class="mb8">
                <el-col :span="1.5"><el-button type="primary" plain icon="Plus" size="small" @click="handleAddItem">添加明细</el-button></el-col>
              </el-row>
              <el-table border :data="form.itemList" size="small" class="order-item-table">
                <el-table-column label="行号" prop="lineNo" width="70" align="center" />
                <el-table-column label="商品编码" prop="materialCode" width="140" align="center">
                  <template #default="scope"><span>{{ scope.row.materialCode || '—' }}</span></template>
                </el-table-column>
                <el-table-column label="商品名称" min-width="180" align="center">
                  <template #default="scope">
                    <el-input :model-value="scope.row.materialCode ? scope.row.materialCode + ' - ' + scope.row.productName : ''" readonly size="small" placeholder="选择商品" @click="openMaterialPicker(scope.$index)">
                      <template v-if="scope.row.materialCode" #append><el-button icon="CircleClose" size="small" @click.stop="clearMaterial(scope.$index)" /></template>
                      <template v-else #append><el-button icon="Search" size="small" @click="openMaterialPicker(scope.$index)" /></template>
                    </el-input>
                  </template>
                </el-table-column>
                <el-table-column label="规格型号" width="140" align="center">
                  <template #default="scope"><span>{{ scope.row.productSpec }}</span></template>
                </el-table-column>
                <el-table-column label="单位" width="90" align="center">
                  <template #default="scope">
                    <el-select v-model="scope.row.unit" size="small" placeholder="单位" style="width: 100%">
                      <el-option v-for="d in wms_unit" :key="d.value" :label="d.label" :value="d.value" />
                    </el-select>
                  </template>
                </el-table-column>
                <el-table-column width="100" align="center">
                  <template #header><span>数量<i class="req-mark">*</i></span></template>
                  <template #default="scope">
                    <el-input-number v-model="scope.row.quantity" :min="1" :controls="false" size="small" placeholder="请输入" style="width: 100%" @change="calcSubtotal(scope.$index)" />
                  </template>
                </el-table-column>
                <el-table-column width="150" align="center">
                  <template #header><span>单价<i class="req-mark">*</i></span></template>
                  <template #default="scope">
                    <el-input-number v-model="scope.row.unitPrice" :min="0" :precision="2" :controls="false" size="small" placeholder="请输入" style="width: 100%" @change="calcSubtotal(scope.$index)" />
                    <el-tag v-if="scope.row.priceSource" size="small" effect="plain" type="success" style="margin-top:2px">{{ scope.row.priceSource }}</el-tag>
                  </template>
                </el-table-column>
                <el-table-column label="小计" width="120" align="center">
                  <template #default="scope">{{ formatAmount(scope.row.subtotal) }}</template>
                </el-table-column>
                <el-table-column label="备注" min-width="150" align="center">
                  <template #default="scope">
                    <el-input v-model="scope.row.remark" size="small" placeholder="赠品说明等，选填" maxlength="500" style="width: 100%" />
                  </template>
                </el-table-column>
                <el-table-column label="操作" width="80" align="center">
                  <template #default="scope">
                    <el-button link type="danger" icon="Delete" size="small" @click="handleDeleteItem(scope.$index)">删除</el-button>
                  </template>
                </el-table-column>
              </el-table>
            </div>
          </section>

          <!-- 负责信息 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('owner')">
              <div class="rd-card-title">
                <span class="rd-card-icon">
                  <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"/>
                    <circle cx="9" cy="7" r="4"/>
                    <path d="M23 21v-2a4 4 0 0 0-3-3.87"/>
                    <path d="M16 3.13a4 4 0 0 1 0 7.75"/>
                  </svg>
                </span>
                负责信息
              </div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.owner }" aria-label="折叠">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
              </button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.owner">
              <el-row>
                <el-col :span="12"><el-form-item label="负责人" prop="userId">
                  <el-input v-model="form.userName" readonly placeholder="请选择负责人" style="width: 100%" @click="openUserPicker">
                    <template #append>
                      <el-button icon="Search" @click="openUserPicker" />
                    </template>
                    <template #suffix>
                      <el-icon v-if="form.userName" class="clear-icon" @click.stop="clearUser"><CircleClose /></el-icon>
                    </template>
                  </el-input>
                </el-form-item></el-col>
                <el-col :span="12"><el-form-item label="所属部门" prop="deptId">
                  <el-input v-model="form.deptName" readonly placeholder="请选择部门" style="width: 100%" @click="openDeptPicker">
                    <template #append>
                      <el-button icon="Search" @click="openDeptPicker" />
                    </template>
                    <template #suffix>
                      <el-icon v-if="form.deptName" class="clear-icon" @click.stop="clearDept"><CircleClose /></el-icon>
                    </template>
                  </el-input>
                </el-form-item></el-col>
              </el-row>
            </div>
          </section>

          <!-- 其他信息 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('other')">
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
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.other }" aria-label="折叠">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
              </button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.other">
              <el-form-item label="备注" prop="remark"><el-input v-model="form.remark" type="textarea" :rows="2" placeholder="请输入备注" /></el-form-item>
            </div>
          </section>

          <!-- 审核记录（含驳回提示） -->
<section class="rd-card" v-if="form.auditLogList && form.auditLogList.length">
<div class="rd-card-header" @click="toggleCard('formAudit')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 11l3 3L22 4"/><path d="M21 12v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11"/></svg></span>审核记录</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.formAudit }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
<div class="rd-card-body" v-show="!collapsedCards.formAudit" style="display:block">
              <el-alert v-if="form.orderStatus === '5'" type="warning" :closable="false" show-icon class="reject-alert">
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
        <template v-if="!form.orderId">
          <el-button type="primary" plain icon="Document" @click="submitForm('draft')">保存</el-button>
          <el-button type="primary" plain icon="Promotion" @click="submitForm('submit')">提交</el-button>
          <el-button @click="cancel">取消</el-button>
        </template>
        <template v-else>
          <el-button type="primary" @click="submitForm('edit')">确 定</el-button>
          <el-button @click="cancel">取 消</el-button>
        </template>
      </template>
    </el-dialog>

    <!-- 查看详情对话框 -->
    <el-dialog v-model="viewOpen" width="1200px" append-to-body draggable class="rd-dialog order-detail-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <path d="M9 11H3a1 1 0 0 0-1 1v10a1 1 0 0 0 1 1h18a1 1 0 0 0 1-1V3a1 1 0 0 0-1-1h-7"/>
              <path d="M9 3V1h4v2"/>
              <path d="M9 3v6h4V3"/>
              <path d="M3 15h6v3H3z"/>
              <path d="M15 15h6v3h-6z"/>
            </svg>
          </div>
          <span class="rd-detail-header-title">订单详情</span>
          <div class="rd-detail-header-sub" v-if="viewForm.orderNo">
            <span class="rd-detail-header-divider"></span>
            <span class="rd-detail-header-no">编号：{{ viewForm.orderNo }}</span>
            <dict-tag :options="marketing_order_status" :value="viewForm.orderStatus" />
          </div>
        </div>
      </template>
      <div class="rd-page">
        <!-- 基本信息 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('basic')">
            <div class="rd-card-title">
              <span class="rd-card-icon">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                  <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/>
                  <polyline points="14 2 14 8 20 8"/>
                  <line x1="16" y1="13" x2="8" y2="13"/>
                  <line x1="16" y1="17" x2="8" y2="17"/>
                </svg>
              </span>
              基本信息
            </div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.basic }" aria-label="折叠">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
            </button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.basic">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">订单编号</span><div class="rd-value">{{ viewForm.orderNo }}</div></div>
              <div class="rd-item"><span class="rd-label">合同编号</span><div class="rd-value">{{ viewForm.contractNo }}</div></div>
              <div class="rd-item"><span class="rd-label">客户名称</span><div class="rd-value">{{ viewForm.customerName }}</div></div>
              <div class="rd-item"><span class="rd-label">订单金额</span><div class="rd-value rd-value--large rd-amount">￥{{ formatAmount(viewForm.orderAmount) }}</div></div>
              <div class="rd-item"><span class="rd-label">订单状态</span><div class="rd-value"><dict-tag :options="marketing_order_status" :value="viewForm.orderStatus" /></div></div>
              <div class="rd-item" v-if="viewForm.finishTime"><span class="rd-label">完成时间</span><div class="rd-value">{{ viewForm.finishTime }}</div></div>
            </div>
          </div>
        </section>

        <!-- 订单明细 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('items')">
            <div class="rd-card-title">
              <span class="rd-card-icon">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                  <line x1="8" y1="6" x2="21" y2="6"/>
                  <line x1="8" y1="12" x2="21" y2="12"/>
                  <line x1="8" y1="18" x2="21" y2="18"/>
                  <line x1="3" y1="6" x2="3.01" y2="6"/>
                  <line x1="3" y1="12" x2="3.01" y2="12"/>
                  <line x1="3" y1="18" x2="3.01" y2="18"/>
                </svg>
              </span>
              订单明细
            </div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.items }" aria-label="折叠">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
            </button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.items">
            <el-table border :data="viewForm.itemList" size="small" v-if="viewForm.itemList && viewForm.itemList.length > 0">
              <el-table-column label="行号" prop="lineNo" width="70" align="center" />
              <el-table-column label="商品编码" prop="materialCode" width="140" align="center">
                <template #default="scope"><span>{{ scope.row.materialCode || '—' }}</span></template>
              </el-table-column>
              <el-table-column label="商品名称" prop="productName" show-overflow-tooltip align="center" />
              <el-table-column label="规格型号" prop="productSpec" width="140" align="center" />
              <el-table-column label="单位" width="80" align="center">
                <template #default="scope"><dict-tag :options="wms_unit" :value="scope.row.unit" /></template>
              </el-table-column>
              <el-table-column label="数量" prop="quantity" width="80" align="center" />
              <el-table-column label="已发货" width="80" align="center">
                <template #default="scope"><span>{{ scope.row.shippedQty || 0 }}</span></template>
              </el-table-column>
              <el-table-column label="单价" width="100" align="center">
                <template #default="scope">{{ formatAmount(scope.row.unitPrice) }}</template>
              </el-table-column>
              <el-table-column label="小计" width="120" align="center">
                <template #default="scope">{{ formatAmount(scope.row.subtotal) }}</template>
              </el-table-column>
              <el-table-column label="备注" min-width="120" align="center" show-overflow-tooltip>
                <template #default="scope"><span>{{ scope.row.remark || '—' }}</span></template>
              </el-table-column>
            </el-table>
            <div class="rd-empty" v-else>
              <svg class="rd-empty-icon" width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"><line x1="8" y1="6" x2="21" y2="6"/><line x1="8" y1="12" x2="21" y2="12"/><line x1="8" y1="18" x2="21" y2="18"/><line x1="3" y1="6" x2="3.01" y2="6"/><line x1="3" y1="12" x2="3.01" y2="12"/><line x1="3" y1="18" x2="3.01" y2="18"/></svg>
              <p class="rd-empty-text">暂无订单明细</p>
            </div>
          </div>
        </section>

        <!-- 售后记录（退货/换货） -->
        <section class="rd-card" v-if="viewAfterSales.length > 0">
          <div class="rd-card-header" @click="toggleCard('afterSales')">
            <div class="rd-card-title">
              <span class="rd-card-icon">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 12a9 9 0 1 0 9-9"/><polyline points="3 4 3 12 11 12"/></svg>
              </span>
              售后记录
            </div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.afterSales }" aria-label="折叠">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
            </button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.afterSales">
            <el-table border :data="viewAfterSales" size="small">
              <el-table-column label="类型" width="80" align="center">
                <template #default="scope">
                  <el-tag size="small" :type="scope.row.type === '退货' ? 'warning' : 'info'" effect="light">{{ scope.row.type }}</el-tag>
                </template>
              </el-table-column>
              <el-table-column label="单号" prop="no" width="180" align="center" />
              <el-table-column label="状态" width="100" align="center">
                <template #default="scope">{{ scope.row.statusLabel }}</template>
              </el-table-column>
              <el-table-column label="金额/差额" width="120" align="right">
                <template #default="scope">{{ formatAmount(scope.row.amount) }}</template>
              </el-table-column>
              <el-table-column label="创建时间" prop="time" width="170" align="center" />
              <el-table-column label="原因/摘要" prop="reason" show-overflow-tooltip />
            </el-table>
          </div>
        </section>

        <!-- 负责信息 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('owner')">
            <div class="rd-card-title">
              <span class="rd-card-icon">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                  <path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"/>
                  <circle cx="9" cy="7" r="4"/>
                  <path d="M23 21v-2a4 4 0 0 0-3-3.87"/>
                  <path d="M16 3.13a4 4 0 0 1 0 7.75"/>
                </svg>
              </span>
              负责信息
            </div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.owner }" aria-label="折叠">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
            </button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.owner">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">负责人</span><div class="rd-value">{{ viewForm.userName }}</div></div>
              <div class="rd-item"><span class="rd-label">所属部门</span><div class="rd-value">{{ viewForm.deptName }}</div></div>
              <div class="rd-item"><span class="rd-label">创建时间</span><div class="rd-value">{{ viewForm.createTime }}</div></div>
            </div>
          </div>
        </section>

        <!-- 其他信息 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('other')">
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
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.other }" aria-label="折叠">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
            </button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.other">
            <div class="rd-grid">
              <div class="rd-item rd-item--full">
                <span class="rd-label">备注</span>
                <div class="rd-value" :class="{ 'rd-value--muted': !viewForm.remark }">{{ viewForm.remark || '暂无备注' }}</div>
              </div>
              <div class="rd-item rd-item--full" v-if="viewForm.cancelReason">
                <span class="rd-label">作废原因</span>
                <div class="rd-value">{{ viewForm.cancelReason }}</div>
              </div>
            </div>
          </div>
        </section>

        <!-- 审核记录 -->
<section class="rd-card" v-if="viewForm.auditLogList && viewForm.auditLogList.length">
<div class="rd-card-header" @click="toggleCard('viewAudit')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 11l3 3L22 4"/><path d="M21 12v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11"/></svg></span>审核记录</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.viewAudit }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
<div class="rd-card-body" v-show="!collapsedCards.viewAudit" style="display:block">
            <div class="rd-timeline">
              <div class="rd-timeline-item" v-for="log in viewForm.auditLogList" :key="log.logId">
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

<!-- 作废订单对话框 -->
    <el-dialog v-model="voidOpen" width="720px" append-to-body draggable class="rd-dialog order-cancel-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <circle cx="12" cy="12" r="10"/>
              <line x1="15" y1="9" x2="9" y2="15"/>
              <line x1="9" y1="9" x2="15" y2="15"/>
            </svg>
          </div>
          <span class="rd-detail-header-title">订单作废</span>
          <div class="rd-detail-header-sub" v-if="voidForm.orderNo">
            <span class="rd-detail-header-divider"></span>
            <span class="rd-detail-header-no">编号：{{ voidForm.orderNo }}</span>
          </div>
        </div>
      </template>
      <el-form label-width="100px">
        <div class="rd-page">
          <!-- 订单信息 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('cancelOrder')">
              <div class="rd-card-title">
                <span class="rd-card-icon">
                  <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/>
                    <polyline points="14 2 14 8 20 8"/>
                    <line x1="16" y1="13" x2="8" y2="13"/>
                    <line x1="16" y1="17" x2="8" y2="17"/>
                  </svg>
                </span>
                订单信息
              </div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.cancelOrder }" aria-label="折叠">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
              </button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.cancelOrder">
              <div class="rd-grid">
                <div class="rd-item"><span class="rd-label">订单编号</span><div class="rd-value">{{ voidForm.orderNo }}</div></div>
              </div>
            </div>
          </section>

          <!-- 作废信息 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('cancelInfo')">
              <div class="rd-card-title">
                <span class="rd-card-icon">
                  <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <circle cx="12" cy="12" r="10"/>
                    <line x1="15" y1="9" x2="9" y2="15"/>
                    <line x1="9" y1="9" x2="15" y2="15"/>
                  </svg>
                </span>
                作废信息
              </div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.cancelInfo }" aria-label="折叠">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
              </button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.cancelInfo">
              <el-form-item label="作废原因">
                <el-input v-model="voidForm.voidReason" type="textarea" :rows="3" placeholder="请输入作废原因" />
              </el-form-item>
            </div>
          </section>
        </div>
      </el-form>
      <template #footer>
        <el-button type="danger" @click="submitVoid">确认作废</el-button>
        <el-button @click="voidOpen = false">取 消</el-button>
      </template>
    </el-dialog>

    <!-- 冲红对话框（红字反冲） -->
    <el-dialog v-model="redOpen" width="924px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 12a9 9 0 1 0 9-9"/><polyline points="3 4 3 12 11 12"/></svg>
          </div>
          <span class="rd-detail-header-title">销售开单冲红</span>
          <div class="rd-detail-header-sub" v-if="redForm.orderNo">
            <span class="rd-detail-header-divider"></span>
            <span class="rd-detail-header-no">编号：{{ redForm.orderNo }}</span>
          </div>
        </div>
      </template>
      <el-form :model="redForm" label-width="100px">
        <div class="rd-page">
          <!-- 订单信息 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('redOrder')">
              <div class="rd-card-title">
                <span class="rd-card-icon">
                  <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/></svg>
                </span>
                订单信息
              </div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.redOrder }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.redOrder">
              <div class="rd-grid">
                <div class="rd-item"><span class="rd-label">订单编号</span><div class="rd-value">{{ redForm.orderNo || '-' }}</div></div>
                <div class="rd-item"><span class="rd-label">合同编号</span><div class="rd-value">{{ redForm.contractNo || '-' }}</div></div>
                <div class="rd-item"><span class="rd-label">客户名称</span><div class="rd-value">{{ redForm.customerName || '-' }}</div></div>
                <div class="rd-item"><span class="rd-label">订单金额</span><div class="rd-value rd-value--large rd-amount">￥{{ formatAmount(redForm.orderAmount) }}</div></div>
                <div class="rd-item"><span class="rd-label">订单状态</span><div class="rd-value"><dict-tag :options="marketing_order_status" :value="redForm.orderStatus" /></div></div>
                <div class="rd-item"><span class="rd-label">结算方式</span><div class="rd-value">{{ settleLabel(redForm.settleType) }}</div></div>
                <div class="rd-item"><span class="rd-label">负责人</span><div class="rd-value">{{ redForm.userName || '-' }}</div></div>
                <div class="rd-item"><span class="rd-label">下单时间</span><div class="rd-value">{{ redForm.createTime || '-' }}</div></div>
                <div class="rd-item rd-item--full"><span class="rd-label">备注</span><div class="rd-value">{{ redForm.remark || '-' }}</div></div>
              </div>
            </div>
          </section>

          <!-- 冲红商品明细 -->
          <section class="rd-card" v-if="redForm.itemList && redForm.itemList.length > 0">
            <div class="rd-card-header" @click="toggleCard('redItems')">
              <div class="rd-card-title">
                <span class="rd-card-icon">
                  <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="8" y1="6" x2="21" y2="6"/><line x1="8" y1="12" x2="21" y2="12"/><line x1="8" y1="18" x2="21" y2="18"/><line x1="3" y1="6" x2="3.01" y2="6"/><line x1="3" y1="12" x2="3.01" y2="12"/><line x1="3" y1="18" x2="3.01" y2="18"/></svg>
                </span>
                冲红商品明细
              </div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.redItems }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.redItems">
              <el-table border :data="redForm.itemList" size="small">
                <el-table-column label="行号" prop="lineNo" width="70" align="center" />
                <el-table-column label="商品编码" prop="materialCode" width="140" align="center">
                  <template #default="scope"><span>{{ scope.row.materialCode || '—' }}</span></template>
                </el-table-column>
                <el-table-column label="商品名称" prop="productName" show-overflow-tooltip align="center" />
                <el-table-column label="规格型号" prop="productSpec" width="140" align="center" />
                <el-table-column label="单位" width="80" align="center"><template #default="scope"><span class="badge gray"><span class="dot"></span>{{ unitLabel(scope.row.unit) }}</span></template></el-table-column>
                <el-table-column label="数量" prop="quantity" width="80" align="center" />
                <el-table-column label="已出库" prop="shippedQty" width="90" align="right" />
                <el-table-column label="已退货" width="80" align="right">
                  <template #default="scope">{{ returnedQtyOf(scope.row.materialId) }}</template>
                </el-table-column>
                <el-table-column label="已换货" width="90" align="right">
                  <template #default="scope">{{ exchangedQtyOf(scope.row.materialId) }}</template>
                </el-table-column>
                <el-table-column label="单价" width="100" align="center"><template #default="scope">{{ formatAmount(scope.row.unitPrice) }}</template></el-table-column>
                <el-table-column label="小计" width="120" align="center"><template #default="scope">{{ formatAmount(scope.row.subtotal) }}</template></el-table-column>
              </el-table>
            </div>
          </section>

          <!-- 售后记录（退货/换货）：存在则不能冲红，仅用于说明原因 -->
          <section class="rd-card" v-if="redForm.afterSales && redForm.afterSales.length > 0">
            <div class="rd-card-header" @click="toggleCard('afterSales')">
              <div class="rd-card-title">
                <span class="rd-card-icon">
                  <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 12a9 9 0 1 0 9-9"/><polyline points="3 4 3 12 11 12"/></svg>
                </span>
                售后记录（存在售后单据，不能冲红）
              </div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.afterSales }" aria-label="折叠">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
              </button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.afterSales">
              <el-table border :data="redForm.afterSales" size="small">
                <el-table-column label="类型" width="80" align="center">
                  <template #default="scope">
                    <el-tag size="small" :type="scope.row.type === '退货' ? 'warning' : 'info'" effect="light">{{ scope.row.type }}</el-tag>
                  </template>
                </el-table-column>
                <el-table-column label="单号" prop="no" width="180" align="center" />
                <el-table-column label="状态" width="100" align="center">
                  <template #default="scope">{{ scope.row.statusLabel }}</template>
                </el-table-column>
                <el-table-column label="金额/差额" width="120" align="right">
                  <template #default="scope">{{ formatAmount(scope.row.amount) }}</template>
                </el-table-column>
                <el-table-column label="创建时间" prop="time" width="170" align="center" />
                <el-table-column label="原因/摘要" prop="reason" show-overflow-tooltip />
              </el-table>
            </div>
          </section>

          <!-- 冲红信息 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('redInfo')">
              <div class="rd-card-title">
                <span class="rd-card-icon">
                  <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 12a9 9 0 1 0 9-9"/><polyline points="3 4 3 12 11 12"/></svg>
                </span>
                冲红信息
              </div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.redInfo }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.redInfo">
              <el-alert type="warning" :closable="false" show-icon style="margin-bottom:16px;">
                <template #title>
                  冲红将生成镜像负数出库单（红字反冲）：库存按批次回补、关联发货单取消，订单回到「已审核」状态可重新开单更正。原单保留可追溯，不可重复冲红。
                </template>
              </el-alert>
              <el-form-item label="冲红原因" prop="redReason" :rules="[{ required: true, message: '请输入冲红原因', trigger: 'blur' }]">
                <el-input v-model="redForm.redReason" type="textarea" :rows="3" maxlength="200" show-word-limit placeholder="请输入冲红原因（开错数量、开错价格、客户取消等）" />
              </el-form-item>
            </div>
          </section>
        </div>
      </el-form>
      <template #footer>
        <el-button type="danger" :loading="redSubmitting" @click="submitRedReverse">确认冲红</el-button>
        <el-button @click="redOpen = false">取 消</el-button>
      </template>
    </el-dialog>

    <!-- 审核对话框 -->
    <el-dialog v-model="auditOpen" width="1152px" append-to-body draggable class="rd-dialog order-audit-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 11l3 3L22 4"/><path d="M21 12v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11"/></svg>
          </div>
          <span class="rd-detail-header-title">订单审核</span>
          <div class="rd-detail-header-sub" v-if="auditData.orderNo">
            <span class="rd-detail-header-divider"></span>
            <span class="rd-detail-header-no">编号：{{ auditData.orderNo }}</span>
          </div>
        </div>
      </template>
      <div class="rd-page">
        <!-- 订单信息摘要 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('auditOrder')">
            <div class="rd-card-title">
              <span class="rd-card-icon">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/></svg>
              </span>
              订单信息
            </div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.auditOrder }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.auditOrder">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">订单编号</span><div class="rd-value">{{ auditData.orderNo || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">合同编号</span><div class="rd-value">{{ auditData.contractNo || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">客户名称</span><div class="rd-value">{{ auditData.customerName || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">订单金额</span><div class="rd-value rd-value--large rd-amount">￥{{ formatAmount(auditData.orderAmount) }}</div></div>
              <div class="rd-item"><span class="rd-label">订单状态</span><div class="rd-value"><dict-tag :options="marketing_order_status" :value="auditData.orderStatus" /></div></div>
              <div class="rd-item"><span class="rd-label">负责人</span><div class="rd-value">{{ auditData.userName || '-' }}</div></div>
              <div class="rd-item rd-item--full"><span class="rd-label">备注</span><div class="rd-value">{{ auditData.remark || '-' }}</div></div>
            </div>
          </div>
        </section>
        <!-- 订单明细 -->
        <section class="rd-card" v-if="auditData.itemList && auditData.itemList.length > 0">
          <div class="rd-card-header" @click="toggleCard('auditItems')">
            <div class="rd-card-title">
              <span class="rd-card-icon">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="8" y1="6" x2="21" y2="6"/><line x1="8" y1="12" x2="21" y2="12"/><line x1="8" y1="18" x2="21" y2="18"/><line x1="3" y1="6" x2="3.01" y2="6"/><line x1="3" y1="12" x2="3.01" y2="12"/><line x1="3" y1="18" x2="3.01" y2="18"/></svg>
              </span>
              订单明细
            </div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.auditItems }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.auditItems">
            <el-table border :data="auditData.itemList" size="small">
              <el-table-column label="行号" prop="lineNo" width="70" align="center" />
              <el-table-column label="商品编码" prop="materialCode" width="140" align="center">
                <template #default="scope"><span>{{ scope.row.materialCode || '—' }}</span></template>
              </el-table-column>
              <el-table-column label="商品名称" prop="productName" show-overflow-tooltip align="center" />
              <el-table-column label="规格型号" prop="productSpec" width="140" align="center" />
              <el-table-column label="单位" width="80" align="center"><template #default="scope"><span class="badge gray"><span class="dot"></span>{{ unitLabel(scope.row.unit) }}</span></template></el-table-column>
              <el-table-column label="数量" prop="quantity" width="80" align="center" />
              <el-table-column label="单价" width="100" align="center"><template #default="scope">{{ formatAmount(scope.row.unitPrice) }}</template></el-table-column>
              <el-table-column label="小计" width="120" align="center"><template #default="scope">{{ formatAmount(scope.row.subtotal) }}</template></el-table-column>
              <el-table-column label="备注" min-width="110" align="center" show-overflow-tooltip><template #default="scope"><span>{{ scope.row.remark || '—' }}</span></template></el-table-column>
            </el-table>
          </div>
        </section>
        <!-- 历史审核记录 -->
<section class="rd-card" v-if="auditData.auditLogList && auditData.auditLogList.length">
<div class="rd-card-header" @click="toggleCard('auditLog')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 11l3 3L22 4"/><path d="M21 12v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11"/></svg></span>审核记录</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.auditLog }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
<div class="rd-card-body" v-show="!collapsedCards.auditLog" style="display:block">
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
        <!-- 审核意见 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('auditOpinion')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><path d="M9 15l2 2 4-4"/></svg></span>审核意见</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.auditOpinion }" type="button"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
          <div class="rd-card-body" v-show="!collapsedCards.auditOpinion">
            <el-form ref="auditRef" :model="auditForm" :rules="auditRules" label-width="100px">
              <el-form-item label="审核意见" prop="auditOpinion">
                <el-input v-model="auditForm.auditOpinion" type="textarea" :rows="4" placeholder="请输入审核意见" show-word-limit maxlength="500" />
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

    <!-- 客户选择弹窗 -->
    <customer-picker ref="customerPickerRef" title="选择客户" @confirm="onCustomerPickerConfirm" />

    <!-- 负责人选择弹窗 -->
    <user-picker ref="userPickerRef" title="选择负责人" @confirm="onUserPickerConfirm" />

    <!-- 部门选择弹窗 -->
    <dept-picker ref="deptPickerRef" title="选择所属部门" :disabled-ids="[100]" @confirm="onDeptPickerConfirm" />

    <!-- 合同选择弹窗 -->
    <contract-picker ref="contractPickerRef" title="选择营销合同" biz-type="mk" :statuses="['2','3','5']" hint="仅显示已生效 / 已过期 / 变更审批中的营销合同（不含草稿 / 审批中 / 已终止）" @confirm="onContractPickerConfirm" />

    <!-- 商品选择弹窗 -->
    <material-picker ref="materialPickerRef" term="商品" title="选择商品" type-first="1" @confirm="onMaterialPickerConfirm" />

    <!-- 状态流转帮助对话框 -->
    <el-dialog v-model="showStatusHelp" title="订单管理业务操作说明" width="864px" append-to-body>
      <div class="status-help-content">
        <h4>一、业务状态流转图</h4>
        <div class="status-flow">
          <div class="flow-item">
            <el-tag type="info">草稿</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
          </div>
          <div class="flow-item">
            <el-tag type="warning">待审核</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
          </div>
          <div class="flow-item">
            <el-tag type="primary">已审核</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
          </div>
          <div class="flow-item">
            <el-tag type="warning">部分出库发货</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
          </div>
          <div class="flow-item">
            <el-tag type="success">已出库发货</el-tag>
          </div>
        </div>
        <div class="status-flow" style="margin-top: 8px;">
          <div class="flow-item">
            <el-tag type="warning">待审核</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
          </div>
          <div class="flow-item">
            <el-tag type="danger">已驳回</el-tag>
            <el-tag size="small" type="info">修改后重提</el-tag>
          </div>
        </div>
        <div class="status-flow" style="margin-top: 8px;">
          <div class="flow-item">
            <el-tag type="info">草稿</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
          </div>
          <div class="flow-item">
            <el-tag type="danger">已作废</el-tag>
            <el-tag size="small" type="info">需填写作废原因</el-tag>
          </div>
        </div>

        <h4>二、各状态说明</h4>
        <el-descriptions :column="1" border>
          <el-descriptions-item label="草稿">新增页「保存」后的状态，可编辑、删除、提交审批、作废</el-descriptions-item>
          <el-descriptions-item label="待审核">新增页「提交」或草稿提交后的状态，等待审核人处理。可通过或驳回</el-descriptions-item>
          <el-descriptions-item label="已驳回">审核未通过，可修改后重新提交</el-descriptions-item>
          <el-descriptions-item label="已审核">审核通过，订单正式生效，可在发货管理中进行发货、可作废</el-descriptions-item>
          <el-descriptions-item label="部分出库发货">已部分出库，可在列表继续「开单出库」直至全部出完，也可在发货管理中发货；已出库部分不可作废，出库后需更正请走「冲红」</el-descriptions-item>
          <el-descriptions-item label="已出库发货">订单明细已全部出库完成；开错单可「冲红」整单对冲（库存回补、回到已审核重新开单）</el-descriptions-item>
          <el-descriptions-item label="已作废">订单已作废，不再执行</el-descriptions-item>
        </el-descriptions>

        <h4>三、重点业务规则</h4>
        <div class="highlight-card">
          <p>• <strong>关联合同：</strong>可选择关联合同，自动带入客户和合同编号信息</p>
          <p>• <strong>多次出库：</strong>「开单出库」弹窗可逐行填写本次出库数量；小于可出库数量转「部分出库发货」，出完转「已出库发货」，发货管理同步自动建档</p>
          <p>• <strong>订单审核：</strong>新增页「保存」落草稿，「提交」直接进入待审核；草稿也可在列表提交，驳回后可修改内容并重新提交</p>
          <p>• <strong>开单出库：</strong>新增页只保存草稿或提交审批；审核通过后列表点「开单出库」，按明细逐行选发货仓库（默认一楼成品库，不同商品可发不同仓库）并填本次数量，系统按仓库分别扣库、生成出库单、自动建发货单并弹出销货清单打印预览</p>
          <p>• <strong>出库如何扣库：</strong>按所选仓库扣减该商品库存，优先扣有货批次（空批次行优先，再按批次号升序），可用量 = 库存数量 − 锁定数量；不足部分允许扣成负数（先出货后补货），无空批次行时自动插入负数库存行，不阻断开单</p>
          <p>• <strong>入库如何落库：</strong>本页不直接入库。退货入库/换货换入/进货开单时只需选仓库，系统按「商品 + 仓库 + 空批次」聚合成一行入账，不指定库位；同仓同批次已有库存行则累加数量，没有则新建一行</p>
          <p>• <strong>出入库流水：</strong>每次一键出入库都会在「库存管理 → 出入库流水」留下记录，注明变动类型（销售开单出库/销售退货入库/销售换货出入库等）、变动数量、变动前后库存和关联单据号，可点单号跳转回原单</p>
          <p>• <strong>订单作废：</strong>草稿/待审核/已审核（未出库）状态可作废，需填写作废原因；已出库的更正走「冲红」</p>
          <p>• <strong>订单明细：</strong>添加商品明细行，可填备注（如赠品说明），自动计算小计金额，合计自动汇总为订单金额；赠品行单价可为 0，但所有明细不能全部为 0，0 价不回写价格政策</p>
        </div>
      </div>
      <template #footer>
        <el-button type="primary" @click="showStatusHelp = false">我知道了</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup name="MkOrder">
import { CircleClose, ArrowRight, ArrowDown, QuestionFilled, InfoFilled, CircleCheck } from '@element-plus/icons-vue'
import { listOrder, getOrder, getOrderReturnableItems, addOrder, addOrderSubmit, updateOrder, delOrder, submitOrder, voidOrder, redReverseOrder, auditOrder, outboundOrder, getOutboundStock } from '@/api/mk/order'
import { listReturn } from '@/api/mk/returnOrder'
import { listExchange } from '@/api/mk/tradeBilling'
import { listWarehouses } from '@/api/mk/saleBilling'
import { applyPrice } from '@/api/mk/pricePolicy'
import { aiSalesWeeklyReport } from '@/api/ai/manage'
import AiAssistButton from '@/components/AiAssist/AiAssistButton.vue'
import AiResultPanel from '@/components/AiAssist/AiResultPanel.vue'
import { listContract } from '@/api/mk/contract'
import { getCustomer, getCustomerRelations } from '@/api/mk/customer'
import { listShipment } from '@/api/mk/shipment'
import { listMaterial } from '@/api/wms/material'
import UserPicker from '@/components/UserPicker/index.vue'
import DeptPicker from '@/components/DeptPicker/index.vue'
import CustomerPicker from '@/components/CustomerPicker/index.vue'
import ContractPicker from '@/components/ContractPicker/index.vue'
import MaterialPicker from '@/components/MaterialPicker/index.vue'
import { useColumnResize } from '@/composables/useColumnResize'
import useUserStore from '@/store/modules/user'


const { proxy } = getCurrentInstance()
const userStore = useUserStore()
function unitLabel(unit) {
  if (unit == null || unit === '') return '-'
  const item = wms_unit.value.find(d => d.value == unit) || wms_unit.value.find(d => d.label == unit)
  if (item) return item.label
  return String(unit).trim() === '' ? '-' : unit
}
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('mk_order_index')
const { marketing_order_status, wms_unit, mk_settle_type, marketing_return_status } = proxy.useDict('marketing_order_status', 'wms_unit', 'mk_settle_type', 'marketing_return_status')

const list = ref([])
const open = ref(false)
const viewOpen = ref(false)
const voidOpen = ref(false)
const loading = ref(true)
const showSearch = ref(true)
const ids = ref([])
const single = ref(true)
const multiple = ref(true)
const total = ref(0)
const title = ref('')
const materialPickerIndex = ref(null)
const printOpen = ref(false)
const printOrder = ref({})
const warehouseOptions = ref([])
const outboundOpen = ref(false)
const outboundSubmitting = ref(false)
const outboundLoading = ref(false)
const outboundForm = ref({ orderId: null, orderNo: '', customerName: '', orderAmount: 0, warehouseId: null, items: [] })
/** 可用库存映射：materialId -> { warehouseId -> 可用数量(qty - lock_qty) } */
const outboundStockMap = ref({})
/** 弹窗统计：本次出库合计 / 可用库存合计（本次加载行） / 有效出库行数 */
const outboundTotalQty = computed(() => outboundForm.value.items.reduce((s, it) => s + (Number(it.thisQty) || 0), 0))
const outboundStockTotal = computed(() => outboundForm.value.items.reduce((s, it) => s + (it.stockAvail == null ? 0 : Number(it.stockAvail)), 0))
const outboundValidLines = computed(() => outboundForm.value.items.filter(it => Number(it.thisQty) > 0).length)
const viewForm = ref({})
const voidForm = ref({})
const auditOpen = ref(false)
const auditData = ref({})
const auditForm = ref({ orderId: null, auditOpinion: null })
const redOpen = ref(false)
const redSubmitting = ref(false)
const redForm = ref({ orderId: null, orderNo: '', redReason: '', afterSales: [] })
const redReturnable = ref({})
const viewAfterSales = ref([])
const collapsedCards = reactive({ basic: false, owner: false, items: false, other: false, cancelOrder: false, cancelInfo: false, formAudit: false, viewAudit: false, auditLog: false, redOrder: false, redItems: false, redInfo: false, afterSales: false })
const showStatusHelp = ref(false)
const showAdvanced = ref(false)
const activeStatusTab = ref('all')
const statusCounts = ref({ all: 0, '0': 0, '1': 0, '2': 0, '3': 0, '4': 0, '5': 0, '6': 0, '7': 0, '8': 0 })
const visibleOrderStatus = computed(() => marketing_order_status.value.filter(s => !['7', '8'].includes(String(s.value))))
const orderStatusOptions = computed(() => visibleOrderStatus.value)
const statusTabList = computed(() => visibleOrderStatus.value)
function loadStatusCounts() {
  // 基于当前筛选条件（剔除状态与分页）拉取全量数据统计，避免仅统计当前页
  const query = { ...queryParams.value, pageNum: 1, pageSize: 9999, orderStatus: undefined, params: { ...queryParams.value.params } }
  listOrder(query).then(res => {
    const counts = { all: 0, '0': 0, '1': 0, '2': 0, '3': 0, '4': 0, '5': 0, '6': 0, '7': 0, '8': 0 }
    const rows = res.rows || []
    rows.forEach(row => {
      const s = row.orderStatus
      if (counts[s] !== undefined) counts[s]++
    })
    counts.all = rows.length
    statusCounts.value = counts
  }).catch(() => { statusCounts.value = { all: 0 } })
}
function handleStatusTabClick(status) { activeStatusTab.value = status; queryParams.value.orderStatus = status === 'all' ? undefined : status; handleQuery() }
function badgeClass(status) { const map = { '0': 'amber', '1': 'blue', '2': 'green', '3': 'violet', '4': 'green', '5': 'red', '6': 'gray', '7': 'amber', '8': 'red' }; return map[status] || 'gray' }
function statusLabel(status) { const item = marketing_order_status.value.find(d => d.value == status); return item ? item.label : '-' }
function statusTabClass(value) { const map = { '0': 'tab-draft', '1': 'tab-audit', '2': 'tab-approved', '3': 'tab-partial', '4': 'tab-done', '5': 'tab-reject', '6': 'tab-void', '7': 'tab-returned' }; return map[value] || '' }
function toggleCard(name) { collapsedCards[name] = !collapsedCards[name] }
function formatAmount(val) { if (val == null || val === '') return '-'; return Number(val).toLocaleString('zh-CN', { minimumFractionDigits: 2, maximumFractionDigits: 2 }) }

/** 备注列宽自适应：无备注保持窄列，备注越长列越宽，超长自动换行 */
const remarkMaxLen = computed(() => (printOrder.value.items || []).reduce((m, i) => Math.max(m, (i.remark || '').length), 0))
const remarkColWidth = computed(() => {
  const n = remarkMaxLen.value
  if (!n) return '10%'
  if (n <= 8) return '14%'
  if (n <= 16) return '22%'
  if (n <= 30) return '28%'
  return '32%'
})

/** 打开订单销货清单打印预览 */
function handlePrintOrder(row) {
  getOrder(row.orderId).then(res => {
    const d = res.data || {}
    const data = {
      orderNo: d.orderNo || row.orderNo,
      customerName: d.customerName || row.customerName,
      date: (d.createTime || new Date().toISOString()).slice(0, 10),
      items: d.itemList || [],
      totalAmount: d.orderAmount != null ? d.orderAmount : row.orderAmount,
      operName: d.createBy || '',
      // 业务员取客户的销售负责人
      businessName: '',
      // 联系人/联系电话：取客户档案的主要联系人
      contactName: '',
      contactPhone: '',
      // 收货人签字取发货单的收货人
      receiverName: ''
    }
    const jobs = []
    if (d.customerId) {
      jobs.push(getCustomer(d.customerId).then(cr => {
        data.businessName = (cr.data && cr.data.userName) || ''
        // 联系人/联系电话：取客户档案的主要联系人，无联系人档案时回退客户手机号
        return getCustomerRelations(d.customerId).then(rel => {
          const contacts = (rel.data && rel.data.contacts) || []
          const c = contacts.find(x => x.isPrimary === '1') || contacts.find(x => x.isKey === '1') || contacts[0]
          if (c) {
            data.contactName = c.name || ''
            data.contactPhone = c.phone || ''
          } else if (cr.data && cr.data.contactPhone) {
            data.contactPhone = cr.data.contactPhone
          }
        }).catch(() => {})
      }).catch(() => {}))
    }
    jobs.push(listShipment({ pageNum: 1, pageSize: 1, orderId: row.orderId }).then(sr => {
      const s = (sr.rows || [])[0]
      data.receiverName = s && s.receiverName ? s.receiverName : ''
    }).catch(() => {}))
    Promise.all(jobs).then(() => {
      printOrder.value = data
      printOpen.value = true
    })
  })
}

/** 金额转中文大写（销货清单打印用） */
function toChineseNumber(n) {
  if (n == null || isNaN(n)) return ''
  const fraction = ['角', '分']
  const digit = ['零', '壹', '贰', '叁', '肆', '伍', '陆', '柒', '捌', '玖']
  const unit = [['元', '万', '亿'], ['', '拾', '佰', '仟']]
  let num = Math.abs(Number(n))
  let s = ''
  for (let i = 0; i < fraction.length; i++) {
    s += (fraction[i] + digit[Math.floor(num * 10 * Math.pow(10, i)) % 10]).replace(/零[角分]/g, '')
  }
  let integer = Math.floor(num)
  let head = ''
  for (let i = 0; i < unit[0].length && integer > 0; i++) {
    let p = ''
    for (let j = 0; j < unit[1].length && integer > 0; j++) {
      p = digit[integer % 10] + unit[1][j] + p
      integer = Math.floor(integer / 10)
    }
    head = p.replace(/(零.)*零$/, '').replace(/^$/, '零') + unit[0][i] + head
  }
  const result = head.replace(/(零.)*零元/, '元').replace(/(零.)+/g, '零') + s
  return result || '零元整'
}

function printOrderBill() {
  const el = document.getElementById('order-bill-print')
  if (!el) return
  const w = window.open('', '_blank')
  w.document.write('<html><head><title>销货清单</title><style>body{font-family:"Microsoft YaHei",sans-serif;padding:24px}.bill-title{text-align:center;font-size:22px;font-weight:bold;letter-spacing:6px;margin-bottom:16px}.bill-meta{font-size:14px;line-height:2;margin-bottom:8px}.bill-table{width:100%;border-collapse:collapse;font-size:14px}.bill-table th,.bill-table td{border:1px solid #444;padding:6px 10px}.bill-table th{background:#f0f0f0}tfoot td{font-weight:bold}.bill-footer{font-size:13px;margin-top:14px}</style></head><body>' + el.innerHTML + '</body></html>')
  w.document.close()
  w.print()
}

const data = reactive({
  form: {},
  queryParams: { pageNum: 1, pageSize: 10, orderNo: undefined, customerName: undefined, orderStatus: undefined, contractNo: undefined, userName: undefined, params: {} },
  rules: {
    customerId: [{ required: true, message: '请选择关联客户', trigger: 'change' }],
    userId: [{ required: true, message: '请选择负责人', trigger: 'change' }]
  },
  auditRules: {
    auditOpinion: [{ required: true, message: '请输入审核意见', trigger: 'blur' }]
  }
})
const { queryParams, form, rules, auditRules } = toRefs(data)

// 列显隐配置 - 从 localStorage 恢复保存的设置
const defaultColumns = {
  orderNo: { label: '订单编号', visible: true },
  contractNo: { label: '合同编号', visible: true },
  customerName: { label: '客户名称', visible: true },
  orderAmount: { label: '订单金额', visible: true },
  orderStatus: { label: '订单状态', visible: true },
  settleType: { label: '结算方式', visible: true },
  userName: { label: '负责人', visible: true }
}

function loadColumnVisibility() {
  try {
    const saved = localStorage.getItem('mk_order_columns')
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

const dateRange = ref([])
const activeFilterCount = computed(() => {
  let count = 0
  if (queryParams.value.orderNo) count++
  if (queryParams.value.customerName) count++
  if (queryParams.value.orderStatus) count++
  if (queryParams.value.contractNo) count++
  if (queryParams.value.userName) count++
  if (dateRange.value && dateRange.value.length === 2) count++
  return count
})

function handleSortChange(column) { if (column.prop && column.order) { queryParams.value.params.orderByColumn = column.prop; queryParams.value.params.isAsc = column.order === 'ascending' ? 'asc' : 'desc' } else { queryParams.value.params.orderByColumn = undefined; queryParams.value.params.isAsc = undefined }; getList() }

function getList() {
  loading.value = true
  listOrder(queryParams.value).then(res => { list.value = res.rows; total.value = res.total; loading.value = false; loadStatusCounts(); applySavedWidths() }).catch(() => { loading.value = false })}

/** 打开负责人选择弹窗 */
function openUserPicker() {
  proxy.$refs.userPickerRef.open(form.value.userId)
}
/** 负责人选择确认回调 */
function onUserPickerConfirm(user) {
  form.value.userId = user.userId
  form.value.userName = user.nickName
  if (user.deptId) {
    form.value.deptId = user.deptId
    form.value.deptName = user.deptName
  }
}
/** 清除负责人 */
function clearUser() {
  form.value.userId = undefined
  form.value.userName = undefined
}
/** 打开部门选择弹窗 */
function openDeptPicker() {
  proxy.$refs.deptPickerRef.open(form.value.deptId)
}
/** 部门选择确认回调 */
function onDeptPickerConfirm(dept) {
  form.value.deptId = dept.deptId
  form.value.deptName = dept.deptName
}
/** 清除部门 */
function clearDept() {
  form.value.deptId = undefined
  form.value.deptName = undefined
}

/** 打开客户选择弹窗 */
function openCustomerPicker() {
  proxy.$refs.customerPickerRef.open(form.value.customerId)
}
/** 客户选择确认回调 — 自动带出客户的负责人作为订单负责人 */
function onCustomerPickerConfirm(customer) {
  form.value.customerId = customer.customerId
  form.value.customerName = customer.customerName
  applyCustomerSettleType(customer)
  if (customer.userId) {
    form.value.userId = customer.userId
    form.value.userName = customer.userName
    if (customer.deptId) { form.value.deptId = customer.deptId; form.value.deptName = customer.deptName }
  }
}
/** 清除客户 */
function clearCustomer() {
  form.value.customerId = undefined
  form.value.customerName = undefined
}
/** 打开合同选择弹窗 */
function openContractPicker() {
  proxy.$refs.contractPickerRef.open(form.value.contractId)
}
/** 合同选择确认回调 — 自动带出客户及负责人信息 */
function onContractPickerConfirm(contract) {
  form.value.contractId = contract.contractId
  form.value.contractNo = contract.contractNo
  if (contract.customerId) {
    form.value.customerId = contract.customerId
    form.value.customerName = contract.customerName
    getCustomer(contract.customerId).then(res => {
      const customer = res.data
      applyCustomerSettleType(customer)
      if (customer && customer.userId && !form.value.userId) {
        form.value.userId = customer.userId
        form.value.userName = customer.userName
        if (customer.deptId) { form.value.deptId = customer.deptId; form.value.deptName = customer.deptName }
      }
    })
  }
}
/** 清除合同 */
function clearContract() {
  form.value.contractId = undefined
  form.value.contractNo = undefined
}
function handleAddItem() { if (!form.value.itemList) { form.value.itemList = [] }; const lineNo = (form.value.itemList.length + 1) * 10; form.value.itemList.push({ lineNo, materialId: undefined, materialCode: undefined, productName: undefined, productSpec: undefined, unit: undefined, quantity: undefined, unitPrice: undefined, subtotal: undefined, remark: undefined }) }
function handleDeleteItem(index) { form.value.itemList.splice(index, 1); form.value.itemList.forEach((item, idx) => { item.lineNo = (idx + 1) * 10 }) }
/** 打开商品选择弹窗 */
function openMaterialPicker(index) {
  materialPickerIndex.value = index
  proxy.$refs.materialPickerRef.open(form.value.itemList[index]?.materialId)
}
/** 商品选择确认回调 */
function onMaterialPickerConfirm(material) {
  const index = materialPickerIndex.value
  if (index == null) return
  const item = form.value.itemList[index]
  if (item) {
    item.materialId = material.materialId
    item.materialCode = material.materialCode
    item.productName = material.materialName
    item.productSpec = material.specModel
    item.unit = material.unit
    item.priceSource = undefined
    // 政策取价：客户专价→等级价自动填充单价
    if (item.materialId && form.value.customerId) {
      applyPrice({ materialId: item.materialId, customerId: form.value.customerId }).then(res => {
        if (res.data && res.data.unitPrice != null) {
          item.unitPrice = Number(res.data.unitPrice)
          item.priceSource = res.data.source || '政策价'
          calcSubtotal(index)
          proxy.$modal.msgSuccess('已按【' + item.priceSource + '】自动取价')
        }
      }).catch(e => { if (e !== 'cancel' && e !== 'close') proxy.$modal.msgError('自动取价失败：' + (e?.message || e)) })
    }
  }
}
/** 清除商品 */
function clearMaterial(index) {
  const item = form.value.itemList[index]
  if (item) {
    item.materialId = undefined
    item.materialCode = undefined
    item.productName = undefined
    item.productSpec = undefined
    item.unit = undefined
    item.priceSource = undefined
  }
}
function calcSubtotal(index) { const item = form.value.itemList[index]; if (item && item.quantity != null && item.unitPrice != null) { item.subtotal = (item.quantity * item.unitPrice).toFixed(2) } else { item.subtotal = undefined }; const total = form.value.itemList.reduce((sum, i) => sum + (parseFloat(i.subtotal) || 0), 0); form.value.orderAmount = total.toFixed(2) }
function handleQuery() { showAdvanced.value = false; queryParams.value.params = proxy.addDateRange(queryParams.value.params, dateRange.value, 'CreateTime'); queryParams.value.pageNum = 1; getList() }
function resetQuery() { queryParams.value.orderNo = undefined; queryParams.value.customerName = undefined; queryParams.value.orderStatus = undefined; queryParams.value.contractNo = undefined; queryParams.value.userName = undefined; dateRange.value = []; queryParams.value.params = {}; activeStatusTab.value = 'all'; handleQuery() }
function handleSelectionChange(selection) { ids.value = selection.map(i => i.orderId); single.value = selection.length !== 1; multiple.value = !selection.length }
function reset() { form.value = { orderNo: undefined, contractId: undefined, contractNo: undefined, customerId: undefined, customerName: undefined, orderAmount: 0, orderStatus: '0', settleType: '0', warehouseId: undefined, userId: userStore.id || undefined, userName: userStore.nickName || userStore.name || undefined, deptId: undefined, deptName: undefined, itemList: [], remark: undefined }; selectedCustomerType.value = undefined; collapsedCards.basic = false; collapsedCards.owner = false; collapsedCards.items = false; collapsedCards.other = false; proxy.resetForm('orderRef') }

/** 所选客户的类型（1企业 2经销商 3个人），用于个人客户强制现结 */
const selectedCustomerType = ref(undefined)
const isPersonalOrder = computed(() => selectedCustomerType.value === '3')
/** 结算方式显示 */
function settleLabel(val) { const item = mk_settle_type.value.find(d => d.value == val); return item ? item.label : (val === '0' ? '现结' : '账期') }
/** 个人客户强制现结 */
function applyCustomerSettleType(customer) {
  selectedCustomerType.value = customer && customer.customerType ? customer.customerType : undefined
  if (selectedCustomerType.value === '3') { form.value.settleType = '0' }
}
function handleAdd() { reset(); open.value = true; title.value = '新增订单' }
function handleUpdate(row) { reset(); getOrder(row.orderId || ids.value[0]).then(res => { form.value = res.data; if (!form.value.itemList) { form.value.itemList = [] }; open.value = true; title.value = '修改订单' }) }
function handleView(row) {
  getOrder(row.orderId).then(res => {
    viewForm.value = res.data
    collapsedCards.basic = false
    collapsedCards.owner = false
    collapsedCards.items = !res.data.itemList || res.data.itemList.length === 0
    collapsedCards.other = !res.data.remark && !res.data.cancelReason
    collapsedCards.afterSales = false
    viewOpen.value = true
  })
  viewAfterSales.value = []
  loadAfterSales(row.orderId, row.orderNo).then(list => { viewAfterSales.value = list }).catch(() => {})
}
// 新增页：保存=草稿；提交=直接进待审核；修改页沿用确定按钮
function submitForm(mode) {
  const items = form.value.itemList || []
  const invalidIndex = items.findIndex(i => i.quantity == null || i.quantity === '' || i.unitPrice == null || i.unitPrice === '')
  if (invalidIndex > -1) { proxy.$modal.msgWarning('第 ' + (invalidIndex + 1) + ' 行明细请填写数量与单价'); return }
  // 单价允许 0（赠品），但所有明细不能全部为 0
  if (!items.some(i => Number(i.unitPrice) > 0)) { proxy.$modal.msgWarning('明细单价不能全部为0：赠品等0元商品仅限部分明细，至少一行单价需大于0'); return }
  proxy.$refs['orderRef'].validate(valid => {
    if (!valid) return
    const afterSuccess = () => { open.value = false; getList(); loadStatusCounts() }
    if (form.value.orderId != undefined) {
      updateOrder(form.value).then(() => { proxy.$modal.msgSuccess('修改成功'); afterSuccess() })
    } else if (mode === 'submit') {
      addOrderSubmit(form.value).then(() => { proxy.$modal.msgSuccess('提交成功，已进入待审核'); afterSuccess() })
    } else {
      addOrder(form.value).then(() => { proxy.$modal.msgSuccess('保存成功（草稿）'); afterSuccess() })
    }
  })
}

/** 列表操作：已审核订单开单出库（明细级仓库默认一楼成品库，可部分出库） */
function handleOutbound(row) {
  outboundForm.value = {
    orderId: row.orderId,
    orderNo: row.orderNo,
    customerName: row.customerName,
    orderAmount: row.orderAmount,
    items: []
  }
  outboundOpen.value = true
  outboundLoading.value = true
  const ensureWarehouses = warehouseOptions.value.length
    ? Promise.resolve()
    : listWarehouses({ pageNum: 1, pageSize: 99, status: '0' }).then(res => { warehouseOptions.value = res.rows || res.data || [] })
  // 库存查询失败不阻塞弹框：stockAvail 置 null 时「可用库存」列显示 —，提交时仅校验订单剩余量
  Promise.all([ensureWarehouses, getOrder(row.orderId), getOutboundStock(row.orderId).catch(() => null)]).then(([, res, stockRes]) => {
    // 可用库存映射：物料 -> { 仓库 -> 可用数量(qty - lock_qty) }
    const raw = (stockRes && stockRes.data) || {}
    const stockMap = {}
    for (const [mid, whMap] of Object.entries(raw)) {
      stockMap[Number(mid)] = {}
      for (const [wid, avail] of Object.entries(whMap || {})) {
        stockMap[Number(mid)][Number(wid)] = Number(avail) || 0
      }
    }
    outboundStockMap.value = stockMap
    const list = (res.data && res.data.itemList) || []
    // 只加载还有剩余未出库量的明细行：已出完的行不再进入二次出库列表
    const pendingList = list.filter(it => Number(it.quantity || 0) - Number(it.shippedQty || 0) > 0)
    outboundForm.value.items = pendingList.map(it => {
      const quantity = Number(it.quantity || 0)
      const shipped = Number(it.shippedQty || 0)
      const left = Math.max(0, Number((quantity - shipped).toFixed(2)))
      const whId = it.warehouseId ? Number(it.warehouseId) : null
      return {
        itemId: it.itemId, materialId: Number(it.materialId), productName: it.productName, productSpec: it.productSpec,
        quantity: quantity, shippedQty: shipped, left: left, orderLeft: left, stockAvail: null,
        // 默认出库数量 = 订单剩余未出库数量（库存不足时提交前统一标红拦截，不静默改量）
        thisQty: left,
        // 备注自动带出订单明细备注；仓库默认带出上次出库仓库
        remark: it.remark, warehouseId: whId
      }
    })
    outboundForm.value.items.forEach(applyDefaultOutboundWarehouse)
    outboundForm.value.items.forEach(refreshStockAvail)
    outboundLoading.value = false
  }).catch(() => { outboundLoading.value = false })
}
/** 按行刷新可用库存快照：依据当前所选（首仓）仓库取库存映射 */
function refreshStockAvail(item) {
  const whId = item.warehouseId
  const mid = item.materialId
  if (whId && outboundStockMap.value[mid]) {
    item.stockAvail = outboundStockMap.value[mid][whId] ?? 0
  } else {
    item.stockAvail = null
  }
}
/** 出库默认仓库（按行）：行上有上次出库仓库档案则保持；否则优先选该商品可用库存最多的仓库，无库存记录时回退一楼成品库 */
function applyDefaultOutboundWarehouse(item) {
  if (item.warehouseIds && item.warehouseIds.length) { item.warehouseId = item.warehouseIds[0]; return }
  const stockByWh = (outboundStockMap.value[item.materialId] || {})
  const fg = warehouseOptions.value.find(w => (w.warehouseName || '').includes('一楼成品库'))
    || warehouseOptions.value.find(w => (w.warehouseName || '').includes('成品库') || (w.warehouseName || '').includes('成品仓库') || w.warehouseCode === 'CPK001')
  // 有库存的仓库中选可用量最大者（默认仓库如有库存仍优先，保持业务习惯）
  const withStock = warehouseOptions.value
    .filter(w => Number(stockByWh[w.warehouseId] || 0) > 0)
    .sort((a, b) => (Number(stockByWh[b.warehouseId] || 0)) - (Number(stockByWh[a.warehouseId] || 0)))
  let whId = null
  if (fg && Number(stockByWh[fg.warehouseId] || 0) > 0) { whId = fg.warehouseId }
  else if (withStock.length) { whId = withStock[0].warehouseId }
  else if (item.warehouseId) { whId = item.warehouseId }
  else if (fg) { whId = fg.warehouseId }
  item.warehouseIds = whId ? [whId] : []
  item.warehouseId = whId
}
/** 发货仓库多选变更：首仓为优先出库仓，刷新可用库存快照（不静默改量，库存不足由标红与提交拦截提示） */
function onOutboundWhChange(item) {
  item.warehouseIds = (item.warehouseIds || []).filter(id => id != null)
  if (item.warehouseIds.length > 5) {
    item.warehouseIds = item.warehouseIds.slice(0, 5)
    proxy.$modal.msgWarning('每行最多选择 5 个发货仓库')
  }
  item.warehouseId = item.warehouseIds[0] || null
  refreshStockAvail(item)
}
/** 库存不足判断：本次出库量超过所选仓库可用库存合计（未知库存不拦截） */
function isShortage(item) {
  return item.stockAvail != null && Number(item.thisQty) > item.stockAvail
}
/** 移除本次出库行：不出的行直接删除（出库数量不允许为 0，避免误导） */
function removeOutboundLine(index) {
  outboundForm.value.items.splice(index, 1)
}
function submitOutbound() {
  const all = outboundForm.value.items
  const items = all.filter(it => Number(it.thisQty) > 0)
  if (!items.length) { proxy.$modal.msgWarning('请填写本次出库数量'); return }
  const zeroIdx = all.findIndex(it => Number(it.thisQty) <= 0)
  if (zeroIdx > -1) { proxy.$modal.msgWarning('不出的行请点击「删除」移除，出库数量不能为 0'); return }
  const noWhIndex = items.findIndex(it => !it.warehouseIds || !it.warehouseIds.length)
  if (noWhIndex > -1) { proxy.$modal.msgWarning('第 ' + (noWhIndex + 1) + ' 行出库明细请选择发货仓库'); return }
  const overIndex = items.findIndex(it => Number(it.thisQty) > (it.orderLeft ?? it.thisQty))
  if (overIndex > -1) { proxy.$modal.msgWarning('商品【' + items[overIndex].productName + '】本次出库数量不能超过订单剩余未出库数量'); return }
  // 库存不足拦截：本次出库量超过所选仓库可用库存合计（不含允许负库存的仓库）时明确提示，不静默放行
  const shortage = items.filter(isShortage)
  if (shortage.length) {
    const lines = shortage.map(it => '【' + it.productName + '】需 ' + Number(it.thisQty) + '，可用仅 ' + it.stockAvail).join('；')
    proxy.$modal.msgWarning('以下商品可用库存不足，请补货、加选其他仓库或调减本次出库数量：' + lines)
    return
  }
  const payload = items.map(it => ({ itemId: it.itemId, quantity: Number(it.thisQty), warehouseIds: it.warehouseIds, warehouseId: it.warehouseId, remark: it.remark || null }))
  const id = outboundForm.value.orderId
  outboundSubmitting.value = true
  outboundOrder(id, payload).then(res => {
    const out = res.data || {}
    outboundSubmitting.value = false
    outboundOpen.value = false
    const label = out.orderStatus === '3' ? '部分出库发货' : '已出库发货'
    proxy.$modal.msgSuccess('开单出库成功（' + label + '），出库单：' + (out.outboundNo || '') + '，发货单：' + (out.shipmentNo || ''))
    getList(); loadStatusCounts()
    return getOrder(id)
  }).then(detail => {
    const d = detail.data || {}
    printOrder.value = {
      orderNo: d.orderNo || outboundForm.value.orderNo,
      customerName: d.customerName || outboundForm.value.customerName,
      date: (d.createTime || new Date().toISOString()).slice(0, 10),
      items: d.itemList || [],
      totalAmount: d.orderAmount != null ? d.orderAmount : outboundForm.value.orderAmount,
      operName: d.userName || proxy.$store.state.user.name || ''
    }
    printOpen.value = true
  }).catch(() => { outboundSubmitting.value = false })
}
function handleDelete(row) { const orderIds = row.orderId || ids.value; proxy.$modal.confirm('确认删除？').then(() => delOrder(orderIds)).then(() => { getList(); loadStatusCounts(); proxy.$modal.msgSuccess('删除成功') }).catch(e => { if (e !== 'cancel' && e !== 'close') proxy.$modal.msgError('删除失败：' + (e?.message || e)) }) }

function handleSubmit(row) { proxy.$modal.confirm('确认提交订单【' + row.orderNo + '】？').then(() => submitOrder(row.orderId)).then(() => { getList(); loadStatusCounts(); proxy.$modal.msgSuccess('订单提交成功') }).catch(e => { if (e !== 'cancel' && e !== 'close') proxy.$modal.msgError('提交订单失败：' + (e?.message || e)) }) }

/** 审核按钮操作 */
async function handleAudit(row) { const response = await getOrder(row.orderId); auditData.value = response.data; auditForm.value = { orderId: row.orderId, auditOpinion: null }; auditOpen.value = true }

/** 提交审核 */
function submitAudit(passed) { proxy.$refs['auditRef'].validate(valid => { if (valid) { const status = passed ? '2' : '1'; const actionText = passed ? '通过' : '驳回'; proxy.$modal.confirm('确认' + actionText + '该订单？').then(() => auditOrder(auditForm.value.orderId, status, auditForm.value.auditOpinion)).then(() => { proxy.$modal.msgSuccess('审核成功'); auditOpen.value = false; getList(); loadStatusCounts() }).catch(e => { if (e !== 'cancel' && e !== 'close') proxy.$modal.msgError('审核失败：' + (e?.message || e)) }) } }) }

function handleVoid(row) { voidForm.value = { orderId: row.orderId, orderNo: row.orderNo, voidReason: '' }; voidOpen.value = true }
function submitVoid() { if (!voidForm.value.voidReason) { proxy.$modal.msgWarning('请输入作废原因'); return }; voidOrder(voidForm.value.orderId, voidForm.value.voidReason).then(() => { proxy.$modal.msgSuccess('订单已作废'); voidOpen.value = false; getList(); loadStatusCounts() }) }

/** 是否存在有效售后单据（已通过/已完成的退货、审批通过/已完成且未冲红的换货） */
function hasAfterSale(row) { return Number(row.hasReturn) > 0 || Number(row.hasExchange) > 0 }
/** 冲红按钮置灰提示语 */
function afterSaleTip(row) {
  const parts = []
  if (Number(row.hasReturn) > 0) parts.push('退货')
  if (Number(row.hasExchange) > 0) parts.push('换货')
  return `该订单已有${parts.join('、')}单，退货/换货与冲红不能同时进行，请先处理售后单据`
}
function returnStatusLabel(status) {
  if (String(status) === '9') return '已作废'
  const item = marketing_return_status.value.find(d => String(d.value) === String(status))
  return item ? item.label : (status || '-')
}
function exchangeStatusLabel(row) {
  if (String(row.isReversed) === '1') return '已冲红'
  const map = { '4': '草稿', '0': '待审批', '1': '审批通过', '3': '已完成', '2': '已驳回' }
  return map[String(row.status)] || '-'
}
/** 查询订单的退货单、换货单，合并为售后记录 */
async function loadAfterSales(orderId, orderNo) {
  const [returnRes, exchangeRes] = await Promise.all([
    listReturn({ orderId, pageNum: 1, pageSize: 100 }).catch(() => ({ rows: [] })),
    listExchange({ orderNo, pageNum: 1, pageSize: 100 }).catch(() => ({ data: [] }))
  ])
  const returns = (returnRes.rows || []).map(x => ({
    type: '退货', no: x.returnNo, statusLabel: returnStatusLabel(x.returnStatus),
    amount: x.returnAmount, time: x.createTime, reason: x.returnReason
  }))
  const exchangeList = Array.isArray(exchangeRes.data) ? exchangeRes.data : ((exchangeRes.data && exchangeRes.data.rows) || [])
  const exchanges = exchangeList.map(x => ({
    type: '换货', no: x.exchangeNo, statusLabel: exchangeStatusLabel(x),
    amount: x.diffAmount, time: x.createTime, reason: x.summary
  }))
  return [...returns, ...exchanges]
}
/** 冲红明细：已退货数量 */
function returnedQtyOf(materialId) {
  const item = redReturnable.value[String(materialId)]
  return item ? Number(item.returnedQty || 0) : 0
}
/** 冲红明细：已换货数量（换出 + 换回） */
function exchangedQtyOf(materialId) {
  const item = redReturnable.value[String(materialId)]
  if (!item) return 0
  return Number(item.exchangedOutQty || 0) + Number(item.exchangedBackQty || 0)
}

/** 销售开单冲红（红字反冲）：镜像负数出库单 + 库存回补，订单回到已审核可重新开单 */
function handleRedReverse(row) {
  redForm.value = { ...row, redReason: '', afterSales: [] }
  redReturnable.value = {}
  collapsedCards.redOrder = false
  collapsedCards.redItems = false
  collapsedCards.redInfo = false
  collapsedCards.afterSales = false
  redOpen.value = true
  // 加载完整订单信息（合同编号、备注、明细等）供冲红前核对
  getOrder(row.orderId).then(res => { redForm.value = { ...redForm.value, ...(res.data || {}), redReason: '' } })
  // 售后记录与明细净量（已退货/已换货）
  loadAfterSales(row.orderId, row.orderNo).then(list => { redForm.value.afterSales = list }).catch(() => {})
  getOrderReturnableItems(row.orderId).then(res => {
    const map = {}
    ;(res.data || []).forEach(item => { map[String(item.materialId)] = item })
    redReturnable.value = map
  }).catch(() => {})
}
function submitRedReverse() {
  if (!redForm.value.redReason) { proxy.$modal.msgWarning('请输入冲红原因'); return }
  redSubmitting.value = true
  redReverseOrder(redForm.value.orderId, redForm.value.redReason).then(res => {
    proxy.$modal.msgSuccess('冲红成功（红字反冲：' + (res.data.redOutboundNos || '') + '），库存已回补，订单回到已审核状态')
    redSubmitting.value = false
    redOpen.value = false
    getList()
    loadStatusCounts()
  }).catch(() => { redSubmitting.value = false })
}

function handleExport() { proxy.download('mk/order/export', proxy.withExportIds({ ...proxy.addDateRange(queryParams.value, dateRange.value, 'CreateTime') }, ids.value, 'orderId'), `order_${new Date().getTime()}.xlsx`) }
function cancel() { open.value = false; reset() }
// 支持从经营流水等页面按订单号跳转：自动过滤并打开订单详情
// 页面被 keep-alive 缓存时不会重新挂载，需同时监听路由参数与 onActivated
const route = useRoute()
const router = useRouter()
let openingOrderNo = ''
function openOrderByRoute() {
  const orderNo = route.query.orderNo ? String(route.query.orderNo) : ''
  if (!orderNo) { openingOrderNo = ''; return }
  if (openingOrderNo === orderNo) { return }
  openingOrderNo = orderNo
  queryParams.value.orderNo = orderNo
  getList()
  listOrder({ pageNum: 1, pageSize: 1, orderNo }).then(res => {
    const row = (res.rows || []).find(r => r.orderNo === orderNo)
    if (!row) { return }
    handleView(row)
    router.replace({ path: route.path, query: {} })
  }).catch(() => {})
}
if (route.query.orderNo) {
  openOrderByRoute()
} else {
  getList()
}
watch(() => route.query.orderNo, openOrderByRoute)
onActivated(openOrderByRoute)
listWarehouses({ pageNum: 1, pageSize: 99, status: '0' }).then(res => { warehouseOptions.value = res.rows || res.data || [] }).catch(() => {})

// ===== AI辅助（外挂式增量） =====
const aiPanelVisible = ref(false)
const aiPanelText = ref('')
const aiLatency = ref(0)
function onAiText(d, title) {
  const tag = d.cached ? '【缓存命中·数据未变化，未重复调用AI】\n\n' : ''
  aiPanelText.value = (title ? '【' + title + '】\n\n' : '') + tag + (d.content || d.error || 'AI未返回内容')
  aiLatency.value = d.cached ? 0 : (d.latencyMs || 0)
  aiPanelVisible.value = true
}
</script>

<style scoped>
/* 必填标识（红色星号） */
.req-mark { color: #f56c6c; font-style: normal; margin-left: 2px; font-weight: 600; }

/* 视图切换 Tab */

/* ===== 订单页面卡片式样式（遵循 detail-page-style-guide 规范） ===== */
:deep(.order-cancel-dialog .el-dialog__header) { padding: 0; margin: 0; border: none; }
:deep(.order-cancel-dialog .el-dialog__headerbtn) { top: 10px; right: 12px; z-index: 10; }
:deep(.order-cancel-dialog .el-dialog__headerbtn .el-dialog__close) { color: #fff; font-size: 20px; }
:deep(.order-cancel-dialog .el-dialog__headerbtn:hover .el-dialog__close) { color: #fff; }
:deep(.order-cancel-dialog .el-dialog__body) { padding: 12px 16px 16px; background: linear-gradient(135deg, #f8fafc 0%, #f1f5f9 100%); }

:deep(.order-receive-dialog .el-dialog__header) { padding: 0; margin: 0; border: none; }
:deep(.order-receive-dialog .el-dialog__headerbtn) { top: 10px; right: 12px; z-index: 10; }
:deep(.order-receive-dialog .el-dialog__headerbtn .el-dialog__close) { color: #fff; font-size: 20px; }
:deep(.order-receive-dialog .el-dialog__headerbtn:hover .el-dialog__close) { color: #fff; }
:deep(.order-receive-dialog .el-dialog__body) { padding: 12px 16px 16px; background: linear-gradient(135deg, #f8fafc 0%, #f1f5f9 100%); }

:deep(.order-form-dialog .el-dialog__header) { padding: 0; margin: 0; border: none; }
:deep(.order-form-dialog .el-dialog__headerbtn) { top: 10px; right: 12px; z-index: 10; }
:deep(.order-form-dialog .el-dialog__headerbtn .el-dialog__close) { color: #fff; font-size: 20px; }
:deep(.order-form-dialog .el-dialog__headerbtn:hover .el-dialog__close) { color: #fff; }
:deep(.order-form-dialog .el-dialog__body) { padding: 12px 16px 16px; background: linear-gradient(135deg, #f8fafc 0%, #f1f5f9 100%); }

:deep(.order-detail-dialog .el-dialog__header) { padding: 0; margin: 0; border: none; }
:deep(.order-detail-dialog .el-dialog__headerbtn) { top: 10px; right: 12px; z-index: 10; }
:deep(.order-detail-dialog .el-dialog__headerbtn .el-dialog__close) { color: #fff; font-size: 20px; }
:deep(.order-detail-dialog .el-dialog__headerbtn:hover .el-dialog__close) { color: #fff; }
:deep(.order-detail-dialog .el-dialog__body) { padding: 12px 16px 16px; background: linear-gradient(135deg, #f8fafc 0%, #f1f5f9 100%); }

.rd-detail-header { display: flex; align-items: center; gap: 10px; padding: 8px 16px; background: linear-gradient(135deg, #1e3a8a 0%, #2563eb 60%, #3b82f6 100%); border-radius: 12px 12px 0 0; position: relative; overflow: hidden; }
.rd-detail-header::before { content: ''; position: absolute; top: -25px; right: -10px; width: 120px; height: 120px; border-radius: 50%; background: radial-gradient(circle, rgb(255 255 255 / 0.12) 0%, transparent 70%); pointer-events: none; }
.rd-detail-header-icon { display: flex; align-items: center; justify-content: center; width: 34px; height: 34px; border-radius: 8px; background: rgb(255 255 255 / 0.2); border: 1px solid rgb(255 255 255 / 0.25); color: #fff; flex-shrink: 0; backdrop-filter: blur(4px); box-shadow: 0 2px 8px rgb(0 0 0 / 0.1); }
.rd-detail-header-title { font-size: 16px; font-weight: 700; color: #fff; letter-spacing: -0.02em; white-space: nowrap; }
.rd-detail-header-sub { display: flex; align-items: center; gap: 8px; flex-wrap: wrap; }
.rd-detail-header-divider { width: 1px; height: 16px; background: rgb(255 255 255 / 0.3); flex-shrink: 0; }
.rd-detail-header-no { font-size: 12px; font-weight: 500; color: rgb(255 255 255 / 0.85); font-variant-numeric: tabular-nums; white-space: nowrap; }

.rd-page { max-width: 1128px; margin: 0 auto; }
.rd-page--wide { max-width: none; }

/* 订单明细：数量/单价输入框铺满单元格、数字居中，与其他页表格录入保持一致 */
:deep(.order-item-table .el-table__cell) { padding: 6px 0; }
:deep(.order-item-table .el-input-number) { width: 100%; }
:deep(.order-item-table .el-input-number .el-input__inner) { text-align: center; }

.rd-card { background: #fff; border-radius: 12px; border: 1px solid #e5e7eb; box-shadow: 0 1px 2px 0 rgb(0 0 0 / 0.05); overflow: hidden; margin-bottom: 8px; transition: box-shadow 0.25s cubic-bezier(0.4, 0, 0.2, 1); animation: rdFadeIn 0.4s ease-out forwards; }
.rd-card:hover { box-shadow: 0 4px 6px -1px rgb(0 0 0 / 0.1), 0 2px 4px -2px rgb(0 0 0 / 0.1); }
.rd-card:last-child { margin-bottom: 0; }
.rd-card-header { display: flex; align-items: center; justify-content: space-between; padding: 8px 16px; background: linear-gradient(to right, #f9fafb, #fff); border-bottom: 1px solid #f3f4f6; cursor: pointer; user-select: none; }
.rd-card-title { display: flex; align-items: center; gap: 8px; font-size: 16px; font-weight: 700; color: #111827; }
.rd-card-icon { display: flex; align-items: center; justify-content: center; width: 32px; height: 32px; border-radius: 8px; background: #fff; border: 1px solid #e5e7eb; color: #2563eb; box-shadow: 0 1px 2px 0 rgb(0 0 0 / 0.05); }
.rd-card-body { padding: 14px 16px; }

.rd-grid { display: grid; grid-template-columns: repeat(2, 1fr); gap: 12px 24px; }
.rd-item { display: flex; align-items: center; gap: 12px; }
.rd-item--full { grid-column: 1 / -1; }
.rd-label { flex: 0 0 auto; min-width: 72px; display: flex; align-items: center; font-size: 14px; font-weight: 500; color: #6b7280; white-space: nowrap; }
.rd-label-dot { display: none; }
.rd-value { flex: 1 1 auto; font-size: 14px; font-weight: 500; color: #111827; line-height: 1.5; padding-left: 12px; border-left: 1px solid #e5e7eb; min-width: 0; }
.rd-value--large { font-size: 18px; font-weight: 700; }
.rd-value--muted { color: #9ca3af; font-style: italic; }
.rd-amount { font-variant-numeric: tabular-nums; font-weight: 700; color: #111827; }

.rd-collapse-btn { display: flex; align-items: center; justify-content: center; width: 24px; height: 24px; border-radius: 6px; border: none; background: transparent; color: #9ca3af; cursor: pointer; transition: all 0.15s ease; flex-shrink: 0; }
.rd-collapse-btn:hover { background: #f3f4f6; color: #4b5563; }
.rd-collapse-btn svg { transition: transform 0.25s cubic-bezier(0.4, 0, 0.2, 1); }
.rd-collapse-btn.is-collapsed svg { transform: rotate(-90deg); }

.rd-empty { display: flex; flex-direction: column; align-items: center; justify-content: center; padding: 20px; text-align: center; color: #9ca3af; background: #f9fafb; border-radius: 12px; border: 1px dashed #e5e7eb; }
.rd-empty-icon { margin-bottom: 4px; color: #d1d5db; }
.rd-empty-text { font-size: 14px; font-weight: 500; margin: 0; }

@keyframes rdFadeIn { from { opacity: 0; transform: translateY(8px); } to { opacity: 1; transform: translateY(0); } }
.rd-card:nth-child(2) { animation-delay: 0.06s; }
.rd-card:nth-child(3) { animation-delay: 0.12s; }
.rd-card:nth-child(4) { animation-delay: 0.18s; }

@media (max-width: 768px) { .rd-grid { grid-template-columns: 1fr; } .rd-card-header { padding: 8px 12px; } .rd-card-body { padding: 12px; } }
.clear-icon {
  cursor: pointer;
  color: #c0c4cc;
  font-size: 14px;
}
.clear-icon:hover {
  color: #909399;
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
:deep(.el-input.is-disabled .el-input__inner) {
  cursor: pointer;
}

:deep(.order-audit-dialog .el-dialog__header) { padding: 0; margin: 0; border: none; }
:deep(.order-audit-dialog .el-dialog__headerbtn) { top: 10px; right: 12px; z-index: 10; }
:deep(.order-audit-dialog .el-dialog__headerbtn .el-dialog__close) { color: #fff; font-size: 20px; }
:deep(.order-audit-dialog .el-dialog__headerbtn:hover .el-dialog__close) { color: #fff; }
:deep(.order-audit-dialog .el-dialog__body) { padding: 12px 16px 16px; background: linear-gradient(135deg, #f8fafc 0%, #f1f5f9 100%); }

.reject-alert {
  margin-bottom: 16px;
}

.rd-timeline {
  position: relative;
  padding-left: 20px;
}
.rd-timeline::before {
  content: '';
  position: absolute;
  left: 5px;
  top: 4px;
  bottom: 4px;
  width: 2px;
  background: #e5e7eb;
}
.rd-timeline-item {
  position: relative;
  padding-bottom: 20px;
}
.rd-timeline-item:last-child {
  padding-bottom: 0;
}
.rd-timeline-dot {
  position: absolute;
  left: -18px;
  top: 4px;
  width: 12px;
  height: 12px;
  border-radius: 50%;
  background: #d1d5db;
  border: 2px solid #fff;
  box-shadow: 0 0 0 1px #e5e7eb;
}
.rd-timeline-dot--success {
  background: #67c23a;
  box-shadow: 0 0 0 1px #b3e19d;
}
.rd-timeline-dot--error {
  background: #f56c6c;
  box-shadow: 0 0 0 1px #fab6b6;
}
.rd-timeline-content {
  padding-left: 8px;
}
.rd-timeline-header {
  display: flex;
  align-items: center;
  gap: 8px;
  margin-bottom: 6px;
}
.rd-timeline-title {
  display: flex;
  align-items: center;
}
.rd-timeline-time {
  font-size: 12px;
  color: #9ca3af;
  font-variant-numeric: tabular-nums;
}
.rd-timeline-body {
  margin-bottom: 4px;
}
.rd-timeline-comment {
  font-size: 13px;
  color: #6b7280;
  background: #f9fafb;
  border-radius: 6px;
  padding: 6px 10px;
  margin-top: 4px;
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
.status-help-content .status-flow {
  display: flex;
  align-items: center;
  flex-wrap: wrap;
  gap: 8px;
  padding: 16px;
  background-color: #f5f7fa;
  border-radius: 8px;
  margin-bottom: 8px;
}
.status-help-content .flow-item {
  display: flex;
  align-items: center;
  gap: 8px;
}
.status-help-content .flow-arrow {
  color: #909399;
  font-size: 16px;
}
.status-help-content .highlight-card {
  background-color: #ecf5ff;
  border-radius: 8px;
  padding: 16px;
  border-left: 4px solid #409eff;
}
.status-help-content .highlight-card p {
  margin: 6px 0;
  line-height: 1.6;
  font-size: 13px;
  color: #606266;
}

/* 操作列按钮对齐：每行2个按钮，flex-wrap 自动换行，按钮自适应内容宽度 */
:deep(.col-action) { padding: 6px 4px !important; }
:deep(.col-action .cell) { display: flex; justify-content: center; padding: 0; }
.action-btn-row { display: inline-flex; flex-wrap: wrap; justify-content: center; gap: 0; }
:deep(.col-action .el-button) { padding: 2px 4px; margin: 0 2px; white-space: nowrap; justify-content: center; }
:deep(.col-action .el-button + .el-button) { margin-left: 2px; }

/* ===== 开单出库弹窗（对齐 rd 设计体系） ===== */

/* 订单概要条 */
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

/* 卡片头部（小号） */
.ob-card-header { padding: 8px 14px; }
.ob-card-title { font-size: 14px; gap: 8px; }
.ob-card-icon { width: 28px; height: 28px; }
.ob-card-icon svg { width: 15px; height: 15px; }
.ob-header-stat { font-size: 12px; color: #6b7280; }
.ob-header-stat b { font-variant-numeric: tabular-nums; color: #2563eb; }

/* 仓库字段提示 */
.ob-field-hint { margin-top: 6px; font-size: 12px; color: #9ca3af; line-height: 1.5; }

/* 明细表格与规则提示 */
.ob-table-body { padding-top: 10px; }
.ob-table :deep(.el-table__header th) { background: #f9fafb; color: #4b5563; font-weight: 600; }
.ob-rule-tip { display: flex; align-items: flex-start; gap: 8px; margin-top: 10px; padding: 9px 12px; background: #eff6ff; border: 1px solid #dbeafe; border-radius: 8px; font-size: 12px; color: #4b5563; line-height: 1.7; }
.ob-rule-tip b { color: #1d4ed8; }
.ob-rule-tip-icon { flex-shrink: 0; margin-top: 3px; color: #3b82f6; font-size: 14px; }

/* 底部：统计 + 按钮 */
.ob-footer { display: flex; align-items: center; justify-content: space-between; }

/* 库存不足标红：本次出库量超过所选仓库可用库存 */
:deep(.ob-qty-shortage .el-input__wrapper) { box-shadow: 0 0 0 1px #f56c6c inset; background: #fef0f0; }
:deep(.ob-qty-shortage .el-input__inner) { color: #f56c6c; font-weight: 600; }
.ob-footer-stat { font-size: 13px; color: #6b7280; }
.ob-footer-num { font-size: 16px; font-weight: 700; color: #059669; font-variant-numeric: tabular-nums; }
.ob-footer-actions { display: flex; gap: 8px; }

@media (max-width: 720px) {
  .ob-summary { grid-template-columns: 1fr; }
}
</style>
