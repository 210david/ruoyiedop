<template>
  <div class="app-container qms-target-page">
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
        <div class="field"><div class="control is-select">
            <el-date-picker v-model="queryParams.targetYear" type="year" value-format="YYYY" placeholder="年份" style="width: 100%" @change="handleQuery" />
          </div>
        </div>
        <div class="field"><div class="control is-select">
            <el-select v-model="queryParams.dimension" placeholder="维度" clearable @change="handleQuery">
              <el-option v-for="d in dimensionOptions" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field"><div class="control">
            <el-input v-model="queryParams.dimensionVal" placeholder="维度值" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
        <div class="field"><div class="control is-select">
            <el-select v-model="queryParams.achievement" placeholder="达成情况" clearable @change="handleQuery">
              <el-option label="达成" value="Y" />
              <el-option label="未达成" value="N" />
              <el-option label="待定" value="P" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced"><div class="control is-select">
            <el-select v-model="queryParams.status" placeholder="状态" clearable @change="handleQuery">
              <el-option label="正常" value="0" />
              <el-option label="停用" value="1" />
            </el-select>
          </div>
        </div>
      </div>
      <div class="filter-actions">
        <div class="filter-info"><el-icon><Filter /></el-icon> 已选 {{ activeFilterCount }} 个条件，支持回车快速搜索</div>
        <div class="filter-buttons">
          <el-button icon="RefreshLeft" @click="resetQuery">重置</el-button>
          <el-button type="primary" icon="Search" @click="handleQuery">搜索</el-button>
        </div>
      </div>
    </div>

    <!-- ===== Table Section ===== -->
    <div class="surface">
      <!-- 达成统计 Tabs -->
      <div class="status-tabs">
        <div class="tabs-track">
          <button class="status-tab" :class="{ 'is-active': activeTab === 'all' }" @click="handleTabClick('all')">
            <span class="dot"></span><span>全部</span><span class="count">{{ tabCounts.all }}</span>
          </button>
          <button class="status-tab tab-achieved" :class="{ 'is-active': activeTab === 'Y' }" @click="handleTabClick('Y')">
            <span class="dot"></span><span>达成</span><span class="count">{{ tabCounts.Y }}</span>
          </button>
          <button class="status-tab tab-unachieved" :class="{ 'is-active': activeTab === 'N' }" @click="handleTabClick('N')">
            <span class="dot"></span><span>未达成</span><span class="count">{{ tabCounts.N }}</span>
          </button>
          <button class="status-tab" :class="{ 'is-active': activeTab === 'P' }" @click="handleTabClick('P')">
            <span class="dot"></span><span>待定</span><span class="count">{{ tabCounts.P }}</span>
          </button>
        </div>
        <button class="tip-pill" @click="showStatusHelp = true">
          <el-icon><QuestionFilled /></el-icon>
          <span>业务操作说明</span>
        </button>
      </div>

      <div class="toolbar">
        <div class="left">
          <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['qms:target:add']">新增</el-button>
          <button type="button" class="btn-soft is-outline" :disabled="single" @click="handleUpdate" v-hasPermi="['qms:target:edit']">
            <el-icon><Edit /></el-icon> 修改
          </button>
          <button type="button" class="btn-soft is-danger-outline" :disabled="multiple" @click="handleDelete" v-hasPermi="['qms:target:remove']">
            <el-icon><Delete /></el-icon> 删除
          </button>
          <div class="toolbar-divider"></div>
          <button type="button" class="btn-soft is-outline" @click="handleExport" v-hasPermi="['qms:target:export']">
            <el-icon><Download /></el-icon> 导出
          </button>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="qms_target_columns" />
        </div>
      </div>

      <div class="table-wrap">
        <el-table ref="tableRef" border v-loading="loading" :data="list" @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd" class="app-table">
