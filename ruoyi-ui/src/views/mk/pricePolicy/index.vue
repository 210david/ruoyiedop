<template>
  <div class="app-container wms-list-page">
    <el-row :gutter="12">
      <!-- 左：客户分类树（一级分类 / 二级客户，点击客户 → 右侧政策列表联动过滤；支持收起/展开） -->
      <el-col :span="custTreeCollapsed ? 1 : 5">
        <div class="surface cust-panel" :class="{ 'is-collapsed': custTreeCollapsed }">
          <template v-if="!custTreeCollapsed">
          <div class="cust-tree-header">
            <div class="tree-title"><span class="glyph"></span>客户分类</div>
            <div class="tree-header-actions">
              <el-tooltip content="展开/折叠" placement="top">
                <el-button link type="primary" icon="Sort" @click="toggleCustTreeExpand" />
              </el-tooltip>
              <el-tooltip content="刷新" placement="top">
                <el-button link type="primary" @click="reloadCustPanel"><el-icon><RefreshRight /></el-icon></el-button>
              </el-tooltip>
              <el-tooltip content="收起客户分类" placement="top">
                <el-button link type="primary" icon="Fold" @click="toggleCustTree" />
              </el-tooltip>
            </div>
          </div>
          <div class="cust-all" :class="{ active: !currentCustomer }" @click="clearCustomerFilter">
            <el-icon><User /></el-icon>
            <span>全部客户</span>
            <span class="cust-all-tip">{{ currentCustomer ? '返回全部' : '当前范围' }}</span>
          </div>
          <div class="cust-tree-search">
            <el-input v-model="custKeyword" placeholder="搜索客户" clearable>
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
          <el-tree
            ref="custTreeRef"
            class="cust-tree"
            :data="custTreeData"
            :props="{ label: 'treeLabel', children: 'children' }"
            node-key="treeKey" highlight-current default-expand-all
            :expand-on-click-node="true"
            :filter-node-method="filterCustNode"
            @node-click="handleTreeNodeClick">
            <template #default="{ data }">
              <span class="tree-node">
                <span v-if="!data.isCustomer" class="tree-icon" :class="data.parentId === 0 ? 'lv1' : 'lv2'">
                  <el-icon><FolderOpened v-if="data.children && data.children.length" /><Folder v-else /></el-icon>
                </span>
                <span v-else class="tree-icon lv-cust"><el-icon><User /></el-icon></span>
                <span class="tree-node-name">{{ data.treeLabel }}</span>
                <span v-if="!data.isCustomer && data.children && data.children.length" class="tree-count">{{ data.children.length }}</span>
              </span>
            </template>
          </el-tree>
          </template>
          <div v-else class="collapsed-tree-label" @click="toggleCustTree">客户分类</div>
        </div>
      </el-col>
      <el-col :span="custTreeCollapsed ? 23 : 19">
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
            <el-input v-model="queryParams.policyNo" placeholder="政策编号" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <div class="control is-select">
            <el-select v-model="queryParams.priceType" placeholder="价格类型" clearable @change="handleQuery">
              <el-option v-for="d in mk_price_type" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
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
            <el-select v-model="queryParams.status" placeholder="状态" clearable @change="handleQuery">
              <el-option v-for="item in statusOptions" :key="item.value" :label="item.label" :value="item.value" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <div class="control">
            <el-input v-model="queryParams.materialName" placeholder="商品名称" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <div class="control is-select">
            <el-select v-model="queryParams.customerLevel" placeholder="客户等级" clearable @change="handleQuery">
              <el-option v-for="d in marketing_customer_level" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <div class="control">
            <el-date-picker v-model="queryParams.params.beginStartDate" type="date" value-format="YYYY-MM-DD" placeholder="生效日期起" clearable style="width:100%" @change="handleQuery" />
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <div class="control">
            <el-date-picker v-model="queryParams.params.endStartDate" type="date" value-format="YYYY-MM-DD" placeholder="生效日期止" clearable style="width:100%" @change="handleQuery" />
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

    <!-- ===== Table Section（选中客户时：列表按客户过滤，并融合客户价格列与工具） ===== -->
    <div class="surface">
      <!-- Status Tabs -->
      <div class="status-tabs">
        <div class="tabs-track">
          <button class="status-tab" :class="{ 'is-active': activeStatusTab === 'all' }" @click="handleStatusTabClick('all')">
            <span class="dot"></span><span>全部</span><span class="count">{{ statusCounts.all || 0 }}</span>
          </button>
          <button class="status-tab tab-green" :class="{ 'is-active': activeStatusTab === '0' }" @click="handleStatusTabClick('0')">
            <span class="dot"></span><span>启用</span><span class="count">{{ statusCounts['0'] || 0 }}</span>
          </button>
          <button class="status-tab tab-gray" :class="{ 'is-active': activeStatusTab === '1' }" @click="handleStatusTabClick('1')">
            <span class="dot"></span><span>停用</span><span class="count">{{ statusCounts['1'] || 0 }}</span>
          </button>
        </div>
        <button class="tip-pill" @click="showStatusHelp = true">
          <el-icon><WarningFilled /></el-icon><span>业务操作说明</span>
        </button>
      </div>

      <div class="toolbar">
        <div class="left">
          <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['marketing:price:add']">新增</el-button>
          <el-button type="success" plain icon="Edit" :disabled="single" @click="handleUpdate()" v-hasPermi="['marketing:price:edit']">修改</el-button>
          <el-button type="danger" plain icon="Delete" :disabled="multiple" @click="handleDelete()" v-hasPermi="['marketing:price:remove']">删除</el-button>
          <el-button type="warning" plain icon="Download" @click="handleExport" v-hasPermi="['marketing:price:export']">导出</el-button>
          <el-button type="warning" plain icon="Upload" @click="priceToolsRef && priceToolsRef.openImport()" v-hasPermi="['mk:customerPrice:import', 'marketing:price:edit']">导入价格</el-button>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="pricePolicy_columns" />
        </div>
      </div>

      <div class="table-wrap">
        <el-table ref="tableRef" v-loading="loading" :data="policyList" border class="app-table" @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd">
          <el-table-column type="selection" width="50" align="center" />
          <el-table-column type="index" label="序号" key="序号" :width="colWidth('序号', 60)" resizable align="center" />
          <el-table-column label="政策编号" prop="policyNo" key="policyNo" :width="colWidth('policyNo', 150)" resizable v-if="columns.policyNo.visible">
            <template #default="scope"><span class="mono">{{ scope.row.policyNo }}</span></template>
          </el-table-column>
          <el-table-column label="价格类型" prop="priceType" key="priceType" :width="colWidth('priceType', 110)" resizable align="center" v-if="columns.priceType.visible">
            <template #default="scope">
              <span class="badge" :class="priceTypeBadgeClass(scope.row.priceType)"><span class="dot"></span>{{ dictLabel(mk_price_type, scope.row.priceType) }}</span>
            </template>
          </el-table-column>
          <el-table-column label="客户名称" prop="customerName" key="customerName" :width="colWidth('customerName', 160)" resizable show-overflow-tooltip v-if="columns.customerName.visible">
            <template #default="scope">{{ scope.row.customerName || '—' }}</template>
          </el-table-column>
          <el-table-column label="客户等级" prop="customerLevel" key="customerLevel" :width="colWidth('customerLevel', 100)" resizable align="center" v-if="columns.customerLevel.visible">
            <template #default="scope"><dict-tag v-if="scope.row.customerLevel" :options="scope.row.priceType === '3' ? mk_dealer_level : marketing_customer_level" :value="scope.row.customerLevel" /><span v-else class="text-muted">—</span></template>
          </el-table-column>
          <el-table-column label="商品名称" prop="materialName" key="materialName" :min-width="colWidth('materialName', 150)" resizable show-overflow-tooltip v-if="columns.materialName.visible" />
          <el-table-column label="政策单价" prop="unitPrice" key="unitPrice" :width="colWidth('unitPrice', 110)" resizable align="center" v-if="columns.unitPrice.visible">
            <template #default="scope"><span class="mono">{{ scope.row.unitPrice }}</span></template>
          </el-table-column>
          <!-- ===== 客户价格融合列（始终显示，数据按行所属客户+商品取价目/商品档案） ===== -->
          <el-table-column label="最新进价" prop="costPrice" key="costPrice" :width="colWidth('costPrice', 90)" resizable align="right" v-if="columns.costPrice.visible">
            <template #default="scope">{{ scope.row.costPrice != null ? scope.row.costPrice : '—' }}</template>
          </el-table-column>
          <el-table-column label="默认售价" prop="defaultPrice" key="defaultPrice" :width="colWidth('defaultPrice', 140)" resizable align="center" v-if="columns.defaultPrice.visible">
            <template #default="scope">
              <el-input-number v-if="scope.row.customerId" v-model="scope.row.defaultPrice" :min="0" :precision="2" :controls="false" size="small" style="width:110px" placeholder="未设价" @change="saveRowPrice(scope.row)" />
              <span v-else class="text-muted">—</span>
            </template>
          </el-table-column>
          <el-table-column label="价格锁定" prop="priceLocked" key="priceLocked" :width="colWidth('priceLocked', 85)" resizable align="center" v-if="columns.priceLocked.visible">
            <template #default="scope">
              <el-switch v-if="scope.row.customerId" v-model="scope.row.customerPriceLocked" active-value="1" inactive-value="0" @change="saveRowPrice(scope.row)" />
              <span v-else class="text-muted">—</span>
            </template>
          </el-table-column>
          <el-table-column label="当前生效价" prop="currentPrice" key="currentPrice" :width="colWidth('currentPrice', 100)" resizable align="center" v-if="columns.currentPrice.visible">
            <template #default="scope"><span class="mono current-price">{{ effectivePrice(scope.row) != null ? effectivePrice(scope.row) : '未设价' }}</span></template>
          </el-table-column>
          <el-table-column label="生效日期" prop="startDate" key="startDate" :width="colWidth('startDate', 110)" resizable align="center" v-if="columns.startDate.visible">
            <template #default="scope">{{ scope.row.startDate || '—' }}</template>
          </el-table-column>
          <el-table-column label="失效日期" prop="endDate" key="endDate" :width="colWidth('endDate', 110)" resizable align="center" v-if="columns.endDate.visible">
            <template #default="scope">{{ scope.row.endDate || '—' }}</template>
          </el-table-column>
          <el-table-column label="状态" prop="status" key="status" :width="colWidth('status', 90)" resizable align="center" v-if="columns.status.visible">
            <template #default="scope">
              <span class="badge" :class="scope.row.status === '0' ? 'green' : 'gray'"><span class="dot"></span>{{ scope.row.status === '0' ? '启用' : '停用' }}</span>
            </template>
          </el-table-column>
          <el-table-column label="操作" :width="colWidth('操作', 200)" align="center" fixed="right" class-name="col-action">
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="primary" icon="View" @click="handleView(scope.row)" v-hasPermi="['marketing:price:query']">详情</el-button>
                <el-button link type="primary" icon="Edit" @click="handleUpdate(scope.row)" v-hasPermi="['marketing:price:edit']">修改</el-button>
                <el-button v-if="scope.row.customerId" link type="primary" icon="Document" @click="openRowLog(scope.row)" v-hasPermi="['marketing:price:query', 'mk:customerPrice:list']">日志</el-button>
                <el-button link type="danger" icon="Delete" @click="handleDelete(scope.row)" v-hasPermi="['marketing:price:remove']">删除</el-button>
              </div>
            </template>
          </el-table-column>
        </el-table>
      </div>
      <div class="table-pager">
        <pagination v-show="total > 0" :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
      </div>
    </div>

    <!-- 客户价格工具（导入/日志/授权弹窗，无可见列表，功能融入上方政策表格；未选客户时日志展示全部客户） -->
    <CustomerPricePanel ref="priceToolsRef" :customer="currentCustomer" @saved="getList" />

    <!-- ===== 新增/修改弹框 ===== -->
    <el-dialog v-model="open" width="680px" append-to-body draggable class="rd-dialog" @closed="cancel">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/></svg></div>
          <span class="rd-detail-header-title">{{ title }}</span>
        </div>
      </template>
      <el-form ref="policyRef" :model="form" :rules="rules" label-width="100px">
        <div class="rd-page">
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('c1')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/></svg></span>基本信息</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c1 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.c1">
              <el-row :gutter="20">
                <el-col :span="24">
                  <el-form-item label="价格类型" prop="priceType">
                    <el-radio-group v-model="form.priceType" @change="onPriceTypeChange">
                      <el-radio value="1">客户专价</el-radio>
                      <el-radio value="2">等级价</el-radio>
                      <el-radio value="3">经销商供货价</el-radio>
                    </el-radio-group>
                  </el-form-item>
                </el-col>
              </el-row>
            </div>
          </section>
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('c2')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M23 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/></svg></span>适用对象</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c2 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.c2">
              <el-row :gutter="20">
                <el-col v-if="form.priceType === '1'" :span="24">
                  <el-form-item label="客户" prop="customerId">
                    <el-input :model-value="form.customerName" readonly placeholder="点击选择客户（客户专价必选）" @click="openCustomerPicker">
                      <template v-if="form.customerId" #append><el-button icon="CircleClose" @click.stop="clearCustomer" /></template>
                      <template v-else #append><el-button icon="Search" @click="openCustomerPicker" /></template>
                    </el-input>
                  </el-form-item>
                </el-col>
                <el-col v-if="form.priceType === '2'" :span="24">
                  <el-form-item label="客户等级" prop="customerLevel">
                    <el-select v-model="form.customerLevel" placeholder="请选择客户等级（等级价必选）" clearable style="width: 100%">
                      <el-option v-for="d in marketing_customer_level" :key="d.value" :label="d.label" :value="d.value" />
                    </el-select>
                  </el-form-item>
                </el-col>
                <el-col v-if="form.priceType === '3'" :span="24">
                  <el-form-item label="经销层级" prop="customerLevel">
                    <el-select v-model="form.customerLevel" placeholder="请选择经销层级（供货价必选）" clearable style="width: 100%">
                      <el-option v-for="d in mk_dealer_level" :key="d.value" :label="d.label" :value="d.value" />
                    </el-select>
                    <div style="width:100%;color:var(--ink-500);font-size:12px;line-height:1.6">按经销商层级供货：一级/二级经销商下单时自动匹配对应层级供货价</div>
                  </el-form-item>
                </el-col>
              </el-row>
            </div>
          </section>
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('c3')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="12" y1="1" x2="12" y2="23"/><path d="M17 5H9.5a3.5 3.5 0 0 0 0 7h5a3.5 3.5 0 0 1 0 7H6"/></svg></span>价格与商品</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c3 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.c3">
              <el-row :gutter="20">
                <el-col :span="12">
                  <el-form-item label="政策单价" prop="unitPrice">
                    <el-input-number v-model="form.unitPrice" :precision="4" :min="0" :step="0.01" controls-position="right" style="width: 100%" placeholder="请输入政策单价" />
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="商品" prop="materialId">
                    <el-input :model-value="form.materialName" readonly placeholder="点击选择商品" @click="openMaterialPicker">
                      <template v-if="form.materialId" #append><el-button icon="CircleClose" @click.stop="clearMaterial" /></template>
                      <template v-else #append><el-button icon="Search" @click="openMaterialPicker" /></template>
                    </el-input>
                  </el-form-item>
                </el-col>
              </el-row>
              <el-row :gutter="20">
                <el-col :span="8">
                  <el-form-item label="最新进价">
                    <el-input :model-value="form.costPrice != null ? String(form.costPrice) : ''" disabled placeholder="—" />
                  </el-form-item>
                </el-col>
                <el-col :span="8">
                  <el-form-item label="默认售价" prop="defaultPrice">
                    <el-input-number v-model="form.defaultPrice" :min="0" :precision="2" :controls="false" style="width:100%" :disabled="!form.customerId" placeholder="未设价" />
                  </el-form-item>
                </el-col>
                <el-col :span="8">
                  <el-form-item label="价格锁定" prop="customerPriceLocked">
                    <el-switch v-model="form.customerPriceLocked" active-value="1" inactive-value="0" :disabled="!form.customerId" />
                  </el-form-item>
                </el-col>
              </el-row>
              <el-row :gutter="20">
                <el-col :span="8">
                  <el-form-item label="当前生效价">
                    <span class="mono current-price">{{ formEffectivePrice != null ? formEffectivePrice : '未设价' }}</span>
                  </el-form-item>
                </el-col>
                <el-col :span="16">
                  <div class="form-help">默认售价、价格锁定按“客户+商品”保存到客户商品价目；等级价、经销商供货价无客户维度，不支持维护。</div>
                </el-col>
              </el-row>
            </div>
          </section>
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('c4')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="18" rx="2" ry="2"/><line x1="16" y1="2" x2="16" y2="6"/><line x1="8" y1="2" x2="8" y2="6"/><line x1="3" y1="10" x2="21" y2="10"/></svg></span>有效期与状态</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c4 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.c4">
              <el-row :gutter="20">
                <el-col :span="12">
                  <el-form-item label="生效日期" prop="startDate">
                    <el-date-picker v-model="form.startDate" type="date" value-format="YYYY-MM-DD" placeholder="选择生效日期" style="width: 100%" />
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="失效日期" prop="endDate">
                    <el-date-picker v-model="form.endDate" type="date" value-format="YYYY-MM-DD" placeholder="选择失效日期" style="width: 100%" />
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="状态" prop="status">
                    <el-radio-group v-model="form.status">
                      <el-radio value="0">启用</el-radio>
                      <el-radio value="1">停用</el-radio>
                    </el-radio-group>
                  </el-form-item>
                </el-col>
                <el-col :span="24">
                  <el-form-item label="备注" prop="remark">
                    <el-input v-model="form.remark" type="textarea" :rows="2" placeholder="选填" maxlength="500" />
                  </el-form-item>
                </el-col>
              </el-row>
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

    <!-- ===== 详情弹窗 ===== -->
    <el-dialog v-model="viewOpen" width="760px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"/><circle cx="12" cy="12" r="3"/></svg>
          </div>
          <span class="rd-detail-header-title">价格政策详情</span>
          <div class="rd-detail-header-sub" v-if="viewForm.policyNo">
            <span class="rd-detail-header-divider"></span>
            <span class="rd-detail-header-no">编号：{{ viewForm.policyNo }}</span>
            <dict-tag :options="mk_price_type" :value="viewForm.priceType" />
          </div>
        </div>
      </template>
      <div class="rd-page">
        <!-- 基本信息 -->
        <section class="rd-card">
          <div class="rd-card-header">
            <div class="rd-card-title">
              <span class="rd-card-icon">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/></svg>
              </span>
              基本信息
            </div>
          </div>
          <div class="rd-card-body">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">政策编号</span><div class="rd-value"><span class="mono">{{ viewForm.policyNo }}</span></div></div>
              <div class="rd-item"><span class="rd-label">价格类型</span><div class="rd-value"><dict-tag :options="mk_price_type" :value="viewForm.priceType" /></div></div>
              <div class="rd-item"><span class="rd-label">状态</span><div class="rd-value"><span class="view-badge" :class="viewForm.status === '0' ? 'is-on' : 'is-off'"><span class="dot"></span>{{ viewForm.status === '0' ? '启用' : '停用' }}</span></div></div>
            </div>
          </div>
        </section>
        <!-- 适用对象（按价格类型条件渲染，避免无关占位字段） -->
        <section class="rd-card">
          <div class="rd-card-header">
            <div class="rd-card-title">
              <span class="rd-card-icon">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M23 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/></svg>
              </span>
              适用对象
            </div>
          </div>
          <div class="rd-card-body">
            <div class="rd-grid">
              <template v-if="viewForm.priceType === '1'">
                <div class="rd-item"><span class="rd-label">客户名称</span><div class="rd-value">{{ viewForm.customerName || '—' }}</div></div>
              </template>
              <template v-else-if="viewForm.priceType === '2'">
                <div class="rd-item"><span class="rd-label">客户等级</span><div class="rd-value"><dict-tag v-if="viewForm.customerLevel" :options="marketing_customer_level" :value="viewForm.customerLevel" /><span v-else>—</span></div></div>
              </template>
              <template v-else-if="viewForm.priceType === '3'">
                <div class="rd-item"><span class="rd-label">经销层级</span><div class="rd-value"><dict-tag v-if="viewForm.customerLevel" :options="mk_dealer_level" :value="viewForm.customerLevel" /><span v-else>—</span></div></div>
              </template>
              <template v-else>
                <div class="rd-item rd-item--full"><span class="rd-label">适用范围</span><div class="rd-value">全部客户（按客户商品价目统一取价）</div></div>
              </template>
            </div>
          </div>
        </section>
        <!-- 价格与商品 -->
        <section class="rd-card">
          <div class="rd-card-header">
            <div class="rd-card-title">
              <span class="rd-card-icon">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="12" y1="1" x2="12" y2="23"/><path d="M17 5H9.5a3.5 3.5 0 0 0 0 7h5a3.5 3.5 0 0 1 0 7H6"/></svg>
              </span>
              价格与商品
            </div>
          </div>
          <div class="rd-card-body">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">政策单价</span><div class="rd-value"><span class="mono" style="font-size:14px;font-weight:700;color:#dc2626;">￥{{ viewForm.unitPrice }}</span></div></div>
              <div class="rd-item"><span class="rd-label">商品名称</span><div class="rd-value">{{ viewForm.materialName || '—' }}</div></div>
            </div>
          </div>
        </section>
        <!-- 有效期与状态 -->
        <section class="rd-card">
          <div class="rd-card-header">
            <div class="rd-card-title">
              <span class="rd-card-icon">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><polyline points="12 6 12 12 16 14"/></svg>
              </span>
              有效期与状态
            </div>
          </div>
          <div class="rd-card-body">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">生效日期</span><div class="rd-value">{{ viewForm.startDate || '—' }}</div></div>
              <div class="rd-item"><span class="rd-label">失效日期</span><div class="rd-value">{{ viewForm.endDate || '—' }}</div></div>
              <div class="rd-item"><span class="rd-label">创建人</span><div class="rd-value">{{ viewForm.createBy || '—' }}</div></div>
              <div class="rd-item"><span class="rd-label">创建时间</span><div class="rd-value">{{ parseTime(viewForm.createTime) || '—' }}</div></div>
              <div class="rd-item rd-item--full"><span class="rd-label">备注</span><div class="rd-value" :class="{ 'rd-value--muted': !viewForm.remark }">{{ viewForm.remark || '暂无备注' }}</div></div>
            </div>
          </div>
        </section>
      </div>
      <template #footer>
        <div class="dialog-footer">
          <el-button type="primary" icon="Edit" @click="viewOpen = false; handleUpdate(viewForm)" v-hasPermi="['marketing:price:edit']">编 辑</el-button>
          <el-button @click="viewOpen = false">关 闭</el-button>
        </div>
      </template>
    </el-dialog>

    <!-- ===== 业务操作说明弹窗 ===== -->
    <el-dialog v-model="showStatusHelp" title="价格政策 - 业务操作说明" width="760px" append-to-body class="rd-dialog">
      <div class="help-body">
        <h4>功能定位</h4>
        <p>价格政策用于为指定客户或客户等级设定专属销售单价（客户专价 / 等级价），销售下单时系统自动按政策单价取价，覆盖标准售价。是"一客一价、大客户让价"的核心管理工具。</p>
        <h4>价格类型</h4>
        <ul>
          <li><b>客户专价</b>：绑定单个客户 + 单个商品，适用大客户谈判价</li>
          <li><b>等级价</b>：绑定客户等级 + 单个商品，同等级客户共享价格</li>
          <li><b>经销商供货价</b>：绑定经销层级（一级/二级）+ 单个商品，经销商下单按层级自动匹配供货价，取价优先级高于等级价</li>
        </ul>
        <h4>状态说明</h4>
        <ul>
          <li><b>启用</b>：政策生效中，下单取价时参与匹配（需在有效期内）</li>
          <li><b>停用</b>：暂停使用，不参与取价，可随时重新启用</li>
        </ul>
        <h4>重点业务规则</h4>
        <ul>
          <li>取价优先级：在有效期内且启用的客户专价 &gt; 等级价 &gt; 商品标准售价</li>
          <li>失效日期必须晚于生效日期；过期政策自动失效，无需手动停用</li>
          <li>同一客户+同一商品建议只保留一条启用政策，避免取价歧义</li>
        </ul>
        <h4>操作流程</h4>
        <p>新增政策（选类型 → 选对象 → 选商品填单价 → 设有效期）→ 启用 → 销售下单自动取价 → 到期或策略调整时停用</p>
      </div>
      <template #footer>
        <div class="dialog-footer"><el-button @click="showStatusHelp = false">关 闭</el-button></div>
      </template>
    </el-dialog>

    <!-- 客户选择器 / 商品选择器 -->
    <customer-picker ref="customerPickerRef" title="选择客户" @confirm="onCustomerPickerConfirm" />
    <material-picker ref="materialPickerRef" term="商品" title="选择商品" @confirm="onMaterialPickerConfirm" />
      </el-col>
    </el-row>
  </div>
