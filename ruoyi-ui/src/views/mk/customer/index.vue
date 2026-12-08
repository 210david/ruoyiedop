<template>
  <div class="app-container mk-list-page">
    <!-- ===== Table Section（左分类树通栏全高 + 右侧筛选/列表） ===== -->
    <el-row :gutter="12" class="cust-layout">
      <el-col :span="custTreeCollapsed ? 1 : 4">
        <div class="surface cust-tree-panel" :class="{ 'is-collapsed': custTreeCollapsed }" style="height:100%;">
          <template v-if="!custTreeCollapsed">
            <div class="cust-tree-header">
              <div class="tree-title"><span class="glyph"></span>客户分类</div>
              <div class="tree-header-actions">
                <el-tooltip content="展开/折叠" placement="top">
                  <el-button link type="primary" icon="Sort" @click="toggleCustTreeExpand" />
                </el-tooltip>
                <el-tooltip content="刷新" placement="top">
                  <el-button link type="primary" @click="loadCustCategoryTree"><el-icon><RefreshRight /></el-icon></el-button>
                </el-tooltip>
                <el-tooltip content="收起客户分类" placement="top">
                  <el-button link type="primary" icon="Fold" @click="toggleCustTree" />
                </el-tooltip>
              </div>
            </div>
            <div class="cust-tree-search">
              <el-input v-model="custCategoryFilter" placeholder="搜索分类" clearable @input="onCustCategoryFilter">
                <template #prefix><el-icon><Search /></el-icon></template>
              </el-input>
            </div>
            <el-tree
              ref="custTreeRef"
              class="cust-tree"
              :data="custCategoryTree"
              :props="{ label: 'categoryName', children: 'children' }"
              :filter-node-method="filterCustNode"
              node-key="categoryId"
              highlight-current
              :expand-on-click-node="false"
              default-expand-all
              @node-click="handleCustNodeClick">
              <template #default="{ data }">
                <span class="tree-node">
                  <span class="tree-icon" :class="data.parentId === 0 ? 'lv1' : 'lv2'">
                    <el-icon><FolderOpened v-if="data.children && data.children.length" /><Folder v-else /></el-icon>
                  </span>
                  <span class="tree-node-name">{{ data.categoryName }}</span>
                </span>
              </template>
            </el-tree>
          </template>
          <div v-else class="collapsed-tree-label" @click="toggleCustTree">客户分类</div>
        </div>
      </el-col>
      <el-col :span="custTreeCollapsed ? 23 : 20">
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
            <el-input v-model="queryParams.customerNo" placeholder="客户编号" clearable @keyup.enter="handleQuery">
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
            <el-select v-model="queryParams.customerType" placeholder="客户类型" clearable @change="handleQuery">
              <el-option v-for="d in mk_customer_type" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <div class="control">
            <el-input v-model="queryParams.contactPhone" placeholder="手机号" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <div class="control is-select">
            <el-select v-model="queryParams.customerLevel" placeholder="客户等级" clearable @change="handleQuery">
              <template #prefix><el-icon><Filter /></el-icon></template>
              <el-option v-for="d in marketing_customer_level" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <div class="control is-select">
            <el-select v-model="queryParams.customerStatus" placeholder="客户状态" clearable @change="handleQuery">
              <template #prefix><el-icon><Filter /></el-icon></template>
              <el-option v-for="d in marketing_customer_status" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <div class="control is-select">
            <el-select v-model="queryParams.industry" placeholder="所属行业" clearable @change="handleQuery">
              <template #prefix><el-icon><Filter /></el-icon></template>
              <el-option v-for="d in marketing_industry" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <div class="control is-select">
            <el-select v-model="queryParams.customerSource" placeholder="客户来源" clearable @change="handleQuery">
              <template #prefix><el-icon><Filter /></el-icon></template>
              <el-option v-for="d in marketing_customer_source" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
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
            <el-date-picker v-model="dateRange" type="daterange" range-separator="-" start-placeholder="创建开始" end-placeholder="创建结束" value-format="YYYY-MM-DD" style="width: 100%" />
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

    <div class="surface">
      <div v-if="currentCategoryName" style="padding: 0 0 8px; color:#1f4e79; font-weight:bold; font-size:14px;">
        当前分类：{{ currentCategoryName }}
        <el-button link type="primary" size="small" @click="handleCustNodeClick({ categoryId: currentCategoryId })">清除过滤</el-button>
      </div>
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
          <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['marketing:customer:add']">新增</el-button>
          <button type="button" class="btn-soft is-outline" @click="handleImport" v-hasPermi="['marketing:customer:import']">
            <el-icon><Upload /></el-icon> 导入
          </button>
          <button type="button" class="btn-soft is-danger-outline" :disabled="multiple" @click="handleDelete" v-hasPermi="['marketing:customer:remove']">
            <el-icon><Delete /></el-icon> 删除
          </button>
          <div class="toolbar-divider"></div>
          <button type="button" class="btn-soft is-outline" :disabled="multiple" @click="handleBatchAssign" v-hasPermi="['marketing:customer:assign']">
            <el-icon><User /></el-icon> 批量分配
          </button>
          <button type="button" class="btn-soft is-outline" :disabled="multiple" @click="handleBatchStatus" v-hasPermi="['marketing:customer:edit']">
            <el-icon><RefreshRight /></el-icon> 批量改状态
          </button>
          <div class="toolbar-divider"></div>
          <button type="button" class="btn-soft is-outline" @click="handleExport" v-hasPermi="['marketing:customer:export']">
            <el-icon><Download /></el-icon> 导出
          </button>
        </div>
        <div class="right">
          <AiAssistButton v-hasPermi="['mk:ai:churnReport']" button-text="AI流失预警" :api="aiCustomerChurnReport" @result="d => onAiText(d, '客户流失预警报告')" />
          <AiAssistButton v-hasPermi="['mk:ai:churnPrediction']" button-text="AI流失预测" button-type="danger" :button-plain="false" :api="aiChurnPrediction" @result="onChurnPrediction" @error="onChurnPrediction" /><right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="mk_customer_columns" />
        </div>
      </div>

      <!-- Table -->
      <div class="table-wrap">
        <el-table ref="tableRef" border v-loading="loading" :data="list" @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd" @sort-change="handleSortChange" class="app-table">
          <el-table-column type="selection" width="55" align="center" />
          <el-table-column type="index" label="序号" key="序号" :width="colWidth('序号', 85)" align="center" resizable />
          <el-table-column label="客户编号" prop="customerNo" key="customerNo" :min-width="colWidth('customerNo', 150)" show-overflow-tooltip resizable sortable="custom" v-if="columns.customerNo.visible">
            <template #default="scope"><span class="col-mono">{{ scope.row.customerNo }}</span></template>
          </el-table-column>
          <el-table-column label="客户名称" prop="customerName" key="customerName" :min-width="colWidth('customerName', 200)" resizable show-overflow-tooltip v-if="columns.customerName.visible">
            <template #default="scope">
              <el-button link type="primary" @click="handleView(scope.row)">{{ scope.row.customerName }}</el-button>
            </template>
          </el-table-column>
          <el-table-column label="客户类型" prop="customerType" key="customerType" :width="colWidth('customerType', 100)" resizable align="center" v-if="columns.customerType.visible">
            <template #default="scope">
              <el-tag :type="customerTypeTagType(scope.row.customerType)" effect="light">{{ dictLabel(mk_customer_type, scope.row.customerType, '其他') }}</el-tag>
            </template>
          </el-table-column>
          <el-table-column label="客户分类" prop="categoryName" key="categoryName" :width="colWidth('categoryName', 120)" resizable align="center" show-overflow-tooltip v-if="columns.categoryName.visible">
            <template #default="scope">{{ scope.row.categoryName || '-' }}</template>
          </el-table-column>
          <el-table-column label="客户标签" prop="tagNames" key="tagNames" :min-width="colWidth('tagNames', 150)" resizable show-overflow-tooltip v-if="columns.tagNames.visible">
            <template #default="scope">
              <span v-if="scope.row.tagNames">{{ scope.row.tagNames }}</span>
              <span v-else>-</span>
            </template>
          </el-table-column>
          <el-table-column label="手机号" prop="contactPhone" key="contactPhone" :width="colWidth('contactPhone', 130)" resizable align="center" v-if="columns.contactPhone.visible">
            <template #default="scope">
              <span v-if="scope.row.contactPhone" class="col-mono">{{ scope.row.contactPhone }}</span>
              <span v-else>-</span>
            </template>
          </el-table-column>
          <el-table-column label="上级经销商" prop="parentCustomerName" key="parentCustomerName" :min-width="colWidth('parentCustomerName', 140)" resizable show-overflow-tooltip v-if="columns.parentCustomerName.visible">
            <template #default="scope">
              <span v-if="scope.row.parentCustomerName">{{ scope.row.parentCustomerName }}</span>
              <span v-else>-</span>
            </template>
          </el-table-column>
          <el-table-column label="客户等级" prop="customerLevel" key="customerLevel" :min-width="colWidth('customerLevel', 100)" show-overflow-tooltip resizable align="center" v-if="columns.customerLevel.visible">
            <template #default="scope">
              <span class="badge" :class="levelBadgeClass(scope.row.customerLevel)">
                <span class="dot"></span>{{ levelLabel(scope.row.customerLevel) }}
              </span>
            </template>
          </el-table-column>
          <el-table-column label="所属行业" prop="industry" key="industry" :width="colWidth('industry', 120)" resizable align="center" v-if="columns.industry.visible">
            <template #default="scope">
              <span class="badge" :class="industryBadgeClass(scope.row.industry)">
                <span class="dot"></span>{{ industryLabel(scope.row.industry) }}
              </span>
            </template>
          </el-table-column>
          <el-table-column label="客户状态" prop="customerStatus" key="customerStatus" :min-width="colWidth('customerStatus', 100)" show-overflow-tooltip resizable align="center" sortable="custom" v-if="columns.customerStatus.visible">
            <template #default="scope">
              <span class="badge" :class="badgeClass(scope.row.customerStatus)">
                <span class="dot"></span>{{ statusLabel(scope.row.customerStatus) }}
              </span>
            </template>
          </el-table-column>
          <el-table-column label="信用状态" prop="creditStatus" key="creditStatus" :min-width="colWidth('creditStatus', 100)" resizable align="center" v-if="columns.creditStatus.visible">
            <template #default="scope">
              <span class="badge" :class="scope.row.creditStatus === '1' ? 'is-danger' : 'is-success'">
                <span class="dot"></span>{{ scope.row.creditStatus === '1' ? '冻结' : '正常' }}
              </span>
            </template>
          </el-table-column>
          <el-table-column label="累计交易额" prop="totalAmount" key="totalAmount" :width="colWidth('totalAmount', 120)" resizable align="right" sortable="custom" class-name="col-num" v-if="columns.totalAmount.visible"><template #default="scope"><span class="rd-amount">￥{{ formatAmount(scope.row.totalAmount) }}</span></template></el-table-column>
          <el-table-column label="负责人" prop="userName" key="userName" :width="colWidth('userName', 100)" resizable v-if="columns.userName.visible">
            <template #default="scope">
              <span v-if="scope.row.userName">{{ scope.row.userName }}</span>
              <el-tag v-else type="warning" size="small">公海</el-tag>
            </template>
          </el-table-column>
          <el-table-column label="部门" prop="deptName" key="deptName" :width="colWidth('deptName', 120)" resizable v-if="columns.deptName.visible" />
      <el-table-column label="操作" width="180" align="center" fixed="right" class-name="col-action">
        <template #default="scope">
          <div class="action-btn-row">
          <el-button link type="primary" icon="View" @click="handleView(scope.row)">详情</el-button>
          <el-button link type="primary" icon="CreditCard" @click="handleCredit(scope.row)">信用</el-button>
          <el-button link type="primary" icon="Edit" @click="handleUpdate(scope.row)" v-hasPermi="['marketing:customer:edit']">修改</el-button>
          <el-dropdown @command="(cmd) => handleCommand(cmd, scope.row)" trigger="click" v-hasPermi="['marketing:customer:edit']">
            <el-button link type="primary" icon="ArrowDown">更多</el-button>
            <template #dropdown>
              <el-dropdown-menu>
                <el-dropdown-item command="assign" icon="User" v-if="scope.row.userId" v-hasPermi="['marketing:customer:assign']">转移分配</el-dropdown-item>
                <el-dropdown-item command="release" icon="Coin" v-if="scope.row.userId && scope.row.customerStatus !== '0'">释放到公海</el-dropdown-item>
                <el-dropdown-item command="claim" icon="Pointer" v-if="!scope.row.userId" v-hasPermi="['marketing:customer:claim']">领取客户</el-dropdown-item>
                <el-dropdown-item command="status" icon="RefreshRight" divided>变更状态</el-dropdown-item>
                <el-dropdown-item command="changeType" icon="Sort" v-if="scope.row.customerType !== '3'" v-hasPermi="['marketing:customer:changeType']">变更类型</el-dropdown-item>
                <el-dropdown-item command="delete" icon="Delete" v-hasPermi="['marketing:customer:remove']" divided>删除</el-dropdown-item>
              </el-dropdown-menu>
            </template>
          </el-dropdown>
          </div>
            </template>
      </el-table-column>
    </el-table>
      </div>

      <!-- Pagination -->
      <AiResultPanel :visible="aiPanelVisible" :content="aiPanelText" :latency-ms="aiLatency" @close="aiPanelVisible = false" />
      <pagination v-show="total > 0" :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
    </div>
      </el-col>
    </el-row>

    <!-- 新增/修改对话框 -->
    <el-dialog v-model="open" width="960px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M23 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/></svg></div>
          <span class="rd-detail-header-title">{{ title }}</span>
        </div>
      </template>
      <el-form ref="customerRef" :model="form" :rules="formRules" label-width="100px">
        <div class="rd-page">
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('c_basic')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/></svg></span>基本信息</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c_basic }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.c_basic">
            <el-row>
              <el-col :span="12"><el-form-item label="客户编号" prop="customerNo"><el-input v-model="form.customerNo" placeholder="保存后自动生成" disabled /></el-form-item></el-col>
              <el-col :span="12"><el-form-item label="客户类型" prop="customerType">
                <el-select v-model="form.customerType" :disabled="form.customerId != undefined" placeholder="请选择客户类型" style="width: 100%" @change="onTypeChangeInForm">
                  <el-option v-for="d in mk_customer_type" :key="d.value" :label="d.label" :value="d.value" />
                </el-select>
              </el-form-item></el-col>
              <el-col :span="12"><el-form-item label="客户分类" prop="categoryId">
                <el-tree-select v-model="form.categoryId" :data="custCategoryTree" :props="{ label: 'categoryName', children: 'children' }" node-key="categoryId" check-strictly placeholder="请选择所属区域市场分类" clearable style="width: 100%" />
              </el-form-item></el-col>
              <el-col :span="12"><el-form-item :label="isPersonal ? '姓名' : '企业名称'" prop="customerName"><el-input v-model="form.customerName" :placeholder="isPersonal ? '不填则默认为手机号' : '请输入企业名称'" /></el-form-item></el-col>
              <el-col :span="12" v-if="!isPersonal"><el-form-item label="信用代码" prop="creditCode"><el-input v-model="form.creditCode" placeholder="选填，统一社会信用代码" /></el-form-item></el-col>
              <el-col :span="12" v-if="isPersonal"><el-form-item label="手机号" prop="contactPhone"><el-input v-model="form.contactPhone" placeholder="选填，填写后作为唯一建档标识" maxlength="11" /></el-form-item></el-col>
              <el-col :span="12" v-if="isDealer"><el-form-item label="上级经销商" prop="parentCustomerId">
                <el-select v-model="form.parentCustomerId" placeholder="不选则为一级经销商" clearable filterable style="width: 100%">
                  <el-option v-for="d in dealerOptions" :key="d.customerId" :label="d.customerName" :value="d.customerId" />
                </el-select>
              </el-form-item></el-col>
              <el-col :span="12"><el-form-item label="客户等级" prop="customerLevel">
                <el-select v-model="form.customerLevel" placeholder="请选择" style="width: 100%">
                  <el-option v-for="d in marketing_customer_level" :key="d.value" :label="d.label" :value="d.value" />
                </el-select>
              </el-form-item></el-col>
              <el-col :span="12"><el-form-item label="客户来源" prop="customerSource">
                <el-select v-model="form.customerSource" placeholder="请选择" style="width: 100%">
                  <el-option v-for="d in marketing_customer_source" :key="d.value" :label="d.label" :value="d.value" />
                </el-select>
              </el-form-item></el-col>
              <el-col :span="12"><el-form-item label="客户状态" prop="customerStatus">
                <el-select v-model="form.customerStatus" placeholder="请选择" style="width: 100%">
                  <el-option v-for="d in marketing_customer_status" :key="d.value" :label="d.label" :value="d.value" />
                </el-select>
              </el-form-item></el-col>
              <el-col :span="24"><el-form-item label="客户标签" prop="tagIds">
                <el-select v-model="form.tagIds" multiple filterable clearable placeholder="请选择客户标签" style="width: 100%">
                  <el-option v-for="t in tagOptions" :key="t.tagId" :label="t.tagName" :value="t.tagId" />
                </el-select>
              </el-form-item></el-col>
            </el-row>
          </div>
        </section>
        <section class="rd-card" v-if="!isPersonal">
          <div class="rd-card-header" @click="toggleCard('c_company')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 21h18"/><path d="M5 21V7l8-4v18"/><path d="M19 21V11l-6-4"/><line x1="9" y1="9" x2="9" y2="9.01"/><line x1="9" y1="12" x2="9" y2="12.01"/><line x1="9" y1="15" x2="9" y2="15.01"/><line x1="9" y1="18" x2="9" y2="18.01"/></svg></span>企业信息</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c_company }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.c_company">
            <el-row>
              <el-col :span="12"><el-form-item label="所属行业" prop="industry">
                <el-select v-model="form.industry" placeholder="请选择" style="width: 100%">
                  <el-option v-for="d in marketing_industry" :key="d.value" :label="d.label" :value="d.value" />
                </el-select>
              </el-form-item></el-col>
              <el-col :span="12"><el-form-item label="企业规模" prop="companySize">
                <el-select v-model="form.companySize" placeholder="请选择" style="width: 100%">
                  <el-option v-for="d in marketing_company_size" :key="d.value" :label="d.label" :value="d.value" />
                </el-select>
              </el-form-item></el-col>
              <el-col :span="12"><el-form-item label="官网" prop="website"><el-input v-model="form.website" placeholder="请输入官网地址" /></el-form-item></el-col>
            </el-row>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('c_address')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 10c0 7-9 13-9 13s-9-6-9-13a9 9 0 0 1 18 0z"/><circle cx="12" cy="10" r="3"/></svg></span>地址信息</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c_address }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.c_address">
            <el-row>
              <el-col :span="24"><el-form-item label="详细地址" prop="address"><el-input v-model="form.address" placeholder="请输入详细地址" /></el-form-item></el-col>
            </el-row>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('c_business')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="18" y1="20" x2="18" y2="10"/><line x1="12" y1="20" x2="12" y2="4"/><line x1="6" y1="20" x2="6" y2="14"/></svg></span>业务信息</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c_business }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.c_business">
            <el-row>
              <el-col :span="12"><el-form-item label="首次接触" prop="firstContactDate"><el-date-picker v-model="form.firstContactDate" type="date" value-format="YYYY-MM-DD" placeholder="选择日期" style="width: 100%" /></el-form-item></el-col>
              <el-col :span="12"><el-form-item label="合作开始" prop="cooperationDate"><el-date-picker v-model="form.cooperationDate" type="date" value-format="YYYY-MM-DD" placeholder="选择日期" style="width: 100%" /></el-form-item></el-col>
              <el-col :span="12"><el-form-item label="累计交易额" prop="totalAmount"><el-input-number v-model="form.totalAmount" :min="0" :precision="2" controls-position="right" style="width: 100%" /></el-form-item></el-col>
              <el-col :span="12"><el-form-item label="信用额度" prop="creditLimit"><el-input-number v-model="form.creditLimit" :min="0" :precision="2" controls-position="right" style="width: 100%" placeholder="0=不启用信用控制" /></el-form-item></el-col>
              <el-col :span="12"><el-form-item label="账期天数" prop="creditDays"><el-input-number v-model="form.creditDays" :min="0" :max="365" :precision="0" controls-position="right" style="width: 100%" /></el-form-item></el-col>
              <el-col :span="12"><el-form-item label="信用状态" prop="creditStatus">
                <el-select v-model="form.creditStatus" placeholder="请选择" style="width: 100%">
                  <el-option v-for="d in mk_credit_status" :key="d.value" :label="d.label" :value="d.value" />
                </el-select>
              </el-form-item></el-col>
            </el-row>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('c_owner')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M23 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/></svg></span>负责信息</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c_owner }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.c_owner">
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
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('c_other')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="12" y1="16" x2="12" y2="12"/><line x1="12" y1="8" x2="12.01" y2="8"/></svg></span>其他信息</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c_other }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.c_other">
            <el-form-item label="备注" prop="remark"><el-input v-model="form.remark" type="textarea" :rows="2" placeholder="请输入备注" /></el-form-item>
          </div>
        </section>
        </div>
      </el-form>
      <template #footer>
        <div class="dialog-footer">
          <el-button type="primary" @click="submitForm">确 定</el-button>
          <el-button @click="cancel">取 消</el-button>
        </div>
      </template>
    </el-dialog>

    <!-- 分配弹窗 -->
    <el-dialog v-model="assignOpen" width="500px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M23 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/></svg></div>
          <span class="rd-detail-header-title">分配客户</span>
        </div>
      </template>
      <el-form label-width="80px">
        <el-form-item label="负责人">
          <el-input v-model="assignUserName" readonly placeholder="请选择（留空释放到公海）" style="width: 100%" @click="openAssignUserPicker">
            <template #append>
              <el-button icon="Search" @click="openAssignUserPicker" />
            </template>
            <template #suffix>
              <el-icon v-if="assignUserName" class="clear-icon" @click.stop="clearAssignUser"><CircleClose /></el-icon>
            </template>
          </el-input>
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button type="primary" @click="confirmAssign">确 定</el-button>
        <el-button @click="assignOpen = false">取 消</el-button>
      </template>
    </el-dialog>

    <!-- 负责人选择弹窗 -->
    <user-picker ref="userPickerRef" title="选择负责人" @confirm="onUserPickerConfirm" />
    <user-picker ref="assignUserPickerRef" title="选择负责人" @confirm="onAssignUserPickerConfirm" />
    <user-picker ref="batchAssignUserPickerRef" title="选择负责人" @confirm="onBatchAssignUserPickerConfirm" />

    <!-- 部门选择弹窗 -->
    <dept-picker ref="deptPickerRef" title="选择所属部门" :disabled-ids="[100]" @confirm="onDeptPickerConfirm" />

    <!-- 批量分配弹窗 -->
    <el-dialog v-model="batchAssignOpen" width="500px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M23 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/></svg></div>
          <span class="rd-detail-header-title">批量分配客户</span>
        </div>
      </template>
      <el-alert :title="'已选中 ' + ids.length + ' 个客户'" type="info" :closable="false" class="mb8" />
      <el-form label-width="80px">
        <el-form-item label="负责人">
          <el-input v-model="batchAssignUserName" readonly placeholder="请选择负责人" style="width: 100%" @click="openBatchAssignUserPicker">
            <template #append>
              <el-button icon="Search" @click="openBatchAssignUserPicker" />
            </template>
            <template #suffix>
              <el-icon v-if="batchAssignUserName" class="clear-icon" @click.stop="clearBatchAssignUser"><CircleClose /></el-icon>
            </template>
          </el-input>
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button type="primary" @click="confirmBatchAssign">确 定</el-button>
        <el-button @click="batchAssignOpen = false">取 消</el-button>
      </template>
    </el-dialog>

    <!-- 批量变更状态弹窗 -->
    <el-dialog v-model="batchStatusOpen" width="500px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polygon points="22 3 2 3 10 12.46 10 19 14 21 14 12.46 22 3"/></svg></div>
          <span class="rd-detail-header-title">批量变更客户状态</span>
        </div>
      </template>
      <el-alert :title="'已选中 ' + ids.length + ' 个客户'" type="info" :closable="false" class="mb8" />
      <el-form label-width="80px">
        <el-form-item label="客户状态">
          <el-select v-model="batchStatusValue" placeholder="请选择" style="width: 100%">
            <el-option v-for="d in marketing_customer_status" :key="d.value" :label="d.label" :value="d.value" />
          </el-select>
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button type="primary" @click="confirmBatchStatus">确 定</el-button>
        <el-button @click="batchStatusOpen = false">取 消</el-button>
      </template>
    </el-dialog>

    <!-- 变更状态弹窗（单条） -->
    <el-dialog v-model="statusOpen" width="500px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 12a9 9 0 1 0 9-9 9.75 9.75 0 0 0-6.74 2.74L3 8"/><path d="M3 3v5h5"/></svg></div>
          <span class="rd-detail-header-title">变更客户状态</span>
        </div>
      </template>
      <el-form label-width="80px">
        <el-form-item label="客户状态">
          <el-select v-model="statusValue" placeholder="请选择" style="width: 100%">
            <el-option v-for="d in marketing_customer_status" :key="d.value" :label="d.label" :value="d.value" />
          </el-select>
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button type="primary" @click="confirmStatusChange">确 定</el-button>
        <el-button @click="statusOpen = false">取 消</el-button>
      </template>
    </el-dialog>

    <!-- 信用占用弹窗 -->
    <el-dialog v-model="creditOpen" width="560px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="1" y="4" width="22" height="16" rx="2" ry="2"/><line x1="1" y1="10" x2="23" y2="10"/></svg></div>
          <span class="rd-detail-header-title">信用占用情况</span>
          <div class="rd-detail-header-sub" v-if="creditData.customerName">
            <span class="rd-detail-header-divider"></span>
            <span class="rd-detail-header-no">{{ creditData.customerName }}</span>
          </div>
        </div>
      </template>
      <div v-loading="creditLoading">
        <div style="display:grid;grid-template-columns:1fr 1fr;gap:12px">
          <div class="rd-item"><span class="rd-label">信用状态</span><div class="rd-value"><dict-tag :options="mk_credit_status" :value="creditData.creditStatus" /></div></div>
          <div class="rd-item"><span class="rd-label">信用额度</span><div class="rd-value rd-amount">￥{{ formatAmount(creditData.creditLimit) }}</div></div>
          <div class="rd-item"><span class="rd-label">账期天数</span><div class="rd-value">{{ creditData.creditDays || 0 }} 天</div></div>
          <div class="rd-item"><span class="rd-label">未收款应收</span><div class="rd-value rd-amount">￥{{ formatAmount(creditData.arOutstanding) }}</div></div>
          <div class="rd-item"><span class="rd-label">未开票金额</span><div class="rd-value rd-amount">￥{{ formatAmount(creditData.uninvoicedAmount) }}</div></div>
          <div class="rd-item"><span class="rd-label">已占用额度</span><div class="rd-value rd-amount">￥{{ formatAmount(creditData.used) }}</div></div>
          <div class="rd-item" style="grid-column:span 2"><span class="rd-label">剩余可用额度</span><div class="rd-value rd-amount" :style="Number(creditData.available) < 0 ? 'color:#e34d59' : 'color:#12b76a'">￥{{ formatAmount(creditData.available) }}</div></div>
        </div>
      </div>
      <template #footer>
        <el-button @click="creditOpen = false">关 闭</el-button>
      </template>
    </el-dialog>

    <!-- 变更类型弹窗 -->
    <el-dialog v-model="changeTypeOpen" width="500px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="17 1 21 5 17 9"/><path d="M3 11V9a4 4 0 0 1 4-4h14"/><polyline points="7 23 3 19 7 15"/><path d="M21 13v2a4 4 0 0 1-4 4H3"/></svg></div>
          <span class="rd-detail-header-title">变更客户类型</span>
        </div>
      </template>
      <el-form ref="changeTypeRef" :model="changeTypeForm" label-width="100px">
        <el-form-item label="客户名称">
          <span>{{ changeTypeForm.customerName }}</span>
        </el-form-item>
        <el-form-item label="变更后类型" required>
          <el-select v-model="changeTypeForm.customerType" placeholder="请选择变更后类型" style="width: 100%" @change="onChangeTypeTarget">
            <el-option v-for="d in mk_customer_type" :key="d.value" :label="d.label" :value="d.value" />
          </el-select>
        </el-form-item>
        <el-form-item v-if="changeTypeForm.customerType === '3'" label="手机号" required>
          <el-input v-model="changeTypeForm.contactPhone" placeholder="11位手机号，唯一建档" maxlength="11" />
        </el-form-item>
        <el-form-item v-if="changeTypeForm.customerType === '2'" label="上级经销商">
          <el-select v-model="changeTypeForm.parentCustomerId" placeholder="不选则为一级经销商" clearable filterable style="width: 100%">
            <el-option v-for="d in dealerOptions" :key="d.customerId" :label="d.customerName" :value="d.customerId" />
          </el-select>
        </el-form-item>
        <el-form-item label="变更原因" required>
          <el-input v-model="changeTypeForm.changeReason" type="textarea" :rows="3" placeholder="请输入变更原因（将记入变更日志）" maxlength="200" show-word-limit />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="changeTypeOpen = false">取 消</el-button>
        <el-button type="primary" @click="submitChangeType">确 定</el-button>
      </template>
    </el-dialog>

    <!-- 详情弹窗 -->
    <el-dialog v-model="viewOpen" width="900px" append-to-body draggable class="rd-dialog" @open="loadRelations">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M23 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/></svg></div>
          <span class="rd-detail-header-title">客户详情</span>
          <div class="rd-detail-header-sub" v-if="viewForm.customerNo">
            <span class="rd-detail-header-divider"></span>
            <span class="rd-detail-header-no">编号：{{ viewForm.customerNo }}</span>
            <dict-tag :options="marketing_customer_status" :value="viewForm.customerStatus" />
          </div>
        </div>
      </template>
      <div class="rd-page">
        <el-tabs v-model="detailTab">
          <el-tab-pane label="基本信息" name="basic">
            <section class="rd-card">
              <div class="rd-card-header" @click="toggleCard('v_basic')">
                <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/></svg></span>客户信息</div>
                <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v_basic }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
              </div>
              <div class="rd-card-body" v-show="!collapsedCards.v_basic">
                <div class="rd-grid">
                  <div class="rd-item"><span class="rd-label">客户编号</span><div class="rd-value">{{ viewForm.customerNo }}</div></div>
                  <div class="rd-item"><span class="rd-label">客户名称</span><div class="rd-value">{{ viewForm.customerName }}</div></div>
                  <div class="rd-item"><span class="rd-label">信用代码</span><div class="rd-value">{{ viewForm.creditCode }}</div></div>
                  <div class="rd-item"><span class="rd-label">客户等级</span><div class="rd-value"><dict-tag :options="marketing_customer_level" :value="viewForm.customerLevel" /></div></div>
                  <div class="rd-item"><span class="rd-label">客户来源</span><div class="rd-value"><dict-tag :options="marketing_customer_source" :value="viewForm.customerSource" /></div></div>
                  <div class="rd-item"><span class="rd-label">客户状态</span><div class="rd-value"><dict-tag :options="marketing_customer_status" :value="viewForm.customerStatus" /></div></div>
                  <div class="rd-item rd-item--full"><span class="rd-label">客户标签</span><div class="rd-value" :class="{ 'rd-value--muted': !viewForm.tagNames }">{{ viewForm.tagNames || '暂无' }}</div></div>
                </div>
              </div>
            </section>
            <section class="rd-card">
              <div class="rd-card-header" @click="toggleCard('v_company')">
                <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 21h18"/><path d="M5 21V7l8-4v18"/><path d="M19 21V11l-6-4"/></svg></span>企业信息</div>
                <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v_company }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
              </div>
              <div class="rd-card-body" v-show="!collapsedCards.v_company">
                <div class="rd-grid">
                  <div class="rd-item"><span class="rd-label">所属行业</span><div class="rd-value"><dict-tag :options="marketing_industry" :value="viewForm.industry" /></div></div>
                  <div class="rd-item"><span class="rd-label">企业规模</span><div class="rd-value"><dict-tag :options="marketing_company_size" :value="viewForm.companySize" /></div></div>
                  <div class="rd-item"><span class="rd-label">官网</span><div class="rd-value" :class="{ 'rd-value--muted': !viewForm.website }">{{ viewForm.website || '暂无' }}</div></div>
                  <div class="rd-item rd-item--full"><span class="rd-label">详细地址</span><div class="rd-value" :class="{ 'rd-value--muted': !viewForm.address }">{{ viewForm.address || '暂无' }}</div></div>
                </div>
              </div>
            </section>
            <section class="rd-card">
              <div class="rd-card-header" @click="toggleCard('v_business')">
                <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="18" y1="20" x2="18" y2="10"/><line x1="12" y1="20" x2="12" y2="4"/><line x1="6" y1="20" x2="6" y2="14"/></svg></span>业务信息</div>
                <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v_business }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
              </div>
              <div class="rd-card-body" v-show="!collapsedCards.v_business">
                <div class="rd-grid">
                  <div class="rd-item"><span class="rd-label">首次接触</span><div class="rd-value">{{ viewForm.firstContactDate }}</div></div>
                  <div class="rd-item"><span class="rd-label">合作开始</span><div class="rd-value">{{ viewForm.cooperationDate }}</div></div>
                  <div class="rd-item"><span class="rd-label">累计交易额</span><div class="rd-value rd-value--large rd-amount rd-amount--negative">￥{{ formatAmount(viewForm.totalAmount) }}</div></div>
                </div>
              </div>
            </section>
            <section class="rd-card">
              <div class="rd-card-header" @click="toggleCard('v_owner')">
                <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M23 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/></svg></span>负责信息</div>
                <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v_owner }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
              </div>
              <div class="rd-card-body" v-show="!collapsedCards.v_owner">
                <div class="rd-grid">
                  <div class="rd-item"><span class="rd-label">负责人</span><div class="rd-value">{{ viewForm.userName || '未分配（公海）' }}</div></div>
                  <div class="rd-item"><span class="rd-label">所属部门</span><div class="rd-value" :class="{ 'rd-value--muted': !viewForm.deptName }">{{ viewForm.deptName || '暂无' }}</div></div>
                  <div class="rd-item"><span class="rd-label">创建时间</span><div class="rd-value">{{ viewForm.createTime }}</div></div>
                </div>
              </div>
            </section>
            <section class="rd-card">
              <div class="rd-card-header" @click="toggleCard('v_other')">
                <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="12" y1="16" x2="12" y2="12"/><line x1="12" y1="8" x2="12.01" y2="8"/></svg></span>其他信息</div>
                <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v_other }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
              </div>
              <div class="rd-card-body" v-show="!collapsedCards.v_other">
                <div class="rd-grid">
                  <div class="rd-item"><span class="rd-label">当前状态</span><div class="rd-value"><dict-tag :options="marketing_customer_status" :value="viewForm.customerStatus" /></div></div>
                  <div class="rd-item rd-item--full"><span class="rd-label">备注</span><div class="rd-value" :class="{ 'rd-value--muted': !viewForm.remark }">{{ viewForm.remark || '暂无' }}</div></div>
                </div>
              </div>
            </section>
          </el-tab-pane>
          <el-tab-pane :label="`联系人 (${contacts.length})`" name="contacts">
            <section class="rd-card">
              <div class="rd-card-header" @click="toggleCard('v_contacts')">
                <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/></svg></span>联系人</div>
                <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v_contacts }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
              </div>
              <div class="rd-card-body" v-show="!collapsedCards.v_contacts">
                <el-table :data="contacts" border size="small" v-if="contacts.length > 0">
                  <el-table-column label="姓名" prop="name" width="100" />
                  <el-table-column label="职位" prop="position" width="120" show-overflow-tooltip />
                  <el-table-column label="手机号" prop="phone" width="130" />
                  <el-table-column label="邮箱" prop="email" show-overflow-tooltip />