<el-table-column type="selection" width="55" align="center" />
<el-table-column type="index" label="序号" key="序号" :width="colWidth('序号', 85)" align="center" resizable />
<el-table-column label="年份" prop="targetYear" key="targetYear" :width="colWidth('targetYear', 80)" resizable align="center" v-if="columns.targetYear.visible" />
          <el-table-column label="月份" prop="targetMonth" key="targetMonth" :width="colWidth('targetMonth', 80)" resizable align="center" v-if="columns.targetMonth.visible">
            <template #default="scope">{{ scope.row.targetMonth ? scope.row.targetMonth + '月' : '年度' }}</template>
          </el-table-column>
          <el-table-column label="维度" prop="dimension" key="dimension" :width="colWidth('dimension', 100)" resizable align="center" v-if="columns.dimension.visible">
            <template #default="scope"><span class="badge violet"><span class="dot"></span>{{ dimensionLabel(scope.row.dimension) }}</span></template>
          </el-table-column>
          <el-table-column label="维度值" prop="dimensionVal" key="dimensionVal" :width="colWidth('dimensionVal', 140)" resizable show-overflow-tooltip v-if="columns.dimensionVal.visible" />
          <el-table-column label="目标合格率(%)" prop="targetPassRate" key="targetPassRate" :width="colWidth('targetPassRate', 130)" resizable align="center" v-if="columns.targetPassRate.visible" />
          <el-table-column label="实际合格率(%)" prop="actualPassRate" key="actualPassRate" :width="colWidth('actualPassRate', 130)" resizable align="center" v-if="columns.actualPassRate.visible">
            <template #default="scope">
              <span :class="passRateClass(scope.row)">{{ scope.row.actualPassRate != null ? scope.row.actualPassRate : '-' }}</span>
            </template>
          </el-table-column>
          <el-table-column label="目标PPM" prop="targetPpm" key="targetPpm" :width="colWidth('targetPpm', 100)" resizable align="center" v-if="columns.targetPpm.visible" />
          <el-table-column label="实际PPM" prop="actualPpm" key="actualPpm" :width="colWidth('actualPpm', 100)" resizable align="center" v-if="columns.actualPpm.visible">
            <template #default="scope">
              <span :class="ppmClass(scope.row)">{{ scope.row.actualPpm != null ? scope.row.actualPpm : '-' }}</span>
            </template>
          </el-table-column>
          <el-table-column label="目标客诉率(%)" prop="targetComplaintRate" key="targetComplaintRate" :width="colWidth('targetComplaintRate', 130)" resizable align="center" v-if="columns.targetComplaintRate.visible" />
          <el-table-column label="实际客诉率(%)" prop="actualComplaintRate" key="actualComplaintRate" :width="colWidth('actualComplaintRate', 130)" resizable align="center" v-if="columns.actualComplaintRate.visible" />
          <el-table-column label="目标CAPA关闭率(%)" prop="targetCapaCloseRate" key="targetCapaCloseRate" :width="colWidth('targetCapaCloseRate', 165)" resizable align="center" v-if="columns.targetCapaCloseRate.visible" />
          <el-table-column label="实际CAPA关闭率(%)" prop="actualCapaCloseRate" key="actualCapaCloseRate" :width="colWidth('actualCapaCloseRate', 165)" resizable align="center" v-if="columns.actualCapaCloseRate.visible" />
          <el-table-column label="达成" prop="achievement" key="achievement" :width="colWidth('achievement', 80)" resizable align="center" v-if="columns.achievement.visible">
            <template #default="scope">
              <span class="badge" :class="achievementClass(scope.row.achievement)"><span class="dot"></span>{{ achievementLabel(scope.row.achievement) }}</span>
            </template>
          </el-table-column>
          <el-table-column label="状态" prop="status" key="status" :width="colWidth('status', 80)" resizable align="center" v-if="columns.status.visible">
            <template #default="scope"><span class="badge" :class="scope.row.status === '0' ? 'green' : 'gray'"><span class="dot"></span>{{ scope.row.status === '0' ? '正常' : '停用' }}</span></template>
          </el-table-column>
          <el-table-column label="创建时间" prop="createTime" key="createTime" :width="colWidth('createTime', 160)" resizable align="center" v-if="columns.createTime.visible" />
          <el-table-column label="操作" width="140" align="center" fixed="right" class-name="col-action">
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="primary" icon="View" @click="handleView(scope.row)">查看</el-button>
                <el-button link type="primary" icon="Edit" @click="handleUpdate(scope.row)" v-hasPermi="['qms:target:edit']">修改</el-button>
                <el-button link type="danger" icon="Delete" @click="handleDelete(scope.row)" v-hasPermi="['qms:target:remove']">删除</el-button>
              </div>
            </template>
          </el-table-column>
        </el-table>
      </div>
      <pagination v-show="total > 0" :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
    </div>

    <!-- Add/Edit Dialog -->
    <el-dialog v-model="open" width="1030px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 2v4"/><path d="M12 18v4"/><path d="M4.93 4.93l2.83 2.83"/><path d="M16.24 16.24l2.83 2.83"/><path d="M2 12h4"/><path d="M18 12h4"/><path d="M4.93 19.07l2.83-2.83"/><path d="M16.24 7.76l2.83-2.83"/><circle cx="12" cy="12" r="4"/></svg></div>
          <span class="rd-detail-header-title">{{ title }}</span>
        </div>
      </template>
      <el-form ref="targetRef" :model="form" :rules="rules" label-width="145px">
        <div class="rd-page">
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('e_dim')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="18" rx="2"/><line x1="16" y1="2" x2="16" y2="6"/><line x1="8" y1="2" x2="8" y2="6"/><line x1="3" y1="10" x2="21" y2="10"/></svg></span>目标周期与维度</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.e_dim }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
            <div class="rd-card-body" v-show="!collapsedCards.e_dim">
              <el-row :gutter="20">
                <el-col :span="8">
                  <el-form-item label="年份" prop="targetYear">
                    <el-date-picker v-model="form.targetYear" type="year" value-format="YYYY" placeholder="请选择" style="width: 100%" />
                  </el-form-item>
                </el-col>
                <el-col :span="8">
                  <el-form-item label="月份" prop="targetMonth">
                    <el-input-number v-model="form.targetMonth" :min="1" :max="12" placeholder="留空为年度目标" style="width: 100%" />
                  </el-form-item>
                </el-col>
                <el-col :span="8">
                  <el-form-item label="状态" prop="status">
                    <el-radio-group v-model="form.status">
                      <el-radio value="0">正常</el-radio>
                      <el-radio value="1">停用</el-radio>
                    </el-radio-group>
                  </el-form-item>
                </el-col>
              </el-row>
              <el-row :gutter="20">
                <el-col :span="12">
                  <el-form-item label="分解维度" prop="dimension">
                    <el-select v-model="form.dimension" placeholder="请选择" style="width: 100%">
                      <el-option v-for="d in dimensionOptions" :key="d.value" :label="d.label" :value="d.value" />
                    </el-select>
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="维度值" prop="dimensionVal">
                    <el-input v-model="form.dimensionVal" placeholder="如：一车间 / A产线 / 电子元件" />
                  </el-form-item>
                </el-col>
              </el-row>
            </div>
          </section>

          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('e_passRate')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M22 12h-4l-3 9L9 3l-3 9H2"/></svg></span>合格率 KPI</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.e_passRate }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
            <div class="rd-card-body" v-show="!collapsedCards.e_passRate">
              <el-row :gutter="20">
                <el-col :span="12">
                  <el-form-item label="目标合格率(%)" prop="targetPassRate">
                    <el-input-number v-model="form.targetPassRate" :min="0" :max="100" :precision="2" placeholder="如 98.50" style="width: 100%" />
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="实际合格率(%)" prop="actualPassRate">
                    <el-input-number v-model="form.actualPassRate" :min="0" :max="100" :precision="2" placeholder="如 97.80" style="width: 100%" />
                  </el-form-item>
                </el-col>
              </el-row>
            </div>
          </section>

          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('e_ppm')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 2L2 7l10 5 10-5-10-5z"/><path d="M2 17l10 5 10-5"/><path d="M2 12l10 5 10-5"/></svg></span>PPM 与客诉率 KPI</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.e_ppm }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
            <div class="rd-card-body" v-show="!collapsedCards.e_ppm">
              <el-row :gutter="20">
                <el-col :span="12">
                  <el-form-item label="目标PPM" prop="targetPpm">
                    <el-input-number v-model="form.targetPpm" :min="0" placeholder="如 500" style="width: 100%" />
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="实际PPM" prop="actualPpm">
                    <el-input-number v-model="form.actualPpm" :min="0" placeholder="如 480" style="width: 100%" />
                  </el-form-item>
                </el-col>
              </el-row>
              <el-row :gutter="20">
                <el-col :span="12">
                  <el-form-item label="目标客诉率(%)" prop="targetComplaintRate">
                    <el-input-number v-model="form.targetComplaintRate" :min="0" :precision="2" placeholder="如 0.50" style="width: 100%" />
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="实际客诉率(%)" prop="actualComplaintRate">
                    <el-input-number v-model="form.actualComplaintRate" :min="0" :precision="2" placeholder="如 0.45" style="width: 100%" />
                  </el-form-item>
                </el-col>
              </el-row>
            </div>
          </section>

          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('e_capa')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 11l3 3L22 4"/><path d="M21 12v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11"/></svg></span>CAPA 关闭率 KPI</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.e_capa }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
            <div class="rd-card-body" v-show="!collapsedCards.e_capa">
              <el-row :gutter="20">
                <el-col :span="12">
                  <el-form-item label="目标CAPA关闭率(%)" prop="targetCapaCloseRate">
                    <el-input-number v-model="form.targetCapaCloseRate" :min="0" :max="100" :precision="2" placeholder="如 90.00" style="width: 100%" />
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="实际CAPA关闭率(%)" prop="actualCapaCloseRate">
                    <el-input-number v-model="form.actualCapaCloseRate" :min="0" :max="100" :precision="2" placeholder="如 88.50" style="width: 100%" />
                  </el-form-item>
                </el-col>
              </el-row>
            </div>
          </section>

          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('e_other')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/><polyline points="10 9 9 9 8 9"/></svg></span>其他信息</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.e_other }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
            <div class="rd-card-body" v-show="!collapsedCards.e_other">
              <el-form-item label="备注" prop="remark"><el-input v-model="form.remark" type="textarea" :rows="3" placeholder="请输入备注" /></el-form-item>
            </div>
          </section>
        </div>
      </el-form>
      <template #footer><div class="dialog-footer"><el-button type="primary" @click="submitForm">确 定</el-button><el-button @click="cancel">取 消</el-button></div></template>
    </el-dialog>

    <!-- View Dialog -->
    <el-dialog v-model="viewOpen" width="1030px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M2 3h6a4 4 0 0 1 4 4v14a3 3 0 0 0-3-3H2z"/><path d="M22 3h-6a4 4 0 0 0-4 4v14a3 3 0 0 1 3-3h7z"/></svg></div>
          <span class="rd-detail-header-title">质量目标详情</span>
        </div>
      </template>
      <div class="rd-page" v-if="viewData">
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('v_dim')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="18" rx="2"/><line x1="16" y1="2" x2="16" y2="6"/><line x1="8" y1="2" x2="8" y2="6"/><line x1="3" y1="10" x2="21" y2="10"/></svg></span>目标周期与维度</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v_dim }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
          <div class="rd-card-body" v-show="!collapsedCards.v_dim" style="display:block"><div class="rd-grid">
            <div class="rd-item"><span class="rd-label">年份</span><div class="rd-value">{{ viewData.targetYear || '-' }}</div></div>
            <div class="rd-item"><span class="rd-label">月份</span><div class="rd-value">{{ viewData.targetMonth ? viewData.targetMonth + '月' : '年度目标' }}</div></div>
            <div class="rd-item"><span class="rd-label">分解维度</span><div class="rd-value">{{ dimensionLabel(viewData.dimension) }}</div></div>
            <div class="rd-item"><span class="rd-label">维度值</span><div class="rd-value">{{ viewData.dimensionVal || '-' }}</div></div>
            <div class="rd-item"><span class="rd-label">状态</span><div class="rd-value">{{ viewData.status === '0' ? '正常' : '停用' }}</div></div>
            <div class="rd-item"><span class="rd-label">达成情况</span><div class="rd-value"><span class="badge" :class="achievementClass(viewData.achievement)"><span class="dot"></span>{{ achievementLabel(viewData.achievement) }}</span></div></div>
          </div></div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('v_kpi')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M22 12h-4l-3 9L9 3l-3 9H2"/></svg></span>KPI 指标对比</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v_kpi }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
          <div class="rd-card-body" v-show="!collapsedCards.v_kpi" style="display:block"><div class="rd-grid">
            <div class="rd-item"><span class="rd-label">目标合格率(%)</span><div class="rd-value">{{ viewData.targetPassRate != null ? viewData.targetPassRate : '-' }}</div></div>
            <div class="rd-item"><span class="rd-label">实际合格率(%)</span><div class="rd-value" :class="kpiValueClass(viewData, 'passRate')">{{ viewData.actualPassRate != null ? viewData.actualPassRate : '-' }}</div></div>
            <div class="rd-item"><span class="rd-label">目标PPM</span><div class="rd-value">{{ viewData.targetPpm != null ? viewData.targetPpm : '-' }}</div></div>
            <div class="rd-item"><span class="rd-label">实际PPM</span><div class="rd-value" :class="kpiValueClass(viewData, 'ppm')">{{ viewData.actualPpm != null ? viewData.actualPpm : '-' }}</div></div>
            <div class="rd-item"><span class="rd-label">目标客诉率(%)</span><div class="rd-value">{{ viewData.targetComplaintRate != null ? viewData.targetComplaintRate : '-' }}</div></div>
            <div class="rd-item"><span class="rd-label">实际客诉率(%)</span><div class="rd-value" :class="kpiValueClass(viewData, 'complaintRate')">{{ viewData.actualComplaintRate != null ? viewData.actualComplaintRate : '-' }}</div></div>
            <div class="rd-item"><span class="rd-label">目标CAPA关闭率(%)</span><div class="rd-value">{{ viewData.targetCapaCloseRate != null ? viewData.targetCapaCloseRate : '-' }}</div></div>
            <div class="rd-item"><span class="rd-label">实际CAPA关闭率(%)</span><div class="rd-value" :class="kpiValueClass(viewData, 'capaCloseRate')">{{ viewData.actualCapaCloseRate != null ? viewData.actualCapaCloseRate : '-' }}</div></div>
          </div></div>
        </section>
        <section class="rd-card" v-if="viewData.remark">
          <div class="rd-card-header" @click="toggleCard('v_remark')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/></svg></span>备注</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v_remark }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
          <div class="rd-card-body" v-show="!collapsedCards.v_remark" style="display:block"><div class="rd-grid"><div class="rd-item rd-item--full"><span class="rd-label">备注</span><div class="rd-value">{{ viewData.remark || '-' }}</div></div></div></div>
        </section>
      </div>
      <template #footer><el-button @click="viewOpen = false">关 闭</el-button></template>
    </el-dialog>

    <!-- 业务操作说明对话框 -->
    <el-dialog v-model="showStatusHelp" title="质量目标业务操作说明" width="820px" append-to-body>
      <div class="status-help-content">
        <!-- 一、质量目标释义 -->
        <h4>一、质量目标释义</h4>
        <div class="highlight-card highlight-primary">
          <div class="highlight-card-title">什么是质量目标？</div>
          <div class="highlight-card-body">
            <strong>质量目标</strong>是企业在一定周期内对关键质量指标设定的量化目标值，用于衡量和驱动质量管理体系的持续改进。系统支持按<strong>年度/月度</strong>设定目标，并按<strong>工厂、产线、物料类别</strong>等维度分解，覆盖合格率、PPM、客诉率、CAPA关闭率等核心KPI。<br/><br/>
            通过对比<strong>目标值</strong>与<strong>实际值</strong>，系统自动判定目标达成情况（达成/未达成），为管理层提供实时质量态势可视。
          </div>
        </div>

        <!-- 二、维度与周期 -->
        <h4>二、分解维度与周期</h4>
        <el-descriptions :column="1" border>
          <el-descriptions-item label="年度目标">以整年为周期设定质量目标，月份留空。适用于年度总目标，作为全年质量工作方向</el-descriptions-item>
          <el-descriptions-item label="月度目标">在年度目标基础上按月分解，选择具体月份（1~12月）。适用于月度跟踪与纠偏</el-descriptions-item>
          <el-descriptions-item label="工厂维度">按工厂分解目标，适用于多工厂企业分别管控</el-descriptions-item>
          <el-descriptions-item label="产线维度">按产线分解目标，定位到具体产线进行精准管控</el-descriptions-item>
          <el-descriptions-item label="物料类别维度">按物料类别分解目标，针对关键物料类别单独设定目标</el-descriptions-item>
        </el-descriptions>

        <!-- 三、KPI指标说明 -->
        <h4>三、KPI指标说明</h4>
        <div class="highlight-card highlight-success">
          <div class="highlight-card-title">合格率 KPI</div>
          <div class="highlight-card-body">
            <p>• <strong>目标合格率(%)：</strong>设定的合格率目标值，如 98.50%。合格率 = 合格批次/总批次 × 100%</p>
            <p>• <strong>实际合格率(%)：</strong>统计周期内实际合格率。<span style="color:#67c23a;">实际 ≥ 目标 = 达成</span>，<span style="color:#f56c6c;">实际 < 目标 = 未达成</span></p>
          </div>
        </div>
        <div class="highlight-card highlight-warning" style="margin-top:12px;">
          <div class="highlight-card-title">PPM KPI</div>
          <div class="highlight-card-body">
            <p>• <strong>目标PPM：</strong>设定的不良品百万分率目标值，如 500。PPM = 不合格数/检验总数 × 1,000,000</p>
            <p>• <strong>实际PPM：</strong>统计周期内实际PPM值。<span style="color:#67c23a;">实际 ≤ 目标 = 达成</span>，<span style="color:#f56c6c;">实际 > 目标 = 未达成</span></p>
          </div>
        </div>
        <div class="highlight-card highlight-primary" style="margin-top:12px;">
          <div class="highlight-card-title">客诉率 KPI</div>
          <div class="highlight-card-body">
            <p>• <strong>目标客诉率(%)：</strong>设定的客户投诉率目标值，如 0.50%。客诉率 = 投诉批次数/出货批次 × 100%</p>
            <p>• <strong>实际客诉率(%)：</strong>统计周期内实际客诉率。<span style="color:#67c23a;">实际 ≤ 目标 = 达成</span>，<span style="color:#f56c6c;">实际 > 目标 = 未达成</span></p>
          </div>
        </div>
        <div class="highlight-card highlight-danger" style="margin-top:12px;">
          <div class="highlight-card-title">CAPA关闭率 KPI</div>
          <div class="highlight-card-body">
            <p>• <strong>目标CAPA关闭率(%)：</strong>设定的CAPA（纠正预防措施）按期关闭率目标值，如 90.00%</p>
            <p>• <strong>实际CAPA关闭率(%)：</strong>统计周期内实际按期关闭率。<span style="color:#67c23a;">实际 ≥ 目标 = 达成</span>，<span style="color:#f56c6c;">实际 < 目标 = 未达成</span></p>
          </div>
        </div>

        <!-- 四、达成判定逻辑 -->
        <h4>四、达成判定逻辑</h4>
        <div class="highlight-card highlight-primary">
          <div class="highlight-card-title">自动判定规则</div>
          <div class="highlight-card-body">
            系统根据各KPI指标的方向性自动判定达成情况，规则如下：<br/><br/>
            <p>• <strong>合格率 / CAPA关闭率</strong>（越大越好）：实际值 ≥ 目标值 → 达成（Y），否则 → 未达成（N）</p>
            <p>• <strong>PPM / 客诉率</strong>（越小越好）：实际值 ≤ 目标值 → 达成（Y），否则 → 未达成（N）</p>
            <p>• 若实际值或目标值为空，则该指标不参与达成判定</p>
            <p>• 综合达成 = 所有关联KPI指标全部达成时为「达成」，任一未达成则为「未达成」</p>
          </div>
        </div>

        <!-- 五、新增/修改表单填写指南 -->
        <h4>五、新增/修改表单填写指南</h4>
        <div class="highlight-card highlight-warning">
          <div class="highlight-card-title">目标周期与维度区</div>
          <div class="highlight-card-body">
            <p>• <strong>年份：</strong>选择目标所属年份。<span style="color:#f56c6c;">*必填</span></p>
            <p>• <strong>月份：</strong>选择具体月份（1~12），留空则表示年度目标</p>
            <p>• <strong>状态：</strong>设为目标生效状态（正常/停用），停用后不参与统计</p>
            <p>• <strong>分解维度：</strong>选择目标分解维度（工厂/产线/物料类别）。<span style="color:#f56c6c;">*必填</span></p>
            <p>• <strong>维度值：</strong>填写维度对应的具体值，如「一车间」「A产线」「电子元件」</p>
          </div>
        </div>
        <div class="highlight-card highlight-success" style="margin-top:12px;">
          <div class="highlight-card-title">合格率 KPI 区</div>
          <div class="highlight-card-body">
            <p>• <strong>目标合格率(%)：</strong>填写期望达到的合格率目标，范围0~100，精确到小数点后两位</p>
            <p>• <strong>实际合格率(%)：</strong>填写统计周期内实际合格率，可后续更新</p>
          </div>
        </div>
        <div class="highlight-card highlight-warning" style="margin-top:12px;">
          <div class="highlight-card-title">PPM 与客诉率 KPI 区</div>
          <div class="highlight-card-body">
            <p>• <strong>目标PPM：</strong>填写期望达到的不良品百万分率目标，如 500</p>
            <p>• <strong>实际PPM：</strong>填写统计周期内实际PPM值</p>
            <p>• <strong>目标客诉率(%)：</strong>填写期望达到的客诉率目标，如 0.50</p>
            <p>• <strong>实际客诉率(%)：</strong>填写统计周期内实际客诉率</p>
          </div>
        </div>
        <div class="highlight-card highlight-danger" style="margin-top:12px;">
          <div class="highlight-card-title">CAPA关闭率 KPI 区</div>
          <div class="highlight-card-body">
            <p>• <strong>目标CAPA关闭率(%)：</strong>填写期望达到的CAPA按期关闭率目标，范围0~100</p>
            <p>• <strong>实际CAPA关闭率(%)：</strong>填写统计周期内实际按期关闭率</p>
          </div>
        </div>
        <div class="highlight-card" style="margin-top:12px; background-color:#f5f7fa; border-color:#dcdfe6;">
          <div class="highlight-card-title">其他信息区</div>
          <div class="highlight-card-body">
            <p>• <strong>备注：</strong>补充说明信息，如目标调整原因、关联文件等</p>
          </div>
        </div>

        <!-- 六、业务操作流程 -->
        <h4>六、业务操作流程</h4>
        <el-timeline>
          <el-timeline-item type="primary" :hollow="true">
            <strong>设定目标：</strong>点击「新增」创建质量目标，选择年份/月份、分解维度，填写各KPI目标值
          </el-timeline-item>
          <el-timeline-item type="warning" :hollow="true">
            <strong>录入实际：</strong>统计周期结束后，点击「修改」录入或更新各KPI实际值
          </el-timeline-item>
          <el-timeline-item type="primary" :hollow="true">
            <strong>自动判定：</strong>系统根据目标值与实际值对比，自动判定达成情况（达成/未达成），状态标签实时更新
          </el-timeline-item>
          <el-timeline-item type="warning" :hollow="true">
            <strong>分析改进：</strong>在达成统计栏切换「全部/达成/未达成」筛选查看，对未达成项分析根因并制定改进措施
          </el-timeline-item>
          <el-timeline-item type="success" :hollow="true">
            <strong>持续跟踪：</strong>按月/按季度更新实际值，跟踪改进效果，驱动质量持续提升
          </el-timeline-item>
        </el-timeline>
      </div>
      <template #footer>
        <el-button type="primary" @click="showStatusHelp = false">我知道了</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup name="QmsTarget">
