# 弹框选择器组件开发规范

## 概述

本规范定义了项目中所有「弹框选择器」的统一交互方式。包括人员选择、部门选择，以及业务实体选择（供应商、客户、物料等）。所有业务模块的新增/修改表单中，凡涉及选择人员、部门或业务实体的字段，均须使用对应的弹框选择器组件，禁止使用 `el-select` 下拉或 `el-tree-select` 下拉树。

## 组件说明

### UserPicker（人员选择弹框）

- **路径**：`@/components/UserPicker/index.vue`
- **功能**：左侧部门树 + 右侧用户列表，支持按部门过滤、按姓名搜索、单选/多选确认
- **特性**：
  - 通过 `multiple` 属性切换单选/多选模式（默认单选）
  - 自动过滤系统管理员（`userId === 1` 或 `userName === 'admin'`）
  - 用户列表显示：姓名、岗位、部门、手机号
  - 单选模式：支持「点击行选中」「双击行确认」「点击 radio 圆点选中」三种操作
  - 多选模式：勾选行进行多选，点击「确定」完成选择
  - 打开时可回显当前已选人员（单选传 ID，多选传 ID 数组）

### DeptPicker（部门选择弹框）

- **路径**：`@/components/DeptPicker/index.vue`
- **功能**：部门树弹框，支持搜索、单选确认
- **特性**：
  - 通过 `disabled-ids` 属性禁用根公司节点（显示但不可选）
  - 支持「点击节点选中」「双击节点确认」两种操作
  - 打开时可回显当前已选部门

## 图标设计规范

部门树节点使用带渐变色背景的圆角方形徽标，白色图标内嵌，按层级区分颜色：

| 层级 | 图标 | 渐变色 | CSS 类名 |
|------|------|--------|----------|
| 公司级（根节点） | `OfficeBuilding` | 蓝色 `#4facfe → #2f8eed` | `node-icon-badge--company` |
| 部门级（有子节点） | `Folder` | 琥珀色 `#f5b454 → #e6a23c` | `node-icon-badge--dept` |
| 叶子节点（无子节点） | `Document` | 绿色 `#67c23a → #529b2e` | `node-icon-badge--leaf` |

徽标尺寸：`20px × 20px`，圆角 `5px`，图标 `12px` 白色。

## 使用规范

### 人员选择

#### 1. 引入组件

```js
import UserPicker from '@/components/UserPicker/index.vue'
```

#### 2. 模板中放置组件（在表单 dialog 之后）

```html
<user-picker ref="userPickerRef" title="选择责任人" @confirm="onUserPickerConfirm" />
```

#### 3. 表单字段改为只读输入框 + 搜索按钮 + 清除按钮

```html
<el-form-item label="责任人" prop="responsibleId">
  <el-input v-model="form.responsibleName" readonly placeholder="请选择责任人" style="width: 100%" @click="openUserPicker">
    <template #append>
      <el-button icon="Search" @click="openUserPicker" />
    </template>
    <template #suffix>
      <el-icon v-if="form.responsibleName" class="clear-icon" @click.stop="clearResponsible"><CircleClose /></el-icon>
    </template>
  </el-input>
</el-form-item>
```

#### 4. 脚本方法

```js
/** 打开人员选择弹窗 */
function openUserPicker() {
  proxy.$refs.userPickerRef.open(form.value.responsibleId)
}
/** 人员选择确认回调 — 必须自动带出所在部门 */
function onUserPickerConfirm(user) {
  form.value.responsibleId = user.userId
  form.value.responsibleName = user.nickName
  if (user.deptId) {
    form.value.deptId = user.deptId
    form.value.deptName = user.deptName
  }
}
/** 清除人员 — 同时清除联动部门 */
function clearResponsible() {
  form.value.responsibleId = undefined
  form.value.responsibleName = undefined
  form.value.deptId = undefined
  form.value.deptName = undefined
}
```

### 部门选择

#### 1. 引入组件

```js
import DeptPicker from '@/components/DeptPicker/index.vue'
```

#### 2. 模板中放置组件

```html
<dept-picker ref="deptPickerRef" title="选择部门" :disabled-ids="[100]" @confirm="onDeptPickerConfirm" />
```

> `disabled-ids` 传入根公司节点 ID，使其显示但不可选。

#### 3. 表单字段改为只读输入框 + 搜索按钮 + 清除按钮

```html
<el-form-item label="部门" prop="deptId">
  <el-input v-model="form.deptName" readonly placeholder="请选择部门" style="width: 100%" @click="openDeptPicker">
    <template #append>
      <el-button icon="Search" @click="openDeptPicker" />
    </template>
    <template #suffix>
      <el-icon v-if="form.deptName" class="clear-icon" @click.stop="clearDept"><CircleClose /></el-icon>
    </template>
  </el-input>
</el-form-item>
```

#### 4. 脚本方法

```js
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
```

### 通用清除按钮样式

```css
.clear-icon {
  cursor: pointer;
  color: #c0c4cc;
  font-size: 14px;
}
.clear-icon:hover {
  color: #909399;
}
```

## 人员选择联动部门规范

> **强制规范**：凡表单中同时存在「人员」和「部门」字段的场景，选择人员后**必须**自动带出其所在部门（`deptId` + `deptName`），清除人员时**必须**同时清除部门。部门字段设为 `disabled` 只读，不允许单独修改。

- `UserPicker` 组件的 `@confirm` 回调返回的 `user` 对象中已包含 `deptId` 和 `deptName`，直接赋值即可
- 部门字段在模板中使用 `disabled` 属性，明确告知用户该字段由人员选择联动带出
- **禁止**在人员字段使用 `el-input` 手工输入或 `el-select` 下拉选择
- **禁止**在部门字段使用 `DeptPicker` 单独选择（部门必须由人员联动带出）

## reset 函数注意事项

表单重置时，需同时清空 `xxxName` 回显字段：

