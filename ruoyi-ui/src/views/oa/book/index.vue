<template>
  <div class="app-container oa-list-page oa-book-page">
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
          <label>图书名称</label>
          <div class="control">
            <el-input v-model="queryParams.bookName" placeholder="请输入图书名称" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <label>图书分类</label>
          <div class="control">
            <el-select v-model="queryParams.bookType" placeholder="全部" clearable @change="handleQuery">
              <el-option v-for="d in bookTypeOptions" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field">
          <label>状态</label>
          <div class="control">
            <el-select v-model="queryParams.status" placeholder="全部" clearable @change="handleQuery">
              <el-option v-for="d in bookStatusOptions" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>图书编号</label>
          <div class="control">
            <el-input v-model="queryParams.bookCode" placeholder="请输入图书编号" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>作者</label>
          <div class="control">
            <el-input v-model="queryParams.author" placeholder="请输入作者" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>出版社</label>
          <div class="control">
            <el-input v-model="queryParams.press" placeholder="请输入出版社" clearable @keyup.enter="handleQuery" />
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
    <div class="surface">
      <div class="status-tabs">
        <div class="tabs-track">
          <button class="status-tab" :class="{ 'is-active': activeStatusTab === 'all' }" @click="handleStatusTabClick('all')">
            <span class="dot"></span><span>全部</span><span class="count">{{ statusCounts.all }}</span>
          </button>
          <button v-for="s in bookStatusOptions" :key="s.value"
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
          <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['oa:book:add']">新增</el-button>
          <el-button type="success" plain icon="Edit" :disabled="single" @click="handleUpdate" v-hasPermi="['oa:book:edit']">修改</el-button>
          <el-button type="danger" plain icon="Delete" :disabled="multiple" @click="handleDelete" v-hasPermi="['oa:book:remove']">删除</el-button>
          <div class="toolbar-divider"></div>
          <el-button type="warning" plain icon="Download" @click="handleExport" v-hasPermi="['oa:book:export']">导出</el-button>
          <el-button type="info" plain icon="Upload" @click="handleImport" v-hasPermi="['oa:book:import']">导入</el-button>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="oa_book_index"></right-toolbar>
        </div>
      </div>
      <div class="table-wrap">
        <el-table ref="tableRef" v-loading="loading" :data="bookList" @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd" border class="app-table">
          <el-table-column type="selection" width="55" align="center" />
          <el-table-column label="序号" type="index" width="55" align="center" />
          <el-table-column label="图书编号" prop="bookCode" key="bookCode" align="center" :width="colWidth('bookCode', 110)" resizable v-if="columns.bookCode.visible" />
          <el-table-column label="图书名称" prop="bookName" key="bookName" align="left" :min-width="colWidth('bookName', 200)" show-overflow-tooltip resizable v-if="columns.bookName.visible" />
          <el-table-column label="图书分类" prop="bookType" key="bookType" align="center" :width="colWidth('bookType', 110)" resizable v-if="columns.bookType.visible">
            <template #default="scope"><dict-tag :options="bookTypeOptions" :value="scope.row.bookType" /></template>
          </el-table-column>
          <el-table-column label="作者" prop="author" key="author" align="center" :min-width="colWidth('author', 110)" show-overflow-tooltip resizable v-if="columns.author.visible" />
          <el-table-column label="出版社" prop="press" key="press" align="center" :min-width="colWidth('press', 140)" show-overflow-tooltip resizable v-if="columns.press.visible" />
          <el-table-column label="馆藏册数" prop="totalQty" key="totalQty" align="center" :width="colWidth('totalQty', 90)" resizable v-if="columns.totalQty.visible" />
          <el-table-column label="可借册数" prop="availableQty" key="availableQty" align="center" :width="colWidth('availableQty', 90)" resizable v-if="columns.availableQty.visible" />
          <el-table-column label="存放位置" prop="location" key="location" align="center" :min-width="colWidth('location', 110)" show-overflow-tooltip resizable v-if="columns.location.visible" />
          <el-table-column label="保管人" prop="keeperName" key="keeperName" align="center" :width="colWidth('keeperName', 90)" resizable v-if="columns.keeperName.visible" />
          <el-table-column label="状态" prop="status" key="status" align="center" :width="colWidth('status', 110)" resizable v-if="columns.status.visible">
            <template #default="scope">
              <span class="badge" :class="statusBadgeClass(scope.row.status)"><span class="dot"></span>{{ dictLabel(bookStatusOptions, scope.row.status) }}</span>
            </template>
          </el-table-column>
          <el-table-column label="操作" :width="colWidth('操作', 190)" align="center" fixed="right" class-name="col-action" resizable>
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="primary" icon="View" @click="handleView(scope.row)" v-hasPermi="['oa:book:query']">详情</el-button>
                <el-button link type="primary" icon="Edit" @click="handleUpdate(scope.row)" v-hasPermi="['oa:book:edit']">修改</el-button>
                <el-button link type="danger" icon="Delete" @click="handleDelete(scope.row)" v-hasPermi="['oa:book:remove']">删除</el-button>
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
          <div class="rd-detail-header-icon"><svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20"/><path d="M6.5 2H20v20H6.5A2.5 2.5 0 0 1 4 19.5v-15A2.5 2.5 0 0 1 6.5 2z"/></svg></div>
          <div class="rd-detail-header-main">
            <div class="rd-detail-header-title">{{ title }}</div>
            <div class="rd-detail-header-sub">{{ form.bookName ? '图书：' + form.bookName : '维护公司图书借阅资源台账' }}</div>
          </div>
        </div>
      </template>
      <el-form ref="bookRef" :model="form" :rules="rules" label-width="110px">
        <div class="rd-page">
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('e0')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20"/><path d="M6.5 2H20v20H6.5A2.5 2.5 0 0 1 4 19.5v-15A2.5 2.5 0 0 1 6.5 2z"/></svg></span>基本信息</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.e0 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.e0">
              <el-row :gutter="20">
                <el-col :span="12">
                  <el-form-item label="图书编号" prop="bookCode"><el-input v-model="form.bookCode" placeholder="留空则自动生成" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="图书名称" prop="bookName"><el-input v-model="form.bookName" placeholder="请输入图书名称" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="图书分类" prop="bookType">
                    <el-select v-model="form.bookType" placeholder="请选择图书分类" style="width: 100%">
                      <el-option v-for="d in bookTypeOptions" :key="d.value" :label="d.label" :value="d.value" />
                    </el-select>
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="作者" prop="author"><el-input v-model="form.author" placeholder="请输入作者" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="出版社" prop="press"><el-input v-model="form.press" placeholder="请输入出版社" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="ISBN" prop="isbn"><el-input v-model="form.isbn" placeholder="请输入ISBN" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="出版日期" prop="publishDate">
                    <el-date-picker v-model="form.publishDate" type="date" value-format="YYYY-MM-DD" placeholder="请选择出版日期" style="width: 100%" />
                  </el-form-item>
                </el-col>
              </el-row>
            </div>
          </section>
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('e1')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 16V8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16z"/></svg></span>馆藏与保管</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.e1 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.e1">
              <el-row :gutter="20">
                <el-col :span="12">
                  <el-form-item label="馆藏册数" prop="totalQty"><el-input-number v-model="form.totalQty" :min="1" controls-position="right" style="width: 100%" @change="onTotalQtyChange" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="可借册数" prop="availableQty"><el-input-number v-model="form.availableQty" :min="0" :max="form.totalQty" controls-position="right" style="width: 100%" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="存放位置" prop="location"><el-input v-model="form.location" placeholder="如：图书角A区" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="保管人" prop="keeperName"><el-input v-model="form.keeperName" placeholder="请输入保管人" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="状态" prop="status">
                    <el-select v-model="form.status" placeholder="请选择状态" style="width: 100%">
                      <el-option v-for="d in bookStatusOptions" :key="d.value" :label="d.label" :value="d.value" />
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
          <div class="rd-detail-header-icon"><svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20"/><path d="M6.5 2H20v20H6.5A2.5 2.5 0 0 1 4 19.5v-15A2.5 2.5 0 0 1 6.5 2z"/></svg></div>
          <div class="rd-detail-header-main">
            <div class="rd-detail-header-title">图书详情</div>
            <div class="rd-detail-header-sub">{{ viewData.bookName || '' }}</div>
          </div>
        </div>
      </template>
      <div class="rd-page">
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('v0')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20"/><path d="M6.5 2H20v20H6.5A2.5 2.5 0 0 1 4 19.5v-15A2.5 2.5 0 0 1 6.5 2z"/></svg></span>基本信息</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v0 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" style="display:block" v-show="!collapsedCards.v0">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">图书编号</span><div class="rd-value">{{ viewData.bookCode || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">图书名称</span><div class="rd-value">{{ viewData.bookName || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">图书分类</span><div class="rd-value"><dict-tag :options="bookTypeOptions" :value="viewData.bookType" /></div></div>
              <div class="rd-item"><span class="rd-label">作者</span><div class="rd-value">{{ viewData.author || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">出版社</span><div class="rd-value">{{ viewData.press || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">ISBN</span><div class="rd-value">{{ viewData.isbn || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">出版日期</span><div class="rd-value">{{ viewData.publishDate || '-' }}</div></div>
            </div>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('v1')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 16V8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16z"/></svg></span>馆藏与保管</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v1 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" style="display:block" v-show="!collapsedCards.v1">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">馆藏册数</span><div class="rd-value">{{ viewData.totalQty ?? '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">可借册数</span><div class="rd-value">{{ viewData.availableQty ?? '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">存放位置</span><div class="rd-value">{{ viewData.location || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">保管人</span><div class="rd-value">{{ viewData.keeperName || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">状态</span><div class="rd-value"><dict-tag :options="bookStatusOptions" :value="viewData.status" /></div></div>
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
    <el-dialog v-model="showStatusHelp" title="图书台账业务操作说明" width="780px" append-to-body>
      <div class="oa-status-help-content">
        <h4>一、功能说明</h4>
        <div class="help-card help-card-primary">
          <div class="help-card-title">公司图书资源统一管理</div>
          <div class="help-card-body">
            统一登记公司图书资源，维护分类、馆藏册数与可借册数，员工借阅前请先核对可借册数。
          </div>
        </div>
        <h4>二、状态说明</h4>
        <div class="help-status-list">
          <div class="help-status-item">
            <span class="badge green"><span class="dot"></span>在库可借</span>
            <p>存在可借册数，可正常办理借阅。</p>
          </div>
          <div class="help-status-item">
            <span class="badge amber"><span class="dot"></span>已全部借出</span>
            <p>可借册数为 0，系统按可借册数自动判定。</p>
          </div>
          <div class="help-status-item">
            <span class="badge gray"><span class="dot"></span>停用</span>
            <p>图书下架或遗失销账，不再参与借阅。</p>
          </div>
        </div>
        <h4>三、常见操作</h4>
        <ul class="help-tips">
          <li><strong>新增 / 修改：</strong>维护图书编号、名称、分类、馆藏与可借册数等。</li>
          <li><strong>状态联动：</strong>可借册数修改后，在库/借出状态自动刷新（停用状态除外）。</li>
          <li><strong>导入 / 导出：</strong>批量维护图书台账，按图书编号识别重复数据。</li>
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
      title="图书台账导入"
      action="/oa/book/importData"
      template-action="/oa/book/importTemplate"
      template-file-name="图书台账导入模板.xlsx"
      update-support-label="如果已存在相同图书编号，则更新该图书数据"
      :column-labels="{ bookCode: '图书编号', bookName: '图书名称', bookType: '图书分类', author: '作者', press: '出版社', isbn: 'ISBN', publishDate: '出版日期', totalQty: '馆藏册数', availableQty: '可借册数', location: '存放位置', keeperName: '保管人', status: '状态', result: '导入结果', errorReason: '失败原因' }"
      :tips="['图书名称为必填项；填写图书编号时按编号识别重复数据', '图书分类/状态请填写字典值（如：状态 0=在库可借）', '可借册数不能大于馆藏册数，否则导入失败']"
      @success="getList"
    />
  </div>
</template>

<script setup name="OaBook">
import { listOaBook, getOaBook, addOaBook, updateOaBook, delOaBook } from '@/api/oa/book'
import { useDetailCard } from '@/composables/useDetailCard'
import { useColumnResize } from '@/composables/useColumnResize'
import ExcelImportDialog from '@/components/ExcelImportDialog'
import { QuestionFilled } from '@element-plus/icons-vue'

const { proxy } = getCurrentInstance()
const { collapsedCards, toggleCard } = useDetailCard(['e0', 'e1', 'e2', 'v0', 'v1', 'v2'])
const { colWidth, onHeaderDragEnd, tableRef } = useColumnResize('oa_book_index')
const { oa_book_type: bookTypeOptions, oa_book_status: bookStatusOptions } = proxy.useDict('oa_book_type', 'oa_book_status')

const importRef = ref()
const bookList = ref([])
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
  bookCode: { label: '图书编号', visible: true },
  bookName: { label: '图书名称', visible: true },
  bookType: { label: '图书分类', visible: true },
  author: { label: '作者', visible: true },
  press: { label: '出版社', visible: false },
  totalQty: { label: '馆藏册数', visible: true },
  availableQty: { label: '可借册数', visible: true },
  location: { label: '存放位置', visible: true },
  keeperName: { label: '保管人', visible: false },
  status: { label: '状态', visible: true }
})

const data = reactive({
  form: {},
  queryParams: {
    pageNum: 1, pageSize: 10,
    bookCode: undefined, bookName: undefined, bookType: undefined, author: undefined,
    press: undefined, location: undefined, keeperName: undefined, status: undefined, params: {}
  },
  rules: {
    bookName: [{ required: true, message: '图书名称不能为空', trigger: 'change' }],
    totalQty: [{ required: true, message: '馆藏册数不能为空', trigger: 'change' }]
  }
})
const { queryParams, form, rules } = toRefs(data)

const activeFilterCount = computed(() => {
  let count = 0
  if (queryParams.value.bookName) count++
  if (queryParams.value.bookType) count++
  if (queryParams.value.status) count++
  if (queryParams.value.bookCode) count++
  if (queryParams.value.author) count++
  if (queryParams.value.press) count++
  if (queryParams.value.keeperName) count++
  return count
})

/** 馆藏册数变化时，可借册数同步补满 */
function onTotalQtyChange(val) {
  if (form.value.availableQty === undefined || form.value.availableQty > val) {
    form.value.availableQty = val
  }
}

function getList() {
  loading.value = true
  listOaBook(queryParams.value).then(response => {
    bookList.value = response.rows
    total.value = response.total
    loading.value = false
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
    bookCode: undefined, bookName: undefined, bookType: undefined, author: undefined,
    press: undefined, location: undefined, keeperName: undefined, status: undefined, params: {}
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
  listOaBook(query).then(res => {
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
  ids.value = selection.map(item => item.bookId)
  single.value = selection.length !== 1
  multiple.value = !selection.length
}

function reset() {
  form.value = {
    bookId: undefined, bookCode: undefined, bookName: undefined, bookType: '0',
    author: undefined, press: undefined, isbn: undefined, publishDate: undefined,
    totalQty: 1, availableQty: 1, location: undefined, keeperName: undefined,
    status: '0', attachment: undefined, remark: undefined
  }
  proxy.resetForm('bookRef')
}

function handleAdd() {
  reset()
  open.value = true
  title.value = '新增图书'
}

function handleUpdate(row) {
  reset()
  const bookId = row.bookId || ids.value[0]
  getOaBook(bookId).then(response => {
    form.value = response.data
    open.value = true
    title.value = '修改图书'
  })
}

function handleView(row) {
  getOaBook(row.bookId).then(response => {
    viewData.value = response.data || {}
    viewOpen.value = true
  })
}

function submitForm() {
  proxy.$refs['bookRef'].validate(valid => {
    if (!valid) return
    if (form.value.bookId) {
      updateOaBook(form.value).then(() => {
        proxy.$modal.msgSuccess('修改成功')
        open.value = false
        getList()
      })
    } else {
      addOaBook(form.value).then(() => {
        proxy.$modal.msgSuccess('新增成功')
        open.value = false
        getList()
      })
    }
  })
}

function handleDelete(row) {
  const bookIds = row.bookId ? [row.bookId] : ids.value
  proxy.$modal.confirm('是否确认删除选中的图书记录？').then(() => {
    return delOaBook(bookIds.join(','))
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
  proxy.download('oa/book/export', params, `图书台账_${new Date().getTime()}.xlsx`)
}

getList()
</script>