import { listTarget, getTarget, addTarget, updateTarget, delTarget } from '@/api/qms/target'
import { useColumnResize } from '@/composables/useColumnResize'
import { useDetailCard } from '@/composables/useDetailCard'
import { QuestionFilled } from '@element-plus/icons-vue'

const { proxy } = getCurrentInstance()
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('qms_target_index')
const { collapsedCards, toggleCard } = useDetailCard(['e_dim', 'e_passRate', 'e_ppm', 'e_capa', 'e_other', 'v_dim', 'v_kpi', 'v_remark'])
const { qms_target_dimension } = proxy.useDict('qms_target_dimension')

const dimensionOptions = computed(() => {
  if (qms_target_dimension.value && qms_target_dimension.value.length) return qms_target_dimension.value
  return [
    { label: '工厂', value: 'factory' },
    { label: '产线', value: 'line' },
    { label: '物料类别', value: 'material' }
  ]
})

const list = ref([])
const open = ref(false)
const viewOpen = ref(false)
const viewData = ref({})
const loading = ref(true)
const showSearch = ref(true)
const showAdvanced = ref(false)
const ids = ref([])
const single = ref(true)
const multiple = ref(true)
const total = ref(0)
const title = ref('')
const activeTab = ref('all')
const tabCounts = ref({ all: 0, Y: 0, N: 0, P: 0 })
const showStatusHelp = ref(false)

