# 查询列表页面开发规范

## 概述

本文档定义了采购管理/采购订单执行/退货管理页面的优化规范，作为所有查询列表页面的标准样式布局参考。

---

## 1. 页面结构

### 1.1 整体布局

```vue
<template>
  <div class="app-container {module}-{page}-page">
    <!-- 筛选条件卡片 -->
    <div class="surface filter-card" v-show="showSearch">
      <!-- 筛选内容 -->
    </div>

    <!-- 数据列表卡片 -->
    <div class="surface">
      <!-- 状态标签栏 -->
      <div class="status-tabs">
        <!-- 状态筛选按钮 -->
      </div>

      <!-- 工具栏 -->
      <div class="toolbar">
        <!-- 操作按钮 -->
      </div>

      <!-- 表格 -->
      <div class="table-wrap">
        <el-table>...</el-table>
      </div>

      <!-- 分页 -->
      <div class="pagination-container">
        <el-pagination>...</el-pagination>
      </div>
    </div>
  </div>
</template>
```

### 1.2 移除顶部标题区

- **禁止**使用 `page-head` 区域显示页面标题和描述
- 页面标题通过路由/菜单显示，不在页面内容区重复展示

---

## 2. 筛选条件区域

### 2.1 布局规范

```vue
<div class="surface filter-card" v-show="showSearch">
  <div class="filter-head">
    <div class="filter-title">
      <span class="glyph"></span> 筛选条件
    </div>
    <a class="adv-link" :class="{ 'is-open': showAdvanced }" @click.prevent="showAdvanced = !showAdvanced">
      <span>{{ showAdvanced ? '收起' : '高级筛选' }}</span>
      <el-icon class="chev"><ArrowDown /></el-icon>
    </a>
  </div>
  <div class="filter-bar">
    <!-- 筛选字段 -->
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
```

### 2.2 筛选条件选取规范（**重要**）

列表页面的筛选条件**不应只提供少量条件**，而应尽可能将表格中的数据列都作为筛选条件，方便用户从多维度快速定位数据。

#### 2.2.1 核心原则

**应作为筛选条件的列**：将表格中所有适合筛选的数据列都提供为查询条件，包括但不限于：

| 列类型 | 是否作为筛选条件 | 控件类型 | 说明 |
|-------|----------------|---------|------|
| 编号/单号类（如：演练编号、事故编号） | ✅ 是 | `el-input` 文本输入 | 模糊匹配 |
| 名称类（如：演练名称、物资名称） | ✅ 是 | `el-input` 文本输入 | 模糊匹配 |
| 字典/枚举类（如：演练类型、事故等级、预案级别） | ✅ 是 | `el-select` 下拉选择 | 精确匹配，使用字典数据源 |
| 日期类（如：演练日期、发生时间、生效日期） | ✅ 是 | `el-date-picker` 日期范围 | 范围查询（begin/end） |
| 人员类（如：演练指挥、报告人、管理人） | ✅ 是 | `el-input` 文本输入 | 模糊匹配 |
| 地点/位置类（如：演练地点、事故地点、存放位置） | ✅ 是 | `el-input` 文本输入 | 模糊匹配 |
| 状态类（如：正常/停用） | ✅ 是 | `el-select` 下拉选择 | 精确匹配 |
| 编号/版本类（如：版本号、备案号） | ✅ 是 | `el-input` 文本输入 | 模糊匹配 |
| **数字/数量类**（如：参与人数、伤亡人数） | ❌ 否 | — | 不作为筛选条件 |
| **金额/ monetary类**（如：经济损失） | ❌ 否 | — | 不作为筛选条件 |
| 长文本/描述类（如：事故描述、演练评估） | ❌ 否 | — | 不作为筛选条件（不适合模糊搜索） |
| 附件类 | ❌ 否 | — | 不作为筛选条件 |

#### 2.2.2 筛选条件数量要求

- **最低要求**：每个列表页面**至少提供 5 个以上**筛选条件（含高级筛选中的条件）
- 如果表格数据列较少（扣除数字、金额、长文本后不足5个），应尽可能将所有适合的列都作为筛选条件
- **禁止**只提供 2~3 个筛选条件就结束开发，这严重影响了用户体验

#### 2.2.3 日期范围查询规范

日期类筛选条件统一使用**日期范围选择器**（`type="daterange"`），而非单个日期选择：

```vue
<!-- ✅ 正确：使用日期范围 -->
<div class="field">
  <label>演练日期</label>
  <div class="control">
    <el-date-picker v-model="dateRange" type="daterange" range-separator="-"
      start-placeholder="开始日期" end-placeholder="结束日期"
      value-format="YYYY-MM-DD" style="width: 100%" />
  </div>
</div>
```

```javascript
const dateRange = ref([])
// 搜索时通过 addDateRange 将日期范围转为 params.beginXxx / params.endXxx
function handleQuery() {
  showAdvanced.value = false
  proxy.addDateRange(queryParams.value, dateRange.value)
  queryParams.value.pageNum = 1
  getList()
}
// 重置时清空日期范围
function resetQuery() {
  // ...清空其他字段...
  dateRange.value = []
  queryParams.value.params = {}
  handleQuery()
}
```

#### 2.2.4 重置按钮实现规范（**强制**）

筛选条件卡片使用自定义 `label + control` 布局（非 `el-form-item prop`），**页面上不存在 `queryRef` 表单实例**，因此 `proxy.resetForm('queryRef')` 无效。重置必须**显式重建 `queryParams` 整体对象**，并同步清空日期范围等独立筛选状态：

```javascript
// ✅ 正确：显式重建 queryParams（字段列表必须与 queryParams 初始定义一致），pageNum 归 1
function resetQuery() {
  queryParams.value = { pageNum: 1, pageSize: queryParams.value.pageSize,
    title: undefined, noticeType: undefined, /* ...与初始定义一致的全部筛选字段... */ params: {} }
  dateRange.value = []          // 清空独立维护的日期范围
  activeTab.value = 'all'       // 如有状态标签栏，一并还原
  getList()
}
```

```javascript
// ❌ 禁止：依赖 resetForm('queryRef')（该 ref 不存在，字段不会被清空）
// ❌ 禁止：仅清空 queryParams.value.params（业务筛选字段仍残留）
function resetQuery() {
  proxy.resetForm('queryRef')
  queryParams.value.params = {}
  dateRange.value = []
  handleQuery()
}
```

新增列表页时，重置函数必须覆盖：①全部查询字段 ②日期范围 ③状态标签 ④排序条件复位（`params.orderByColumn/isAsc`，如页面有排序）。

#### 2.2.5 后端 Mapper 配套要求

前端新增筛选条件后，**必须同步更新后端 Mapper XML**，在 `selectXxxList` 查询中添加对应的 `<if>` 条件：

