<template>
  <div class="app-container wms-list-page">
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
          <label>运单号</label>
          <div class="control">
            <el-input v-model="queryParams.waybillNo" placeholder="请输入" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <label>物流公司</label>
          <div class="control">
            <el-input v-model="queryParams.carrierName" placeholder="请输入" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <label>收货人</label>
          <div class="control">
            <el-input v-model="queryParams.receiverName" placeholder="请输入" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <label>状态</label>
          <div class="control is-select">
            <el-select v-model="queryParams.status" placeholder="全部" clearable @change="handleStatusChange">
              <el-option v-for="d in wms_logistics_status" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>关联出库单号</label>
          <div class="control">
            <el-input v-model="queryParams.outboundNo" placeholder="请输入" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>物流单号</label>
          <div class="control">
            <el-input v-model="queryParams.trackingNo" placeholder="请输入" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>发货日期</label>
          <div class="control">
            <el-date-picker v-model="dateRange" type="daterange" range-separator="-" start-placeholder="开始日期" end-placeholder="结束日期" value-format="YYYY-MM-DD" style="width: 100%" />
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>创建时间</label>
          <div class="control">
            <el-date-picker v-model="dateRangeCreateTime" type="daterange" range-separator="-" start-placeholder="开始日期" end-placeholder="结束日期" value-format="YYYY-MM-DD" style="width: 100%" />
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
    <div class="surface list-surface">
      <!-- Status Tabs -->
      <div class="status-tabs">
        <div class="tabs-track">
          <button class="status-tab" :class="{ 'is-active': activeStatusTab === 'all' }" @click="handleStatusTabClick('all')">
            <span class="dot"></span><span>全部</span><span class="count">{{ statusCounts.all || 0 }}</span>
          </button>
          <button v-for="s in statusTabList" :key="s.value" class="status-tab" :class="[statusTabClass(s.value), { 'is-active': activeStatusTab === s.value }]" @click="handleStatusTabClick(s.value)">
            <span class="dot"></span><span>{{ s.label }}</span><span class="count">{{ statusCounts[s.value] || 0 }}</span>
          </button>
        </div>
        <button class="tip-pill" @click="showStatusHelp = true">
          <el-icon><WarningFilled /></el-icon><span>业务操作说明</span>
        </button>
      </div>

      <!-- Toolbar -->
      <div class="toolbar">
        <div class="left">
          <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['wms:logistics:add']">新增</el-button>
          <el-button type="danger" plain icon="Delete" :disabled="multiple" @click="handleDelete()" v-hasPermi="['wms:logistics:remove']">删除</el-button>
          <el-button type="warning" plain icon="Download" @click="handleExport" v-hasPermi="['wms:logistics:export']">导出</el-button>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="wms_logistics_columns" />
        </div>
      </div>

      <!-- Table -->
      <div class="table-wrap">
        <el-table ref="tableRef" border v-loading="loading" :data="list" @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd" class="app-table">
          <el-table-column type="selection" width="55" align="center" />
          <el-table-column type="index" label="序号" key="序号" :width="colWidth('序号', 85)" resizable align="center" />
          <el-table-column label="运单号" prop="waybillNo" key="waybillNo" :width="colWidth('waybillNo', 180)" resizable align="center" v-if="columns.waybillNo.visible" />
          <el-table-column label="关联出库单号" prop="outboundNo" key="outboundNo" :width="colWidth('outboundNo', 180)" resizable align="center" v-if="columns.outboundNo.visible" />
          <el-table-column label="物流公司" prop="carrierName" key="carrierName" :width="colWidth('carrierName', 140)" resizable align="center" v-if="columns.carrierName.visible" />
          <el-table-column label="物流单号" prop="trackingNo" key="trackingNo" :width="colWidth('trackingNo', 140)" resizable align="center" v-if="columns.trackingNo.visible" />
          <el-table-column label="收货人" prop="receiverName" key="receiverName" :width="colWidth('receiverName', 100)" resizable align="center" v-if="columns.receiverName.visible" />
          <el-table-column label="收货地址" prop="destination" key="destination" :min-width="colWidth('destination', 180)" resizable :show-overflow-tooltip="true" align="center" v-if="columns.destination.visible" />
          <el-table-column label="件数" prop="totalQty" key="totalQty" :width="colWidth('totalQty', 90)" resizable align="center" class-name="col-num" v-if="columns.totalQty.visible" />
          <el-table-column label="发货日期" prop="shipDate" key="shipDate" :width="colWidth('shipDate', 110)" resizable align="center" v-if="columns.shipDate.visible" />
          <el-table-column label="状态" prop="status" key="status" :width="colWidth('status', 110)" resizable align="center" v-if="columns.status.visible">
            <template #default="scope"><span class="badge" :class="badgeClass(scope.row.status)"><span class="dot"></span>{{ statusLabel(scope.row.status) }}</span></template>
          </el-table-column>
          <el-table-column label="备注" prop="remark" key="remark" :min-width="colWidth('remark', 160)" resizable :show-overflow-tooltip="true" align="center" v-if="columns.remark.visible" />
