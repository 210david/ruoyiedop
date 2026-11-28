<template>
  <div class="app-container wms-package-page">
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
          <label>包装单号</label>
          <div class="control">
            <el-input v-model="queryParams.packageCode" placeholder="请输入" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <label>产品名称</label>
          <div class="control">
            <el-input v-model="queryParams.materialName" placeholder="请输入" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
        <div class="field">
          <label>包装物类型</label>
          <div class="control is-select">
            <el-select v-model="queryParams.packageType" placeholder="全部" clearable @change="handleQuery">
              <el-option v-for="d in wms_package_type" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>关联出库单号</label>
          <div class="control">
            <el-input v-model="queryParams.outboundNo" placeholder="请输入" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>批次号</label>
          <div class="control">
            <el-input v-model="queryParams.batchNo" placeholder="请输入" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>包装人</label>
          <div class="control">
            <el-input v-model="queryParams.packagePerson" placeholder="请输入" clearable @keyup.enter="handleQuery" />
          </div>
        </div>
        <div class="field" v-show="showAdvanced">
          <label>包装日期</label>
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
      <!-- Toolbar -->
      <div class="toolbar">
        <div class="left">
          <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['wms:package:add']">新增</el-button>
          <button type="button" class="btn-soft is-outline" :disabled="single" @click="handleUpdate" v-hasPermi="['wms:package:edit']">
            <el-icon><Edit /></el-icon> 修改
          </button>
          <button type="button" class="btn-soft is-danger-outline" :disabled="multiple" @click="handleDelete" v-hasPermi="['wms:package:remove']">
            <el-icon><Delete /></el-icon> 删除
          </button>
          <div class="toolbar-divider"></div>
          <button type="button" class="btn-soft is-outline" @click="handleExport" v-hasPermi="['wms:package:export']">
            <el-icon><Download /></el-icon> 导出
          </button>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="wms_package_columns" />
        </div>
      </div>

      <!-- Table -->
      <div class="table-wrap">
        <el-table ref="tableRef" border v-loading="loading" :data="packageList" @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd" class="app-table">
          <el-table-column type="selection" width="55" align="center" />
          <el-table-column type="index" label="序号" key="序号" :width="colWidth('序号', 85)" resizable align="center" />
          <el-table-column label="包装单号" prop="packageCode" key="packageCode" :min-width="colWidth('packageCode', 140)" resizable show-overflow-tooltip align="center" v-if="columns.packageCode.visible" />
          <el-table-column label="产品名称" prop="materialName" key="materialName" :min-width="colWidth('materialName', 150)" resizable show-overflow-tooltip align="center" v-if="columns.materialName.visible" />
          <el-table-column label="关联出库单号" prop="outboundNo" key="outboundNo" :width="colWidth('outboundNo', 130)" resizable align="center" show-overflow-tooltip v-if="columns.outboundNo.visible" />
          <el-table-column label="批次号" prop="batchNo" key="batchNo" :width="colWidth('batchNo', 110)" resizable align="center" show-overflow-tooltip v-if="columns.batchNo.visible" />
          <el-table-column label="包装规格" prop="packageSpec" key="packageSpec" :width="colWidth('packageSpec', 110)" resizable align="center" v-if="columns.packageSpec.visible" />
          <el-table-column label="包装件数" prop="packageQty" key="packageQty" :width="colWidth('packageQty', 90)" resizable align="center" v-if="columns.packageQty.visible" />
          <el-table-column label="包装物类型" prop="packageType" key="packageType" :width="colWidth('packageType', 110)" resizable align="center" v-if="columns.packageType.visible">
            <template #default="scope"><span class="badge violet">{{ packageTypeLabel(scope.row.packageType) }}</span></template>
          </el-table-column>
          <el-table-column label="总重量(kg)" prop="totalWeight" key="totalWeight" :width="colWidth('totalWeight', 110)" resizable align="center" v-if="columns.totalWeight.visible" />
          <el-table-column label="包装人" prop="packagePerson" key="packagePerson" :width="colWidth('packagePerson', 100)" resizable align="center" v-if="columns.packagePerson.visible" />
          <el-table-column label="包装时间" prop="packageTime" key="packageTime" :width="colWidth('packageTime', 150)" resizable align="center" v-if="columns.packageTime.visible">
            <template #default="scope"><span>{{ parseTime(scope.row.packageTime, '{y}-{m}-{d} {h}:{i}') }}</span></template>
          </el-table-column>
          <el-table-column label="备注" prop="remark" key="remark" :min-width="colWidth('remark', 120)" resizable show-overflow-tooltip align="center" v-if="columns.remark.visible" />
          <el-table-column label="操作" width="140" align="center" fixed="right" class-name="col-action">
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="primary" icon="Edit" @click="handleUpdate(scope.row)" v-hasPermi="['wms:package:edit']">修改</el-button>
                <el-button link type="danger" icon="Delete" @click="handleDelete(scope.row)" v-hasPermi="['wms:package:remove']">删除</el-button>
              </div>
            </template>
          </el-table-column>
        </el-table>
      </div>

      <!-- Pagination -->
      <pagination :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
    </div>

    <!-- ===== 添加/修改对话框 ===== -->
    <el-dialog v-model="open" width="860px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 16V8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16z"/><polyline points="3.27 6.96 12 12.01 20.73 6.96"/><line x1="12" y1="22.08" x2="12" y2="12"/></svg></div>
          <span class="rd-detail-header-title">{{ title }}</span>
        </div>
      </template>
      <el-form ref="packageRef" :model="form" :rules="rules" label-width="110px">
        <div class="rd-page">
          <!-- 基本信息 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('c1')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="18" height="18" rx="2" ry="2"/><line x1="9" y1="3" x2="9" y2="21"/><line x1="15" y1="3" x2="15" y2="21"/></svg></span>基本信息</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c1 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.c1">
              <el-row :gutter="20">
                <el-col :span="12"><el-form-item label="包装单号" prop="packageCode"><el-input v-model="form.packageCode" placeholder="保存时自动生成" readonly /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="产品名称" prop="materialName"><el-input v-model="form.materialName" placeholder="请输入" /></el-form-item></el-col>
              </el-row>
              <el-row :gutter="20">
                <el-col :span="12"><el-form-item label="关联出库单号" prop="outboundNo"><el-input v-model="form.outboundNo" placeholder="请输入（选填）" /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="批次号" prop="batchNo"><el-input v-model="form.batchNo" placeholder="请输入（选填）" /></el-form-item></el-col>
              </el-row>
            </div>
          </section>
          <!-- 包装信息 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('c2')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 16V8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16z"/><polyline points="3.27 6.96 12 12.01 20.73 6.96"/><line x1="12" y1="22.08" x2="12" y2="12"/></svg></span>包装信息</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c2 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.c2">
              <el-row :gutter="20">
                <el-col :span="12"><el-form-item label="包装规格" prop="packageSpec"><el-input v-model="form.packageSpec" placeholder="如：25kg/袋" /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="包装件数" prop="packageQty"><el-input-number v-model="form.packageQty" :min="1" :precision="0" style="width: 100%" /></el-form-item></el-col>
              </el-row>
              <el-row :gutter="20">
                <el-col :span="12"><el-form-item label="包装物类型" prop="packageType">
                  <el-select v-model="form.packageType" placeholder="请选择" style="width: 100%"><el-option v-for="d in wms_package_type" :key="d.value" :label="d.label" :value="d.value" /></el-select>
                </el-form-item></el-col>
                <el-col :span="12"><el-form-item label="总重量(kg)" prop="totalWeight"><el-input-number v-model="form.totalWeight" :min="0" :precision="2" style="width: 100%" /></el-form-item></el-col>
              </el-row>
            </div>
          </section>
          <!-- 其他信息 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('c0')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="12" y1="16" x2="12" y2="12"/><line x1="12" y1="8" x2="12.01" y2="8"/></svg></span>其他信息</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c0 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.c0">
              <el-row :gutter="20">
                <el-col :span="12"><el-form-item label="包装人" prop="packagePerson"><el-input v-model="form.packagePerson" placeholder="请输入" /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="包装时间" prop="packageTime">
                  <el-date-picker v-model="form.packageTime" type="datetime" value-format="YYYY-MM-DD HH:mm" placeholder="默认当前时间" style="width: 100%" />
                </el-form-item></el-col>
              </el-row>
              <el-row :gutter="20">
                <el-col :span="24"><el-form-item label="备注" prop="remark"><el-input v-model="form.remark" type="textarea" :rows="2" placeholder="请输入" /></el-form-item></el-col>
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