```js
function reset() {
  form.value = {
    // ... 其他字段
    responsibleId: undefined,
    responsibleName: undefined,
    deptId: undefined,
    deptName: undefined,
  }
  proxy.resetForm('xxxRef')
}
```

## 禁用场景

以下场景**不适用**弹框选择器，保持原有控件：

1. **工具栏筛选下拉**：如看板页面的「负责人筛选」下拉框
2. **只读详情展示**：详情页仅展示 `userName`/`deptName` 文本
3. **表格列展示**：列表中仅显示人员/部门名称

## 已适配模块清单

| 模块 | 页面 | 人员选择 | 部门选择 |
|------|------|---------|---------|
| 设备管理 | equipment/index.vue | ✅ | ✅ |
| 仓库管理 | warehouse/index.vue | ✅ | ✅ |
| 设备-工单 | workorder/index.vue | ✅ | — |
| 设备-保养计划 | pmplan/index.vue | ✅ | — |
| 设备-巡检任务 | inspection/task/index.vue | ✅ | — |
| 设备-巡检路线 | inspection/route/index.vue | — | ✅ |
| 设备-备件出库 | partout/index.vue | ✅ | ✅ |
| 销售-订单 | order/index.vue | ✅ | ✅ |
| 销售-商机 | opportunity/index.vue | ✅ | ✅ |
| 销售-线索 | lead/index.vue | ✅ | ✅ |
| 销售-客户 | customer/index.vue | ✅ | ✅ |
| 销售-合同 | contract/index.vue | ✅ | ✅ |
| 销售-活动 | activity/index.vue | ✅ | ✅ |
| 采购-采购计划 | pms/plan/index.vue | ✅ | 联动带出 |
| 采购-采购申请 | pms/request/index.vue | ✅ | 联动带出 |
| 采购-采购订单 | pms/order/index.vue | ✅ | 联动带出 |
| 采购-采购合同 | pms/contract/index.vue | ✅ | 联动带出 |
| 采购-收货验收 | pms/receive/index.vue | ✅ | 联动带出 |
| 采购-退货管理 | pms/return/index.vue | ✅ | 联动带出 |
| 安全-一企一档-区域 | safety/arch/area/index.vue | ✅ | — |
| 安全-一企一档-特种设备 | safety/arch/equipment/index.vue | ✅ | — |
| 安全-一企一档-人员档案 | safety/arch/worker/index.vue | — | ✅ |
| 安全-一企一档-企业档案 | safety/arch/enterprise/index.vue | ✅ | — |
| 安全-双重预防-风险点 | safety/dualcontrol/risk/index.vue | ✅ | — |
| 安全-双重预防-排查任务 | safety/dualcontrol/task/index.vue | ✅ | — |
| 安全-双重预防-隐患管理 | safety/dualcontrol/hazard/index.vue | ✅ | 联动带出 |
| 安全-应急管理-应急物资 | safety/emergency/material/index.vue | ✅ | — |
| 安全-应急管理-事故管理 | safety/emergency/incident/index.vue | ✅ | — |
| 安全-培训管理-培训记录 | safety/training/record/index.vue | ✅ | — |
| 安全-培训管理-培训计划 | safety/training/plan/index.vue | ✅（多选） | — |
| 质量-体系管理-质量文档 | qms/doc/index.vue | — | ✅ |

---

## 业务实体弹框选择器

除了人员/部门选择外，项目中涉及**供应商、客户、物料**等业务实体的选择，也须使用弹框选择器组件。当关联实体数据量较大（超过50条）或需要展示多列信息辅助选择时，禁止使用 `el-select` 下拉，必须使用弹框选择器。

### 组件清单

| 组件 | 路径 | 用途 | 数据源API |
|------|------|------|-----------|
| `MaterialPicker` | `@/components/MaterialPicker/index.vue` | 物料/产品选择 | `listMaterial` (`/wms/material/list`) |
| `InventoryPicker` | `@/components/InventoryPicker/index.vue` | 库存物料选择（含批次/库位/可用量） | `listInventory` (`/wms/inventory/list`) |
| `SparepartPicker` | `@/components/SparepartPicker/index.vue` | 备件库存台账选择（按仓库库存记录，过滤库存>0） | `listPartLedger` (`/dms/sparepart/stock/list`) |
| `PartPicker` | `@/components/PartPicker/index.vue` | 备件档案选择（备件主数据，如PM计划备件清单） | `listSparepart` (`/dms/sparepart/list`) |
| `WarehousePicker` | `@/components/WarehousePicker/index.vue` | 仓库选择 | `listWarehouse` (`/wms/warehouse/list`) |
| `LocationPicker` | `@/components/LocationPicker/index.vue` | 库位选择（指定仓库下） | `listLocation` (`/wms/warehouse/location/list`) |
| `AreaPicker` | `@/components/AreaPicker/index.vue` | 库区选择（指定仓库下） | `listArea` (`/wms/warehouse/area/list`) |
| `SupplierPicker` | `@/components/SupplierPicker/index.vue` | 供应商选择 | `listSupplier` (`/wms/supplier/list`) |
| `CustomerPicker` | `@/components/CustomerPicker/index.vue` | 客户选择 | `listCustomer` (`/mk/customer/list`) |

### 组件统一设计规范

所有业务实体弹框选择器组件须遵循以下统一设计：

#### 1. 组件 Props

```js
const props = defineProps({
  title: {
    type: String,
    default: '选择XXX'  // 默认标题
  },
  // 可选：过滤条件（如 MaterialPicker 的 materialTypes 限定物料类型）
  // 其他业务过滤参数...
})
```

#### 2. 组件事件

```js
const emit = defineEmits(['confirm'])

// 确认时返回选中实体的关键字段对象
function handleConfirm() {
  if (!selectedId.value) return
  emit('confirm', {
    xxxId: selectedRow.value.xxxId,
    xxxCode: selectedRow.value.xxxCode,
    xxxName: selectedRow.value.xxxName,
    // 其他业务字段...
  })
  visible.value = false
}
```