const defaultColumns = {
  targetYear: { label: '年份', visible: true },
  targetMonth: { label: '月份', visible: true },
  dimension: { label: '维度', visible: true },
  dimensionVal: { label: '维度值', visible: true },
  targetPassRate: { label: '目标合格率', visible: true },
  actualPassRate: { label: '实际合格率', visible: true },
  targetPpm: { label: '目标PPM', visible: true },
  actualPpm: { label: '实际PPM', visible: true },
  targetComplaintRate: { label: '目标客诉率', visible: true },
  actualComplaintRate: { label: '实际客诉率', visible: false },
  targetCapaCloseRate: { label: '目标CAPA关闭率', visible: false },
  actualCapaCloseRate: { label: '实际CAPA关闭率', visible: false },
  achievement: { label: '达成', visible: true },
  status: { label: '状态', visible: true },
  createTime: { label: '创建时间', visible: true }
}
function loadColumnVisibility() {
  try {
    const saved = localStorage.getItem('qms_target_columns')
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
  queryParams: { pageNum: 1, pageSize: 10, targetYear: undefined, targetMonth: undefined, dimension: undefined, dimensionVal: undefined, achievement: undefined, status: undefined, params: {} },
  rules: {
    targetYear: [{ required: true, message: '年份不能为空', trigger: 'change' }],
    dimension: [{ required: true, message: '分解维度不能为空', trigger: 'change' }]
  }
})
const { queryParams, form, rules } = toRefs(data)