<el-table-column label="关键联系人" prop="isKey" width="100" align="center"><template #default="scope"><span class="badge" :class="scope.row.isKey === '1' ? 'red' : 'gray'"><span class="dot"></span>{{ scope.row.isKey === '1' ? '是' : '否' }}</span></template></el-table-column>
<el-table-column label="主要联系人" prop="isPrimary" width="100" align="center"><template #default="scope"><span class="badge" :class="scope.row.isPrimary === '1' ? 'green' : 'gray'"><span class="dot"></span>{{ scope.row.isPrimary === '1' ? '是' : '否' }}</span></template></el-table-column>
                </el-table>
                <div class="rd-empty" v-else><svg class="rd-empty-icon" width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"><path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/></svg><p class="rd-empty-text">暂无联系人</p></div>
              </div>
            </section>
          </el-tab-pane>
          <el-tab-pane :label="`商机 (${opportunities.length})`" name="opportunities">
            <section class="rd-card">
              <div class="rd-card-header" @click="toggleCard('v_opportunities')">
                <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><circle cx="12" cy="12" r="6"/><circle cx="12" cy="12" r="2"/></svg></span>商机</div>
                <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v_opportunities }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
              </div>
              <div class="rd-card-body" v-show="!collapsedCards.v_opportunities">
                <el-table :data="opportunities" border size="small" v-if="opportunities.length > 0">
                  <el-table-column label="商机编号" prop="opportunityNo" width="150" />
                  <el-table-column label="商机名称" prop="opportunityName" show-overflow-tooltip />
                  <el-table-column label="销售阶段" prop="stageName" width="100" align="center" />
                  <el-table-column label="预计金额" prop="expectedAmount" width="120" align="right"><template #default="scope">￥{{ formatAmount(scope.row.expectedAmount) }}</template></el-table-column>
                  <el-table-column label="商机状态" prop="opportunityStatus" width="100" align="center"><template #default="scope"><span class="badge" :class="oppBadgeClass(scope.row.opportunityStatus)"><span class="dot"></span>{{ oppStatusLabel(scope.row.opportunityStatus) }}</span></template></el-table-column>
                </el-table>
                <div class="rd-empty" v-else><svg class="rd-empty-icon" width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><circle cx="12" cy="12" r="6"/></svg><p class="rd-empty-text">暂无商机</p></div>
              </div>
            </section>
          </el-tab-pane>
          <el-tab-pane :label="`合同 (${contracts.length})`" name="contracts">
            <section class="rd-card">
              <div class="rd-card-header" @click="toggleCard('v_contracts')">
                <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg></span>合同</div>
                <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v_contracts }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
              </div>
              <div class="rd-card-body" v-show="!collapsedCards.v_contracts">
                <el-alert v-if="isSkipped('contracts')" type="warning" :closable="false" show-icon
                  title="当前账号无该模块查询权限，数据未加载（并非无数据）" style="margin-bottom:8px" />
                <el-table :data="contracts" border size="small" v-if="contracts.length > 0">
                  <el-table-column label="合同编号" prop="contractNo" width="150" />
                  <el-table-column label="合同名称" prop="contractName" show-overflow-tooltip />
                  <el-table-column label="合同金额" prop="contractAmount" width="120" align="right"><template #default="scope">￥{{ formatAmount(scope.row.contractAmount) }}</template></el-table-column>
                  <el-table-column label="签订日期" prop="signDate" width="120" />
                  <el-table-column label="合同状态" prop="contractStatus" width="100" align="center"><template #default="scope"><span class="badge" :class="contractBadgeClass(scope.row.contractStatus)"><span class="dot"></span>{{ contractStatusLabel(scope.row.contractStatus) }}</span></template></el-table-column>
                </el-table>
                <div class="rd-empty" v-else><svg class="rd-empty-icon" width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg><p class="rd-empty-text">暂无合同</p></div>
              </div>
            </section>
          </el-tab-pane>
          <el-tab-pane :label="`订单 (${orders.length})`" name="orders">
            <section class="rd-card">
              <div class="rd-card-header" @click="toggleCard('v_orders')">
                <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M6 2L3 6v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V6l-3-4z"/><line x1="3" y1="6" x2="21" y2="6"/></svg></span>订单</div>
                <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v_orders }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
              </div>
              <div class="rd-card-body" v-show="!collapsedCards.v_orders">
                <el-alert v-if="isSkipped('orders')" type="warning" :closable="false" show-icon
                  title="当前账号无该模块查询权限，数据未加载（并非无数据）" style="margin-bottom:8px" />
                <el-table :data="orders" border size="small" v-if="orders.length > 0">
                  <el-table-column label="订单编号" prop="orderNo" width="150" />
                  <el-table-column label="合同编号" prop="contractNo" show-overflow-tooltip />
                  <el-table-column label="订单金额" prop="orderAmount" width="120" align="right"><template #default="scope">￥{{ formatAmount(scope.row.orderAmount) }}</template></el-table-column>
                  <el-table-column label="下单日期" prop="createTime" width="160" />
                  <el-table-column label="订单状态" prop="orderStatus" width="100" align="center"><template #default="scope"><span class="badge" :class="orderBadgeClass(scope.row.orderStatus)"><span class="dot"></span>{{ orderStatusLabel(scope.row.orderStatus) }}</span></template></el-table-column>
                </el-table>
                <div class="rd-empty" v-else><svg class="rd-empty-icon" width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"><path d="M6 2L3 6v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V6l-3-4z"/><line x1="3" y1="6" x2="21" y2="6"/></svg><p class="rd-empty-text">暂无订单</p></div>
              </div>
            </section>
          </el-tab-pane>
          <el-tab-pane :label="`互动记录 (${interactions.length})`" name="interactions">
            <section class="rd-card">
              <div class="rd-card-header" @click="toggleCard('v_interactions')">
                <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 11.5a8.38 8.38 0 0 1-.9 3.8 8.5 8.5 0 0 1-7.6 4.7 8.38 8.38 0 0 1-3.8-.9L3 21l1.9-5.7a8.38 8.38 0 0 1-.9-3.8 8.5 8.5 0 0 1 4.7-7.6 8.38 8.38 0 0 1 3.8-.9h.5a8.48 8.48 0 0 1 8 8v.5z"/></svg></span>互动记录</div>
                <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v_interactions }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
              </div>
              <div class="rd-card-body" v-show="!collapsedCards.v_interactions">
                <el-alert v-if="isSkipped('interactions')" type="warning" :closable="false" show-icon
                  title="当前账号无该模块查询权限，数据未加载（并非无数据）" style="margin-bottom:8px" />
                <div class="rd-timeline" v-if="interactions.length > 0">
                  <div class="rd-timeline-item" v-for="item in interactions" :key="item.recordId">
                    <div class="rd-timeline-dot rd-timeline-dot--success"></div>
                    <div class="rd-timeline-content">
                      <div class="rd-timeline-header">
                        <span class="rd-timeline-title"><dict-tag :options="marketing_interaction_type" :value="item.interactType" /></span>
                        <span class="rd-timeline-time">{{ item.interactTime }}</span>
                      </div>
                      <div class="rd-timeline-comment">{{ item.content }}</div>
                      <div v-if="item.nextTime" style="margin-top: 6px; font-size: 12px; color: #e6a23c">下次跟进: {{ item.nextTime }} {{ item.nextContent ? '- ' + item.nextContent : '' }}</div>
                    </div>
                  </div>
                </div>
                <div class="rd-empty" v-else><svg class="rd-empty-icon" width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"><path d="M21 11.5a8.38 8.38 0 0 1-.9 3.8 8.5 8.5 0 0 1-7.6 4.7 8.38 8.38 0 0 1-3.8-.9L3 21l1.9-5.7a8.38 8.38 0 0 1-.9-3.8 8.5 8.5 0 0 1 4.7-7.6 8.38 8.38 0 0 1 3.8-.9h.5a8.48 8.48 0 0 1 8 8v.5z"/></svg><p class="rd-empty-text">暂无互动记录</p></div>
              </div>
            </section>
          </el-tab-pane>
          <el-tab-pane :label="`参与活动 (${activities.length})`" name="activities">
            <section class="rd-card">
              <div class="rd-card-header" @click="toggleCard('v_activities')">
                <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="18" rx="2" ry="2"/><line x1="16" y1="2" x2="16" y2="6"/><line x1="8" y1="2" x2="8" y2="6"/><line x1="3" y1="10" x2="21" y2="10"/></svg></span>参与活动</div>
                <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v_activities }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
              </div>
              <div class="rd-card-body" v-show="!collapsedCards.v_activities">
                <el-alert v-if="isSkipped('activities')" type="warning" :closable="false" show-icon
                  title="当前账号无该模块查询权限，数据未加载（并非无数据）" style="margin-bottom:8px" />
                <el-table :data="activities" border size="small" v-if="activities.length > 0">
                  <el-table-column label="活动名称" prop="activityName" show-overflow-tooltip />
                  <el-table-column label="联系人" prop="contactName" width="100" />
                  <el-table-column label="企业名称" prop="companyName" width="180" show-overflow-tooltip />
                  <el-table-column label="参与状态" prop="participateStatus" width="100" align="center"><template #default="scope"><span class="badge" :class="partBadgeClass(scope.row.participateStatus)"><span class="dot"></span>{{ partStatusLabel(scope.row.participateStatus) }}</span></template></el-table-column>
                  <el-table-column label="签到时间" prop="signTime" width="160" />
                </el-table>
                <div class="rd-empty" v-else><svg class="rd-empty-icon" width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="18" rx="2" ry="2"/><line x1="16" y1="2" x2="16" y2="6"/><line x1="8" y1="2" x2="8" y2="6"/></svg><p class="rd-empty-text">暂无活动参与记录</p></div>
              </div>
            </section>
          </el-tab-pane>
        </el-tabs>
      </div>
      <template #footer>
        <el-button @click="viewOpen = false">关 闭</el-button>
      </template>
    </el-dialog>

    <!-- ===== 导入对话框 ===== -->
    <excel-import-dialog
      ref="importRef"
      title="客户导入"
      action="/mk/customer/importData"
      template-action="/mk/customer/importTemplate"
      template-file-name="customer_template"
      update-support-label="是否更新已经存在的客户数据"
      :tips="importTips"
      :column-labels="importColumnLabels"
      :update-key-options="updateKeyOptions"
      default-update-key="customerName"
      @success="getList"
    />

    <!-- 状态流转帮助对话框 -->
    <el-dialog v-model="showStatusHelp" title="客户管理业务操作说明" width="720px" append-to-body>
      <div class="status-help-content">
        <h4>一、业务状态流转图</h4>
        <div class="status-flow">
          <div class="flow-item">
            <el-tag type="primary">意向客户</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
          </div>
          <div class="flow-item">
            <el-tag type="success">签约客户</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
          </div>
          <div class="flow-item">
            <el-tag type="success">合作中</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
          </div>
          <div class="flow-item">
            <el-tag type="warning">暂停合作</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
          </div>
          <div class="flow-item">
            <el-tag type="info">流失客户</el-tag>
          </div>
        </div>

        <h4>二、各状态说明</h4>
        <el-descriptions :column="1" border>
          <el-descriptions-item label="意向客户">新增客户的初始状态，表示有合作意向但尚未签约</el-descriptions-item>
          <el-descriptions-item label="签约客户">已签订合同，正式建立合作关系</el-descriptions-item>
          <el-descriptions-item label="合作中">合作进行中，有持续的订单和业务往来</el-descriptions-item>
          <el-descriptions-item label="暂停合作">暂时停止合作，可恢复为合作中</el-descriptions-item>
          <el-descriptions-item label="流失客户">客户已流失，可重新激活为意向客户</el-descriptions-item>
        </el-descriptions>

        <h4>三、重点业务规则</h4>
        <div class="highlight-card">
          <p>• <strong>公海机制：</strong>释放到公海的客户无负责人，其他销售人员可领取</p>
          <p>• <strong>批量操作：</strong>支持批量分配负责人、批量变更客户状态</p>
          <p>• <strong>客户导入：</strong>支持通过Excel批量导入客户数据</p>
          <p>• <strong>客户查重：</strong>新增时系统自动检测重复客户名称</p>
          <p>• <strong>详情关联：</strong>客户详情页展示联系人、商机、合同、订单、互动记录等关联数据</p>
        </div>
      </div>
      <template #footer>
        <el-button type="primary" @click="showStatusHelp = false">我知道了</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup name="MkCustomer">
