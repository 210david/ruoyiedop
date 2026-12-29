<template>
  <div class="app-container pdm-craft-page">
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
        <div class="field"><div class="control">
            <el-input v-model="queryParams.craftNo" placeholder="工艺编号" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field"><div class="control">
            <el-input v-model="queryParams.craftName" placeholder="工艺名称" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field"><div class="control">
            <el-input v-model="queryParams.productName" placeholder="产品名称" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field"><div class="control">
            <el-input v-model="queryParams.productCode" placeholder="产品编码" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field" v-show="showAdvanced"><div class="control">
            <el-date-picker v-model="dateRange" type="daterange" range-separator="-" start-placeholder="创建时间起" end-placeholder="创建时间止" value-format="YYYY-MM-DD" style="width: 100%" @change="handleQuery" />
          </div>
        </div>
      </div>
      <div class="filter-actions">
        <div class="filter-info">
          <el-icon><Filter /></el-icon> 支持回车快速搜索
        </div>
        <div class="filter-buttons">
          <el-button icon="RefreshLeft" @click="resetQuery">重置</el-button>
          <el-button type="primary" icon="Search" @click="handleQuery">搜索</el-button>
        </div>
      </div>
    </div>

    <!-- ===== Table Section ===== -->
    <div class="surface">
      <div class="status-tabs">
        <div class="tabs-track">
          <button class="status-tab" :class="{ 'is-active': activeStatusTab === 'all' }" @click="handleStatusTabClick('all')">
            <span class="dot"></span><span>全部</span><span class="count">{{ statusCounts.all || 0 }}</span>
          </button>
          <button v-for="d in pdm_craft_status" :key="d.value" class="status-tab" :class="[statusTabClass(d.value), { 'is-active': activeStatusTab === d.value }]" @click="handleStatusTabClick(d.value)">
            <span class="dot"></span><span>{{ d.label }}</span><span class="count">{{ statusCounts[d.value] || 0 }}</span>
          </button>
        </div>
        <button class="tip-pill" @click="showStatusHelp = true"><el-icon><QuestionFilled /></el-icon><span>业务操作说明</span></button>
      </div>
      <div class="toolbar">
        <div class="left">
          <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['pdm:craft:add']">新增</el-button>
          <button type="button" class="btn-soft is-danger-outline" :disabled="multiple" @click="handleDelete" v-hasPermi="['pdm:craft:remove']">
            <el-icon><Delete /></el-icon> 删除
          </button>
          <div class="toolbar-divider"></div>
          <button type="button" class="btn-soft is-outline" @click="handleExport" v-hasPermi="['pdm:craft:export']">
            <el-icon><Download /></el-icon> 导出
          </button>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="pdm_craft_columns" />
        </div>
      </div>

      <div class="table-wrap">
        <el-table ref="tableRef" v-loading="loading" :data="craftList" border @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd" @sort-change="handleSortChange" class="app-table">
          <el-table-column type="selection" width="55" align="center" />
          <el-table-column type="index" label="序号" key="序号" :width="colWidth('序号', 85)" resizable align="center" />
          <el-table-column label="工艺编号" prop="craftNo" key="craftNo" :width="colWidth('craftNo', 170)" resizable sortable="custom" v-if="columns.craftNo.visible">
            <template #default="scope"><span class="col-mono">{{ scope.row.craftNo }}</span></template>
          </el-table-column>
          <el-table-column label="工艺名称" prop="craftName" key="craftName" :min-width="colWidth('craftName', 200)" resizable show-overflow-tooltip sortable="custom" v-if="columns.craftName.visible" />
          <el-table-column label="工艺类型" prop="craftType" key="craftType" :width="colWidth('craftType', 100)" resizable align="center" v-if="columns.craftType.visible">
            <template #default="scope">
              <span v-if="scope.row.craftType" class="badge" :class="craftTypeBadgeClass(scope.row.craftType)"><span class="dot"></span>{{ craftTypeLabel(scope.row.craftType) }}</span>
              <span v-else class="text-muted">-</span>
            </template>
          </el-table-column>
          <el-table-column label="产品编码" prop="productCode" key="productCode" :width="colWidth('productCode', 150)" resizable v-if="columns.productCode.visible">
            <template #default="scope"><span class="col-mono">{{ scope.row.productCode }}</span></template>
          </el-table-column>
          <el-table-column label="产品名称" prop="productName" key="productName" :min-width="colWidth('productName', 170)" resizable show-overflow-tooltip v-if="columns.productName.visible" />
          <el-table-column label="生效版本" prop="versionNo" key="versionNo" :width="colWidth('versionNo', 90)" resizable align="center" v-if="columns.versionNo.visible">
            <template #default="scope">
              <span v-if="scope.row.versionNo" class="badge green"><span class="dot"></span>{{ scope.row.versionNo }}</span>
              <span v-else>-</span>
            </template>
          </el-table-column>
          <el-table-column label="工艺状态" prop="craftStatus" key="craftStatus" :width="colWidth('craftStatus', 100)" resizable align="center" sortable="custom" v-if="columns.craftStatus.visible">
            <template #default="scope">
              <span class="badge" :class="statusBadgeClass(scope.row.craftStatus)">
                <span class="dot"></span>{{ statusLabel(scope.row.craftStatus) }}
              </span>
            </template>
          </el-table-column>
          <el-table-column label="发布人" prop="publishBy" key="publishBy" :width="colWidth('publishBy', 100)" resizable align="center" v-if="columns.publishBy.visible">
            <template #default="scope">{{ scope.row.publishBy || '-' }}</template>
          </el-table-column>
          <el-table-column label="发布时间" prop="publishTime" key="publishTime" :width="colWidth('publishTime', 160)" resizable align="center" v-if="columns.publishTime.visible">
            <template #default="scope">{{ scope.row.publishTime || '-' }}</template>
          </el-table-column>
          <el-table-column label="创建时间" prop="createTime" key="createTime" :width="colWidth('createTime', 160)" resizable align="center" sortable="custom" v-if="columns.createTime.visible" />
          <el-table-column label="操作" :width="colWidth('操作', 210)" align="center" fixed="right" class-name="col-action">
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="primary" icon="Stamp" @click="handlePublish(scope.row)" v-if="scope.row.craftStatus === '0'" v-hasPermi="['pdm:craft:publish']">发布</el-button>
                <el-button link type="primary" icon="View" @click="handleView(scope.row)">查看</el-button>
                <el-button link type="primary" icon="Edit" @click="handleUpdate(scope.row)" v-if="scope.row.craftStatus !== '2'" v-hasPermi="['pdm:craft:edit']">修改</el-button>
                <el-button link type="warning" icon="CircleClose" @click="handleDisable(scope.row)" v-if="scope.row.craftStatus === '1'" v-hasPermi="['pdm:craft:disable']">停用</el-button>
                <el-button link type="success" icon="RefreshLeft" @click="handleEnable(scope.row)" v-if="scope.row.craftStatus === '2'" v-hasPermi="['pdm:craft:enable']">恢复</el-button>
                <el-button link type="danger" icon="Delete" @click="handleDelete(scope.row)" v-if="scope.row.craftStatus !== '1' && scope.row.craftStatus !== '2'" v-hasPermi="['pdm:craft:remove']">删除</el-button>
              </div>
            </template>
          </el-table-column>
        </el-table>
      </div>

      <pagination v-show="total > 0" :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
    </div>

    <!-- 添加/修改对话框 -->
    <el-dialog v-model="open" width="1032px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg></div>
          <span class="rd-detail-header-title">{{ title }}</span>
        </div>
      </template>
      <el-form ref="craftRef" :model="form" :rules="rules" label-width="100px">
        <div class="rd-page">
          <section class="rd-card">
            <div class="rd-card-header">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg></span>基本信息</div>
            </div>
            <div class="rd-card-body">
              <el-row :gutter="20">
                <el-col :span="12">
                  <el-form-item label="工艺名称" prop="craftName">
                    <el-input v-model="form.craftName" placeholder="请输入工艺名称" />
                  </el-form-item>
                </el-col>
                <el-col :span="6">
                  <el-form-item label="工艺类型" prop="craftType">
                    <el-select v-model="form.craftType" style="width: 100%">
                      <el-option v-for="d in pdm_craft_type" :key="d.value" :label="d.label" :value="d.value" />
                    </el-select>
                  </el-form-item>
                </el-col>
                <el-col :span="6">
                  <el-form-item label="产品档案" prop="productId">
                    <el-input :model-value="form.productName" placeholder="请选择产品档案" readonly style="width: 100%" @click="openProductPicker">
                      <template #append>
                        <el-button icon="Search" @click="openProductPicker" />
                      </template>
                      <template #suffix>
                        <el-icon v-if="form.productName" class="clear-icon" @click.stop="clearProduct"><CircleClose /></el-icon>
                      </template>
                    </el-input>
                  </el-form-item>
                </el-col>
              </el-row>
              <el-row :gutter="20">
                <el-col :span="16">
                  <el-form-item label="工艺文件" prop="fileUrl">
                    <file-upload v-model="form.fileUrl" />
                  </el-form-item>
                </el-col>
              </el-row>
              <el-form-item label="备注" prop="remark">
                <el-input v-model="form.remark" type="textarea" placeholder="请输入内容" />
              </el-form-item>
            </div>
          </section>
          <section class="rd-card">
            <div class="rd-card-header">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="12" y1="6" x2="12" y2="12"/><line x1="12" y1="16" x2="12.01" y2="16"/></svg></span>加工参数明细（结构化）</div>
            </div>
            <div class="rd-card-body">
              <el-alert type="info" :closable="false" show-icon style="margin-bottom: 12px" title="按工序维护字段级加工参数（温度/时间/转速/配比等），发布后车间按工单调取最新生效版本" />
              <el-table :data="form.paramList" border size="small">
                <el-table-column type="index" label="序号" width="55" align="center" />
                <el-table-column label="工序名称" width="150">
                  <template #default="scope"><el-input v-model="scope.row.processName" placeholder="如 烘干" /></template>
                </el-table-column>
                <el-table-column label="参数名称" min-width="130">
                  <template #default="scope"><el-input v-model="scope.row.paramKey" placeholder="如 温度" /></template>
                </el-table-column>
                <el-table-column label="参数值" width="120">
                  <template #default="scope"><el-input v-model="scope.row.paramValue" placeholder="如 65" /></template>
                </el-table-column>
                <el-table-column label="单位" width="90">
                  <template #default="scope"><el-input v-model="scope.row.unit" placeholder="如 ℃" /></template>
                </el-table-column>
                <el-table-column label="允差范围" width="110">
                  <template #default="scope"><el-input v-model="scope.row.tolerance" placeholder="如 ±2" /></template>
                </el-table-column>
                <el-table-column label="备注" min-width="130">
                  <template #default="scope"><el-input v-model="scope.row.remark" /></template>
                </el-table-column>
                <el-table-column label="操作" width="70" align="center">
                  <template #default="scope">
                    <el-button link type="danger" icon="Delete" @click="form.paramList.splice(scope.$index, 1)" />
                  </template>
                </el-table-column>
              </el-table>
              <el-button type="primary" plain icon="Plus" size="small" style="margin-top: 10px" @click="addParamRow">添加参数</el-button>
            </div>
          </section>
          <section class="rd-card">
            <div class="rd-card-header">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/></svg></span>操作规范明细（按工序）</div>
            </div>
            <div class="rd-card-body">
              <el-table :data="form.specList" border size="small">
                <el-table-column type="index" label="序号" width="55" align="center" />
                <el-table-column label="工序名称" width="150">
                  <template #default="scope"><el-input v-model="scope.row.processName" placeholder="如 包装" /></template>
                </el-table-column>
                <el-table-column label="操作规范内容" min-width="360">
                  <template #default="scope"><el-input v-model="scope.row.specContent" type="textarea" :rows="2" placeholder="分步操作说明" /></template>
                </el-table-column>
                <el-table-column label="操作" width="70" align="center">
                  <template #default="scope">
                    <el-button link type="danger" icon="Delete" @click="form.specList.splice(scope.$index, 1)" />
                  </template>
                </el-table-column>
              </el-table>
              <el-button type="primary" plain icon="Plus" size="small" style="margin-top: 10px" @click="addSpecRow">添加规范</el-button>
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

    <!-- 查看对话框 -->
    <el-dialog v-model="viewOpen" width="1032px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 16V8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16z"/><polyline points="3.27 6.96 12 12.01 20.73 6.96"/><line x1="12" y1="22.08" x2="12" y2="12"/></svg></div>
          <span class="rd-detail-header-title">工艺详情</span>
          <div class="rd-detail-header-sub" v-if="viewData.craftNo">
            <div class="rd-detail-header-divider"></div>
            <span class="rd-detail-header-no">{{ viewData.craftNo }}</span>
          </div>
        </div>
      </template>
      <div class="rd-page">
        <section class="rd-card">
          <div class="rd-card-header">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg></span>基本信息</div>
          </div>
          <div class="rd-card-body">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">工艺编号</span><div class="rd-value col-mono">{{ viewData.craftNo || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">工艺名称</span><div class="rd-value">{{ viewData.craftName || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">工艺类型</span><div class="rd-value"><dict-tag :options="pdm_craft_type" :value="viewData.craftType" /></div></div>
              <div class="rd-item"><span class="rd-label">工艺状态</span><div class="rd-value"><dict-tag :options="pdm_craft_status" :value="viewData.craftStatus" /></div></div>
              <div class="rd-item"><span class="rd-label">产品编码</span><div class="rd-value col-mono">{{ viewData.productCode || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">产品名称</span><div class="rd-value">{{ viewData.productName || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">生效版本</span><div class="rd-value">{{ viewData.versionNo || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">发布时间</span><div class="rd-value">{{ viewData.publishTime || '-' }}{{ viewData.publishBy ? '（' + viewData.publishBy + '）' : '' }}</div></div>
              <div class="rd-item rd-item--full" v-if="viewData.fileUrl"><span class="rd-label">工艺文件</span><div class="rd-value">
                <div class="rd-file-item" @click="handleFilePreview(viewData.fileUrl)">
                  <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg>
                  <span>{{ fileNameOf(viewData.fileUrl) }}</span>
                </div>
              </div></div>
              <div class="rd-item rd-item--full"><span class="rd-label">备注</span><div class="rd-value">{{ viewData.remark || '-' }}</div></div>
            </div>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="12" y1="6" x2="12" y2="12"/><line x1="12" y1="16" x2="12.01" y2="16"/></svg></span>加工参数明细</div>
          </div>
          <div class="rd-card-body">
            <el-table :data="viewData.paramList || []" border size="small" empty-text="未录入加工参数">
              <el-table-column type="index" label="序号" width="55" align="center" />
              <el-table-column label="工序名称" prop="processName" width="150" />
              <el-table-column label="参数名称" prop="paramKey" min-width="130" />
              <el-table-column label="参数值" prop="paramValue" width="110" align="center" />
              <el-table-column label="单位" prop="unit" width="80" align="center" />
              <el-table-column label="允差范围" prop="tolerance" width="110" align="center" />
              <el-table-column label="备注" prop="remark" min-width="120" />
            </el-table>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/></svg></span>操作规范明细</div>
          </div>
          <div class="rd-card-body">
            <el-table :data="viewData.specList || []" border size="small" empty-text="未录入操作规范">
              <el-table-column type="index" label="序号" width="55" align="center" />
              <el-table-column label="工序名称" prop="processName" width="150" />
              <el-table-column label="操作规范内容" prop="specContent" min-width="420" show-overflow-tooltip />
            </el-table>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="12" y1="16" x2="12" y2="12"/><line x1="12" y1="8" x2="12.01" y2="8"/></svg></span>版本时间轴</div>
          </div>
          <div class="rd-card-body">
            <el-table :data="versionList" border size="small">
              <el-table-column label="版本号" prop="versionNo" width="90" align="center">
                <template #default="scope">
                  <span class="badge" :class="scope.row.effectiveFlag === '1' ? 'green' : 'gray'">{{ scope.row.versionNo }}</span>
                </template>
              </el-table-column>
              <el-table-column label="状态" width="90" align="center">
                <template #default="scope">
                  <span class="badge" :class="scope.row.effectiveFlag === '1' ? 'green' : 'gray'"><span class="dot"></span>{{ scope.row.effectiveFlag === '1' ? '生效' : '历史' }}</span>
                </template>
              </el-table-column>
              <el-table-column label="版本说明" prop="versionDesc" min-width="160" show-overflow-tooltip />
              <el-table-column label="生效依据" width="110" align="center">
                <template #default="scope"><dict-tag :options="pdm_version_effect_basis" :value="scope.row.effectBasis" /></template>
              </el-table-column>
              <el-table-column label="依据单号" prop="effectRef" width="160" show-overflow-tooltip />
              <el-table-column label="生效时间" prop="effectiveTime" width="160" align="center" />
              <el-table-column label="操作人" prop="createBy" width="90" align="center" />
            </el-table>
          </div>
        </section>
      </div>
      <template #footer>
        <el-button @click="viewOpen = false">关 闭</el-button>
      </template>
    </el-dialog>

    <!-- 发布对话框 -->
    <el-dialog v-model="publishOpen" width="520px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 13c0 5-3.5 7.5-7.66 8.95a1 1 0 0 1-.67-.01C7.5 20.5 4 18 4 13V6a1 1 0 0 1 1-1c2 0 4.5-1.2 6.24-2.72a1.17 1.17 0 0 1 1.52 0C14.51 3.81 17 5 19 5a1 1 0 0 1 1 1z"/></svg></div>
          <span class="rd-detail-header-title">工艺发布</span>
        </div>
      </template>
      <el-form ref="publishRef" :model="publishForm" :rules="publishRules" label-width="100px">
        <el-alert type="info" :closable="false" show-icon style="margin-bottom: 16px" title="发布将生成生效版本（旧版本自动转历史），生产工单可按产品编码引用本工艺；同一工艺重复发布请先修订升版" />
        <el-form-item label="发布说明" prop="remark">
          <el-input v-model="publishForm.remark" type="textarea" :rows="2" placeholder="审批依据说明（评审结论等）" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button type="primary" @click="submitPublish">确认发布</el-button>
        <el-button @click="publishOpen = false">取 消</el-button>
      </template>
    </el-dialog>

    <!-- 产品档案选择器 -->
    <PdmProductPicker ref="productPickerRef" title="选择产品档案" @confirm="onProductConfirm" />
    <!-- 文件预览 -->
    <file-preview ref="filePreviewRef" />
    <!-- ===== 业务操作说明对话框 ===== -->
    <el-dialog v-model="showStatusHelp" title="工艺档案业务操作说明" width="820px" append-to-body>
      <div class="status-help-content">
        <!-- 一、业务释义 -->
        <h4>一、业务释义</h4>
        <div class="highlight-card highlight-primary">
          <div class="highlight-card-title">什么是工艺档案？</div>
          <div class="highlight-card-body">
            <strong>工艺档案（Craft Archive）</strong>是研发管理中工艺知识的核心载体：按产品维护工艺方案附件、<strong>结构化加工参数</strong>（工序-参数-值-单位-允差）与<strong>分步操作规范</strong>，经发布评审后受控生效，供生产工单按产品编码引用执行。<br/><br/>
            工艺编号按 <strong>GY + 日期 + 流水号</strong> 规则自动生成；版本管理复用平台 pdm_doc_version 机制（业务类型=工艺档案）：新增自动创建 V1.0 版本，发布后版本生效并纳入版本时间轴全程留痕——替代纸质工艺卡与分散电子文档，沉淀典型工艺参数支撑快速复用。
          </div>
        </div>

        <!-- 二、状态流转图 -->
        <h4>二、状态流转图</h4>
        <div class="status-flow">
          <div class="flow-item">
            <el-tag type="primary">编制中</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
            <el-tag size="small" type="primary">点击「发布」</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
          </div>
          <div class="flow-item">
            <el-tag type="success">已发布</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
            <el-tag size="small" type="primary">点击「停用」</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
          </div>
          <div class="flow-item">
            <el-tag type="danger">已停用</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
            <el-tag size="small" type="primary">点击「恢复」</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
            <el-tag type="success">已发布</el-tag>
          </div>
        </div>
        <div class="status-flow" style="margin-top: 8px;">
          <div class="flow-item">
            <el-tag type="success">已发布</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
            <el-tag size="small" type="primary">点击「修改」自动升版</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
            <el-tag type="primary">编制中（新版本）</el-tag>
          </div>
        </div>
        <div class="status-flow" style="margin-top: 8px;">
          <div class="flow-item">
            <el-tag type="primary">编制中</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
            <el-tag size="small" type="primary">点击「删除」</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
            <el-tag type="danger">已删除</el-tag>
            <el-tag size="small" type="info">异常终止</el-tag>
          </div>
        </div>

        <!-- 三、各状态说明 -->
        <h4>三、各状态说明</h4>
        <el-descriptions :column="1" border>
          <el-descriptions-item label="编制中">工艺创建后的初始状态，可维护工艺方案、加工参数、操作规范与工艺文件，支持发布。删除仅允许在此状态</el-descriptions-item>
          <el-descriptions-item label="已发布">工艺经发布评审后受控生效，生成正式版本并纳入版本管理；生产工单可按产品编码引用本工艺。修订自动升版回「编制中」，原生效版本保持有效（车间仍可引用）；不可删除</el-descriptions-item>
          <el-descriptions-item label="已停用">工艺不再适用（产品停产、被新工艺替代）时点「停用」进入此状态，工单不再引用；保留用于历史追溯，误停用可点「恢复」回到已发布</el-descriptions-item>
        </el-descriptions>

        <!-- 四、新增/修改表单填写指南 -->
        <h4>四、新增/修改表单填写指南</h4>
        <div class="highlight-card highlight-warning">
          <div class="highlight-card-title">基本信息区</div>
          <div class="highlight-card-body">
            <p>• <strong>工艺名称：</strong>工艺的显示名称，建议含产品与工序特征<span style="color: #f56c6c;">*必填</span></p>
            <p>• <strong>工艺类型：</strong>量产工艺/试制工艺，试制工艺转量产时建议升版调整</p>
            <p>• <strong>产品档案：</strong>通过放大镜从产品库选择，自动带出产品编码与名称；编号与关联产品保存后不可修改<span style="color: #f56c6c;">*必填</span></p>
            <p>• <strong>工艺文件：</strong>上传 Word/PDF 工艺方案附件，发布时同步到当前版本记录</p>
          </div>
        </div>
        <div class="highlight-card highlight-warning" style="margin-top: 12px;">
          <div class="highlight-card-title">明细维护区</div>
          <div class="highlight-card-body">
            <p>• <strong>加工参数明细：</strong>按工序逐行维护参数名称/参数值/单位/允差范围（如 烘干-温度-65-℃-±2），线上直接可读；工序名称与参数名称为必填<span style="color: #f56c6c;">*必填</span></p>
            <p>• <strong>操作规范明细：</strong>按工序维护分步操作说明（多行文本），工序名称与规范内容为必填<span style="color: #f56c6c;">*必填</span></p>
          </div>
        </div>
        <div class="highlight-card highlight-warning" style="margin-top: 12px;">
          <div class="highlight-card-title">发布弹窗</div>
          <div class="highlight-card-body">
            <p>• <strong>发布说明：</strong>填写审批依据（评审结论等），作为版本生效依据留痕<span style="color: #f56c6c;">*必填</span></p>
          </div>
        </div>

        <!-- 五、核心业务规则 -->
        <h4>五、核心业务规则</h4>
        <div class="highlight-card highlight-primary">
          <div class="highlight-card-title">发布与版本规则</div>
          <div class="highlight-card-body">
            <p>• <strong>发布校验：</strong>至少维护一条加工参数或操作规范才允许发布，防止空工艺生效</p>
            <p>• <strong>版本生效：</strong>发布将当前版本置生效（依据=工艺发布），旧版本自动转历史；生效版本号回填档案</p>
            <p>• <strong>修订升版：</strong>已发布工艺修改时自动创建新小版本并回到「编制中」，原生效版本保持有效</p>
            <p>• <strong>工单引用：</strong>计划下发时按产品编码取「已发布」工艺的最新生效版本快照到工单</p>
          </div>
        </div>
        <div class="highlight-card highlight-danger" style="margin-top: 12px;">
          <div class="highlight-card-title">重要提醒</div>
          <div class="highlight-card-body">
            <p>产品编码是工单引用工艺的<strong>唯一匹配键</strong>：同一产品编码同一时间只有一个生效版本；停用前请确认无在制工单依赖本工艺。</p>
          </div>
        </div>

        <!-- 六、管控说明 -->
        <h4>六、管控说明</h4>
        <div class="highlight-card highlight-success">
          <div class="highlight-card-title">权限与追溯管控</div>
          <div class="highlight-card-body">
            <p>• 工艺列表按<strong>部门数据权限</strong>过滤；新增/修改/发布/停用/恢复/删除/导出按钮按菜单权限（pdm:craft:*）控制显隐</p>
            <p>• 已发布/已停用工艺不允许删除，保障历史工单与质量追溯的完整性</p>
            <p>• 版本时间轴记录版本号、生效依据、依据单号、生效时间与操作人，全程可追溯</p>
          </div>
        </div>

        <!-- 七、业务操作流程 -->
        <h4>七、业务操作流程</h4>
        <el-timeline>
          <el-timeline-item type="primary" :hollow="true">
            <strong>创建工艺：</strong>点击「新增」，放大镜选择产品档案，填写工艺名称与类型，上传工艺文件；编号自动生成并创建 V1.0 版本
          </el-timeline-item>
          <el-timeline-item type="warning" :hollow="true">
            <strong>维护内容：</strong>在加工参数明细按工序添加参数行，在操作规范明细按工序维护分步说明
          </el-timeline-item>
          <el-timeline-item type="success" :hollow="true">
            <strong>发布受控：</strong>工艺评审通过后点「发布」填写发布说明，生成正式生效版本；生产工单即可按产品编码引用
          </el-timeline-item>
          <el-timeline-item type="info" :hollow="true">
            <strong>持续升版：</strong>工艺优化时点「修改」自动升版，重新发布后新版本生效、旧版本转历史，全程版本时间轴可查
          </el-timeline-item>
        </el-timeline>
      </div>
      <template #footer>
        <el-button type="primary" @click="showStatusHelp = false">我知道了</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup name="PdmCraft">
import { listCraft, getCraft, addCraft, updateCraft, delCraft, publishCraft, disableCraft, enableCraft } from '@/api/pdm/craft'
import { listVersion } from '@/api/pdm/docVersion'
import { fetchAllPages, downloadXlsx } from '@/utils/csvExport'
import { useColumnResize } from '@/composables/useColumnResize'
import PdmProductPicker from '@/components/PdmProductPicker/index.vue'
import FilePreview from '@/components/FilePreview/index.vue'
import { ArrowDown, ArrowRight, CircleClose, Delete, Download, QuestionFilled, RefreshLeft, Search, Filter } from '@element-plus/icons-vue'

const { proxy } = getCurrentInstance()
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('pdm_craft_index')
const { pdm_craft_status, pdm_craft_type, pdm_version_effect_basis } = proxy.useDict('pdm_craft_status', 'pdm_craft_type', 'pdm_version_effect_basis')

const craftList = ref([])
const open = ref(false)
const viewOpen = ref(false)
const viewData = ref({})
const versionList = ref([])
const loading = ref(true)
const showSearch = ref(true)
const showStatusHelp = ref(false)
const showAdvanced = ref(false)
const dateRange = ref([])
const ids = ref([])
const multiple = ref(true)
const total = ref(0)
const title = ref('')
const activeStatusTab = ref('all')
const statusCounts = ref({ all: 0 })
const productPickerRef = ref()
const filePreviewRef = ref()
const publishOpen = ref(false)
const publishForm = ref({ craftId: undefined, remark: undefined })
const publishRules = { remark: [{ required: true, message: '请填写发布说明（审批依据）', trigger: 'blur' }] }

const defaultColumns = {
  craftNo: { label: '工艺编号', visible: true },
  craftName: { label: '工艺名称', visible: true },
  craftType: { label: '工艺类型', visible: true },
  productCode: { label: '产品编码', visible: true },
  productName: { label: '产品名称', visible: true },
  versionNo: { label: '生效版本', visible: true },
  craftStatus: { label: '工艺状态', visible: true },
  publishBy: { label: '发布人', visible: true },
  publishTime: { label: '发布时间', visible: true },
  createTime: { label: '创建时间', visible: true }
}
function loadColumnVisibility() {
  try {
    const saved = localStorage.getItem('pdm_craft_columns')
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

const data = reactive({
  form: {},
  queryParams: {
    pageNum: 1,
    pageSize: 10,
    craftNo: undefined,
    craftName: undefined,
    productName: undefined,
    productCode: undefined,
    craftStatus: undefined,
    params: {}
  },
  rules: {
    craftName: [{ required: true, message: '请输入工艺名称', trigger: 'blur' }],
    productId: [{ required: true, message: '请选择产品档案', trigger: 'change' }]
  }
})

const { queryParams, form, rules } = toRefs(data)

function getList() {
  loading.value = true
  listCraft(proxy.addDateRange(queryParams.value, dateRange.value)).then(response => {
    craftList.value = response.rows
    total.value = response.total
    loading.value = false
    applySavedWidths()
  })
}

function handleSortChange(column) {
  if (column.prop && column.order) {
    queryParams.value.params = queryParams.value.params || {}
    queryParams.value.params.orderByColumn = column.prop
    queryParams.value.params.isAsc = column.order === 'ascending' ? 'asc' : 'desc'
  } else {
    queryParams.value.params = queryParams.value.params || {}
    queryParams.value.params.orderByColumn = undefined
    queryParams.value.params.isAsc = undefined
  }
  getList()
}

function statusLabel(status) { const item = pdm_craft_status.value.find(d => d.value == status); return item ? item.label : '-' }
function statusBadgeClass(status) { const item = pdm_craft_status.value.find(d => d.value == status); const map = { 'info': 'gray', 'success': 'green', 'danger': 'red', 'warning': 'amber', 'primary': 'blue' }; return map[item ? item.listClass : ''] || 'gray' }
function craftTypeLabel(craftType) { const item = pdm_craft_type.value.find(d => d.value == craftType); return item ? item.label : '-' }
function craftTypeBadgeClass(craftType) { const item = pdm_craft_type.value.find(d => d.value == craftType); const map = { 'info': 'gray', 'success': 'green', 'danger': 'red', 'warning': 'amber', 'primary': 'blue' }; return map[item ? item.listClass : ''] || 'gray' }
function statusTabClass(value) { return value === '0' ? 'tab-draft' : (value === '1' ? 'tab-final' : 'tab-stopped') }

function handleQuery() {
  queryParams.value.pageNum = 1
  getList()
  loadStatusCounts()
}

function resetQuery() {
  queryParams.value.craftNo = undefined
  queryParams.value.craftName = undefined
  queryParams.value.productName = undefined
  queryParams.value.productCode = undefined
  queryParams.value.craftStatus = undefined
  queryParams.value.params = {}
  dateRange.value = []
  activeStatusTab.value = 'all'
  handleQuery()
}

function handleStatusTabClick(status) {
  activeStatusTab.value = status
  queryParams.value.craftStatus = status === 'all' ? undefined : status
  handleQuery()
}

function loadStatusCounts() {
  listCraft({ pageNum: 1, pageSize: 999 }).then(res => {
    const counts = { all: res.total };
    (pdm_craft_status.value || []).forEach(d => { counts[d.value] = 0 });
    (res.rows || []).forEach(r => { if (counts[r.craftStatus] !== undefined) counts[r.craftStatus]++ })
    statusCounts.value = counts
  }).catch(() => {})
}

function handleSelectionChange(selection) {
  ids.value = selection.map(item => item.craftId)
  multiple.value = !selection.length
}

function reset() {
  form.value = {
    craftId: undefined,
    craftName: undefined,
    craftType: '1',
    productId: undefined,
    productName: undefined,
    fileUrl: undefined,
    remark: undefined,
    paramList: [],
    specList: []
  }
  proxy.resetForm('craftRef')
}

function handleAdd() {
  reset()
  open.value = true
  title.value = '添加工艺档案'
}

function handleUpdate(row) {
  reset()
  const craftId = row.craftId || ids.value[0]
  getCraft(craftId).then(response => {
    form.value = response.data
    if (!form.value.paramList) form.value.paramList = []
    if (!form.value.specList) form.value.specList = []
    open.value = true
    title.value = '修改工艺档案'
  })
}

function handleView(row) {
  getCraft(row.craftId).then(response => {
    viewData.value = response.data
    viewOpen.value = true
    loadVersions(row.craftId)
  })
}

function loadVersions(craftId) {
  listVersion('4', craftId).then(res => { versionList.value = res.data || [] })
}

function handlePublish(row) {
  publishForm.value = { craftId: row.craftId, remark: undefined }
  publishOpen.value = true
}

function submitPublish() {
  proxy.$refs['publishRef'].validate(valid => {
    if (valid) {
      publishCraft(publishForm.value.craftId, publishForm.value.remark).then(() => {
        proxy.$modal.msgSuccess('发布成功，生产工单可按产品编码引用本工艺')
        publishOpen.value = false
        getList(); loadStatusCounts()
      })
    }
  })
}

function openProductPicker() {
  productPickerRef.value.open(form.value.productId)
}

function onProductConfirm(product) {
  form.value.productId = product.productId
  form.value.productName = product.productName
  proxy.$refs['craftRef'].clearValidate(['productId'])
}

/** 清除产品档案 */
function clearProduct() {
  form.value.productId = undefined
  form.value.productName = undefined
  proxy.$refs['craftRef'].clearValidate(['productId'])
}

function addParamRow() {
  form.value.paramList.push({ processName: undefined, paramKey: undefined, paramValue: undefined, unit: undefined, tolerance: undefined, remark: undefined })
}

function addSpecRow() {
  form.value.specList.push({ processName: undefined, specContent: undefined })
}

function fileNameOf(url) {
  return url && url.includes('/') ? url.substring(url.lastIndexOf('/') + 1) : url
}

function handleFilePreview(url) {
  filePreviewRef.value.open(url, fileNameOf(url))
}

function submitForm() {
  proxy.$refs['craftRef'].validate(valid => {
    if (valid) {
      if (form.value.craftId != undefined) {
        updateCraft(form.value).then(() => {
          proxy.$modal.msgSuccess('修改成功')
          open.value = false
          getList(); loadStatusCounts()
        })
      } else {
        addCraft(form.value).then(() => {
          proxy.$modal.msgSuccess('新增成功，已自动创建 V1.0 版本记录')
          open.value = false
          getList(); loadStatusCounts()
        })
      }
    }
  })
}

function handleDelete(row) {
  const craftIds = row.craftId || ids.value
  proxy.$modal.confirm('是否确认删除选中的工艺档案？已发布工艺不允许删除。').then(function () {
    return delCraft(craftIds)
  }).then(() => {
    getList(); loadStatusCounts()
    proxy.$modal.msgSuccess('删除成功')
  }).catch(() => {})
}

/** 停用工艺（生命周期终止动作；可恢复） */
function handleDisable(row) {
  proxy.$modal.confirm(`确定停用工艺【${row.craftNo}】？停用后工单不再引用本工艺（可随时恢复）`).then(() => {
    return disableCraft(row.craftId, '手动停用')
  }).then(() => {
    getList(); loadStatusCounts()
    proxy.$modal.msgSuccess('停用成功')
  }).catch(() => {})
}

/** 恢复工艺（已停用 → 已发布） */
function handleEnable(row) {
  proxy.$modal.confirm(`确定恢复工艺【${row.craftNo}】？恢复后回到已发布状态，工单可继续引用`).then(() => {
    return enableCraft(row.craftId)
  }).then(() => {
    getList(); loadStatusCounts()
    proxy.$modal.msgSuccess('恢复成功')
  }).catch(() => {})
}

async function handleExport() {
  let rows = await fetchAllPages(listCraft, proxy.addDateRange(queryParams.value, dateRange.value))
  if (ids.value && ids.value.length) { rows = rows.filter(i => ids.value.includes(i.craftId)) }
  if (!rows.length) { proxy.$modal.msgWarning('当前筛选下无数据可导出'); return }
  const headers = ['工艺编号', '工艺名称', '工艺类型', '产品编码', '产品名称', '生效版本', '工艺状态', '发布人', '发布时间', '创建时间']
  downloadXlsx(`pdm_craft_${new Date().getTime()}`, headers, rows.map(i => [
    i.craftNo || '', i.craftName || '', statusLabel(i.craftType) || '', i.productCode || '', i.productName || '',
    i.versionNo || '', statusLabel(i.craftStatus), i.publishBy || '', i.publishTime || '', i.createTime || ''
  ]))
}

function cancel() {
  open.value = false
  reset()
}

getList()
loadStatusCounts()
</script>

<style src="@/composables/mms-list-styles.scss" lang="scss" scoped></style>
<style scoped>
.pdm-craft-page { padding-top: 10px; --brand-50:#eef2ff; --brand-100:#e0e7ff; --brand-200:#c7d2fe; --brand-500:#6366f1; --brand-600:#4f46e5; --brand-700:#4338ca; --ink-900:#0f172a; --ink-700:#334155; --ink-500:#64748b; --ink-400:#94a3b8; --ink-300:#cbd5e1; --ink-200:#e2e8f0; --ink-100:#f1f5f9; --ink-50:#f8fafc; --blue-50:#eff6ff; --blue-500:#3b82f6; --blue-700:#1d4ed8; --green-50:#ecfdf5; --green-500:#10b981; --green-700:#047857; --red-50:#fef2f2; --red-500:#ef4444; --red-700:#b91c1c; --violet-50:#f5f3ff; --r-sm:6px; --r-md:10px; --r-lg:14px; --shadow-card:0 1px 0 rgba(15,23,42,.04), 0 1px 2px rgba(15,23,42,.04); --ease-out:cubic-bezier(.16,.84,.44,1); font-feature-settings:"tnum" 1; color:var(--ink-900); }
.pdm-craft-page .surface { background:#fff; border:1px solid var(--ink-200); border-radius:var(--r-lg); box-shadow:var(--shadow-card); overflow:hidden; margin-bottom:8px; }
.pdm-craft-page .filter-card { padding:14px 20px 16px; }
.pdm-craft-page .filter-card .filter-head { display:flex; align-items:center; justify-content:space-between; margin-bottom:12px; }
.pdm-craft-page .filter-card .filter-title { display:flex; align-items:center; gap:8px; font-size:14px; font-weight:600; color:var(--ink-700); }
.pdm-craft-page .filter-card .filter-title .glyph { width:4px; height:14px; background:var(--brand-600); border-radius:2px; }
.pdm-craft-page .filter-card .adv-link { font-size:14px; color:var(--ink-500); text-decoration:none; display:flex; align-items:center; gap:4px; transition:color .15s; cursor:pointer; }
.pdm-craft-page .filter-card .adv-link:hover { color:var(--brand-600); }
.pdm-craft-page .filter-card .adv-link .chev { transition:transform .2s var(--ease-out); }
.pdm-craft-page .filter-card .adv-link.is-open .chev { transform:rotate(180deg); }
.pdm-craft-page .filter-card .filter-bar { display:grid; grid-template-columns:repeat(4, minmax(0,1fr)); gap:12px 16px; }
.pdm-craft-page .filter-card .filter-actions { display:flex; align-items:center; justify-content:space-between; margin-top:14px; padding-top:14px; border-top:1px dashed var(--ink-200); }
.pdm-craft-page .filter-card .filter-info { font-size:13px; color:var(--ink-500); display:flex; align-items:center; gap:6px; }
.pdm-craft-page .filter-card .filter-buttons { display:flex; gap:8px; }
.pdm-craft-page .field { display:flex; flex-direction:column; gap:6px; }
.pdm-craft-page .field label { font-size:14px; font-weight:500; color:var(--ink-700); }
.pdm-craft-page .field .control { display:flex; align-items:center; height:36px; padding:0 12px; background:#fff; border:1px solid var(--ink-200); border-radius:var(--r-sm); transition:border-color .15s var(--ease-out), box-shadow .15s var(--ease-out); }
.pdm-craft-page .field .control:focus-within { border-color:var(--brand-500); box-shadow:0 0 0 3px rgba(99,102,241,.15); }
.pdm-craft-page .field .control :deep(.el-input__wrapper) { box-shadow:none !important; background:transparent !important; padding:0; height:34px; }
.pdm-craft-page .field .control :deep(.el-input__inner) { border:0; background:transparent; font-size:14px; color:var(--ink-900); height:34px; }
.pdm-craft-page .field .control :deep(.el-input__prefix) { color:var(--ink-400); margin-right:4px; }
.pdm-craft-page .field .control :deep(.el-date-editor) { width:100%; }
.pdm-craft-page .field .control :deep(.el-date-editor .el-range-input) { background:transparent; border:0; font-size:14px; }
.pdm-craft-page .field .control :deep(.el-date-editor .el-range-separator), .pdm-craft-page .field .control :deep(.el-date-editor .el-range__icon) { color:var(--ink-400); }
.pdm-craft-page .status-tabs { display:flex; align-items:center; padding:6px 10px 6px 12px; border-bottom:1px solid var(--ink-200); background:#fff; }
.pdm-craft-page .tabs-track { display:flex; align-items:center; gap:4px; flex-wrap:wrap; flex:1; min-width:0; }
.pdm-craft-page .status-tab { display:inline-flex; align-items:center; gap:6px; height:32px; padding:0 12px; border-radius:var(--r-sm); font-size:14px; color:var(--ink-500); cursor:pointer; user-select:none; transition:all .15s var(--ease-out); white-space:nowrap; border:1px solid transparent; background:transparent; }
.pdm-craft-page .status-tab .dot { width:6px; height:6px; border-radius:50%; background:var(--ink-300); }
.pdm-craft-page .status-tab .count { font-size:12px; font-weight:600; padding:1px 6px; border-radius:999px; background:var(--ink-100); color:var(--ink-500); min-width:18px; text-align:center; }
.pdm-craft-page .status-tab:hover { background:var(--ink-50); color:var(--ink-700); }
.pdm-craft-page .status-tab.is-active { background:var(--brand-50); color:var(--brand-700); font-weight:600; border-color:var(--brand-200); }
.pdm-craft-page .status-tab.is-active .count { background:var(--brand-600); color:#fff; }
.pdm-craft-page .status-tab.is-active .dot { background:var(--brand-500); }
.pdm-craft-page .status-tab.tab-draft .dot { background:var(--blue-500); }
.pdm-craft-page .status-tab.is-active.tab-draft .count { background:var(--blue-500); color:#fff; }
.pdm-craft-page .status-tab.tab-final .dot { background:var(--green-500); }
.pdm-craft-page .status-tab.is-active.tab-final .count { background:var(--green-500); color:#fff; }
.pdm-craft-page .status-tab.tab-stopped .dot { background:var(--red-500); }
.pdm-craft-page .status-tab.is-active.tab-stopped .count { background:var(--red-500); color:#fff; }
.pdm-craft-page .toolbar { display:flex; align-items:center; justify-content:space-between; padding:12px 20px; border-bottom:1px solid var(--ink-200); background:var(--ink-50); }
.pdm-craft-page .toolbar .left { display:flex; gap:8px; align-items:center; }
.pdm-craft-page .toolbar .right { display:flex; gap:8px; align-items:center; }
.pdm-craft-page .toolbar-divider { width:1px; height:18px; background:var(--ink-200); margin:0 4px; }
.pdm-craft-page .btn-soft { display:inline-flex; align-items:center; gap:6px; height:32px; padding:0 12px; font-size:14px; font-weight:500; border-radius:var(--r-sm); border:1px solid transparent; cursor:pointer; user-select:none; transition:all .15s var(--ease-out); }
.pdm-craft-page .btn-soft .el-icon { font-size:14px; }
.pdm-craft-page .btn-soft.is-outline { background:#fff; color:var(--ink-700); border-color:var(--ink-200); }
.pdm-craft-page .btn-soft.is-outline:hover { background:var(--ink-50); border-color:var(--ink-300); color:var(--ink-900); }
.pdm-craft-page .btn-soft.is-danger-outline { background:#fff; color:var(--red-700); border-color:#fecaca; }
.pdm-craft-page .btn-soft.is-danger-outline:hover { background:var(--red-50); border-color:var(--red-500); }
.pdm-craft-page .btn-soft:disabled { opacity:.5; cursor:not-allowed; }
.pdm-craft-page .table-wrap { overflow-x:auto; }
.pdm-craft-page .app-table { --el-table-bg-color:#fff; --el-table-header-bg-color:var(--ink-50); --el-table-row-hover-bg-color:#fafbff; --el-table-border-color:transparent; --el-table-text-color:var(--ink-700); --el-table-header-text-color:var(--ink-500); }
.pdm-craft-page .app-table :deep(.el-table__body td) { border-right-color:transparent !important; }
.pdm-craft-page .app-table :deep(.el-table__header th) { border-right-color:transparent !important; }
.pdm-craft-page .app-table :deep(.el-table__header th:hover) { border-right-color:var(--ink-200) !important; }
.pdm-craft-page .app-table :deep(.el-table__header th) { background:var(--ink-50) !important; color:var(--ink-500); font-weight:600; font-size:14px; letter-spacing:.02em; padding:12px 16px; border-bottom:1px solid var(--ink-200); }
.pdm-craft-page .app-table :deep(.el-table__body td) { padding:14px 16px; border-bottom:1px solid var(--ink-100); color:var(--ink-700); }
.pdm-craft-page .app-table :deep(.el-table__row:hover > td) { background:#fafbff !important; }
.pdm-craft-page .app-table :deep(.el-table__inner-wrapper::before) { display:none; }
.pdm-craft-page .app-table .col-mono { font-family:ui-monospace,"JetBrains Mono","SF Mono",Menlo,monospace; font-size:14px; color:var(--ink-700); letter-spacing:-.01em; }
.pdm-craft-page .badge { display:inline-flex; align-items:center; gap:5px; padding:3px 9px; border-radius:999px; font-size:13px; font-weight:600; line-height:1; border:1px solid transparent; }
.pdm-craft-page .badge .dot { width:6px; height:6px; border-radius:50%; }
.pdm-craft-page .badge.green { background:var(--green-50); color:var(--green-700); border-color:#a7f3d0; }
.pdm-craft-page .badge.green .dot { background:var(--green-500); }
.pdm-craft-page .badge.gray { background:var(--ink-100); color:var(--ink-500); border-color:var(--ink-200); }
.pdm-craft-page .badge.gray .dot { background:var(--ink-400); }
.pdm-craft-page .clear-icon { cursor: pointer; color: #c0c4cc; font-size: 14px; }
.pdm-craft-page .clear-icon:hover { color: #909399; }
.pdm-craft-page .rd-file-item { display:inline-flex; align-items:center; gap:6px; color:var(--blue-700); cursor:pointer; font-size:14px; }
.pdm-craft-page .rd-file-item:hover { text-decoration:underline; }
.pdm-craft-page :deep(.col-action) { padding: 6px 4px !important; }
.pdm-craft-page :deep(.col-action .cell) { display: flex; justify-content: center; padding: 0; }
.pdm-craft-page .action-btn-row { display: inline-flex; flex-wrap: wrap; justify-content: center; gap: 0; }
.pdm-craft-page :deep(.col-action .el-button) { padding: 2px 4px; margin: 0 2px; white-space: nowrap; justify-content: center; }
.pdm-craft-page :deep(.col-action .el-button + .el-button) { margin-left: 2px; }
@media (max-width:1100px) { .pdm-craft-page .filter-card .filter-bar { grid-template-columns:repeat(2,1fr); } }
@media (max-width:720px) { .pdm-craft-page .filter-card .filter-bar { grid-template-columns:1fr; } .pdm-craft-page .toolbar { flex-wrap:wrap; gap:10px; } }
</style>
