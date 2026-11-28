<template>
  <div class="app-container mms-tool-page">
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
        <div class="field"><label>用具编号</label><div class="control"><el-input v-model="queryParams.toolCode" placeholder="请输入" clearable @keyup.enter="handleQuery"><template #prefix><el-icon><Search /></el-icon></template></el-input></div></div>
        <div class="field"><label>用具名称</label><div class="control"><el-input v-model="queryParams.toolName" placeholder="请输入" clearable @keyup.enter="handleQuery" /></div></div>
        <div class="field">
          <label>用具分类</label>
          <div class="control is-select">
            <el-select v-model="queryParams.category" placeholder="全部" clearable @change="handleQuery">
              <el-option v-for="d in mms_tool_category" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field">
          <label>用具状态</label>
          <div class="control is-select">
            <el-select v-model="queryParams.status" placeholder="全部" clearable @change="handleQuery">
              <el-option v-for="d in mms_tool_status" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>保管人</label>
          <div class="control"><el-input v-model="queryParams.keeper" placeholder="请输入" clearable @keyup.enter="handleQuery" /></div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>创建日期</label>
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

    <!-- ===== Table Section ===== -->
    <div class="surface list-surface">
      <!-- Status Tabs -->
      <div class="status-tabs">
        <div class="tabs-track">
          <button class="status-tab" :class="{ 'is-active': activeStatusTab === 'all' }" @click="handleStatusTabClick('all')">
            <span class="dot"></span><span>全部</span><span class="count">{{ statusCounts.all || 0 }}</span>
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
          <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['mms:tool:add']">新增</el-button>
          <el-button type="success" plain icon="Edit" :disabled="single" @click="handleUpdate" v-hasPermi="['mms:tool:edit']">修改</el-button>
          <el-button type="danger" plain icon="Delete" :disabled="multiple" @click="handleDelete" v-hasPermi="['mms:tool:remove']">删除</el-button>
          <div class="toolbar-divider"></div>
          <el-button type="warning" plain icon="Download" @click="handleExport" v-hasPermi="['mms:tool:export']">导出</el-button>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="mms_tool_columns" />
        </div>
      </div>

      <!-- Table -->
      <div class="table-wrap">
        <el-table ref="tableRef" v-loading="loading" :data="dataList" border @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd" class="app-table">
          <el-table-column type="selection" width="55" align="center" />
          <el-table-column type="index" label="序号" key="序号" :width="colWidth('序号', 85)" align="center" resizable />
          <el-table-column label="用具编号" prop="toolCode" key="toolCode" :width="colWidth('toolCode', 140)" resizable align="center" v-if="columns.toolCode.visible" />
          <el-table-column label="用具名称" prop="toolName" key="toolName" :min-width="colWidth('toolName', 160)" show-overflow-tooltip resizable align="center" v-if="columns.toolName.visible" />
          <el-table-column label="用具分类" prop="category" key="category" :width="colWidth('category', 110)" resizable align="center" v-if="columns.category.visible">
            <template #default="scope"><span class="badge violet">{{ categoryLabel(scope.row.category) }}</span></template>
          </el-table-column>
          <el-table-column label="规格型号" prop="spec" key="spec" :width="colWidth('spec', 130)" show-overflow-tooltip resizable align="center" v-if="columns.spec.visible" />
          <el-table-column label="单位" prop="unit" key="unit" :width="colWidth('unit', 80)" resizable align="center" v-if="columns.unit.visible" />
          <el-table-column label="数量" prop="totalQty" key="totalQty" :width="colWidth('totalQty', 80)" resizable align="center" v-if="columns.totalQty.visible" />
          <el-table-column label="用具状态" prop="status" key="status" :width="colWidth('status', 100)" resizable align="center" v-if="columns.status.visible">
            <template #default="scope">
              <span class="badge" :class="badgeClass(scope.row.status)">
                <span class="dot"></span>{{ statusLabel(scope.row.status) }}
              </span>
            </template>
          </el-table-column>
          <el-table-column label="存放位置" prop="keepLocation" key="keepLocation" :min-width="colWidth('keepLocation', 120)" show-overflow-tooltip resizable align="center" v-if="columns.keepLocation.visible" />
          <el-table-column label="保管人" prop="keeper" key="keeper" :width="colWidth('keeper', 100)" resizable align="center" v-if="columns.keeper.visible" />
          <el-table-column label="购置日期" prop="purchaseDate" key="purchaseDate" :width="colWidth('purchaseDate', 110)" resizable align="center" v-if="columns.purchaseDate.visible" />
          <el-table-column label="创建时间" prop="createTime" key="createTime" :width="colWidth('createTime', 160)" resizable align="center" v-if="columns.createTime.visible">
            <template #default="scope"><span>{{ parseTime(scope.row.createTime) }}</span></template>
          </el-table-column>
          <el-table-column label="操作" width="140" align="center" fixed="right" class-name="col-action">
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="primary" icon="View" @click="handleView(scope.row)">查看</el-button>
                <el-button link type="primary" icon="Edit" @click="handleUpdate(scope.row)" v-hasPermi="['mms:tool:edit']">修改</el-button>
                <el-button link type="danger" icon="Delete" @click="handleDelete(scope.row)" v-hasPermi="['mms:tool:remove']">删除</el-button>
              </div>
            </template>
          </el-table-column>
        </el-table>
      </div>

      <pagination :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
    </div>

    <!-- ===== 编辑弹窗 ===== -->
    <el-dialog v-model="open" width="700px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14.7 6.3a1 1 0 0 0 0 1.4l1.6 1.6a1 1 0 0 0 1.4 0l3.77-3.77a6 6 0 0 1-7.94 7.94l-6.91 6.91a2.12 2.12 0 0 1-3-3l6.91-6.91a6 6 0 0 1 7.94-7.94l-3.76-3.76z"/></svg></div>
          <span class="rd-detail-header-title">{{ title }}</span>
        </div>
      </template>
      <el-form ref="formRef" :model="form" :rules="rules" label-width="120px">
        <div class="rd-page">
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('c0')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="18" height="18" rx="2" ry="2"/><line x1="9" y1="3" x2="9" y2="21"/><line x1="15" y1="3" x2="15" y2="21"/></svg></span>基本信息</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c0 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
            <div class="rd-card-body" v-show="!collapsedCards.c0">
              <el-row :gutter="20">
                <el-col :span="12">
                  <el-form-item label="用具编号" prop="toolCode">
                    <el-input v-model="form.toolCode" placeholder="保存时自动生成" readonly />
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="用具名称" prop="toolName">
                    <el-input v-model="form.toolName" placeholder="请输入" />
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="用具分类" prop="category">
                    <el-select v-model="form.category" placeholder="请选择" style="width: 100%">
                      <el-option v-for="d in mms_tool_category" :key="d.value" :label="d.label" :value="d.value" />
                    </el-select>
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="规格型号" prop="spec">
                    <el-input v-model="form.spec" placeholder="请输入" />
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="单位" prop="unit">
                    <el-input v-model="form.unit" placeholder="如：台、把、套" />
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="数量" prop="totalQty">
                    <el-input-number v-model="form.totalQty" :min="1" :precision="0" style="width: 100%" />
                  </el-form-item>
                </el-col>
              </el-row>
            </div>
          </section>
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('c1')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><polyline points="12 6 12 12 16 14"/></svg></span>管理信息</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c1 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
            <div class="rd-card-body" v-show="!collapsedCards.c1">
              <el-row :gutter="20">
                <el-col :span="12">
                  <el-form-item label="用具状态" prop="status">
                    <el-select v-model="form.status" placeholder="请选择" style="width: 100%">
                      <el-option v-for="d in mms_tool_status" :key="d.value" :label="d.label" :value="d.value" />
                    </el-select>
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="存放位置" prop="keepLocation">
                    <el-input v-model="form.keepLocation" placeholder="请输入" />
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="保管人" prop="keeper">
                    <el-input v-model="form.keeper" placeholder="请输入" />
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="购置日期" prop="purchaseDate">
                    <el-date-picker v-model="form.purchaseDate" type="date" value-format="YYYY-MM-DD" placeholder="选择日期" style="width: 100%" />
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="单价(元)" prop="price">
                    <el-input-number v-model="form.price" :min="0" :precision="2" :step="100" style="width: 100%" />
                  </el-form-item>
                </el-col>
              </el-row>
            </div>
          </section>
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('c2')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg></span>其他信息</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c2 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
            <div class="rd-card-body" v-show="!collapsedCards.c2">
              <el-form-item label="备注" prop="remark">
                <el-input v-model="form.remark" type="textarea" :rows="2" placeholder="请输入" />
              </el-form-item>
            </div>
          </section>
        </div>
      </el-form>
      <template #footer>
        <el-button type="primary" @click="submitForm">确 定</el-button>
        <el-button @click="cancel">取 消</el-button>
      </template>
    </el-dialog>

    <!-- ===== 查看详情弹窗 ===== -->
    <el-dialog v-model="viewOpen" width="700px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14.7 6.3a1 1 0 0 0 0 1.4l1.6 1.6a1 1 0 0 0 1.4 0l3.77-3.77a6 6 0 0 1-7.94 7.94l-6.91 6.91a2.12 2.12 0 0 1-3-3l6.91-6.91a6 6 0 0 1 7.94-7.94l-3.76-3.76z"/></svg></div>
          <span class="rd-detail-header-title">用具台账详情</span>
          <div class="rd-detail-header-sub" v-if="viewData.toolCode">
            <div class="rd-detail-header-divider"></div>
            <span class="rd-detail-header-no">编号：{{ viewData.toolCode }}</span>
          </div>
        </div>
      </template>
      <div class="rd-page">
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('vc0')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="18" height="18" rx="2" ry="2"/><line x1="9" y1="3" x2="9" y2="21"/><line x1="15" y1="3" x2="15" y2="21"/></svg></span>基本信息</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.vc0 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
          <div class="rd-card-body" v-show="!collapsedCards.vc0" style="display:block">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">用具编号</span><div class="rd-value">{{ viewData.toolCode || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">用具名称</span><div class="rd-value">{{ viewData.toolName || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">用具分类</span><div class="rd-value"><dict-tag :options="mms_tool_category" :value="viewData.category" /></div></div>
              <div class="rd-item"><span class="rd-label">规格型号</span><div class="rd-value">{{ viewData.spec || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">单位</span><div class="rd-value">{{ viewData.unit || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">数量</span><div class="rd-value">{{ viewData.totalQty != null ? viewData.totalQty : '-' }}</div></div>
            </div>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('vc1')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><polyline points="12 6 12 12 16 14"/></svg></span>管理信息</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.vc1 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
          <div class="rd-card-body" v-show="!collapsedCards.vc1" style="display:block">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">用具状态</span><div class="rd-value"><dict-tag :options="mms_tool_status" :value="viewData.status" /></div></div>
              <div class="rd-item"><span class="rd-label">存放位置</span><div class="rd-value">{{ viewData.keepLocation || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">保管人</span><div class="rd-value">{{ viewData.keeper || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">购置日期</span><div class="rd-value">{{ viewData.purchaseDate || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">单价(元)</span><div class="rd-value">{{ viewData.price != null ? viewData.price : '-' }}</div></div>
            </div>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('vc2')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg></span>其他信息</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.vc2 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
          <div class="rd-card-body" v-show="!collapsedCards.vc2" style="display:block">
            <div class="rd-grid">
              <div class="rd-item rd-item--full"><span class="rd-label">备注</span><div class="rd-value">{{ viewData.remark || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">创建时间</span><div class="rd-value">{{ viewData.createTime || '-' }}</div></div>
            </div>
          </div>
        </section>
      </div>
      <template #footer><el-button @click="viewOpen = false">关 闭</el-button></template>
    </el-dialog>

    <!-- ===== 业务操作说明对话框 ===== -->
    <el-dialog v-model="showStatusHelp" title="用具管理业务操作说明" width="820px" append-to-body>
      <div class="status-help-content">
        <h4>一、用具管理释义</h4>
        <div class="highlight-card highlight-primary">
          <div class="highlight-card-title">什么是用具管理？</div>
          <div class="highlight-card-body">
            <strong>用具管理（Tool Management）</strong>是生产管控中对生产用具、计量器具、安全防护用品等实物资产进行台账登记的管理功能，记录用具的编号、分类、规格、数量、状态、存放位置和保管人信息。<br/><br/>
            用具台账帮助企业掌握用具的分布与使用情况，为用具的维护、盘点和报废提供数据依据。
          </div>
        </div>
        <h4>二、状态流转图</h4>
        <div class="status-flow">
          <div class="flow-item"><el-tag type="success">在用</el-tag><el-icon class="flow-arrow"><ArrowRight /></el-icon><el-tag size="small" type="info">闲置</el-tag><el-icon class="flow-arrow"><ArrowRight /></el-icon></div>
          <div class="flow-item"><el-tag type="warning">维修中</el-tag><el-icon class="flow-arrow"><ArrowRight /></el-icon><el-tag size="small" type="danger">报废</el-tag></div>
        </div>
        <h4>三、各状态说明</h4>
        <el-descriptions :column="1" border>
          <el-descriptions-item label="在用">用具正在生产或日常工作中使用</el-descriptions-item>
          <el-descriptions-item label="闲置">用具暂未投入使用，可随时调配</el-descriptions-item>
          <el-descriptions-item label="维修中">用具损坏正在维修，暂不可用</el-descriptions-item>
          <el-descriptions-item label="报废">用具已报废退出使用，仅保留台账记录</el-descriptions-item>
        </el-descriptions>
        <h4>四、重点业务规则</h4>
        <div class="highlight-card highlight-warning">
          <div class="highlight-card-title">核心规则</div>
          <div class="highlight-card-body">
            <p>• <strong>用具编号：</strong>保存时按编码规则自动生成（前缀 GJ），不可手工修改</p>
            <p>• <strong>用具分类：</strong>分为生产用具、计量器具、安全防护、办公用具、其他</p>
            <p>• <strong>用具状态：</strong>新登记用具默认为"在用"，状态可随时调整</p>
            <p>• <strong>数量：</strong>同型号用具可合并登记一条台账，数量登记实际件数</p>
          </div>
        </div>
        <h4>五、业务操作流程</h4>
        <el-timeline>
          <el-timeline-item type="primary" :hollow="true"><strong>登记台账：</strong>点击「新增」登记用具，填写用具名称、分类、规格等信息，编号自动生成</el-timeline-item>
          <el-timeline-item type="warning" :hollow="true"><strong>状态维护：</strong>用具闲置、维修、报废时及时更新用具状态</el-timeline-item>
          <el-timeline-item type="danger" :hollow="true"><strong>台账清理：</strong>错误或重复的台账记录可删除，删除为逻辑删除不影响历史追溯</el-timeline-item>
        </el-timeline>
      </div>
      <template #footer>
        <el-button type="primary" @click="showStatusHelp = false">我知道了</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup name="MmsTool">
import { listTool, getTool, addTool, updateTool, delTool } from "@/api/mms/tool";
import { useColumnResize } from '@/composables/useColumnResize'
import { useDetailCard } from '@/composables/useDetailCard'
import { Search, Filter, RefreshLeft, ArrowRight, ArrowDown, WarningFilled } from '@element-plus/icons-vue'

const { proxy } = getCurrentInstance();
const { mms_tool_category, mms_tool_status } = proxy.useDict("mms_tool_category", "mms_tool_status");
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('mms_tool_index')
const { collapsedCards, toggleCard } = useDetailCard(["c0","c1","c2","vc0","vc1","vc2"])

const dataList = ref([]);
const open = ref(false);
const viewOpen = ref(false);
const viewData = ref({});
const loading = ref(true);
const showSearch = ref(true);
const showAdvanced = ref(false);
const ids = ref([]);
const single = ref(true);
const multiple = ref(true);
const total = ref(0);
const title = ref("");
const dateRange = ref([]);
const activeStatusTab = ref("all");
const statusCounts = ref({});
const showStatusHelp = ref(false);

// 状态标签列表
const statusTabList = computed(() => {
  if (!mms_tool_status.value) return [];
  return mms_tool_status.value.map(d => ({ label: d.label, value: d.value }));
});

// 列显隐配置
const defaultColumns = {
  toolCode: { label: '用具编号', visible: true },
  toolName: { label: '用具名称', visible: true },
  category: { label: '用具分类', visible: true },
  spec: { label: '规格型号', visible: true },
  unit: { label: '单位', visible: true },
  totalQty: { label: '数量', visible: true },
  status: { label: '用具状态', visible: true },
  keepLocation: { label: '存放位置', visible: true },
  keeper: { label: '保管人', visible: true },
  purchaseDate: { label: '购置日期', visible: true },
  createTime: { label: '创建时间', visible: true }
}

function loadColumnVisibility() {
  try {
    const saved = localStorage.getItem('mms_tool_columns')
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

// 当前已选筛选条件数
const activeFilterCount = computed(() => {
  let count = 0;
  if (queryParams.value.toolName) count++;
  if (queryParams.value.toolCode) count++;
  if (queryParams.value.category) count++;
  if (queryParams.value.status) count++;
  if (queryParams.value.keeper) count++;
  if (dateRange.value && dateRange.value.length === 2) count++;
  return count;
});

const data = reactive({
  form: {},
  queryParams: { pageNum: 1, pageSize: 10, toolCode: undefined, toolName: undefined, category: undefined, status: undefined, keeper: undefined, params: {} },
  rules: {
    toolName: [{ required: true, message: "请输入用具名称", trigger: "blur" }],
    category: [{ required: true, message: "请选择用具分类", trigger: "change" }],
    totalQty: [{ required: true, message: "请输入数量", trigger: "blur" }]
  }
});

const { queryParams, form, rules } = toRefs(data);

function getList() {
  loading.value = true;
  listTool(proxy.addDateRange(queryParams.value, dateRange.value)).then(response => {
    dataList.value = response.rows;
    total.value = response.total;
    loading.value = false;
    applySavedWidths();
    loadStatusCounts();
  });
}

function loadStatusCounts() {
  const baseQuery = { pageNum: 1, pageSize: 999 };
  if (queryParams.value.toolName) baseQuery.toolName = queryParams.value.toolName;
  if (queryParams.value.toolCode) baseQuery.toolCode = queryParams.value.toolCode;
  if (queryParams.value.category) baseQuery.category = queryParams.value.category;
  if (queryParams.value.keeper) baseQuery.keeper = queryParams.value.keeper;
  listTool(proxy.addDateRange(baseQuery, dateRange.value)).then(res => {
    const counts = { all: res.total };
    if (mms_tool_status.value) {
      mms_tool_status.value.forEach(d => { counts[d.value] = 0; });
      (res.rows || []).forEach(r => { if (counts[r.status] !== undefined) counts[r.status]++; });
    }
    statusCounts.value = counts;
  }).catch(() => {});
}

function handleQuery() {
  showAdvanced.value = false;
  queryParams.value.pageNum = 1;
  getList();
}

function resetQuery() {
  queryParams.value.toolName = undefined;
  queryParams.value.toolCode = undefined;
  queryParams.value.category = undefined;
  queryParams.value.status = undefined;
  queryParams.value.keeper = undefined;
  dateRange.value = [];
  queryParams.value.params = {};
  activeStatusTab.value = 'all';
  handleQuery();
}

function handleStatusTabClick(status) {
  activeStatusTab.value = status;
  queryParams.value.status = status === "all" ? undefined : status;
  handleQuery();
}

function handleSelectionChange(selection) {
  ids.value = selection.map(item => item.toolId);
  single.value = selection.length !== 1;
  multiple.value = !selection.length;
}

function reset() {
  form.value = {
    toolId: undefined,
    toolCode: undefined,
    toolName: undefined,
    category: undefined,
    spec: undefined,
    unit: undefined,
    totalQty: 1,
    status: '1',
    keepLocation: undefined,
    keeper: undefined,
    purchaseDate: undefined,
    price: undefined,
    remark: undefined,
  };
  proxy.resetForm("formRef");
}

function handleAdd() {
  reset();
  open.value = true;
  title.value = "新增用具";
}

function handleUpdate(row) {
  reset();
  const id = row.toolId || ids.value[0];
  getTool(id).then(response => {
    form.value = response.data;
    open.value = true;
    title.value = "修改用具";
  });
}

function handleView(row) {
  const id = row.toolId || ids.value[0];
  getTool(id).then(response => {
    viewData.value = response.data;
    viewOpen.value = true;
  });
}

function submitForm() {
  proxy.$refs["formRef"].validate(valid => {
    if (valid) {
      if (form.value.toolId != null) {
        updateTool(form.value).then(response => {
          proxy.$modal.msgSuccess("修改成功");
          open.value = false;
          getList();
        });
      } else {
        addTool(form.value).then(response => {
          proxy.$modal.msgSuccess("新增成功");
          open.value = false;
          getList();
        });
      }
    }
  });
}

function cancel() {
  open.value = false;
  reset();
}

function handleDelete(row) {
  const delIds = row.toolId || ids.value;
  proxy.$modal.confirm('是否确认删除选中的用具台账？').then(function() {
    return delTool(delIds);
  }).then(() => {
    getList(); loadStatusCounts();
    proxy.$modal.msgSuccess("删除成功");
  }).catch(() => {});
}

function handleExport() {
  proxy.download("mms/tool/export", proxy.withExportIds({ ...queryParams.value }, ids.value, 'toolId'), `tool_${new Date().getTime()}.xlsx`);
}

// ===== 字典辅助函数 =====
function statusLabel(status) {
  if (status === null || status === undefined || status === '') return '—';
  if (!mms_tool_status.value) return '—';
  const item = mms_tool_status.value.find(d => d.value == status);
  return item ? item.label : '—';
}

function badgeClass(status) {
  const map = {
    '1': 'green',    // 在用
    '2': 'gray',     // 闲置
    '3': 'amber',    // 维修中
    '4': 'red'       // 报废
  };
  return map[status] || 'gray';
}

function categoryLabel(category) {
  if (category === null || category === undefined || category === '') return '—';
  if (!mms_tool_category.value) return '—';
  const item = mms_tool_category.value.find(d => d.value == category);
  return item ? item.label : '—';
}

function statusTabClass(value) {
  const map = {
    '1': 'tab-done',
    '2': 'tab-void',
    '3': 'tab-pending',
    '4': 'tab-cancel'
  };
  return map[value] || '';
}

getList();
</script>

<style src="@/composables/mms-list-styles.scss" lang="scss" scoped></style>
<style scoped>
.mms-tool-page{padding-top:10px;--brand-50:#eef2ff;--brand-100:#e0e7ff;--brand-200:#c7d2fe;--brand-500:#6366f1;--brand-600:#4f46e5;--brand-700:#4338ca;--ink-900:#0f172a;--ink-700:#334155;--ink-500:#64748b;--ink-400:#94a3b8;--ink-300:#cbd5e1;--ink-200:#e2e8f0;--ink-100:#f1f5f9;--ink-50:#f8fafc;--amber-50:#fffbeb;--amber-500:#f59e0b;--amber-700:#b45309;--blue-50:#eff6ff;--blue-500:#3b82f6;--blue-700:#1d4ed8;--green-50:#ecfdf5;--green-500:#10b981;--green-700:#047857;--red-50:#fef2f2;--red-500:#ef4444;--red-700:#b91c1c;--r-sm:6px;--r-md:10px;--r-lg:14px;--shadow-card:0 1px 0 rgba(15,23,42,.04),0 1px 2px rgba(15,23,42,.04);--ease-out:cubic-bezier(.16,.84,.44,1);font-feature-settings:"tnum" 1;color:var(--ink-900)}

/* 操作列按钮对齐 */
:deep(.col-action) { padding: 6px 4px !important; }
:deep(.col-action .cell) { display: flex; justify-content: center; padding: 0; }
.action-btn-row { display: inline-flex; flex-wrap: wrap; justify-content: center; gap: 0; }
:deep(.col-action .el-button) { padding: 2px 4px; margin: 0 2px; white-space: nowrap; justify-content: center; }
:deep(.col-action .el-button + .el-button) { margin-left: 2px; }
</style>