import { UploadFilled, CircleClose, ArrowRight, ArrowDown, QuestionFilled, WarningFilled, Search, Filter, Edit, Delete, Download, User, Upload, RefreshRight, Folder, FolderOpened } from '@element-plus/icons-vue'
import { listCustomer, getCustomer, addCustomer, updateCustomer, delCustomer, changeCustomerStatus, assignCustomer, releaseToPool, claimCustomer, batchAssignCustomer, batchUpdateStatus, getCreditUsage, changeCustomerType, getCustomerRelations } from '@/api/mk/customer'
import { aiCustomerChurnReport, aiChurnPrediction } from '@/api/ai/manage'
import AiAssistButton from '@/components/AiAssist/AiAssistButton.vue'
import AiResultPanel from '@/components/AiAssist/AiResultPanel.vue'
import { listTag } from '@/api/mk/tag'
import { listUser } from '@/api/system/user'
import { customerCategoryTree } from '@/api/wms/goodsCategory'
import UserPicker from '@/components/UserPicker/index.vue'
import useUserStore from '@/store/modules/user'
import DeptPicker from '@/components/DeptPicker/index.vue'
import ExcelImportDialog from '@/components/ExcelImportDialog'
import { useColumnResize } from '@/composables/useColumnResize'
import { useDetailCard } from '@/composables/useDetailCard'
const { collapsedCards, toggleCard } = useDetailCard(["c_basic", "c_company", "c_address", "c_business", "c_owner", "c_other", "v_basic", "v_company", "v_business", "v_owner", "v_other", "v_contacts", "v_opportunities", "v_contracts", "v_orders", "v_interactions", "v_activities"])

