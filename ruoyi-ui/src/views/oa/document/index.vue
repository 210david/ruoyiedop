<template>
  <div class="app-container oa-list-page oa-document-page">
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
          <label>文档名称</label>
          <div class="control">
            <el-input v-model="queryParams.docName" placeholder="请输入文档名称" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <label>文档分类</label>
          <div class="control">
            <el-select v-model="queryParams.docType" placeholder="全部" clearable @change="handleQuery">
              <el-option v-for="d in docTypeOptions" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field">
          <label>密级</label>
          <div class="control">
            <el-select v-model="queryParams.docLevel" placeholder="全部" clearable @change="handleQuery">
              <el-option v-for="d in docLevelOptions" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field">
          <label>状态</label>
          <div class="control">
            <el-select v-model="queryParams.status" placeholder="全部" clearable @change="handleQuery">
              <el-option v-for="d in docStatusOptions" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>文档编号</label>
          <div class="control">
            <el-input v-model="queryParams.docCode" placeholder="请输入文档编号" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>编制人</label>
          <div class="control">
            <el-input v-model="queryParams.author" placeholder="请输入编制人" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>所属部门</label>
          <div class="control">
            <el-input v-model="queryParams.deptName" placeholder="请输入所属部门" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>关键词</label>
          <div class="control">
            <el-input v-model="queryParams.keywords" placeholder="请输入关键词" clearable @keyup.enter="handleQuery" />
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
          <button v-for="s in docStatusOptions" :key="s.value"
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
          <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['oa:doc:add']">新增</el-button>
          <el-button type="success" plain icon="Edit" :disabled="single" @click="handleUpdate" v-hasPermi="['oa:doc:edit']">修改</el-button>
          <el-button type="danger" plain icon="Delete" :disabled="multiple" @click="handleDelete" v-hasPermi="['oa:doc:remove']">删除</el-button>
          <div class="toolbar-divider"></div>
          <el-button type="warning" plain icon="Download" @click="handleExport" v-hasPermi="['oa:doc:export']">导出</el-button>
          <el-button type="info" plain icon="Upload" @click="handleImport" v-hasPermi="['oa:doc:import']">导入</el-button>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="oa_document_index"></right-toolbar>
        </div>
      </div>
      <div class="table-wrap">
        <el-table ref="tableRef" v-loading="loading" :data="documentList" @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd" border class="app-table">
          <el-table-column type="selection" width="55" align="center" />
          <el-table-column label="序号" type="index" width="55" align="center" />
          <el-table-column label="文档编号" prop="docCode" key="docCode" align="center" :width="colWidth('docCode', 110)" resizable v-if="columns.docCode.visible" />
          <el-table-column label="文档名称" prop="docName" key="docName" align="left" :min-width="colWidth('docName', 200)" show-overflow-tooltip resizable v-if="columns.docName.visible" />
          <el-table-column label="文档分类" prop="docType" key="docType" align="center" :width="colWidth('docType', 110)" resizable v-if="columns.docType.visible">
            <template #default="scope"><dict-tag :options="docTypeOptions" :value="scope.row.docType" /></template>
          </el-table-column>
          <el-table-column label="密级" prop="docLevel" key="docLevel" align="center" :width="colWidth('docLevel', 90)" resizable v-if="columns.docLevel.visible">
            <template #default="scope"><dict-tag :options="docLevelOptions" :value="scope.row.docLevel" /></template>
          </el-table-column>
          <el-table-column label="版本号" prop="version" key="version" align="center" :width="colWidth('version', 80)" resizable v-if="columns.version.visible" />
          <el-table-column label="编制人" prop="author" key="author" align="center" :width="colWidth('author', 90)" resizable v-if="columns.author.visible" />
          <el-table-column label="所属部门" prop="deptName" key="deptName" align="center" :min-width="colWidth('deptName', 110)" show-overflow-tooltip resizable v-if="columns.deptName.visible" />
          <el-table-column label="关键词" prop="keywords" key="keywords" align="center" :min-width="colWidth('keywords', 120)" show-overflow-tooltip resizable v-if="columns.keywords.visible" />
          <el-table-column label="发布日期" prop="publishDate" key="publishDate" align="center" :width="colWidth('publishDate', 110)" resizable v-if="columns.publishDate.visible" />
          <el-table-column label="状态" prop="status" key="status" align="center" :width="colWidth('status', 90)" resizable v-if="columns.status.visible">
            <template #default="scope">
              <span class="badge" :class="statusBadgeClass(scope.row.status)"><span class="dot"></span>{{ dictLabel(docStatusOptions, scope.row.status) }}</span>
            </template>
          </el-table-column>
          <el-table-column label="操作" :width="colWidth('操作', 210)" align="center" fixed="right" class-name="col-action" resizable>
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="primary" icon="View" @click="handleView(scope.row)" v-hasPermi="['oa:doc:query']">详情</el-button>
                <el-button link type="primary" icon="Edit" @click="handleUpdate(scope.row)" v-hasPermi="['oa:doc:edit']">修改</el-button>
                <el-button link type="danger" icon="Delete" @click="handleDelete(scope.row)" v-hasPermi="['oa:doc:remove']">删除</el-button>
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
          <div class="rd-detail-header-icon"><svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/></svg></div>
          <div class="rd-detail-header-main">
            <div class="rd-detail-header-title">{{ title }}</div>
          </div>
        </div>
      </template>
      <el-form ref="docRef" :model="form" :rules="rules" label-width="110px">
        <div class="rd-page">
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('e0')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/></svg></span>基本信息</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.e0 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.e0">
              <el-row :gutter="20">
                <el-col :span="12">
                  <el-form-item label="文档编号" prop="docCode"><el-input v-model="form.docCode" placeholder="留空则自动生成" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="文档名称" prop="docName"><el-input v-model="form.docName" placeholder="请输入文档名称" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="文档分类" prop="docType">
                    <el-select v-model="form.docType" placeholder="请选择文档分类" style="width: 100%">
                      <el-option v-for="d in docTypeOptions" :key="d.value" :label="d.label" :value="d.value" />
                    </el-select>
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="密级" prop="docLevel">
                    <el-select v-model="form.docLevel" placeholder="请选择密级" style="width: 100%">
                      <el-option v-for="d in docLevelOptions" :key="d.value" :label="d.label" :value="d.value" />
                    </el-select>
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="版本号" prop="version"><el-input v-model="form.version" placeholder="如：V1.0" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="发布日期" prop="publishDate">
                    <el-date-picker v-model="form.publishDate" type="date" value-format="YYYY-MM-DD" placeholder="请选择发布日期" style="width: 100%" />
                  </el-form-item>
                </el-col>
              </el-row>
            </div>
          </section>
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('e1')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M23 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/></svg></span>编制与归档</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.e1 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.e1">
              <el-row :gutter="20">
                <el-col :span="12">
                  <el-form-item label="编制人" prop="author"><el-input v-model="form.author" placeholder="请输入编制人" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="所属部门" prop="deptName"><el-input v-model="form.deptName" placeholder="请输入所属部门" /></el-form-item>
                </el-col>
                <el-col :span="24">
                  <el-form-item label="关键词" prop="keywords"><el-input v-model="form.keywords" placeholder="多个关键词用逗号分隔，便于检索" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="状态" prop="status">
                    <el-select v-model="form.status" placeholder="请选择状态" style="width: 100%">
                      <el-option v-for="d in docStatusOptions" :key="d.value" :label="d.label" :value="d.value" />
                    </el-select>
                  </el-form-item>
                </el-col>
              </el-row>
            </div>
          </section>
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('e2')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 15V6a2 2 0 0 0-2-2H5a2 2 0 0 0-2 2v9"/><path d="M3 15h18l-1.5 4.5a2 2 0 0 1-1.9 1.5H6.4a2 2 0 0 1-1.9-1.5z"/></svg></span>附件与备注</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.e2 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.e2">
              <el-form-item label="附件" prop="attachment">
                <file-upload v-model="form.attachment" :limit="5" :fileSize="50" />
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
          <div class="rd-detail-header-icon"><svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/></svg></div>
          <div class="rd-detail-header-main">
            <div class="rd-detail-header-title">文档详情</div>
            <div class="rd-detail-header-sub">{{ viewData.docName || '' }}</div>
          </div>
        </div>
      </template>
      <div class="rd-page">
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('v0')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/></svg></span>基本信息</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v0 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" style="display:block" v-show="!collapsedCards.v0">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">文档编号</span><div class="rd-value">{{ viewData.docCode || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">文档名称</span><div class="rd-value">{{ viewData.docName || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">文档分类</span><div class="rd-value"><dict-tag :options="docTypeOptions" :value="viewData.docType" /></div></div>
              <div class="rd-item"><span class="rd-label">密级</span><div class="rd-value"><dict-tag :options="docLevelOptions" :value="viewData.docLevel" /></div></div>
              <div class="rd-item"><span class="rd-label">版本号</span><div class="rd-value">{{ viewData.version || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">发布日期</span><div class="rd-value">{{ viewData.publishDate || '-' }}</div></div>
            </div>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('v1')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M23 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/></svg></span>编制与归档</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v1 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" style="display:block" v-show="!collapsedCards.v1">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">编制人</span><div class="rd-value">{{ viewData.author || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">所属部门</span><div class="rd-value">{{ viewData.deptName || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">关键词</span><div class="rd-value">{{ viewData.keywords || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">状态</span><div class="rd-value"><dict-tag :options="docStatusOptions" :value="viewData.status" /></div></div>
            </div>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('v2')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 15V6a2 2 0 0 0-2-2H5a2 2 0 0 0-2 2v9"/><path d="M3 15h18l-1.5 4.5a2 2 0 0 1-1.9 1.5H6.4a2 2 0 0 1-1.9-1.5z"/></svg></span>附件与备注</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v2 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" style="display:block" v-show="!collapsedCards.v2">
            <div class="rd-file-links" v-if="viewData.attachment">
              <a class="rd-file-link" v-for="(url, idx) in String(viewData.attachment).split(',')" :key="idx" :href="url" target="_blank" rel="noopener">
                <span class="rd-file-name">{{ url }}</span>
              </a>
            </div>
            <div class="rd-item rd-item--full" v-else><span class="rd-label">附件</span><div class="rd-value">-</div></div>
            <div class="rd-item rd-item--full"><span class="rd-label">备注</span><div class="rd-value">{{ viewData.remark || '-' }}</div></div>
          </div>
        </section>
      </div>
      <template #footer>
        <el-button @click="viewOpen = false">关 闭</el-button>
      </template>
    </el-dialog>

    <!-- 业务操作说明 -->
    <el-dialog v-model="showStatusHelp" title="文档管理业务操作说明" width="780px" append-to-body>
      <div class="oa-status-help-content">
        <h4>一、功能说明</h4>
        <div class="help-card help-card-primary">
          <div class="help-card-title">公司文档资料统一归档管理</div>
          <div class="help-card-body">
            统一登记公司规章制度、技术文档、合同协议、培训资料等文档，维护分类、密级与版本，附件直接归档到文档记录，支持按关键词检索。
          </div>
        </div>
        <h4>二、状态说明</h4>
        <div class="help-status-list">
          <div class="help-status-item">
            <span class="badge blue"><span class="dot"></span>草稿</span>
            <p>文档编制中，尚未正式发布生效。</p>
          </div>
          <div class="help-status-item">
            <span class="badge green"><span class="dot"></span>生效</span>
            <p>文档已正式发布，公司内按该版本执行。</p>
          </div>
          <div class="help-status-item">
            <span class="badge red"><span class="dot"></span>作废</span>
            <p>文档已废止或被新版本替代，仅保留归档查阅。</p>
          </div>
        </div>
        <h4>三、常见操作</h4>
        <ul class="help-tips">
          <li><strong>新增 / 修改：</strong>维护文档编号、名称、分类、密级、版本与关键词等。</li>
          <li><strong>附件归档：</strong>在"附件与备注"中上传文档正文或扫描件，详情页可直接打开。</li>
          <li><strong>导入 / 导出：</strong>批量维护文档台账，按文档编号识别重复数据。</li>
          <li><strong>删除：</strong>仅删除台账记录，请谨慎操作已生效文档。</li>
        </ul>
      </div>
      <template #footer>
        <el-button type="primary" @click="showStatusHelp = false">我知道了</el-button>
      </template>
    </el-dialog>

    <!-- 导入 -->
    <ExcelImportDialog
      ref="importRef"
      title="文档台账导入"
      action="/oa/document/importData"
      template-action="/oa/document/importTemplate"
      template-file-name="文档台账导入模板.xlsx"
      update-support-label="如果已存在相同文档编号，则更新该文档数据"
      :column-labels="{ docCode: '文档编号', docName: '文档名称', docType: '文档分类', docLevel: '密级', version: '版本号', author: '编制人', deptName: '所属部门', keywords: '关键词', publishDate: '发布日期', status: '状态', result: '导入结果', errorReason: '失败原因' }"
      :tips="['文档名称为必填项；填写文档编号时按编号识别重复数据', '文档分类/密级/状态请填写字典值（如：状态 0=草稿）', '附件需在页面中逐条上传归档']"
      @success="getList"
    />
  </div>
</template>

<script setup name="OaDocument">
import { listOaDocument, getOaDocument, addOaDocument, updateOaDocument, delOaDocument } from '@/api/oa/document'
import { useDetailCard } from '@/composables/useDetailCard'
import { useColumnResize } from '@/composables/useColumnResize'
import ExcelImportDialog from '@/components/ExcelImportDialog'
import { QuestionFilled } from '@element-plus/icons-vue'

const { proxy } = getCurrentInstance()
const { collapsedCards, toggleCard } = useDetailCard(['e0', 'e1', 'e2', 'v0', 'v1', 'v2'])
const {  colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('oa_document_index')
const { oa_doc_type: docTypeOptions, oa_doc_level: docLevelOptions, oa_doc_status: docStatusOptions } = proxy.useDict('oa_doc_type', 'oa_doc_level', 'oa_doc_status')

const importRef = ref()
const documentList = ref([])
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
  docCode: { label: '文档编号', visible: true },
  docName: { label: '文档名称', visible: true },
  docType: { label: '文档分类', visible: true },
  docLevel: { label: '密级', visible: true },
  version: { label: '版本号', visible: true },
  author: { label: '编制人', visible: false },
  deptName: { label: '所属部门', visible: false },
  keywords: { label: '关键词', visible: false },
  publishDate: { label: '发布日期', visible: true },
  status: { label: '状态', visible: true }
})

const data = reactive({
  form: {},
  queryParams: {
    pageNum: 1, pageSize: 10,
    docCode: undefined, docName: undefined, docType: undefined, docLevel: undefined,
    author: undefined, deptName: undefined, keywords: undefined, status: undefined, params: {}
  },
  rules: {
    docName: [{ required: true, message: '文档名称不能为空', trigger: 'change' }]
  }
})
const { queryParams, form, rules } = toRefs(data)

const activeFilterCount = computed(() => {
  let count = 0
  if (queryParams.value.docName) count++
  if (queryParams.value.docType) count++
  if (queryParams.value.docLevel) count++
  if (queryParams.value.status) count++
  if (queryParams.value.docCode) count++
  if (queryParams.value.author) count++
  if (queryParams.value.deptName) count++
  if (queryParams.value.keywords) count++
  return count
})

function getList() {
  loading.value = true
  listOaDocument(queryParams.value).then(response => {
    documentList.value = response.rows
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
    docCode: undefined, docName: undefined, docType: undefined, docLevel: undefined,
    author: undefined, deptName: undefined, keywords: undefined, status: undefined, params: {}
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
  listOaDocument(query).then(res => {
    const counts = { all: 0, '0': 0, '1': 0, '2': 0 }
    const rows = res.rows || []
    rows.forEach(r => { if (counts[r.status] !== undefined) counts[r.status]++ })
    counts.all = rows.length
    statusCounts.value = counts
  }).catch(() => {})
}

function statusTabClass(value) { return { '0': 'tab-blue', '1': 'tab-green', '2': 'tab-red' }[value] || '' }
function statusBadgeClass(value) { return { '0': 'blue', '1': 'green', '2': 'red' }[value] || 'gray' }
function dictLabel(options, v) {
  if (v === undefined || v === null || v === '') return '-'
  const d = (options || []).find(o => String(o.value) === String(v))
  return d ? d.label : String(v)
}

function handleSelectionChange(selection) {
  ids.value = selection.map(item => item.docId)
  single.value = selection.length !== 1
  multiple.value = !selection.length
}

function reset() {
  form.value = {
    docId: undefined, docCode: undefined, docName: undefined, docType: '0',
    docLevel: '1', version: undefined, author: undefined, deptName: undefined,
    keywords: undefined, publishDate: undefined, status: '0', attachment: undefined, remark: undefined
  }
  proxy.resetForm('docRef')
}

function handleAdd() {
  reset()
  open.value = true
  title.value = '新增文档'
}

function handleUpdate(row) {
  reset()
  const docId = row.docId || ids.value[0]
  getOaDocument(docId).then(response => {
    form.value = response.data
    open.value = true
    title.value = '修改文档'
  })
}

function handleView(row) {
  getOaDocument(row.docId).then(response => {
    viewData.value = response.data || {}
    viewOpen.value = true
  })
}

function submitForm() {
  proxy.$refs['docRef'].validate(valid => {
    if (!valid) return
    if (form.value.docId) {
      updateOaDocument(form.value).then(() => {
        proxy.$modal.msgSuccess('修改成功')
        open.value = false
        getList()
      })
    } else {
      addOaDocument(form.value).then(() => {
        proxy.$modal.msgSuccess('新增成功')
        open.value = false
        getList()
      })
    }
  })
}

function handleDelete(row) {
  const docIds = row.docId ? [row.docId] : ids.value
  proxy.$modal.confirm('是否确认删除选中的文档记录？').then(() => {
    return delOaDocument(docIds.join(','))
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
  proxy.download('oa/document/export', params, `文档台账_${new Date().getTime()}.xlsx`)
}

getList()
</script>
