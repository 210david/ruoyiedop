<template>
  <div class="app-container oa-list-page oa-meeting-page">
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
          <label>会议主题</label>
          <div class="control">
            <el-input v-model="queryParams.title" placeholder="请输入会议主题" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <label>会议类型</label>
          <div class="control">
            <el-select v-model="queryParams.meetingType" placeholder="全部" clearable @change="handleQuery">
              <el-option v-for="d in meetingTypeOptions" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field">
          <label>状态</label>
          <div class="control">
            <el-select v-model="queryParams.status" placeholder="全部" clearable @change="handleQuery">
              <el-option v-for="d in meetingStatusOptions" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>会议室</label>
          <div class="control">
            <el-input v-model="queryParams.meetingRoom" placeholder="请输入会议室" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>主持人</label>
          <div class="control">
            <el-input v-model="queryParams.hostName" placeholder="请输入主持人" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>参会人员</label>
          <div class="control">
            <el-input v-model="queryParams.attendees" placeholder="请输入参会人员" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>会议日期</label>
          <div class="control">
            <el-date-picker v-model="startRange" type="daterange" range-separator="-" start-placeholder="开始日期" end-placeholder="结束日期" value-format="YYYY-MM-DD" style="width: 100%" />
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
          <button v-for="s in meetingStatusOptions" :key="s.value"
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
          <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['oa:meeting:add']">新增</el-button>
          <el-button type="success" plain icon="Edit" :disabled="single" @click="handleUpdate" v-hasPermi="['oa:meeting:edit']">修改</el-button>
          <el-button type="danger" plain icon="Delete" :disabled="multiple" @click="handleDelete" v-hasPermi="['oa:meeting:remove']">删除</el-button>
          <div class="toolbar-divider"></div>
          <el-button type="warning" plain icon="Download" @click="handleExport" v-hasPermi="['oa:meeting:export']">导出</el-button>
          <el-button type="info" plain icon="Upload" @click="handleImport" v-hasPermi="['oa:meeting:import']">导入</el-button>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="oa_meeting_index"></right-toolbar>
        </div>
      </div>
      <div class="table-wrap">
        <el-table ref="tableRef" v-loading="loading" :data="meetingList" @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd" border class="app-table">
          <el-table-column type="selection" width="55" align="center" />
          <el-table-column label="序号" type="index" width="55" align="center" />
          <el-table-column label="会议主题" prop="title" key="title" align="left" :min-width="colWidth('title', 200)" show-overflow-tooltip resizable v-if="columns.title.visible" />
          <el-table-column label="会议类型" prop="meetingType" key="meetingType" align="center" :width="colWidth('meetingType', 110)" resizable v-if="columns.meetingType.visible">
            <template #default="scope"><dict-tag :options="meetingTypeOptions" :value="scope.row.meetingType" /></template>
          </el-table-column>
          <el-table-column label="会议室" prop="meetingRoom" key="meetingRoom" align="center" :width="colWidth('meetingRoom', 110)" resizable v-if="columns.meetingRoom.visible" />
          <el-table-column label="主持人" prop="hostName" key="hostName" align="center" :width="colWidth('hostName', 100)" resizable v-if="columns.hostName.visible" />
          <el-table-column label="记录人" prop="recorder" key="recorder" align="center" :width="colWidth('recorder', 100)" resizable v-if="columns.recorder.visible" />
          <el-table-column label="开始时间" prop="startTime" key="startTime" align="center" :width="colWidth('startTime', 150)" resizable v-if="columns.startTime.visible" />
          <el-table-column label="结束时间" prop="endTime" key="endTime" align="center" :width="colWidth('endTime', 150)" resizable v-if="columns.endTime.visible" />
          <el-table-column label="参会人数" prop="attendeeCount" key="attendeeCount" align="center" :width="colWidth('attendeeCount', 90)" resizable v-if="columns.attendeeCount.visible" />
          <el-table-column label="状态" prop="status" key="status" align="center" :width="colWidth('status', 100)" resizable v-if="columns.status.visible">
            <template #default="scope">
              <span class="badge" :class="statusBadgeClass(scope.row.status)"><span class="dot"></span>{{ dictLabel(meetingStatusOptions, scope.row.status) }}</span>
            </template>
          </el-table-column>
          <el-table-column label="操作" :width="colWidth('操作', 190)" align="center" fixed="right" class-name="col-action" resizable>
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="primary" icon="View" @click="handleView(scope.row)" v-hasPermi="['oa:meeting:query']">详情</el-button>
                <el-button link type="primary" icon="Edit" @click="handleUpdate(scope.row)" v-hasPermi="['oa:meeting:edit']">修改</el-button>
                <el-button link type="danger" icon="Delete" @click="handleDelete(scope.row)" v-hasPermi="['oa:meeting:remove']">删除</el-button>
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
          <div class="rd-detail-header-icon"><svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="18" rx="2"/><line x1="16" y1="2" x2="16" y2="6"/><line x1="8" y1="2" x2="8" y2="6"/><line x1="3" y1="10" x2="21" y2="10"/></svg></div>
          <div class="rd-detail-header-main">
            <div class="rd-detail-header-title">{{ title }}</div>
          </div>
        </div>
      </template>
      <el-form ref="meetingRef" :model="form" :rules="rules" label-width="110px">
        <div class="rd-page">
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('e0')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="18" rx="2"/><line x1="16" y1="2" x2="16" y2="6"/><line x1="8" y1="2" x2="8" y2="6"/><line x1="3" y1="10" x2="21" y2="10"/></svg></span>基本信息</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.e0 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.e0">
              <el-row :gutter="20">
                <el-col :span="24">
                  <el-form-item label="会议主题" prop="title"><el-input v-model="form.title" placeholder="请输入会议主题" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="会议类型" prop="meetingType">
                    <el-select v-model="form.meetingType" placeholder="请选择会议类型" style="width: 100%">
                      <el-option v-for="d in meetingTypeOptions" :key="d.value" :label="d.label" :value="d.value" />
                    </el-select>
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="会议室" prop="meetingRoom"><el-input v-model="form.meetingRoom" placeholder="请输入会议室" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="开始时间" prop="startTime">
                    <el-date-picker v-model="form.startTime" type="datetime" value-format="YYYY-MM-DD HH:mm" placeholder="请选择开始时间" style="width: 100%" />
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="结束时间" prop="endTime">
                    <el-date-picker v-model="form.endTime" type="datetime" value-format="YYYY-MM-DD HH:mm" placeholder="请选择结束时间" style="width: 100%" />
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="主持人" prop="hostName">
                    <el-input v-model="form.hostName" placeholder="请输入或选择主持人">
                      <template #append>
                        <el-button icon="User" @click="openPicker('hostName')">选择</el-button>
                      </template>
                    </el-input>
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="记录人" prop="recorder">
                    <el-input v-model="form.recorder" placeholder="请输入或选择记录人">
                      <template #append>
                        <el-button icon="User" @click="openPicker('recorder')">选择</el-button>
                      </template>
                    </el-input>
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="参会人员" prop="attendees">
                    <el-input v-model="form.attendees" placeholder="请输入或选择参会人员">
                      <template #append>
                        <el-button icon="User" @click="openPicker('attendees')">选择</el-button>
                      </template>
                    </el-input>
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="参会人数" prop="attendeeCount"><el-input-number v-model="form.attendeeCount" :min="0" controls-position="right" style="width: 100%" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="状态" prop="status">
                    <el-select v-model="form.status" placeholder="请选择状态" style="width: 100%">
                      <el-option v-for="d in meetingStatusOptions" :key="d.value" :label="d.label" :value="d.value" />
                    </el-select>
                  </el-form-item>
                </el-col>
              </el-row>
            </div>
          </section>
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('e1')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 20h9"/><path d="M16.5 3.5a2.121 2.121 0 0 1 3 3L7 19l-4 1 1-4L16.5 3.5z"/></svg></span>议程与纪要</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.e1 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.e1">
              <el-form-item label="会议议程" prop="agenda">
                <el-input v-model="form.agenda" type="textarea" :rows="4" placeholder="请输入会议议程" />
              </el-form-item>
              <el-form-item label="会议纪要" prop="summary">
                <el-input v-model="form.summary" type="textarea" :rows="6" placeholder="会议结束后填写会议纪要" />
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
          <div class="rd-detail-header-icon"><svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="18" rx="2"/><line x1="16" y1="2" x2="16" y2="6"/><line x1="8" y1="2" x2="8" y2="6"/><line x1="3" y1="10" x2="21" y2="10"/></svg></div>
          <div class="rd-detail-header-main">
            <div class="rd-detail-header-title">会议详情</div>
            <div class="rd-detail-header-sub">{{ viewData.title || '' }}</div>
          </div>
        </div>
      </template>
      <div class="rd-page">
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('v0')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="18" rx="2"/><line x1="16" y1="2" x2="16" y2="6"/><line x1="8" y1="2" x2="8" y2="6"/><line x1="3" y1="10" x2="21" y2="10"/></svg></span>基本信息</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v0 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" style="display:block" v-show="!collapsedCards.v0">
            <div class="rd-grid">
              <div class="rd-item rd-item--full"><span class="rd-label">会议主题</span><div class="rd-value">{{ viewData.title || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">会议类型</span><div class="rd-value"><dict-tag :options="meetingTypeOptions" :value="viewData.meetingType" /></div></div>
              <div class="rd-item"><span class="rd-label">会议室</span><div class="rd-value">{{ viewData.meetingRoom || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">开始时间</span><div class="rd-value">{{ viewData.startTime || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">结束时间</span><div class="rd-value">{{ viewData.endTime || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">主持人</span><div class="rd-value">{{ viewData.hostName || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">记录人</span><div class="rd-value">{{ viewData.recorder || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">参会人员</span><div class="rd-value">{{ viewData.attendees || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">参会人数</span><div class="rd-value">{{ viewData.attendeeCount ?? '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">状态</span><div class="rd-value"><dict-tag :options="meetingStatusOptions" :value="viewData.status" /></div></div>
            </div>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('v1')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 20h9"/><path d="M16.5 3.5a2.121 2.121 0 0 1 3 3L7 19l-4 1 1-4L16.5 3.5z"/></svg></span>议程与纪要</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v1 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" style="display:block" v-show="!collapsedCards.v1">
            <div class="rd-item rd-item--full"><span class="rd-label">会议议程</span><div class="rd-value">{{ viewData.agenda || '-' }}</div></div>
            <div class="rd-item rd-item--full"><span class="rd-label">会议纪要</span><div class="rd-value">{{ viewData.summary || '-' }}</div></div>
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
    <el-dialog v-model="showStatusHelp" title="会议管理业务操作说明" width="780px" append-to-body>
      <div class="oa-status-help-content">
        <h4>一、功能说明</h4>
        <div class="help-card help-card-primary">
          <div class="help-card-body help-card-title">会议全流程记录</div>
          <div class="help-card-body">
            统一登记公司各类会议的时间、地点、人员与纪要，形成可追溯的会议档案。
          </div>
        </div>
        <h4>二、状态说明</h4>
        <div class="help-status-list">
          <div class="help-status-item">
            <span class="badge blue"><span class="dot"></span>待开始</span>
            <p>会议已登记但尚未召开。</p>
          </div>
          <div class="help-status-item">
            <span class="badge amber"><span class="dot"></span>进行中</span>
            <p>会议正在召开。</p>
          </div>
          <div class="help-status-item">
            <span class="badge green"><span class="dot"></span>已结束</span>
            <p>会议结束，纪要应已归档。</p>
          </div>
          <div class="help-status-item">
            <span class="badge red"><span class="dot"></span>已取消</span>
            <p>会议取消，保留取消记录。</p>
          </div>
        </div>
        <h4>三、常见操作</h4>
        <ul class="help-tips">
          <li><strong>新增：</strong>登记会议主题、类型、时间、人员；结束时间不能早于开始时间。</li>
          <li><strong>纪要归档：</strong>会议结束后在“议程与纪要”区补填会议纪要并上传附件。</li>
          <li><strong>导入 / 导出：</strong>批量维护会议记录，按会议主题识别重复数据。</li>
          <li><strong>删除：</strong>仅删除台账数据。</li>
        </ul>
      </div>
      <template #footer>
        <el-button type="primary" @click="showStatusHelp = false">我知道了</el-button>
      </template>
    </el-dialog>

    <!-- 人员选择弹框（主持人/记录人/参会人员） -->
    <user-picker ref="userPickerRef" :title="pickerTitle" :multiple="pickerMultiple" @confirm="onUserPickerConfirm" />

    <!-- 导入 -->
    <ExcelImportDialog
      ref="importRef"
      title="会议记录导入"
      action="/oa/meeting/importData"
      template-action="/oa/meeting/importTemplate"
      template-file-name="会议记录导入模板.xlsx"
      update-support-label="如果已存在相同主题的会议，则更新该会议数据"
      :column-labels="{ title: '会议主题', meetingType: '会议类型', meetingRoom: '会议室', hostName: '主持人', recorder: '记录人', attendees: '参会人员', attendeeCount: '参会人数', startTime: '开始时间', endTime: '结束时间', status: '状态', result: '导入结果', errorReason: '失败原因' }"
      :tips="['会议主题为必填项，并用于识别重复数据', '会议类型/状态请填写字典值（如：状态 0=待开始）', '开始/结束时间格式：2026-11-25 14:00；结束时间不能早于开始时间']"
      @success="getList"
    />
  </div>
</template>

<script setup name="OaMeeting">
import { listOaMeeting, getOaMeeting, addOaMeeting, updateOaMeeting, delOaMeeting } from '@/api/oa/meeting'
import { useDetailCard } from '@/composables/useDetailCard'
import { useColumnResize } from '@/composables/useColumnResize'
import ExcelImportDialog from '@/components/ExcelImportDialog'
import UserPicker from '@/components/UserPicker/index.vue'
import { QuestionFilled } from '@element-plus/icons-vue'

const { proxy } = getCurrentInstance()
const { collapsedCards, toggleCard } = useDetailCard(['e0', 'e1', 'e2', 'v0', 'v1', 'v2'])
const {  colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('oa_meeting_index')
const { oa_meeting_type: meetingTypeOptions, oa_meeting_status: meetingStatusOptions } = proxy.useDict('oa_meeting_type', 'oa_meeting_status')

const importRef = ref()
const meetingList = ref([])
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
const startRange = ref([])
const activeStatusTab = ref('all')
const statusCounts = ref({ all: 0, '0': 0, '1': 0, '2': 0, '3': 0 })

const columns = ref({
  title: { label: '会议主题', visible: true },
  meetingType: { label: '会议类型', visible: true },
  meetingRoom: { label: '会议室', visible: true },
  hostName: { label: '主持人', visible: true },
  recorder: { label: '记录人', visible: false },
  startTime: { label: '开始时间', visible: true },
  endTime: { label: '结束时间', visible: true },
  attendeeCount: { label: '参会人数', visible: true },
  status: { label: '状态', visible: true }
})

const data = reactive({
  form: {},
  queryParams: {
    pageNum: 1, pageSize: 10,
    title: undefined, meetingType: undefined, meetingRoom: undefined,
    hostName: undefined, recorder: undefined, attendees: undefined, status: undefined, params: {}
  },
  rules: {
    title: [{ required: true, message: '会议主题不能为空', trigger: 'change' }]
  }
})
const { queryParams, form, rules } = toRefs(data)

const activeFilterCount = computed(() => {
  let count = 0
  if (queryParams.value.title) count++
  if (queryParams.value.meetingType) count++
  if (queryParams.value.status) count++
  if (queryParams.value.meetingRoom) count++
  if (queryParams.value.hostName) count++
  if (queryParams.value.attendees) count++
  if (startRange.value && startRange.value.length === 2) count++
  return count
})

function getList() {
  loading.value = true
  listOaMeeting(queryParams.value).then(response => {
    meetingList.value = response.rows
    total.value = response.total
    loading.value = false
    applySavedWidths()
    loadStatusCounts()
  })
}

function handleQuery() {
  showAdvanced.value = false
  proxy.addDateRange(queryParams.value, startRange.value, 'StartTime')
  queryParams.value.pageNum = 1
  getList()
}

function resetQuery() {
  queryParams.value = {
    pageNum: 1, pageSize: queryParams.value.pageSize,
    title: undefined, meetingType: undefined, meetingRoom: undefined,
    hostName: undefined, recorder: undefined, attendees: undefined, status: undefined, params: {}
  }
  startRange.value = []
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
  listOaMeeting(query).then(res => {
    const counts = { all: 0, '0': 0, '1': 0, '2': 0, '3': 0 }
    const rows = res.rows || []
    rows.forEach(r => { if (counts[r.status] !== undefined) counts[r.status]++ })
    counts.all = rows.length
    statusCounts.value = counts
  }).catch(() => {})
}

function statusTabClass(value) { return { '0': 'tab-blue', '1': 'tab-amber', '2': 'tab-green', '3': 'tab-red' }[value] || '' }
function statusBadgeClass(value) { return { '0': 'blue', '1': 'amber', '2': 'green', '3': 'red' }[value] || 'gray' }
function dictLabel(options, v) {
  if (v === undefined || v === null || v === '') return '-'
  const d = (options || []).find(o => String(o.value) === String(v))
  return d ? d.label : String(v)
}

function handleSelectionChange(selection) {
  ids.value = selection.map(item => item.meetingId)
  single.value = selection.length !== 1
  multiple.value = !selection.length
}

function reset() {
  form.value = {
    meetingId: undefined, title: undefined, meetingType: '0', meetingRoom: undefined,
    hostName: undefined, recorder: undefined, attendees: undefined, attendeeCount: 0,
    startTime: undefined, endTime: undefined, agenda: undefined, summary: undefined,
    status: '0', attachment: undefined, remark: undefined
  }
  proxy.resetForm('meetingRef')
}

/** ===== 人员选择（可输入 + 弹框选择）===== */
const userPickerRef = ref()
const pickerField = ref('')
const pickerTitle = ref('选择人员')
const pickerMultiple = ref(false)

function openPicker(field) {
  pickerField.value = field
  if (field === 'hostName') {
    pickerTitle.value = '选择主持人'
    pickerMultiple.value = false
    userPickerRef.value.open(undefined)
  } else if (field === 'recorder') {
    pickerTitle.value = '选择记录人'
    pickerMultiple.value = false
    userPickerRef.value.open(undefined)
  } else {
    pickerTitle.value = '选择参会人员'
    pickerMultiple.value = true
    // 按现有姓名串回显（仅能匹配当前列表中的人）
    userPickerRef.value.open(undefined)
  }
}

function onUserPickerConfirm(payload) {
  const field = pickerField.value
  if (!field) return
  if (field === 'attendees') {
    const users = Array.isArray(payload) ? payload : [payload]
    const names = users.map(u => u.nickName).join('、')
    form.value.attendees = form.value.attendees
      ? form.value.attendees + '、' + names
      : names
    // 自动同步参会人数
    const count = form.value.attendees.split(/[、,，]/).map(s => s.trim()).filter(Boolean).length
    if (count > 0) form.value.attendeeCount = count
  } else {
    const user = Array.isArray(payload) ? payload[0] : payload
    form.value[field] = user.nickName
  }
  pickerField.value = ''
}

function handleAdd() {
  reset()
  open.value = true
  title.value = '新增会议'
}

function handleUpdate(row) {
  reset()
  const meetingId = row.meetingId || ids.value[0]
  getOaMeeting(meetingId).then(response => {
    form.value = response.data
    open.value = true
    title.value = '修改会议'
  })
}

function handleView(row) {
  getOaMeeting(row.meetingId).then(response => {
    viewData.value = response.data || {}
    viewOpen.value = true
  })
}

function submitForm() {
  proxy.$refs['meetingRef'].validate(valid => {
    if (!valid) return
    if (form.value.startTime && form.value.endTime && form.value.endTime < form.value.startTime) {
      proxy.$modal.msgError('结束时间不能早于开始时间')
      return
    }
    if (form.value.meetingId) {
      updateOaMeeting(form.value).then(() => {
        proxy.$modal.msgSuccess('修改成功')
        open.value = false
        getList()
      })
    } else {
      addOaMeeting(form.value).then(() => {
        proxy.$modal.msgSuccess('新增成功')
        open.value = false
        getList()
      })
    }
  })
}

function handleDelete(row) {
  const meetingIds = row.meetingId ? [row.meetingId] : ids.value
  proxy.$modal.confirm('是否确认删除选中的会议记录？').then(() => {
    return delOaMeeting(meetingIds.join(','))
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
  proxy.addDateRange(params, startRange.value, 'StartTime')
  proxy.download('oa/meeting/export', params, `会议记录_${new Date().getTime()}.xlsx`)
}

getList()
</script>