const activeFilterCount = computed(() => {
  let count = 0
  if (queryParams.value.targetYear) count++
  if (queryParams.value.dimension) count++
  if (queryParams.value.dimensionVal) count++
  if (queryParams.value.achievement) count++
  if (queryParams.value.status) count++
  return count
})

function getList() {
  loading.value = true
  listTarget(queryParams.value).then(res => {
    list.value = res.rows
    total.value = res.total
    loading.value = false
    loadTabCounts()
    applySavedWidths()
  })
}

function loadTabCounts() {
  const params = { ...queryParams.value, pageNum: 1, pageSize: 999 }
  listTarget(params).then(res => {
    const counts = { all: res.total, Y: 0, N: 0, P: 0 }
    ;(res.rows || []).forEach(r => {
      if (r.achievement === 'Y') counts.Y++
      else if (r.achievement === 'N') counts.N++
      else if (r.achievement === 'P') counts.P++
    })
    tabCounts.value = counts
  }).catch(() => {})
}

function handleQuery() {
  showAdvanced.value = false
  queryParams.value.pageNum = 1
  getList()
}

function resetQuery() {
  queryParams.value.targetYear = undefined
  queryParams.value.targetMonth = undefined
  queryParams.value.dimension = undefined
  queryParams.value.dimensionVal = undefined
  queryParams.value.achievement = undefined
  queryParams.value.status = undefined
  queryParams.value.params = {}
  activeTab.value = 'all'
  handleQuery()
}

function handleTabClick(tab) {
  activeTab.value = tab
  queryParams.value.achievement = tab === 'all' ? undefined : tab
  handleQuery()
}

function handleSelectionChange(selection) {
  ids.value = selection.map(i => i.targetId)
  single.value = selection.length !== 1
  multiple.value = !selection.length
}

function dimensionLabel(val) {
  const item = dimensionOptions.value.find(d => d.value == val)
  return item ? item.label : '-'
}

// 达成状态三态展示（Y=达成 N=未达成 P=待定）
function achievementLabel(val) {
  if (val === 'Y') return '达成'
  if (val === 'N') return '未达成'
  return '待定'
}
function achievementClass(val) {
  if (val === 'Y') return 'green'
  if (val === 'N') return 'red'
  return 'gray'
}

function passRateClass(row) {
  if (row.actualPassRate == null || row.targetPassRate == null) return ''
  return Number(row.actualPassRate) >= Number(row.targetPassRate) ? 'kpi-good' : 'kpi-bad'
}

function ppmClass(row) {
  if (row.actualPpm == null || row.targetPpm == null) return ''
  return Number(row.actualPpm) <= Number(row.targetPpm) ? 'kpi-good' : 'kpi-bad'
}

function kpiValueClass(row, type) {
  if (!row) return ''
  switch (type) {
    case 'passRate':
      if (row.actualPassRate == null || row.targetPassRate == null) return ''
      return Number(row.actualPassRate) >= Number(row.targetPassRate) ? 'kpi-good' : 'kpi-bad'
    case 'ppm':
      if (row.actualPpm == null || row.targetPpm == null) return ''
      return Number(row.actualPpm) <= Number(row.targetPpm) ? 'kpi-good' : 'kpi-bad'
    case 'complaintRate':
      if (row.actualComplaintRate == null || row.targetComplaintRate == null) return ''
      return Number(row.actualComplaintRate) <= Number(row.targetComplaintRate) ? 'kpi-good' : 'kpi-bad'
    case 'capaCloseRate':
      if (row.actualCapaCloseRate == null || row.targetCapaCloseRate == null) return ''
      return Number(row.actualCapaCloseRate) >= Number(row.targetCapaCloseRate) ? 'kpi-good' : 'kpi-bad'
    default:
      return ''
  }
}

