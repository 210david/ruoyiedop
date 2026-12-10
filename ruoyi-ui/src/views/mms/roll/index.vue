<template>
  <div class="app-container mk-list-page">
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
          <label>卷码</label>
          <div class="control">
            <el-input v-model="queryParams.rollCode" placeholder="请输入" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <label>工单编号</label>
          <div class="control">
            <el-input v-model="queryParams.workOrderNo" placeholder="请输入" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <label>机台号</label>
          <div class="control">
            <el-input v-model="queryParams.machineNo" placeholder="请输入" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <label>状态</label>
          <div class="control is-select">
            <el-select v-model="queryParams.status" placeholder="全部" clearable @change="handleQuery">
              <template #prefix><el-icon><Filter /></el-icon></template>
              <el-option v-for="(label, value) in statusMap" :key="value" :label="label" :value="value" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>判定结果</label>
          <div class="control is-select">
            <el-select v-model="queryParams.judgeResult" placeholder="全部" clearable @change="handleQuery">
              <template #prefix><el-icon><Filter /></el-icon></template>
              <el-option v-for="(label, value) in judgeMap" :key="value" :label="label" :value="value" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>称重日期</label>
          <div class="control">
            <el-date-picker v-model="dateRange" type="daterange" range-separator="-" start-placeholder="开始日期" end-placeholder="结束日期" value-format="YYYY-MM-DD" style="width: 100%" />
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

    <!-- ===== 列表 ===== -->
    <div class="surface">
      <!-- Status Tabs -->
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

      <!-- Toolbar -->
      <div class="toolbar">
        <div class="left">
          <el-button type="warning" plain icon="Download" @click="handleExport" v-hasPermi="['mms:roll:export']">导出</el-button>
        </div>
        <div class="right"><right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="mms_roll_columns" /></div>
      </div>

      <!-- Table -->
      <div class="table-wrap">
        <el-table ref="tableRef" v-loading="loading" :data="rollList" border class="app-table" @header-dragend="onHeaderDragEnd">
          <el-table-column type="index" label="序号" key="序号" :width="colWidth('序号', 85)" align="center" fixed="left" resizable :index="indexMethod" />
          <el-table-column v-if="columns.rollCode.visible" label="卷码" prop="rollCode" key="rollCode" :width="colWidth('rollCode', 180)" resizable show-overflow-tooltip fixed="left"><template #default="scope"><span class="col-mono">{{ scope.row.rollCode }}</span></template></el-table-column>
          <el-table-column v-if="columns.workOrderNo.visible" label="工单编号" prop="workOrderNo" key="workOrderNo" :width="colWidth('workOrderNo', 140)" resizable show-overflow-tooltip><template #default="scope"><span class="col-mono">{{ scope.row.workOrderNo }}</span></template></el-table-column>
          <el-table-column v-if="columns.machineNo.visible" label="机台" prop="machineNo" key="machineNo" :width="colWidth('machineNo', 110)" resizable show-overflow-tooltip />
          <el-table-column v-if="columns.shiftNo.visible" label="班次" prop="shiftNo" key="shiftNo" :width="colWidth('shiftNo', 70)" align="center" />
          <el-table-column v-if="columns.grossWeight.visible" label="毛重kg" prop="grossWeight" key="grossWeight" :width="colWidth('grossWeight', 90)" align="right" class-name="col-num" />
          <el-table-column v-if="columns.tareWeight.visible" label="皮重kg" prop="tareWeight" key="tareWeight" :width="colWidth('tareWeight', 90)" align="right" class-name="col-num" />
          <el-table-column v-if="columns.netWeight.visible" label="净重kg" prop="netWeight" key="netWeight" :width="colWidth('netWeight', 90)" align="right" class-name="col-num" />
          <el-table-column v-if="columns.judgeDeviation.visible" label="偏差kg" prop="judgeDeviation" key="judgeDeviation" :width="colWidth('judgeDeviation', 90)" align="right" class-name="col-num"><template #default="scope"><span :class="deviationClass(scope.row)">{{ formatDeviation(scope.row.judgeDeviation) }}</span></template></el-table-column>
          <el-table-column v-if="columns.judgeResult.visible" label="判定结果" prop="judgeResult" key="judgeResult" :width="colWidth('judgeResult', 130)" align="center"><template #default="scope"><el-tag :type="judgeTagType(scope.row.judgeResult)" disable-transitions>{{ judgeMap[scope.row.judgeResult] || '待判' }}</el-tag></template></el-table-column>
          <el-table-column v-if="columns.disposeType.visible" label="处置" prop="disposeType" key="disposeType" :width="colWidth('disposeType', 90)" align="center"><template #default="scope"><span v-if="scope.row.disposeType">{{ disposeMap[scope.row.disposeType] }}</span><span v-else class="text-muted">—</span></template></el-table-column>
          <el-table-column v-if="columns.printStatus.visible" label="打印状态" prop="printStatus" key="printStatus" :width="colWidth('printStatus', 90)" align="center"><template #default="scope"><el-tag :type="printTagType(scope.row.printStatus)" disable-transitions>{{ printMap[scope.row.printStatus] || '未授权' }}</el-tag></template></el-table-column>
          <el-table-column v-if="columns.status.visible" label="状态" prop="status" key="status" :width="colWidth('status', 90)" align="center"><template #default="scope"><span class="badge" :class="statusClass(scope.row.status)"><span class="dot"></span>{{ statusMap[scope.row.status] || scope.row.status }}</span></template></el-table-column>
          <el-table-column v-if="columns.weighedTime.visible" label="称重时间" prop="weighedTime" key="weighedTime" :width="colWidth('weighedTime', 160)" align="center"><template #default="scope"><span>{{ scope.row.weighedTime ? parseTime(scope.row.weighedTime) : '-' }}</span></template></el-table-column>
          <el-table-column label="操作" width="230" align="center" fixed="right" class-name="col-action">
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="primary" icon="View" @click="handleView(scope.row)">详情</el-button>
                <el-button link type="success" icon="Printer" @click="handleReprint(scope.row)" v-if="canReprint(scope.row)" v-hasPermi="['mms:roll:reprint']">补打</el-button>
                <el-button link type="warning" icon="CircleClose" @click="handleVoid(scope.row)" v-if="canVoid(scope.row)" v-hasPermi="['mms:roll:void']">作废</el-button>
                <el-button link type="danger" icon="SetUp" @click="handleDispose(scope.row)" v-if="needDispose(scope.row)" v-hasPermi="['mms:roll:dispose']">处置</el-button>
              </div>
            </template>
          </el-table-column>
        </el-table>
      </div>
      <pagination :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
    </div>

    <!-- 详情弹窗 -->
    <el-dialog v-model="viewOpen" width="820px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 16V8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16z"/><polyline points="3.27 6.96 12 12.01 20.73 6.96"/><line x1="12" y1="22.08" x2="12" y2="12"/></svg></div>
          <span class="rd-detail-header-title">卷明细详情</span>
          <div class="rd-detail-header-sub" v-if="viewData && viewData.rollCode">
            <div class="rd-detail-header-divider"></div>
            <span class="rd-detail-header-no">卷码：{{ viewData.rollCode }}</span>
          </div>
        </div>
      </template>
      <div class="rd-page" v-if="viewData">
        <!-- 卡片1：基本信息 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('vc0')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="18" height="18" rx="2" ry="2"/><line x1="9" y1="3" x2="9" y2="21"/><line x1="15" y1="3" x2="15" y2="21"/></svg></span>基本信息</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.vc0 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
          <div class="rd-card-body" v-show="!collapsedCards.vc0" style="display:block">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">卷码</span><div class="rd-value col-mono">{{ viewData.rollCode || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">工单编号</span><div class="rd-value col-mono">{{ viewData.workOrderNo || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">批次号</span><div class="rd-value">{{ viewData.batchNo || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">工位</span><div class="rd-value">{{ viewData.deviceCode || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">机台</span><div class="rd-value">{{ viewData.machineNo || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">班次</span><div class="rd-value">{{ viewData.shiftNo || '-' }}</div></div>
            </div>
          </div>
        </section>
        <!-- 卡片2：称重信息 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('vc1')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="4" y="8" width="16" height="12" rx="2"/><line x1="4" y1="12" x2="20" y2="12"/><line x1="8" y1="4" x2="8" y2="8"/><line x1="16" y1="4" x2="16" y2="8"/></svg></span>称重信息</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.vc1 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
          <div class="rd-card-body" v-show="!collapsedCards.vc1" style="display:block">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">毛重kg</span><div class="rd-value">{{ viewData.grossWeight != null ? viewData.grossWeight : '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">皮重kg</span><div class="rd-value">{{ viewData.tareWeight != null ? viewData.tareWeight : '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">净重kg</span><div class="rd-value rd-amount">{{ viewData.netWeight != null ? viewData.netWeight : '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">偏差kg</span><div class="rd-value">{{ formatDeviation(viewData.judgeDeviation) }}</div></div>
              <div class="rd-item"><span class="rd-label">重量来源</span><div class="rd-value">{{ viewData.weightSource === '1' ? '自动秤' : '手工补录' }}</div></div>
              <div class="rd-item"><span class="rd-label">秤编号</span><div class="rd-value">{{ viewData.scaleNo || '-' }}</div></div>
            </div>
          </div>
        </section>
        <!-- 卡片3：判定与打印 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('vc2')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M22 11.08V12a10 10 0 1 1-5.93-9.14"/><polyline points="22 4 12 14.01 9 11.01"/></svg></span>判定与打印</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.vc2 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
          <div class="rd-card-body" v-show="!collapsedCards.vc2" style="display:block">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">状态</span><div class="rd-value"><span class="badge" :class="statusClass(viewData.status)"><span class="dot"></span>{{ statusMap[viewData.status] || viewData.status || '-' }}</span></div></div>
              <div class="rd-item"><span class="rd-label">判定结果</span><div class="rd-value"><el-tag :type="judgeTagType(viewData.judgeResult)" disable-transitions>{{ judgeMap[viewData.judgeResult] || '-' }}</el-tag></div></div>
              <div class="rd-item"><span class="rd-label">处置方式</span><div class="rd-value">{{ disposeMap[viewData.disposeType] || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">判定时间</span><div class="rd-value">{{ viewData.judgeTime ? parseTime(viewData.judgeTime) : '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">打印次数</span><div class="rd-value">{{ viewData.printCount != null ? viewData.printCount : '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">打印时间</span><div class="rd-value">{{ viewData.printTime ? parseTime(viewData.printTime) : '-' }}</div></div>
            </div>
          </div>
        </section>
        <!-- 卡片4：其他信息 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('vc3')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg></span>其他信息</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.vc3 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
          <div class="rd-card-body" v-show="!collapsedCards.vc3" style="display:block">
            <div class="rd-grid">
              <div class="rd-item rd-item--full"><span class="rd-label">标准快照</span><div class="rd-value"><span class="snapshot-text">{{ viewData.stdSnapshot || '-' }}</span></div></div>
              <div class="rd-item rd-item--full"><span class="rd-label">备注</span><div class="rd-value">{{ viewData.remark || '-' }}</div></div>
            </div>
          </div>
        </section>
        <!-- 卡片5：审核记录 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('vc4')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 11l3 3L22 4"/><path d="M21 12v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11"/></svg></span>审核记录</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.vc4 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
          <div class="rd-card-body" v-show="!collapsedCards.vc4" style="display:block" v-loading="auditLoading">
            <div class="rd-timeline" v-if="auditLogs.length">
              <div class="rd-timeline-item" v-for="log in auditLogs" :key="log.logId">
                <div class="rd-timeline-dot" :class="{ 'rd-timeline-dot--success': log.auditAction === 'APPROVE', 'rd-timeline-dot--error': log.auditAction === 'REJECT' }"></div>
                <div class="rd-timeline-content">
                  <div class="rd-timeline-header">
                    <span class="rd-timeline-title"><el-tag size="small" :type="auditActionType(log.auditAction)" effect="light" round disable-transitions>{{ auditActionLabel[log.auditAction] || log.auditAction }}</el-tag></span>
                    <span class="rd-timeline-time">{{ log.auditTime ? parseTime(log.auditTime) : '' }}</span>
                  </div>
                  <div class="rd-timeline-body">
                    <div class="rd-item"><span class="rd-label">操作人</span><div class="rd-value">{{ log.auditBy || '-' }}</div></div>
                  </div>
                  <div class="rd-timeline-comment" v-if="log.auditRemark"><strong>审核意见：</strong>{{ log.auditRemark }}</div>
                </div>
              </div>
            </div>
            <div class="rd-empty" v-else-if="!auditLoading">
              <svg class="rd-empty-icon" width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="9" cy="21" r="1"/><circle cx="20" cy="21" r="1"/><path d="M1 1h4l2.68 13.39a2 2 0 0 0 2 1.61h9.72a2 2 0 0 0 2-1.61L23 6H6"/></svg>
              <p class="rd-empty-text">暂无审核记录</p>
            </div>
          </div>
        </section>
      </div>
      <template #footer><el-button @click="viewOpen = false">关 闭</el-button></template>
    </el-dialog>

    <!-- 作废弹窗 -->
    <el-dialog v-model="voidOpen" title="卷作废" width="480px" append-to-body>
      <el-alert type="warning" :closable="false" show-icon style="margin-bottom: 14px" title="作废后该卷全链路禁打，如需重新称重请走作废重称流程，操作留痕可追溯。" />
      <el-form label-width="90px">
        <el-form-item label="卷码"><span>{{ voidForm.rollCode }}</span></el-form-item>
        <el-form-item label="作废原因" required><el-input v-model="voidForm.remark" type="textarea" :rows="3" placeholder="请输入作废原因（必填）" /></el-form-item>
      </el-form>
      <template #footer><el-button type="danger" :disabled="!voidForm.remark" @click="submitVoid">确认作废</el-button><el-button @click="voidOpen = false">取消</el-button></template>
    </el-dialog>

    <!-- 处置弹窗 -->
    <el-dialog v-model="disposeOpen" title="不合格处置" width="480px" append-to-body>
      <el-form label-width="90px">
        <el-form-item label="卷码"><span>{{ disposeForm.rollCode }}</span></el-form-item>
        <el-form-item label="判定结果"><el-tag :type="judgeTagType(disposeForm.judgeResult)">{{ judgeMap[disposeForm.judgeResult] }}</el-tag></el-form-item>
        <el-form-item label="处置方式" required>
          <el-radio-group v-model="disposeForm.disposeType">
            <el-radio value="5" v-if="disposeForm.judgeResult === '2'">复检通过</el-radio>
            <el-radio value="2" v-if="disposeForm.judgeResult === '2'">让步接收</el-radio>
            <el-radio value="3">返工</el-radio>
            <el-radio value="4">报废</el-radio>
          </el-radio-group>
        </el-form-item>
        <el-form-item label="备注"><el-input v-model="disposeForm.remark" type="textarea" :rows="2" placeholder="处置说明（选填）" /></el-form-item>
      </el-form>
      <el-alert v-if="['2','5'].includes(disposeForm.disposeType)" type="success" :closable="false" show-icon title="让步接收/复检通过后该卷恢复打印授权资格。" />
      <el-alert v-else-if="disposeForm.disposeType" type="warning" :closable="false" show-icon title="返工/报废后该卷锁死，全链路禁打。" />
      <template #footer><el-button type="primary" :disabled="!disposeForm.disposeType" @click="submitDispose">确认处置</el-button><el-button @click="disposeOpen = false">取消</el-button></template>
    </el-dialog>

    <!-- 业务操作说明对话框 -->
    <el-dialog v-model="showStatusHelp" title="卷明细管理业务操作说明" width="820px" append-to-body>
      <div class="status-help-content">
        <h4>一、卷状态流转图</h4>
        <div class="status-flow">
          <div class="flow-item"><el-tag type="info">待称重</el-tag><el-icon class="flow-arrow"><ArrowRight /></el-icon></div>
          <div class="flow-item"><el-tag type="primary">已称重</el-tag><el-icon class="flow-arrow"><ArrowRight /></el-icon></div>
          <div class="flow-item"><el-tag type="warning">已判定</el-tag><el-icon class="flow-arrow"><ArrowRight /></el-icon></div>
          <div class="flow-item"><el-tag type="success">已打印</el-tag><el-icon class="flow-arrow"><ArrowRight /></el-icon></div>
          <div class="flow-item"><el-tag type="success">已入库</el-tag><el-icon class="flow-arrow"><ArrowRight /></el-icon></div>
          <div class="flow-item"><el-tag type="success">已付货</el-tag><el-icon class="flow-arrow"><ArrowRight /></el-icon></div>
          <div class="flow-item"><el-tag type="success">已结算</el-tag></div>
        </div>
        <p class="flow-note">任意入库前环节可作废，作废后该卷全链路禁打。</p>

        <h4>二、判定结果说明</h4>
        <el-descriptions :column="1" border>
          <el-descriptions-item label="待判">已称重但尚未出具判定结果</el-descriptions-item>
          <el-descriptions-item label="合格">净重偏差在内控标准范围内，正常打印合格证</el-descriptions-item>
          <el-descriptions-item label="超内控在国标内">偏差超出内控标准但仍满足国标，黄牌提示，可正常放行打印</el-descriptions-item>
          <el-descriptions-item label="不合格">偏差超出国标，该卷全链路禁打，必须完成处置（返工/报废/让步接收/复检）</el-descriptions-item>
        </el-descriptions>

        <h4>三、重点业务规则</h4>
        <div class="highlight-card">
          <p>• <strong>一卷一码：</strong>合格证一卷一码，不合格全链路禁打</p>
          <p>• <strong>补打授权：</strong>补打将重新签发一次性授权号（5分钟内有效），操作留痕</p>
          <p>• <strong>作废管理：</strong>作废需填写原因，如需重新称重请走作废重称流程</p>
          <p>• <strong>处置闭环：</strong>返工/报废后卷锁死禁打；让步接收/复检通过后恢复打印授权资格</p>
          <p>• <strong>工位大屏：</strong>称重现场数据实时展示，可通过"工位大屏"入口查看</p>
        </div>
      </div>
      <template #footer>
        <el-button type="primary" @click="showStatusHelp = false">我知道了</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup name="Roll">
import { listRoll, getRoll, reprintRoll, voidRoll, disposeRoll, listRollAudit } from "@/api/mms/roll";
import { useColumnResize } from '@/composables/useColumnResize'
import { useDetailCard } from '@/composables/useDetailCard'
import { Search, Filter, ArrowDown, ArrowRight, WarningFilled } from '@element-plus/icons-vue'

const { proxy } = getCurrentInstance();

const rollList = ref([]);
const loading = ref(true);
const showSearch = ref(true);
const showAdvanced = ref(false);
const showStatusHelp = ref(false);
const total = ref(0);
const dateRange = ref([]);
const viewOpen = ref(false);
const voidOpen = ref(false);
const disposeOpen = ref(false);
const viewData = ref(null);
const auditLogs = ref([]);
const auditLoading = ref(false);

// 详情弹窗卡片折叠（vc0~vc4 = 查看弹窗卡片）
const { collapsedCards, toggleCard } = useDetailCard(["vc0", "vc1", "vc2", "vc3", "vc4"])

const judgeMap = { '0': '待判', '1': '合格', '2': '超内控在国标内', '3': '不合格' };
const statusMap = { '0': '待称重', '1': '已称重', '2': '已判定', '3': '已打印', '4': '已入库', '5': '已付货', '6': '已结算', '9': '作废' };
const printMap = { '0': '未授权', '1': '已授权', '2': '已打印', '3': '补打', '4': '已作废' };
const disposeMap = { '2': '让步接收', '3': '返工', '4': '报废', '5': '复检通过' };

// 状态页签
const activeStatusTab = ref('all');
const statusCounts = ref({ all: 0 });
const statusTabList = Object.entries(statusMap).map(([value, label]) => ({ value, label }));

// 列宽拖拽持久化（localStorage + 后端 tableConfig，管理员改动全局生效）
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('mms_roll_index');

// 列显隐配置（配合 right-toolbar 的显隐列按钮，状态持久化）
const defaultColumns = {
  rollCode: { label: '卷码', visible: true },
  workOrderNo: { label: '工单编号', visible: true },
  machineNo: { label: '机台', visible: true },
  shiftNo: { label: '班次', visible: true },
  grossWeight: { label: '毛重kg', visible: true },
  tareWeight: { label: '皮重kg', visible: true },
  netWeight: { label: '净重kg', visible: true },
  judgeDeviation: { label: '偏差kg', visible: true },
  judgeResult: { label: '判定结果', visible: true },
  disposeType: { label: '处置', visible: true },
  printStatus: { label: '打印状态', visible: true },
  status: { label: '状态', visible: true },
  weighedTime: { label: '称重时间', visible: true }
};
function loadColumnVisibility() {
  try {
    const saved = localStorage.getItem('mms_roll_columns');
    if (saved) {
      const parsed = JSON.parse(saved);
      const result = {};
      Object.keys(defaultColumns).forEach(key => {
        result[key] = { label: defaultColumns[key].label, visible: parsed[key] !== undefined ? parsed[key] : defaultColumns[key].visible };
      });
      return result;
    }
  } catch (e) {}
  return { ...defaultColumns }
}
const columns = ref(loadColumnVisibility());

/** 序号列：跨页连续编号 */
function indexMethod(index) {
  return (queryParams.value.pageNum - 1) * queryParams.value.pageSize + index + 1;
}

const data = reactive({
  queryParams: { pageNum: 1, pageSize: 10, rollCode: null, workOrderNo: null, machineNo: null, judgeResult: null, status: null },
  voidForm: { id: null, rollCode: '', remark: '' },
  disposeForm: { id: null, rollCode: '', judgeResult: null, disposeType: null, remark: '' }
});
const { queryParams, voidForm, disposeForm } = toRefs(data);

const activeFilterCount = computed(() => {
  let count = 0;
  if (queryParams.value.rollCode) count++;
  if (queryParams.value.workOrderNo) count++;
  if (queryParams.value.machineNo) count++;
  if (queryParams.value.judgeResult) count++;
  if (queryParams.value.status) count++;
  if (dateRange.value && dateRange.value.length > 0) count++;
  return count;
});

/** 查询卷明细列表 */
function getList() {
  loading.value = true;
  const params = { ...queryParams.value };
  if (dateRange.value && dateRange.value.length === 2) {
    params.params = { beginTime: dateRange.value[0], endTime: dateRange.value[1] };
  }
  listRoll(params).then(response => {
    rollList.value = response.rows;
    total.value = response.total;
    loading.value = false;
    applySavedWidths();
    loadStatusCounts();
  });
}

function handleQuery() {
  queryParams.value.pageNum = 1;
  getList();
}

/** 导出卷明细（按当前筛选条件） */
function handleExport() {
  const params = { ...queryParams.value };
  if (dateRange.value && dateRange.value.length === 2) {
    params.params = { beginTime: dateRange.value[0], endTime: dateRange.value[1] };
  }
  proxy.download('mms/roll/export', params, `roll_${new Date().getTime()}.xlsx`);
}

function resetQuery() {
  dateRange.value = [];
  queryParams.value.rollCode = null;
  queryParams.value.workOrderNo = null;
  queryParams.value.machineNo = null;
  queryParams.value.judgeResult = null;
  queryParams.value.status = null;
  handleQuery();
}

function handleStatusTabClick(status) {
  activeStatusTab.value = status;
  queryParams.value.status = status === 'all' ? null : status;
  handleQuery();
}

/** 基于当前筛选条件（剔除状态与分页）统计各状态数量，与列表筛选保持一致 */
function loadStatusCounts() {
  const params = { ...queryParams.value, pageNum: 1, pageSize: 9999, status: null };
  if (dateRange.value && dateRange.value.length === 2) {
    params.params = { beginTime: dateRange.value[0], endTime: dateRange.value[1] };
  }
  listRoll(params).then(response => {
    const counts = { all: 0 };
    (response.rows || []).forEach(r => {
      if (counts[r.status] === undefined) counts[r.status] = 0;
      counts[r.status]++;
      counts.all++;
    });
    statusCounts.value = counts;
  }).catch(() => { statusCounts.value = { all: 0 } });
}

function statusTabClass(value) {
  const map = { '0': 'tab-draft', '1': 'tab-audit', '2': 'tab-partial', '3': 'tab-approved', '4': 'tab-done', '5': 'tab-done', '6': 'tab-done', '9': 'tab-void' };
  return map[value] || '';
}

function deviationClass(row) {
  if (row.judgeResult === '1') return 'text-success';
  if (row.judgeResult === '2') return 'text-warning';
  if (row.judgeResult === '3') return 'text-danger';
  return '';
}

function formatDeviation(val) {
  if (val === null || val === undefined || val === '') return '—';
  const num = Number(val);
  return (num > 0 ? '+' : '') + num.toFixed(3);
}

function judgeTagType(result) {
  return { '1': 'success', '2': 'warning', '3': 'danger' }[result] || 'info';
}

function printTagType(status) {
  return { '2': 'success', '3': 'primary' }[status] || 'info';
}

function statusClass(status) {
  return { '0': 'amber', '1': 'blue', '2': 'violet', '3': 'green', '4': 'green', '5': 'green', '6': 'green', '9': 'red' }[status] || 'gray';
}

/** 合格/已放行且已打印过 → 可补打 */
function canReprint(row) {
  return ['2', '3'].includes(row.printStatus) && row.status !== '9' && row.disposeType !== '4';
}

/** 未入库且未作废 → 可作废 */
function canVoid(row) {
  return !['4', '9'].includes(row.status);
}

/** 超内控在国标内/不合格且未处置 → 需处置 */
function needDispose(row) {
  return ['2', '3'].includes(row.judgeResult) && !row.disposeType;
}

function handleView(row) {
  getRoll(row.rollCode).then(response => {
    viewData.value = response.data;
    viewOpen.value = true;
    loadAuditLogs(response.data);
  });
}

/** 进入详情抽屉时加载改选审计记录 */
function loadAuditLogs(data) {
  auditLogs.value = [];
  if (data && data.workOrderId) {
    auditLoading.value = true;
    listRollAudit(data.workOrderId).then(response => {
      auditLogs.value = response.data || [];
    }).finally(() => {
      auditLoading.value = false;
    });
  }
}

function auditActionType(action) {
  return { 'APPROVE': 'success', 'REJECT': 'danger' }[action] || 'primary';
}

const auditActionLabel = { 'APPROVE': '审核通过', 'REJECT': '审核驳回' };

function handleReprint(row) {
  proxy.$modal.confirm(`确认为卷【${row.rollCode}】补打合格证？将重新签发一次性授权号（5分钟内有效）`).then(() => {
    return reprintRoll(row.rollCode);
  }).then(response => {
    proxy.$modal.msgSuccess("补打授权已签发，打印机将重新打印");
    getList();
  }).catch(() => {});
}

function handleVoid(row) {
  voidForm.value = { id: row.id, rollCode: row.rollCode, remark: '' };
  voidOpen.value = true;
}

function submitVoid() {
  voidRoll(voidForm.value).then(() => {
    proxy.$modal.msgSuccess("作废成功");
    voidOpen.value = false;
    getList();
  });
}

function handleDispose(row) {
  disposeForm.value = { id: row.id, rollCode: row.rollCode, judgeResult: row.judgeResult, disposeType: null, remark: '' };
  disposeOpen.value = true;
}

function submitDispose() {
  disposeRoll(disposeForm.value).then(() => {
    proxy.$modal.msgSuccess("处置成功");
    disposeOpen.value = false;
    getList();
  });
}

getList();
</script>

<style scoped>
.text-success { color: #67c23a; }
.text-warning { color: #e6a23c; }
.text-danger { color: #f56c6c; }
.text-muted { color: #999; }
.snapshot-text { font-family: monospace; font-size: 12px; color: #606266; word-break: break-all; }

/* 业务操作说明弹窗 */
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
.status-help-content .flow-note {
  margin: 4px 0 0;
  font-size: 13px;
  color: #909399;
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
</style>
