<template>
  <div class="app-container oa-list-page oa-notice-page">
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
          <label>公告标题</label>
          <div class="control">
            <el-input v-model="queryParams.title" placeholder="请输入公告标题" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <label>公告类型</label>
          <div class="control">
            <el-select v-model="queryParams.noticeType" placeholder="全部" clearable @change="handleQuery">
              <el-option v-for="d in noticeTypeOptions" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field">
          <label>状态</label>
          <div class="control">
            <el-select v-model="queryParams.status" placeholder="全部" clearable @change="handleQuery">
              <el-option v-for="d in noticeStatusOptions" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>重要级别</label>
          <div class="control">
            <el-select v-model="queryParams.priority" placeholder="全部" clearable @change="handleQuery">
              <el-option v-for="d in noticePriorityOptions" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>发布部门</label>
          <div class="control">
            <el-input v-model="queryParams.publishDept" placeholder="请输入发布部门" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>发布人</label>
          <div class="control">
            <el-input v-model="queryParams.publisher" placeholder="请输入发布人" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>发布时间</label>
          <div class="control">
            <el-date-picker v-model="publishRange" type="daterange" range-separator="-" start-placeholder="开始日期" end-placeholder="结束日期" value-format="YYYY-MM-DD" style="width: 100%" />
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
    <div class="surface">
      <div class="status-tabs">
        <div class="tabs-track">
          <button class="status-tab" :class="{ 'is-active': activeStatusTab === 'all' }" @click="handleStatusTabClick('all')">
            <span class="dot"></span><span>全部</span><span class="count">{{ statusCounts.all }}</span>
          </button>
          <button v-for="s in noticeStatusOptions" :key="s.value"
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
          <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['oa:notice:add']">新增</el-button>
          <el-button type="success" plain icon="Edit" :disabled="single" @click="handleUpdate" v-hasPermi="['oa:notice:edit']">修改</el-button>
          <el-button type="danger" plain icon="Delete" :disabled="multiple" @click="handleDelete" v-hasPermi="['oa:notice:remove']">删除</el-button>
          <div class="toolbar-divider"></div>
          <el-button type="warning" plain icon="Download" @click="handleExport" v-hasPermi="['oa:notice:export']">导出</el-button>
          <el-button type="info" plain icon="Upload" @click="handleImport" v-hasPermi="['oa:notice:import']">导入</el-button>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="oa_notice_index"></right-toolbar>
        </div>
      </div>
      <div class="table-wrap">
        <el-table ref="tableRef" v-loading="loading" :data="noticeList" @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd" border class="app-table">
          <el-table-column type="selection" width="55" align="center" />
          <el-table-column label="序号" type="index" width="55" align="center" />
          <el-table-column label="公告标题" prop="title" key="title" align="left" :min-width="colWidth('title', 220)" show-overflow-tooltip resizable v-if="columns.title.visible" />
          <el-table-column label="公告类型" prop="noticeType" key="noticeType" align="center" :width="colWidth('noticeType', 100)" resizable v-if="columns.noticeType.visible">
            <template #default="scope"><dict-tag :options="noticeTypeOptions" :value="scope.row.noticeType" /></template>
          </el-table-column>
          <el-table-column label="重要级别" prop="priority" key="priority" align="center" :width="colWidth('priority', 100)" resizable v-if="columns.priority.visible">
            <template #default="scope"><dict-tag :options="noticePriorityOptions" :value="scope.row.priority" /></template>
          </el-table-column>
          <el-table-column label="发布部门" prop="publishDept" key="publishDept" align="center" :min-width="colWidth('publishDept', 120)" show-overflow-tooltip resizable v-if="columns.publishDept.visible" />
          <el-table-column label="发布人" prop="publisher" key="publisher" align="center" :width="colWidth('publisher', 100)" resizable v-if="columns.publisher.visible" />
          <el-table-column label="发布时间" prop="publishTime" key="publishTime" align="center" :width="colWidth('publishTime', 150)" resizable v-if="columns.publishTime.visible" />
          <el-table-column label="有效期至" prop="expireDate" key="expireDate" align="center" :width="colWidth('expireDate', 110)" resizable v-if="columns.expireDate.visible" />
          <el-table-column label="状态" prop="status" key="status" align="center" :width="colWidth('status', 100)" resizable v-if="columns.status.visible">
            <template #default="scope">
              <span class="badge" :class="statusBadgeClass(scope.row.status)"><span class="dot"></span>{{ dictLabel(noticeStatusOptions, scope.row.status) }}</span>
            </template>
          </el-table-column>
          <el-table-column label="操作" :width="colWidth('操作', 190)" align="center" fixed="right" class-name="col-action" resizable>
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="primary" icon="View" @click="handleView(scope.row)" v-hasPermi="['oa:notice:query']">详情</el-button>
                <el-button link type="primary" icon="Edit" @click="handleUpdate(scope.row)" v-hasPermi="['oa:notice:edit']">修改</el-button>
                <el-button link type="danger" icon="Delete" @click="handleDelete(scope.row)" v-hasPermi="['oa:notice:remove']">删除</el-button>
              </div>
            </template>
          </el-table-column>
        </el-table>
      </div>
      <div class="pagination-container">
        <pagination v-show="total > 0" :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
      </div>
    </div>

    <!-- 新增/修改 -->
    <el-dialog v-model="open" width="860px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/></svg></div>
          <div class="rd-detail-header-main">
            <div class="rd-detail-header-title">{{ title }}</div>
            <div class="rd-detail-header-sub">{{ form.title ? '公告：' + form.title : '维护公司通知、公告与制度文件' }}</div>
          </div>
        </div>
      </template>
      <el-form ref="noticeRef" :model="form" :rules="rules" label-width="110px">
        <div class="rd-page">
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('e0')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg></span>基本信息</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.e0 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.e0">
              <el-row :gutter="20">
                <el-col :span="24">
                  <el-form-item label="公告标题" prop="title"><el-input v-model="form.title" placeholder="请输入公告标题" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="公告类型" prop="noticeType">
                    <el-select v-model="form.noticeType" placeholder="请选择公告类型" style="width: 100%">
                      <el-option v-for="d in noticeTypeOptions" :key="d.value" :label="d.label" :value="d.value" />
                    </el-select>
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="重要级别" prop="priority">
                    <el-select v-model="form.priority" placeholder="请选择重要级别" style="width: 100%">
                      <el-option v-for="d in noticePriorityOptions" :key="d.value" :label="d.label" :value="d.value" />
                    </el-select>
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="发布部门" prop="publishDept"><el-input v-model="form.publishDept" placeholder="请输入发布部门" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="发布人" prop="publisher"><el-input v-model="form.publisher" placeholder="默认为当前用户" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="发布时间" prop="publishTime">
                    <el-date-picker v-model="form.publishTime" type="datetime" value-format="YYYY-MM-DD HH:mm" placeholder="发布后自动记录" style="width: 100%" />
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="有效期至" prop="expireDate">
                    <el-date-picker v-model="form.expireDate" type="date" value-format="YYYY-MM-DD" placeholder="请选择有效期" style="width: 100%" />
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="状态" prop="status">
                    <el-select v-model="form.status" placeholder="请选择状态" style="width: 100%">
                      <el-option v-for="d in noticeStatusOptions" :key="d.value" :label="d.label" :value="d.value" />
                    </el-select>
                  </el-form-item>
                </el-col>
              </el-row>
            </div>
          </section>
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('e1')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 20h9"/><path d="M16.5 3.5a2.121 2.121 0 0 1 3 3L7 19l-4 1 1-4L16.5 3.5z"/></svg></span>公告内容</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.e1 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.e1">
              <el-form-item label="公告内容" prop="content">
                <Editor v-model="form.content" :min-height="220" />
              </el-form-item>
            </div>
          </section>
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('e2')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/></svg></span>附件与备注</div>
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
            <div class="rd-detail-header-title">公告详情</div>
            <div class="rd-detail-header-sub">{{ viewData.title || '' }}</div>
          </div>
        </div>
      </template>
      <div class="rd-page">
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('v0')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg></span>基本信息</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v0 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" style="display:block" v-show="!collapsedCards.v0">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">公告标题</span><div class="rd-value">{{ viewData.title || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">公告类型</span><div class="rd-value"><dict-tag :options="noticeTypeOptions" :value="viewData.noticeType" /></div></div>
              <div class="rd-item"><span class="rd-label">重要级别</span><div class="rd-value"><dict-tag :options="noticePriorityOptions" :value="viewData.priority" /></div></div>
              <div class="rd-item"><span class="rd-label">状态</span><div class="rd-value"><dict-tag :options="noticeStatusOptions" :value="viewData.status" /></div></div>
              <div class="rd-item"><span class="rd-label">发布部门</span><div class="rd-value">{{ viewData.publishDept || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">发布人</span><div class="rd-value">{{ viewData.publisher || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">发布时间</span><div class="rd-value">{{ viewData.publishTime || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">有效期至</span><div class="rd-value">{{ viewData.expireDate || '-' }}</div></div>
            </div>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('v1')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 20h9"/><path d="M16.5 3.5a2.121 2.121 0 0 1 3 3L7 19l-4 1 1-4L16.5 3.5z"/></svg></span>公告内容</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v1 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" style="display:block" v-show="!collapsedCards.v1">
            <div class="rd-value notice-content" v-html="viewData.content || '<span style=\'color:#999\'>暂无内容</span>'"></div>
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
    <el-dialog v-model="showStatusHelp" title="通知公告业务操作说明" width="780px" append-to-body>
      <div class="oa-status-help-content">
        <h4>一、功能说明</h4>
        <div class="help-card help-card-primary">
          <div class="help-card-title">公司公告统一发布</div>
          <div class="help-card-body">
            统一维护公司层面的通知、公告与制度文件，支持草稿保存、发布与撤下，便于全员查阅历史公告。
          </div>
        </div>
        <h4>二、状态说明</h4>
        <div class="help-status-list">
          <div class="help-status-item">
            <span class="badge blue"><span class="dot"></span>草稿</span>
            <p>公告尚未发布，仅管理端可见，可继续编辑。</p>
          </div>
          <div class="help-status-item">
            <span class="badge green"><span class="dot"></span>已发布</span>
            <p>公告正式生效，首次发布时自动记录发布时间。</p>
          </div>
          <div class="help-status-item">
            <span class="badge amber"><span class="dot"></span>已撤下</span>
            <p>公告已下架，不再对外展示，历史记录保留。</p>
          </div>
        </div>
        <h4>三、常见操作</h4>
        <ul class="help-tips">
          <li><strong>新增：</strong>填写标题、类型、级别与正文后保存为草稿或直接发布。</li>
          <li><strong>发布：</strong>状态改为“已发布”后生效，发布时间自动记录（也可手工指定）。</li>
          <li><strong>导入 / 导出：</strong>批量维护公告台账；正文内容不参与导入导出。</li>
          <li><strong>删除：</strong>仅删除台账数据，不会删除历史查阅记录。</li>
        </ul>
      </div>
      <template #footer>
        <el-button type="primary" @click="showStatusHelp = false">我知道了</el-button>
      </template>
    </el-dialog>

    <!-- 导入 -->
    <ExcelImportDialog
      ref="importRef"
      title="通知公告导入"
      action="/oa/notice/importData"
      template-action="/oa/notice/importTemplate"
      template-file-name="通知公告导入模板.xlsx"
      update-support-label="如果已存在相同标题的公告，则更新该公告数据"
      :column-labels="{ title: '公告标题', noticeType: '公告类型', priority: '重要级别', publishDept: '发布部门', publisher: '发布人', publishTime: '发布时间', expireDate: '有效期至', status: '状态', result: '导入结果', errorReason: '失败原因' }"
      :tips="['公告标题为必填项，并用于识别重复数据', '公告类型/级别/状态请填写字典值（如：状态 1=已发布）', '公告正文（富文本）不参与导入导出，导入后请在页面内补充']"
      @success="getList"
    />
  </div>
</template>

<script setup name="OaNotice">
import { listOaNotice, getOaNotice, addOaNotice, updateOaNotice, delOaNotice } from '@/api/oa/notice'
import { useDetailCard } from '@/composables/useDetailCard'
import { useColumnResize } from '@/composables/useColumnResize'
import ExcelImportDialog from '@/components/ExcelImportDialog'
import { QuestionFilled } from '@element-plus/icons-vue'

const { proxy } = getCurrentInstance()
const { collapsedCards, toggleCard } = useDetailCard(['e0', 'e1', 'e2', 'v0', 'v1', 'v2'])
const { colWidth, onHeaderDragEnd, tableRef } = useColumnResize('oa_notice_index')
const { oa_notice_type: noticeTypeOptions, oa_notice_priority: noticePriorityOptions, oa_notice_status: noticeStatusOptions } = proxy.useDict('oa_notice_type', 'oa_notice_priority', 'oa_notice_status')

const importRef = ref()
const noticeList = ref([])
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
const publishRange = ref([])
const activeStatusTab = ref('all')
const statusCounts = ref({ all: 0, '0': 0, '1': 0, '2': 0 })

const columns = ref({
  title: { label: '公告标题', visible: true },
  noticeType: { label: '公告类型', visible: true },
  priority: { label: '重要级别', visible: true },
  publishDept: { label: '发布部门', visible: true },
  publisher: { label: '发布人', visible: true },
  publishTime: { label: '发布时间', visible: true },
  expireDate: { label: '有效期至', visible: false },
  status: { label: '状态', visible: true }
})

const data = reactive({
  form: {},
  queryParams: {
    pageNum: 1, pageSize: 10,
    title: undefined, noticeType: undefined, priority: undefined,
    publishDept: undefined, publisher: undefined, status: undefined, params: {}
  },
  rules: {
    title: [{ required: true, message: '公告标题不能为空', trigger: 'change' }]
  }
})
const { queryParams, form, rules } = toRefs(data)

const activeFilterCount = computed(() => {
  let count = 0
  if (queryParams.value.title) count++
  if (queryParams.value.noticeType) count++
  if (queryParams.value.priority) count++
  if (queryParams.value.publishDept) count++
  if (queryParams.value.publisher) count++
  if (queryParams.value.status) count++
  if (publishRange.value && publishRange.value.length === 2) count++
  return count
})

function getList() {
  loading.value = true
  listOaNotice(queryParams.value).then(response => {
    noticeList.value = response.rows
    total.value = response.total
    loading.value = false
    loadStatusCounts()
  })
}

function handleQuery() {
  showAdvanced.value = false
  proxy.addDateRange(queryParams.value, publishRange.value, 'PublishTime')
  queryParams.value.pageNum = 1
  getList()
}

function resetQuery() {
  queryParams.value = {
    pageNum: 1, pageSize: queryParams.value.pageSize,
    title: undefined, noticeType: undefined, priority: undefined,
    publishDept: undefined, publisher: undefined, status: undefined, params: {}
  }
  publishRange.value = []
  activeStatusTab.value = 'all'
  getList()
}

function handleStatusTabClick(status) {
  activeStatusTab.value = status
  queryParams.value.status = status === 'all' ? undefined : status
  handleQuery()
}

function loadStatusCounts() {
  const query = { ...queryParams.value, pageNum: 1, pageSize: 9999, status: undefined, params: { ...queryParams.value.params } }
  listOaNotice(query).then(res => {
    const counts = { all: 0, '0': 0, '1': 0, '2': 0 }
    const rows = res.rows || []
    rows.forEach(r => { if (counts[r.status] !== undefined) counts[r.status]++ })
    counts.all = rows.length
    statusCounts.value = counts
  }).catch(() => {})
}

function statusTabClass(value) { return { '0': 'tab-blue', '1': 'tab-green', '2': 'tab-amber' }[value] || '' }
function statusBadgeClass(value) { return { '0': 'blue', '1': 'green', '2': 'amber' }[value] || 'gray' }
function dictLabel(options, v) {
  if (v === undefined || v === null || v === '') return '-'
  const d = (options || []).find(o => String(o.value) === String(v))
  return d ? d.label : String(v)
}

function handleSelectionChange(selection) {
  ids.value = selection.map(item => item.noticeId)
  single.value = selection.length !== 1
  multiple.value = !selection.length
}

function reset() {
  form.value = {
    noticeId: undefined, title: undefined, noticeType: '0', priority: '0', content: undefined,
    publishDept: undefined, publisher: undefined, publishTime: undefined, expireDate: undefined,
    status: '0', attachment: undefined, remark: undefined
  }
  proxy.resetForm('noticeRef')
}

function handleAdd() {
  reset()
  open.value = true
  title.value = '新增公告'
}

function handleUpdate(row) {
  reset()
  const noticeId = row.noticeId || ids.value[0]
  getOaNotice(noticeId).then(response => {
    form.value = response.data
    open.value = true
    title.value = '修改公告'
  })
}

function handleView(row) {
  getOaNotice(row.noticeId).then(response => {
    viewData.value = response.data || {}
    viewOpen.value = true
  })
}

function submitForm() {
  proxy.$refs['noticeRef'].validate(valid => {
    if (!valid) return
    if (form.value.noticeId) {
      updateOaNotice(form.value).then(() => {
        proxy.$modal.msgSuccess('修改成功')
        open.value = false
        getList()
      })
    } else {
      addOaNotice(form.value).then(() => {
        proxy.$modal.msgSuccess('新增成功')
        open.value = false
        getList()
      })
    }
  })
}

function handleDelete(row) {
  const noticeIds = row.noticeId ? [row.noticeId] : ids.value
  proxy.$modal.confirm('是否确认删除选中的公告记录？').then(() => {
    return delOaNotice(noticeIds.join(','))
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
  proxy.addDateRange(params, publishRange.value, 'PublishTime')
  proxy.download('oa/notice/export', params, `通知公告_${new Date().getTime()}.xlsx`)
}

getList()
</script>

<style scoped>
.notice-content {
  line-height: 1.8;
  word-break: break-word;
}
</style>