function reset() {
  form.value = {
    targetId: undefined,
    targetYear: new Date().getFullYear().toString(),
    targetMonth: undefined,
    dimension: 'factory',
    dimensionVal: undefined,
    targetPassRate: undefined,
    actualPassRate: undefined,
    targetPpm: undefined,
    actualPpm: undefined,
    targetComplaintRate: undefined,
    actualComplaintRate: undefined,
    targetCapaCloseRate: undefined,
    actualCapaCloseRate: undefined,
    achievement: undefined,
    status: '0',
    remark: undefined
  }
  proxy.resetForm('targetRef')
}

function handleAdd() {
  reset()
  open.value = true
  title.value = '新增质量目标'
}

function handleUpdate(row) {
  reset()
  const targetId = row?.targetId || ids.value[0]
  getTarget(targetId).then(res => {
    form.value = res.data
    if (form.value.targetYear != null) form.value.targetYear = form.value.targetYear.toString()
    open.value = true
    title.value = '修改质量目标'
  })
}

function handleView(row) {
  getTarget(row.targetId).then(res => {
    viewData.value = res.data
    viewOpen.value = true
  })
}

function submitForm() {
  proxy.$refs['targetRef'].validate(valid => {
    if (valid) {
      if (form.value.targetMonth === undefined || form.value.targetMonth === '') {
        form.value.targetMonth = null
      }
      if (form.value.targetYear) {
        form.value.targetYear = parseInt(form.value.targetYear)
      }
      if (form.value.targetId != undefined) {
        updateTarget(form.value).then(() => {
          proxy.$modal.msgSuccess('修改成功')
          open.value = false
          getList(); loadTabCounts()
        })
      } else {
        addTarget(form.value).then(() => {
          proxy.$modal.msgSuccess('新增成功')
          open.value = false
          getList(); loadTabCounts()
        })
      }
    }
  })
}

function handleDelete(row) {
  const targetIds = row?.targetId || ids.value
  proxy.$modal.confirm('确认删除？').then(() => delTarget(targetIds)).then(() => {
    getList(); loadTabCounts()
    proxy.$modal.msgSuccess('删除成功')
  }).catch(() => {})
}

function handleExport() {
  proxy.download('qms/target/export', proxy.withExportIds({ ...queryParams.value }, ids.value, 'targetId'), `quality_target_${new Date().getTime()}.xlsx`)
}

function cancel() {
  open.value = false
  reset()
}

getList()
onActivated(() => { getList() })
</script>