#### 3. 暴露方法

```js
// 打开弹窗，可选传入当前已选 ID 用于回显
function open(currentId) {
  visible.value = true
  if (currentId) {
    selectedId.value = currentId
  }
}

defineExpose({ open })
```

#### 4. 弹框结构

```vue
<el-dialog v-model="visible" width="860px" append-to-body draggable class="rd-dialog" @open="onOpen">
  <template #header>
    <div class="rd-detail-header">
      <div class="rd-detail-header-icon">
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor"
          stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
          <!-- 业务实体对应图标 -->
        </svg>
      </div>
      <span class="rd-detail-header-title">{{ title }}</span>
    </div>
  </template>

  <div class="xxx-picker">
    <!-- 搜索栏：2~3个搜索条件 + 查询/重置按钮 -->
    <div class="xxx-picker-search">
      <el-input v-model="queryParams.xxxCode" placeholder="编码" clearable size="small"
        style="width: 160px" @keyup.enter="handleQuery">
        <template #prefix><el-icon><Search /></el-icon></template>
      </el-input>
      <el-input v-model="queryParams.xxxName" placeholder="名称" clearable size="small"
        style="width: 200px; margin-left: 8px" @keyup.enter="handleQuery" />
      <el-button type="primary" plain icon="Search" size="small"
        style="margin-left: 8px" @click="handleQuery">查询</el-button>
      <el-button icon="RefreshLeft" size="small" @click="resetQuery">重置</el-button>
    </div>

    <!-- 数据表格：单选radio + 关键列展示 -->
    <div class="xxx-picker-table">
      <el-table ref="tableRef" v-loading="loading" :data="list"
        highlight-current-row @row-click="onRowClick" @row-dblclick="onRowDblClick"
        height="360" size="small">
        <el-table-column width="45" align="center">
          <template #default="{ row }">
            <el-radio :model-value="selectedId" :value="row.xxxId" @click.stop="onRowClick(row)"><span /></el-radio>
          </template>
        </el-table-column>
        <el-table-column label="编码" prop="xxxCode" width="140" show-overflow-tooltip />
        <el-table-column label="名称" prop="xxxName" min-width="180" show-overflow-tooltip />
        <!-- 其他业务列... -->
      </el-table>
    </div>

    <!-- 分页：简洁分页 -->
    <div class="xxx-picker-pager">
      <el-pagination v-model:current-page="queryParams.pageNum"
        v-model:page-size="queryParams.pageSize" :total="total"
        layout="total, prev, pager, next" small @current-change="getList" />
    </div>
  </div>

  <template #footer>
    <el-button @click="visible = false">取 消</el-button>
    <el-button type="primary" @click="handleConfirm" :disabled="!selectedId">确 定</el-button>
  </template>
</el-dialog>
```

#### 5. 统一样式

所有弹框选择器组件使用统一的 scoped 样式（类名按实体替换 `xxx` 即可）：

```scss
.xxx-picker {
  display: flex;
  flex-direction: column;
}

.xxx-picker-search {
  display: flex;
  align-items: center;
  margin-bottom: 12px;
  flex-wrap: wrap;
  gap: 4px;
}

.xxx-picker-table {
  border: 1px solid #ebeef5;
  border-radius: 8px;
  overflow: hidden;

  :deep(.el-table__row) {
    cursor: pointer;
    &:hover > td { background: #f0f7ff; }
  }

  :deep(.el-table__row.is-current > td) {
    background: #e6f0fd;
  }
}

.xxx-picker-pager {
  margin-top: 8px;
  display: flex;
  justify-content: flex-end;
}
```

#### 6. radio 点击交互规范（单选模式）

**关键**：表格中 `el-radio` 的 `@click` 事件必须调用 `onRowClick(row)` 并加 `.stop` 修饰符，否则点击 radio 圆点不会触发选中：

```html
<!-- ✅ 正确：点击 radio 圆点也能选中 -->
<el-radio :model-value="selectedId" :value="row.xxxId" @click.stop="onRowClick(row)"><span /></el-radio>

<!-- ❌ 错误：仅阻止冒泡，不触发选中逻辑，点击 radio 无反应 -->
<el-radio :model-value="selectedId" :value="row.xxxId" @click.stop><span /></el-radio>
```

说明：
- `@click.stop` 阻止事件冒泡到 `@row-click`，避免重复触发
- `="onRowClick(row)"` 确保 radio 圆点点击时也能设置 `selectedId` 和 `selectedRow`
- 表格行本身通过 `@row-click="onRowClick"` 处理点击行选中
- 双击行通过 `@row-dblclick="onRowDblClick"` 直接确认选择

#### 7. 多选模式行点击交互规范（强制）

**问题**：多选模式使用 `el-table` 的 `type="selection"` 列时，如果不绑定 `@row-click` 事件，用户只能点击勾选框才能选中行，点击行数据本身无反应，体验很差。

**强制规范**：多选模式的表格**必须**绑定 `@row-click` 事件，点击行任意位置切换勾选状态。

```html
<!-- ✅ 正确：多选表格绑定 @row-click，点击行任意位置可切换勾选 -->
<el-table
  ref="tableRef"
  :data="list"
  @selection-change="onSelectionChange"
  @row-click="onRowClick"
>
  <el-table-column type="selection" width="45" align="center" />
  <!-- 其他列... -->
</el-table>
```

```js
/** 多选模式：点击行切换勾选 */
function onRowClick(row, column) {
  // 点击勾选框列本身时由 checkbox 处理，避免双重切换
  if (column && column.type === 'selection') return
  if (tableRef.value) tableRef.value.toggleRowSelection(row)
}
```

**关键点**：
- `onRowClick(row, column)` 的第二个参数 `column` 包含列信息，当 `column.type === 'selection'` 时说明用户点击的是勾选框列，此时 el-table 内部已处理切换，必须 `return` 跳过，否则会导致双重切换（勾选又取消）
- 通过 `tableRef.value.toggleRowSelection(row)` 切换行的选中状态
- 此规范适用于所有支持多选模式的弹框选择器组件（如 `RolePicker`、`PositionPicker`、`EquipmentPicker`、`EmployeePicker` 等）

