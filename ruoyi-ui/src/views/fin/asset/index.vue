<template>
  <div class="app-container fin-asset-page">
    <!-- ===== Filter Card ===== -->
    <div class="surface filter-card" v-show="showSearch">
      <div class="filter-head">
        <div class="filter-title"><span class="glyph"></span> 筛选条件</div>
      </div>
      <div class="filter-bar">
        <div class="field">
          <label>资产名称</label>
          <div class="control">
            <el-input v-model="queryParams.assetName" placeholder="请输入" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <label>资产分类</label>
          <div class="control is-select">
            <el-select v-model="queryParams.category" placeholder="全部" clearable @change="handleQuery">
              <el-option label="房屋建筑物" value="1" />
              <el-option label="机器设备" value="2" />
              <el-option label="运输工具" value="3" />
              <el-option label="电子设备" value="4" />
              <el-option label="办公家具" value="5" />
              <el-option label="其他" value="9" />
            </el-select>
          </div>
        </div>
        <div class="field">
          <label>资产状态</label>
          <div class="control is-select">
            <el-select v-model="queryParams.status" placeholder="全部" clearable @change="handleQuery">
              <el-option label="在用" value="0" />
              <el-option label="闲置" value="1" />
              <el-option label="维修中" value="2" />
              <el-option label="报废" value="3" />
              <el-option label="处置" value="4" />
            </el-select>
          </div>
        </div>
        <div class="field">
          <label>使用人</label>
          <div class="control">
            <el-input v-model="queryParams.keeper" placeholder="请输入" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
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
      <div class="toolbar">
        <div class="left">
          <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['fin:asset:add']">新增</el-button>
          <button type="button" class="btn-soft is-outline" :disabled="singleSelection === null" @click="handleUpdate" v-hasPermi="['fin:asset:edit']">
            <el-icon><Edit /></el-icon> 修改
          </button>
          <button type="button" class="btn-soft is-danger-outline" :disabled="selection.length === 0" @click="handleDelete" v-hasPermi="['fin:asset:remove']">
            <el-icon><Delete /></el-icon> 删除
          </button>
          <div class="toolbar-divider"></div>
          <button type="button" class="btn-soft is-outline" @click="handleExport" v-hasPermi="['fin:asset:export']">
            <el-icon><Download /></el-icon> 导出
          </button>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="fin_asset_columns" />
        </div>
      </div>

      <div class="table-wrap">
        <el-table ref="tableRef" v-loading="loading" :data="assetList" border @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd" class="app-table">
          <el-table-column type="selection" width="55" align="center" />
          <el-table-column type="index" label="序号" width="85" align="center" />
          <el-table-column label="资产编号" prop="assetCode" key="assetCode" :width="colWidth('assetCode', 150)" resizable align="center" show-overflow-tooltip v-if="columns.assetCode.visible">
            <template #default="scope"><span class="col-mono">{{ scope.row.assetCode }}</span></template>
          </el-table-column>
          <el-table-column label="资产名称" prop="assetName" key="assetName" :min-width="colWidth('assetName', 180)" resizable align="center" show-overflow-tooltip v-if="columns.assetName.visible" />
          <el-table-column label="资产分类" prop="category" key="category" :width="colWidth('category', 120)" resizable align="center" v-if="columns.category.visible">
            <template #default="scope">
              <span class="badge" :class="categoryBadgeClass(scope.row.category)">{{ categoryLabel(scope.row.category) }}</span>
            </template>
          </el-table-column>
          <el-table-column label="规格型号" prop="specModel" key="specModel" :width="colWidth('specModel', 140)" resizable align="center" show-overflow-tooltip v-if="columns.specModel.visible">
            <template #default="scope">{{ scope.row.specModel || '-' }}</template>
          </el-table-column>
          <el-table-column label="购置日期" prop="purchaseDate" key="purchaseDate" :width="colWidth('purchaseDate', 120)" resizable align="center" v-if="columns.purchaseDate.visible">
            <template #default="scope">{{ (scope.row.purchaseDate || '').slice(0, 10) || '-' }}</template>
          </el-table-column>
          <el-table-column label="资产原值" prop="originalValue" key="originalValue" :width="colWidth('originalValue', 130)" resizable align="center" class-name="col-num" v-if="columns.originalValue.visible">
            <template #default="scope"><span class="rd-amount">￥{{ formatAmount(scope.row.originalValue) }}</span></template>
          </el-table-column>
          <el-table-column label="月折旧额" prop="monthlyDep" key="monthlyDep" :width="colWidth('monthlyDep', 120)" resizable align="center" class-name="col-num" v-if="columns.monthlyDep.visible">
            <template #default="scope"><span class="rd-amount">￥{{ formatAmount(scope.row.monthlyDep) }}</span></template>
          </el-table-column>
          <el-table-column label="累计折旧" prop="accumulatedDep" key="accumulatedDep" :width="colWidth('accumulatedDep', 130)" resizable align="center" class-name="col-num" v-if="columns.accumulatedDep.visible">
            <template #default="scope"><span class="rd-amount">￥{{ formatAmount(scope.row.accumulatedDep) }}</span></template>
          </el-table-column>
          <el-table-column label="资产净值" prop="netValue" key="netValue" :width="colWidth('netValue', 130)" resizable align="center" class-name="col-num" v-if="columns.netValue.visible">
            <template #default="scope"><span class="rd-amount">￥{{ formatAmount(scope.row.netValue) }}</span></template>
          </el-table-column>
          <el-table-column label="使用部门" prop="useDept" key="useDept" :width="colWidth('useDept', 120)" resizable align="center" show-overflow-tooltip v-if="columns.useDept.visible">
            <template #default="scope">{{ scope.row.useDept || '-' }}</template>
          </el-table-column>
          <el-table-column label="使用人" prop="keeper" key="keeper" :width="colWidth('keeper', 100)" resizable align="center" v-if="columns.keeper.visible">
            <template #default="scope">{{ scope.row.keeper || '-' }}</template>
          </el-table-column>
          <el-table-column label="状态" prop="status" key="status" :width="colWidth('status', 110)" resizable align="center" v-if="columns.status.visible">
            <template #default="scope">
              <span class="badge" :class="statusBadgeClass(scope.row.status)">
                <span class="dot"></span>{{ statusLabel(scope.row.status) }}
              </span>
            </template>
          </el-table-column>
          <el-table-column label="操作" width="140" align="center" fixed="right" class-name="col-action">
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="primary" icon="View" @click="handleView(scope.row)">详情</el-button>
                <el-button link type="primary" icon="Edit" @click="handleUpdate(scope.row)" v-hasPermi="['fin:asset:edit']">修改</el-button>
                <el-button link type="danger" icon="Delete" @click="handleDeleteRow(scope.row)" v-hasPermi="['fin:asset:remove']">删除</el-button>
              </div>
            </template>
          </el-table-column>
        </el-table>
      </div>

      <pagination v-show="total > 0" :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
    </div>

    <!-- ===== 新增/修改弹窗 ===== -->
    <el-dialog v-model="open" width="900px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="7" width="20" height="14" rx="2"/><path d="M16 21V5a2 2 0 0 0-2-2h-4a2 2 0 0 0-2 2v16"/></svg>
          </div>
          <span class="rd-detail-header-title">{{ dialogTitle }}</span>
        </div>
      </template>
      <el-form ref="assetFormRef" :model="form" :rules="rules" label-width="120px">
        <section class="rd-card">
          <div class="rd-card-header"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="7" width="20" height="14" rx="2"/><path d="M16 21V5a2 2 0 0 0-2-2h-4a2 2 0 0 0-2 2v16"/></svg></span>基本信息</div></div>
          <div class="rd-card-body" style="display:block">
            <el-row :gutter="20">
              <el-col :span="12">
                <el-form-item label="资产名称" prop="assetName">
                  <el-input v-model="form.assetName" placeholder="请输入资产名称" clearable />
                </el-form-item>
              </el-col>
              <el-col :span="12">
                <el-form-item label="资产编号" prop="assetCode">
                  <el-input v-model="form.assetCode" placeholder="留空自动生成" clearable />
                </el-form-item>
              </el-col>
              <el-col :span="12">
                <el-form-item label="资产分类" prop="category">
                  <el-select v-model="form.category" placeholder="请选择" style="width: 100%">
                    <el-option label="房屋建筑物" value="1" />
                    <el-option label="机器设备" value="2" />
                    <el-option label="运输工具" value="3" />
                    <el-option label="电子设备" value="4" />
                    <el-option label="办公家具" value="5" />
                    <el-option label="其他" value="9" />
                  </el-select>
                </el-form-item>
              </el-col>
              <el-col :span="12">
                <el-form-item label="规格型号" prop="specModel">
                  <el-input v-model="form.specModel" placeholder="请输入规格型号" clearable />
                </el-form-item>
              </el-col>
              <el-col :span="12">
                <el-form-item label="资产来源" prop="source">
                  <el-select v-model="form.source" placeholder="请选择" style="width: 100%">
                    <el-option label="购入" value="1" />
                    <el-option label="自建" value="2" />
                    <el-option label="调入" value="3" />
                    <el-option label="投资转入" value="4" />
                    <el-option label="其他" value="9" />
                  </el-select>
                </el-form-item>
              </el-col>
              <el-col :span="12">
                <el-form-item label="购置日期" prop="purchaseDate">
                  <el-date-picker v-model="form.purchaseDate" type="date" value-format="YYYY-MM-DD" placeholder="请选择" style="width: 100%" />
                </el-form-item>
              </el-col>
            </el-row>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="12" y1="1" x2="12" y2="23"/><path d="M17 5H9.5a3.5 3.5 0 0 0 0 7h5a3.5 3.5 0 0 1 0 7H6"/></svg></span>价值与折旧</div></div>
          <div class="rd-card-body" style="display:block">
            <el-row :gutter="20">
              <el-col :span="12">
                <el-form-item label="资产原值" prop="originalValue">
                  <el-input-number v-model="form.originalValue" :min="0" :precision="2" style="width: 100%" />
                </el-form-item>
              </el-col>
              <el-col :span="12">
                <el-form-item label="预计残值率(%)" prop="salvageRate">
                  <el-input-number v-model="form.salvageRate" :min="0" :max="100" :precision="2" style="width: 100%" />
                </el-form-item>
              </el-col>
              <el-col :span="12">
                <el-form-item label="使用年限(年)" prop="usefulLife">
                  <el-input-number v-model="form.usefulLife" :min="1" :max="100" style="width: 100%" />
                </el-form-item>
              </el-col>
              <el-col :span="12">
                <el-form-item label="折旧方法" prop="depMethod">
                  <el-select v-model="form.depMethod" placeholder="请选择" style="width: 100%">
                    <el-option label="年限平均法" value="1" />
                    <el-option label="工作量法" value="2" />
                    <el-option label="双倍余额递减法" value="3" />
                    <el-option label="年数总和法" value="4" />
                  </el-select>
                </el-form-item>
              </el-col>
              <el-col :span="12">
                <el-form-item label="开始折旧日期" prop="depStartDate">
                  <el-date-picker v-model="form.depStartDate" type="date" value-format="YYYY-MM-DD" placeholder="请选择" style="width: 100%" />
                </el-form-item>
              </el-col>
              <el-col :span="12">
                <el-form-item label="累计折旧" prop="accumulatedDep">
                  <el-input-number v-model="form.accumulatedDep" :min="0" :precision="2" style="width: 100%" />
                </el-form-item>
              </el-col>
            </el-row>
            <div class="dep-hint">月折旧额与资产净值由系统按「原值 × (1 − 残值率) ÷ 年限 ÷ 12」与「原值 − 累计折旧」自动计算</div>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 10c0 7-9 13-9 13s-9-6-9-13a9 9 0 0 1 18 0z"/><circle cx="12" cy="10" r="3"/></svg></span>使用与存放</div></div>
          <div class="rd-card-body" style="display:block">
            <el-row :gutter="20">
              <el-col :span="12">
                <el-form-item label="使用部门" prop="useDept">
                  <el-input v-model="form.useDept" placeholder="请输入使用部门" clearable />
                </el-form-item>
              </el-col>
              <el-col :span="12">
                <el-form-item label="使用人" prop="keeper">
                  <el-input v-model="form.keeper" placeholder="请输入使用人/保管人" clearable />
                </el-form-item>
              </el-col>
              <el-col :span="12">
                <el-form-item label="存放地点" prop="location">
                  <el-input v-model="form.location" placeholder="请输入存放地点" clearable />
                </el-form-item>
              </el-col>
              <el-col :span="12">
                <el-form-item label="发票号" prop="invoiceNo">
                  <el-input v-model="form.invoiceNo" placeholder="请输入发票号" clearable />
                </el-form-item>
              </el-col>
              <el-col :span="12">
                <el-form-item label="资产状态" prop="status">
                  <el-radio-group v-model="form.status">
                    <el-radio value="0">在用</el-radio>
                    <el-radio value="1">闲置</el-radio>
                    <el-radio value="2">维修中</el-radio>
                    <el-radio value="3">报废</el-radio>
                    <el-radio value="4">处置</el-radio>
                  </el-radio-group>
                </el-form-item>
              </el-col>
            </el-row>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"/></svg></span>其他信息</div></div>
          <div class="rd-card-body" style="display:block">
            <el-row :gutter="20">
              <el-col :span="24">
                <el-form-item label="备注" prop="remark">
                  <el-input v-model="form.remark" type="textarea" :autosize="{ minRows: 3, maxRows: 6 }" placeholder="请输入备注" />
                </el-form-item>
              </el-col>
            </el-row>
          </div>
        </section>
      </el-form>
      <template #footer>
        <el-button type="primary" @click="submitForm">确 定</el-button>
        <el-button @click="open = false">取 消</el-button>
      </template>
    </el-dialog>

    <!-- ===== 查看详情弹窗（独立只读） ===== -->
    <el-dialog v-model="viewOpen" width="900px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"/><circle cx="12" cy="12" r="3"/></svg></div>
          <span class="rd-detail-header-title">固定资产详情</span>
          <div class="rd-detail-header-sub" v-if="viewData.assetCode">
            <div class="rd-detail-header-divider"></div>
            <span class="rd-detail-header-no">编号：{{ viewData.assetCode }}</span>
          </div>
        </div>
      </template>
      <div class="rd-page">
        <section class="rd-card">
          <div class="rd-card-header">
            <div class="rd-card-title">
              <span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="7" width="20" height="14" rx="2"/><path d="M16 21V5a2 2 0 0 0-2-2h-4a2 2 0 0 0-2 2v16"/></svg></span>基本信息
            </div>
          </div>
          <div class="rd-card-body">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">资产编号</span><div class="rd-value col-mono">{{ viewData.assetCode || '暂无' }}</div></div>
              <div class="rd-item"><span class="rd-label">资产名称</span><div class="rd-value">{{ viewData.assetName || '暂无' }}</div></div>
              <div class="rd-item"><span class="rd-label">资产分类</span><div class="rd-value"><span class="badge" :class="categoryBadgeClass(viewData.category)">{{ categoryLabel(viewData.category) }}</span></div></div>
              <div class="rd-item"><span class="rd-label">规格型号</span><div class="rd-value">{{ viewData.specModel || '暂无' }}</div></div>
              <div class="rd-item"><span class="rd-label">资产来源</span><div class="rd-value">{{ sourceLabel(viewData.source) }}</div></div>
              <div class="rd-item"><span class="rd-label">购置日期</span><div class="rd-value">{{ (viewData.purchaseDate || '').slice(0, 10) || '暂无' }}</div></div>
            </div>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header">
            <div class="rd-card-title">
              <span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="12" y1="1" x2="12" y2="23"/><path d="M17 5H9.5a3.5 3.5 0 0 0 0 7h5a3.5 3.5 0 0 1 0 7H6"/></svg></span>价值与折旧
            </div>
          </div>
          <div class="rd-card-body">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">资产原值</span><div class="rd-value rd-amount">￥{{ formatAmount(viewData.originalValue) }}</div></div>
              <div class="rd-item"><span class="rd-label">预计残值率</span><div class="rd-value">{{ viewData.salvageRate != null ? viewData.salvageRate + '%' : '暂无' }}</div></div>
              <div class="rd-item"><span class="rd-label">使用年限</span><div class="rd-value">{{ viewData.usefulLife ? viewData.usefulLife + ' 年' : '暂无' }}</div></div>
              <div class="rd-item"><span class="rd-label">折旧方法</span><div class="rd-value">{{ depMethodLabel(viewData.depMethod) }}</div></div>
              <div class="rd-item"><span class="rd-label">开始折旧日期</span><div class="rd-value">{{ (viewData.depStartDate || '').slice(0, 10) || '暂无' }}</div></div>
              <div class="rd-item"><span class="rd-label">月折旧额</span><div class="rd-value rd-amount">￥{{ formatAmount(viewData.monthlyDep) }}</div></div>
              <div class="rd-item"><span class="rd-label">累计折旧</span><div class="rd-value rd-amount">￥{{ formatAmount(viewData.accumulatedDep) }}</div></div>
              <div class="rd-item"><span class="rd-label">资产净值</span><div class="rd-value rd-amount">￥{{ formatAmount(viewData.netValue) }}</div></div>
            </div>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header">
            <div class="rd-card-title">
              <span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 10c0 7-9 13-9 13s-9-6-9-13a9 9 0 0 1 18 0z"/><circle cx="12" cy="10" r="3"/></svg></span>使用与存放
            </div>
          </div>
          <div class="rd-card-body">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">使用部门</span><div class="rd-value">{{ viewData.useDept || '暂无' }}</div></div>
              <div class="rd-item"><span class="rd-label">使用人</span><div class="rd-value">{{ viewData.keeper || '暂无' }}</div></div>
              <div class="rd-item"><span class="rd-label">存放地点</span><div class="rd-value">{{ viewData.location || '暂无' }}</div></div>
              <div class="rd-item"><span class="rd-label">发票号</span><div class="rd-value">{{ viewData.invoiceNo || '暂无' }}</div></div>
              <div class="rd-item"><span class="rd-label">资产状态</span><div class="rd-value"><span class="badge" :class="statusBadgeClass(viewData.status)"><span class="dot"></span>{{ statusLabel(viewData.status) }}</span></div></div>
            </div>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header">
            <div class="rd-card-title">
              <span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"/></svg></span>其他信息
            </div>
          </div>
          <div class="rd-card-body">
            <div class="rd-grid">
              <div class="rd-item rd-item--full"><span class="rd-label">备注</span><div class="rd-value">{{ viewData.remark || '暂无' }}</div></div>
            </div>
          </div>
        </section>
      </div>
      <template #footer>
        <el-button @click="viewOpen = false">关 闭</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup name="FinAsset">