<script setup name="WmsPackage">
import { listPackage, getPackage, addPackage, updatePackage, delPackage } from "@/api/wms/package";
import { useColumnResize } from '@/composables/useColumnResize'
import { useDetailCard } from '@/composables/useDetailCard'
import { Search, Filter, RefreshLeft, ArrowDown, Edit, Delete, Download } from '@element-plus/icons-vue'

const { proxy } = getCurrentInstance();
const { wms_package_type } = proxy.useDict("wms_package_type");
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('wms_package_index')
const { collapsedCards, toggleCard } = useDetailCard(["c0","c1","c2"])

const packageList = ref([]);
const open = ref(false);
const loading = ref(true);
const showSearch = ref(true);
const showAdvanced = ref(false);
const ids = ref([]);
const single = ref(true);
const multiple = ref(true);
const total = ref(0);
const title = ref("");
const dateRange = ref([]);

// 列显隐配置
const defaultColumns = {
  packageCode: { label: '包装单号', visible: true },
  materialName: { label: '产品名称', visible: true },
  outboundNo: { label: '关联出库单号', visible: true },
  batchNo: { label: '批次号', visible: true },
  packageSpec: { label: '包装规格', visible: true },
  packageQty: { label: '包装件数', visible: true },
  packageType: { label: '包装物类型', visible: true },
  totalWeight: { label: '总重量(kg)', visible: true },
  packagePerson: { label: '包装人', visible: true },
  packageTime: { label: '包装时间', visible: true },
  remark: { label: '备注', visible: true }
}