**已适配多选行点击的组件清单**：

| 组件 | 多选模式 | 行点击切换 | 
|------|---------|-----------|
| `RolePicker` | ✅ 始终多选 | ✅ 已适配 |
| `PositionPicker` | ✅ `:multiple="true"` | ✅ 已适配 |
| `EquipmentPicker` | ✅ `:multiple="true"` | ✅ 已适配 |
| `EmployeePicker` | ✅ `:multiple="true"` | ✅ 已适配 |

### 使用规范

#### 1. 引入组件

```js
import SupplierPicker from '@/components/SupplierPicker/index.vue'
```

#### 2. 表单字段改为只读输入框 + 搜索按钮 + 清除按钮

```html
<el-form-item label="供应商" prop="supplierId">
  <el-input v-model="form.supplierName" readonly placeholder="请选择供应商"
    style="width: 100%" @click="openSupplierPicker">
    <template v-if="form.supplierName" #append>
      <el-button icon="CircleClose" @click.stop="clearSupplier" />
    </template>
    <template v-else #append>
      <el-button icon="Search" @click="openSupplierPicker" />
    </template>
  </el-input>
</el-form-item>
```

> **注意**：使用 `#append` 方式放置搜索/清除按钮（而非 `#suffix`），与 BOM 管理产品选择保持一致。当已选择时显示清除按钮（`CircleClose`），未选择时显示搜索按钮（`Search`）。

#### 3. 模板中放置组件（在表单 dialog 之后）

```html
<supplier-picker ref="supplierPickerRef" title="选择供应商" @confirm="onSupplierPickerConfirm" />
```

#### 4. 脚本方法

```js
const supplierPickerRef = ref(null)

/** 打开供应商选择弹窗 */
function openSupplierPicker() {
  supplierPickerRef.value.open(form.value.supplierId)
}

/** 供应商选择确认回调 */
function onSupplierPickerConfirm(supplier) {
  form.value.supplierId = supplier.supplierId
  form.value.supplierName = supplier.supplierName
}

/** 清除供应商 */
function clearSupplier() {
  form.value.supplierId = undefined
  form.value.supplierName = undefined
}
```

#### 5. reset 函数注意事项

```js
function reset() {
  form.value = {
    // ... 其他字段
    supplierId: undefined,
    supplierName: undefined,
  }
  proxy.resetForm('xxxRef')
}
```

### MaterialPicker 特殊用法

`MaterialPicker` 支持 `material-types` 属性限制可选物料类型，常用于 BOM 管理中区分产品选择和物料选择：

```html
<!-- 选择所有物料 -->
<material-picker ref="materialPickerRef" title="选择物料" @confirm="onMaterialPickerConfirm" />

<!-- 仅选择半成品和成品（作为产品） -->
<material-picker ref="productPickerRef" title="选择产品" :material-types="['1','2']" @confirm="onProductPickerConfirm" />
```

`MaterialPicker` 确认时 emit 的数据包含以下字段：

```js
{
  materialId,       // 物料ID
  materialCode,     // 物料编码
  materialName,     // 物料名称
  materialType,     // 物料类型
  specModel,        // 规格型号
  unit,             // 单位
  isBatchManage,    // 是否批次管理（'0'/'1'）
  isExpiryManage    // 是否效期管理（'0'/'1'）
}
```

### InventoryPicker 特殊用法

`InventoryPicker` 用于从**库存列表**中选择物料，与 `MaterialPicker` 的区别在于它返回的是库存记录（包含批次号、库位、可用数量等信息），适用于出库单、移库单等需要基于现有库存操作的场景。

**打开方法**：

```js
// open(warehouseId, currentInventoryId?, excludeIds?)
inventoryPickerRef.value.open(form.value.warehouseId, form.value.inventoryId, [已选inventoryId数组])
```

**使用示例**（出库单明细中选择库存物料）：

```html
<template>
  <inventory-picker ref="inventoryPickerRef" title="选择库存物料" @confirm="onInventoryPickerConfirm" />
</template>

<script setup>
import InventoryPicker from '@/components/InventoryPicker/index.vue'

const inventoryPickerRef = ref(null)
const currentDetailIndex = ref(-1)

function openInventoryPicker(index) {
  if (!form.value.warehouseId) { proxy.$modal.msgWarning('请先选择仓库'); return }
  currentDetailIndex.value = index
  const excludedIds = (form.value.detailList || [])
    .filter((_, i) => i !== index)
    .map(d => d.inventoryId)
    .filter(Boolean)
  inventoryPickerRef.value.open(form.value.warehouseId, form.value.detailList[index].inventoryId, excludedIds)
}

function onInventoryPickerConfirm(inv) {
  const row = form.value.detailList[currentDetailIndex.value]
  row.inventoryId = inv.inventoryId
  row.materialId = inv.materialId
  row.materialCode = inv.materialCode
  row.materialName = inv.materialName
  row.specModel = inv.specModel
  row.unit = inv.unit
  row.batchNo = inv.batchNo || ''
  row.locationId = inv.locationId
  row.locationCode = inv.locationCode
  row.locationName = inv.locationName
  row.availableQty = inv.qty
  row.planQty = inv.qty
}
</script>
```

`InventoryPicker` 确认时 emit 的数据包含以下字段：

```js
{
  inventoryId,    // 库存ID
  materialId,     // 物料ID
  materialCode,   // 物料编码
  materialName,   // 物料名称
  specModel,      // 规格型号
  unit,           // 单位
  batchNo,        // 批次号
  locationId,     // 库位ID
  locationCode,   // 库位编码
  locationName,   // 库位名称
  qty,            // 可用库存数量
  availableQty    // 同 qty（别名）
}
```

### PartPicker 特殊用法

