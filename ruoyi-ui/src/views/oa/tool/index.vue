<template>
  <div class="app-container oa-list-page oa-tool-page">
    <!-- 筛选条件 -->
    <div class="surface filter-card" v-show="showSearch">
      <div class="filter-head">
        <div class="filter-title"><span class="glyph"></span> 筛选条件</div>
      </div>
      <div class="filter-bar">
        <div class="field">
          <label>工具名称</label>
          <div class="control">
            <el-input v-model="queryParams.toolName" placeholder="请输入工具名称" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <label>工具分类</label>
          <div class="control">
            <el-select v-model="queryParams.category" placeholder="全部" clearable @change="handleQuery">
              <el-option v-for="d in oa_tool_category" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field">
          <label>状态</label>
          <div class="control">
            <el-select v-model="queryParams.status" placeholder="全部" clearable @change="handleQuery">
              <el-option v-for="d in sys_normal_disable" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field">
          <label>工具地址</label>
          <div class="control">
            <el-input v-model="queryParams.toolUrl" placeholder="请输入地址关键字" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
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
          <button v-for="s in sys_normal_disable" :key="s.value"
            class="status-tab"
            :class="[statusTabClass(s.value), { 'is-active': activeStatusTab === s.value }]"
            @click="handleStatusTabClick(s.value)">
            <span class="dot"></span><span>{{ s.label }}</span><span class="count">{{ statusCounts[s.value] || 0 }}</span>
          </button>
        </div>
      </div>
      <div class="toolbar">
        <div class="left">
          <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['oa:tool:add']">新增</el-button>
          <el-button type="success" plain icon="Edit" :disabled="single" @click="handleUpdate" v-hasPermi="['oa:tool:edit']">修改</el-button>
          <el-button type="danger" plain icon="Delete" :disabled="multiple" @click="handleDelete" v-hasPermi="['oa:tool:remove']">删除</el-button>
          <div class="toolbar-divider"></div>
          <el-button type="warning" plain icon="Download" @click="handleExport" v-hasPermi="['oa:tool:export']">导出</el-button>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="oa_tool_columns"></right-toolbar>
        </div>
      </div>
      <div class="table-wrap">
        <el-table ref="tableRef" v-loading="loading" :data="toolList" @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd" border class="app-table">
          <el-table-column type="selection" width="55" align="center" />
          <el-table-column label="序号" type="index" key="序号" :width="colWidth('序号', 85)" align="center" resizable />
          <el-table-column label="工具名称" prop="toolName" key="toolName" align="center" :min-width="colWidth('toolName', 180)" show-overflow-tooltip resizable v-if="columns.toolName.visible" />
          <el-table-column label="工具分类" prop="category" key="category" align="center" :width="colWidth('category', 110)" resizable v-if="columns.category.visible">
            <template #default="scope"><span class="badge violet">{{ dictLabel(oa_tool_category, scope.row.category) }}</span></template>
          </el-table-column>
          <el-table-column label="工具地址" prop="toolUrl" key="toolUrl" align="center" :min-width="colWidth('toolUrl', 280)" show-overflow-tooltip resizable v-if="columns.toolUrl.visible">
            <template #default="scope">
              <el-link type="primary" :underline="false" :href="normalizeUrl(scope.row.toolUrl)" target="_blank" @click.stop>{{ scope.row.toolUrl }}</el-link>
            </template>
          </el-table-column>
          <el-table-column label="排序号" prop="sortNo" key="sortNo" align="center" :width="colWidth('sortNo', 90)" resizable v-if="columns.sortNo.visible" />
          <el-table-column label="状态" prop="status" key="status" align="center" :width="colWidth('status', 100)" resizable v-if="columns.status.visible">
            <template #default="scope">
              <span class="badge" :class="statusBadgeClass(scope.row.status)"><span class="dot"></span>{{ dictLabel(sys_normal_disable, scope.row.status) }}</span>
            </template>
          </el-table-column>
          <el-table-column label="备注" prop="remark" key="remark" align="center" :min-width="colWidth('remark', 160)" show-overflow-tooltip resizable v-if="columns.remark.visible" />
          <el-table-column label="创建时间" prop="createTime" key="createTime" align="center" :width="colWidth('createTime', 160)" resizable v-if="columns.createTime.visible">
            <template #default="scope"><span>{{ parseTime(scope.row.createTime) }}</span></template>
          </el-table-column>
          <el-table-column label="操作" width="140" align="center" fixed="right" class-name="col-action">
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="primary" icon="Position" @click="openTool(scope.row)">打开</el-button>
                <el-button link type="primary" icon="Edit" @click="handleUpdate(scope.row)" v-hasPermi="['oa:tool:edit']">修改</el-button>
                <el-button link type="danger" icon="Delete" @click="handleDelete(scope.row)" v-hasPermi="['oa:tool:remove']">删除</el-button>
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
    <el-dialog v-model="open" width="700px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M10 13a5 5 0 0 0 7.54.54l3-3a5 5 0 0 0-7.07-7.07l-1.72 1.71"/><path d="M14 11a5 5 0 0 0-7.54-.54l-3 3a5 5 0 0 0 7.07 7.07l1.71-1.71"/></svg></div>
          <div class="rd-detail-header-main">
            <div class="rd-detail-header-title">{{ title }}</div>
          </div>
        </div>
      </template>
      <el-form ref="toolRef" :model="form" :rules="rules" label-width="110px">
        <div class="rd-page">
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('e0')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M10 13a5 5 0 0 0 7.54.54l3-3a5 5 0 0 0-7.07-7.07l-1.72 1.71"/><path d="M14 11a5 5 0 0 0-7.54-.54l-3 3a5 5 0 0 0 7.07 7.07l1.71-1.71"/></svg></span>基本信息</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.e0 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.e0">
              <el-row :gutter="20">
                <el-col :span="12">
                  <el-form-item label="工具名称" prop="toolName">
                    <el-input v-model="form.toolName" placeholder="请输入工具名称" maxlength="100" />
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="工具分类" prop="category">
                    <el-select v-model="form.category" placeholder="请选择工具分类" style="width: 100%">
                      <el-option v-for="d in oa_tool_category" :key="d.value" :label="d.label" :value="d.value" />
                    </el-select>
                  </el-form-item>
                </el-col>
              </el-row>
              <el-row :gutter="20">
                <el-col :span="24">
                  <el-form-item label="工具地址" prop="toolUrl">
                    <el-input v-model="form.toolUrl" placeholder="请输入网址，如 https://www.example.com" maxlength="500" />
                  </el-form-item>
                </el-col>
              </el-row>
              <el-row :gutter="20">
                <el-col :span="12">
                  <el-form-item label="排序号" prop="sortNo">
                    <el-input-number v-model="form.sortNo" :min="0" :precision="0" style="width: 100%" />
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="状态" prop="status">
                    <el-radio-group v-model="form.status">
                      <el-radio v-for="d in sys_normal_disable" :key="d.value" :value="d.value">{{ d.label }}</el-radio>
                    </el-radio-group>
                  </el-form-item>
                </el-col>
              </el-row>
              <el-row :gutter="20">
                <el-col :span="24">
                  <el-form-item label="备注" prop="remark">
                    <el-input v-model="form.remark" type="textarea" :rows="2" placeholder="请输入备注" maxlength="500" />
                  </el-form-item>
                </el-col>
              </el-row>
            </div>
          </section>
        </div>
      </el-form>
      <template #footer>
        <el-button type="primary" @click="submitForm">确 定</el-button>
        <el-button @click="cancel">取 消</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup name="OaTool">