</template>

<script setup name="MkPricePolicy">
import { listPolicy, getPolicy, addPolicy, updatePolicy, delPolicy } from "@/api/mk/pricePolicy"
import { listCustomer } from "@/api/mk/customer"
import { batchSavePrices } from '@/api/mk/customerPrice'
import { customerCategoryTree } from "@/api/wms/goodsCategory"
import CustomerPricePanel from './components/CustomerPricePanel.vue'
import CustomerPicker from '@/components/CustomerPicker/index.vue'
import MaterialPicker from '@/components/MaterialPicker/index.vue'
import { useDetailCard } from '@/composables/useDetailCard'
import { useColumnResize } from '@/composables/useColumnResize'
const { collapsedCards, toggleCard } = useDetailCard(['c1', 'c2', 'c3', 'c4'])

const { proxy } = getCurrentInstance()

// ==================== 左侧客户面板（两级树：一级分类 / 二级客户，点击客户 → 政策列表联动） ====================
const custCategoryTree = ref([])
const custTreeRef = ref(null)
const customerList = ref([])
const custKeyword = ref('')
const currentCustomer = ref(null)
const custTreeCollapsed = ref(false)
/** 收起/展开左侧客户分类栏 */
function toggleCustTree() { custTreeCollapsed.value = !custTreeCollapsed.value }