`PartPicker` 用于从**备件档案（主数据）**中选择备件，与 `SparepartPicker` 的区别在于它面向备件主数据（`partId`），不限制库存，适用于 PM 计划备件清单、工单更换备件等场景。

**打开方法**：

```js
// open(currentPartId?, excludedIds?)
// currentPartId：当前行已选备件ID，用于回显
// excludedIds：需排除的备件ID数组（如已被其他行选中的），避免重复选择
partPickerRef.value.open(row.partId, otherSelectedPartIds)
```

**使用示例**（PM计划备件清单明细行中选择备件）：

```html
<template>
  <part-picker ref="partPickerRef" title="选择备件" @confirm="onPartPickerConfirm" />
</template>

<script setup>
import PartPicker from '@/components/PartPicker/index.vue'

const partPickerRef = ref(null)
const partPickerTargetIndex = ref(-1)
const sparePartItems = ref([])

/** 打开备件选择弹窗（index 为 -1 时表示追加新行） */
function openPartPicker(index) {
  partPickerTargetIndex.value = index
  const currentPartId = index >= 0 ? sparePartItems.value[index]?.partId : undefined
  const excludedIds = sparePartItems.value
    .filter((_, i) => i !== index)
    .map(i => i.partId)
    .filter(Boolean)
  partPickerRef.value.open(currentPartId, excludedIds)
}

/** 备件选择确认回调 — 自动带出名称和单位 */
function onPartPickerConfirm(part) {
  const idx = partPickerTargetIndex.value
  if (idx >= 0 && idx < sparePartItems.value.length) {
    const row = sparePartItems.value[idx]
    row.partId = part.partId
    row.partName = part.partName
    row.unit = part.unit || ''
  } else {
    sparePartItems.value.push({ partId: part.partId, partName: part.partName, qty: 1, unit: part.unit || '' })
  }
}

/** 清除行内备件 */
function clearPartPicker(index) {
  const row = sparePartItems.value[index]
  if (row) {
    row.partId = undefined
    row.partName = ''
    row.unit = ''
  }
}
</script>
```

表格行内备件名称列使用只读输入框 + 搜索/清除按钮（与 `SupplierPicker` 表单字段规范一致）：

```html
<el-table-column label="备件名称" min-width="220">
  <template #default="{ row, $index }">
    <el-input :model-value="row.partName" readonly placeholder="请选择备件"
      style="width: 100%" @click="openPartPicker($index)">
      <template v-if="row.partId" #append>
        <el-button icon="CircleClose" @click.stop="clearPartPicker($index)" />
      </template>
      <template v-else #append>
        <el-button icon="Search" @click.stop="openPartPicker($index)" />
      </template>
    </el-input>
  </template>
</el-table-column>
```

`PartPicker` 确认时 emit 的数据包含以下字段：

```js
{
  partId,        // 备件ID
  partCode,      // 备件编号
  partName,      // 备件名称
  partType,      // 备件类别（字典 dms_part_type）
  specModel,     // 规格型号
  unit,          // 单位（字典 wms_unit）
  supplier       // 供应商
}
```

### WarehousePicker 特殊用法

`WarehousePicker` 用于选择仓库，适用于入库单、出库单、移库单等表单中的仓库选择字段。

**打开方法**：

```js
// open(currentWarehouseId?)
warehousePickerRef.value.open(form.value.warehouseId)
```

**使用示例**（出库单表单中选择仓库）：

```html
<template>
  <warehouse-picker ref="warehousePickerRef" title="选择仓库" @confirm="onWarehousePickerConfirm" />
</template>

<script setup>
import WarehousePicker from '@/components/WarehousePicker/index.vue'

const warehousePickerRef = ref(null)

function openWarehousePicker() { warehousePickerRef.value.open(form.value.warehouseId) }
function clearWarehouse() { form.value.warehouseId = undefined; form.value.warehouseName = undefined }
function onWarehousePickerConfirm(warehouse) {
  form.value.warehouseId = warehouse.warehouseId
  form.value.warehouseName = warehouse.warehouseName
}
</script>
```

`WarehousePicker` 确认时 emit 的数据包含以下字段：

```js
{
  warehouseId,    // 仓库ID
  warehouseCode,  // 仓库编码
  warehouseName   // 仓库名称
}
```

### LocationPicker 特殊用法

`LocationPicker` 用于选择指定仓库下的库位，适用于移库单等需要选择目标库位的场景。支持排除源库位（避免源库位和目标库位相同）。

**打开方法**：

```js
// open(warehouseId, currentLocationId?, excludeLocationId?)
locationPickerRef.value.open(form.value.warehouseId, form.value.toLocationId, form.value.fromLocationId)
```

**使用示例**（移库单表单中选择目标库位）：

```html
<template>
  <location-picker ref="locationPickerRef" title="选择目标库位" @confirm="onLocationPickerConfirm" />
</template>

<script setup>
import LocationPicker from '@/components/LocationPicker/index.vue'

const locationPickerRef = ref(null)

function openLocationPicker() {
  if (!form.value.warehouseId) { proxy.$modal.msgWarning('请先选择仓库'); return }
  locationPickerRef.value.open(form.value.warehouseId, form.value.toLocationId, form.value.fromLocationId)
}
function clearLocation() {
  form.value.toLocationId = undefined
  form.value.toLocationCode = undefined
  form.value.toLocationName = undefined
}
function onLocationPickerConfirm(loc) {
  form.value.toLocationId = loc.locationId
  form.value.toLocationCode = loc.locationCode
  form.value.toLocationName = loc.locationName
}
</script>
```

`LocationPicker` 确认时 emit 的数据包含以下字段：

```js
{
  locationId,     // 库位ID
  locationCode,   // 库位编码
  locationName    // 库位名称
}
```

### AreaPicker 特殊用法

`AreaPicker` 用于选择指定仓库下的库区，适用于盘点单等需要指定盘点范围到库区级别的场景。

**打开方法**：