import { listTool, getTool, addTool, updateTool, delTool } from "@/api/oa/tool";
import { useColumnResize } from '@/composables/useColumnResize'
import { useDetailCard } from '@/composables/useDetailCard'
import { Search, Filter, RefreshLeft } from '@element-plus/icons-vue'

const { proxy } = getCurrentInstance();
const { oa_tool_category, sys_normal_disable } = proxy.useDict("oa_tool_category", "sys_normal_disable");
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('oa_tool_index')
const { collapsedCards, toggleCard } = useDetailCard(["e0"])

const toolList = ref([]);
const open = ref(false);
const loading = ref(true);
const showSearch = ref(true);
const ids = ref([]);
const single = ref(true);
const multiple = ref(true);
const total = ref(0);
const title = ref("");
const activeStatusTab = ref("all");
const statusCounts = ref({});

// 列显隐配置
const defaultColumns = {
  toolName: { label: '工具名称', visible: true },
  category: { label: '工具分类', visible: true },
  toolUrl: { label: '工具地址', visible: true },
  sortNo: { label: '排序号', visible: true },
  status: { label: '状态', visible: true },
  remark: { label: '备注', visible: true },
  createTime: { label: '创建时间', visible: true }
}

function loadColumnVisibility() {
  try {
    const saved = localStorage.getItem('oa_tool_columns')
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

const activeFilterCount = computed(() => {
  let count = 0;
  if (queryParams.value.toolName) count++;
  if (queryParams.value.category) count++;
  if (queryParams.value.toolUrl) count++;
  if (queryParams.value.status) count++;
  return count;
});

const data = reactive({
  form: {},
  queryParams: { pageNum: 1, pageSize: 10, toolName: undefined, category: undefined, toolUrl: undefined, status: undefined },
  rules: {
    toolName: [{ required: true, message: "请输入工具名称", trigger: "blur" }],
    toolUrl: [{ required: true, message: "请输入工具地址", trigger: "blur" }],
    category: [{ required: true, message: "请选择工具分类", trigger: "change" }]
  }
});

const { queryParams, form, rules } = toRefs(data);

function getList() {
  loading.value = true;
  listTool(queryParams.value).then(response => {
    toolList.value = response.rows;
    total.value = response.total;
    loading.value = false;
    applySavedWidths();
    loadStatusCounts();
  });
}

function loadStatusCounts() {
  const baseQuery = { pageNum: 1, pageSize: 999 };
  if (queryParams.value.toolName) baseQuery.toolName = queryParams.value.toolName;
  if (queryParams.value.category) baseQuery.category = queryParams.value.category;
  listTool(baseQuery).then(res => {
    const counts = { all: res.total };
    if (sys_normal_disable.value) {
      sys_normal_disable.value.forEach(d => { counts[d.value] = 0; });
      (res.rows || []).forEach(r => { if (counts[r.status] !== undefined) counts[r.status]++; });
    }
    statusCounts.value = counts;
  }).catch(() => {});
}

function handleQuery() {
  queryParams.value.pageNum = 1;
  getList();
}

function resetQuery() {
  queryParams.value.toolName = undefined;
  queryParams.value.category = undefined;
  queryParams.value.toolUrl = undefined;
  queryParams.value.status = undefined;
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
    toolName: undefined,
    category: undefined,
    toolUrl: undefined,
    sortNo: 0,
    status: "0",
    remark: undefined
  };
  proxy.resetForm("toolRef");
}

function handleAdd() {
  reset();
  open.value = true;
  title.value = "新增常用工具";
}

function handleUpdate(row) {
  reset();
  const id = row.toolId || ids.value[0];
  getTool(id).then(response => {
    form.value = response.data;
    open.value = true;
    title.value = "修改常用工具";
  });
}

function submitForm() {
  proxy.$refs["toolRef"].validate(valid => {
    if (valid) {
      if (form.value.toolId != null) {
        updateTool(form.value).then(() => {
          proxy.$modal.msgSuccess("修改成功");
          open.value = false;
          getList();
        });
      } else {
        addTool(form.value).then(() => {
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
  const toolIds = row.toolId || ids.value;
  proxy.$modal.confirm('是否确认删除选中的常用工具？').then(() => {
    return delTool(toolIds);
  }).then(() => {
    getList();
    proxy.$modal.msgSuccess("删除成功");
  }).catch(() => {});
}

function handleExport() {
  proxy.download('oa/tool/export', { ...queryParams.value }, `常用工具_${new Date().getTime()}.xlsx`);
}

/** 地址规范化：无协议前缀时默认补 https:// */
function normalizeUrl(url) {
  if (!url) return '#';
  if (/^https?:\/\//i.test(url)) return url;
  return 'https://' + url;
}

/** 新标签页打开工具 */
function openTool(row) {
  window.open(normalizeUrl(row.toolUrl), '_blank');
}

function dictLabel(options, value) {
  if (value === null || value === undefined || value === '') return '—';
  if (!options || !options.value) return '—';
  const item = options.value.find(d => d.value == value);
  return item ? item.label : '—';
}

function statusBadgeClass(status) {
  const map = { '0': 'green', '1': 'gray' };
  return map[status] || 'gray';
}

function statusTabClass(value) {
  const map = { '0': 'tab-done', '1': 'tab-void' };
  return map[value] || '';
}

getList();
</script>