/** 加载客户分类树 */
function loadCustTree() {
  customerCategoryTree({}).then(res => { custCategoryTree.value = res.data || [] })
}
function loadCustomers() {
  listCustomer({ pageNum: 1, pageSize: 999 }).then(res => { customerList.value = res.rows || [] })
}
function reloadCustPanel() {
  loadCustTree()
  loadCustomers()
}
/** 全部展开/折叠客户分类树 */
function toggleCustTreeExpand() {
  const nodes = custTreeRef.value?.store?.nodesMap || {}
  const first = Object.values(nodes)[0]
  const expand = first ? !first.expanded : false
  Object.values(nodes).forEach(n => { n.expanded = expand })
}

/** 两级树数据：一级=客户分类，二级=分类下客户（无分类客户归入"未分类"虚拟节点） */
function toCustomerNode(c) {
  return { treeKey: 'c' + c.customerId, treeLabel: c.customerName, isCustomer: true, customerId: c.customerId, customerName: c.customerName, customerNo: c.customerNo, categoryId: c.categoryId }
}
const custTreeData = computed(() => {
  const cats = (custCategoryTree.value || []).map(cat => {
    const kids = (customerList.value || []).filter(c => c.categoryId === cat.categoryId).map(toCustomerNode)
    return { treeKey: 'g' + cat.categoryId, treeLabel: cat.categoryName, parentId: cat.parentId, categoryId: cat.categoryId, children: kids }
  })
  const orphans = (customerList.value || []).filter(c => c.categoryId == null || c.categoryId === 0)
  if (orphans.length) {
    cats.push({ treeKey: 'g-none', treeLabel: '未分类', parentId: 0, categoryId: null, children: orphans.map(toCustomerNode) })
  }
  return cats
})
/** 树搜索：客户匹配名称/编号，分类匹配自身名称或任一子客户 */
function filterCustNode(value, data) {
  if (!value) return true
  const kw = value.toLowerCase()
  const hit = d => (d.treeLabel || '').toLowerCase().includes(kw) || (d.customerNo || '').toLowerCase().includes(kw)
  if (data.isCustomer) return hit(data)
  return (data.treeLabel || '').toLowerCase().includes(kw) || (data.children || []).some(hit)
}
watch(custKeyword, v => { custTreeRef.value && custTreeRef.value.filter(v) })

