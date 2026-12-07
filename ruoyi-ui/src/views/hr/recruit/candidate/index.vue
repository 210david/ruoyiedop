<template>
  <div class="app-container oa-list-page hr-recruit-candidate-page">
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
          <label>候选人姓名</label>
          <div class="control">
            <el-input v-model="queryParams.candidateName" placeholder="请输入候选人姓名" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <label>应聘岗位</label>
          <div class="control">
            <el-input v-model="queryParams.postName" placeholder="请输入应聘岗位" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
        <div class="field">
          <label>来源渠道</label>
          <div class="control">
            <el-select v-model="queryParams.channel" placeholder="全部" clearable @change="handleQuery">
              <el-option v-for="d in channelOptions" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field">
          <label>状态</label>
          <div class="control">
            <el-select v-model="queryParams.status" placeholder="全部" clearable @change="handleQuery">
              <el-option v-for="d in candidateStatusOptions" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>候选人编号</label>
          <div class="control">
            <el-input v-model="queryParams.candidateCode" placeholder="请输入候选人编号" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>联系电话</label>
          <div class="control">
            <el-input v-model="queryParams.phone" placeholder="请输入联系电话" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>学历</label>
          <div class="control">
            <el-select v-model="queryParams.education" placeholder="全部" clearable @change="handleQuery">
              <el-option v-for="d in educationOptions" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>面试结果</label>
          <div class="control">
            <el-select v-model="queryParams.interviewResult" placeholder="全部" clearable @change="handleQuery">
              <el-option v-for="d in resultOptions" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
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
          <button v-for="s in candidateStatusOptions" :key="s.value"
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
          <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['hr:recruit:candidate:add']">新增</el-button>
          <el-button type="success" plain icon="Edit" :disabled="single" @click="handleUpdate" v-hasPermi="['hr:recruit:candidate:edit']">修改</el-button>
          <el-button type="danger" plain icon="Delete" :disabled="multiple" @click="handleDelete" v-hasPermi="['hr:recruit:candidate:remove']">删除</el-button>
          <div class="toolbar-divider"></div>
          <el-button type="warning" plain icon="Download" @click="handleExport" v-hasPermi="['hr:recruit:candidate:export']">导出</el-button>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="hr_recruit_candidate_index"></right-toolbar>
        </div>
      </div>
      <div class="table-wrap">
        <el-table ref="tableRef" v-loading="loading" :data="candidateList" @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd" border class="app-table">
          <el-table-column type="selection" width="55" align="center" />
          <el-table-column label="序号" type="index" width="55" align="center" />
          <el-table-column label="候选人编号" prop="candidateCode" key="candidateCode" align="center" :width="colWidth('candidateCode', 120)" resizable v-if="columns.candidateCode.visible" />
          <el-table-column label="姓名" prop="candidateName" key="candidateName" align="left" :min-width="colWidth('candidateName', 100)" show-overflow-tooltip resizable v-if="columns.candidateName.visible" />
          <el-table-column label="应聘岗位" prop="postName" key="postName" align="center" :min-width="colWidth('postName', 130)" show-overflow-tooltip resizable v-if="columns.postName.visible" />
          <el-table-column label="联系电话" prop="phone" key="phone" align="center" :width="colWidth('phone', 120)" resizable v-if="columns.phone.visible" />
          <el-table-column label="学历" prop="education" key="education" align="center" :width="colWidth('education', 100)" resizable v-if="columns.education.visible">
            <template #default="scope"><dict-tag :options="educationOptions" :value="scope.row.education" /></template>
          </el-table-column>
          <el-table-column label="工作年限" prop="workYears" key="workYears" align="center" :width="colWidth('workYears', 90)" resizable v-if="columns.workYears.visible" />
          <el-table-column label="来源渠道" prop="channel" key="channel" align="center" :width="colWidth('channel', 100)" resizable v-if="columns.channel.visible">
            <template #default="scope"><dict-tag :options="channelOptions" :value="scope.row.channel" /></template>
          </el-table-column>
          <el-table-column label="期望薪资" prop="expectedSalary" key="expectedSalary" align="center" :min-width="colWidth('expectedSalary', 100)" show-overflow-tooltip resizable v-if="columns.expectedSalary.visible" />
          <el-table-column label="面试时间" prop="interviewTime" key="interviewTime" align="center" :width="colWidth('interviewTime', 140)" resizable v-if="columns.interviewTime.visible" />
          <el-table-column label="面试结果" prop="interviewResult" key="interviewResult" align="center" :width="colWidth('interviewResult', 100)" resizable v-if="columns.interviewResult.visible">
            <template #default="scope"><dict-tag :options="resultOptions" :value="scope.row.interviewResult" /></template>
          </el-table-column>
          <el-table-column label="状态" prop="status" key="status" align="center" :width="colWidth('status', 100)" resizable v-if="columns.status.visible">
            <template #default="scope">
              <span class="badge" :class="statusBadgeClass(scope.row.status)"><span class="dot"></span>{{ dictLabel(candidateStatusOptions, scope.row.status) }}</span>
            </template>
          </el-table-column>
          <el-table-column label="操作" :width="colWidth('操作', 190)" align="center" fixed="right" class-name="col-action" resizable>
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="primary" icon="View" @click="handleView(scope.row)" v-hasPermi="['hr:recruit:candidate:query']">详情</el-button>
                <el-button link type="primary" icon="Edit" @click="handleUpdate(scope.row)" v-hasPermi="['hr:recruit:candidate:edit']">修改</el-button>
                <el-button link type="danger" icon="Delete" @click="handleDelete(scope.row)" v-hasPermi="['hr:recruit:candidate:remove']">删除</el-button>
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
          <div class="rd-detail-header-icon"><svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/></svg></div>
          <div class="rd-detail-header-main">
            <div class="rd-detail-header-title">{{ title }}</div>
          </div>
        </div>
      </template>
      <el-form ref="candidateRef" :model="form" :rules="rules" label-width="110px">
        <div class="rd-page">
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('e0')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/></svg></span>基本信息</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.e0 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.e0">
              <el-row :gutter="20">
                <el-col :span="12">
                  <el-form-item label="候选人姓名" prop="candidateName"><el-input v-model="form.candidateName" placeholder="请输入候选人姓名" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="应聘岗位" prop="postName"><el-input v-model="form.postName" placeholder="请输入应聘岗位" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="联系电话" prop="phone"><el-input v-model="form.phone" placeholder="请输入联系电话" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="电子邮箱" prop="email"><el-input v-model="form.email" placeholder="请输入电子邮箱" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="学历" prop="education">
                    <el-select v-model="form.education" placeholder="请选择学历" style="width: 100%">
                      <el-option v-for="d in educationOptions" :key="d.value" :label="d.label" :value="d.value" />
                    </el-select>
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="工作年限" prop="workYears"><el-input-number v-model="form.workYears" :min="0" :max="50" controls-position="right" style="width: 100%" /></el-form-item>
                </el-col>
              </el-row>
            </div>
          </section>
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('e1')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="18" rx="2"/><line x1="16" y1="2" x2="16" y2="6"/><line x1="8" y1="2" x2="8" y2="6"/><line x1="3" y1="10" x2="21" y2="10"/></svg></span>面试与进展</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.e1 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.e1">
              <el-row :gutter="20">
                <el-col :span="12">
                  <el-form-item label="来源渠道" prop="channel">
                    <el-select v-model="form.channel" placeholder="请选择来源渠道" style="width: 100%">
                      <el-option v-for="d in channelOptions" :key="d.value" :label="d.label" :value="d.value" />
                    </el-select>
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="期望薪资" prop="expectedSalary"><el-input v-model="form.expectedSalary" placeholder="如：7000元/月" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="面试时间" prop="interviewTime">
                    <el-date-picker v-model="form.interviewTime" type="datetime" value-format="YYYY-MM-DD HH:mm" placeholder="请选择面试时间" style="width: 100%" />
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="面试结果" prop="interviewResult">
                    <el-select v-model="form.interviewResult" placeholder="请选择面试结果" style="width: 100%">
                      <el-option v-for="d in resultOptions" :key="d.value" :label="d.label" :value="d.value" />
                    </el-select>
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="状态" prop="status">
                    <el-select v-model="form.status" placeholder="请选择状态" style="width: 100%">
                      <el-option v-for="d in candidateStatusOptions" :key="d.value" :label="d.label" :value="d.value" />
                    </el-select>
                  </el-form-item>
                </el-col>
              </el-row>
            </div>
          </section>
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('e2')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg></span>附件与备注</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.e2 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.e2">
              <el-form-item label="简历附件" prop="attachment">
                <file-upload v-model="form.attachment" :limit="3" :fileSize="50" />
              </el-form-item>
              <el-form-item label="备注" prop="remark">
                <el-input v-model="form.remark" type="textarea" :rows="3" placeholder="面试评价、特长说明等" />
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
          <div class="rd-detail-header-icon"><svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/></svg></div>
          <div class="rd-detail-header-main">
            <div class="rd-detail-header-title">候选人详情</div>
            <div class="rd-detail-header-sub">{{ viewData.candidateName || '' }}</div>
          </div>
        </div>
      </template>
      <div class="rd-page">
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('v0')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/></svg></span>基本信息</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v0 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" style="display:block" v-show="!collapsedCards.v0">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">候选人编号</span><div class="rd-value">{{ viewData.candidateCode || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">姓名</span><div class="rd-value">{{ viewData.candidateName || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">应聘岗位</span><div class="rd-value">{{ viewData.postName || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">联系电话</span><div class="rd-value">{{ viewData.phone || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">电子邮箱</span><div class="rd-value">{{ viewData.email || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">学历</span><div class="rd-value"><dict-tag :options="educationOptions" :value="viewData.education" /></div></div>
              <div class="rd-item"><span class="rd-label">工作年限</span><div class="rd-value">{{ viewData.workYears ?? '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">期望薪资</span><div class="rd-value">{{ viewData.expectedSalary || '-' }}</div></div>
            </div>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('v1')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="18" rx="2"/><line x1="16" y1="2" x2="16" y2="6"/><line x1="8" y1="2" x2="8" y2="6"/><line x1="3" y1="10" x2="21" y2="10"/></svg></span>面试与进展</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v1 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" style="display:block" v-show="!collapsedCards.v1">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">来源渠道</span><div class="rd-value"><dict-tag :options="channelOptions" :value="viewData.channel" /></div></div>
              <div class="rd-item"><span class="rd-label">面试时间</span><div class="rd-value">{{ viewData.interviewTime || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">面试结果</span><div class="rd-value"><dict-tag :options="resultOptions" :value="viewData.interviewResult" /></div></div>
              <div class="rd-item"><span class="rd-label">状态</span><div class="rd-value"><dict-tag :options="candidateStatusOptions" :value="viewData.status" /></div></div>
            </div>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('v2')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg></span>附件与备注</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v2 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" style="display:block" v-show="!collapsedCards.v2">
            <div class="rd-file-links" v-if="viewData.attachment">
              <a class="rd-file-link" v-for="(url, idx) in String(viewData.attachment).split(',')" :key="idx" :href="url" target="_blank" rel="noopener">
                <span class="rd-file-name">{{ url }}</span>
              </a>
            </div>
            <div class="rd-item rd-item--full" v-else><span class="rd-label">简历附件</span><div class="rd-value">-</div></div>
            <div class="rd-item rd-item--full"><span class="rd-label">备注</span><div class="rd-value">{{ viewData.remark || '-' }}</div></div>
          </div>
        </section>
      </div>
      <template #footer>
        <el-button @click="viewOpen = false">关 闭</el-button>
      </template>
    </el-dialog>

    <!-- 业务操作说明 -->
    <el-dialog v-model="showStatusHelp" title="候选人管理业务操作说明" width="780px" append-to-body>
      <div class="oa-status-help-content">
        <h4>一、功能说明</h4>
        <div class="help-card help-card-primary">
          <div class="help-card-title">应聘候选人全过程跟踪</div>
          <div class="help-card-body">
            登记应聘候选人基本信息与简历，跟踪面试安排、面试结果与录用进展，未录用候选人可转入人才库备查。
          </div>
        </div>
        <h4>二、状态说明</h4>
        <div class="help-status-list">
          <div class="help-status-item">
            <span class="badge blue"><span class="dot"></span>初筛</span>
            <p>简历已登记，待初步筛选。</p>
          </div>
          <div class="help-status-item">
            <span class="badge amber"><span class="dot"></span>面试中</span>
            <p>已安排或正在进行面试。</p>
          </div>
          <div class="help-status-item">
            <span class="badge green"><span class="dot"></span>待录用 / 已录用</span>
            <p>面试通过，办理录用或已办理入职。</p>
          </div>
          <div class="help-status-item">
            <span class="badge red"><span class="dot"></span>不合适</span>
            <p>筛选或面试未通过。</p>
          </div>
          <div class="help-status-item">
            <span class="badge gray"><span class="dot"></span>人才库</span>
            <p>暂未录用但有合作意向，留档备查。</p>
          </div>
        </div>
        <h4>三、常见操作</h4>
        <ul class="help-tips">
          <li><strong>新增 / 修改：</strong>维护候选人基本信息、来源渠道、面试安排与结果。</li>
          <li><strong>简历附件：</strong>在"附件与备注"上传候选人简历。</li>
          <li><strong>导出：</strong>导出候选人台账。</li>
          <li><strong>删除：</strong>仅删除台账数据。</li>
        </ul>
      </div>
      <template #footer>
        <el-button type="primary" @click="showStatusHelp = false">我知道了</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup name="HrRecruitCandidate">
import { listHrRecruitCandidate, getHrRecruitCandidate, addHrRecruitCandidate, updateHrRecruitCandidate, delHrRecruitCandidate } from '@/api/hr/recruitCandidate'
import { useDetailCard } from '@/composables/useDetailCard'
import { useColumnResize } from '@/composables/useColumnResize'
import { QuestionFilled } from '@element-plus/icons-vue'

const { proxy } = getCurrentInstance()
const { collapsedCards, toggleCard } = useDetailCard(['e0', 'e1', 'e2', 'v0', 'v1', 'v2'])
const {  colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('hr_recruit_candidate_index')
const { hr_recruit_channel: channelOptions, hr_education: educationOptions, hr_recruit_result: resultOptions, hr_recruit_candidate_status: candidateStatusOptions } = proxy.useDict('hr_recruit_channel', 'hr_education', 'hr_recruit_result', 'hr_recruit_candidate_status')

const candidateList = ref([])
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
const statusCounts = ref({ all: 0, '0': 0, '1': 0, '2': 0, '3': 0, '4': 0, '5': 0 })

const columns = ref({
  candidateCode: { label: '候选人编号', visible: false },
  candidateName: { label: '姓名', visible: true },
  postName: { label: '应聘岗位', visible: true },
  phone: { label: '联系电话', visible: true },
  education: { label: '学历', visible: true },
  workYears: { label: '工作年限', visible: false },
  channel: { label: '来源渠道', visible: true },
  expectedSalary: { label: '期望薪资', visible: false },
  interviewTime: { label: '面试时间', visible: true },
  interviewResult: { label: '面试结果', visible: true },
  status: { label: '状态', visible: true }
})

const data = reactive({
  form: {},
  queryParams: {
    pageNum: 1, pageSize: 10,
    candidateCode: undefined, candidateName: undefined, postName: undefined, phone: undefined,
    education: undefined, channel: undefined, interviewResult: undefined, status: undefined, params: {}
  },
  rules: {
    candidateName: [{ required: true, message: '候选人姓名不能为空', trigger: 'change' }]
  }
})
const { queryParams, form, rules } = toRefs(data)

const activeFilterCount = computed(() => {
  let count = 0
  if (queryParams.value.candidateName) count++
  if (queryParams.value.postName) count++
  if (queryParams.value.channel) count++
  if (queryParams.value.status) count++
  if (queryParams.value.candidateCode) count++
  if (queryParams.value.phone) count++
  if (queryParams.value.education) count++
  if (queryParams.value.interviewResult) count++
  return count
})

function getList() {
  loading.value = true
  listHrRecruitCandidate(queryParams.value).then(response => {
    candidateList.value = response.rows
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
    candidateCode: undefined, candidateName: undefined, postName: undefined, phone: undefined,
    education: undefined, channel: undefined, interviewResult: undefined, status: undefined, params: {}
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
  listHrRecruitCandidate(query).then(res => {
    const counts = { all: 0, '0': 0, '1': 0, '2': 0, '3': 0, '4': 0, '5': 0 }
    const rows = res.rows || []
    rows.forEach(r => { if (counts[r.status] !== undefined) counts[r.status]++ })
    counts.all = rows.length
    statusCounts.value = counts
  }).catch(() => {})
}

function statusTabClass(value) { return { '0': 'tab-blue', '1': 'tab-amber', '2': 'tab-green', '3': 'tab-green', '4': 'tab-red', '5': 'tab-gray' }[value] || '' }
function statusBadgeClass(value) { return { '0': 'blue', '1': 'amber', '2': 'green', '3': 'green', '4': 'red', '5': 'gray' }[value] || 'gray' }
function dictLabel(options, v) {
  if (v === undefined || v === null || v === '') return '-'
  const d = (options || []).find(o => String(o.value) === String(v))
  return d ? d.label : String(v)
}

function handleSelectionChange(selection) {
  ids.value = selection.map(item => item.candidateId)
  single.value = selection.length !== 1
  multiple.value = !selection.length
}

function reset() {
  form.value = {
    candidateId: undefined, candidateCode: undefined, candidateName: undefined, postName: undefined,
    phone: undefined, email: undefined, education: '2', workYears: undefined, channel: '1',
    expectedSalary: undefined, interviewTime: undefined, interviewResult: '0',
    status: '0', attachment: undefined, remark: undefined
  }
  proxy.resetForm('candidateRef')
}

function handleAdd() {
  reset()
  open.value = true
  title.value = '新增候选人'
}

function handleUpdate(row) {
  reset()
  const candidateId = row.candidateId || ids.value[0]
  getHrRecruitCandidate(candidateId).then(response => {
    form.value = response.data
    open.value = true
    title.value = '修改候选人'
  })
}

function handleView(row) {
  getHrRecruitCandidate(row.candidateId).then(response => {
    viewData.value = response.data || {}
    viewOpen.value = true
  })
}

function submitForm() {
  proxy.$refs['candidateRef'].validate(valid => {
    if (!valid) return
    if (form.value.candidateId) {
      updateHrRecruitCandidate(form.value).then(() => {
        proxy.$modal.msgSuccess('修改成功')
        open.value = false
        getList()
      })
    } else {
      addHrRecruitCandidate(form.value).then(() => {
        proxy.$modal.msgSuccess('新增成功')
        open.value = false
        getList()
      })
    }
  })
}

function handleDelete(row) {
  const candidateIds = row.candidateId ? [row.candidateId] : ids.value
  proxy.$modal.confirm('是否确认删除选中的候选人记录？').then(() => {
    return delHrRecruitCandidate(candidateIds.join(','))
  }).then(() => {
    getList()
    proxy.$modal.msgSuccess('删除成功')
  }).catch(() => {})
}

function handleExport() {
  const params = { ...queryParams.value }
  proxy.download('hr/recruit/candidate/export', params, `候选人台账_${new Date().getTime()}.xlsx`)
}

getList()
</script>