```xml
<!-- 文本类字段：模糊匹配 -->
<if test="drillLocation != null and drillLocation != ''">
  AND drill_location LIKE CONCAT('%', #{drillLocation}, '%')
</if>

<!-- 日期范围字段：使用 params.beginXxx / params.endXxx -->
<if test="params.beginDrillDate != null and params.beginDrillDate != ''">
  AND drill_date &gt;= #{params.beginDrillDate}
</if>
<if test="params.endDrillDate != null and params.endDrillDate != ''">
  AND drill_date &lt;= #{params.endDrillDate}
</if>
```

#### 2.2.6 筛选条件排列顺序

筛选条件的排列应遵循**高频优先**原则，将最常用的筛选条件放在前面（默认显示的4个）：

1. **名称/编号类**（最常用，放在前2个）
2. **类型/等级/状态等字典类**（常用，放在第3~4个）
3. **日期范围类**（较常用，可放默认或高级筛选）
4. **人员/地点等文本类**（使用频率较低，放高级筛选）
5. **其他辅助字段**（使用频率最低，放高级筛选最后）

### 2.3 筛选字段布局规范

- 筛选区域使用 4 列网格布局：`grid-template-columns: repeat(4, minmax(0,1fr))`
- 每个字段使用统一的 `.field` 样式

#### 2.3.1 高级筛选使用规则（**重要**）

高级筛选的设计目的是**当查询条件总数超过一行（4个）时，将多出的条件折叠隐藏**，而不是将少量条件折叠。

| 查询条件总数 | 高级筛选 | 说明 |
|-------------|---------|------|
| ≤ 4 个 | ❌ 不使用 | 所有条件默认全部显示，**不显示**"高级筛选"链接，**不定义** `showAdvanced` 变量 |
| > 4 个 | ✅ 使用 | 前 4 个条件默认显示，第 5 个及之后的条件使用 `v-show="showAdvanced"` 控制显隐 |

**判断流程**：
1. 统计页面所有查询条件总数
2. 如果总数 ≤ 4：所有条件直接放在 `filter-bar` 中，不添加 `adv-link` 链接，不定义 `showAdvanced` 变量
3. 如果总数 > 4：前 4 个条件直接显示，第 5 个起使用 `v-show="showAdvanced"`，添加 `adv-link` 高级筛选链接

#### 2.3.2 条件数 ≤ 4 时（不使用高级筛选）

```vue
<!-- filter-head 只包含标题，不包含 adv-link -->
<div class="filter-head">
  <div class="filter-title"><span class="glyph"></span> 筛选条件</div>
</div>
<div class="filter-bar">
  <!-- 所有条件直接显示，无 v-show="showAdvanced" -->
  <div class="field">
    <label>条件1</label>
    <div class="control">...</div>
  </div>
  <div class="field">
    <label>条件2</label>
    <div class="control">...</div>
  </div>
  <!-- ...最多4个 -->
</div>
```

```javascript
// 不定义 showAdvanced 变量
// handleQuery 中不操作 showAdvanced
function handleQuery() { queryParams.value.pageNum = 1; getList() }
```

#### 2.3.3 条件数 > 4 时（使用高级筛选）

```vue
<!-- filter-head 包含标题和 adv-link -->
<div class="filter-head">
  <div class="filter-title"><span class="glyph"></span> 筛选条件</div>
  <a class="adv-link" :class="{ 'is-open': showAdvanced }" @click.prevent="showAdvanced = !showAdvanced">
    <span>{{ showAdvanced ? '收起' : '高级筛选' }}</span>
    <el-icon class="chev"><ArrowDown /></el-icon>
  </a>
</div>
<div class="filter-bar">
  <!-- 前4个条件直接显示 -->
  <div class="field">
    <label>条件1</label>
    <div class="control">...</div>
  </div>
  <!-- ...前4个 -->
  <!-- 第5个起使用 v-show="showAdvanced" -->
  <div class="field" v-show="showAdvanced">
    <label>条件5</label>
    <div class="control">...</div>
  </div>
  <!-- ...更多 -->
</div>
```

```javascript
const showAdvanced = ref(false)
// 搜索时收起高级筛选
function handleQuery() { showAdvanced.value = false; queryParams.value.pageNum = 1; getList() }
```

### 2.4 按钮规范

- **重置按钮**: `<el-button icon="RefreshLeft" @click="resetQuery">重置</el-button>`
- **搜索按钮**: `<el-button type="primary" icon="Search" @click="handleQuery">搜索</el-button>`
- 使用 Element Plus 标准按钮，不使用自定义样式按钮

---

## 3. 状态标签栏

### 3.1 布局规范

```vue
<div class="status-tabs">
  <div class="tabs-track">
    <button class="status-tab" :class="{ 'is-active': activeStatusTab === 'all' }" @click="handleStatusTabClick('all')">
      <span class="dot"></span>
      <span>全部</span>
      <span class="count">{{ statusCounts.all }}</span>
    </button>
    <button v-for="s in statusTabList" :key="s.value"
      class="status-tab"
      :class="[statusTabClass(s.value), { 'is-active': activeStatusTab === s.value }]"
      @click="handleStatusTabClick(s.value)">
      <span class="dot"></span>
      <span>{{ s.label }}</span>
      <span class="count">{{ statusCounts[s.value] || 0 }}</span>
    </button>
  </div>
  <button class="tip-pill" @click="showStatusHelp = true">
    <el-icon><WarningFilled /></el-icon>
    <span>业务操作说明</span>
  </button>
</div>
```

### 3.2 状态标签样式规范

#### 3.2.1 结构要求

每个状态标签必须包含三个元素：
- **状态指示点** (`.dot`): 6px 圆点，表示状态颜色
- **状态名称**: 状态文字描述
- **数量徽章** (`.count`): 显示该状态的记录数

```vue
<button class="status-tab" :class="[statusTabClass(s.value), { 'is-active': activeStatusTab === s.value }]">
  <span class="dot"></span>
  <span>{{ s.label }}</span>
  <span class="count">{{ statusCounts[s.value] || 0 }}</span>
</button>
```

#### 3.2.2 CSS 样式规范