/** 树节点点击：客户节点 → 选中客户联动政策列表；分类节点 → 仅展开/折叠 */
function handleTreeNodeClick(data) {
  if (data.isCustomer) selectCustomer({ customerId: data.customerId, customerName: data.customerName })
}
/** 选中客户：政策列表按客户过滤 */
function selectCustomer(c) {
  if (currentCustomer.value && currentCustomer.value.customerId === c.customerId) return
  currentCustomer.value = c
  queryParams.value.customerId = c.customerId
  queryParams.value.customerName = undefined
  handleQuery()
}
/** 清除客户过滤（全部客户） */
function clearCustomerFilter() {
  currentCustomer.value = null
  custTreeRef.value?.setCurrentKey(null)
  queryParams.value.customerId = undefined
  handleQuery()
}

// ==================== 客户价格融合（列表联查商品进价与客户价目，未选客户同样展示） ====================
const priceToolsRef = ref(null)

/** 当前生效价：启用且在有效期内的政策单价优先，否则回落该客户商品默认售价 */
function effectivePrice(row) {
  const today = proxy.parseTime(new Date(), '{y}-{m}-{d}')
  const s = row.startDate || ''
  const e = row.endDate || ''
  const inRange = (!s || s <= today) && (!e || e >= today)
  if (row.status === '0' && inRange && row.unitPrice != null) return row.unitPrice
  return row.defaultPrice != null ? row.defaultPrice : null
}
/** 行内保存客户默认售价/锁定（复用客户价目批量保存接口，按行所属客户） */
function saveRowPrice(row) {
  const customerId = row.customerId || (currentCustomer.value && currentCustomer.value.customerId)
  if (!customerId) return
  if (row.defaultPrice == null) {
    if ((row.customerPriceLocked || '0') === '1') proxy.$modal.msgWarning('请先填写默认售价再锁定价格')
    return
  }
  batchSavePrices(customerId, [{
    materialId: row.materialId,
    defaultPrice: row.defaultPrice,
    effectiveDate: null,
    priceLocked: row.customerPriceLocked || '0'
  }]).then(() => {
    proxy.$modal.msgSuccess('价格已保存')
    getList()
  })
}
/** 打开单条政策的价格变更日志（客户×商品维度） */
function openRowLog(row) {
  if (!row.customerId) {
    proxy.$modal.msgWarning('等级价/供货价无客户价格变更日志')
    return
  }
  priceToolsRef.value && priceToolsRef.value.openLog(row)
}
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('pricePolicy_index')
const { mk_price_type, marketing_customer_level, mk_dealer_level } = proxy.useDict("mk_price_type", "marketing_customer_level", "mk_dealer_level")

