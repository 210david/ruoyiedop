<template>
  <div class="app-container oa-list-page hr-recruit-demand-page">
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
          <label>岗位名称</label>
          <div class="control">
            <el-input v-model="queryParams.postName" placeholder="请输入岗位名称" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <label>招聘部门</label>
          <div class="control">
            <el-input v-model="queryParams.deptName" placeholder="请输入招聘部门" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
        <div class="field">
          <label>岗位类型</label>
          <div class="control">
            <el-select v-model="queryParams.postType" placeholder="全部" clearable @change="handleQuery">
              <el-option v-for="d in postTypeOptions" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field">
          <label>状态</label>
          <div class="control">
            <el-select v-model="queryParams.status" placeholder="全部" clearable @change="handleQuery">
              <el-option v-for="d in demandStatusOptions" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>需求编号</label>
          <div class="control">
            <el-input v-model="queryParams.demandCode" placeholder="请输入需求编号" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>工作地点</label>
          <div class="control">
            <el-input v-model="queryParams.workPlace" placeholder="请输入工作地点" clearable @keyup.enter="handleQuery" />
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
          <button v-for="s in demandStatusOptions" :key="s.value"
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
          <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['hr:recruit:demand:add']">新增</el-button>
          <el-button type="success" plain icon="Edit" :disabled="single" @click="handleUpdate" v-hasPermi="['hr:recruit:demand:edit']">修改</el-button>
          <el-button type="danger" plain icon="Delete" :disabled="multiple" @click="handleDelete" v-hasPermi="['hr:recruit:demand:remove']">删除</el-button>
          <div class="toolbar-divider"></div>
          <el-button type="warning" plain icon="Download" @click="handleExport" v-hasPermi="['hr:recruit:demand:export']">导出</el-button>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="hr_recruit_demand_index"></right-toolbar>
        </div>
      </div>
      <div class="table-wrap">
        <el-table ref="tableRef" v-loading="loading" :data="demandList" @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd" border class="app-table">
          <el-table-column type="selection" width="55" align="center" />
          <el-table-column label="序号" type="index" width="55" align="center" />
          <el-table-column label="需求编号" prop="demandCode" key="demandCode" align="center" :width="colWidth('demandCode', 120)" resizable v-if="columns.demandCode.visible" />
          <el-table-column label="岗位名称" prop="postName" key="postName" align="left" :min-width="colWidth('postName', 160)" show-overflow-tooltip resizable v-if="columns.postName.visible" />
          <el-table-column label="招聘部门" prop="deptName" key="deptName" align="center" :min-width="colWidth('deptName', 110)" show-overflow-tooltip resizable v-if="columns.deptName.visible" />
          <el-table-column label="招聘人数" prop="headcount" key="headcount" align="center" :width="colWidth('headcount', 90)" resizable v-if="columns.headcount.visible" />
          <el-table-column label="岗位类型" prop="postType" key="postType" align="center" :width="colWidth('postType', 100)" resizable v-if="columns.postType.visible">
            <template #default="scope"><dict-tag :options="postTypeOptions" :value="scope.row.postType" /></template>
          </el-table-column>
          <el-table-column label="薪资范围" prop="salaryRange" key="salaryRange" align="center" :min-width="colWidth('salaryRange', 110)" show-overflow-tooltip resizable v-if="columns.salaryRange.visible" />
          <el-table-column label="工作地点" prop="workPlace" key="workPlace" align="center" :min-width="colWidth('workPlace', 110)" show-overflow-tooltip resizable v-if="columns.workPlace.visible" />
          <el-table-column label="发布日期" prop="publishDate" key="publishDate" align="center" :width="colWidth('publishDate', 110)" resizable v-if="columns.publishDate.visible" />
          <el-table-column label="截止日期" prop="deadline" key="deadline" align="center" :width="colWidth('deadline', 110)" resizable v-if="columns.deadline.visible" />
          <el-table-column label="状态" prop="status" key="status" align="center" :width="colWidth('status', 100)" resizable v-if="columns.status.visible">
            <template #default="scope">
              <span class="badge" :class="statusBadgeClass(scope.row.status)"><span class="dot"></span>{{ dictLabel(demandStatusOptions, scope.row.status) }}</span>
            </template>
          </el-table-column>
          <el-table-column label="操作" :width="colWidth('操作', 190)" align="center" fixed="right" class-name="col-action" resizable>
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="primary" icon="View" @click="handleView(scope.row)" v-hasPermi="['hr:recruit:demand:query']">详情</el-button>
                <el-button link type="primary" icon="Edit" @click="handleUpdate(scope.row)" v-hasPermi="['hr:recruit:demand:edit']">修改</el-button>
                <el-button link type="danger" icon="Delete" @click="handleDelete(scope.row)" v-hasPermi="['hr:recruit:demand:remove']">删除</el-button>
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
          <div class="rd-detail-header-icon"><svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="7" width="20" height="14" rx="2"/><path d="M16 21V5a2 2 0 0 0-2-2h-4a2 2 0 0 0-2 2v16"/></svg></div>
          <div class="rd-detail-header-main">
            <div class="rd-detail-header-title">{{ title }}</div>
          </div>
        </div>
      </template>
      <el-form ref="demandRef" :model="form" :rules="rules" label-width="110px">
        <div class="rd-page">
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('e0')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="7" width="20" height="14" rx="2"/><path d="M16 21V5a2 2 0 0 0-2-2h-4a2 2 0 0 0-2 2v16"/></svg></span>岗位信息</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.e0 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.e0">
              <el-row :gutter="20">
                <el-col :span="12">
                  <el-form-item label="岗位名称" prop="postName"><el-input v-model="form.postName" placeholder="请输入岗位名称" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="招聘部门" prop="deptName"><el-input v-model="form.deptName" placeholder="请输入招聘部门" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="招聘人数" prop="headcount"><el-input-number v-model="form.headcount" :min="1" controls-position="right" style="width: 100%" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="岗位类型" prop="postType">
                    <el-select v-model="form.postType" placeholder="请选择岗位类型" style="width: 100%">
                      <el-option v-for="d in postTypeOptions" :key="d.value" :label="d.label" :value="d.value" />
                    </el-select>
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="薪资范围" prop="salaryRange"><el-input v-model="form.salaryRange" placeholder="如：6000-8000元/月" /></el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="工作地点" prop="workPlace"><el-input v-model="form.workPlace" placeholder="请输入工作地点" /></el-form-item>
                </el-col>
              </el-row>
            </div>
          </section>
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('e1')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="12" y1="8" x2="12" y2="12"/><line x1="12" y1="16" x2="12.01" y2="16"/></svg></span>发布与要求</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.e1 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.e1">
              <el-row :gutter="20">
                <el-col :span="12">
                  <el-form-item label="发布日期" prop="publishDate">
                    <el-date-picker v-model="form.publishDate" type="date" value-format="YYYY-MM-DD" placeholder="请选择发布日期" style="width: 100%" />
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="截止日期" prop="deadline">
                    <el-date-picker v-model="form.deadline" type="date" value-format="YYYY-MM-DD" placeholder="请选择截止日期" style="width: 100%" />
                  </el-form-item>
                </el-col>
                <el-col :span="24">
                  <el-form-item label="任职要求" prop="requirement">
                    <el-input v-model="form.requirement" type="textarea" :rows="4" placeholder="学历、专业、经验、技能等任职要求" />
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="状态" prop="status">
                    <el-select v-model="form.status" placeholder="请选择状态" style="width: 100%">
                      <el-option v-for="d in demandStatusOptions" :key="d.value" :label="d.label" :value="d.value" />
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
          <div class="rd-detail-header-icon"><svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="7" width="20" height="14" rx="2"/><path d="M16 21V5a2 2 0 0 0-2-2h-4a2 2 0 0 0-2 2v16"/></svg></div>
          <div class="rd-detail-header-main">
            <div class="rd-detail-header-title">招聘需求详情</div>
            <div class="rd-detail-header-sub">{{ viewData.postName || '' }}</div>
          </div>
        </div>
      </template>
      <div class="rd-page">
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('v0')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="7" width="20" height="14" rx="2"/><path d="M16 21V5a2 2 0 0 0-2-2h-4a2 2 0 0 0-2 2v16"/></svg></span>岗位信息</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v0 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" style="display:block" v-show="!collapsedCards.v0">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">需求编号</span><div class="rd-value">{{ viewData.demandCode || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">岗位名称</span><div class="rd-value">{{ viewData.postName || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">招聘部门</span><div class="rd-value">{{ viewData.deptName || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">招聘人数</span><div class="rd-value">{{ viewData.headcount ?? '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">岗位类型</span><div class="rd-value"><dict-tag :options="postTypeOptions" :value="viewData.postType" /></div></div>
              <div class="rd-item"><span class="rd-label">薪资范围</span><div class="rd-value">{{ viewData.salaryRange || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">工作地点</span><div class="rd-value">{{ viewData.workPlace || '-' }}</div></div>
            </div>
          </div>
        </section>
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('v1')">
            <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="12" y1="8" x2="12" y2="12"/><line x1="12" y1="16" x2="12.01" y2="16"/></svg></span>发布与要求</div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.v1 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
          </div>
          <div class="rd-card-body" style="display:block" v-show="!collapsedCards.v1">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">发布日期</span><div class="rd-value">{{ viewData.publishDate || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">截止日期</span><div class="rd-value">{{ viewData.deadline || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">状态</span><div class="rd-value"><dict-tag :options="demandStatusOptions" :value="viewData.status" /></div></div>
              <div class="rd-item rd-item--full"><span class="rd-label">任职要求</span><div class="rd-value">{{ viewData.requirement || '-' }}</div></div>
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
            <div class="rd-item rd-item--full"><span class="rd-label">备注</span><div class="rd-value">{{ viewData.remark || '-' }}</div></div>
          </div>
        </section>
      </div>
      <template #footer>
        <el-button @click="viewOpen = false">关 闭</el-button>
      </template>
    </el-dialog>

    <!-- 业务操作说明 -->
    <el-dialog v-model="showStatusHelp" title="招聘需求业务操作说明" width="780px" append-to-body>
      <div class="oa-status-help-content">
        <h4>一、功能说明</h4>
        <div class="help-card help-card-primary">
          <div class="help-card-title">用人需求统一登记与跟踪</div>
          <div class="help-card-body">
            用人部门提出招聘需求后统一登记，维护岗位、人数、薪资范围与任职要求，招聘到岗或需求取消后及时更新状态。
          </div>
        </div>
        <h4>二、状态说明</h4>
        <div class="help-status-list">
          <div class="help-status-item">
            <span class="badge green"><span class="dot"></span>招聘中</span>
            <p>需求生效中，可正常推荐候选人应聘。</p>
          </div>
          <div class="help-status-item">
            <span class="badge blue"><span class="dot"></span>已满员</span>
            <p>招聘岗位已全部到岗，需求完成。</p>
          </div>
          <div class="help-status-item">
            <span class="badge gray"><span class="dot"></span>已关闭</span>
            <p>需求取消或过期关闭，不再招聘。</p>
          </div>
        </div>
        <h4>三、常见操作</h4>
        <ul class="help-tips">
          <li><strong>新增 / 修改：</strong>维护岗位、人数、薪资范围、任职要求与发布/截止日期。</li>
          <li><strong>编号：</strong>需求编号留空时系统按编码规则自动生成。</li>
          <li><strong>导出：</strong>导出招聘需求台账。</li>
          <li><strong>删除：</strong>仅删除台账数据，已产生候选人记录的需求建议先关闭。</li>
        </ul>
      </div>
      <template #footer>
        <el-button type="primary" @click="showStatusHelp = false">我知道了</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup name="HrRecruitDemand">
import { listHrRecruitDemand, getHrRecruitDemand, addHrRecruitDemand, updateHrRecruitDemand, delHrRecruitDemand } from '@/api/hr/recruitDemand'
import { useDetailCard } from '@/composables/useDetailCard'
import { useColumnResize } from '@/composables/useColumnResize'
import { QuestionFilled } from '@element-plus/icons-vue'

const { proxy } = getCurrentInstance()
const { collapsedCards, toggleCard } = useDetailCard(['e0', 'e1', 'e2', 'v0', 'v1', 'v2'])
const {  colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('hr_recruit_demand_index')
const { hr_recruit_post_type: postTypeOptions, hr_recruit_demand_status: demandStatusOptions } = proxy.useDict('hr_recruit_post_type', 'hr_recruit_demand_status')

const demandList = ref([])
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
  demandCode: { label: '需求编号', visible: true },
  postName: { label: '岗位名称', visible: true },
  deptName: { label: '招聘部门', visible: true },
  headcount: { label: '招聘人数', visible: true },
  postType: { label: '岗位类型', visible: true },
  salaryRange: { label: '薪资范围', visible: true },
  workPlace: { label: '工作地点', visible: false },
  publishDate: { label: '发布日期', visible: true },
  deadline: { label: '截止日期', visible: false },
  status: { label: '状态', visible: true }
})

const data = reactive({
  form: {},
  queryParams: {
    pageNum: 1, pageSize: 10,
    demandCode: undefined, postName: undefined, deptName: undefined, postType: undefined,
    workPlace: undefined, status: undefined, params: {}
  },
  rules: {
    postName: [{ required: true, message: '岗位名称不能为空', trigger: 'change' }],
    headcount: [{ required: true, message: '招聘人数不能为空', trigger: 'change' }]
  }
})
const { queryParams, form, rules } = toRefs(data)

const activeFilterCount = computed(() => {
  let count = 0
  if (queryParams.value.postName) count++
  if (queryParams.value.deptName) count++
  if (queryParams.value.postType) count++
  if (queryParams.value.status) count++
  if (queryParams.value.demandCode) count++
  if (queryParams.value.workPlace) count++
  return count
})

function getList() {
  loading.value = true
  listHrRecruitDemand(queryParams.value).then(response => {
    demandList.value = response.rows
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
    demandCode: undefined, postName: undefined, deptName: undefined, postType: undefined,
    workPlace: undefined, status: undefined, params: {}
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
  listHrRecruitDemand(query).then(res => {
    const counts = { all: 0, '0': 0, '1': 0, '2': 0 }
    const rows = res.rows || []
    rows.forEach(r => { if (counts[r.status] !== undefined) counts[r.status]++ })
    counts.all = rows.length
    statusCounts.value = counts
  }).catch(() => {})
}

function statusTabClass(value) { return { '0': 'tab-green', '1': 'tab-blue', '2': 'tab-red' }[value] || '' }
function statusBadgeClass(value) { return { '0': 'green', '1': 'blue', '2': 'gray' }[value] || 'gray' }
function dictLabel(options, v) {
  if (v === undefined || v === null || v === '') return '-'
  const d = (options || []).find(o => String(o.value) === String(v))
  return d ? d.label : String(v)
}

function handleSelectionChange(selection) {
  ids.value = selection.map(item => item.demandId)
  single.value = selection.length !== 1
  multiple.value = !selection.length
}

function reset() {
  form.value = {
    demandId: undefined, demandCode: undefined, postName: undefined, deptName: undefined,
    headcount: 1, postType: '0', salaryRange: undefined, workPlace: undefined,
    requirement: undefined, publishDate: undefined, deadline: undefined,
    status: '0', attachment: undefined, remark: undefined
  }
  proxy.resetForm('demandRef')
}

function handleAdd() {
  reset()
  open.value = true
  title.value = '新增招聘需求'
}

function handleUpdate(row) {
  reset()
  const demandId = row.demandId || ids.value[0]
  getHrRecruitDemand(demandId).then(response => {
    form.value = response.data
    open.value = true
    title.value = '修改招聘需求'
  })
}

function handleView(row) {
  getHrRecruitDemand(row.demandId).then(response => {
    viewData.value = response.data || {}
    viewOpen.value = true
  })
}

function submitForm() {
  proxy.$refs['demandRef'].validate(valid => {
    if (!valid) return
    if (form.value.demandId) {
      updateHrRecruitDemand(form.value).then(() => {
        proxy.$modal.msgSuccess('修改成功')
        open.value = false
        getList()
      })
    } else {
      addHrRecruitDemand(form.value).then(() => {
        proxy.$modal.msgSuccess('新增成功')
        open.value = false
        getList()
      })
    }
  })
}

function handleDelete(row) {
  const demandIds = row.demandId ? [row.demandId] : ids.value
  proxy.$modal.confirm('是否确认删除选中的招聘需求记录？').then(() => {
    return delHrRecruitDemand(demandIds.join(','))
  }).then(() => {
    getList()
    proxy.$modal.msgSuccess('删除成功')
  }).catch(() => {})
}

function handleExport() {
  const params = { ...queryParams.value }
  proxy.download('hr/recruit/demand/export', params, `招聘需求_${new Date().getTime()}.xlsx`)
}

getList()
</script>