```js
// open(warehouseId, currentAreaId?)
areaPickerRef.value.open(form.value.warehouseId, form.value.areaId)
```

**使用示例**（盘点单表单中选择库区）：

```html
<template>
  <area-picker ref="areaPickerRef" title="选择库区" @confirm="onAreaPickerConfirm" />
</template>

<script setup>
import AreaPicker from '@/components/AreaPicker/index.vue'

const areaPickerRef = ref(null)

function openAreaPicker() {
  if (!form.value.warehouseId) { proxy.$modal.msgWarning('请先选择仓库'); return }
  areaPickerRef.value.open(form.value.warehouseId, form.value.areaId)
}
function clearArea() {
  form.value.areaId = undefined
  form.value.areaName = undefined
}
function onAreaPickerConfirm(area) {
  form.value.areaId = area.areaId
  form.value.areaName = area.areaName
}
</script>
```

`AreaPicker` 确认时 emit 的数据包含以下字段：

```js
{
  areaId,     // 库区ID
  areaCode,    // 库区编码
  areaName     // 库区名称
}
```

### 何时使用弹框选择器 vs el-select

| 场景 | 控件 | 原因 |
|------|------|------|
| 供应商选择（入库单、采购单等） | `SupplierPicker` 弹框 | 供应商数据量大，需展示编码/名称/类型/联系人等多列信息 |
| 客户选择（销售订单、合同等） | `CustomerPicker` 弹框 | 客户数据量大，需展示编号/名称/等级/状态等多列信息 |
| 物料/产品选择（BOM、入库明细等） | `MaterialPicker` 弹框 | 物料数据量大，需展示编码/名称/类型/规格/单位等多列信息 |
| 仓库选择（入库单、出库单、移库单等） | `WarehousePicker` 弹框 | 统一弹框选择交互，支持编码/名称/状态多列展示 |
| 目标库位选择（移库单等） | `LocationPicker` 弹框 | 需指定仓库下选择库位，排除源库位，支持编码/名称/类型多列展示 |
| 库区选择（盘点单等） | `AreaPicker` 弹框 | 需指定仓库下选择库区，支持编码/名称/状态多列展示 |
| 入库类型/状态等字典选择 | `el-select` | 固定字典项，数据量极小 |
| 工具栏筛选下拉 | `el-select` | 筛选场景，非表单选择 |

### 业务实体弹框选择器已适配清单

| 模块 | 页面 | 供应商选择 | 客户选择 | 物料选择 | 库存选择 | 仓库选择 | 库位选择 |
|------|------|-----------|---------|---------|---------|---------|---------|
| 仓库管理 | inbound/index.vue | ✅ | — | ✅（入库明细） | — | ✅ | — |
| 仓库管理 | outbound/index.vue | — | — | — | ✅（出库明细） | ✅ | — |
| 仓库管理 | move/index.vue | — | — | — | ✅（移库选择） | ✅ | ✅（目标库位） |
| 仓库管理 | stocktake/index.vue | — | — | — | — | ✅ | ✅（库区） |
| 生产管控 | bom/index.vue | — | — | ✅（物料+产品） | — |
| 生产管控 | workorder/index.vue | — | — | ✅ | — |
| 生产管控 | issue/index.vue | — | — | ✅ | — |
| 生产管控 | demand/index.vue | — | — | ✅ | — |
| 营销管理 | order/index.vue | — | ✅ | — | — |
| 营销管理 | contract/index.vue | — | ✅ | — | — |

---

## 多选用户选择弹窗规范（角色授权场景）

> 适用场景：角色管理「分配用户」等需要**批量多选用户**的弹窗（参考实现：`views/system/role/selectUser.vue`）。单选人员场景继续使用 `UserPicker`。

### 布局结构

```
rd-dialog（统一弹窗头：rd-detail-header-icon + 标题）
└─ .picker-body（flex）
   ├─ 左侧：组织机构树面板（220px，标题栏 + 部门搜索 + el-tree）
   └─ 右侧：搜索栏 + 用户表格 + 底部（已选标签 + 简洁分页）
```

- 弹窗宽度 ≥ 960px，`draggable`，`append-to-body`。
- 左侧树面板与 `UserPicker` 一致：浅灰背景、30px 节点行高、hover/选中高亮、细滚动条。
- 部门树节点必须使用「图标设计规范」中的渐变徽标：公司级（顶层）蓝色 `OfficeBuilding`、部门级（有子节点）琥珀色 `Folder`、叶子节点绿色 `Document`；徽标 20×20px、圆角 5px、白色 12px 图标。

### 搜索与过滤

1. 搜索栏仅保留有业务意义的条件：**用户名称、用户昵称**（`size="small"`、前缀图标、回车触发查询）+ 查询/重置按钮。
2. **禁止**在弹窗搜索栏和表格中出现：手机号码、邮箱、状态列——这些字段对选择决策无意义，且会挤占关键列宽度（昵称、部门、岗位）。
3. 点击部门节点按 `deptId` 过滤（后端须覆盖下级部门：`u.dept_id = ? OR find_in_set(?, ancestors)`）；再次点击同一节点取消过滤。

### 表格列

标准列：用户名称、用户昵称、部门、岗位、创建时间。

### 多选交互（强制规范）

> **关键坑**：Element Plus 的 `type="selection"` 内置勾选列会**忽略 `#header` 自定义插槽**，且其表头勾选框的半选/选中状态按「保留集整体」计算——只要有任何跨页保留项，切换部门/分页后表头就会误显蓝色半选。**因此多选选择器禁止使用内置 selection 列，必须自管理勾选列。**

```html
<el-table :data="userList" row-key="userId" @row-click="clickRow" height="360" size="small">
  <el-table-column width="55" align="center">
    <template #header>
      <!-- 表头状态只反映当前列表页 -->
      <el-checkbox :model-value="isPageAllSelected" :indeterminate="isPageIndeterminate" @change="togglePageAll" />
    </template>
    <template #default="scope">
      <el-checkbox :model-value="selectedIds.has(scope.row.userId)"
        @change="val => toggleRow(scope.row, val)" @click.stop />
    </template>
  </el-table-column>
  <!-- 数据列... -->
</el-table>
```