function loadColumnVisibility() {
  try {
    const saved = localStorage.getItem('wms_package_columns')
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
  if (queryParams.value.packageCode) count++;
  if (queryParams.value.materialName) count++;
  if (queryParams.value.packageType) count++;
  if (queryParams.value.outboundNo) count++;
  if (queryParams.value.batchNo) count++;
  if (queryParams.value.packagePerson) count++;
  if (dateRange.value && dateRange.value.length === 2) count++;
  return count;
});

const data = reactive({
  form: {},
  queryParams: { pageNum: 1, pageSize: 10, packageCode: undefined, materialName: undefined, packageType: undefined, outboundNo: undefined, batchNo: undefined, packagePerson: undefined, params: {} },
  rules: {
    materialName: [{ required: true, message: "请输入产品名称", trigger: "blur" }],
    packageQty: [{ required: true, message: "请输入包装件数", trigger: "blur" }]
  }
});

const { queryParams, form, rules } = toRefs(data);

function getList() {
  loading.value = true;
  listPackage(proxy.addDateRange(queryParams.value, dateRange.value)).then(response => {
    packageList.value = response.rows;
    total.value = response.total;
    loading.value = false;
    applySavedWidths();
  });
}

function handleQuery() {
  showAdvanced.value = false;
  queryParams.value.pageNum = 1;
  getList();
}

function resetQuery() {
  queryParams.value.packageCode = undefined;
  queryParams.value.materialName = undefined;
  queryParams.value.packageType = undefined;
  queryParams.value.outboundNo = undefined;
  queryParams.value.batchNo = undefined;
  queryParams.value.packagePerson = undefined;
  dateRange.value = [];
  queryParams.value.params = {};
  handleQuery();
}

function handleSelectionChange(selection) {
  ids.value = selection.map(item => item.packageId);
  single.value = selection.length !== 1;
  multiple.value = !selection.length;
}

function reset() {
  form.value = {
    packageId: undefined,
    packageCode: undefined,
    outboundNo: undefined,
    materialName: undefined,
    batchNo: undefined,
    packageSpec: undefined,
    packageQty: 1,
    packageType: undefined,
    totalWeight: undefined,
    packagePerson: undefined,
    packageTime: undefined,
    remark: undefined
  };
  proxy.resetForm("packageRef");
}

function handleAdd() {
  reset();
  open.value = true;
  title.value = "新增包装记录";
}