const { proxy } = getCurrentInstance()
const userStore = useUserStore()
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('mk_customer_index')
const { marketing_customer_level, marketing_customer_source, marketing_industry, marketing_company_size, marketing_customer_status, marketing_opportunity_status, marketing_contract_status, marketing_order_status, marketing_interaction_type, marketing_participate_status, mk_credit_status, mk_customer_type } = proxy.useDict('marketing_customer_level', 'marketing_customer_source', 'marketing_industry', 'marketing_company_size', 'marketing_customer_status', 'marketing_opportunity_status', 'marketing_contract_status', 'marketing_order_status', 'marketing_interaction_type', 'marketing_participate_status', 'mk_credit_status', 'mk_customer_type')

const list = ref([])
const open = ref(false)
const viewOpen = ref(false)
const viewForm = ref({})
const creditOpen = ref(false)
const creditLoading = ref(false)
const creditData = ref({})
// 变更类型弹窗
const changeTypeOpen = ref(false)
const changeTypeForm = ref({ customerId: undefined, customerName: undefined, customerType: undefined, contactPhone: undefined, parentCustomerId: undefined, changeReason: undefined })
const detailTab = ref('basic')
const loading = ref(true)
const showSearch = ref(true)
const showAdvanced = ref(false)
const dateRange = ref([])
const activeStatusTab = ref('all')
const statusCounts = ref({ all: 0, '0': 0, '1': 0, '2': 0, '3': 0, '4': 0 })
// 客户分类树（左树过滤 + 表单选择）
const custCategoryTree = ref([])
const currentCategoryId = ref(null)
const currentCategoryName = ref('')
const custTreeRef = ref(null)
const custTreeCollapsed = ref(false)
const custCategoryFilter = ref('')
function toggleCustTree() { custTreeCollapsed.value = !custTreeCollapsed.value }
/** 全部展开/折叠客户分类树 */
function toggleCustTreeExpand() {
  const nodes = custTreeRef.value?.store?.nodesMap || {}
  const first = Object.values(nodes)[0]
  const expand = first ? !first.expanded : false
  Object.values(nodes).forEach(n => { n.expanded = expand })
}
function filterCustNode(value, data) {
  if (!value) return true
  return (data.categoryName || '').toLowerCase().includes(value.toLowerCase())
}
function onCustCategoryFilter() {
  custTreeRef.value?.filter(custCategoryFilter.value)
}
function sortCategories(nodes) {
  if (!Array.isArray(nodes)) return []
  return nodes.slice()
    .sort((a, b) => (a.orderNum ?? 0) - (b.orderNum ?? 0) || (a.categoryId || 0) - (b.categoryId || 0))
    .map(n => ({ ...n, children: sortCategories(n.children) }))
}
function loadCustCategoryTree() {
  customerCategoryTree().then(res => { custCategoryTree.value = sortCategories(res.data || []) })
}
function handleCustNodeClick(node) {
  if (node.categoryId === currentCategoryId.value) {
    currentCategoryId.value = null
    currentCategoryName.value = ''
    queryParams.value.categoryId = undefined
  } else {
    currentCategoryId.value = node.categoryId
    currentCategoryName.value = node.categoryName
    queryParams.value.categoryId = node.categoryId
  }
  handleQuery()
}
const ids = ref([])
const single = ref(true)
const multiple = ref(true)
const total = ref(0)
const title = ref('')
const userOptions = ref([])
const tagOptions = ref([])
// 详情关联数据
const contacts = ref([])
const opportunities = ref([])
const contracts = ref([])
const orders = ref([])
const interactions = ref([])
const activities = ref([])
/** 无权限查看的关联模块（后端置为 skipped） */
const skippedModules = ref([])
// 分配相关
const assignOpen = ref(false)
const assignUserId = ref(null)
const assignUserName = ref(null)
const assignUserDeptId = ref(null)
const assignCustomerId = ref(null)