```js
const selectedUsers = ref([])                       // 唯一数据源：跨页/跨部门保留
const selectedIds = computed(() => new Set(selectedUsers.value.map(u => u.userId)))
const pageSelectedCount = computed(() => userList.value.filter(u => selectedIds.value.has(u.userId)).length)
const isPageAllSelected = computed(() => userList.value.length > 0 && pageSelectedCount.value === userList.value.length)
const isPageIndeterminate = computed(() => pageSelectedCount.value > 0 && pageSelectedCount.value < userList.value.length)

function clickRow(row) { toggleRow(row, !selectedIds.value.has(row.userId)) }
function toggleRow(row, val) {
  const idx = selectedUsers.value.findIndex(u => u.userId === row.userId)
  if (val && idx === -1) selectedUsers.value.push(row)
  else if (!val && idx !== -1) selectedUsers.value.splice(idx, 1)
}
function togglePageAll(val) { userList.value.forEach(row => toggleRow(row, val)) }   // 表头=全选当前页
```

行为约定：

| 交互 | 要求 |
|------|------|
| 跨部门/跨页保留 | 勾选状态存入 `selectedUsers` 集合，切换部门、搜索、翻页均不丢失；回到原部门/页时复选框恢复勾选 |
| 表头勾选框 | 全选/取消全选**仅当前页**；状态（√/半选/空白）只由当前页数据驱动 |
| 已选计数 | 底部绿色标签「已选 N 人」，可一键清空 |
| 顶部批量按钮 | **禁止**额外「全选当前结果」类按钮，全选统一由表头勾选框完成（翻页逐页全选即可） |
| 确定按钮 | 未选任何项时禁用；打开弹窗时清空上一轮选择 |
| 行点击 | 点击行等效勾选切换；复选框 `@click.stop` 防止双重触发 |

### 后端接口约定（未分配/可分配用户查询）

1. **排除系统管理员**：`u.user_id != 1 AND u.user_name != 'admin'`。
2. **仅返回正常状态用户**：`u.status = '0'`（弹窗不展示状态列，禁止把禁用用户带出）。
3. **过滤条件**须支持：`userName`、`nickName` 模糊、`phonenumber`、`deptId`（含下级部门）。
4. **岗位列**：`select GROUP_CONCAT(p.post_name) from sys_user_post up left join sys_post p on up.post_id = p.post_id where up.user_id = u.user_id as post_name`，复用 `SysUserResult` 的 `postName` 映射；同时返回 `d.dept_name` 用于部门列展示。

## 图标选择器规范（流程分类管理场景）

### 概述

表单中「图标」字段（如流程分类管理页 `views/flowable/category/index.vue`）统一使用**预置图标网格选择器**实现，禁止使用自由文本输入或无预览的纯下拉。

### 实现要点

1. **数据存储**：图标以 Element Plus 图标**组件名字符串**存储（如 `Coin`、`User`、`Document`），存于业务字段（流程分类存字典 `flowable_category` 的 `css_class` 列）。
2. **浏览弹框选择（强制）**：表单图标字段**不得内联平铺全部图标**，必须展示「当前图标预览 + 浏览按钮」，点击打开独立的图标选择弹窗（`el-dialog`，append-to-body），网格呈现（`grid-template-columns:repeat(6, 1fr); gap:8px`，每格 44px 高、圆角 8px），支持单击选中高亮、双击直接确认、确定/取消按钮。
3. **动态渲染**：列表/徽标处用 `<component :is="iconComp(name)">` 渲染；须维护「组件名 → 组件」映射表并对未知名称兜底为 `Document`。
4. **默认值**：新建时默认 `Document`，避免空图标。
5. **列表展示**：图标列使用统一圆角底徽（`width/height:32px; border-radius:8px; background:var(--brand-50); color:var(--brand-600)`）。

### 已适配模块

| 模块 | 页面 | 存储字段 |
|------|------|----------|
| 流程管理 | `flowable/category/index.vue` | `sys_dict_data.css_class`（字典 flowable_category） |

### 业务实体弹框选择器补充：从已有表单复制（流程表单管理）

| 模块 | 页面 | 选择器 |
|------|------|--------|
| 流程管理 | `flowable/form/index.vue`（新建自定义表单 → 从已有表单复制） | 表单选择弹框 |

实现要点（对齐本规范通用模式）：
1. **展示态**：只读输入框显示已选表单名 + 「浏览」按钮；已选后输入框后缀提供清除图标。
2. **弹框**：搜索框（名称模糊，回车/按钮触发）+ 表格（序号/表单名称/表单描述/字段数/创建时间），`max-height:360` 内滚动，`highlight-current-row` 单击选中、**双击行直接确认**，底部「确定（未选中禁用）/取消」。
3. **数据拉取时机**：确认选择时**立即**取回源表单 `fieldsJson` 暂存于表单数据（`copyFieldsJson`），保存时直接提交——避免保存时的二次请求失败导致字段复制丢失。
4. **排除自身**：编辑场景下拉列表需排除当前表单。

---

## 流程表单浏览按钮（FormBrowse）

> 参照泛微 e-cology 的「浏览按钮」：流程表单里的字段不再自己实现一套选择弹窗，而是**在设计器里给字段指定数据源**，运行态统一渲染成「只读输入框 + 搜索按钮 + 清除图标」，点击后直接复用已有的弹框选择器组件。

### 1. 组成