// 列显隐配置
const defaultColumns = {
  policyNo: { label: '政策编号', visible: true },
  priceType: { label: '价格类型', visible: true },
  customerName: { label: '客户名称', visible: true },
  customerLevel: { label: '客户等级', visible: true },
  materialName: { label: '商品名称', visible: true },
  unitPrice: { label: '政策单价', visible: true },
  costPrice: { label: '最新进价', visible: true },
  defaultPrice: { label: '默认售价', visible: true },
  priceLocked: { label: '价格锁定', visible: true },
  currentPrice: { label: '当前生效价', visible: true },
  startDate: { label: '生效日期', visible: true },
  endDate: { label: '失效日期', visible: true },
  status: { label: '状态', visible: true }
}
function loadColumnVisibility() {
  try {
    const saved = localStorage.getItem('pricePolicy_columns')
    if (saved) {
      const parsed = JSON.parse(saved)
      const result = {}
      Object.keys(defaultColumns).forEach(key => {
        result[key] = { label: defaultColumns[key].label, visible: parsed[key] !== undefined ? parsed[key] : defaultColumns[key].visible }
      })
      return result
    }
  } catch (e) {}
  return { ...defaultColumns }
}
const columns = ref(loadColumnVisibility())

const policyList = ref([])
const open = ref(false)
const loading = ref(true)
const showSearch = ref(true)
const ids = ref([])
const single = ref(true)
const multiple = ref(true)
const total = ref(0)
const title = ref("")
const customerPickerRef = ref(null)
const materialPickerRef = ref(null)
const statusOptions = [{ value: '0', label: '启用' }, { value: '1', label: '停用' }]