// 批量分配相关
const batchAssignOpen = ref(false)
const batchAssignUserId = ref(null)
const batchAssignUserName = ref(null)
const batchAssignUserDeptId = ref(null)

// 批量变更状态相关
const batchStatusOpen = ref(false)
const batchStatusValue = ref(null)

// 单条变更状态
const statusOpen = ref(false)
const statusValue = ref(null)
const statusCustomerId = ref(null)

// ===== 导入功能配置 =====
const importTips = [
  '客户名称为必填字段，不能为空',
  '统一社会信用代码为必填字段，需为18位数字和大写字母',
  '客户编号由系统自动生成，无需填写',
  '客户等级请填写文字描述（参考系统中字典数据，或留空）',
  '客户状态请填写文字描述（参考系统中字典数据，或留空）',
  '累计交易额请填写非负数值',
  '如勾选「更新已存在数据」，需选择匹配字段：按客户名称、统一信用代码或客户编号匹配',
  '导入结果将显示每条数据的处理情况，失败数据可导出修正后重新导入'
]
const importColumnLabels = {
  customerNo: '客户编号',
  customerName: '客户名称',
  creditCode: '统一社会信用代码',
  customerLevel: '客户等级',
  customerStatus: '客户状态',
  firstContactDate: '首次接触时间',
  cooperationDate: '合作开始时间',
  totalAmount: '累计交易额',
  userName: '负责人',
  deptName: '部门',
  result: '结果',
  errorReason: '失败原因'
}
const updateKeyOptions = [
  { value: 'customerName', label: '客户名称' },
  { value: 'creditCode', label: '统一社会信用代码' },
  { value: 'customerNo', label: '客户编号' }
]