| 文件 | 职责 |
|------|------|
| `@/components/FormBrowse/sources.js` | 数据源注册表：数据源 ↔ 选择器组件 ↔ 打开参数/确认取值的映射 |
| `@/components/FormBrowse/index.vue` | 唯一浏览按钮控件：只读输入框 + 搜索按钮 + 清除图标，内部挂载对应选择器 |
| `@/components/FormGridControl.js` | 网格表单控件映射，`rtype === 'browse'` 时渲染 `FormBrowse` |
| `@/components/FormGridRender.vue` | 网格运行态渲染，主表/明细表都透传 `__id` 伴生值 |
| `@/views/flowable/launch/index.vue`、`@/views/flowable/handle/dyn-field.js` | 发起页 / 办理页的动态字段控件，同样渲染 `FormBrowse` |
| `flowable/form/index.vue`、`flowable/form/components/FormFieldsEditor.vue` | 表单设计器：字段属性里配置 `browseType`（数据源）与 `browseMultiple`（多选） |
| `flowable/form/designer/PropPanel.vue` | 设计器属性面板：只读展示「数据源 · 单选/多选」 |

约束：**浏览按钮只有一个实现**。业务页面不得为流程表单另写浏览弹窗；历史那种「通用表格弹窗 + keyword 查列表」的做法已废弃（接口不认 `keyword`，等于全量拉 200 条，且存的是编码/ID，回显出来是编码而不是名称）。

### 2. 数据源清单

| key | 名称 | 选择器组件 | 多选 |
|-----|------|-----------|------|
| `user` | 人员 | `UserPicker` | ✅ |
| `dept` | 部门 | `DeptPicker` | ✅ |
| `post` | 岗位 | `PositionPicker` | ✅ |
| `role` | 角色 | `RolePicker` | 强制多选 |
| `customer` | 客户 | `CustomerPicker` | — |
| `supplier` | 供应商 | `SupplierPicker` | — |
| `material` | 物料 | `MaterialPicker` | — |
| `equipment` | 设备 | `EquipmentPicker` | ✅ |
| `contract` | 合同 | `ContractPicker` | — |
| `warehouse` | 仓库 | `WarehousePicker` | — |
| `part` | 备件 | `PartPicker` | — |
| `product` | 产品 | `PdmProductPicker` | — |
| `project` | 项目 | `BidProjectPicker` | — |

「多选」列由注册表的 `multiple` / `alwaysMultiple` 决定：设计器里开关是否可用、是否强制打开，都读这两个字段，不在 UI 里硬编码数据源名单。

### 3. 字段配置

字段定义里与浏览按钮相关的键：

```js
{
  field: 'applicant', label: '申请人',
  form: 'browse',          // 控件形态：浏览按钮
  dtype: 'text',           // 存储类型：名称是字符串
  browseType: 'user',      // 数据源，取 sources.js 的 key
  browseMultiple: false,   // 是否多选（角色恒为 true）
  length: 1000             // 名称串可能较长，默认 1000
}
```

设计器交互约定：

- 控件选「浏览按钮」后，字段属性行同时出现「数据源」下拉 + 「多选」开关；
- 切换数据源时按新数据源的能力纠正开关：不支持多选则关且置灰（提示「仅支持单选」），强制多选则开且置灰（提示「仅支持多选」）；
- 未配置 `browseType` 的历史字段按 `user` 兜底。

### 4. 存储口径（重要）

| 键 | 内容 | 用途 |
|----|------|------|
| `{field}` | 名称；多选用「、」连接 | 详情、打印、列表、流程时间轴直接展示，无需再查主数据 |
| `{field}__id` | 主键 ID，逗号分隔 | 仅用于再次打开弹框时回显高亮 |

- 两个键由 `FormBrowse` **同时写入、同时清除**，业务代码不要单独维护其中一个。
- 明细表同口径（`row[field]` + `row[field + '__id']`）。
- 明细数据提交前剔除 `__` 前缀键（`FormGridRender.getDetailData()` 已处理），避免脏字段入库。
- 之所以存名称而不是 ID：展示层（详情/打印/待办列表）不必为了一个字段回调主数据接口；ID 只服务于回显，丢失也不影响展示。

### 5. 生效范围

| 场景 | 入口 | 状态 |
|------|------|------|
| 流程发起（网格表单） | `flowable/launch/index.vue` → `FormGridRender` → `FormGridControl` | ✅ 主表 + 明细 |
| 流程发起（非网格 / 动态字段） | `flowable/launch/index.vue` 内 `DynField` | ✅ |
| 流程办理（审批节点） | `flowable/handle/index.vue` → `dyn-field.js` | ✅ |
| 表单设计器 | `form/index.vue`、`FormFieldsEditor.vue`、`PropPanel.vue` | ✅ 可配置、可预览口径 |
| 详情 / 打印 | `FormGridRender` 只读分支 | 纯文本回显名称 |

### 6. 新增数据源

只需在 `sources.js` 的 `BROWSE_SOURCES` 登记一项，无需改任何渲染逻辑：

```js
BROWSE_SOURCES.pricelist = {
  label: '价目表',
  multiple: false,                                       // 是否放开多选
  component: defineAsyncComponent(() => import('@/components/PriceListPicker/index.vue')),
  buildProps: () => ({ title: '选择价目表' }),            // 传给选择器的 props
  openArgs: ids => (ids.length ? [num(ids[0])] : []),    // 调 open() 的参数（回显用）
  pick: r => ({ id: r.priceId, name: r.priceName })      // 确认对象 → { id, name }
}
```

`openArgs` 需要适配各选择器的历史签名（不统一）：多数是 `open(id)` / `open([ids])`，`CustomerPicker` 是 `open(id, name)`，`EquipmentPicker` 多选是 `open(null, rows)`，`PositionPicker` 单选/多选回调字段名也不同——这些差异全部收敛在注册表里，`FormBrowse` 只认 `{ id, name }`。

### 7. 降级与边界

1. `browseType` 指向已下线数据源时，降级为可编辑输入框（不吞掉用户已存的值）。
2. 选择器全部 `defineAsyncComponent` 懒加载，首屏不引入 13 个 Picker。
3. `disabled` 态（只读节点、只读列）不可打开弹窗，也不显示清除图标。
4. 回显 ID 缺失时弹窗正常打开但不预选，确认后重新写回 `__id`。
