<template>
  <div class="app-container mk-list-page">
    <!-- ===== Filter Card ===== -->
    <div class="surface filter-card" v-show="showSearch">
      <div class="filter-head">
        <div class="filter-title"><span class="glyph"></span> 筛选条件</div>
      </div>
      <div class="filter-bar">
        <div class="field">
          <label>模板编码</label>
          <div class="control">
            <el-input v-model="queryParams.templateCode" placeholder="请输入" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <label>模板名称</label>
          <div class="control">
            <el-input v-model="queryParams.templateName" placeholder="请输入" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <label>打印语言</label>
          <div class="control is-select">
            <el-select v-model="queryParams.printerLang" placeholder="全部" clearable @change="handleQuery">
              <template #prefix><el-icon><Filter /></el-icon></template>
              <el-option label="TSPL" value="TSPL" />
              <el-option label="ZPL" value="ZPL" />
            </el-select>
          </div>
        </div>
        <div class="field">
          <label>状态</label>
          <div class="control is-select">
            <el-select v-model="queryParams.status" placeholder="全部" clearable @change="handleQuery">
              <template #prefix><el-icon><Filter /></el-icon></template>
              <el-option label="正常" value="0" />
              <el-option label="停用" value="1" />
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

    <!-- ===== 列表 ===== -->
    <div class="surface">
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
          <button type="button" class="btn-soft is-primary" @click="handleAdd" v-hasPermi="['mms:labelTemplate:add']">
            <el-icon><Plus /></el-icon> 新增
          </button>
          <button type="button" class="btn-soft is-outline" :disabled="single" @click="handleUpdate" v-hasPermi="['mms:labelTemplate:edit']">
            <el-icon><Edit /></el-icon> 修改
          </button>
          <button type="button" class="btn-soft is-danger-outline" :disabled="multiple" @click="handleDelete" v-hasPermi="['mms:labelTemplate:remove']">
            <el-icon><Delete /></el-icon> 删除
          </button>
          <div class="toolbar-divider"></div>
          <el-button type="warning" plain icon="Download" @click="handleExport" v-hasPermi="['mms:labelTemplate:export']">导出</el-button>
        </div>
        <div class="right"><right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="mms_labelTemplate_columns" /></div>
      </div>

      <!-- Table -->
      <div class="table-wrap">
        <el-table ref="tableRef" v-loading="loading" :data="templateList" border class="app-table" @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd">
          <el-table-column type="selection" width="55" align="center" />
          <el-table-column type="index" label="序号" key="序号" :width="colWidth('序号', 85)" align="center" fixed="left" resizable :index="indexMethod" />
          <el-table-column v-if="columns.templateCode.visible" label="模板编码" prop="templateCode" key="templateCode" :width="colWidth('templateCode', 140)" resizable show-overflow-tooltip><template #default="scope"><span class="col-mono">{{ scope.row.templateCode }}</span></template></el-table-column>
          <el-table-column v-if="columns.templateName.visible" label="模板名称" prop="templateName" key="templateName" :width="colWidth('templateName', 180)" resizable show-overflow-tooltip />
          <el-table-column v-if="columns.printerLang.visible" label="打印语言" prop="printerLang" key="printerLang" :width="colWidth('printerLang', 100)" align="center"><template #default="scope"><el-tag v-if="scope.row.printerLang" :type="scope.row.printerLang === 'ZPL' ? 'primary' : 'success'" disable-transitions>{{ scope.row.printerLang }}</el-tag></template></el-table-column>
          <el-table-column v-if="columns.labelWidthMm.visible" label="宽度mm" prop="labelWidthMm" key="labelWidthMm" :width="colWidth('labelWidthMm', 90)" align="right" class-name="col-num" />
          <el-table-column v-if="columns.labelHeightMm.visible" label="高度mm" prop="labelHeightMm" key="labelHeightMm" :width="colWidth('labelHeightMm', 90)" align="right" class-name="col-num" />
          <el-table-column v-if="columns.version.visible" label="版本" prop="version" key="version" :width="colWidth('version', 70)" align="center" />
          <el-table-column v-if="columns.content.visible" label="模板内容" prop="content" key="content" :min-width="colWidth('content', 180)" resizable show-overflow-tooltip><template #default="scope"><span class="content-preview">{{ scope.row.content }}</span></template></el-table-column>
          <el-table-column v-if="columns.status.visible" label="状态" prop="status" key="status" :width="colWidth('status', 90)" align="center"><template #default="scope"><span class="badge" :class="statusBadgeClass(scope.row.status)"><span class="dot"></span>{{ scope.row.status === '0' ? '正常' : '停用' }}</span></template></el-table-column>
          <el-table-column label="操作" width="200" align="center" fixed="right" class-name="col-action">
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="primary" icon="View" @click="handleViewContent(scope.row)">查看模板</el-button>
                <el-button link type="primary" icon="Edit" @click="handleUpdate(scope.row)" v-hasPermi="['mms:labelTemplate:edit']">修改</el-button>
                <el-button link type="danger" icon="Delete" @click="handleDelete(scope.row)" v-hasPermi="['mms:labelTemplate:remove']">删除</el-button>
              </div>
            </template>
          </el-table-column>
        </el-table>
      </div>
      <pagination :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
    </div>

    <!-- 查看详情弹窗 -->
    <el-dialog v-model="viewOpen" width="820px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg></div>
          <span class="rd-detail-header-title">标签模板详情</span>
          <div class="rd-detail-header-sub" v-if="viewData && viewData.templateCode">
            <div class="rd-detail-header-divider"></div>
            <span class="rd-detail-header-no">编码：{{ viewData.templateCode }}</span>
          </div>
        </div>
      </template>
      <div class="rd-page" v-if="viewData">
        <!-- 卡片1：基本信息 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('vc0')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="18" height="18" rx="2" ry="2"/><line x1="9" y1="3" x2="9" y2="21"/><line x1="15" y1="3" x2="15" y2="21"/></svg></span>基本信息</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.vc0 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
          <div class="rd-card-body" v-show="!collapsedCards.vc0" style="display:block">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">模板编码</span><div class="rd-value col-mono">{{ viewData.templateCode || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">模板名称</span><div class="rd-value">{{ viewData.templateName || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">打印语言</span><div class="rd-value">{{ viewData.printerLang || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">状态</span><div class="rd-value"><span class="badge" :class="statusBadgeClass(viewData.status)"><span class="dot"></span>{{ viewData.status === '0' ? '正常' : '停用' }}</span></div></div>
            </div>
          </div>
        </section>
        <!-- 卡片2：标签规格 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('vc1')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20.59 13.41l-7.17 7.17a2 2 0 0 1-2.83 0L2 12V2h10l8.59 8.59a2 2 0 0 1 0 2.82z"/><line x1="7" y1="7" x2="7.01" y2="7"/></svg></span>标签规格</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.vc1 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
          <div class="rd-card-body" v-show="!collapsedCards.vc1" style="display:block">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">标签宽度mm</span><div class="rd-value">{{ viewData.labelWidthMm != null ? viewData.labelWidthMm : '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">标签高度mm</span><div class="rd-value">{{ viewData.labelHeightMm != null ? viewData.labelHeightMm : '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">版本</span><div class="rd-value">v{{ viewData.version != null ? viewData.version : '-' }}</div></div>
            </div>
          </div>
        </section>
        <!-- 卡片3：模板内容 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('vc2')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg></span>模板内容</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.vc2 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
          <div class="rd-card-body" v-show="!collapsedCards.vc2" style="display:block">
            <div class="rd-grid">
              <div class="rd-item rd-item--full"><span class="rd-label">模板内容</span><div class="rd-value"><pre class="template-content">{{ viewData.content || '-' }}</pre></div></div>
            </div>
          </div>
        </section>
      </div>
      <template #footer><el-button @click="viewOpen = false">关 闭</el-button></template>
    </el-dialog>

    <!-- 新增/编辑弹窗 -->
    <el-dialog v-model="open" width="820px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg></div>
          <span class="rd-detail-header-title">{{ title }}</span>
        </div>
      </template>
      <el-form ref="templateRef" :model="form" :rules="rules" label-width="120px">
        <div class="rd-page">
          <!-- 卡片1：基本信息 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('c0')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="18" height="18" rx="2" ry="2"/><line x1="9" y1="3" x2="9" y2="21"/><line x1="15" y1="3" x2="15" y2="21"/></svg></span>基本信息</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c0 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
            <div class="rd-card-body" v-show="!collapsedCards.c0">
              <el-row :gutter="20">
                <el-col :span="12"><el-form-item label="模板编码" prop="templateCode"><el-input v-model="form.templateCode" placeholder="请输入模板编码" /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="模板名称" prop="templateName"><el-input v-model="form.templateName" placeholder="请输入模板名称" /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="打印语言" prop="printerLang"><el-select v-model="form.printerLang" placeholder="请选择" style="width: 100%"><el-option label="TSPL" value="TSPL" /><el-option label="ZPL" value="ZPL" /></el-select></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="状态" prop="status"><el-radio-group v-model="form.status"><el-radio value="0">正常</el-radio><el-radio value="1">停用</el-radio></el-radio-group></el-form-item></el-col>
              </el-row>
            </div>
          </section>
          <!-- 卡片2：标签规格 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('c1')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20.59 13.41l-7.17 7.17a2 2 0 0 1-2.83 0L2 12V2h10l8.59 8.59a2 2 0 0 1 0 2.82z"/><line x1="7" y1="7" x2="7.01" y2="7"/></svg></span>标签规格</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c1 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
            <div class="rd-card-body" v-show="!collapsedCards.c1">
              <el-row :gutter="20">
                <el-col :span="12"><el-form-item label="标签宽度mm" prop="labelWidthMm"><el-input-number v-model="form.labelWidthMm" :min="0" :precision="1" :controls="false" placeholder="请输入" style="width: 100%" /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="标签高度mm" prop="labelHeightMm"><el-input-number v-model="form.labelHeightMm" :min="0" :precision="1" :controls="false" placeholder="请输入" style="width: 100%" /></el-form-item></el-col>
                <el-col v-if="form.id != null" :span="12"><el-form-item label="当前版本"><el-tag disable-transitions>v{{ form.version }}</el-tag><span class="version-tip">修改保存后版本号自动 +1</span></el-form-item></el-col>
              </el-row>
            </div>
          </section>
          <!-- 卡片3：模板内容 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('c2')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg></span>模板内容</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c2 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
            <div class="rd-card-body" v-show="!collapsedCards.c2">
              <el-form-item label="模板内容" prop="content">
                <el-input v-model="form.content" type="textarea" :rows="12" class="content-input" placeholder="模板正文，变量使用 ${field} 占位，如 ${rollCode}" />
              </el-form-item>
            </div>
          </section>
        </div>
      </el-form>
      <template #footer>
        <div class="dialog-footer"><el-button type="primary" @click="submitForm">确 定</el-button><el-button @click="cancel">取 消</el-button></div>
      </template>
    </el-dialog>

    <!-- 业务操作说明对话框 -->
    <el-dialog v-model="showStatusHelp" title="标签模板业务操作说明" width="820px" append-to-body>
      <div class="status-help-content">
        <h4>一、模板状态说明</h4>
        <el-descriptions :column="1" border>
          <el-descriptions-item label="正常">可被称重工位绑定并用于合格证打印</el-descriptions-item>
          <el-descriptions-item label="停用">不再出现在工位绑定下拉中，历史打印记录不受影响</el-descriptions-item>
        </el-descriptions>

        <h4>二、重点业务规则</h4>
        <div class="highlight-card">
          <p>• <strong>变量占位：</strong>模板变量使用 ${field} 占位（如 ${rollCode}、${netWeight}），打印时自动替换为实际数据</p>
          <p>• <strong>版本管理：</strong>模板修改保存后版本号自动 +1，历史版本可追溯</p>
          <p>• <strong>打印语言：</strong>TSPL / ZPL 需与工位绑定的打印机语言一致，否则出现乱码</p>
          <p>• <strong>标签尺寸：</strong>宽度/高度需与现场标签纸实际规格匹配</p>
          <p>• <strong>生效方式：</strong>模板绑定到称重工位后生效，打印按工位绑定的模板渲染</p>
        </div>
      </div>
      <template #footer>
        <el-button type="primary" @click="showStatusHelp = false">我知道了</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup name="LabelTemplate">
import { listLabelTemplate, getLabelTemplate, addLabelTemplate, updateLabelTemplate, delLabelTemplate } from "@/api/mms/labeltemplate";
import { Search, Filter, WarningFilled, Plus, Edit, Delete } from '@element-plus/icons-vue'
import { useColumnResize } from '@/composables/useColumnResize'
import { useDetailCard } from '@/composables/useDetailCard'

const { proxy } = getCurrentInstance();

const templateList = ref([]);
const loading = ref(true);
const showSearch = ref(true);
const showStatusHelp = ref(false);
const total = ref(0);
const open = ref(false);
const viewOpen = ref(false);
const viewData = ref(null);
const title = ref("");
const ids = ref([]);
const single = ref(true);
const multiple = ref(true);

// 弹窗卡片折叠：c0/c1/c2 = 编辑弹窗，vc0/vc1/vc2 = 查看弹窗
const { collapsedCards, toggleCard } = useDetailCard(["c0", "c1", "c2", "vc0", "vc1", "vc2"])

// 状态页签
const activeStatusTab = ref('all');
const statusCounts = ref({ all: 0, '0': 0, '1': 0 });
const statusTabList = [
  { value: '0', label: '正常' },
  { value: '1', label: '停用' }
];

// 列宽拖拽持久化（localStorage + 后端 tableConfig，管理员改动全局生效）
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('mms_labelTemplate_index');

// 列显隐配置（配合 right-toolbar 的显隐列按钮，状态持久化）
const defaultColumns = {
  templateCode: { label: '模板编码', visible: true },
  templateName: { label: '模板名称', visible: true },
  printerLang: { label: '打印语言', visible: true },
  labelWidthMm: { label: '宽度mm', visible: true },
  labelHeightMm: { label: '高度mm', visible: true },
  version: { label: '版本', visible: true },
  content: { label: '模板内容', visible: true },
  status: { label: '状态', visible: true }
};
function loadColumnVisibility() {
  try {
    const saved = localStorage.getItem('mms_labelTemplate_columns');
    if (saved) {
      const parsed = JSON.parse(saved);
      const result = {};
      Object.keys(defaultColumns).forEach(key => {
        result[key] = { label: defaultColumns[key].label, visible: parsed[key] !== undefined ? parsed[key] : defaultColumns[key].visible };
      });
      return result;
    }
  } catch (e) {}
  return { ...defaultColumns }
}
const columns = ref(loadColumnVisibility());

/** 序号列：跨页连续编号 */
function indexMethod(index) {
  return (queryParams.value.pageNum - 1) * queryParams.value.pageSize + index + 1;
}

const data = reactive({
  form: {},
  queryParams: { pageNum: 1, pageSize: 10, templateCode: null, templateName: null, printerLang: null, status: null },
  rules: {
    templateCode: [{ required: true, message: "模板编码不能为空", trigger: "blur" }],
    templateName: [{ required: true, message: "模板名称不能为空", trigger: "blur" }],
    printerLang: [{ required: true, message: "请选择打印语言", trigger: "change" }],
    content: [{ required: true, message: "模板内容不能为空", trigger: "blur" }]
  }
});
const { queryParams, form, rules } = toRefs(data);

const activeFilterCount = computed(() => {
  let count = 0;
  if (queryParams.value.templateCode) count++;
  if (queryParams.value.templateName) count++;
  if (queryParams.value.printerLang) count++;
  if (queryParams.value.status) count++;
  return count;
});

/** 查询标签模板列表 */
function getList() {
  loading.value = true;
  listLabelTemplate(queryParams.value).then(response => {
    templateList.value = response.rows;
    total.value = response.total;
    loading.value = false;
    applySavedWidths();
    loadStatusCounts();
  });
}

/** 导出标签模板（按当前筛选条件） */
function handleExport() {
  proxy.download('mms/labelTemplate/export', { ...queryParams.value }, `labelTemplate_${new Date().getTime()}.xlsx`);
}

function handleQuery() {
  queryParams.value.pageNum = 1;
  getList();
}

function resetQuery() {
  queryParams.value.templateCode = null;
  queryParams.value.templateName = null;
  queryParams.value.printerLang = null;
  queryParams.value.status = null;
  handleQuery();
}

function handleStatusTabClick(status) {
  activeStatusTab.value = status;
  queryParams.value.status = status === 'all' ? null : status;
  handleQuery();
}

/** 基于当前筛选条件（剔除状态与分页）统计正常/停用数量 */
function loadStatusCounts() {
  const query = { ...queryParams.value, pageNum: 1, pageSize: 9999, status: null };
  listLabelTemplate(query).then(res => {
    const counts = { all: 0, '0': 0, '1': 0 };
    (res.rows || []).forEach(r => {
      const key = r.status === '0' ? '0' : '1';
      counts[key]++;
      counts.all++;
    });
    statusCounts.value = counts;
  }).catch(() => { statusCounts.value = { all: 0, '0': 0, '1': 0 } });
}

function statusTabClass(value) {
  return { '0': 'tab-approved', '1': 'tab-void' }[value] || '';
}

function statusBadgeClass(status) {
  return status === '0' ? 'green' : 'gray';
}

function handleSelectionChange(selection) {
  ids.value = selection.map(item => item.id);
  single.value = selection.length !== 1;
  multiple.value = !selection.length;
}

function reset() {
  form.value = {
    id: undefined, templateCode: undefined, templateName: undefined, printerLang: 'TSPL',
    labelWidthMm: undefined, labelHeightMm: undefined, content: undefined, version: undefined, status: '0'
  };
  proxy.resetForm("templateRef");
}

function handleAdd() {
  reset();
  open.value = true;
  title.value = "添加标签模板";
}

function handleUpdate(row) {
  reset();
  const id = row.id || ids.value[0];
  getLabelTemplate(id).then(response => {
    form.value = response.data;
    open.value = true;
    title.value = "修改标签模板";
  });
}

function handleViewContent(row) {
  getLabelTemplate(row.id).then(response => {
    viewData.value = response.data;
    viewOpen.value = true;
  });
}

function submitForm() {
  proxy.$refs["templateRef"].validate(valid => {
    if (valid) {
      if (form.value.id != null) {
        updateLabelTemplate(form.value).then(() => {
          proxy.$modal.msgSuccess("修改成功，版本号已自动递增");
          open.value = false;
          getList();
        });
      } else {
        addLabelTemplate(form.value).then(() => {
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
  const delIds = row.id || ids.value;
  proxy.$modal.confirm('是否确认删除选中的标签模板？').then(() => {
    return delLabelTemplate(delIds);
  }).then(() => {
    getList();
    proxy.$modal.msgSuccess("删除成功");
  }).catch(() => {});
}

getList();
</script>

<style scoped>
.toolbar-divider { width:1px; height:18px; background:var(--ink-200); margin:0 4px; }

.content-preview { font-family: monospace; font-size: 12px; color: #606266; }
.template-content { font-family: monospace; font-size: 12px; color: #606266; word-break: break-all; white-space: pre-wrap; margin: 0; }
.version-tip { margin-left: 10px; font-size: 12px; color: #999; }

/* 业务操作说明弹窗 */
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
</style>