const data = reactive({
  form: {},
  queryParams: { pageNum: 1, pageSize: 10, customerNo: undefined, customerName: undefined, customerType: undefined, categoryId: undefined, contactPhone: undefined, customerLevel: undefined, customerStatus: undefined, industry: undefined, customerSource: undefined, userName: undefined, params: {} },
  rules: {
    customerName: [
      { required: true, message: '客户名称不能为空', trigger: 'blur' },
      { min: 2, max: 100, message: '客户名称长度需在 2 到 100 个字符', trigger: 'blur' }
    ],
    creditCode: [
      { required: true, message: '统一社会信用代码不能为空', trigger: 'blur' },
      { pattern: /^[0-9A-Z]{18}$/, message: '统一社会信用代码为18位数字和大写字母', trigger: 'blur' }
    ],
    customerLevel: [{ required: true, message: '请选择客户等级', trigger: 'change' }],
    customerStatus: [{ required: true, message: '请选择客户状态', trigger: 'change' }],
    address: [
      { max: 200, message: '详细地址不能超过 200 个字符', trigger: 'blur' }
    ],
    userId: [{ required: true, message: '请选择负责人', trigger: 'change' }],
    firstContactDate: [{ required: true, message: '请选择首次接触日期', trigger: 'change' }],
    website: [
      { pattern: /^https?:\/\/.+$/, message: '官网地址需以 http:// 或 https:// 开头', trigger: 'blur' }
    ]
  }
})
const { queryParams, form, rules } = toRefs(data)

/** 动态表单校验：个人客户手机号选填；企业/经销商信用代码选填 */
const formRules = computed(() => {
  const base = { ...rules.value }
  if (isPersonal.value) {
    base.creditCode = [{ max: 32, message: '信用代码不能超过 32 个字符', trigger: 'blur' }]
    base.contactPhone = [
      { pattern: /^1[3-9]\d{9}$/, message: '手机号格式不正确（11位，1开头）', trigger: 'blur' }
    ]
  } else {
    base.creditCode = [
      { pattern: /^[0-9A-Z]{18}$/, message: '统一社会信用代码为18位数字和大写字母', trigger: 'blur' }
    ]
  }
  return base
})

/** 是否个人客户（金蝶分类无此类型，保留逻辑供手动创建） */
const isPersonal = computed(() => form.value.customerType === '3')
/** 是否经销商 */
const isDealer = computed(() => form.value.customerType === '2')
/** 经销商下拉选项（上级经销商选择用） */
const dealerOptions = ref([])
function loadDealerOptions() {
  listCustomer({ pageNum: 1, pageSize: 9999, customerType: '2' }, { suppressError: true }).then(res => { dealerOptions.value = res.rows || [] })
}
/** 表单内切换类型时清理不相关字段 */
function onTypeChangeInForm(type) {
  if (type === '3') { form.value.parentCustomerId = undefined }
  else { form.value.contactPhone = undefined; if (type !== '2') { form.value.parentCustomerId = undefined } }
}

// 列显隐配置 - 从 localStorage 恢复保存的设置
const defaultColumns = {
  customerNo: { label: '客户编号', visible: true },
  customerName: { label: '客户名称', visible: true },
  customerType: { label: '客户类型', visible: true },
  categoryName: { label: '客户分类', visible: true },
  tagNames: { label: '客户标签', visible: true },
  contactPhone: { label: '手机号', visible: true },
  parentCustomerName: { label: '上级经销商', visible: true },
  customerLevel: { label: '客户等级', visible: true },
  industry: { label: '所属行业', visible: true },
  customerStatus: { label: '客户状态', visible: true },
  creditStatus: { label: '信用状态', visible: true },
  totalAmount: { label: '累计交易额', visible: true },
  userName: { label: '负责人', visible: true },
  deptName: { label: '部门', visible: true }
}