import { listAsset, addAsset, updateAsset, delAsset } from '@/api/fin/asset'
import { useColumnResize } from '@/composables/useColumnResize'

const { proxy } = getCurrentInstance()
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('fin_asset_index')

const loading = ref(false)
const showSearch = ref(true)
const open = ref(false)
const viewOpen = ref(false)
const viewData = ref({})
const assetList = ref([])
const total = ref(0)
const selection = ref([])
const singleSelection = ref(null)
const editingId = ref(null)

const form = reactive({})
const rules = {
  assetName: [{ required: true, message: '资产名称不能为空', trigger: 'blur' }],
  category: [{ required: true, message: '资产分类不能为空', trigger: 'change' }],
  originalValue: [{ required: true, message: '资产原值不能为空', trigger: 'blur' }]
}
const queryParams = ref({ pageNum: 1, pageSize: 20, assetName: undefined, category: undefined, status: undefined, keeper: undefined })

const dialogTitle = computed(() => (editingId.value ? '修改固定资产' : '新增固定资产'))

// 列显隐配置 - 从 localStorage 恢复保存的设置
const defaultColumns = {
  assetCode: { label: '资产编号', visible: true },
  assetName: { label: '资产名称', visible: true },
  category: { label: '资产分类', visible: true },
  specModel: { label: '规格型号', visible: true },
  purchaseDate: { label: '购置日期', visible: true },
  originalValue: { label: '资产原值', visible: true },
  monthlyDep: { label: '月折旧额', visible: true },
  accumulatedDep: { label: '累计折旧', visible: false },
  netValue: { label: '资产净值', visible: true },
  useDept: { label: '使用部门', visible: true },
  keeper: { label: '使用人', visible: true },
  status: { label: '状态', visible: true }
}