```css
/* ===== Status Tabs 容器 ===== */
.{module}-{page}-page .status-tabs { 
  display: flex; 
  align-items: center; 
  gap: 12px; 
  padding: 6px 10px 6px 12px; 
  border-bottom: 1px solid var(--ink-200); 
  background: #fff; 
}

.{module}-{page}-page .tabs-track { 
  display: flex; 
  align-items: center; 
  gap: 4px; 
  flex: 1; 
  min-width: 0; 
  overflow-x: auto; 
  scrollbar-width: none; 
}

.{module}-{page}-page .tabs-track::-webkit-scrollbar { 
  display: none; 
}

/* ===== Status Tab 按钮 ===== */
.{module}-{page}-page .status-tab { 
  display: inline-flex; 
  align-items: center; 
  gap: 6px; 
  height: 32px; 
  padding: 0 12px; 
  border-radius: var(--r-sm); 
  font-size: 14px; 
  color: var(--ink-500); 
  cursor: pointer; 
  user-select: none; 
  transition: all .15s var(--ease-out); 
  white-space: nowrap; 
  border: 1px solid transparent; 
  background: transparent; 
}

.{module}-{page}-page .status-tab .dot { 
  width: 6px; 
  height: 6px; 
  border-radius: 50%; 
  background: var(--ink-300); 
}

.{module}-{page}-page .status-tab .count { 
  font-size: 12px; 
  font-weight: 600; 
  padding: 1px 6px; 
  border-radius: 999px; 
  background: var(--ink-100); 
  color: var(--ink-500); 
  min-width: 18px; 
  text-align: center; 
  line-height: 1.4; 
  font-feature-settings: "tnum" 1; 
}

/* 悬停状态 */
.{module}-{page}-page .status-tab:hover { 
  background: var(--ink-50); 
  color: var(--ink-700); 
}

/* 激活状态 */
.{module}-{page}-page .status-tab.is-active { 
  background: var(--brand-50); 
  color: var(--brand-700); 
  font-weight: 600; 
  border-color: var(--brand-200); 
}

.{module}-{page}-page .status-tab.is-active .count { 
  background: var(--brand-600); 
  color: #fff; 
}

.{module}-{page}-page .status-tab.is-active .dot { 
  background: var(--brand-500); 
}
```

#### 3.2.3 状态颜色映射

每个业务状态必须定义对应的 CSS 类，确保视觉一致性：

| 状态类型 | CSS 类 | 圆点颜色 | Count 背景(非激活) | Count 背景(激活) |
|---------|--------|---------|-------------------|-----------------|
| 草稿/待处理 | `.tab-draft` | amber-500 | amber-50 | amber-500 |
| 审核中 | `.tab-audit` | blue-500 | blue-50 | blue-500 |
| 已通过/已完成 | `.tab-approved`, `.tab-done` | green-500 | green-50 | green-500 |
| 已驳回 | `.tab-reject` | red-500 | red-50 | red-500 |
| 已作废 | `.tab-void` | ink-400 | ink-100 | ink-400 |
| 部分处理 | `.tab-partial` | violet-500 | violet-50 | violet-500 |

```css
/* 草稿 */
.{module}-{page}-page .status-tab.tab-draft .dot { background: var(--amber-500); }
.{module}-{page}-page .status-tab.tab-draft .count { background: var(--amber-50); color: var(--amber-700); }
.{module}-{page}-page .status-tab.is-active.tab-draft .count { background: var(--amber-500); color: #fff; }

/* 审核中 */
.{module}-{page}-page .status-tab.tab-audit .dot { background: var(--blue-500); }
.{module}-{page}-page .status-tab.tab-audit .count { background: var(--blue-50); color: var(--blue-700); }
.{module}-{page}-page .status-tab.is-active.tab-audit .count { background: var(--blue-500); color: #fff; }

/* 已通过/已完成 */
.{module}-{page}-page .status-tab.tab-approved .dot,
.{module}-{page}-page .status-tab.tab-done .dot { background: var(--green-500); }
.{module}-{page}-page .status-tab.tab-approved .count,
.{module}-{page}-page .status-tab.tab-done .count { background: var(--green-50); color: var(--green-700); }
.{module}-{page}-page .status-tab.is-active.tab-approved .count,
.{module}-{page}-page .status-tab.is-active.tab-done .count { background: var(--green-500); color: #fff; }

/* 已驳回 */
.{module}-{page}-page .status-tab.tab-reject .dot { background: var(--red-500); }
.{module}-{page}-page .status-tab.tab-reject .count { background: var(--red-50); color: var(--red-700); }
.{module}-{page}-page .status-tab.is-active.tab-reject .count { background: var(--red-500); color: #fff; }

/* 已作废 */
.{module}-{page}-page .status-tab.tab-void .dot { background: var(--ink-400); }

/* 部分处理 */
.{module}-{page}-page .status-tab.tab-partial .dot { background: var(--violet-500); }
.{module}-{page}-page .status-tab.tab-partial .count { background: var(--violet-50); color: #7c3aed; }
.{module}-{page}-page .status-tab.is-active.tab-partial .count { background: var(--violet-500); color: #fff; }
```

#### 3.2.4 JavaScript 状态映射

```javascript
// 状态标签样式映射
function statusTabClass(value) {
  const map = { 
    '0': 'tab-draft',      // 待处理/草稿
    '5': 'tab-audit',      // 审核中
    '1': 'tab-approved',   // 已通过
    '2': 'tab-done',       // 已完成
    '3': 'tab-void',       // 已作废
    '4': 'tab-reject',     // 已驳回
    '6': 'tab-partial'     // 部分处理
  }
  return map[value] || ''
}
```

---

## 4. 工具栏

### 4.1 布局规范

```vue
<div class="toolbar">
  <div class="left">
    <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['module:page:add']">新增</el-button>
    <!-- 其他操作按钮 -->
  </div>
  <div class="right">
    <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="module_page_columns" />
  </div>
</div>
```

### 4.2 按钮规范

- **新增按钮**: `type="primary" plain`，使用 Element Plus 标准样式
- 其他操作按钮使用统一的 `.btn-soft` 样式类
- 必须配置权限指令 `v-hasPermi`

---

## 5. 表格区域

### 5.1 表格配置

```vue
<el-table
  ref="tableRef"
  v-loading="loading"
  :data="list"
  border
  @selection-change="handleSelectionChange"
  @header-dragend="onHeaderDragEnd"
  @sort-change="handleSortChange"
  class="app-table">

  <el-table-column type="selection" width="55" align="center" />
  <el-table-column type="index" label="序号" width="85" align="center" />

  <el-table-column
    label="列名"
    prop="property"
    key="property"
    :width="colWidth('property', 160)"
    resizable
    sortable="custom"
    v-if="columns.property.visible">
  </el-table-column>

  <!-- 更多列... -->

  <el-table-column label="操作" width="140" align="center" fixed="right" class-name="col-action">
    <template #default="scope">
      <div class="action-btn-row">
        <el-button link type="primary" icon="View" @click="handleDetail(scope.row)">详情</el-button>
        <el-button link type="primary" icon="Edit" @click="handleEdit(scope.row)" v-if="scope.row.status === '0'" v-hasPermi="['module:entity:edit']">编辑</el-button>
        <el-button link type="danger" icon="Delete" @click="handleDelete(scope.row)" v-hasPermi="['module:entity:remove']">删除</el-button>
      </div>
    </template>
  </el-table-column>
</el-table>
```