function loadColumnVisibility() {
  try {
    const saved = localStorage.getItem('mk_customer_columns')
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

const statusTabList = computed(() => marketing_customer_status.value)
const activeFilterCount = computed(() => {
  let count = 0
if (queryParams.value.customerNo) count++
if (queryParams.value.customerName) count++
if (queryParams.value.customerType) count++
if (queryParams.value.contactPhone) count++
if (queryParams.value.customerLevel) count++
if (queryParams.value.customerStatus) count++
if (queryParams.value.industry) count++
if (queryParams.value.customerSource) count++
if (queryParams.value.userName) count++
if (dateRange.value && dateRange.value.length > 0) count++
return count
})

function getList() {
  loading.value = true
  listCustomer(queryParams.value).then(res => { list.value = res.rows; total.value = res.total; loading.value = false; loadStatusCounts(); applySavedWidths() }).catch(() => { loading.value = false })
}
function getTagOptions() {
  listTag({ pageNum: 1, pageSize: 9999, status: '0' }).then(res => { tagOptions.value = res.rows })
}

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

function handleQuery() { showAdvanced.value = false; queryParams.value.pageNum = 1; proxy.addDateRange(queryParams.value, dateRange.value, 'CreateTime'); getList() }
function resetQuery() {
queryParams.value.customerNo = undefined; queryParams.value.customerName = undefined; queryParams.value.customerLevel = undefined; queryParams.value.customerStatus = undefined; queryParams.value.industry = undefined; queryParams.value.customerSource = undefined; queryParams.value.userName = undefined; queryParams.value.params = {}; dateRange.value = []; activeStatusTab.value = 'all'; handleQuery()
}
function handleSortChange(column) { if (column.prop && column.order) { queryParams.value.params.orderByColumn = column.prop; queryParams.value.params.isAsc = column.order === 'ascending' ? 'asc' : 'desc' } else { queryParams.value.params.orderByColumn = undefined; queryParams.value.params.isAsc = undefined }; getList() }
function handleStatusTabClick(status) { activeStatusTab.value = status; queryParams.value.customerStatus = status === 'all' ? undefined : status; handleQuery() }
function loadStatusCounts() {
  // 基于当前筛选条件（剔除状态与分页）拉取全量数据统计，与列表筛选保持一致
  const query = { ...queryParams.value, pageNum: 1, pageSize: 9999, customerStatus: undefined, params: { ...queryParams.value.params } }
  listCustomer(query, { suppressError: true }).then(res => {
    const counts = { all: 0, '0': 0, '1': 0, '2': 0, '3': 0, '4': 0 }
    const rows = res.rows || []
    rows.forEach(r => { if (counts[r.customerStatus] !== undefined) counts[r.customerStatus]++ })
    counts.all = rows.length
    statusCounts.value = counts
  }).catch(() => { statusCounts.value = { all: 0 } })
}
function statusTabClass(value) { const map = { '0': 'tab-audit', '1': 'tab-approved', '2': 'tab-done', '3': 'tab-draft', '4': 'tab-void' }; return map[value] || '' }
function badgeClass(status) { const map = { '0': 'blue', '1': 'green', '2': 'green', '3': 'amber', '4': 'gray' }; return map[status] || 'gray' }
function statusLabel(status) { const item = marketing_customer_status.value.find(d => d.value == status); return item ? item.label : '-' }
function levelBadgeClass(level) { const map = { '1': 'violet', '2': 'blue', '3': 'green', '4': 'amber', '5': 'gray' }; return map[level] || 'gray' }
function levelLabel(level) { const item = marketing_customer_level.value.find(d => d.value == level); return item ? item.label : '-' }
function industryBadgeClass(industry) { const map = { '1': 'blue', '2': 'green', '3': 'violet', '4': 'amber', '5': 'cyan', '6': 'red', '7': 'gray', '8': 'orange', '9': 'pink', '10': 'indigo' }; return map[industry] || 'gray' }
function industryLabel(industry) { const item = marketing_industry.value.find(d => d.value == industry); return item ? item.label : '-' }
function handleSelectionChange(selection) { ids.value = selection.map(i => i.customerId); single.value = selection.length !== 1; multiple.value = !selection.length }
function reset() {
  const today = new Date()
  const todayStr = today.getFullYear() + '-' + String(today.getMonth() + 1).padStart(2, '0') + '-' + String(today.getDate()).padStart(2, '0')
  form.value = { customerNo: undefined, customerName: undefined, customerType: '1', contactPhone: undefined, parentCustomerId: undefined, creditCode: undefined, customerLevel: '3', customerSource: undefined, industry: undefined, companySize: undefined, address: undefined, website: undefined, customerStatus: '0', firstContactDate: todayStr, cooperationDate: undefined, totalAmount: 0, creditLimit: 0, creditDays: 0, creditStatus: '0', userId: undefined, userName: undefined, deptId: undefined, deptName: undefined, tagIds: [], remark: undefined }
  proxy.resetForm('customerRef')
}
function handleAdd() { reset(); form.value.userId = userStore.id || undefined; form.value.userName = userStore.nickName || undefined; loadDealerOptions(); open.value = true; title.value = '新增客户' }
function handleUpdate(row) { reset(); loadDealerOptions(); getCustomer(row.customerId || ids.value[0]).then(res => { form.value = res.data; open.value = true; title.value = '修改客户' }) }
function handleView(row) {
  getCustomer(row.customerId).then(res => {
    viewForm.value = res.data
    detailTab.value = 'basic'
    // 重置关联数据
    contacts.value = []; opportunities.value = []; contracts.value = []; orders.value = []; interactions.value = []; activities.value = []
    // 展开所有详情卡片
    Object.keys(collapsedCards).forEach(k => {
      if (k.startsWith('v_')) collapsedCards[k] = false
    })
    viewOpen.value = true
  })
}
/** 加载详情关联数据 */
function loadRelations() {
  if (!viewForm.value.customerId) return
  const cid = viewForm.value.customerId
  getCustomerRelations(cid).then(res => {
    const data = res.data || {}
    contacts.value = data.contacts || []
    opportunities.value = data.opportunities || []
    contracts.value = data.contracts || []
    orders.value = data.orders || []
    interactions.value = data.interactions || []
    activities.value = data.activities || []
    skippedModules.value = data.skipped || []
  })
}
/** 金额格式化 */
/** 模块是否因无权限而未加载 */
function isSkipped(name) { return skippedModules.value.includes(name) }
function formatAmount(val) { if (val == null || val === '') return '-'; return Number(val).toLocaleString('zh-CN', { minimumFractionDigits: 2, maximumFractionDigits: 2 }) }
function levelTagType(val) { return { '1': 'danger', '2': 'warning', '3': '', '4': 'info' }[val] || '' }
function statusTagType(val) { return { '0': 'primary', '1': 'success', '2': 'success', '3': 'warning', '4': 'info' }[val] || '' }
function submitForm() {
  proxy.$refs['customerRef'].validate(valid => {
    if (valid) {
      if (form.value.customerId != undefined) { updateCustomer(form.value).then(() => { proxy.$modal.msgSuccess('修改成功'); open.value = false; getList(); loadStatusCounts() }) }
      else { addCustomer(form.value).then(() => { proxy.$modal.msgSuccess('新增成功'); open.value = false; getList(); loadStatusCounts() }) }
    }
  })
}
function handleDelete(row) { const customerIds = row.customerId || ids.value; proxy.$modal.confirm('确认删除？').then(() => delCustomer(customerIds)).then(() => { getList(); loadStatusCounts(); proxy.$modal.msgSuccess('删除成功') }).catch(e => { if (e !== 'cancel' && e !== 'close') proxy.$modal.msgError('删除失败：' + (e?.message || e)) }) }
function handleExport() { proxy.download('mk/customer/export', proxy.withExportIds({ ...proxy.addDateRange(queryParams.value, dateRange.value, 'CreateTime') }, ids.value, 'customerId'), `customer_${new Date().getTime()}.xlsx`) }
function cancel() { open.value = false; reset() }

// ====== 操作下拉菜单 ======
/** 信用占用情况 */
function handleCredit(row) {
  creditOpen.value = true
  creditLoading.value = true
  creditData.value = {}
  getCreditUsage(row.customerId).then(res => { creditData.value = res.data || {} }).finally(() => { creditLoading.value = false })
}

function handleCommand(cmd, row) {
  if (cmd === 'assign') handleAssignSingle(row)
  else if (cmd === 'release') handleRelease(row)
  else if (cmd === 'claim') handleClaim(row)
  else if (cmd === 'status') handleStatusSingle(row)
  else if (cmd === 'changeType') handleChangeType(row)
  else if (cmd === 'delete') handleDelete(row)
}

// ====== 变更类型 ======
/** 打开变更类型弹窗 */
function handleChangeType(row) {
  loadDealerOptions()
  changeTypeForm.value = {
    customerId: row.customerId,
    customerName: row.customerName,
    customerType: row.customerType === '3' ? undefined : row.customerType,
    contactPhone: undefined,
    parentCustomerId: undefined,
    changeReason: undefined
  }
  changeTypeOpen.value = true
}
/** 变更目标类型切换时清理不相关字段 */
function onChangeTypeTarget(type) {
  if (type !== '3') changeTypeForm.value.contactPhone = undefined
  if (type !== '2') changeTypeForm.value.parentCustomerId = undefined
}
/** 提交变更类型 */
function submitChangeType() {
  const f = changeTypeForm.value
  if (!f.customerType) { proxy.$modal.msgError('请选择变更后类型'); return }
  if (f.customerType === '3' && !/^1[3-9]\d{9}$/.test(f.contactPhone || '')) { proxy.$modal.msgError('请填写正确的11位手机号'); return }
  if (!f.changeReason || !f.changeReason.trim()) { proxy.$modal.msgError('请填写变更原因'); return }
  changeCustomerType(f).then(() => {
    proxy.$modal.msgSuccess('变更成功')
    changeTypeOpen.value = false
    getList(); loadStatusCounts()
  })
}
/** 客户类型标签颜色 */
function customerTypeTagType(val) { return { '1':'', '2':'warning', '3':'success', '4':'', '5':'info' }[val] || 'info' }
/** 通用字典label */
function dictLabel(list, val, defaultText) { const arr = Array.isArray(list) ? list : (list && list.value) || []; const item = arr.find(d => d.value == val); return item ? item.label : (defaultText || '-') }

// 分配/转移
function handleAssignSingle(row) {
  assignCustomerId.value = row.customerId
  assignUserId.value = row.userId || null
  assignUserName.value = row.userName || null
  assignUserDeptId.value = row.deptId || null
  assignOpen.value = true
}
/** 打开分配负责人选择弹窗 */
function openAssignUserPicker() {
  proxy.$refs.assignUserPickerRef.open(assignUserId.value)
}
/** 分配负责人选择确认回调 */
function onAssignUserPickerConfirm(user) {
  assignUserId.value = user.userId
  assignUserName.value = user.nickName
  assignUserDeptId.value = user.deptId
}
/** 清除分配负责人 */
function clearAssignUser() {
  assignUserId.value = null
  assignUserName.value = null
  assignUserDeptId.value = null
}
function confirmAssign() {
  const data = { userId: assignUserId.value, deptId: assignUserDeptId.value, userName: assignUserName.value }
  assignCustomer(assignCustomerId.value, data).then(() => {
    proxy.$modal.msgSuccess('分配成功')
    assignOpen.value = false
    getList(); loadStatusCounts()
  })
}

// 释放到公海
function handleRelease(row) {
  proxy.$modal.confirm('确认将"' + row.customerName + '"释放到公海？').then(() => {
    releaseToPool(row.customerId).then(() => {
      proxy.$modal.msgSuccess('已释放到公海')
      getList(); loadStatusCounts()
    })
  }).catch(e => { if (e !== 'cancel' && e !== 'close') proxy.$modal.msgError('释放到公海失败：' + (e?.message || e)) })
}

// 领取客户
function handleClaim(row) {
  proxy.$modal.confirm('确认领取"' + row.customerName + '"？').then(() => {
    claimCustomer(row.customerId).then(() => {
      proxy.$modal.msgSuccess('领取成功')
      getList(); loadStatusCounts()
    })
  }).catch(e => { if (e !== 'cancel' && e !== 'close') proxy.$modal.msgError('领取失败：' + (e?.message || e)) })
}

// 变更状态（单条）
function handleStatusSingle(row) {
  statusCustomerId.value = row.customerId
  statusValue.value = row.customerStatus
  statusOpen.value = true
}
function confirmStatusChange() {
  changeCustomerStatus(statusCustomerId.value, statusValue.value).then(() => {
    proxy.$modal.msgSuccess('状态变更成功')
    statusOpen.value = false
    getList(); loadStatusCounts()
  })
}

// 批量分配
function handleBatchAssign() {
  batchAssignUserId.value = null
  batchAssignUserName.value = null
  batchAssignUserDeptId.value = null
  batchAssignOpen.value = true
}
/** 打开批量分配负责人选择弹窗 */
function openBatchAssignUserPicker() {
  proxy.$refs.batchAssignUserPickerRef.open(batchAssignUserId.value)
}
/** 批量分配负责人选择确认回调 */
function onBatchAssignUserPickerConfirm(user) {
  batchAssignUserId.value = user.userId
  batchAssignUserName.value = user.nickName
  batchAssignUserDeptId.value = user.deptId
}
/** 清除批量分配负责人 */
function clearBatchAssignUser() {
  batchAssignUserId.value = null
  batchAssignUserName.value = null
  batchAssignUserDeptId.value = null
}
function confirmBatchAssign() {
  if (!batchAssignUserId.value) {
    proxy.$modal.msgWarning('请选择负责人')
    return
  }
  const data = {
    customerIds: ids.value,
    userId: batchAssignUserId.value,
    deptId: batchAssignUserDeptId.value,
    userName: batchAssignUserName.value
  }
  batchAssignCustomer(data).then(() => {
    proxy.$modal.msgSuccess('批量分配成功')
    batchAssignOpen.value = false
    getList(); loadStatusCounts()
  })
}

// 批量变更状态
function handleBatchStatus() {
  batchStatusValue.value = null
  batchStatusOpen.value = true
}
function confirmBatchStatus() {
  if (!batchStatusValue.value) {
    proxy.$modal.msgWarning('请选择客户状态')
    return
  }
  batchUpdateStatus({ customerIds: ids.value, customerStatus: batchStatusValue.value }).then(() => {
    proxy.$modal.msgSuccess('批量变更状态成功')
    batchStatusOpen.value = false
    getList(); loadStatusCounts()
  })
}

// 导入
function handleImport() { proxy.$refs['importRef'].open() }

listUser({ pageNum: 1, pageSize: 9999 }).then(res => { userOptions.value = res.rows.filter(u => u.userId !== 1) })
getTagOptions()
loadCustCategoryTree()
getList()

const showStatusHelp = ref(false)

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

function onChurnPrediction(d) {
  const list = d.riskList || []
  const lines = ['规则评分发现 ' + (d.riskCount || list.length) + ' 家流失风险客户（≥40分，经销商含附加规则）：', '']
  list.slice(0, 15).forEach((x, i) => {
    let line = (i + 1) + '. ' + (x.customerName || '-') + ' | 风险' + x.riskScore + '分/' + x.riskLevel + ' | 订单' + x.orderCount + '单 | 累计' + (x.totalAmount || 0) + '元'
    if (x.customerType === '2') {
      const dims = []
      if (x.dealerLevel) dims.push('层级' + (x.dealerLevel === '1' ? '一级' : x.dealerLevel === '2' ? '二级' : x.dealerLevel))
      if (x.authRegions) dims.push('区域' + x.authRegions)
      if (Number(x.unsettledRebate) > 0) dims.push('未结返利' + x.unsettledRebate + '元')
      dims.push(x.lastFlowDate ? ('最近流向' + String(x.lastFlowDate).slice(0, 10)) : '流向未登记')
      if (x.creditStatus === '1') dims.push('信用冻结')
      line += '｜【经销商】' + dims.join('，')
    }
    lines.push(line)
  })
  if (list.length > 15) lines.push('…其余 ' + (list.length - 15) + ' 家略')
  aiPanelText.value = lines.join('\n') + '\n\n' + (d.aiSummary || '')
  aiLatency.value = d.latencyMs || 0
  aiPanelVisible.value = true
}
</script>

<style scoped>
/* 客户分类左树（与商品管理页样式一致） */
/* 左分类树通栏全高布局 */
.cust-layout { align-items: stretch; }
.cust-layout > .el-col { display: flex; flex-direction: column; }
.cust-layout .filter-card { margin-bottom: 12px; flex-shrink: 0; }
.cust-tree-panel { display: flex; flex-direction: column; }
.cust-tree-panel .cust-tree { flex: 1; overflow: auto; }
.cust-tree-header { display: flex; justify-content: space-between; align-items: center; padding: 4px 4px 10px; border-bottom: 1px solid #eef0f3; margin-bottom: 8px; }
.cust-tree-panel .tree-title { display: flex; align-items: center; gap: 8px; flex-shrink: 0; white-space: nowrap; font-size: 14px; font-weight: 600; color: #1f4e79; }
.cust-tree-panel .tree-title .glyph { width: 4px; height: 14px; background: #d97706; border-radius: 2px; }
.tree-header-actions { display: flex; align-items: center; gap: 2px; flex-shrink: 0; }
.cust-tree-search { padding: 0 2px 8px; }
.cust-tree-panel.is-collapsed { padding: 8px 2px; }
.collapsed-tree-label { writing-mode: vertical-rl; text-align: center; margin: 0 auto; font-size: 13px; font-weight: bold; color: #1f4e79; letter-spacing: 4px; cursor: pointer; padding: 12px 0; }
.collapsed-tree-label:hover { color: #409eff; }
.cust-tree :deep(.el-tree-node__content) { height: 34px; margin: 2px 0; border-radius: 6px; transition: background-color .15s ease; }
.cust-tree :deep(.el-tree-node__content:hover) { background-color: #f0f7ff; }
.cust-tree :deep(.el-tree-node.is-current > .el-tree-node__content) { background-color: #e6f1ff; }
.cust-tree :deep(.el-tree-node__expand-icon) { color: #a0aec0; font-size: 13px; }
.cust-tree :deep(.el-tree-node__expand-icon.is-leaf) { color: transparent; }
.cust-tree-panel .tree-node { display: inline-flex; align-items: center; gap: 7px; flex: 1; min-width: 0; overflow: hidden; }
.cust-tree-panel .tree-icon { display: inline-flex; align-items: center; justify-content: center; width: 22px; height: 22px; border-radius: 6px; flex-shrink: 0; font-size: 13px; }
.cust-tree-panel .tree-icon.lv1 { background: #fff7ed; color: #ea580c; border: 1px solid #fed7aa; }
.cust-tree-panel .tree-icon.lv2 { background: #eff6ff; color: #2563eb; border: 1px solid #bfdbfe; }
.cust-tree-panel .tree-node-name { flex: 1; min-width: 0; font-size: 13px; color: #303133; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
.mb8 { margin-bottom: 8px; }
.ml5 { margin-left: 5px; }
.clear-icon {
  cursor: pointer;
  color: #c0c4cc;
  font-size: 14px;
}
.clear-icon:hover {
  color: #909399;
}
:deep(.el-input.is-disabled .el-input__inner) {
  cursor: pointer;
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
</style>