function loadColumnVisibility() {
  try {
    const saved = localStorage.getItem('fin_asset_columns')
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

const activeFilterCount = computed(() => {
  let count = 0
  if (queryParams.value.assetName) count++
  if (queryParams.value.category) count++
  if (queryParams.value.status) count++
  if (queryParams.value.keeper) count++
  return count
})

function formatAmount(v) {
  return Number(v || 0).toLocaleString('zh-CN', { minimumFractionDigits: 2, maximumFractionDigits: 2 })
}

function categoryLabel(c) {
  return { '1': '房屋建筑物', '2': '机器设备', '3': '运输工具', '4': '电子设备', '5': '办公家具', '9': '其他' }[c] || '暂无'
}

function categoryBadgeClass(c) {
  return { '1': 'violet', '2': 'blue', '3': 'amber', '4': 'green', '5': 'gray', '9': 'gray' }[c] || 'gray'
}

function statusLabel(s) {
  return { '0': '在用', '1': '闲置', '2': '维修中', '3': '报废', '4': '处置' }[s] || '暂无'
}

function statusBadgeClass(s) {
  return { '0': 'green', '1': 'gray', '2': 'amber', '3': 'red', '4': 'violet' }[s] || 'gray'
}

function sourceLabel(s) {
  return { '1': '购入', '2': '自建', '3': '调入', '4': '投资转入', '9': '其他' }[s] || '暂无'
}

function depMethodLabel(m) {
  return { '1': '年限平均法', '2': '工作量法', '3': '双倍余额递减法', '4': '年数总和法' }[m] || '暂无'
}

function getList() {
  loading.value = true
  listAsset(queryParams.value).then(res => {
    assetList.value = res.rows || []
    total.value = res.total || 0
    loading.value = false
    applySavedWidths()
  })
}

function handleQuery() { queryParams.value.pageNum = 1; getList() }

function resetQuery() {
  queryParams.value = { pageNum: 1, pageSize: 20, assetName: undefined, category: undefined, status: undefined, keeper: undefined }
  getList()
}

function handleSelectionChange(rows) { selection.value = rows }

function handleView(row) {
  viewData.value = row
  viewOpen.value = true
}

function handleAdd() {
  editingId.value = null
  form.assetId = undefined
  form.assetName = undefined
  form.assetCode = undefined
  form.category = '2'
  form.specModel = undefined
  form.source = '1'
  form.purchaseDate = undefined
  form.originalValue = 0
  form.salvageRate = 5
  form.usefulLife = 5
  form.depMethod = '1'
  form.depStartDate = undefined
  form.accumulatedDep = 0
  form.useDept = undefined
  form.keeper = undefined
  form.location = undefined
  form.invoiceNo = undefined
  form.status = '0'
  form.remark = undefined
  open.value = true
}

function handleUpdate(row) {
  const target = row || singleSelection.value
  if (!target) {
    proxy.$modal.msgWarning('请先选择要修改的固定资产')
    return
  }
  editingId.value = target.assetId
  Object.assign(form, target)
  open.value = true
}

function submitForm() {
  proxy.$refs['assetFormRef'].validate(valid => {
    if (!valid) return
    const req = editingId.value ? updateAsset : addAsset
    req(form).then(() => {
      proxy.$modal.msgSuccess(editingId.value ? '修改成功' : '新增成功')
      open.value = false
      getList()
    })
  })
}

function handleDelete() {
  const ids = selection.value.map(r => r.assetId)
  proxy.$modal.confirm(`是否确认删除选中的 ${ids.length} 项固定资产？`).then(() => {
    return delAsset(ids)
  }).then(() => {
    proxy.$modal.msgSuccess('删除成功')
    getList()
  }).catch(() => {})
}

function handleDeleteRow(row) {
  proxy.$modal.confirm(`是否确认删除固定资产「${row.assetName}」？`).then(() => {
    return delAsset([row.assetId])
  }).then(() => {
    proxy.$modal.msgSuccess('删除成功')
    getList()
  }).catch(() => {})
}

function handleExport() {
  proxy.download('/fin/asset/export', { ...queryParams.value }, `固定资产台账_${new Date().getTime()}.xlsx`)
}

getList()
</script>

<style scoped>
/* ===== Design Tokens ===== */
.fin-asset-page {
  --brand: #4b7bec;
  --brand-light: #e8f1ff;
  --ink: #22304a;
  --ink-light: #5b6b87;
  --muted: #8a97ad;
  --line: #e4e9f2;
  --bg: #f5f7fb;
  --amber: #d97706;
  --amber-bg: #fef3c7;
  --blue: #2563eb;
  --blue-bg: #dbeafe;
  --green: #059669;
  --green-bg: #d1fae5;
  --red: #dc2626;
  --red-bg: #fee2e2;
  --violet: #7c3aed;
  --violet-bg: #ede9fe;
  --gray: #6b7280;
  --gray-bg: #f3f4f6;
  --brand-50: #eef2ff; --brand-100: #e0e7ff; --brand-200: #c7d2fe; --brand-500: #6366f1; --brand-600: #4f46e5; --brand-700: #4338ca;
  --ink-900: #0f172a; --ink-700: #334155; --ink-500: #64748b; --ink-400: #94a3b8; --ink-300: #cbd5e1; --ink-200: #e2e8f0; --ink-100: #f1f5f9; --ink-50: #f8fafc;
  --r-sm: 6px; --r-md: 10px; --r-lg: 14px;
  --shadow-card: 0 1px 0 rgba(15,23,42,.04), 0 1px 2px rgba(15,23,42,.04);
  --ease-out: cubic-bezier(.16,.84,.44,1);
}

/* ===== Surface 卡片 ===== */
.fin-asset-page .surface {
  background: #ffffff;
  border: 1px solid var(--line);
  border-radius: 10px;
  padding: 16px;
  margin-bottom: 14px;
  box-shadow: 0 1px 2px rgba(34, 48, 74, 0.04);
}

/* ===== 筛选卡片 ===== */
.fin-asset-page .filter-card { padding: 14px 20px 16px; }
.fin-asset-page .filter-card .filter-head { display: flex; align-items: center; justify-content: space-between; margin-bottom: 12px; }
.fin-asset-page .filter-card .filter-title { display: flex; align-items: center; gap: 8px; font-size: 14px; font-weight: 600; color: var(--ink-700); }
.fin-asset-page .filter-card .filter-title .glyph { width: 4px; height: 14px; background: var(--brand-600); border-radius: 2px; }
.fin-asset-page .filter-card .filter-bar { display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); gap: 12px 16px; }
.fin-asset-page .filter-card .filter-actions { display: flex; align-items: center; justify-content: space-between; margin-top: 14px; padding-top: 14px; border-top: 1px dashed var(--ink-200); }
.fin-asset-page .filter-card .filter-info { font-size: 13px; color: var(--ink-500); display: flex; align-items: center; gap: 6px; }
.fin-asset-page .filter-card .filter-buttons { display: flex; gap: 8px; }
.fin-asset-page .field { display: flex; flex-direction: column; gap: 6px; }
.fin-asset-page .field label { font-size: 14px; font-weight: 500; color: var(--ink-700); display: flex; align-items: center; gap: 6px; }
.fin-asset-page .field .control { display: flex; align-items: center; height: 36px; padding: 0 12px; background: #fff; border: 1px solid var(--ink-200); border-radius: var(--r-sm); transition: border-color .15s var(--ease-out), box-shadow .15s var(--ease-out); }
.fin-asset-page .field .control:focus-within { border-color: var(--brand-500); box-shadow: 0 0 0 3px rgba(99,102,241,.15); }
.fin-asset-page .field .control :deep(.el-input__wrapper) { box-shadow: none !important; background: transparent !important; padding: 0; height: 34px; }
.fin-asset-page .field .control :deep(.el-input__inner) { border: 0; background: transparent; font-size: 14px; color: var(--ink-900); height: 34px; line-height: 34px; }
.fin-asset-page .field .control :deep(.el-input__inner::placeholder) { color: var(--ink-400); }
.fin-asset-page .field .control :deep(.el-input__prefix) { color: var(--ink-400); margin-right: 4px; }
.fin-asset-page .field .control :deep(.el-input__prefix .el-icon) { font-size: 14px; }
.fin-asset-page .field .control :deep(.el-select) { width: 100%; }
.fin-asset-page .field .control :deep(.el-select .el-select__wrapper) { box-shadow: none !important; background: transparent !important; padding: 0; min-height: 34px; height: 34px; }
.fin-asset-page .field .control :deep(.el-select .el-select__wrapper .el-select__placeholder) { font-size: 14px; color: var(--ink-900); }

/* ===== 工具栏 ===== */
.toolbar { display: flex; align-items: center; justify-content: space-between; margin-bottom: 12px; }
.toolbar .left { display: flex; align-items: center; gap: 10px; }
.toolbar-divider { width: 1px; height: 18px; background: var(--line); margin: 0 2px; }

.btn-soft {
  display: inline-flex; align-items: center; gap: 5px;
  height: 32px; padding: 0 14px; border-radius: 8px;
  font-size: 13px; cursor: pointer; border: 1px solid var(--line);
  background: #fff; color: var(--ink-light); transition: all 0.15s ease;
}
.btn-soft:hover:not(:disabled) { border-color: var(--brand); color: var(--brand); background: var(--brand-light); }
.btn-soft:disabled { opacity: 0.45; cursor: not-allowed; }
.btn-soft.is-danger-outline:hover:not(:disabled) { border-color: var(--red); color: var(--red); background: var(--red-bg); }
.btn-soft .el-icon { font-size: 14px; }

.col-mono { font-family: 'JetBrains Mono', Consolas, monospace; font-size: 13px; color: var(--ink); }
.fin-asset-page :deep(.el-table .col-num) { font-variant-numeric: tabular-nums; }

/* ===== 表格 ===== */
.table-wrap { width: 100%; }
.fin-asset-page :deep(.el-table) { --el-table-border-color: var(--line); }
.fin-asset-page :deep(.el-table th.el-table__cell) { background: #f7f9fc; color: var(--ink); font-weight: 600; height: 44px; }
.fin-asset-page :deep(.el-table td.el-table__cell) { color: var(--ink-light); }

/* ===== 折旧说明 ===== */
.dep-hint { margin: 4px 0 0 120px; font-size: 12px; color: var(--muted); line-height: 20px; }

/* ===== 徽章 ===== */
.badge {
  display: inline-flex; align-items: center; gap: 6px;
  padding: 2px 10px; border-radius: 999px;
  font-size: 12px; line-height: 20px; font-weight: 500; white-space: nowrap;
}
.badge .dot { width: 6px; height: 6px; border-radius: 50%; background: currentColor; }
.badge.green { color: var(--green); background: var(--green-bg); }
.badge.gray { color: var(--gray); background: var(--gray-bg); }
.badge.amber { color: var(--amber); background: var(--amber-bg); }
.badge.blue { color: var(--blue); background: var(--blue-bg); }
.badge.violet { color: var(--violet); background: var(--violet-bg); }
.badge.red { color: var(--red); background: var(--red-bg); }

/* ===== 操作列 ===== */
:deep(.col-action) { padding: 6px 4px !important; }
:deep(.col-action .cell) { display: flex; justify-content: center; padding: 0; }
.action-btn-row { display: inline-flex; flex-wrap: wrap; justify-content: center; gap: 0; }
:deep(.col-action .el-button) { padding: 2px 4px; margin: 0 2px; white-space: nowrap; justify-content: center; }

@media (max-width: 1100px) {
  .fin-asset-page .filter-card .filter-bar { grid-template-columns: repeat(2, 1fr); }
}
@media (max-width: 720px) {
  .fin-asset-page .filter-card .filter-bar { grid-template-columns: 1fr; }
  .fin-asset-page .toolbar { flex-wrap: wrap; gap: 10px; }
}
</style>