> **⚠ 操作列按钮布局详见 [5.5 操作列按钮布局规范](#55-操作列按钮布局规范)**

### 5.2 列配置规范

- **序号列必填**：所有查询列表页面**必须**在 `type="selection"` 之后添加 `<el-table-column type="index" label="序号" width="85" align="center" />`，用于展示行号
- 必须添加 `key` 属性，值为列的 prop
- 必须添加 `v-if="columns.{prop}.visible"` 控制显隐
- 必须添加 `resizable` 支持列宽拖拽
- 列宽使用 `:width="colWidth('{prop}', 默认值)"` 支持持久化
- 需要排序的列添加 `sortable="custom"`

### 5.3 列对齐规范

**核心原则：所有列统一使用 `align="center"` 居中对齐**，包括数值列，确保表格整体视觉整齐美观。

#### 5.3.1 对齐规则

| 列类型 | 对齐方式 | 说明 |
|-------|---------|------|
| 选择列（selection） | `align="center"` | 固定居中 |
| 序号列（index） | `align="center"` | 固定居中，**所有列表页必须** |
| 文本列（名称、编号、单号等） | `align="center"` | 默认居中 |
| 数值列（数量、金额、单价、比率、PPM等） | `align="center"` | **居中对齐**，禁止使用 `align="right"` |
| 状态/字典列（badge 徽章） | `align="center"` | 固定居中 |
| 日期/时间列 | `align="center"` | 固定居中 |
| 操作列 | `align="center"` | 固定居中 |

#### 5.3.2 数值列居中对齐说明

- **禁止**使用 `align="right"` 右对齐数值列
- 所有数值列（整数、小数、金额、比率、PPM、数量等）统一使用 `align="center"` 居中对齐
- 居中对齐使表格列内容在视觉上更加整齐，尤其适用于包含徽章、文本、数值混合显示的列表页面
- 如数值列需要特殊格式化（如金额前加 `￥`、百分比后加 `%`），仍保持 `align="center"` 对齐

#### 5.3.3 示例

```vue
<!-- ✅ 正确：数值列居中对齐 -->
<el-table-column label="总金额" prop="totalAmount" align="center" />
<el-table-column label="合格率(%)" prop="passRate" align="center" />
<el-table-column label="目标PPM" prop="targetPpm" align="center" />

<!-- ❌ 错误：禁止使用右对齐 -->
<el-table-column label="总金额" prop="totalAmount" align="right" />
```

### 5.4 列宽设置规范

**默认列宽参考值**（确保内容不折行）：

| 字段类型 | 建议最小宽度 | 说明 |
|---------|-------------|------|
| 选择列 | 55px | `type="selection"` 固定宽度 |
| 序号列 | 85px | `type="index"` 固定宽度，**所有列表页必须**，宽度确保文字完整展开 |
| 编号/单号类 | 180px | 如：收货单号、采购单号、退货单号 |
| 状态类 | 120px | 含状态徽章（圆点+文字），如：待验收、已审核 |
| 日期类 | 130px | 如：收货日期、创建日期 |
| 日期时间类 | 180px | 如：创建时间、更新时间 |
| 名称类 | 240px | 如：供应商名称、物料名称 |
| 人员类 | 120px | 如：验收人、审核人、创建人 |
| 数量类 | 110px | 如：应收数量、合格数量 |
| 金额类 | 130px | 如：含税金额、不含税金额 |
| 操作列 | 140px | 固定宽度，每行2个按钮自动换行，详见 5.5 节 |

**列宽设置原则**：
1. **宁宽勿窄**：默认宽度应确保内容完整显示，不折行
2. **根据实际内容调整**：根据业务数据实际长度适当增减
3. **保持一致性**：同类型字段使用相同默认宽度
4. **支持用户调整**：通过 `resizable` 允许用户拖拽调整，并持久化保存

#### 5.4.1 列宽自适应规范（**重要**）

为解决高分辨率显示器下列表右侧大片空白的问题，所有列表页列宽采用**"弹性列 min-width + 固定列 width"双轨方案**（全平台 148 个列表页已落地）。

**双轨分类规则**：

| 列类型 | 绑定方式 | 配套属性 | 判定依据 |
|-------|---------|---------|---------|
| **弹性列** | `:min-width="colWidth('{prop}', 默认值)"` | `show-overflow-tooltip` | 文本内容长度不可控：名称、姓名、工号、规格型号、供应商、客户、备注、描述、地址、标题等 |
| **固定列** | `width="55"` 或 `:width="colWidth(...)"` | — | 内容天然有界：选择框、序号、日期、金额、数量、状态徽章、操作列 |

```vue
<!-- ✅ 正确：弹性列用 min-width + show-overflow-tooltip -->
<el-table-column label="物料名称" prop="materialName" key="materialName"
  :min-width="colWidth('materialName', 180)" show-overflow-tooltip resizable v-if="columns.materialName.visible" />

<!-- ✅ 正确：固定列保持 width -->
<el-table-column label="收货日期" prop="receiveDate" key="receiveDate" :width="colWidth('receiveDate', 130)" resizable v-if="columns.receiveDate.visible" />

<!-- ❌ 错误：弹性列使用固定 width，宽屏下右侧会留白 -->
<el-table-column label="物料名称" prop="materialName" key="materialName"
  :width="colWidth('materialName', 180)" show-overflow-tooltip resizable v-if="columns.materialName.visible" />
```

**自适应行为**：

- **宽屏（2K/4K）**：Element Plus 将表格剩余宽度按各弹性列 `min-width` 值的比例**等比摊分**，表格铺满容器，不再出现右侧空白
- **窄屏（1366/1920）**：各列收缩至 `min-width` 下限后停止，与现有表现一致；整体不足以容纳时出现横向滚动条
- **防折行**：所有弹性列强制单行，内容超宽显示省略号 `…`，悬停通过 tooltip 显示完整内容（个别内容特别多的行也不撑破行高）

**持久化兼容**：

- 与 `useColumnResize` 列宽拖拽持久化机制（localStorage 即时缓存 + 后端 `sys_table_config` 跨设备同步，个人配置覆盖全局配置）完全兼容
- 拖拽保存的宽度在该列上作为**最小宽度**继续生效（语义从"固定宽"变为"最小宽"，只会更宽不会折行）
- `colWidth()` 内"保存宽度不低于默认值 80%"的防折行保护保持不变

**强制规则**：除选择列、序号列、操作列外，**所有数据列禁止写死 `width="N"`**，必须统一走 `colWidth()` 绑定（弹性列用 `:min-width="colWidth(...)"`，固定语义列用 `:width="colWidth(...)"`），并携带 `key`/`prop` 与 `resizable`。写死宽度会导致该列拖拽后无法持久化（拖动即时生效、刷新即回退）。模板计算列（如"耗时""到期预警"等无后端字段的列）也必须补上与 `key` 一致的 `prop`，保证 `header-dragend` 保存键与 `colWidth` 读取键一致

**禁止事项**：

- ❌ 禁止将所有列都改为 `min-width`——日期、金额、状态徽章、操作列被等比拉宽后会松散难看
- ❌ 禁止弹窗（Picker 等）内嵌小表格的列改用 `min-width`——弹窗容器本身窄，会被撑变形
- ❌ 禁止弹性列遗漏 `show-overflow-tooltip`——会导致内容折行、行高不一

### 5.5 操作列按钮布局规范

**核心原则：操作列所有按钮使用统一固定宽度 + flex-wrap 自动换行布局，确保不同行之间按钮位置完美对齐。**

#### 5.5.1 布局原理

不同数据行的按钮数量可能不同（取决于状态和权限），如果按钮宽度不固定，居中对齐后各按钮位置会错位。采用以下方案解决：

- **每行最多2个按钮**，超出自动换行到下一行
- **所有按钮宽度一致**（约58px），通过 CSS `padding` 自适应内容宽度
- **flex-wrap + justify-content: center** 实现自动换行和居中
- **不设固定按钮位置**：有权限的按钮按顺序紧凑排列，无空位

#### 5.5.2 模板写法

```vue
<el-table-column label="操作" width="140" align="center" fixed="right" class-name="col-action">
  <template #default="scope">
    <div class="action-btn-row">
      <el-button link type="primary" icon="View" @click="handleDetail(scope.row)" v-hasPermi="['module:entity:query']">详情</el-button>
      <el-button link type="primary" icon="Edit" @click="handleEdit(scope.row)" v-if="scope.row.status === '0'" v-hasPermi="['module:entity:edit']">编辑</el-button>
      <el-button link type="warning" icon="CircleClose" @click="handleVoid(scope.row)" v-if="scope.row.status === '0' || scope.row.status === '1'" v-hasPermi="['module:entity:edit']">作废</el-button>
      <el-button link type="danger" icon="Delete" @click="handleDelete(scope.row)" v-if="scope.row.status === '0' || scope.row.status === '3'" v-hasPermi="['module:entity:remove']">删除</el-button>
    </div>
  </template>
</el-table-column>
```

#### 5.5.3 必需的 CSS 样式

每个列表页面必须在 `<style scoped>` 中添加以下样式（可复制粘贴）：

```css
/* 操作列按钮对齐：每行2个按钮，flex-wrap 自动换行，按钮自适应内容宽度 */
:deep(.col-action) { padding: 6px 4px !important; }
:deep(.col-action .cell) { display: flex; justify-content: center; padding: 0; }
.action-btn-row { display: inline-flex; flex-wrap: wrap; justify-content: center; gap: 0; }
:deep(.col-action .el-button) { padding: 2px 4px; margin: 0 2px; white-space: nowrap; justify-content: center; }
:deep(.col-action .el-button + .el-button) { margin-left: 2px; }
```

#### 5.5.4 样式说明

| CSS 规则 | 作用 | 说明 |
|---------|------|------|
| `.col-action { padding: 6px 4px !important; }` | 减小 td 内边距 | 默认 `14px 16px` 太大，造成留白；`!important` 覆盖 `wms-list-page.scss` 的 td padding |
| `.col-action .cell { padding: 0; }` | 去除 cell div 内边距 | 让 `action-btn-row` 占满可用宽度 |
| `.action-btn-row { display: inline-flex; flex-wrap: wrap; }` | flex 换行布局 | 每行2个按钮，超出自动换行 |
| `.el-button { padding: 2px 4px; white-space: nowrap; }` | 紧凑按钮 + 禁止折行 | `white-space: nowrap` 确保按钮文字不折行 |
| `.el-button + .el-button { margin-left: 2px; }` | 按钮间距 | 覆盖 Element Plus 默认的大间距 |

#### 5.5.5 按钮显示规则

- **始终显示的按钮**：如「详情」，使用 `v-hasPermi` 控制权限
- **状态相关按钮**：如「审批」「执行」「作废」「删除」，同时使用 `v-if="状态条件"` 和 `v-hasPermi="['权限标识']"`
- **按钮顺序**：详情 → 状态操作按钮（审批/执行/开始等） → 作废 → 删除
- **按钮类型**：详情用 `type="primary"`，作废用 `type="warning"`，删除用 `type="danger"`

#### 5.5.6 效果示意

```
┌───────────────────────┐
└─── 140px ───────────┘

  4个按钮:          3个按钮:          2个按钮:          1个按钮:
  ┌──────┐ ┌──────┐  ┌──────┐ ┌──────┐  ┌──────┐ ┌──────┐   ┌──────┐
  │ 详情 │ │ 审批 │  │ 详情 │ │ 作废 │  │ 详情 │ │ 删除 │   │ 详情 │
  └──────┘ └──────┘  └──────┘ └──────┘  └──────┘ └──────┘   └──────┘
  ┌──────┐ ┌──────┐         ┌──────┐
  │ 作废 │ │ 删除 │         │ 删除 │
  └──────┘ └──────┘         └──────┘
   ↑ 居中
```

#### 5.5.7 注意事项

1. **不要使用固定按钮位置占位**（即不要用 `visibility: hidden`），按钮应紧凑排列，无空位
2. **操作列宽度固定 140px**，不要使用 `colWidth()` 持久化，避免被用户拖拽后覆盖
3. **如果后端 `sys_table_config` 表中已保存了操作列的旧宽度**，需清除：
   ```sql
   DELETE FROM sys_table_config WHERE table_key = '{page_key}' AND col_prop = '操作';
   ```
4. **同时清除 localStorage** 中的旧宽度：
   ```javascript
   const saved = JSON.parse(localStorage.getItem('{page_key}') || '{}');
   delete saved['操作'];
   localStorage.setItem('{page_key}', JSON.stringify(saved));
   ```
5. **按钮文字建议2个字**，确保宽度一致；如需3个字（如「提交审批」），会自动换行但仍能对齐

### 5.6 状态字段样式规范

表格中的状态字段必须使用统一的徽章样式：

```vue
<el-table-column label="状态" prop="status" key="status" :width="colWidth('status', 100)" resizable align="center" sortable="custom" v-if="columns.status.visible">
  <template #default="scope">
    <span class="badge" :class="badgeClass(scope.row.status)">
      <span class="dot"></span>{{ statusLabel(scope.row.status) }}
    </span>
  </template>
</el-table-column>
```

```javascript
// 状态徽章样式映射
function badgeClass(status) {
  const map = { 
    '0': 'amber',    // 待处理/草稿
    '5': 'blue',     // 审核中
    '1': 'green',    // 已通过
    '2': 'green',    // 已完成
    '3': 'gray',     // 已作废
    '4': 'red',      // 已驳回
    '6': 'violet'    // 部分处理
  }
  return map[status] || 'gray'
}

function statusLabel(status) {
  const item = statusList.value.find(d => d.value == status)
  return item ? item.label : '-'
}
```

```css
/* ===== 表格状态徽章样式 ===== */
.{module}-{page}-page .badge { 
  display: inline-flex; 
  align-items: center; 
  gap: 5px; 
  padding: 3px 9px; 
  border-radius: 999px; 
  font-size: 13px; 
  font-weight: 600; 
  line-height: 1; 
  border: 1px solid transparent; 
}

.{module}-{page}-page .badge .dot { 
  width: 6px; 
  height: 6px; 
  border-radius: 50%; 
}

/* 各状态颜色 */
.{module}-{page}-page .badge.amber { 
  background: var(--amber-50); 
  color: var(--amber-700); 
  border-color: #fde68a; 
}
.{module}-{page}-page .badge.amber .dot { background: var(--amber-500); }

.{module}-{page}-page .badge.blue { 
  background: var(--blue-50); 
  color: var(--blue-700); 
  border-color: #bfdbfe; 
}
.{module}-{page}-page .badge.blue .dot { background: var(--blue-500); }

.{module}-{page}-page .badge.green { 
  background: var(--green-50); 
  color: var(--green-700); 
  border-color: #a7f3d0; 
}
.{module}-{page}-page .badge.green .dot { background: var(--green-500); }

.{module}-{page}-page .badge.red { 
  background: var(--red-50); 
  color: var(--red-700); 
  border-color: #fecaca; 
}
.{module}-{page}-page .badge.red .dot { background: var(--red-500); }

.{module}-{page}-page .badge.violet { 
  background: var(--violet-50); 
  color: var(--brand-700); 
  border-color: var(--brand-200); 
}

.{module}-{page}-page .badge.gray { 
  background: var(--ink-100); 
  color: var(--ink-500); 
  border-color: var(--ink-200); 
}
.{module}-{page}-page .badge.gray .dot { background: var(--ink-400); }
```

### 5.7 字典/枚举字段样式规范

表格中除状态字段外，其他基于字典/枚举的字段（如类型、等级、性质、分类等）也必须统一使用 badge 徽章样式，**禁止使用 `dict-tag` 组件**渲染列表中的字典字段。

#### 5.6.1 为什么要统一 badge 样式

- `dict-tag` 组件渲染为 `el-tag` 或纯文本，视觉风格与页面整体设计不协调
- badge 徽章样式（圆角药丸 + 彩色背景 + 边框）与状态字段保持视觉一致性
- 通过固定颜色分类，用户可以快速识别不同类别的数据

#### 5.6.2 模板写法

```vue
<!-- 字典字段使用 badge，固定颜色，无圆点 -->
<el-table-column label="类型" prop="supplierType" key="supplierType" :width="colWidth('supplierType', 100)" resizable align="center" v-if="columns.supplierType.visible">
  <template #default="scope">
    <span class="badge violet">{{ supplierTypeLabel(scope.row.supplierType) }}</span>
  </template>
</el-table-column>

<!-- 等级字段使用 blue 颜色 -->
<el-table-column label="等级" prop="supplierLevel" key="supplierLevel" :width="colWidth('supplierLevel', 100)" resizable align="center" v-if="columns.supplierLevel.visible">
  <template #default="scope">
    <span class="badge blue">{{ supplierLevelLabel(scope.row.supplierLevel) }}</span>
  </template>
</el-table-column>
```

#### 5.6.3 与状态字段 badge 的区别

| 对比项 | 状态字段 badge (5.5节) | 字典/枚举字段 badge (本节) |
|-------|----------------------|--------------------------|
| 圆点 `.dot` | ✅ 有，显示状态颜色 | ❌ 无，更简洁 |
| 颜色 | 动态映射（按状态值） | 固定颜色（按字段语义） |
| `badgeClass()` | 需要，按状态值返回颜色类 | 不需要，直接写死颜色类 |

#### 5.6.4 颜色分配规范

每个字典字段应分配一个固定的 badge 颜色，同一字段在所有页面中保持一致：

| 字段语义 | badge 颜色类 | 适用场景示例 |
|---------|-------------|------------|
| 类型/类别 | `violet` | 供应商类型、退货类型、设备类型 |
| 等级/级别 | `blue` | 供应商等级、客户等级 |
| 性质/属性 | `amber` | 企业性质、物料属性 |
| 正常/启用状态 | `green` | 状态为"正常"时 |
| 停用/禁用状态 | `gray` | 状态为"停用"时 |
| 驳回/异常 | `red` | 状态为"已驳回"时 |

#### 5.6.5 JavaScript 辅助函数

每个字典字段需要提供对应的 label 查询函数：

```javascript
function supplierTypeLabel(type) {
  const item = wms_supplier_type.value.find(d => d.value == type)
  return item ? item.label : '-'
}

function supplierLevelLabel(level) {
  const item = wms_supplier_level.value.find(d => d.value == level)
  return item ? item.label : '-'
}

function enterpriseNatureLabel(nature) {
  const item = wms_enterprise_nature.value.find(d => d.value == nature)
  return item ? item.label : '-'
}
```

#### 5.6.6 CSS 颜色类要求

页面 CSS 中必须包含所有用到的 badge 颜色类定义（参考 5.5 节状态徽章的 CSS），确保以下颜色类均已定义：

- `.badge.amber` — 琥珀色（性质/属性类）
- `.badge.blue` — 蓝色（等级/级别类）
- `.badge.green` — 绿色（正常/通过）
- `.badge.violet` — 紫色（类型/类别类）
- `.badge.red` — 红色（驳回/异常）
- `.badge.gray` — 灰色（停用/作废）

#### 5.6.7 禁止事项

- ❌ **禁止**在列表表格中使用 `<dict-tag>` 组件渲染字典字段
- ❌ **禁止**在列表表格中使用 `<el-tag>` 组件渲染字典字段
- ❌ **禁止**直接输出字典值的原始文本（如 `{{ scope.row.supplierType }}`）
- ✅ `dict-tag` 组件仅用于**详情查看弹窗**中展示字段（参考 detail-page-style-guide.md）

### 5.8 列显隐配置

```javascript
// 列显隐配置 - 从 localStorage 恢复保存的设置
const defaultColumns = {
  propName: { label: '显示名称', visible: true },
  // ...
}

// 从 localStorage 读取保存的列显隐配置
function loadColumnVisibility() {
  try {
    const saved = localStorage.getItem('module_page_columns')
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
```

---

## 6. Composables 使用

### 6.1 列宽拖拽持久化

```javascript
import { useColumnResize } from '@/composables/useColumnResize'

const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('module_page_index')
```

### 6.2 列宽持久化机制（双重存储 + 优先级）

`useColumnResize` 采用 **双重存储** 策略，确保列宽配置跨用户、跨设备同步，同时保证即时响应和离线可用：

#### 存储方式

| 存储层 | 介质 | 作用 |
|-------|------|------|
| 本地缓存 | `localStorage` | 同步读取，避免渲染闪烁，后端不可用时作为降级备份 |
| 后端数据库 | `sys_table_config` 表 | 跨用户/跨设备同步，支持全局配置 |

#### 配置类型与优先级

后端存储区分两种配置类型，加载时按优先级合并：

| 配置类型 | `config_type` | 保存者 | 作用范围 | 优先级 |
|---------|--------------|--------|---------|--------|
| 个人配置 | `U` | 普通用户拖动 | 仅当前用户 | 高（覆盖全局） |
| 全局配置 | `G` | 管理员拖动 | 所有用户 | 中 |
| 默认宽度 | — | 代码中定义 | 所有用户 | 低（兜底） |

**优先级规则：个人配置 > 全局配置 > 默认宽度**

> 管理员（userId=1）拖动列宽 → 自动保存为全局配置 `G`，对所有用户生效
> 普通用户拖动列宽 → 自动保存为个人配置 `U`，仅对自己生效

#### 加载流程

1. 组件初始化时同步读取 `localStorage`（无闪烁）
2. `onMounted` 后异步请求后端 `GET /system/tableConfig/{tableKey}` 获取合并后的列宽
3. 后端合并逻辑：先加载全局配置，再用个人配置覆盖
4. 合并结果更新到 `localStorage` 并重新应用列宽

#### 拖动保存流程

1. 立即写入 `localStorage`（保证刷新后仍有效）
2. 异步调用 `POST /system/tableConfig` 保存到后端（不阻塞 UI）
3. 后端根据当前用户是否为管理员，自动判断保存为 `G` 或 `U` 类型

#### 容错设计

- 后端请求失败时静默处理，`localStorage` 仍作为备份保证基本可用
- 保存请求设置了 `repeatSubmit: false`，避免防重复提交拦截

#### storageKey 命名规范

`storageKey` 同时用作 `localStorage` 键名和后端 `table_key` 字段，**必须全项目唯一**：

| 模块 | storageKey 示例 |
|------|----------------|
| PMS 采购 | `pms_purchase_index`、`pms_return_index`、`pms_receive_index` |
| WMS 仓库 | `wms_supplier_index`、`wms_material_index` |
| MK 营销 | `mk_order_index`、`mk_interaction_index` |
| DMS 设备 | `dms_partalert_index`、`dms_workorder_index` |

命名规则：`{模块前缀}_{页面名}_index`

### 6.3 在 getList 中应用保存的列宽

```javascript
function getList() {
  loading.value = true
  listApi(queryParams.value).then(res => {
    list.value = res.rows
    total.value = res.total
    loading.value = false
    applySavedWidths() // 应用保存的列宽
  })
}
```

### 6.4 后端接口说明

| 接口 | 方法 | 路径 | 说明 |
|------|------|------|------|
| 获取列宽 | GET | `/system/tableConfig/{tableKey}` | 返回合并后的列宽映射（个人覆盖全局） |
| 保存列宽 | POST | `/system/tableConfig` | 管理员→全局，普通用户→个人 |
| 删除列宽 | DELETE | `/system/tableConfig/{configId}` | 删除指定配置 |

> 无需权限校验，所有登录用户均可访问。后端自动根据用户角色判断保存为全局或个人配置。

---

## 7. CSS 样式规范

### 7.1 基础样式

```css
/* ===== Design Tokens ===== */
.{module}-{page}-page {
  padding-top: 10px;
  --brand-50:#eef2ff; --brand-100:#e0e7ff; --brand-200:#c7d2fe; --brand-500:#6366f1; --brand-600:#4f46e5; --brand-700:#4338ca;
  --ink-900:#0f172a; --ink-700:#334155; --ink-500:#64748b; --ink-400:#94a3b8; --ink-300:#cbd5e1; --ink-200:#e2e8f0; --ink-100:#f1f5f9; --ink-50:#f8fafc;
  --amber-50:#fffbeb; --amber-500:#f59e0b; --amber-700:#b45309;
  --blue-50:#eff6ff; --blue-500:#3b82f6; --blue-700:#1d4ed8;
  --green-50:#ecfdf5; --green-500:#10b981; --green-700:#047857;
  --red-50:#fef2f2; --red-500:#ef4444; --red-700:#b91c1c;
  --violet-50:#f5f3ff;
  --r-sm:6px; --r-md:10px; --r-lg:14px;
  --shadow-card:0 1px 0 rgba(15,23,42,.04), 0 1px 2px rgba(15,23,42,.04);
  --ease-out:cubic-bezier(.16,.84,.44,1);
  font-feature-settings:"tnum" 1;
  color: var(--ink-900);
}

/* ===== Surface Card ===== */
.{module}-{page}-page .surface {
  background:#fff;
  border:1px solid var(--ink-200);
  border-radius:var(--r-lg);
  box-shadow:var(--shadow-card);
  overflow:hidden;
  margin-bottom:8px;
}
```

### 7.2 间距规范

- 页面顶部内边距: `padding-top: 10px`
- 卡片之间间距: `margin-bottom: 8px`
- 筛选卡片内边距: `padding: 14px 20px 16px`

### 7.3 表格样式

```css
.{module}-{page}-page .app-table {
  --el-table-bg-color:#fff;
  --el-table-header-bg-color:var(--ink-50);
  --el-table-row-hover-bg-color:#fafbff;
  --el-table-border-color:transparent;
  --el-table-text-color:var(--ink-700);
  --el-table-header-text-color:var(--ink-500);
}

.{module}-{page}-page .app-table :deep(.el-table__body td) {
  border-right-color:transparent !important;
}

.{module}-{page}-page .app-table :deep(.el-table__header th) {
  border-right-color:transparent !important;
}

.{module}-{page}-page .app-table :deep(.el-table__header th:hover) {
  border-right-color:var(--ink-200) !important;
}
```

---

## 8. 左树右列表布局规范（流程中心/分类过滤类页面）

当列表页需要按**分类/类型树**进行左侧过滤时（如流程中心-待办流程、我的请求），采用左树右列表布局。

### 8.1 页面结构

```vue
<template>
  <div class="app-container {module}-{page}-page">
    <div class="task-layout">
      <!-- 左侧：分类树卡片 -->
      <div class="surface tree-card" :class="{ 'is-collapsed': !treeExpanded }">
        <div class="tree-head">
          <template v-if="treeExpanded">
            <div class="filter-title"><span class="glyph"></span> 流程分类</div>
          </template>
          <el-tooltip :content="treeExpanded ? '收起侧栏' : '展开侧栏'" placement="right">
            <el-icon class="tree-toggle" @click="toggleTree"><Fold v-if="treeExpanded" /><Expand v-else /></el-icon>
          </el-tooltip>
        </div>
        <template v-if="treeExpanded">
          <div class="tree-search">
            <el-input v-model="treeKeyword" placeholder="搜索流程类型" clearable>
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
          <div class="tree-body">
            <el-tree ref="treeRef" :data="treeData" node-key="id"
              :props="{ label: 'label', children: 'children' }"
              :filter-node-method="filterNode" highlight-current
              :expand-on-click-node="false" @node-click="handleNodeClick">
              <template #default="{ data }">
                <span class="tree-node" :class="{ 'is-leaf': !data.children }">
                  <el-icon v-if="data.children" class="tree-icon"><Folder /></el-icon>
                  <el-icon v-else class="tree-icon leaf"><Document /></el-icon>
                  <span class="tree-label">{{ data.label }}</span>
                  <span class="tree-count" :class="{ 'is-zero': !data.count }">{{ data.count || 0 }}</span>
                </span>
              </template>
            </el-tree>
            <div class="tree-empty" v-if="!treeLoading && !treeData.length">暂无流程定义</div>
          </div>
        </template>
      </div>
      <!-- 右侧：筛选卡片 + 数据列表卡片（同普通列表页规范） -->
      <div class="task-main">
        <!-- 筛选条件卡片 / 数据列表卡片 -->
      </div>
    </div>
  </div>
</template>
```

### 8.2 交互要求

- **树节点点击**：叶子节点（具体业务类型，有 `key`）按该 Key 过滤列表；分类节点/根节点点击**清空**该过滤条件后重新查询
- **重置按钮**：必须同步 `treeRef.setCurrentKey(null)` 清除树高亮并清空过滤 Key
- **树搜索**：`watch(treeKeyword)` 调用 `treeRef.filter(val)`，`filterNode` 按 label 包含匹配
- **侧栏折叠**：提供折叠/展开切换，折叠后仅保留图标按钮；折叠状态切换时树组件需重建（`:key="treeRenderKey"`）
- **数据刷新**：`onActivated` 中与列表一并刷新树数据（数量徽章随业务数据变化）
- **状态页签与树并存时**：状态页签放在数据列表卡片内（第 3 章规范），`right-toolbar` 放在 `status-tabs` 行右侧；树点击过滤**不清空**状态页签选择

### 8.3 参考实现

- `RuoYi-Vue3/ruoyi-ui/src/views/flowable/task/index.vue`（待办/已办流程）
- `RuoYi-Vue3/ruoyi-ui/src/views/flowable/process/index.vue`（我的请求）
- 树数据接口：后端统一提供分类树接口（分类 → 具体类型两级，叶子节点带 `key` 与数量徽章）

---

## 9. 完整示例

参考文件: `RuoYi-Vue3/ruoyi-ui/src/views/pms/return/index.vue`

关键配置总结:

1. **移除顶部标题区** - 不显示页面标题和描述
2. **筛选按钮使用 Element Plus 标准样式** - `type="primary"`
3. **列显隐持久化** - 使用 `loadColumnVisibility()` 函数
4. **列宽拖拽持久化** - 使用 `useColumnResize` composable
5. **表格添加 `border` 属性** - 显示列拖拽手柄
6. **表格列添加 `key` 和 `v-if`** - 支持显隐控制

---

## 10. 检查清单

实现新的查询列表页面时，请确认以下事项:

- [ ] 移除了 `page-head` 顶部标题区域
- [ ] 筛选按钮使用 Element Plus 标准样式 (`type="primary"`)
- [ ] 表格添加了 `border` 属性
- [ ] 表格在 `type="selection"` 之后添加了序号列 `type="index" label="序号" width="85" align="center"`
- [ ] 表格列添加了 `key` 属性
- [ ] 表格列添加了 `v-if="columns.{prop}.visible"`
- [ ] 表格列宽度使用 `colWidth('{prop}', 默认值)`，参考 5.4 节列宽设置规范
- [ ] 所有列使用 `align="center"` 居中对齐，数值列禁止使用 `align="right"`，参考 5.3 节列对齐规范
- [ ] 配置了 `useColumnResize` composable，storageKey 遵循 `{模块}_{页面}_index` 命名规范（参考 6.2 节）
- [ ] 配置了 `columns` ref 和 `loadColumnVisibility()` 函数
- [ ] `right-toolbar` 组件传入了 `:columns` 和 `storageKey`
- [ ] 在 `getList()` 中调用了 `applySavedWidths()`
- [ ] 状态字段使用 badge 徽章样式（含圆点），参考 5.5 节状态字段样式规范
- [ ] 字典/枚举字段使用 badge 徽章样式（无圆点），参考 5.6 节字典/枚举字段样式规范
- [ ] 列表中未使用 `dict-tag` 或 `el-tag` 组件渲染字典字段
- [ ] 页面 CSS 中定义了所有用到的 badge 颜色类（amber/blue/green/violet/red/gray）
- [ ] 筛选条件数量充足：将表格中所有适合的列都作为筛选条件（编号、名称、字典、日期、人员、地点等），排除数字/金额/长文本列，至少5个以上，参考 2.2 节筛选条件选取规范
- [ ] 日期类筛选条件使用日期范围选择器（`type="daterange"`），参考 2.2.3 节日期范围查询规范
- [ ] 新增筛选条件后同步更新了后端 Mapper XML，参考 2.2.4 节后端 Mapper 配套要求
- [ ] 高级筛选使用符合规范：查询条件 ≤ 4 个时不使用高级筛选（全部默认显示），> 4 个时前 4 个默认显示、第 5 个起使用 `v-show="showAdvanced"`，参考 2.3 节筛选字段布局规范
- [ ] 状态页签结构、样式与颜色映射符合第 3 章规范（圆点 + 名称 + 数量徽章，样式写在模块共享 scss 或页面内，禁止裸 button 堆叠）
- [ ] 需要左侧分类树过滤的页面遵循第 8 章左树右列表布局规范（树点击过滤、重置清树、侧栏折叠、树搜索、onActivated 刷新树）

---

## 11. 相关文件

- **参考实现**: `RuoYi-Vue3/ruoyi-ui/src/views/pms/return/index.vue`
- **列宽拖拽**: `RuoYi-Vue3/ruoyi-ui/src/composables/useColumnResize.js`（双重存储：localStorage + 后端，参考 6.2 节）
- **列宽后端 API**: `RuoYi-Vue3/ruoyi-ui/src/api/system/tableConfig.js`
- **列宽后端表**: `sys_table_config`（字段：table_key / col_prop / col_width / config_type / user_id）
- **列显隐工具栏**: `RuoYi-Vue3/ruoyi-ui/src/components/RightToolbar/index.vue`
- **详情页样式**: `design/detail-page-style-guide.md`（详情弹窗中字典字段使用 `dict-tag`）

---

> **版本：** v1.7
> **更新日期：** 2026-09-17
> **更新内容：** v1.7 新增第 8 章左树右列表布局规范（分类树结构、树点击过滤/重置/搜索/折叠/刷新交互要求），检查清单同步补充状态页签规范项与左树布局规范项；v1.6 序号列宽度从 55px 更新为 85px，确保"序号"文字完整展开；扩展适用范围至 WMS/DMS/MK/PMS/Safety 五大模块；v1.5 新增序号列规范（所有查询列表页面必须在 `type="selection"` 之后添加 `type="index" label="序号" width="85" align="center"` 序号列）；v1.4 新增 2.2 节筛选条件选取规范（要求将表格数据列尽量都作为筛选条件，排除数字/金额/长文本列，至少5个以上），新增日期范围查询规范、后端 Mapper 配套要求、排列顺序规范，更新检查清单；v1.3 新增 2.3 节高级筛选使用规则（条件数≤4不使用高级筛选，>4时第5个起折叠）；v1.2 新增 5.3 节列对齐规范（所有列统一居中对齐，数值列禁止使用 `align="right"`）；v1.1 更新 6.2 节列宽持久化机制说明（双重存储 + 优先级：个人 > 全局 > 默认）
> **适用范围：** EDOP 平台所有查询列表页面