<style scoped>
.qms-target-page { padding-top: 10px; --brand-50:#eef2ff; --brand-100:#e0e7ff; --brand-200:#c7d2fe; --brand-500:#6366f1; --brand-600:#4f46e5; --brand-700:#4338ca; --ink-900:#0f172a; --ink-700:#334155; --ink-500:#64748b; --ink-400:#94a3b8; --ink-300:#cbd5e1; --ink-200:#e2e8f0; --ink-100:#f1f5f9; --ink-50:#f8fafc; --amber-50:#fffbeb; --amber-500:#f59e0b; --amber-700:#b45309; --blue-50:#eff6ff; --blue-500:#3b82f6; --blue-700:#1d4ed8; --green-50:#ecfdf5; --green-500:#10b981; --green-700:#047857; --red-50:#fef2f2; --red-500:#ef4444; --red-700:#b91c1c; --violet-50:#f5f3ff; --r-sm:6px; --r-md:10px; --r-lg:14px; --shadow-card:0 1px 0 rgba(15,23,42,.04), 0 1px 2px rgba(15,23,42,.04); --ease-out:cubic-bezier(.16,.84,.44,1); color: var(--ink-900); }
.qms-target-page .surface { background:#fff; border:1px solid var(--ink-200); border-radius:var(--r-lg); box-shadow:var(--shadow-card); overflow:hidden; margin-bottom:8px; }
.qms-target-page .filter-card { padding:14px 20px 16px; }
.qms-target-page .filter-card .filter-head { display:flex; align-items:center; justify-content:space-between; margin-bottom:12px; }
.qms-target-page .filter-card .filter-title { display:flex; align-items:center; gap:8px; font-size:14px; font-weight:600; color:var(--ink-700); }
.qms-target-page .filter-card .filter-title .glyph { width:4px; height:14px; background:var(--brand-600); border-radius:2px; }
.qms-target-page .filter-card .adv-link { font-size:14px; color:var(--ink-500); text-decoration:none; display:flex; align-items:center; gap:4px; transition:color .15s; cursor:pointer; }
.qms-target-page .filter-card .adv-link:hover { color:var(--brand-600); }
.qms-target-page .filter-card .adv-link .chev { transition:transform .2s var(--ease-out); }
.qms-target-page .filter-card .adv-link.is-open .chev { transform:rotate(180deg); }
.qms-target-page .filter-card .filter-bar { display:grid; grid-template-columns:repeat(4, minmax(0,1fr)); gap:12px 16px; }
.qms-target-page .filter-card .filter-actions { display:flex; align-items:center; justify-content:space-between; margin-top:14px; padding-top:14px; border-top:1px dashed var(--ink-200); }
.qms-target-page .filter-card .filter-info { font-size:13px; color:var(--ink-500); display:flex; align-items:center; gap:6px; }
.qms-target-page .filter-card .filter-buttons { display:flex; gap:8px; }
.qms-target-page .field { display:flex; flex-direction:column; gap:6px; }
.qms-target-page .field label { font-size:14px; font-weight:500; color:var(--ink-700); }
.qms-target-page .field .control { display:flex; align-items:center; height:36px; padding:0 12px; background:#fff; border:1px solid var(--ink-200); border-radius:var(--r-sm); transition:border-color .15s var(--ease-out), box-shadow .15s var(--ease-out); }
.qms-target-page .field .control:focus-within { border-color:var(--brand-500); box-shadow:0 0 0 3px rgba(99,102,241,.15); }
.qms-target-page .field .control :deep(.el-input__wrapper) { box-shadow:none !important; background:transparent !important; padding:0; height:34px; }
.qms-target-page .field .control :deep(.el-input__inner) { border:0; background:transparent; font-size:14px; color:var(--ink-900); height:34px; line-height:34px; }
.qms-target-page .field .control :deep(.el-input__inner::placeholder) { color:var(--ink-400); }
.qms-target-page .field .control :deep(.el-input__prefix) { color:var(--ink-400); margin-right:4px; }
.qms-target-page .field .control :deep(.el-select) { width:100%; }
.qms-target-page .field .control :deep(.el-select .el-select__wrapper) { box-shadow:none !important; background:transparent !important; padding:0; min-height:34px; height:34px; }
.qms-target-page .field .control :deep(.el-select .el-select__wrapper.is-focused) { box-shadow:none !important; }
.qms-target-page .field .control :deep(.el-date-editor) { width:100%; }
.qms-target-page .toolbar { display:flex; align-items:center; justify-content:space-between; padding:12px 20px; border-bottom:1px solid var(--ink-200); background:var(--ink-50); }
.qms-target-page .toolbar .left { display:flex; gap:8px; align-items:center; }
.qms-target-page .toolbar .right { display:flex; gap:8px; align-items:center; }
.qms-target-page .toolbar-divider { width:1px; height:18px; background:var(--ink-200); margin:0 4px; }
.qms-target-page .btn-soft { display:inline-flex; align-items:center; gap:6px; height:32px; padding:0 12px; font-size:14px; font-weight:500; border-radius:var(--r-sm); border:1px solid transparent; cursor:pointer; user-select:none; transition:all .15s var(--ease-out); }
.qms-target-page .btn-soft .el-icon { font-size:14px; }
.qms-target-page .btn-soft.is-outline { background:#fff; color:var(--ink-700); border-color:var(--ink-200); }
.qms-target-page .btn-soft.is-outline:hover { background:var(--ink-50); border-color:var(--ink-300); color:var(--ink-900); }
.qms-target-page .btn-soft.is-danger-outline { background:#fff; color:var(--red-700); border-color:#fecaca; }
.qms-target-page .btn-soft.is-danger-outline:hover { background:var(--red-50); border-color:var(--red-500); }
.qms-target-page .btn-soft:disabled { opacity:.5; cursor:not-allowed; }
.qms-target-page .table-wrap { overflow-x:auto; }
.qms-target-page .app-table { --el-table-bg-color:#fff; --el-table-header-bg-color:var(--ink-50); --el-table-row-hover-bg-color:#fafbff; --el-table-border-color:transparent; --el-table-text-color:var(--ink-700); --el-table-header-text-color:var(--ink-500); }
.qms-target-page .app-table :deep(.el-table__body td) { border-right-color:transparent !important; }
.qms-target-page .app-table :deep(.el-table__header th) { border-right-color:transparent !important; background:var(--ink-50) !important; color:var(--ink-500); font-weight:600; font-size:14px; padding:12px 16px; border-bottom:1px solid var(--ink-200); }
.qms-target-page .app-table :deep(.el-table__body td) { padding:14px 16px; border-bottom:1px solid var(--ink-100); color:var(--ink-700); }
.qms-target-page .app-table :deep(.el-table__row:hover > td) { background:#fafbff !important; }
.qms-target-page .app-table :deep(.el-table__inner-wrapper::before) { display:none; }
.qms-target-page .badge { display:inline-flex; align-items:center; gap:5px; padding:3px 9px; border-radius:999px; font-size:13px; font-weight:600; line-height:1; border:1px solid transparent; }
.qms-target-page .badge .dot { width:6px; height:6px; border-radius:50%; }
.qms-target-page .badge.green { background:var(--green-50); color:var(--green-700); border-color:#a7f3d0; }
.qms-target-page .badge.green .dot { background:var(--green-500); }
.qms-target-page .badge.violet { background:var(--violet-50); color:var(--brand-700); border-color:var(--brand-200); }
.qms-target-page .badge.violet .dot { background:var(--brand-500); }
.qms-target-page .badge.red { background:var(--red-50); color:var(--red-700); border-color:#fecaca; }
.qms-target-page .badge.red .dot { background:var(--red-500); }
.qms-target-page .badge.gray { background:var(--ink-100); color:var(--ink-500); border-color:var(--ink-200); }
.qms-target-page .badge.gray .dot { background:var(--ink-400); }
.qms-target-page .pagination-container { display:flex; align-items:center; justify-content:flex-end; padding:14px 20px; font-size:14px; color:var(--ink-500); background:#fff; }
/* KPI value color */
.qms-target-page .kpi-good { color: var(--green-700); font-weight: 600; }
.qms-target-page .kpi-bad { color: var(--red-700); font-weight: 600; }
/* Status Tabs */
.qms-target-page .status-tabs { display:flex; align-items:center; gap:12px; padding:6px 10px 6px 12px; border-bottom:1px solid var(--ink-200); background:#fff; }
.qms-target-page .tabs-track { display:flex; align-items:center; gap:4px; flex:1; min-width:0; overflow-x:auto; scrollbar-width:none; }
.qms-target-page .tabs-track::-webkit-scrollbar { display:none; }
.qms-target-page .status-tab { display:inline-flex; align-items:center; gap:6px; height:32px; padding:0 12px; border-radius:var(--r-sm); font-size:14px; color:var(--ink-500); cursor:pointer; user-select:none; transition:all .15s var(--ease-out); white-space:nowrap; border:1px solid transparent; background:transparent; }
.qms-target-page .status-tab .dot { width:6px; height:6px; border-radius:50%; background:var(--ink-300); }
.qms-target-page .status-tab .count { font-size:12px; font-weight:600; padding:1px 6px; border-radius:999px; background:var(--ink-100); color:var(--ink-500); min-width:18px; text-align:center; line-height:1.4; font-feature-settings:"tnum" 1; }
.qms-target-page .status-tab:hover { background:var(--ink-50); color:var(--ink-700); }
.qms-target-page .status-tab.is-active { background:var(--brand-50); color:var(--brand-700); font-weight:600; border-color:var(--brand-200); }
.qms-target-page .status-tab.is-active .count { background:var(--brand-600); color:#fff; }
.qms-target-page .status-tab.is-active .dot { background:var(--brand-500); }
.qms-target-page .status-tab.tab-achieved .dot { background:var(--green-500); }
.qms-target-page .status-tab.tab-achieved .count { background:var(--green-50); color:var(--green-700); }
.qms-target-page .status-tab.is-active.tab-achieved .count { background:var(--green-500); color:#fff; }
.qms-target-page .status-tab.tab-unachieved .dot { background:var(--red-500); }
.qms-target-page .status-tab.tab-unachieved .count { background:var(--red-50); color:var(--red-700); }
.qms-target-page .status-tab.is-active.tab-unachieved .count { background:var(--red-500); color:#fff; }
/* ===== Tip Pill ===== */
.qms-target-page .tip-pill { display:inline-flex; align-items:center; gap:6px; height:30px; padding:0 12px; font-size:14px; font-weight:500; border-radius:var(--r-sm); border:1px solid #fde68a; background:#fffbeb; color:#b45309; cursor:pointer; transition:all .15s var(--ease-out); white-space:nowrap; }
.qms-target-page .tip-pill:hover { background:#fef3c7; border-color:#f59e0b; }
/* ===== 业务操作说明对话框 ===== */
.status-help-content { max-height: 520px; overflow-y: auto; padding-right: 10px; }
.status-help-content h4 { margin: 20px 0 12px 0; color: #303133; font-weight: 600; border-left: 4px solid #409eff; padding-left: 10px; }
.status-help-content h4:first-child { margin-top: 0; }
.status-help-content .highlight-card { border-radius: 8px; padding: 16px; border: 1px solid; }
.status-help-content .highlight-card-title { font-size: 14px; font-weight: 600; margin-bottom: 8px; display: flex; align-items: center; }
.status-help-content .highlight-card-body { font-size: 13px; color: #606266; line-height: 1.6; }
.status-help-content .highlight-card-body p { margin: 4px 0; }
.status-help-content .highlight-primary { background-color: #ecf5ff; border-color: #a0cfff; }
.status-help-content .highlight-primary .highlight-card-title { color: #409eff; }
.status-help-content .highlight-success { background-color: #f0f9eb; border-color: #b3e19d; }
.status-help-content .highlight-success .highlight-card-title { color: #67c23a; }
.status-help-content .highlight-warning { background-color: #fdf6ec; border-color: #f5dab1; }
.status-help-content .highlight-warning .highlight-card-title { color: #e6a23c; }
.status-help-content .highlight-danger { background-color: #fef0f0; border-color: #fbc4c4; }
.status-help-content .highlight-danger .highlight-card-title { color: #f56c6c; }
@media (max-width:1100px) { .qms-target-page .filter-card .filter-bar { grid-template-columns:repeat(2,1fr); } }
@media (max-width:720px) { .qms-target-page .filter-card .filter-bar { grid-template-columns:1fr; } .qms-target-page .toolbar { flex-wrap:wrap; gap:10px; } }

/* ===== Dialog Detail Page Styles ===== */
:deep(.rd-dialog .el-dialog__header) { padding: 0; margin: 0; border: none; }
:deep(.rd-dialog .el-dialog__headerbtn) { top: 14px; right: 14px; z-index: 10; }
:deep(.rd-dialog .el-dialog__headerbtn .el-dialog__close) { color: #fff; font-size: 20px; }
:deep(.rd-dialog .el-dialog__body) { padding: 12px 16px 16px; background: linear-gradient(135deg, #f8fafc 0%, #f1f5f9 100%); }
:deep(.rd-dialog .rd-page) { max-width: 100% !important; }

.rd-detail-header { display: flex; align-items: center; gap: 12px; padding: 12px 20px; background: linear-gradient(135deg, #1e3a8a 0%, #2563eb 60%, #3b82f6 100%); border-radius: 12px 12px 0 0; position: relative; overflow: hidden; }
.rd-detail-header::before { content: ''; position: absolute; top: -30px; right: -15px; width: 140px; height: 140px; border-radius: 50%; background: radial-gradient(circle, rgb(255 255 255 / 0.15) 0%, transparent 70%); pointer-events: none; }
.rd-detail-header-icon { display: flex; align-items: center; justify-content: center; width: 40px; height: 40px; border-radius: 10px; background: rgb(255 255 255 / 0.2); border: 1px solid rgb(255 255 255 / 0.25); color: #fff; flex-shrink: 0; backdrop-filter: blur(4px); box-shadow: 0 4px 12px rgb(0 0 0 / 0.1); }
.rd-detail-header-title { font-size: 18px; font-weight: 700; color: #fff; letter-spacing: -0.02em; line-height: 1.3; }

.rd-page { max-width: 100%; margin: 0 auto; }
.rd-card { background: #fff; border-radius: 12px; border: 1px solid #e5e7eb; box-shadow: 0 1px 2px 0 rgb(0 0 0 / 0.05); overflow: hidden; margin-bottom: 8px; transition: box-shadow 0.25s cubic-bezier(0.4, 0, 0.2, 1); animation: rdFadeIn 0.4s ease-out forwards; }
.rd-card:hover { box-shadow: 0 4px 6px -1px rgb(0 0 0 / 0.1), 0 2px 4px -2px rgb(0 0 0 / 0.1); }
.rd-card:last-child { margin-bottom: 0; }
.rd-card-header { display: flex; align-items: center; justify-content: space-between; padding: 8px 16px; background: linear-gradient(to right, #f9fafb, #fff); border-bottom: 1px solid #f3f4f6; cursor: pointer; user-select: none; }
.rd-card-title { display: flex; align-items: center; gap: 8px; font-size: 16px; font-weight: 700; color: #111827; }
.rd-card-icon { display: flex; align-items: center; justify-content: center; width: 32px; height: 32px; border-radius: 8px; background: #fff; border: 1px solid #e5e7eb; color: #2563eb; box-shadow: 0 1px 2px 0 rgb(0 0 0 / 0.05); }
.rd-card-header .rd-collapse-btn { display: flex; align-items: center; justify-content: center; width: 24px; height: 24px; border: none; background: transparent; border-radius: 6px; color: #9ca3af; cursor: pointer; transition: all 0.15s ease; flex-shrink: 0; }
.rd-card-header .rd-collapse-btn:hover { background: #f3f4f6; color: #4b5563; }
.rd-card-header .rd-collapse-btn svg { transition: transform 0.25s cubic-bezier(0.4, 0, 0.2, 1); }
.rd-card-header .rd-collapse-btn.is-collapsed svg { transform: rotate(-90deg); }
.rd-card-body { padding: 14px 16px; }
.rd-grid { display: grid; grid-template-columns: repeat(2, 1fr); gap: 12px 24px; }
.rd-item { display: flex; align-items: center; gap: 12px; }
.rd-item--full { grid-column: 1 / -1; }
.rd-label { flex: 0 0 auto; min-width: 72px; display: flex; align-items: center; font-size: 14px; font-weight: 500; color: #6b7280; white-space: nowrap; }
.rd-value { flex: 1 1 auto; font-size: 14px; font-weight: 500; color: #111827; line-height: 1.5; padding-left: 12px; border-left: 1px solid #e5e7eb; min-width: 0; }
.rd-form-tip { margin-left: 4px; color: #c0c4cc; font-size: 14px; cursor: help; }
.rd-form-tip:hover { color: #909399; }

@keyframes rdFadeIn { from { opacity: 0; transform: translateY(8px); } to { opacity: 1; transform: translateY(0); } }
.rd-card:nth-child(2) { animation-delay: 0.06s; }
.rd-card:nth-child(3) { animation-delay: 0.12s; }
.rd-card:nth-child(4) { animation-delay: 0.18s; }
.rd-card:nth-child(5) { animation-delay: 0.24s; }
.rd-card:nth-child(6) { animation-delay: 0.30s; }

@media (max-width:768px) { .rd-grid { grid-template-columns: 1fr; } }

/* 操作列按钮对齐：每行2个按钮，flex-wrap 自动换行，按钮自适应内容宽度 */
:deep(.col-action) { padding: 6px 4px !important; }
:deep(.col-action .cell) { display: flex; justify-content: center; padding: 0; }
.action-btn-row { display: inline-flex; flex-wrap: wrap; justify-content: center; gap: 0; }
:deep(.col-action .el-button) { padding: 2px 4px; margin: 0 2px; white-space: nowrap; justify-content: center; }
:deep(.col-action .el-button + .el-button) { margin-left: 2px; }
</style>