function handleUpdate(row) {
  reset();
  const id = row.packageId || ids.value[0];
  getPackage(id).then(response => {
    form.value = response.data;
    open.value = true;
    title.value = "修改包装记录";
  });
}

function submitForm() {
  proxy.$refs["packageRef"].validate(valid => {
    if (valid) {
      if (form.value.packageId != null) {
        updatePackage(form.value).then(() => {
          proxy.$modal.msgSuccess("修改成功");
          open.value = false;
          getList();
        });
      } else {
        addPackage(form.value).then(() => {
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
  const delIds = row.packageId || ids.value;
  proxy.$modal.confirm('是否确认删除选中的包装记录？').then(() => {
    return delPackage(delIds);
  }).then(() => {
    getList();
    proxy.$modal.msgSuccess("删除成功");
  }).catch(() => {});
}

function handleExport() {
  proxy.download('wms/package/export', { ...queryParams.value }, `包装台账_${new Date().getTime()}.xlsx`);
}

function packageTypeLabel(value) {
  if (value === null || value === undefined || value === '') return '—';
  if (!wms_package_type.value) return '—';
  const item = wms_package_type.value.find(d => d.value == value);
  return item ? item.label : '—';
}

getList();
</script>

<style scoped>
/* ===== Design Tokens ===== */
.wms-package-page {
  padding-top: 10px;
  --brand-50:#eef2ff; --brand-100:#e0e7ff; --brand-200:#c7d2fe; --brand-500:#6366f1; --brand-600:#4f46e5; --brand-700:#4338ca;
  --ink-900:#0f172a; --ink-700:#334155; --ink-500:#64748b; --ink-400:#94a3b8; --ink-300:#cbd5e1; --ink-200:#e2e8f0; --ink-100:#f1f5f9; --ink-50:#f8fafc;
  --amber-50:#fffbeb; --amber-500:#f59e0b; --amber-700:#b45309;
  --blue-50:#eff6ff; --blue-500:#3b82f6; --blue-700:#1d4ed8;
  --green-50:#ecfdf5; --green-500:#10b981; --green-700:#047857;
  --red-50:#fef2f2; --red-500:#ef4444; --red-700:#b91c1c;
  --violet-50:#f5f3ff; --violet-500:#8b5cf6;
  --r-sm:6px; --r-md:10px; --r-lg:14px;
  --shadow-card:0 1px 0 rgba(15,23,42,.04), 0 1px 2px rgba(15,23,42,.04);
  --ease-out:cubic-bezier(.16,.84,.44,1);
  font-feature-settings:"tnum" 1;
  color: var(--ink-900);
}
.wms-package-page .surface { background:#fff; border:1px solid var(--ink-200); border-radius:var(--r-lg); box-shadow:var(--shadow-card); overflow:hidden; margin-bottom:8px; }
.wms-package-page .filter-card { padding:14px 20px 16px; }
.wms-package-page .filter-card .filter-head { display:flex; align-items:center; justify-content:space-between; margin-bottom:12px; }
.wms-package-page .filter-card .filter-title { display:flex; align-items:center; gap:8px; font-size:14px; font-weight:600; color:var(--ink-700); }
.wms-package-page .filter-card .filter-title .glyph { width:4px; height:14px; background:var(--brand-600); border-radius:2px; }
.wms-package-page .filter-card .adv-link { font-size:14px; color:var(--ink-500); text-decoration:none; display:flex; align-items:center; gap:4px; transition:color .15s; cursor:pointer; }
.wms-package-page .filter-card .adv-link:hover { color:var(--brand-600); }
.wms-package-page .filter-card .adv-link .chev { transition:transform .2s var(--ease-out); }
.wms-package-page .filter-card .adv-link.is-open .chev { transform:rotate(180deg); }
.wms-package-page .filter-card .filter-bar { display:grid; grid-template-columns:repeat(4, minmax(0,1fr)); gap:12px 16px; }
.wms-package-page .filter-card .filter-actions { display:flex; align-items:center; justify-content:space-between; margin-top:14px; padding-top:14px; border-top:1px dashed var(--ink-200); }
.wms-package-page .filter-card .filter-info { font-size:13px; color:var(--ink-500); display:flex; align-items:center; gap:6px; }
.wms-package-page .filter-card .filter-buttons { display:flex; gap:8px; }
.wms-package-page .field { display:flex; flex-direction:column; gap:6px; }
.wms-package-page .field label { font-size:14px; font-weight:500; color:var(--ink-700); display:flex; align-items:center; gap:6px; }
.wms-package-page .field .control { display:flex; align-items:center; height:36px; padding:0 12px; background:#fff; border:1px solid var(--ink-200); border-radius:var(--r-sm); transition:border-color .15s var(--ease-out), box-shadow .15s var(--ease-out); }
.wms-package-page .field .control:focus-within { border-color:var(--brand-500); box-shadow:0 0 0 3px rgba(99,102,241,.15); }
.wms-package-page .field .control :deep(.el-input__wrapper) { box-shadow:none !important; background:transparent !important; padding:0; height:34px; }
.wms-package-page .field .control :deep(.el-input__inner) { border:0; background:transparent; font-size:14px; color:var(--ink-900); height:34px; line-height:34px; }
.wms-package-page .field .control :deep(.el-input__inner::placeholder) { color:var(--ink-400); }
.wms-package-page .field .control :deep(.el-input__prefix) { color:var(--ink-400); margin-right:4px; }
.wms-package-page .field .control :deep(.el-input__prefix .el-icon) { font-size:14px; }
.wms-package-page .field .control :deep(.el-select) { width:100%; }
.wms-package-page .field .control :deep(.el-select .el-select__wrapper) { box-shadow:none !important; background:transparent !important; padding:0; min-height:34px; height:34px; }
.wms-package-page .field .control :deep(.el-select .el-select__wrapper .el-select__placeholder) { font-size:14px; color:var(--ink-900); }
.wms-package-page .field .control :deep(.el-select .el-select__wrapper.is-focused) { box-shadow:none !important; }
.wms-package-page .field .control :deep(.el-date-editor) { width:100%; }
.wms-package-page .field .control :deep(.el-date-editor .el-range-input) { background:transparent; border:0; font-size:14px; color:var(--ink-900); }
.wms-package-page .field .control :deep(.el-date-editor .el-range-separator) { color:var(--ink-400); }
.wms-package-page .field .control :deep(.el-date-editor .el-range__icon) { color:var(--ink-400); }
/* ===== Toolbar ===== */
.wms-package-page .toolbar { display:flex; align-items:center; justify-content:space-between; padding:12px 20px; border-bottom:1px solid var(--ink-200); background:var(--ink-50); }
.wms-package-page .toolbar .left { display:flex; gap:8px; align-items:center; }
.wms-package-page .toolbar .right { display:flex; gap:8px; align-items:center; }
.wms-package-page .toolbar-divider { width:1px; height:18px; background:var(--ink-200); margin:0 4px; }
.wms-package-page .btn-soft { display:inline-flex; align-items:center; gap:6px; height:32px; padding:0 12px; font-size:14px; font-weight:500; border-radius:var(--r-sm); border:1px solid transparent; cursor:pointer; user-select:none; transition:all .15s var(--ease-out); }
.wms-package-page .btn-soft .el-icon { font-size:14px; }
.wms-package-page .btn-soft.is-outline { background:#fff; color:var(--ink-700); border-color:var(--ink-200); }
.wms-package-page .btn-soft.is-outline:hover { background:var(--ink-50); border-color:var(--ink-300); color:var(--ink-900); }
.wms-package-page .btn-soft.is-danger-outline { background:#fff; color:var(--red-700); border-color:#fecaca; }
.wms-package-page .btn-soft.is-danger-outline:hover { background:var(--red-50); border-color:var(--red-500); }
.wms-package-page .btn-soft:disabled { opacity:.5; cursor:not-allowed; }
.wms-package-page .btn-soft:disabled:hover { transform:none; box-shadow:none; }
.wms-package-page .table-wrap { overflow-x:auto; }
.wms-package-page .app-table { --el-table-bg-color:#fff; --el-table-header-bg-color:var(--ink-50); --el-table-row-hover-bg-color:#fafbff; --el-table-border-color:transparent; --el-table-text-color:var(--ink-700); --el-table-header-text-color:var(--ink-500); }
.wms-package-page .app-table :deep(.el-table__body td) { border-right-color:transparent !important; }
.wms-package-page .app-table :deep(.el-table__header th) { border-right-color:transparent !important; }
.wms-package-page .app-table :deep(.el-table__header th:hover) { border-right-color:var(--ink-200) !important; }
.wms-package-page .app-table :deep(.el-table__header th) { background:var(--ink-50) !important; color:var(--ink-500); font-weight:600; font-size:14px; letter-spacing:.02em; padding:12px 16px; border-bottom:1px solid var(--ink-200); }
.wms-package-page .app-table :deep(.el-table__header th .cell) { text-transform:uppercase; }
.wms-package-page .app-table :deep(.el-table__body td) { padding:14px 16px; border-bottom:1px solid var(--ink-100); color:var(--ink-700); }
.wms-package-page .app-table :deep(.el-table__row:hover > td) { background:#fafbff !important; }
.wms-package-page .app-table :deep(.el-table__inner-wrapper::before) { display:none; }
.wms-package-page .app-table :deep(.el-table__border-left-patch) { display:none; }
/* ===== Badges ===== */
.wms-package-page .badge { display:inline-flex; align-items:center; gap:5px; padding:3px 9px; border-radius:999px; font-size:13px; font-weight:600; line-height:1; border:1px solid transparent; }
.wms-package-page .badge .dot { width:6px; height:6px; border-radius:50%; }
.wms-package-page .badge.violet { background:var(--violet-50); color:var(--brand-700); border-color:var(--brand-200); }
.wms-package-page .badge.gray { background:var(--ink-100); color:var(--ink-500); border-color:var(--ink-200); }
.wms-package-page .badge.gray .dot { background:var(--ink-400); }
/* ===== Pagination ===== */
.wms-package-page .pagination-container { display:flex; align-items:center; justify-content:flex-end; padding:14px 20px; font-size:14px; color:var(--ink-500); background:#fff; border-top:1px solid transparent; }
.wms-package-page .pagination-container :deep(.el-pagination) { justify-content:flex-end; }
.wms-package-page .pagination-container :deep(.el-pagination .el-pager li) { border-radius:6px; border:1px solid var(--ink-200); background:#fff; min-width:32px; height:32px; line-height:32px; font-size:14px; color:var(--ink-700); margin:0 2px; }
.wms-package-page .pagination-container :deep(.el-pagination .el-pager li.is-active) { background:var(--brand-600); border-color:var(--brand-600); color:#fff; font-weight:600; box-shadow:0 4px 10px -2px rgba(79,70,229,.4); }
.wms-package-page .pagination-container :deep(.el-pagination .btn-prev), .wms-package-page .pagination-container :deep(.el-pagination .btn-next) { border-radius:6px; border:1px solid var(--ink-200); background:#fff; min-width:32px; height:32px; }
.wms-package-page .pagination-container :deep(.el-pagination .btn-prev:hover), .wms-package-page .pagination-container :deep(.el-pagination .btn-next:hover) { border-color:var(--brand-200); color:var(--brand-700); }
.wms-package-page .pagination-container :deep(.el-pagination .el-pagination__sizes .el-select__wrapper) { border-radius:6px; box-shadow:0 0 0 1px var(--ink-200) inset; }
/* 操作列按钮对齐 */
.wms-package-page :deep(.col-action) { padding: 6px 4px !important; }
.wms-package-page :deep(.col-action .cell) { display: flex; justify-content: center; padding: 0; }
.wms-package-page .action-btn-row { display: inline-flex; flex-wrap: wrap; justify-content: center; gap: 0; }
.wms-package-page :deep(.col-action .el-button) { padding: 2px 4px; margin: 0 2px; white-space: nowrap; justify-content: center; }
.wms-package-page :deep(.col-action .el-button + .el-button) { margin-left: 2px; }

@media (max-width:1100px) { .wms-package-page .filter-card .filter-bar { grid-template-columns:repeat(2,1fr); } }
@media (max-width:720px) { .wms-package-page .filter-card .filter-bar { grid-template-columns:1fr; } .wms-package-page .toolbar { flex-wrap:wrap; gap:10px; } }
</style>