// ===== 高级筛选 / 状态卡片 / 详情 / 说明 =====
const showAdvanced = ref(false)
const statusCounts = ref({ all: 0, '0': 0, '1': 0 })
const activeStatusTab = ref('all')
const showStatusHelp = ref(false)
const viewOpen = ref(false)
const viewForm = ref({})

function handleStatusTabClick(status) {
  activeStatusTab.value = status
  queryParams.value.status = status === 'all' ? undefined : status
  handleQuery()
}

function loadStatusCounts() {
  listPolicy({ pageNum: 1, pageSize: 999 }).then(res => {
    const counts = { all: res.total, '0': 0, '1': 0 }
    ;(res.rows || []).forEach(r => { if (counts[r.status] !== undefined) counts[r.status]++ })
    statusCounts.value = counts
  }).catch(() => { statusCounts.value = { all: 0 } })
}

function handleView(row) {
  getPolicy(row.policyId).then(response => {
    viewForm.value = response.data || row
    viewOpen.value = true
  })
}

const data = reactive({
  form: {},
  queryParams: { pageNum: 1, pageSize: 10, policyNo: undefined, priceType: undefined, customerName: undefined, customerLevel: undefined, materialName: undefined, customerId: undefined, status: undefined, params: { beginStartDate: undefined, endStartDate: undefined } },
  rules: {
    priceType: [{ required: true, message: "请选择价格类型", trigger: "change" }],
    materialId: [{ required: true, message: "请选择商品", trigger: "change" }],
    unitPrice: [{ required: true, message: "政策单价不能为空", trigger: "blur" }],
    startDate: [{ required: true, message: "生效日期不能为空", trigger: "change" }],
    endDate: [{ required: true, message: "失效日期不能为空", trigger: "change" }]
  }
})
const { queryParams, form, rules } = toRefs(data)

const activeFilterCount = computed(() => {
  let count = 0
  if (queryParams.value.policyNo) count++
  if (queryParams.value.priceType) count++
  if (queryParams.value.customerName) count++
  if (queryParams.value.status) count++
  if (queryParams.value.materialName) count++
  if (queryParams.value.customerLevel) count++
  if (queryParams.value.params?.beginStartDate) count++
  if (queryParams.value.params?.endStartDate) count++
  return count
})

function getList() {
  loading.value = true
  listPolicy(queryParams.value).then(response => {
    policyList.value = response.rows
    total.value = response.total
    loading.value = false
    applySavedWidths()
  })
  loadStatusCounts()
}

function handleQuery() {
  queryParams.value.pageNum = 1
  getList()
}