<el-table-column label="操作" width="140" align="center" fixed="right" class-name="col-action">
<template #default="scope">
<div class="action-btn-row">
<el-button link type="primary" icon="View" @click="handleDetail(scope.row)">详情</el-button>
<el-button link type="primary" icon="Edit" @click="handleUpdate(scope.row)" v-hasPermi="['wms:logistics:edit']" v-if="scope.row.status === '0'">修改</el-button>
<el-button link type="primary" icon="Promotion" @click="handleShip(scope.row)" v-hasPermi="['wms:logistics:edit']" v-if="scope.row.status === '0'">发货</el-button>
<el-button link type="success" icon="CircleCheck" @click="handleSign(scope.row)" v-hasPermi="['wms:logistics:edit']" v-if="scope.row.status === '1'">签收</el-button>
<el-button link type="warning" icon="CircleClose" @click="handleVoid(scope.row)" v-hasPermi="['wms:logistics:edit']" v-if="scope.row.status === '0' || scope.row.status === '1'">作废</el-button>
<el-button link type="danger" icon="Delete" @click="handleDelete(scope.row)" v-hasPermi="['wms:logistics:remove']" v-if="scope.row.status === '0' || scope.row.status === '3'">删除</el-button>
</div>
</template>
</el-table-column>
        </el-table>
      </div>
      <div class="pagination-container">
        <pagination :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
      </div>
    </div>

    <!-- 新增/修改对话框 -->
    <el-dialog v-model="open" width="1320px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="1" y="3" width="15" height="13"/><polygon points="16 8 20 8 23 11 23 16 16 16 16 8"/><circle cx="5.5" cy="18.5" r="2.5"/><circle cx="18.5" cy="18.5" r="2.5"/></svg>
          </div>
          <span class="rd-detail-header-title">{{ title }}</span>
          <div class="rd-detail-header-sub" v-if="form.waybillNo">
            <span class="rd-detail-header-divider"></span>
            <span class="rd-detail-header-no">编号：{{ form.waybillNo }}</span>
          </div>
        </div>
      </template>
      <el-form ref="waybillRef" :model="form" :rules="rules" label-width="110px">
          <!-- 单据信息 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('basic')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/></svg></span>单据信息</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.basic }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.basic">
              <el-row :gutter="16">
                <el-col :span="8"><el-form-item label="运单号" prop="waybillNo"><el-input v-model="form.waybillNo" placeholder="自动生成" disabled /></el-form-item></el-col>
                <el-col :span="8"><el-form-item label="关联出库单" prop="outboundId">
                  <el-select v-model="form.outboundId" placeholder="请选择出库单（已完成）" clearable filterable style="width:100%" @change="onOutboundChange">
                    <el-option v-for="o in outboundOptions" :key="o.orderId" :label="o.orderNo" :value="o.orderId" />
                  </el-select>
                </el-form-item></el-col>
                <el-col :span="8"><el-form-item label="发货地" prop="origin"><el-input v-model="form.origin" placeholder="请输入发货地" /></el-form-item></el-col>
              </el-row>
            </div>
          </section>
          <!-- 承运信息 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('carrier')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="1" y="3" width="15" height="13"/><polygon points="16 8 20 8 23 11 23 16 16 16 16 8"/><circle cx="5.5" cy="18.5" r="2.5"/><circle cx="18.5" cy="18.5" r="2.5"/></svg></span>承运信息</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.carrier }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.carrier">
              <el-row :gutter="16">
                <el-col :span="8"><el-form-item label="物流公司" prop="carrierName"><el-input v-model="form.carrierName" placeholder="请输入承运商名称" /></el-form-item></el-col>
                <el-col :span="8"><el-form-item label="物流单号" prop="trackingNo"><el-input v-model="form.trackingNo" placeholder="请输入承运商运单号" /></el-form-item></el-col>
                <el-col :span="8"><el-form-item label="车牌号" prop="vehicleNo"><el-input v-model="form.vehicleNo" placeholder="请输入车牌号" /></el-form-item></el-col>
                <el-col :span="8"><el-form-item label="司机姓名" prop="driverName"><el-input v-model="form.driverName" placeholder="请输入司机姓名" /></el-form-item></el-col>
                <el-col :span="8"><el-form-item label="联系电话" prop="driverPhone"><el-input v-model="form.driverPhone" placeholder="请输入司机联系电话" /></el-form-item></el-col>
                <el-col :span="8"><el-form-item label="运费(元)" prop="freightAmount"><el-input-number v-model="form.freightAmount" :precision="2" :min="0" controls-position="right" style="width:100%" /></el-form-item></el-col>
              </el-row>
            </div>
          </section>
          <!-- 收货信息 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('receiver')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/></svg></span>收货信息</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.receiver }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.receiver">
              <el-row :gutter="16">
                <el-col :span="8"><el-form-item label="收货人" prop="receiverName"><el-input v-model="form.receiverName" placeholder="请输入收货人" /></el-form-item></el-col>
                <el-col :span="8"><el-form-item label="收货电话" prop="receiverPhone"><el-input v-model="form.receiverPhone" placeholder="请输入收货人电话" /></el-form-item></el-col>
                <el-col :span="8"><el-form-item label="货物件数" prop="totalQty"><el-input-number v-model="form.totalQty" :precision="0" :min="0" controls-position="right" style="width:100%" /></el-form-item></el-col>
                <el-col :span="16"><el-form-item label="收货地址" prop="destination"><el-input v-model="form.destination" placeholder="请输入收货地址" /></el-form-item></el-col>
                <el-col :span="8"><el-form-item label="重量(kg)" prop="weight"><el-input-number v-model="form.weight" :precision="2" :min="0" controls-position="right" style="width:100%" /></el-form-item></el-col>
                <el-col :span="24"><el-form-item label="备注" prop="remark"><el-input v-model="form.remark" type="textarea" /></el-form-item></el-col>
              </el-row>
            </div>
          </section>
      </el-form>
      <template #footer><el-button type="primary" @click="submitForm">确 定</el-button><el-button @click="cancel">取 消</el-button></template>
    </el-dialog>

    <!-- 运单详情对话框 -->
    <el-dialog v-model="detailOpen" width="1100px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 12a9 9 0 1 0 9-9 9.75 9.75 0 0 0-6.74 2.74L3 8"/><path d="M3 3v5h5"/><path d="M9 12h6"/><path d="M12 9v6"/></svg>
          </div>
          <span class="rd-detail-header-title">运单详情</span>
          <div class="rd-detail-header-sub" v-if="detailData.waybillNo">
            <span class="rd-detail-header-divider"></span>
            <span class="rd-detail-header-no">编号：{{ detailData.waybillNo }}</span>
            <dict-tag :options="wms_logistics_status" :value="detailData.status" />
          </div>
        </div>
      </template>
        <!-- 单据信息 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('dBasic')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/></svg></span>单据信息</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.dBasic }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.dBasic">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">运单号</span><div class="rd-value">{{ detailData.waybillNo }}</div></div>
              <div class="rd-item"><span class="rd-label">关联出库单号</span><div class="rd-value">{{ detailData.outboundNo || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">状态</span><div class="rd-value"><dict-tag :options="wms_logistics_status" :value="detailData.status" /></div></div>
              <div class="rd-item"><span class="rd-label">发货日期</span><div class="rd-value">{{ detailData.shipDate || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">签收时间</span><div class="rd-value">{{ detailData.signDate || '-' }}</div></div>
            </div>
          </div>
        </section>
        <!-- 承运信息 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('dCarrier')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="1" y="3" width="15" height="13"/><polygon points="16 8 20 8 23 11 23 16 16 16 16 8"/><circle cx="5.5" cy="18.5" r="2.5"/><circle cx="18.5" cy="18.5" r="2.5"/></svg></span>承运信息</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.dCarrier }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.dCarrier">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">物流公司</span><div class="rd-value">{{ detailData.carrierName }}</div></div>
              <div class="rd-item"><span class="rd-label">物流单号</span><div class="rd-value">{{ detailData.trackingNo || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">车牌号</span><div class="rd-value">{{ detailData.vehicleNo || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">司机姓名</span><div class="rd-value">{{ detailData.driverName || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">联系电话</span><div class="rd-value">{{ detailData.driverPhone || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">运费(元)</span><div class="rd-value">{{ detailData.freightAmount != null ? detailData.freightAmount : '-' }}</div></div>
            </div>
          </div>
        </section>
        <!-- 收货信息 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('dReceiver')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/></svg></span>收货信息</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.dReceiver }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.dReceiver">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">收货人</span><div class="rd-value">{{ detailData.receiverName }}</div></div>
              <div class="rd-item"><span class="rd-label">收货电话</span><div class="rd-value">{{ detailData.receiverPhone || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">收货地址</span><div class="rd-value">{{ detailData.destination }}</div></div>
              <div class="rd-item"><span class="rd-label">货物件数</span><div class="rd-value">{{ detailData.totalQty != null ? detailData.totalQty : '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">重量(kg)</span><div class="rd-value">{{ detailData.weight != null ? detailData.weight : '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">备注</span><div class="rd-value">{{ detailData.remark || '-' }}</div></div>
            </div>
          </div>
        </section>
      <template #footer>
        <el-button @click="detailOpen = false">关 闭</el-button>
      </template>
    </el-dialog>

    <!-- 业务操作说明对话框 -->
    <el-dialog v-model="showStatusHelp" title="物流运单业务操作说明" width="720px" append-to-body>
      <div class="status-help-content">
        <h4>一、状态流转图</h4>
        <div class="status-flow">
          <div class="flow-item">
            <el-tag type="info">待发货</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
          </div>
          <div class="flow-item">
            <el-tag type="primary">运输中</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
          </div>
          <div class="flow-item">
            <el-tag type="success">已签收</el-tag>
          </div>
        </div>

        <h4>二、各状态说明</h4>
        <el-descriptions :column="1" border>
          <el-descriptions-item label="待发货">新建运单后的初始状态，可编辑、删除、发货、作废</el-descriptions-item>
          <el-descriptions-item label="运输中">点击「发货」后进入此状态，记录发货日期；可签收、作废，不可再修改单据内容</el-descriptions-item>
          <el-descriptions-item label="已签收">点击「签收」后自动完成，记录签收时间，物流流程结束</el-descriptions-item>
          <el-descriptions-item label="已作废">作废后的运单仅可查看和删除，不参与业务统计</el-descriptions-item>
        </el-descriptions>

        <h4>三、重点业务规则</h4>
        <el-row :gutter="16">
          <el-col :span="12">
            <div class="highlight-card highlight-primary">
              <div class="highlight-card-title">关联出库单</div>
              <div class="highlight-card-body">运单可关联<strong>已完成的出库单</strong>，便于出库与物流发货的对账追溯；也可不关联直接手工登记运单</div>
            </div>
          </el-col>
          <el-col :span="12">
            <div class="highlight-card highlight-warning">
              <div class="highlight-card-title">发货后不可修改</div>
              <div class="highlight-card-body">运单点击「发货」进入「运输中」后，<strong>无法再修改单据内容</strong>。运输途中可作废运单</div>
            </div>
          </el-col>
        </el-row>
        <el-row :gutter="16" style="margin-top: 12px;">
          <el-col :span="12">
            <div class="highlight-card highlight-success">
              <div class="highlight-card-title">签收确认</div>
              <div class="highlight-card-body">「运输中」的运单确认收货后点击「签收」，系统自动记录签收时间，流程结束</div>
            </div>
          </el-col>
          <el-col :span="12">
            <div class="highlight-card highlight-danger">
              <div class="highlight-card-title">删除限制</div>
              <div class="highlight-card-body">「待发货」「已作废」的运单可删除；「运输中」「已签收」的运单不允许删除</div>
            </div>
          </el-col>
        </el-row>

        <h4>四、业务操作流程</h4>
        <el-timeline>
          <el-timeline-item type="primary" :hollow="true">
            <strong>登记运单：</strong>新建运单，填写物流公司、收货人、收货地址、货物件数等信息，可关联已完成的出库单
          </el-timeline-item>
          <el-timeline-item type="warning" :hollow="true">
            <strong>发货：</strong>货物交付承运商后点击「发货」，运单进入「运输中」并记录发货日期
          </el-timeline-item>
          <el-timeline-item type="success" :hollow="true">
            <strong>签收：</strong>收货人确认收到货物后点击「签收」，系统记录签收时间，物流流程完成
          </el-timeline-item>
        </el-timeline>
      </div>
      <template #footer>
        <el-button type="primary" @click="showStatusHelp = false">我知道了</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup name="WmsLogisticsWaybill">
import { listWaybill, getWaybill, addWaybill, updateWaybill, delWaybill, shipWaybill, signWaybill, voidWaybill } from '@/api/wms/logistics'
import { listOutbound } from '@/api/wms/outbound'
import { fetchAllPages, downloadXlsx } from '@/utils/csvExport'
import { useColumnResize } from '@/composables/useColumnResize'
import { useDetailCard } from '@/composables/useDetailCard'
import { ArrowRight, ArrowDown, QuestionFilled, WarningFilled, Filter, Search, CircleClose } from '@element-plus/icons-vue'
const { collapsedCards, toggleCard } = useDetailCard(['basic', 'carrier', 'receiver', 'dBasic', 'dCarrier', 'dReceiver'])
const { proxy } = getCurrentInstance()
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('wms_logistics_index')
const { wms_logistics_status } = proxy.useDict('wms_logistics_status')
const list = ref([]); const open = ref(false); const loading = ref(true); const showSearch = ref(true); const showAdvanced = ref(false); const ids = ref([]); const multiple = ref(true); const total = ref(0); const title = ref(''); const detailOpen = ref(false); const detailData = ref({}); const showStatusHelp = ref(false); const activeStatusTab = ref('all'); const statusCounts = ref({ all: 0 }); const dateRange = ref([]); const dateRangeCreateTime = ref([]); const outboundOptions = ref([])
const defaultColumns = { waybillNo: { label: '运单号', visible: true }, outboundNo: { label: '关联出库单号', visible: true }, carrierName: { label: '物流公司', visible: true }, trackingNo: { label: '物流单号', visible: true }, receiverName: { label: '收货人', visible: true }, destination: { label: '收货地址', visible: true }, totalQty: { label: '件数', visible: true }, shipDate: { label: '发货日期', visible: true }, status: { label: '状态', visible: true }, remark: { label: '备注', visible: true } }
function loadColumnVisibility() { try { const saved = localStorage.getItem('wms_logistics_columns'); if (saved) { const parsed = JSON.parse(saved); const result = {}; Object.keys(defaultColumns).forEach(key => { result[key] = { label: defaultColumns[key].label, visible: parsed[key] !== undefined ? parsed[key] : defaultColumns[key].visible } }); return result } } catch (e) {} return { ...defaultColumns } }
const columns = ref(loadColumnVisibility())
const activeFilterCount = computed(() => { let count = 0; if (queryParams.value.waybillNo) count++; if (queryParams.value.carrierName) count++; if (queryParams.value.receiverName) count++; if (queryParams.value.status) count++; if (queryParams.value.outboundNo) count++; if (queryParams.value.trackingNo) count++; if (dateRange.value && dateRange.value.length > 0) count++; if (dateRangeCreateTime.value && dateRangeCreateTime.value.length > 0) count++; return count })
const statusTabList = computed(() => wms_logistics_status.value)
const data = reactive({ form: {}, queryParams: { pageNum: 1, pageSize: 10, waybillNo: undefined, outboundNo: undefined, carrierName: undefined, trackingNo: undefined, receiverName: undefined, status: undefined }, rules: { carrierName: [{ required: true, message: '物流公司不能为空', trigger: 'blur' }], destination: [{ required: true, message: '收货地址不能为空', trigger: 'blur' }], receiverName: [{ required: true, message: '收货人不能为空', trigger: 'blur' }] } })
const { queryParams, form, rules } = toRefs(data)
function getList() { loading.value = true; const params = proxy.addDateRange(proxy.addDateRange(queryParams.value, dateRange.value, 'ShipDate'), dateRangeCreateTime.value, 'CreateTime'); listWaybill(params).then(res => { list.value = res.rows; total.value = res.total; loading.value = false; applySavedWidths() }) }
function handleQuery() { showAdvanced.value = false; queryParams.value.pageNum = 1; getList() }
function resetQuery() { queryParams.value.waybillNo = undefined; queryParams.value.outboundNo = undefined; queryParams.value.carrierName = undefined; queryParams.value.trackingNo = undefined; queryParams.value.receiverName = undefined; queryParams.value.status = undefined; queryParams.value.params = {}; dateRange.value = []; dateRangeCreateTime.value = []; activeStatusTab.value = 'all'; handleQuery() }
function handleSelectionChange(sel) { ids.value = sel.map(i => i.waybillId); multiple.value = !sel.length }
function reset() { form.value = { waybillNo: undefined, outboundId: undefined, outboundNo: undefined, carrierName: undefined, trackingNo: undefined, vehicleNo: undefined, driverName: undefined, driverPhone: undefined, origin: undefined, destination: undefined, receiverName: undefined, receiverPhone: undefined, totalQty: undefined, weight: undefined, freightAmount: undefined, shipDate: undefined, signDate: undefined, status: '0', remark: undefined }; proxy.resetForm('waybillRef') }
function handleAdd() { reset(); open.value = true; title.value = '新增运单'; loadOutboundOptions() }
function handleUpdate(row) { reset(); getWaybill(row.waybillId).then(res => { form.value = res.data; open.value = true; title.value = '修改运单'; loadOutboundOptions() }) }
function handleDetail(row) { getWaybill(row.waybillId).then(res => { detailData.value = res.data; detailOpen.value = true }) }
function submitForm() {
  proxy.$refs['waybillRef'].validate(v => {
    if (v) {
      if (form.value.waybillId != null) {
        updateWaybill(form.value).then(() => { proxy.$modal.msgSuccess('修改成功'); open.value = false; getList(); loadStatusCounts() })
      } else {
        addWaybill(form.value).then(() => { proxy.$modal.msgSuccess('新增成功'); open.value = false; getList(); loadStatusCounts() })
      }
    }
  })
}
function handleDelete(row) { const waybillIds = row?.waybillId || ids.value; proxy.$modal.confirm('确认删除？').then(() => delWaybill(waybillIds)).then(() => { getList(); loadStatusCounts(); proxy.$modal.msgSuccess('删除成功') }).catch(e => { if (e !== 'cancel' && e !== 'close') proxy.$modal.msgError('删除失败：' + (e?.message || e)) }) }
function handleShip(row) { proxy.$modal.confirm('确认运单「' + row.waybillNo + '」已发货？').then(() => shipWaybill(row.waybillId)).then(() => { getList(); loadStatusCounts(); proxy.$modal.msgSuccess('发货成功') }).catch(e => { if (e !== 'cancel' && e !== 'close') proxy.$modal.msgError('发货失败：' + (e?.message || e)) }) }
function handleSign(row) { proxy.$modal.confirm('确认运单「' + row.waybillNo + '」已签收？签收后流程结束。').then(() => signWaybill(row.waybillId)).then(() => { getList(); loadStatusCounts(); proxy.$modal.msgSuccess('签收成功') }).catch(e => { if (e !== 'cancel' && e !== 'close') proxy.$modal.msgError('签收失败：' + (e?.message || e)) }) }
function handleVoid(row) { proxy.$modal.confirm('确认作废运单「' + row.waybillNo + '」？作废后不可恢复。').then(() => voidWaybill(row.waybillId)).then(() => { getList(); loadStatusCounts(); proxy.$modal.msgSuccess('作废成功') }).catch(e => { if (e !== 'cancel' && e !== 'close') proxy.$modal.msgError('作废失败：' + (e?.message || e)) }) }
/** 导出运单（与列表口径一致：含筛选条件、日期范围，导出全部页数据） */
async function handleExport() {
  const params = proxy.addDateRange(proxy.addDateRange(queryParams.value, dateRange.value, 'ShipDate'), dateRangeCreateTime.value, 'CreateTime')
  let rows = await fetchAllPages(listWaybill, params)
  if (ids.value && ids.value.length) { rows = rows.filter(i => ids.value.includes(i.waybillId)) }
  if (!rows.length) { proxy.$modal.msgWarning('当前筛选下无数据可导出'); return }
  const headers = ['运单号', '关联出库单号', '物流公司', '物流单号', '收货人', '收货地址', '件数', '发货日期', '状态', '备注']
  downloadXlsx(`logistics_waybill_${new Date().getTime()}`, headers, rows.map(i => [
    i.waybillNo || '', i.outboundNo || '', i.carrierName || '', i.trackingNo || '',
    i.receiverName || '', i.destination || '', i.totalQty != null ? i.totalQty : '',
    i.shipDate || '', statusLabel(i.status), i.remark || ''
  ]))
}
function badgeClass(status) { const map = { '0': 'amber', '1': 'blue', '2': 'green', '3': 'gray' }; return map[status] || 'gray' }
function statusLabel(status) { const item = wms_logistics_status.value.find(d => d.value == status); return item ? item.label : '-' }
function statusTabClass(value) { const map = { '0': 'tab-draft', '1': 'tab-audit', '2': 'tab-done', '3': 'tab-void' }; return map[value] || '' }
function handleStatusTabClick(status) { activeStatusTab.value = status; queryParams.value.status = status === 'all' ? undefined : status; handleQuery() }
function handleStatusChange(val) { activeStatusTab.value = val ? val : 'all'; handleQuery() }
function loadStatusCounts() {
  listWaybill({ pageNum: 1, pageSize: 999 }).then(res => {
    const counts = { all: res.total, '0': 0, '1': 0, '2': 0, '3': 0 };
    (res.rows || []).forEach(r => { if (counts[r.status] !== undefined) counts[r.status]++ });
    statusCounts.value = counts
  }).catch(() => { statusCounts.value = {} })
}
function cancel() { open.value = false; reset() }

/** 关联出库单变更 */
function onOutboundChange(orderId) {
  if (!orderId) { form.value.outboundNo = undefined; return }
  const o = outboundOptions.value.find(i => i.orderId === orderId)
  form.value.outboundNo = o ? o.orderNo : undefined
}
function loadOutboundOptions() {
  if (outboundOptions.value.length) return
  fetchAllPages(listOutbound, { status: '3' }).then(rows => { outboundOptions.value = rows }).catch(() => { outboundOptions.value = [] })
}

getList()
loadStatusCounts()
</script>

<style scoped>
/* 页面特定样式 - 列表页面共享样式见 wms-list-page.scss */
.status-help-content { max-height: 500px; overflow-y: auto; padding-right: 10px; }
.status-help-content h4 { margin: 20px 0 12px 0; color: #303133; font-weight: 600; border-left: 4px solid #409eff; padding-left: 10px; }
.status-help-content h4:first-child { margin-top: 0; }
.status-flow { display: flex; align-items: center; flex-wrap: wrap; gap: 8px; padding: 16px; background-color: #f5f7fa; border-radius: 8px; margin-bottom: 8px; }
.flow-item { display: flex; align-items: center; gap: 8px; }
.flow-arrow { color: #909399; font-size: 16px; }
.highlight-card { border-radius: 8px; padding: 16px; border: 1px solid; }
.highlight-success { background-color: #f0f9ff; border-color: #b3e19d; }
.highlight-danger { background-color: #fef0f0; border-color: #fbc4c4; }
.highlight-primary { background-color: #ecf5ff; border-color: #a0cfff; }
.highlight-warning { background-color: #fdf6ec; border-color: #f5dab1; }
.highlight-card-title { font-size: 14px; font-weight: 600; margin-bottom: 8px; display: flex; align-items: center; }
.highlight-success .highlight-card-title { color: #67c23a; }
.highlight-danger .highlight-card-title { color: #f56c6c; }
.highlight-primary .highlight-card-title { color: #409eff; }
.highlight-warning .highlight-card-title { color: #e6a23c; }
.highlight-card-body { font-size: 13px; color: #606266; line-height: 1.6; }
</style>
