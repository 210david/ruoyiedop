<template>
  <div class="app-container oa-list-page oa-supply-page">
    <!-- 筛选条件 -->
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
          <label>用品名称</label>
          <div class="control">
            <el-input v-model="queryParams.supplyName" placeholder="请输入用品名称" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <label>用品分类</label>
          <div class="control">
            <el-select v-model="queryParams.supplyType" placeholder="全部" clearable @change="handleQuery">
              <el-option v-for="d in supplyTypeOptions" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field">
          <label>状态</label>
          <div class="control">
            <el-select v-model="queryParams.status" placeholder="全部" clearable @change="handleQuery">
              <el-option v-for="d in supplyStatusOptions" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>用品编号</label>
          <div class="control">
            <el-input v-model="queryParams.supplyCode" placeholder="请输入用品编号" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>规格型号</label>
          <div class="control">
            <el-input v-model="queryParams.spec" placeholder="请输入规格型号" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>存放位置</label>
          <div class="control">
            <el-input v-model="queryParams.location" placeholder="请输入存放位置" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>保管人</label>
          <div class="control">
            <el-input v-model="queryParams.keeperName" placeholder="请输入保管人" clearable @keyup.enter="handleQuery" />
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

    <!-- 列表 -->
    <div class="surface list-surface">
      <div class="status-tabs">
        <div class="tabs-track">
          <button class="status-tab" :class="{ 'is-active': activeStatusTab === 'all' }" @click="handleStatusTabClick('all')">
            <span class="dot"></span><span>全部</span><span class="count">{{ statusCounts.all }}</span>
          </button>
          <button v-for="s in supplyStatusOptions" :key="s.value"
            class="status-tab"
            :class="[statusTabClass(s.value), { 'is-active': activeStatusTab === s.value }]"
            @click="handleStatusTabClick(s.value)">
            <span class="dot"></span><span>{{ s.label }}</span><span class="count">{{ statusCounts[s.value] || 0 }}</span>
          </button>
        </div>
        <button class="tip-pill" @click="showStatusHelp = true">
          <el-icon><QuestionFilled /></el-icon><span>业务操作说明</span>
        </button>
      </div>
      <div class="toolbar">
        <div class="left">
          <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['oa:supply:add']">新增</el-button>
          <el-button type="success" plain icon="Edit" :disabled="single" @click="handleUpdate" v-hasPermi="['oa:supply:edit']">修改</el-button>
          <el-button type="danger" plain icon="Delete" :disabled="multiple" @click="handleDelete" v-hasPermi="['oa:supply:remove']">删除</el-button>
          <div class="toolbar-divider"></div>
          <el-button type="warning" plain icon="Download" @click="handleExport" v-hasPermi="['oa:supply:export']">导出</el-button>
          <el-button type="info" plain icon="Upload" @click="handleImport" v-hasPermi="['oa:supply:import']">导入</el-button>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="oa_supply_index"></right-toolbar>
        </div>
      </div>
      <div class="table-wrap">
        <el-table ref="tableRef" v-loading="loading" :data="supplyList" @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd" border class="app-table">
          <el-table-column type="selection" width="55" align="center" />
          <el-table-column label="序号" type="index" width="55" align="center" />
          <el-table-column label="用品编号" prop="supplyCode" key="supplyCode" align="center" :width="colWidth('supplyCode', 110)" resizable v-if="columns.supplyCode.visible" />
          <el-table-column label="用品名称" prop="supplyName" key="supplyName" align="left" :min-width="colWidth('supplyName', 180)" show-overflow-tooltip resizable v-if="columns.supplyName.visible" />
          <el-table-column label="用品分类" prop="supplyType" key="supplyType" align="center" :width="colWidth('supplyType', 110)" resizable v-if="columns.supplyType.visible">
            <template #default="scope"><dict-tag :options="supplyTypeOptions" :value="scope.row.supplyType" /></template>
          </el-table-column>
          <el-table-column label="规格型号" prop="spec" key="spec" align="center" :min-width="colWidth('spec', 110)" show-overflow-tooltip resizable v-if="columns.spec.visible" />
          <el-table-column label="单位" prop="unit" key="unit" align="center" :width="colWidth('unit', 70)" resizable v-if="columns.unit.visible" />
          <el-table-column label="库存数量" prop="totalQty" key="totalQty" align="center" :width="colWidth('totalQty', 90)" resizable v-if="columns.totalQty.visible" />
          <el-table-column label="预警数量" prop="warnQty" key="warnQty" align="center" :width="colWidth('warnQty', 90)" resizable v-if="columns.warnQty.visible" />
          <el-table-column label="单价（元）" prop="price" key="price" align="center" :width="colWidth('price', 100)" resizable v-if="columns.price.visible" />
          <el-table-column label="存放位置" prop="location" key="location" align="center" :min-width="colWidth('location', 110)" show-overflow-tooltip resizable v-if="columns.location.visible" />
          <el-table-column label="保管人" prop="keeperName" key="keeperName" align="center" :width="colWidth('keeperName', 90)" resizable v-if="columns.keeperName.visible" />
          <el-table-column label="状态" prop="status" key="status" align="center" :width="colWidth('status', 110)" resizable v-if="columns.status.visible">
            <template #default="scope">
              <span class="badge" :class="statusBadgeClass(scope.row.status)"><span class="dot"></span>{{ dictLabel(supplyStatusOptions, scope.row.status) }}</span>
            </template>
          </el-table-column>
          <el-table-column label="操作" :width="colWidth('操作', 190)" align="center" fixed="right" class-name="col-action" resizable>
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="primary" icon="View" @click="handleView(scope.row)" v-hasPermi="['oa:supply:query']">详情</el-button>
                <el-button link type="primary" icon="Edit" @click="handleUpdate(scope.row)" v-hasPermi="['oa:supply:edit']">修改</el-button>
                <el-button link type="danger" icon="Delete" @click="handleDelete(scope.row)" v-hasPermi="['oa:supply:remove']">删除</el-button>
              </div>
            </template>
          </el-table-column>
        </el-table>
      </div>
      <div class="pagination-container">
        <pagination :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
      </div>
    </div>

    <!-- 新增/修改 -->
    <el-dialog v-model="open" width="860px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M6 2 3 6v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V6l-3-4z"/><line x1="3" y1="6" x2="21" y2="6"/><path d="M16 10a4 4 0 0 1-8 0"/></svg></div>
          <div class="rd-detail-header-main">
            <div class="rd-detail-header-title">{{ title }}</div>
          </div>
        </div>
      </template>
      <el-form ref="supplyRef" :model="form" :rules="rules" label-width="110px">
        <div class="rd-page">
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('e0')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M6 2 3 6v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V6l-3-4z"/><line x1="3" y1="6" x2="21" y2="6"/><path d="M16 10a4 4 0 0 1-8 0"/></svg></span>基本信息</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.e0 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.e0">
              <el-row :gutter="20">
                <el-col :span="12">
                  <el-form-item label="用品编号" prop="supplyCode"><el-input v-model="form.supplyCode" placeholder="留空则自动生成" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="用品名称" prop="supplyName"><el-input v-model="form.supplyName" placeholder="请输入用品名称" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="用品分类" prop="supplyType">
                    <el-select v-model="form.supplyType" placeholder="请选择用品分类" style="width: 100%">
                      <el-option v-for="d in supplyTypeOptions" :key="d.value" :label="d.label" :value="d.value" />
                    </el-select>
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="规格型号" prop="spec"><el-input v-model="form.spec" placeholder="请输入规格型号" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="计量单位" prop="unit"><el-input v-model="form.unit" placeholder="如：个 / 盒 / 箱" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="单价（元）" prop="price"><el-input-number v-model="form.price" :min="0" :precision="2" controls-position="right" style="width: 100%" /></el-form-item>
                </el-col>
              </el-row>
            </div>
          </section>
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('e1')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 16V8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16z"/></svg></span>库存与保管</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.e1 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.e1">
              <el-row :gutter="20">
                <el-col :span="12">
                  <el-form-item label="库存数量" prop="totalQty"><el-input-number v-model="form.totalQty" :min="0" controls-position="right" style="width: 100%" @change="onQtyChange" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="预警数量" prop="warnQty"><el-input-number v-model="form.warnQty" :min="0" controls-position="right" style="width: 100%" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="存放位置" prop="location"><el-input v-model="form.location" placeholder="如：行政仓库A柜" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="保管人" prop="keeperName"><el-input v-model="form.keeperName" placeholder="请输入保管人" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="状态" prop="status">
                    <el-select v-model="form.status" placeholder="请选择状态" style="width: 100%">
                      <el-option v-for="d in supplyStatusOptions" :key="d.value" :label="d.label" :value="d.value" />
                    </el-select>
                  </el-form-item>
                </el-col>
              </el-row>
            </div>
          </section>
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('e2')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/></svg></span>附件与备注</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.e2 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.e2">
              <el-form-item label="附件" prop="attachment">
                <file-upload v-model="form.attachment" :limit="3" :fileSize="50" />
              </el-form-item>
              <el-form-item label="备注" prop="remark">
                <el-input v-model="form.remark" type="textarea" :rows="3" placeholder="请输入备注" />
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

    <!-- 详情 -->
    <el-dialog v-model="viewOpen" width="860px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M6 2 3 6v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V6l-3-4z"/><line x1="3" y1="6" x2="21" y2="6"/><path d="M16 10a4 4 0 0 1-8 0"/></svg></div>
          <div class="rd-detail-header-main">
            <div class="rd-detail-header-title">办公用品详情</div>
            <div class="rd-detail-header-sub">{{ viewData.supplyName || '' }}</div>
          </div>
        </div>
      </template>
      <div class="rd-page">
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('v0')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M6 2 3 6v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V6l-3-4z"/><line x1="3" y1="6" x2="21" y2="6"/><path d="M16 10a4 4 0 0 1-8 0"/></svg></span>基本信息</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v0 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" style="display:block" v-show="!collapsedCards.v0">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">用品编号</span><div class="rd-value">{{ viewData.supplyCode || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">用品名称</span><div class="rd-value">{{ viewData.supplyName || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">用品分类</span><div class="rd-value"><dict-tag :options="supplyTypeOptions" :value="viewData.supplyType" /></div></div>
              <div class="rd-item"><span class="rd-label">规格型号</span><div class="rd-value">{{ viewData.spec || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">计量单位</span><div class="rd-value">{{ viewData.unit || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">单价（元）</span><div class="rd-value">{{ viewData.price ?? '-' }}</div></div>
            </div>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('v1')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 16V8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16z"/></svg></span>库存与保管</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v1 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" style="display:block" v-show="!collapsedCards.v1">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">库存数量</span><div class="rd-value">{{ viewData.totalQty ?? '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">预警数量</span><div class="rd-value">{{ viewData.warnQty ?? '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">存放位置</span><div class="rd-value">{{ viewData.location || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">保管人</span><div class="rd-value">{{ viewData.keeperName || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">状态</span><div class="rd-value"><dict-tag :options="supplyStatusOptions" :value="viewData.status" /></div></div>
            </div>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('v2')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/></svg></span>附件与备注</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v2 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" style="display:block" v-show="!collapsedCards.v2">
            <div class="rd-file-links" v-if="viewData.attachment">
              <a class="rd-file-link" v-for="(url, idx) in String(viewData.attachment).split(',')" :key="idx" :href="url" target="_blank" rel="noopener">
                <span class="rd-file-name">{{ url }}</span>
              </a>
            </div>
            <div class="rd-item rd-item--full"><span class="rd-label">备注</span><div class="rd-value">{{ viewData.remark || '-' }}</div></div>
          </div>
        </section>
      </div>
      <template #footer>
        <el-button @click="viewOpen = false">关 闭</el-button>
      </template>
    </el-dialog>

    <!-- 业务操作说明 -->
    <el-dialog v-model="showStatusHelp" title="办公用品台账业务操作说明" width="780px" append-to-body>
      <div class="oa-status-help-content">
        <h4>一、功能说明</h4>
        <div class="help-card help-card-primary">
          <div class="help-card-title">公司办公用品统一管理</div>
          <div class="help-card-body">
            统一登记公司办公用品资源，维护分类、库存数量与预警数量，库存低于预警数量时系统自动标记"库存不足"，请及时采购补货。
          </div>
        </div>
        <h4>二、状态说明</h4>
        <div class="help-status-list">
          <div class="help-status-item">
            <span class="badge green"><span class="dot"></span>库存充足</span>
            <p>库存数量高于预警数量，可正常申领。</p>
          </div>
          <div class="help-status-item">
            <span class="badge amber"><span class="dot"></span>库存不足</span>
            <p>库存数量小于等于预警数量，系统自动判定，请安排补货。</p>
          </div>
          <div class="help-status-item">
            <span class="badge gray"><span class="dot"></span>停用</span>
            <p>用品不再纳入公司办公用品管理范围。</p>
          </div>
        </div>
        <h4>三、常见操作</h4>
        <ul class="help-tips">
          <li><strong>新增 / 修改：</strong>维护用品编号、名称、分类、规格、库存与预警数量等。</li>
          <li><strong>状态联动：</strong>库存数量修改后，库存充足/不足状态自动刷新（停用状态除外）。</li>
          <li><strong>导入 / 导出：</strong>批量维护办公用品台账，按用品编号识别重复数据。</li>
          <li><strong>删除：</strong>仅删除台账数据。</li>
        </ul>
      </div>
      <template #footer>
        <el-button type="primary" @click="showStatusHelp = false">我知道了</el-button>
      </template>
    </el-dialog>

    <!-- 导入 -->
    <ExcelImportDialog
      ref="importRef"
      title="办公用品台账导入"
      action="/oa/supply/importData"
      template-action="/oa/supply/importTemplate"
      template-file-name="办公用品台账导入模板.xlsx"
      update-support-label="如果已存在相同用品编号，则更新该用品数据"
      :column-labels="{ supplyCode: '用品编号', supplyName: '用品名称', supplyType: '用品分类', spec: '规格型号', unit: '计量单位', totalQty: '库存数量', warnQty: '预警数量', price: '单价', location: '存放位置', keeperName: '保管人', status: '状态', result: '导入结果', errorReason: '失败原因' }"
      :tips="['用品名称为必填项；填写用品编号时按编号识别重复数据', '用品分类/状态请填写字典值（如：状态 0=库存充足）', '库存数量与预警数量不能为负数，否则导入失败']"
      @success="getList"
    />
  </div>
</template>

<script setup name="OaSupply">
import { listOaSupply, getOaSupply, addOaSupply, updateOaSupply, delOaSupply } from '@/api/oa/supply'
import { useDetailCard } from '@/composables/useDetailCard'
import { useColumnResize } from '@/composables/useColumnResize'
import ExcelImportDialog from '@/components/ExcelImportDialog'
import { QuestionFilled } from '@element-plus/icons-vue'

const { proxy } = getCurrentInstance()
const { collapsedCards, toggleCard } = useDetailCard(['e0', 'e1', 'e2', 'v0', 'v1', 'v2'])
const {  colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('oa_supply_index')
const { oa_supply_type: supplyTypeOptions, oa_supply_status: supplyStatusOptions } = proxy.useDict('oa_supply_type', 'oa_supply_status')

const importRef = ref()
const supplyList = ref([])
const open = ref(false)
const viewOpen = ref(false)
const viewData = ref({})
const title = ref('')
const loading = ref(true)
const showSearch = ref(true)
const showAdvanced = ref(false)
const showStatusHelp = ref(false)
const ids = ref([])
const single = ref(true)
const multiple = ref(true)
const total = ref(0)
const activeStatusTab = ref('all')
const statusCounts = ref({ all: 0, '0': 0, '1': 0, '2': 0 })

const columns = ref({
  supplyCode: { label: '用品编号', visible: true },
  supplyName: { label: '用品名称', visible: true },
  supplyType: { label: '用品分类', visible: true },
  spec: { label: '规格型号', visible: false },
  unit: { label: '单位', visible: true },
  totalQty: { label: '库存数量', visible: true },
  warnQty: { label: '预警数量', visible: true },
  price: { label: '单价（元）', visible: false },
  location: { label: '存放位置', visible: true },
  keeperName: { label: '保管人', visible: false },
  status: { label: '状态', visible: true }
})

const data = reactive({
  form: {},
  queryParams: {
    pageNum: 1, pageSize: 10,
    supplyCode: undefined, supplyName: undefined, supplyType: undefined, spec: undefined,
    location: undefined, keeperName: undefined, status: undefined, params: {}
  },
  rules: {
    supplyName: [{ required: true, message: '用品名称不能为空', trigger: 'change' }],
    totalQty: [{ required: true, message: '库存数量不能为空', trigger: 'change' }]
  }
})
const { queryParams, form, rules } = toRefs(data)

const activeFilterCount = computed(() => {
  let count = 0
  if (queryParams.value.supplyName) count++
  if (queryParams.value.supplyType) count++
  if (queryParams.value.status) count++
  if (queryParams.value.supplyCode) count++
  if (queryParams.value.spec) count++
  if (queryParams.value.location) count++
  if (queryParams.value.keeperName) count++
  return count
})

/** 库存数量变化时自动刷新状态提示 */
function onQtyChange() {
  if (form.value.totalQty !== undefined && form.value.warnQty !== undefined
    && form.value.totalQty <= form.value.warnQty && form.value.status !== '2') {
    form.value.status = '1'
  }
}

function getList() {
  loading.value = true
  listOaSupply(queryParams.value).then(response => {
    supplyList.value = response.rows
    total.value = response.total
    loading.value = false
    applySavedWidths()
    loadStatusCounts()
  })
}

function handleQuery() {
  showAdvanced.value = false
  queryParams.value.pageNum = 1
  getList()
}

function resetQuery() {
  queryParams.value = {
    pageNum: 1, pageSize: queryParams.value.pageSize,
    supplyCode: undefined, supplyName: undefined, supplyType: undefined, spec: undefined,
    location: undefined, keeperName: undefined, status: undefined, params: {}
  }
  activeStatusTab.value = 'all'
  getList()
}

function handleStatusTabClick(status) {
  activeStatusTab.value = status
  queryParams.value.status = status === 'all' ? undefined : status
  handleQuery()
}

function loadStatusCounts() {
  const query = { ...queryParams.value, pageNum: 1, pageSize: 9999, status: undefined, params: {} }
  listOaSupply(query).then(res => {
    const counts = { all: 0, '0': 0, '1': 0, '2': 0 }
    const rows = res.rows || []
    rows.forEach(r => { if (counts[r.status] !== undefined) counts[r.status]++ })
    counts.all = rows.length
    statusCounts.value = counts
  }).catch(() => {})
}

function statusTabClass(value) { return { '0': 'tab-green', '1': 'tab-amber', '2': 'tab-red' }[value] || '' }
function statusBadgeClass(value) { return { '0': 'green', '1': 'amber', '2': 'gray' }[value] || 'gray' }
function dictLabel(options, v) {
  if (v === undefined || v === null || v === '') return '-'
  const d = (options || []).find(o => String(o.value) === String(v))
  return d ? d.label : String(v)
}

function handleSelectionChange(selection) {
  ids.value = selection.map(item => item.supplyId)
  single.value = selection.length !== 1
  multiple.value = !selection.length
}

function reset() {
  form.value = {
    supplyId: undefined, supplyCode: undefined, supplyName: undefined, supplyType: '0',
    spec: undefined, unit: undefined, totalQty: 0, warnQty: 0, price: undefined,
    location: undefined, keeperName: undefined, status: '0', attachment: undefined, remark: undefined
  }
  proxy.resetForm('supplyRef')
}

function handleAdd() {
  reset()
  open.value = true
  title.value = '新增办公用品'
}

function handleUpdate(row) {
  reset()
  const supplyId = row.supplyId || ids.value[0]
  getOaSupply(supplyId).then(response => {
    form.value = response.data
    open.value = true
    title.value = '修改办公用品'
  })
}

function handleView(row) {
  getOaSupply(row.supplyId).then(response => {
    viewData.value = response.data || {}
    viewOpen.value = true
  })
}

function submitForm() {
  proxy.$refs['supplyRef'].validate(valid => {
    if (!valid) return
    if (form.value.supplyId) {
      updateOaSupply(form.value).then(() => {
        proxy.$modal.msgSuccess('修改成功')
        open.value = false
        getList()
      })
    } else {
      addOaSupply(form.value).then(() => {
        proxy.$modal.msgSuccess('新增成功')
        open.value = false
        getList()
      })
    }
  })
}

function handleDelete(row) {
  const supplyIds = row.supplyId ? [row.supplyId] : ids.value
  proxy.$modal.confirm('是否确认删除选中的办公用品记录？').then(() => {
    return delOaSupply(supplyIds.join(','))
  }).then(() => {
    getList()
    proxy.$modal.msgSuccess('删除成功')
  }).catch(() => {})
}

function handleImport() {
  importRef.value.open()
}

function handleExport() {
  const params = { ...queryParams.value }
  proxy.download('oa/supply/export', params, `办公用品台账_${new Date().getTime()}.xlsx`)
}

getList()
</script>