function resetQuery() {
  queryParams.value.policyNo = undefined
  queryParams.value.priceType = undefined
  queryParams.value.customerName = undefined
  queryParams.value.customerLevel = undefined
  queryParams.value.materialName = undefined
  queryParams.value.status = undefined
  queryParams.value.params = { beginStartDate: undefined, endStartDate: undefined }
  currentCustomer.value = null
  custTreeRef.value?.setCurrentKey(null)
  queryParams.value.customerId = undefined
  handleQuery()
}

function handleSelectionChange(selection) {
  ids.value = selection.map(item => item.policyId)
  single.value = selection.length !== 1
  multiple.value = !selection.length
}

/** 表单重置 */
function reset() {
  form.value = { policyId: null, policyNo: undefined, policyName: undefined, priceType: '1', customerId: null, customerName: undefined, customerLevel: undefined, materialId: null, materialName: undefined, costPrice: undefined, unitPrice: undefined, defaultPrice: undefined, customerPriceLocked: '0', startDate: undefined, endDate: undefined, status: '0', remark: undefined }
  proxy.resetForm("policyRef")}

function handleAdd() {
  reset()
  open.value = true
  title.value = "新增价格政策"
}

function handleUpdate(row) {
  reset()
  const policyId = row ? row.policyId : ids.value[0]
  getPolicy(policyId).then(response => {
    form.value = response.data
    open.value = true
    title.value = "修改价格政策"
  })
}

function cancel() {
  open.value = false
  reset()
}

/** 价格类型切换联动：清理另一类型的专属字段 */
function onPriceTypeChange(v) {
  if (v === '1') {
    form.value.customerLevel = undefined
  } else if (v === '2') {
    form.value.customerId = null
    form.value.customerName = undefined
    form.value.defaultPrice = undefined
    form.value.customerPriceLocked = '0'
  } else if (v === '3') {
    form.value.customerId = null
    form.value.customerName = undefined
    form.value.defaultPrice = undefined
    form.value.customerPriceLocked = '0'
  }
}

/** 表单当前生效价（与列表展示口径一致） */
const formEffectivePrice = computed(() => {
  const f = form.value
  const today = proxy.parseTime(new Date(), '{y}-{m}-{d}')
  const inRange = (!f.startDate || f.startDate <= today) && (!f.endDate || f.endDate >= today)
  if (f.status === '0' && inRange && f.unitPrice != null) return f.unitPrice
  return f.defaultPrice != null ? f.defaultPrice : null
})

/** 客户选择 */
function openCustomerPicker() { customerPickerRef.value.open(form.value.customerId || undefined) }
function clearCustomer() { form.value.customerId = null; form.value.customerName = undefined }
function onCustomerPickerConfirm(customer) {
  form.value.customerId = customer.customerId
  form.value.customerName = customer.customerName
}

/** 商品选择 */
function openMaterialPicker() { materialPickerRef.value.open(form.value.materialId || undefined) }
function clearMaterial() { form.value.materialId = null; form.value.materialName = undefined; form.value.costPrice = undefined }
function onMaterialPickerConfirm(material) {
  form.value.materialId = material.materialId
  form.value.materialName = material.materialName
  form.value.costPrice = material.costPrice
}

function submitForm() {
  proxy.$refs["policyRef"].validate(valid => {
    if (valid) {
      if (form.value.priceType === '1' && !form.value.customerId) {
        proxy.$modal.msgWarning("客户专价必须选择客户")
        return
      }
      if (form.value.priceType === '2' && !form.value.customerLevel) {
        proxy.$modal.msgWarning("等级价必须选择客户等级")
        return
      }
      if (form.value.priceType === '3' && !form.value.customerLevel) {
        proxy.$modal.msgWarning("经销商供货价必须选择经销层级")
        return
      }
      if (form.value.unitPrice == null || form.value.unitPrice <= 0) {
        proxy.$modal.msgWarning("政策单价必须大于0")
        return
      }
      if (form.value.startDate && form.value.endDate && form.value.endDate < form.value.startDate) {
        proxy.$modal.msgWarning("失效日期不能早于生效日期")
        return
      }
      if (form.value.customerId && form.value.defaultPrice == null && (form.value.customerPriceLocked || '0') === '1') {
        proxy.$modal.msgWarning("请先填写默认售价再锁定价格")
        return
      }
      const isUpdate = form.value.policyId != null
      const req = isUpdate ? updatePolicy(form.value) : addPolicy(form.value)
      req.then(() => syncFormCustomerPrice()).then(() => {
        proxy.$modal.msgSuccess(isUpdate ? "修改成功" : "新增成功")
        open.value = false
        getList()
      }).catch(() => {})
    }
  })
}

/** 保存表单中的客户默认售价/锁定到客户商品价目（仅客户维度） */
function syncFormCustomerPrice() {
  const f = form.value
  if (!f.customerId || !f.materialId || f.defaultPrice == null) return Promise.resolve()
  return batchSavePrices(f.customerId, [{
    materialId: f.materialId,
    defaultPrice: f.defaultPrice,
    effectiveDate: null,
    priceLocked: f.customerPriceLocked || '0'
  }])
}

function handleDelete(row) {
  const delIds = row ? [row.policyId] : ids.value
  const count = delIds.length
  const msg = count > 1 ? `确认删除选中的 ${count} 条价格政策？` : '确认删除？'
  proxy.$modal.confirm(msg).then(() => {
    return delPolicy(delIds.join(','))
  }).then(() => {
    getList()
    proxy.$modal.msgSuccess("删除成功")
  }).catch(e => { if (e !== 'cancel' && e !== 'close') proxy.$modal.msgError('删除失败：' + (e?.message || e)) })
}

function handleExport() {
  proxy.download("mk/pricePolicy/export", { ...queryParams.value }, `pricePolicy_${new Date().getTime()}.xlsx`)
}

/** 工具函数 */
function dictLabel(options, v) {
  if (v == null || v === "") return "-"
  const item = (options || []).find(d => d.value == v)
  return item ? item.label : v
}
function priceTypeBadgeClass(v) {
  const item = (mk_price_type.value || []).find(d => d.value == v)
  const map = { primary: 'blue', success: 'green', info: 'gray', warning: 'amber', danger: 'red' }
  return map[item ? item.listClass : ''] || 'gray'
}

onMounted(() => {
  getList()
  loadCustomers()
  loadCustTree()
})
</script>

<style scoped>
/* 左侧客户面板（与客户管理页左分类树样式一致） */
.cust-panel { padding: 12px; position: sticky; top: 12px; max-height: calc(100vh - 90px); overflow-y: auto; display: flex; flex-direction: column; }
.cust-panel.is-collapsed { padding: 8px 2px; }
.collapsed-tree-label { writing-mode: vertical-rl; text-align: center; margin: 0 auto; font-size: 13px; font-weight: bold; color: #1f4e79; letter-spacing: 4px; cursor: pointer; padding: 12px 0; }
.collapsed-tree-label:hover { color: #409eff; }
.cust-panel .cust-tree { flex: 1; overflow: auto; }
.cust-tree-header { display: flex; justify-content: space-between; align-items: center; padding: 4px 4px 10px; border-bottom: 1px solid #eef0f3; margin-bottom: 8px; }
.cust-panel .tree-title { display: flex; align-items: center; gap: 8px; flex-shrink: 0; white-space: nowrap; font-size: 14px; font-weight: 600; color: #1f4e79; }
.cust-panel .tree-title .glyph { width: 4px; height: 14px; background: #d97706; border-radius: 2px; }
.tree-header-actions { display: flex; align-items: center; gap: 2px; flex-shrink: 0; }
.cust-tree-search { padding: 0 2px 8px; }
.cust-all { display: flex; align-items: center; gap: 7px; padding: 7px 10px; margin: 0 2px 8px; border-radius: 6px; font-size: 13px; font-weight: 600; color: #1f4e79; background: #f0f6ff; cursor: pointer; border: 1px solid #dbeafe; transition: background-color .15s ease; }
.cust-all:hover { background: #e0edff; }
.cust-all.active { background: #e6f1ff; border-color: #b6d4fe; }
.cust-all-tip { margin-left: auto; font-size: 11px; font-weight: 400; color: #6b7280; }
/* 二级客户节点样式与数量徽标 */
.cust-panel .tree-icon.lv-cust { background: #f0fdf4; color: #16a34a; border: 1px solid #bbf7d0; }
.cust-panel .tree-count { margin-left: auto; flex-shrink: 0; font-size: 11px; color: #94a3b8; background: #f1f5f9; border-radius: 999px; padding: 0 7px; line-height: 17px; }
.cust-empty { font-size: 12px; color: #999; padding: 8px; text-align: center; }
/* tree 节点样式（与客户管理页一致） */
.cust-panel :deep(.el-tree-node__content) { height: 34px; margin: 2px 0; border-radius: 6px; transition: background-color .15s ease; }
.cust-panel :deep(.el-tree-node__content:hover) { background-color: #f0f7ff; }
.cust-panel :deep(.el-tree-node.is-current > .el-tree-node__content) { background-color: #e6f1ff; }
.cust-panel :deep(.el-tree-node__expand-icon) { color: #a0aec0; font-size: 13px; }
.cust-panel :deep(.el-tree-node__expand-icon.is-leaf) { color: transparent; }
.cust-panel .tree-node { display: inline-flex; align-items: center; gap: 7px; flex: 1; min-width: 0; overflow: hidden; }
.cust-panel .tree-icon { display: inline-flex; align-items: center; justify-content: center; width: 22px; height: 22px; border-radius: 6px; flex-shrink: 0; font-size: 13px; }
.cust-panel .tree-icon.lv1 { background: #fff7ed; color: #ea580c; border: 1px solid #fed7aa; }
.cust-panel .tree-icon.lv2 { background: #eff6ff; color: #2563eb; border: 1px solid #bfdbfe; }
.cust-panel .tree-node-name { flex: 1; min-width: 0; font-size: 13px; color: #303133; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
.mono { font-family: "JetBrains Mono", Consolas, monospace; font-size: 12px; }
/* 当前生效价 */
.current-price { color: #1f4e79; font-weight: 600; }
/* 表单说明文字 */
.form-help { width: 100%; color: var(--ink-500); font-size: 12px; line-height: 1.6; padding-top: 6px; }
/* 详情弹窗（append-to-body，不适用 .mk-list-page 容器作用域）状态徽章 */
.view-badge { display: inline-flex; align-items: center; gap: 5px; padding: 3px 9px; border-radius: 999px; font-size: 13px; font-weight: 600; line-height: 1; border: 1px solid transparent; }
.view-badge .dot { width: 6px; height: 6px; border-radius: 50%; }
.view-badge.is-on { color: #047857; background: #ecfdf5; border-color: #a7f3d0; }
.view-badge.is-on .dot { background: #10b981; }
.view-badge.is-off { color: #6b7280; background: #f3f4f6; border-color: #e5e7eb; }
.view-badge.is-off .dot { background: #9ca3af; }
.help-body h4 { margin: 14px 0 6px; color: #303133; font-size: 14px; }
.help-body h4:first-child { margin-top: 0; }
.help-body p, .help-body li { font-size: 13px; color: #606266; line-height: 1.8; }
.help-body ul { margin: 0; padding-left: 20px; }

/* 状态卡片颜色 */
.wms-list-page .status-tab.tab-green .dot { background: var(--green-500); }
.wms-list-page .status-tab.tab-green .count { background: var(--green-50); color: var(--green-700); }
.wms-list-page .status-tab.is-active.tab-green .count { background: var(--green-500); color: #fff; }
.wms-list-page .status-tab.tab-gray .dot { background: var(--ink-400); }
.wms-list-page .status-tab.tab-gray .count { background: var(--ink-100); color: var(--ink-500); }
.wms-list-page .status-tab.is-active.tab-gray .count { background: var(--ink-400); color: #fff; }
</style>
