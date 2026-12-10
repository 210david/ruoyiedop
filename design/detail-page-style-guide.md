# RuoYi-Vue3 详情页样式优化规范

> 本规范基于「退货详情页」的实际改造提炼而成，适用于所有详情对话框（el-dialog）/ 独立详情页的视觉统一优化。后续其他页面应按照本规范进行调整，保持全站详情页视觉一致性。

---

## 一、设计目标

将 RuoYi 框架默认的 `el-collapse` + `el-descriptions` 平铺表格式详情页，重构为**卡片式详情页（Card-based Detail Page）**，解决以下问题：

| 问题 | 改造前 | 改造后 |
|------|--------|--------|
| 信息层次弱 | 所有字段平铺为表格 | 按业务模块封装为独立卡片 |
| 分组感差 | 仅靠标题区分 | 卡片边界清晰，带图标头部 |
| 状态不突出 | 与普通字段同等展示 | 标题横幅 + 状态徽章高对比 |
| 标题太朴素 | el-dialog 默认纯文字标题 | 深色渐变横幅 + 编号 + 状态 |
| 留白不足 | 界面拥挤 | 8px 间距网格系统 |
| 交互感弱 | 无微交互 | 悬停阴影、逐级淡入动画 |

---

## 二、设计系统

### 2.1 色彩系统

| 语义 | 色值 | 用途 |
|------|------|------|
| 主色 600 | `#2563EB` | 卡片图标色、主操作 |
| 主色 700 | `#1D4ED8` | 标题渐变中段 |
| 主色 900 | `#1E3A8A` | 标题渐变起点（深蓝） |
| 主色 500 | `#3B82F6` | 标题渐变终点 |
| 成功 500 | `#10B981` | 通过、已通过时间线圆点 |
| 成功 50 | `#ECFDF5` | 成功圆点外发光 |
| 错误 500 | `#EF4444` | 驳回、错误圆点 |
| 错误 600 | `#DC2626` | 负金额文字 |
| 错误 50 | `#FEF2F2` | 错误圆点外发光 |
| 警告 500 | `#F59E0B` | 审批意见引用块左边框 |
| 灰色 900 | `#111827` | 卡片标题、字段值 |
| 灰色 700 | `#374151` | 引用块正文 |
| 灰色 500 | `#6B7280` | 字段标签、时间线时间 |
| 灰色 400 | `#9CA3AF` | 空状态、占位文字 |
| 灰色 300 | `#D1D5DB` | 标签圆点、时间线竖线 |
| 灰色 200 | `#E5E7EB` | 卡片边框、空状态虚线 |
| 灰色 100 | `#F3F4F6` | 卡片头部底边、值竖线 |
| 灰色 50 | `#F9FAFB` | 卡片头部渐变起点、时间线内容背景 |
| 页面背景 | `#F8FAFC → #F1F5F9` | el-dialog body 渐变背景 |

### 2.2 字体系统

| 层级 | 字号 | 字重 | 用途 |
|------|------|------|------|
| 标题横幅主标题 | 20px | 700 | "XX详情" |
| 卡片标题 | 16px | 700 | 基本信息、审批信息 |
| 字段值大 | 18px | 700 | 金额 |
| 字段值 | 14px | 500 | 普通字段内容 |
| 字段标签 | 12px | 500 | 字段名称（带字距 0.025em） |
| 横幅编号 | 13px | 500 | 编号文字（等宽数字） |
| 时间线时间 | 12px | 400 | 时间戳 |
| 引用块 | 14px | 400 | 审批意见 |

### 2.3 间距系统

基础单位 **4px**，主要使用 8px 倍数：

| Token | 值 | 用途 |
|-------|-----|------|
| space-1 | 4px | 标签圆点、值内间距 |
| space-2 | 8px | 标签与值间距、图标内间距 |
| space-3 | 12px | 卡片头部内边距、值左 padding |
| space-4 | 16px | 卡片间距、横幅图标 gap |
| space-5 | 20px | 卡片主体内边距 |
| space-6 | 24px | 横幅内边距、网格列间距 |
| space-8 | 32px | 空状态 padding、网格行间距 |

### 2.4 圆角系统

| Token | 值 | 用途 |
|-------|-----|------|
| radius-sm | 6px | 标签圆点 |
| radius-md | 8px | 卡片图标、引用块 |
| radius-lg | 12px | 卡片、时间线内容、空状态 |
| radius-xl | 12px 12px 0 0 | 标题横幅（仅上方圆角） |

### 2.5 阴影系统

| Token | 值 | 用途 |
|-------|-----|------|
| shadow-sm | `0 1px 2px 0 rgb(0 0 0 / 0.05)` | 卡片默认、卡片图标 |
| shadow-md | `0 4px 6px -1px rgb(0 0 0 / 0.1), 0 2px 4px -2px rgb(0 0 0 / 0.1)` | 卡片悬停 |
| 横幅图标 | `0 4px 12px rgb(0 0 0 / 0.1)` | 标题横幅图标块 |

---

## 三、组件规范

### 3.1 标题横幅（Detail Header）

用于 el-dialog 的 `#header` 插槽，替代默认纯文字标题。

**结构：**
```html
<el-dialog v-model="open" width="900px" append-to-body draggable class="detail-dialog">
  <template #header>
    <div class="rd-detail-header">
      <div class="rd-detail-header-icon">
        <!-- SVG 图标 22x22 -->
      </div>
      <div class="rd-detail-header-main">
        <div class="rd-detail-header-title">XX详情</div>
        <div class="rd-detail-header-sub" v-if="form.no">
          <span class="rd-detail-header-no">编号：{{ form.no }}</span>
          <!-- 状态徽章 dict-tag / el-tag -->
        </div>
        <div class="rd-detail-header-sub" v-else>
          <span class="rd-detail-header-placeholder">查看详细信息</span>
        </div>
      </div>
    </div>
  </template>
  <!-- 卡片内容 -->
</el-dialog>
```

**视觉规范：**
- 背景：`linear-gradient(135deg, #1e3a8a 0%, #2563eb 60%, #3b82f6 100%)`
- 装饰：右上角半透明白色径向光斑（`radial-gradient`）
- 图标块：48×48，半透明白底 `rgba(255,255,255,0.2)` + 毛玻璃 `backdrop-filter: blur(4px)`
- 主标题：20px 白色粗体，字距 `-0.02em`
- 编号：13px 半透明白色 `rgba(255,255,255,0.8)`，等宽数字
- 关闭按钮：白色，`top:16px right:16px z-index:10`

**必须覆盖 el-dialog 默认样式：**
```css
:deep(.detail-dialog .el-dialog__header) { padding: 0; margin: 0; border: none; }
:deep(.detail-dialog .el-dialog__headerbtn) { top: 16px; right: 16px; z-index: 10; }
:deep(.detail-dialog .el-dialog__headerbtn .el-dialog__close) { color: #fff; font-size: 20px; }
```

### 3.2 卡片（Card）

每个业务模块封装为独立卡片。

**结构：**
```html
<section class="rd-card">
  <div class="rd-card-header">
    <div class="rd-card-title">
      <span class="rd-card-icon"><!-- SVG 18x18 --></span>
      模块标题
    </div>
  </div>
  <div class="rd-card-body">
    <!-- 信息网格 / 时间线 / 空状态 -->
  </div>
</section>
```

**视觉规范：**
- 背景：白色 `#fff`
- 圆角：12px
- 边框：`1px solid #e5e7eb`
- 默认阴影：`shadow-sm`
- 悬停阴影：`shadow-md`，过渡 `0.25s cubic-bezier(0.4,0,0.2,1)`
- 头部：渐变背景 `linear-gradient(to right, #f9fafb, #fff)`，底边 `1px solid #f3f4f6`
- 头部图标：32×32，白底 + 灰边框，主色 `#2563eb` 图标
- 卡片间距：`margin-bottom: 8px`，最后一个 `margin-bottom: 0`

### 3.3 信息网格（Info Grid）

用于卡片内字段展示，替代 `el-descriptions`。

**结构：**
```html
<div class="rd-grid">
  <div class="rd-item">
    <span class="rd-label"><span class="rd-label-dot"></span>字段名称</span>
    <div class="rd-value">字段值</div>
  </div>
  <!-- 全宽字段 -->
  <div class="rd-item rd-item--full">
    <span class="rd-label"><span class="rd-label-dot"></span>长文本字段</span>
    <div class="rd-value">内容</div>
  </div>
</div>
```

**视觉规范：**
- 桌面端：2 列 `grid-template-columns: repeat(2, 1fr)`
- 列间距：32px，行间距：20px
- 全宽项：`grid-column: 1 / -1`（类名 `rd-item--full`）
- 标签：12px 灰色 `#6b7280`，前缀 4px 灰色圆点，字距 `0.025em`
- 值：14px 深色 `#111827`，左侧 2px 浅灰竖线 `border-left: 2px solid #f3f4f6`，左 padding 12px
- 大号值：18px 粗体（类名 `rd-value--large`）
- 占位值：灰色斜体 `#9ca3af`（类名 `rd-value--muted`）
- 空值处理：`{{ form.remark || '暂无备注' }}` + 动态 class

### 3.4 金额高亮（Amount）

**详情页所有金额统一标红。**

**结构：**
```html
<!-- 大号金额（总金额/退货金额等关键字段） -->
<div class="rd-value rd-value--large rd-amount">￥{{ formatAmount(form.amount) }}</div>

<!-- 普通金额（明细行单价/金额等） -->
<div class="rd-value rd-amount">￥{{ formatAmount(row.unitPrice) }}</div>
```

**视觉规范：**
- `rd-amount`：等宽数字 `font-variant-numeric: tabular-nums`，粗体，**红色 `#dc2626`**
- 所有金额统一红色，不再区分正负（原 `rd-amount--negative` 保留兼容，颜色一致）
- 搭配 `rd-value--large`：18px 大号（用于总金额等关键字段）
- 金额用 `formatAmount(val)` 千分位 + 两位小数

### 3.5 时间线（Timeline）

用于审批记录、操作日志等流程类信息。

**结构：**
```html
<div class="rd-timeline">
  <div class="rd-timeline-item">
    <div class="rd-timeline-dot rd-timeline-dot--success"></div>
    <div class="rd-timeline-content">
      <div class="rd-timeline-header">
        <span class="rd-timeline-title"><!-- 状态标签 el-tag --></span>
        <span class="rd-timeline-time">{{ time }}</span>
      </div>
      <div class="rd-timeline-body">
        <div class="rd-item"><!-- 信息项 --></div>
      </div>
      <div class="rd-timeline-comment" v-if="opinion">
        <strong>审批意见：</strong>{{ opinion }}
      </div>
    </div>
  </div>
</div>
```

**视觉规范：**
- 容器：左 padding 28px
- 竖线：`left:10px`，2px 宽，渐变 `linear-gradient(to bottom, #d1d5db, #e5e7eb)`
- 圆点：20×20，白底 + 3px 彩色边框，内嵌 6px 实心圆
  - 成功 `--success`：绿色边框 `#10b981` + 外发光 `0 0 0 4px #ecfdf5`
  - 错误 `--error`：红色边框 `#ef4444` + 外发光 `0 0 0 4px #fef2f2`
  - 默认：灰色边框 `#9ca3af`
- 内容卡片：浅灰背景 `#f9fafb`，12px 圆角，1px 灰边框
- 引用块：白底，左侧 3px 警告色边框 `#f59e0b`，8px 圆角

### 3.6 审核记录卡片（Audit Record Card）

用于在查看、修改、审批弹窗中展示完整审核历程。基于时间线组件封装为独立卡片。

**卡片位置规范：**

审核记录卡片统一放在所有业务卡片的最末尾（「其他信息」/「备注」卡片之后），不穿插在中间：

```
查看弹窗：基本信息 → 业务信息 → … → 其他信息 → 审核记录
修改弹窗：基本信息 → 业务信息 → … → 其他信息 → 审核记录（仅有记录时显示）
审批弹窗：信息摘要 → … → 审核记录 → 审批意见（输入区）
```

> **⚠️ 禁止使用平铺字段展示审批信息**：审批人、审批时间、审批意见等信息不得使用 `rd-grid` 平铺为普通字段卡片（如「审批信息」），必须使用时间线（`rd-timeline`）展示完整审核历程。卡片标题统一为「审核记录」，不得使用「审批信息」等其他名称。

**结构：**
```html
<section class="rd-card" v-if="data.auditLogList && data.auditLogList.length">
  <div class="rd-card-header">
    <div class="rd-card-title">
      <span class="rd-card-icon"><svg width="18" height="18"><!-- 审核图标 --></svg></span>
      审核记录
    </div>
  </div>
  <div class="rd-card-body" style="display:block">
    <!-- 驳回提示（仅修改弹窗中、status==='2'时显示） -->
    <el-alert v-if="data.status === '2'" type="warning" :closable="false" show-icon class="reject-alert">
      <template #title>该记录已被驳回，请根据审核意见修改后重新提交</template>
    </el-alert>
    <!-- 审核时间线 -->
    <div class="rd-timeline">
      <div class="rd-timeline-item" v-for="log in data.auditLogList" :key="log.logId">
        <div class="rd-timeline-dot" :class="{ 'rd-timeline-dot--success': log.auditAction === '1', 'rd-timeline-dot--error': log.auditAction === '2' }"></div>
        <div class="rd-timeline-content">
          <div class="rd-timeline-header">
            <span class="rd-timeline-title">
              <el-tag v-if="log.auditAction === '1'" type="success" size="small" effect="light" round>审核通过</el-tag>
              <el-tag v-else-if="log.auditAction === '2'" type="danger" size="small" effect="light" round>审核驳回</el-tag>
            </span>
            <span class="rd-timeline-time">{{ log.auditTime }}</span>
          </div>
          <div class="rd-timeline-body">
            <div class="rd-item"><span class="rd-label">审核人</span><div class="rd-value">{{ log.auditBy || '-' }}</div></div>
          </div>
          <div class="rd-timeline-comment" v-if="log.auditRemark">
            <strong>审核意见：</strong>{{ log.auditRemark }}
          </div>
        </div>
      </div>
    </div>
    <!-- 空状态（查看弹窗中无审核记录时显示） -->
    <div class="rd-empty" v-if="!data.auditLogList || data.auditLogList.length === 0">
      <svg class="rd-empty-icon" width="40" height="40"><!-- 空状态图标 --></svg>
      <p class="rd-empty-text">暂无审核记录</p>
    </div>
  </div>
</section>
```

**驳回提示 Alert 样式：**

```css
.reject-alert {
  margin-bottom: 16px;
}
```

**视觉规范：**
- 卡片头部**添加折叠按钮**，与其他业务卡片保持一致的折叠交互
- 驳回提示 Alert：`type="warning"`，`closable="false"`，`show-icon`，位于时间线上方
- 驳回提示仅在**修改弹窗**中显示，查看弹窗和审批弹窗不显示。驳回状态码因业务模块而异，需根据各模块状态字典确定（如采购计划 `'6'`、采购订单 `'7'`），不要硬编码为固定值
- 审核动作标签：通过用 `el-tag type="success" effect="light" round`，驳回用 `el-tag type="danger" effect="light" round`
- 时间线圆点：通过用 `rd-timeline-dot--success`（绿色），驳回用 `rd-timeline-dot--error`（红色）
- 时间线方向：按时间正序排列（最早的在最上方），展示完整审核历程
- 空状态：查看弹窗中无审核记录时显示 `rd-empty` 组件

### 3.7 空状态（Empty State）

用于无数据场景（如暂无审批、暂无退款）。

**结构：**
```html
<div class="rd-empty">
  <svg class="rd-empty-icon" width="40" height="40"><!-- 图标 --></svg>
  <p class="rd-empty-text">暂无XX记录</p>
</div>
```

**视觉规范：**
- 虚线边框：`1px dashed #e5e7eb`
- 背景：`#f9fafb`
- 圆角：12px
- 内边距：32px
- 图标：40×40，灰色 `#d1d5db`
- 文字：14px 中等粗体 `#9ca3af`
- 使用 `v-if/v-else` 与数据区互斥显示

### 3.8 进入动画

```css
@keyframes rdFadeIn {
  from { opacity: 0; transform: translateY(8px); }
  to { opacity: 1; transform: translateY(0); }
}
.rd-card { animation: rdFadeIn 0.4s ease-out forwards; }
.rd-card:nth-child(2) { animation-delay: 0.06s; }
.rd-card:nth-child(3) { animation-delay: 0.12s; }
.rd-card:nth-child(4) { animation-delay: 0.18s; }
```

卡片逐级淡入上移，营造层次感。

### 3.9 响应式

```css
@media (max-width: 768px) {
  .rd-grid, .rd-timeline-body { grid-template-columns: 1fr; }
  .rd-card-header { padding: 12px 16px; }
  .rd-card-body { padding: 16px; }
}
```

768px 以下信息网格和时间线网格切换为单列。

### 3.10 页面容器宽度（rd-page）

`rd-page` 是卡片容器的根节点，其宽度行为因使用场景而异：

| 场景 | 宽度行为 | 说明 |
|------|----------|------|
| 对话框详情（`rd-dialog` 内） | `max-width: none`（撑满对话框） | 由对话框 `width` 自然约束，无需额外限制 |
| 独立详情页（全屏页面） | `max-width: 840px`（居中） | 避免宽屏下内容行过长，影响阅读体验 |

**全局样式已自动处理**：`detail-page.scss` 中已包含 `.rd-dialog .rd-page { max-width: none; }` 规则，对话框场景无需在页面 `<style scoped>` 中额外覆盖。

**独立详情页**如需调整宽度限制，在页面 `<style scoped>` 中覆盖：
```css
:deep(.rd-page) {
  max-width: 1200px; /* 按需调整 */
}
```

> **⚠️ 常见问题**：对话框 `width` 超过 840px（如 1080px）时，如果卡片内容区明显比对话框窄、两侧出现大量留白，说明 `rd-page` 的 `max-width: 840px` 限制未被正确覆盖。请确认对话框添加了 `class="rd-dialog"`，全局规则即可生效。

---

## 四、落地指南

### 4.1 改造步骤（以 el-dialog 详情对话框为例）

1. **el-dialog 改造**
   - 移除 `title` 属性，改用 `#header` 插槽
   - 添加 `class="detail-dialog"`（类名按页面替换）
   - body 内根容器加 `class="rd-page"`

2. **el-dialog 样式覆盖**
   - 复制 `:deep(.detail-dialog ...)` 系列 5 条规则
   - 将 `detail-dialog` 替换为你的 class 名

3. **标题横幅**
   - 复制 `rd-detail-header` 模板结构
   - 替换 SVG 图标和标题文字
   - 副标题用现有编号字段 + `dict-tag` 状态

4. **卡片区块**
   - 按"基本信息 → 原因说明 → 审批/流程信息 → 关联信息"顺序排列
   - 每个区块复制 `rd-card` 模板
   - 替换卡片图标和标题

5. **信息网格**
   - 用 `rd-grid` + `rd-item` 替代 `el-descriptions`
   - 长文本字段加 `rd-item--full`
   - 空值用 `|| '暂无'` + `rd-value--muted`

6. **复制样式块**
   - 复制完整 CSS 到 `<style scoped>`
   - 无需修改，类名统一使用 `rd-` 前缀

### 4.2 类名命名约定

统一使用 `rd-` 前缀（**R**esponsive **D**etail），全站详情页共用同一套类名，无需按页面区分：

| 类名 | 组件 |
|------|------|
| `rd-detail-header` | 标题横幅 |
| `rd-page` | 页面容器 |
| `rd-card` / `rd-card-header` / `rd-card-body` | 卡片 |
| `rd-grid` / `rd-item` | 信息网格 |
| `rd-label` / `rd-value` | 字段标签与值 |
| `rd-amount` | 金额高亮 |
| `rd-timeline` | 时间线 |
| `rd-empty` | 空状态 |

### 4.3 el-dialog class 命名

每个详情对话框的 class 按业务命名，用于 `:deep()` 覆盖：

```css
:deep(.你的class名 .el-dialog__header) { ... }
:deep(.你的class名 .el-dialog__body) { ... }
```

---

## 五、完整 CSS 代码模板

> 以下为可直接复制使用的完整样式代码，适配所有详情页。复制到页面 `<style scoped>` 中即可。

```css
/* ===== 详情页卡片式样式（遵循 detail-page-style-guide 规范） ===== */

/* 覆盖 el-dialog 默认 header */
:deep(.detail-dialog .el-dialog__header) {
  padding: 0;
  margin: 0;
  border: none;
}
:deep(.detail-dialog .el-dialog__headerbtn) {
  top: 14px;
  right: 14px;
  z-index: 10;
}
:deep(.detail-dialog .el-dialog__headerbtn .el-dialog__close) {
  color: #fff;
  font-size: 20px;
}
:deep(.detail-dialog .el-dialog__headerbtn:hover .el-dialog__close) {
  color: #fff;
}
/* el-dialog body 背景 */
:deep(.detail-dialog .el-dialog__body) {
  padding: 12px 16px 16px;
  background: linear-gradient(135deg, #f8fafc 0%, #f1f5f9 100%);
}
/* 对话框内 rd-page 取消 max-width 限制，由对话框宽度自然约束卡片宽度 */
:deep(.detail-dialog .rd-page) {
  max-width: none;
}

/* ---- 标题横幅 ---- */
.rd-detail-header {
  display: flex;
  align-items: center;
  gap: 12px;
  padding: 12px 20px;
  background: linear-gradient(135deg, #1e3a8a 0%, #2563eb 60%, #3b82f6 100%);
  border-radius: 12px 12px 0 0;
  position: relative;
  overflow: hidden;
}
.rd-detail-header::before {
  content: '';
  position: absolute;
  top: -30px;
  right: -15px;
  width: 140px;
  height: 140px;
  border-radius: 50%;
  background: radial-gradient(circle, rgb(255 255 255 / 0.15) 0%, transparent 70%);
  pointer-events: none;
}
.rd-detail-header-icon {
  display: flex;
  align-items: center;
  justify-content: center;
  width: 40px;
  height: 40px;
  border-radius: 10px;
  background: rgb(255 255 255 / 0.2);
  border: 1px solid rgb(255 255 255 / 0.25);
  color: #fff;
  flex-shrink: 0;
  backdrop-filter: blur(4px);
  box-shadow: 0 4px 12px rgb(0 0 0 / 0.1);
}
.rd-detail-header-main {
  display: flex;
  flex-direction: column;
  gap: 4px;
  min-width: 0;
  padding-right: 36px;
}
.rd-detail-header-title {
  font-size: 18px;
  font-weight: 700;
  color: #fff;
  letter-spacing: -0.02em;
  line-height: 1.3;
}
.rd-detail-header-sub {
  display: flex;
  align-items: center;
  gap: 12px;
  flex-wrap: wrap;
}
.rd-detail-header-no {
  font-size: 13px;
  font-weight: 500;
  color: rgb(255 255 255 / 0.8);
  font-variant-numeric: tabular-nums;
}
.rd-detail-header-placeholder {
  font-size: 13px;
  color: rgb(255 255 255 / 0.6);
}

/* ---- 页面容器 ---- */
.rd-page {
  max-width: 840px;
  margin: 0 auto;
}

/* ---- 卡片 ---- */
.rd-card {
  background: #fff;
  border-radius: 12px;
  border: 1px solid #e5e7eb;
  box-shadow: 0 1px 2px 0 rgb(0 0 0 / 0.05);
  overflow: hidden;
  margin-bottom: 8px;
  transition: box-shadow 0.25s cubic-bezier(0.4, 0, 0.2, 1);
  animation: rdFadeIn 0.4s ease-out forwards;
}
.rd-card:hover {
  box-shadow: 0 4px 6px -1px rgb(0 0 0 / 0.1), 0 2px 4px -2px rgb(0 0 0 / 0.1);
}
.rd-card:last-child {
  margin-bottom: 0;
}
.rd-card-header {
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 8px 16px;
  background: linear-gradient(to right, #f9fafb, #fff);
  border-bottom: 1px solid #f3f4f6;
}
.rd-card-title {
  display: flex;
  align-items: center;
  gap: 8px;
font-size: 16px;
font-weight: 700;
color: #111827;
}
.rd-card-icon {
  display: flex;
  align-items: center;
  justify-content: center;
width: 32px;
height: 32px;
border-radius: 8px;
  background: #fff;
  border: 1px solid #e5e7eb;
  color: #2563eb;
  box-shadow: 0 1px 2px 0 rgb(0 0 0 / 0.05);
}
.rd-card-body {
  padding: 14px 16px;
}

/* ---- 信息网格 ---- */
.rd-grid {
  display: grid;
  grid-template-columns: repeat(2, 1fr);
  gap: 12px 24px;
}
.rd-item {
  display: flex;
  align-items: center;
  gap: 12px;
}
.rd-item--full {
  grid-column: 1 / -1;
}
.rd-label {
  flex: 0 0 auto;
  min-width: 72px;
  display: flex;
  align-items: center;
  font-size: 14px;
  font-weight: 500;
  color: #6b7280;
  white-space: nowrap;
}
.rd-label-dot {
  display: none;
}
.rd-value {
  flex: 1 1 auto;
  font-size: 14px;
  font-weight: 500;
  color: #111827;
  line-height: 1.5;
  padding-left: 12px;
  border-left: 1px solid #e5e7eb;
  min-width: 0;
}
.rd-value--large {
  font-size: 18px;
  font-weight: 700;
}
.rd-value--muted {
  color: #9ca3af;
  font-style: italic;
}

/* ---- 金额高亮（详情页金额统一标红） ---- */
.rd-amount {
  font-variant-numeric: tabular-nums;
  font-weight: 700;
  color: #dc2626;
}
/* rd-amount--negative 保留兼容，颜色与 rd-amount 一致 */
.rd-amount--negative {
  color: #dc2626;
}

/* ---- 审批时间线 ---- */
.rd-timeline {
  position: relative;
  padding-left: 24px;
}
.rd-timeline::before {
  content: '';
  position: absolute;
  left: 10px;
  top: 8px;
  bottom: 8px;
  width: 2px;
  background: linear-gradient(to bottom, #d1d5db, #e5e7eb);
  border-radius: 1px;
}
.rd-timeline-item {
  position: relative;
  padding-bottom: 10px;
}
.rd-timeline-item:last-child {
  padding-bottom: 0;
}
.rd-timeline-dot {
  position: absolute;
  left: -24px;
  top: 4px;
  width: 20px;
  height: 20px;
  border-radius: 50%;
  background: #fff;
  border: 3px solid #9ca3af;
  display: flex;
  align-items: center;
  justify-content: center;
  z-index: 1;
}
.rd-timeline-dot::after {
  content: '';
  width: 6px;
  height: 6px;
  border-radius: 50%;
  background: #9ca3af;
}
.rd-timeline-dot--success {
  border-color: #10b981;
  box-shadow: 0 0 0 4px #ecfdf5;
}
.rd-timeline-dot--success::after {
  background: #10b981;
}
.rd-timeline-dot--error {
  border-color: #ef4444;
  box-shadow: 0 0 0 4px #fef2f2;
}
.rd-timeline-dot--error::after {
  background: #ef4444;
}
.rd-timeline-content {
  background: #f9fafb;
  border-radius: 10px;
  padding: 10px;
  border: 1px solid #f3f4f6;
}
.rd-timeline-header {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-bottom: 6px;
}
.rd-timeline-title {
  font-weight: 600;
  color: #111827;
  font-size: 14px;
}
.rd-timeline-time {
  font-size: 12px;
  color: #6b7280;
}
.rd-timeline-body {
  display: grid;
  grid-template-columns: repeat(2, 1fr);
  gap: 10px 20px;
}
.rd-timeline-comment {
  margin-top: 6px;
  padding: 10px;
  background: #fff;
  border-radius: 8px;
  border-left: 3px solid #f59e0b;
  font-size: 14px;
  color: #374151;
  line-height: 1.6;
}

/* ---- 空状态 ---- */
.rd-empty {
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  padding: 20px;
  text-align: center;
  color: #9ca3af;
  background: #f9fafb;
  border-radius: 12px;
  border: 1px dashed #e5e7eb;
}
.rd-empty-icon {
  margin-bottom: 4px;
  color: #d1d5db;
}
.rd-empty-text {
  font-size: 14px;
  font-weight: 500;
  margin: 0;
}

/* ---- 进入动画 ---- */
@keyframes rdFadeIn {
  from {
    opacity: 0;
    transform: translateY(8px);
  }
  to {
    opacity: 1;
    transform: translateY(0);
  }
}
.rd-card:nth-child(2) { animation-delay: 0.06s; }
.rd-card:nth-child(3) { animation-delay: 0.12s; }
.rd-card:nth-child(4) { animation-delay: 0.18s; }

/* ---- 响应式 ---- */
@media (max-width: 768px) {
  .rd-grid,
  .rd-timeline-body {
    grid-template-columns: 1fr;
  }
  .rd-card-header {
    padding: 8px 12px;
  }
  .rd-card-body {
    padding: 12px;
  }
}
```

---

## 六、改造前后对照

### 改造前（el-collapse + el-descriptions）

```html
<el-dialog title="XX详情" v-model="open" width="900px" append-to-body>
  <el-collapse v-model="activeNames">
    <el-collapse-item title="基本信息" name="basic">
      <el-descriptions :column="3" border>
        <el-descriptions-item label="编号">{{ form.no }}</el-descriptions-item>
        <el-descriptions-item label="状态"><dict-tag :options="dict" :value="form.status" /></el-descriptions-item>
      </el-descriptions>
    </el-collapse-item>
  </el-collapse>
</el-dialog>
```

### 改造后（卡片式）

```html
<el-dialog v-model="open" width="900px" append-to-body draggable class="detail-dialog">
  <template #header>
    <div class="rd-detail-header">
      <div class="rd-detail-header-icon"><!-- SVG --></div>
      <div class="rd-detail-header-main">
        <div class="rd-detail-header-title">XX详情</div>
        <div class="rd-detail-header-sub" v-if="form.no">
          <span class="rd-detail-header-no">编号：{{ form.no }}</span>
          <dict-tag :options="dict" :value="form.status" />
        </div>
      </div>
    </div>
  </template>
  <div class="rd-page">
    <section class="rd-card">
      <div class="rd-card-header">
        <div class="rd-card-title">
          <span class="rd-card-icon"><!-- SVG --></span>
          基本信息
        </div>
      </div>
      <div class="rd-card-body">
        <div class="rd-grid">
          <div class="rd-item">
            <span class="rd-label"><span class="rd-label-dot"></span>编号</span>
            <div class="rd-value">{{ form.no }}</div>
          </div>
          <div class="rd-item">
            <span class="rd-label"><span class="rd-label-dot"></span>状态</span>
            <div class="rd-value"><dict-tag :options="dict" :value="form.status" /></div>
          </div>
        </div>
      </div>
    </section>
  </div>
</el-dialog>
```

---

## 七、适用范围

本规范适用于以下场景的详情展示：

| 场景 | 示例页面 |
|------|----------|
| 对话框详情 | 退货详情、订单详情（对话框模式） |
| 独立详情页 | 客户详情、线索详情、联系人详情、活动详情 |

**独立详情页**使用时，标题横幅可直接放在页面顶部（替代 `el-page-header`），背景渐变改为页面级；卡片容器 `rd-page` 的 `max-width: 840px` 限制可按需调整或去除。

---

## 八、注意事项

1. **字段不变原则**：改造只调整视觉样式，不增删数据字段，不修改业务逻辑
2. **状态展示**：统一使用 `dict-tag` 组件，保留字典映射和权限色
3. **空值处理**：文本类字段空值显示"暂无XX"灰色斜体，数据类字段空值用空状态组件
4. **scoped 样式穿透**：el-dialog `append-to-body` 时，需用 `:deep()` 覆盖 Element Plus 内部样式
5. **图标统一**：卡片图标使用 18×18 SVG，标题横幅图标使用 22×22 SVG，`stroke-width: 2`
6. **动画性能**：逐级淡入仅用 `transform` 和 `opacity`，不触发布局重排
7. **金额格式化**：所有金额、价格类数字使用千分位分隔，保留两位小数。通过 `formatAmount(val)` 函数实现：`Number(val).toLocaleString('zh-CN', { minimumFractionDigits: 2, maximumFractionDigits: 2 })`，模板中用 `{{ formatAmount(form.amount) }}` 调用
8. **空数据卡片默认折叠**：卡片如果暂无数据就默认收缩（`collapsedCards` 设为 `true`），在 `handleView` 中根据返回数据判断：`collapsedCards.xxx = !res.data.xxx`
9. **弹框可拖拽**：详情 el-dialog 添加 `draggable` 属性，鼠标放到标题横幅区域可整体移动弹框
10. **明细表格居中对齐**：详情页内的 el-table 所有列统一 `align="center"`，金额列用 `#default` 插槽 + `formatAmount` 渲染
11. **审核记录卡片位置**：统一放在所有业务卡片的最末尾（其他信息/备注之后），不穿插在中间；三弹窗（查看、修改、审批）统一展示。卡片标题统一为「审核记录」，禁止使用「审批信息」等名称。审批信息必须使用时间线（`rd-timeline`）展示，禁止使用 `rd-grid` 平铺审批人/审批时间/审批意见等字段
12. **驳回提示 Alert**：修改弹窗中驳回状态时，在审核记录卡片顶部显示 `el-alert type="warning"` 提示，引导用户参照审核意见修改后重新提交
13. **审核记录支持折叠**：审核记录卡片头部添加折叠按钮，与其他业务卡片保持一致的折叠交互体验
14. **对话框内卡片宽度**：`rd-page` 全局样式默认 `max-width: 840px`（为独立详情页设计），对话框场景下全局已自动覆盖为 `max-width: none`（见 `detail-page.scss` 中 `.rd-dialog .rd-page` 规则）。**无需在各页面的 `<style scoped>` 中重复添加 `:deep()` 覆盖**。如发现对话框内卡片明显比对话框窄、两侧留白过多，请检查 el-dialog 是否添加了 `class="rd-dialog"`
15. **查看对话框底部必须添加关闭按钮**：查看对话框（只读详情弹窗）必须在底部添加关闭按钮，方便用户在浏览完内容后快速关闭弹窗，特别是当页面字段较多需要上下滚动时。关闭按钮使用 `<el-button @click="viewOpen = false">关 闭</el-button>`，样式为默认样式（非 primary）。修改对话框使用「确定/取消」按钮组，审批对话框使用「通过/驳回/取消」按钮组，只有查看对话框使用单独的「关闭」按钮。
16. **禁止使用表单禁用模式展示查看详情**：查看详情必须使用独立的只读详情弹窗（`rd-grid` / `rd-item` / `rd-label` / `rd-value` 布局），禁止复用编辑表单弹窗并通过 `:disabled="formDisabled"` 禁用表单来模拟查看效果。禁用表单会显示灰色输入框，视觉体验差且与卡片式详情页规范不一致。详见第十章「查看与编辑弹窗分离规范」。
17. **流程图/图形化内容必须带颜色图例**：详情页中展示带颜色语义标注的图形内容（如流程中心-流程详情的流程图页签），必须在卡片头部（`rd-card-header`）右侧提供图例说明（`.diagram-legend`），逐项标注每种颜色色块（`.legend-swatch`）与含义。当前流程图有三类颜色标注：红色粗边框（`#ef4444`）=当前停留节点（`CurrentNodeProcessDiagramGenerator` 红框叠加）、绿色（`#10b981` 色块示意）=已流转节点/路径（Flowable 默认高亮）、白底=未流转节点/路径。后续如再扩展标注色，必须同步扩充图例项，禁止新增颜色语义而不更新图例。

---

## 十、查看与编辑弹窗分离规范

> **核心原则**：所有列表页面的「查看」按钮必须打开独立的只读详情弹窗，禁止复用编辑表单弹窗通过禁用表单来模拟查看效果。

### 10.1 问题背景

早期开发中，部分模块（如安全生产管理-企业档案下所有子页面）采用「表单禁用模式」实现查看功能：复用同一个 `el-dialog` + `el-form`，通过 `:disabled="formDisabled"` 禁用表单控件来模拟只读效果。这种做法存在以下问题：

| 问题 | 说明 |
|------|------|
| 视觉不一致 | 禁用的输入框显示灰色背景，与卡片式详情页的 `rd-grid` 标签-值布局风格完全不同 |
| 交互体验差 | 禁用输入框仍然保留输入框外观（边框、placeholder），用户无法快速区分「查看」和「编辑」状态 |
| 状态混乱 | 底部按钮通过 `v-if="!formDisabled"` 条件切换「确定/取消」和「关闭」，逻辑复杂且不清晰 |
| 数据冗余 | 查看时仍加载表单校验规则，增加了不必要的开销 |
| 违反规范 | 与 `detail-page-style-guide` 规范中「查看弹窗使用 `rd-grid` 只读布局」的要求不符 |

### 10.2 正确做法

采购管理-供应商信息页面（`pms/supplier/index.vue`）是正确实现的参考范例：使用**两个独立的 `el-dialog`**，分别用于编辑和查看。

#### 弹窗职责划分

| 弹窗 | 用途 | 绑定变量 | 布局方式 | 底部按钮 |
|------|------|----------|----------|----------|
| 编辑弹窗 | 新增 / 修改 | `open` | `el-form` + `el-row` / `el-col` 表单布局 | 确定 / 取消 |
| 查看弹窗 | 只读详情 | `viewOpen` | `rd-page` + `rd-card` + `rd-grid` + `rd-item` + `rd-label` + `rd-value` | 关闭 |

#### 代码结构模板

```html
<!-- ===== 编辑弹窗 ===== -->
<el-dialog v-model="open" width="860px" append-to-body draggable class="rd-dialog">
  <template #header>
    <div class="rd-detail-header">
      <div class="rd-detail-header-icon"><!-- SVG --></div>
      <span class="rd-detail-header-title">{{ title }}</span>
    </div>
  </template>
  <el-form ref="formRef" :model="form" :rules="rules" label-width="100px">
    <!-- 表单字段 -->
  </el-form>
  <template #footer>
    <el-button type="primary" @click="submitForm">确 定</el-button>
    <el-button @click="cancel">取 消</el-button>
  </template>
</el-dialog>

<!-- ===== 查看详情弹窗 ===== -->
<el-dialog v-model="viewOpen" width="860px" append-to-body draggable class="rd-dialog">
  <template #header>
    <div class="rd-detail-header">
      <div class="rd-detail-header-icon"><!-- SVG --></div>
      <span class="rd-detail-header-title">XX详情</span>
      <div class="rd-detail-header-sub" v-if="viewData.code">
        <div class="rd-detail-header-divider"></div>
        <span class="rd-detail-header-no">编号：{{ viewData.code }}</span>
      </div>
    </div>
  </template>
  <div class="rd-page">
    <section class="rd-card">
      <div class="rd-card-header">
        <div class="rd-card-title">
          <span class="rd-card-icon"><!-- SVG --></span>基本信息
        </div>
      </div>
      <div class="rd-card-body" style="display:block">
        <div class="rd-grid">
          <div class="rd-item">
            <span class="rd-label">字段名称</span>
            <div class="rd-value">{{ viewData.fieldName || '-' }}</div>
          </div>
          <!-- 全宽字段 -->
          <div class="rd-item rd-item--full">
            <span class="rd-label">长文本</span>
            <div class="rd-value">{{ viewData.longText || '-' }}</div>
          </div>
        </div>
      </div>
    </section>
  </div>
  <template #footer>
    <el-button @click="viewOpen = false">关 闭</el-button>
  </template>
</el-dialog>
```

#### Script 变量与函数模板

```javascript
// 弹窗状态
const open = ref(false)       // 编辑弹窗
const viewOpen = ref(false)   // 查看弹窗
const viewData = ref({})      // 查看数据
const title = ref('')         // 编辑弹窗标题

// 注意：不再需要 formDisabled 变量

// 查看 —— 使用独立弹窗
function handleView(row) {
  const id = row.id || ids.value[0]
  getXxx(id).then(response => {
    viewData.value = response.data
    viewOpen.value = true
  })
}

// 新增 —— 使用编辑弹窗
function handleAdd() {
  reset()
  open.value = true
  title.value = '添加XX'
}

// 修改 —— 使用编辑弹窗
function handleUpdate(row) {
  reset()
  const id = row.id || ids.value[0]
  getXxx(id).then(response => {
    form.value = response.data
    open.value = true
    title.value = '修改XX'
  })
}
```

### 10.3 查看弹窗设计要点

1. **标题横幅带副标题**：查看弹窗标题使用固定文字（如「供应商详情」），副标题显示编号信息（如「编码：SUP001」），编辑弹窗标题使用动态文字（如「添加供应商」/「修改供应商」）
2. **卡片支持折叠**：查看弹窗中的 `rd-card-header` 添加 `@click="toggleCard('vcX')"` 和折叠按钮，与编辑弹窗保持一致的交互体验。卡片键使用 `vc0`/`vc1`/`vc2`... 前缀（view card），并在 `useDetailCard` 中注册
3. **空数据卡片隐藏**：使用 `v-if` 条件渲染，当卡片内所有字段均为空时整个卡片不显示（如 `v-if="viewData.remark"`）
4. **字典字段使用 `dict-tag`**：查看弹窗中的字典类型字段（如状态、类型）使用 `<dict-tag :options="xxx" :value="viewData.xxx" />` 组件渲染，与编辑弹窗的 `el-select` 下拉形成区分
5. **状态字段使用 `badge`**：状态类字段（如正常/停用、是否高危等）在查看弹窗中使用 `badge` 组件展示，保持与列表页一致的视觉风格
6. **附件字段使用文件链接列表**：查看弹窗中的附件字段禁止使用 `<file-upload :disabled="true" />` 组件（显示带边框的文件框，不美观），必须使用 `.rd-file-links` + `.rd-file-link` 文件链接列表布局，并集成 `FilePreview` 组件支持在线预览。详见第十章第 10.7 节「附件字段展示规范」
7. **空值统一显示 `-`**：所有字段空值使用 `|| '-'` 处理，如 `{{ viewData.fieldName || '-' }}`

### 10.4 禁止事项

| 禁止做法 | 说明 |
|----------|------|
| 禁用表单模拟查看 | 禁止使用 `:disabled="formDisabled"` 在 `el-form` 或各个 `el-input` / `el-select` 上来模拟查看效果 |
| 条件切换底部按钮 | 禁止使用 `v-if="!formDisabled"` / `v-if="formDisabled"` 在底部按钮上切换「确定/取消」和「关闭」 |
| 复用同一弹窗 | 禁止新增、修改、查看共用同一个 `el-dialog`，必须至少拆分为编辑弹窗 + 查看弹窗两个 |
| 表单控件只读模式 | 禁止在查看弹窗中使用 `el-input` / `el-select` / `el-date-picker` 等表单控件（即使是 `disabled` 状态） |
| `file-upload` 禁用模式 | 禁止在查看弹窗中使用 `<file-upload :disabled="true" />` 组件展示附件（带边框文件框+预览链接，视觉杂乱），必须使用 `.rd-file-item` 文件链接列表 + `FilePreview` 组件 |
| 图片附件使用 `el-input` | 禁止在查看弹窗中使用 `el-input` 展示图片附件路径，应使用 `<image-preview>` 或 `.rd-file-item` 链接列表 |
| `el-link` + `el-button` 旧模式 | 禁止在查看弹窗中使用 `<el-link target="_blank">` + `<el-button>预览</el-button>` 组合展示附件，必须使用 `.rd-file-item` + `.rd-file-link` + `.rd-file-dl` 统一模式 |
| `<a target="_blank">` 下载 | 禁止使用 `<a :href target="_blank">`、手动 `fetch` + `Blob`、`createElement('a')` 或 `proxy.$download.resource()` 方式下载文件，必须使用项目内置的 `downloadFile(url)` 工具函数（`@/utils/downloadFile`，后端设置 `Content-Disposition: attachment` 头强制下载，完美兼容 Chrome） |

### 10.5 改造步骤

对于已使用「表单禁用模式」的页面，按以下步骤改造：

1. **添加 `viewOpen` 和 `viewData` 变量**
2. **删除 `formDisabled` 变量**
3. **编辑弹窗清理**：移除 `el-form` 上的 `:disabled="formDisabled"`，移除各表单控件上的 `:disabled="formDisabled"`，底部按钮改为固定的「确定/取消」
4. **新增查看弹窗**：在编辑弹窗后添加独立的查看弹窗，使用 `rd-page` / `rd-card` / `rd-grid` / `rd-item` / `rd-label` / `rd-value` 布局
5. **修改 `handleView` 函数**：改为设置 `viewData` 并打开 `viewOpen`
6. **修改 `handleAdd` / `handleUpdate` 函数**：移除 `formDisabled.value = false` 赋值
7. **特殊控件处理**：对于 `el-input-number` 等有条件渲染的控件（如 `v-if="!formDisabled"`），移除条件判断，统一使用编辑控件
8. **附件字段处理**：将 `<file-upload :disabled="true" />` 替换为 `.rd-file-links` 文件链接列表 + `FilePreview` 组件（详见 10.7 节）

### 10.6 附件字段展示规范

查看弹窗中的附件字段（如课件附件、SDS附件、证照附件等）禁止使用 `<file-upload :disabled="true" />` 组件，必须使用文件链接列表 + `FilePreview` 组件。

#### 10.6.1 问题背景

`<file-upload :disabled="true" />` 组件在查看弹窗中存在以下问题：

| 问题 | 说明 |
|------|------|
| 视觉杂乱 | 每个文件显示为带边框的独立框体，与 `rd-grid` 只读布局风格不一致 |
| 重复链接 | 文件名和「预览」链接分开显示，功能冗余 |
| 边框干扰 | `border: 1px solid #e4e7ed` 样式在卡片式布局中显得突兀 |
| 无法区分 | 多个附件时，框体堆叠不美观，无法快速浏览文件列表 |

#### 10.6.2 正确做法

使用 `.rd-file-item` 包裹 `.rd-file-link`（文件名框，可点击预览）和 `.rd-file-dl`（下载按钮，框外独立展示），集成 `FilePreview` 组件支持在线预览。

**显示效果：**

```
┌─────────────────────────┐   ⬇ 下载
│ 📄 课程安全管理.pdf      │
└─────────────────────────┘
┌─────────────────────────┐   ⬇ 下载
│ 📊 培训数据.xlsx         │
└─────────────────────────┘
```

- 点击**文件名框**（`.rd-file-link`）→ 打开 `FilePreview` 组件在线预览（支持图片/PDF/Word/Excel/视频）
- 点击**下载**（`.rd-file-dl`，框外独立展示）→ 使用 JavaScript 强制下载文件（非浏览器内联预览）
- 文件框与下载按钮之间有 10px 间距，视觉清晰分离
- 多个文件自动换行排列，支持逗号分隔的文件路径字符串

#### 10.6.3 代码模板

```html
<!-- 在查看弹窗的 rd-grid 中 -->
<div class="rd-item rd-item--full" v-if="viewData.attachment">
  <span class="rd-label">附件</span>
  <div class="rd-value">
    <div class="rd-file-links" v-if="viewData.attachment">
      <div class="rd-file-item" v-for="(url, idx) in String(viewData.attachment).split(',')" :key="idx">
        <div class="rd-file-link" @click="handleFilePreview(url)">
          <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg>
          <span class="rd-file-name">{{ url.includes('/') ? url.substring(url.lastIndexOf('/') + 1) : url }}</span>
        </div>
        <span class="rd-file-dl" @click="handleFileDownload(url)">
          <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><polyline points="7 10 12 15 17 10"/><line x1="12" y1="15" x2="12" y2="3"/></svg>
          下载
        </span>
      </div>
    </div>
  </div>
</div>
```

> **注意**：`.rd-file-item` 是包裹层，包含 `.rd-file-link`（文件名框，点击预览）和 `.rd-file-dl`（下载按钮，框外独立展示）两个并列子元素。下载按钮**不在**文件框内部，而是作为框外的独立元素。

#### 10.6.4 Script 部分

```javascript
// 1. 导入 FilePreview 组件
import FilePreview from '@/components/FilePreview/index.vue'

// 2. 定义 baseUrl
const baseUrl = import.meta.env.VITE_APP_BASE_API

// 3. 添加预览函数
function handleFilePreview(url) {
  const name = url.includes('/') ? url.substring(url.lastIndexOf('/') + 1) : url
  proxy.$refs.filePreviewRef.open(url, name)
}

// 4. 添加下载函数（使用项目内置 downloadFile 工具函数）
function handleFileDownload(url) {
downloadFile(url)
}
```

> **注意**：下载函数必须使用项目内置的 `downloadFile(url)` 工具函数（`@/utils/downloadFile`），不能用 `<a :href target="_blank">`、手动 `fetch`/`createElement('a')` 或 `proxy.$download.resource()` 方式。原因：
> 1. `<a target="_blank">` 方式：浏览器会对 PDF/图片等文件内联显示而非下载
> 2. 手动 `fetch` + `Blob` 方式：Chrome 跨域时会忽略 `download` 属性，且可能触发 CORS 预检请求导致失败
> 3. `proxy.$download.resource()` 方式：使用原生 `axios`（无拦截器），且 `this` 上下文可能丢失，错误被静默吞掉
> 4. `downloadFile(url)` 方式：使用项目配置的 `request` 实例（自动携带 Token、完整拦截器），通过后端 `/common/download/resource` 接口设置 `Content-Disposition: attachment` 强制下载，前端使用同源 `Blob URL` + `<a download>` 触发保存，完美兼容 Chrome/Firefox/Edge/Safari
>
> 需要在页面 `<script setup>` 中导入 `import { downloadFile } from '@/utils/downloadFile'`。

#### 10.6.5 模板末尾添加组件

在页面模板末尾（`</div>` 之前）添加：
```html
<file-preview ref="filePreviewRef" />
```

#### 10.6.6 CSS 样式（全局，已内置）

以下样式已在 `detail-page.scss` 中定义，无需在各页面重复添加：

```scss
.rd-file-links { display: flex; flex-wrap: wrap; gap: 8px; }
.rd-file-item { display: inline-flex; align-items: center; gap: 10px; }
.rd-file-link {
  display: inline-flex; align-items: center; gap: 6px;
  padding: 4px 12px; background: #f8fafc;
  border: 1px solid #e2e8f0; border-radius: 6px;
  font-size: 13px; transition: all 0.15s ease;
  max-width: 100%; cursor: pointer;
}
.rd-file-link:hover { background: #eef2ff; border-color: #c7d2fe; }
.rd-file-link svg { flex-shrink: 0; color: #6366f1; }
.rd-file-link .rd-file-name { color: #4f46e5; font-weight: 500; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.rd-file-link:hover .rd-file-name { text-decoration: underline; }
.rd-file-dl {
  display: inline-flex; align-items: center; gap: 3px;
  color: #94a3b8; font-size: 13px; font-weight: 500;
  cursor: pointer; flex-shrink: 0; padding: 4px 8px;
  border-radius: 6px; transition: all 0.15s ease; user-select: none;
}
.rd-file-dl:hover { background: #eef2ff; color: #4338ca; }
.rd-file-dl svg { flex-shrink: 0; }
```

> **重要**：`.rd-file-dl` 是 `.rd-file-item` 的直接子元素，与 `.rd-file-link` 是兄弟关系，不是 `.rd-file-link` 的子元素。由于 `el-dialog` 使用 `append-to-body` 会将内容移到 `document.body` 下，这些样式必须放在全局 `detail-page.scss` 中，不能放在各页面的 `<style scoped>` 中。

#### 10.6.7 注意事项

| 注意点 | 说明 |
|--------|--------|
| 逗号分隔 | 附件字段值可能是逗号分隔的多个文件路径字符串，使用 `String(value).split(',')` 解析 |
| 文件名提取 | 从 URL 路径中提取文件名：`url.substring(url.lastIndexOf('/') + 1)` |
| `baseUrl` | 需要在 Script 中定义 `const baseUrl = import.meta.env.VITE_APP_BASE_API`，用于拼接文件下载链接 |
| 图片附件 | 如果是纯图片附件，可使用 `<image-preview>` 组件代替文件链接列表 |
| FilePreview 组件 | 支持图片（jpg/png/gif/svg/webp）、PDF、Word（docx）、Excel（xlsx/xls）、视频（mp4/avi/webm）格式在线预览，不支持的格式显示下载按钮 |
| 下载强制触发 | 下载必须使用项目内置的 `downloadFile(url)` 工具函数（`@/utils/downloadFile`），通过后端 `/common/download/resource` 接口设置 `Content-Disposition: attachment` 头强制下载，前端使用同源 `Blob URL` + `<a download>` 触发保存，不能用 `<a target="_blank">`、手动 `fetch`、`createElement('a')` 或 `proxy.$download.resource()` 方式（Chrome 兼容性问题） |
| 样式全局生效 | 附件相关 CSS 样式必须在全局 `detail-page.scss` 中定义，不能放在 `<style scoped>` 中（`el-dialog append-to-body` 会移出组件 DOM） |

### 10.7 参考页面

| 页面 | 路径 | 说明 |
|------|------|------|
| 质量文档 | `qms/doc/index.vue` | 已按规范改造完成（`.rd-file-item` 模式） |
| 供应商信息 | `pms/supplier/index.vue` | 正确实现的参考范例，查看弹窗使用 `rd-grid` 只读布局 |
| 资质管理 | `pms/qualification/index.vue` | 已按规范改造完成 |
| 采购合同 | `pms/contract/index.vue` | 已按规范改造完成 |
| 采购发票 | `pms/invoice/index.vue` | 已按规范改造完成 |
| 营销合同 | `mk/contract/index.vue` | 已按规范改造完成 |
| 营销发票 | `mk/invoice/index.vue` | 已按规范改造完成 |
| 回款管理 | `mk/payment/index.vue` | 已按规范改造完成 |
| 企业档案 | `safety/arch/enterprise/index.vue` | 已按规范改造完成 |
| 区域管理 | `safety/arch/area/index.vue` | 已按规范改造完成 |
| 证照管理 | `safety/arch/cert/index.vue` | 已按规范改造完成（`.rd-file-item` 模式） |
| 特种设备 | `safety/arch/equipment/index.vue` | 已按规范改造完成 |
| 危化品 | `safety/arch/material/index.vue` | 已按规范改造完成（`.rd-file-item` 模式） |
| 特种人员 | `safety/arch/worker/index.vue` | 已按规范改造完成 |
| 风险点管理 | `safety/dualcontrol/risk/index.vue` | 已按规范改造完成 |
| 排查任务 | `safety/dualcontrol/task/index.vue` | 已按规范改造完成 |
| 隐患管理 | `safety/dualcontrol/hazard/index.vue` | 已按规范改造完成 |
| 培训课程 | `safety/training/course/index.vue` | 已按规范改造完成（`.rd-file-item` 模式） |
| 培训证书 | `safety/training/cert/index.vue` | 已按规范改造完成 |
| 参训人员 | `safety/training/attendee/index.vue` | 已按规范改造完成 |
| 培训计划 | `safety/training/plan/index.vue` | 已按规范改造完成 |
| 培训记录 | `safety/training/record/index.vue` | 已按规范改造完成 |
| 应急预案 | `safety/emergency/plan/index.vue` | 已按规范改造完成 |
| 应急物资 | `safety/emergency/material/index.vue` | 已按规范改造完成 |
| 事故管理 | `safety/emergency/incident/index.vue` | 已按规范改造完成 |
| 应急演练 | `safety/emergency/drill/index.vue` | 已按规范改造完成 |
| 到期提醒 | `safety/remind/index.vue` | 已按规范改造完成 |

---

## 九、物料选择规范

> **核心原则**：所有业务模块中的物料数据必须来源于仓库管理（WMS）的物料主数据，禁止手工输入物料编码/名称/规格。物料单位使用 `wms_unit` 字典下拉，与物料主数据保持一致。

### 9.1 适用范围

| 场景 | 示例页面 |
|------|----------|
| 明细表格内联编辑 | 采购计划明细、采购申请明细、营销订单明细 |
| 表单对话框选择 | 供货清单（供应商供货物料选择） |
| 查看弹窗明细展示 | 所有含物料明细的查看弹窗 |

### 9.2 实现模式

#### 1. 导入 API 与字典

```javascript
import { listMaterial } from '@/api/wms/material'
// 字典：wms_unit（计量单位）
const { wms_unit } = proxy.useDict('wms_unit')
```

#### 2. 加载物料选项

页面初始化时加载状态正常的物料列表：

```javascript
const materialOptions = ref([])

function loadMaterialOptions() {
  listMaterial({ pageNum: 1, pageSize: 999, status: '0' }).then(res => {
    materialOptions.value = res.rows || []
  })
}

// 在 getList() 之前调用
loadMaterialOptions()
getList()
```

#### 3. 明细表格 — 物料选择列（编辑模式）

用 `el-select filterable` 替代手工输入，选项标签格式为 `编码 - 名称`：

```html
<el-table-column label="物料" prop="materialId" min-width="200">
  <template #default="scope">
    <el-select v-model="scope.row.materialId" filterable clearable size="small"
      placeholder="请选择物料" style="width: 100%"
      @change="(val) => onMaterialChange(val, scope.$index)">
      <el-option v-for="m in materialOptions" :key="m.materialId"
        :label="m.materialCode + ' - ' + m.materialName" :value="m.materialId" />
    </el-select>
  </template>
</el-table-column>
```

#### 4. 选择后自动带出物料信息

```javascript
function onMaterialChange(val, index) {
  const matched = materialOptions.value.find(m => m.materialId === val)
  if (matched) {
    form.value.detailList[index].materialCode = matched.materialCode
    form.value.detailList[index].materialName = matched.materialName
    form.value.detailList[index].specification = matched.specModel  // 注意字段名映射
    form.value.detailList[index].unit = matched.unit
  }
}
```

> **⚠️ 字段名映射**：WMS 物料主数据使用 `specModel`，部分业务表使用 `specification` 或 `specModel`，需在 `onMaterialChange` 中做对应映射。

#### 5. 单位列 — 编辑模式

使用 `wms_unit` 字典下拉，选择物料后自动带入但可修改：

```html
<el-table-column label="单位" prop="unit" width="90">
  <template #default="scope">
    <el-select v-model="scope.row.unit" size="small" placeholder="单位" style="width: 100%">
      <el-option v-for="d in wms_unit" :key="d.value" :label="d.label" :value="d.value" />
    </el-select>
  </template>
</el-table-column>
```

#### 6. 规格型号列 — 编辑模式

选择物料后自动带入，只读展示（不加输入框）：

```html
<el-table-column label="规格型号" prop="specification" min-width="120">
  <template #default="scope"><span>{{ scope.row.specification }}</span></template>
</el-table-column>
```

#### 7. 查看弹窗 — 单位列展示

使用 `dict-tag` 组件渲染单位字典：

```html
<el-table-column label="单位" prop="unit" width="80" align="center">
  <template #default="scope">
    <dict-tag :options="wms_unit" :value="scope.row.unit" />
  </template>
</el-table-column>
```

#### 8. 新增明细行 — 初始化 materialId

```javascript
function handleAddDetail() {
  if (!form.value.detailList) form.value.detailList = []
  form.value.detailList.push({
    materialId: null,    // 物料选择绑定字段
    materialCode: '',   // 自动带出
    materialName: '',   // 自动带出
    specification: '',   // 自动带出（或 specModel）
    unit: '',           // 自动带出（wms_unit 字典值）
    // ... 其他业务字段
  })
}
```

### 9.3 表单对话框中的物料选择

对于非表格场景（如供货清单的表单选择），使用相同模式：

```html
<el-form-item label="物料" prop="materialId">
  <el-select v-model="form.materialId" filterable placeholder="请选择物料"
    style="width: 100%" @change="onMaterialChange">
    <el-option v-for="m in materialOptions" :key="m.materialId"
      :label="m.materialCode + ' - ' + m.materialName" :value="m.materialId" />
  </el-select>
</el-form-item>
```

```javascript
function onMaterialChange(val) {
  const matched = materialOptions.value.find(m => m.materialId === val)
  if (matched) {
    form.value.materialCode = matched.materialCode
    form.value.materialName = matched.materialName
    form.value.specModel = matched.specModel
    form.value.unit = matched.unit
  }
}
```

### 9.4 注意事项

1. **数据来源统一**：物料编码、名称、规格型号均从 WMS 物料主数据带出，禁止手工输入
2. **单位字典统一**：所有物料相关页面的单位列使用 `wms_unit` 字典，不在页面内自定义单位选项
3. **filterable 必加**：物料下拉必须添加 `filterable` 属性，支持输入关键词搜索
4. **status 过滤**：加载物料选项时过滤 `status: '0'`（正常状态），停用物料不参与选择
5. **字段名映射**：WMS 物料的 `specModel` 字段在不同业务表可能映射为 `specification` 或 `specModel`，`onMaterialChange` 中需正确对应
6. **查看弹窗单位展示**：查看弹窗中的单位列使用 `dict-tag` 组件渲染，编辑弹窗中使用 `el-select` 下拉

---

## 十一、表单弹窗字段分组规范

> **核心原则**：所有新增、修改、查看详情弹窗中的字段必须按业务逻辑分组为独立卡片（`rd-card`），禁止将所有字段平铺在同一个无标题的表单区域中。分组应贴合业务语义，让用户一眼就能定位到所需信息。

### 11.1 问题背景

早期部分页面（如生产管控-资源管理、班次管理）的编辑弹窗采用扁平表单布局——所有字段直接放在 `el-form` 下，用 `el-row` / `el-col` 排列，没有任何分组标题或视觉分隔。这种做法存在以下问题：

| 问题 | 说明 |
|------|------|
| 信息层次弱 | 所有字段混在一起，用户无法快速定位「我要改哪个字段」 |
| 缺乏业务语义 | 表单没有分组标题，无法体现字段的业务归属关系 |
| 视觉拥挤 | 字段之间没有明确的视觉边界，长表单尤其杂乱 |
| 与查看弹窗不一致 | 查看弹窗已按卡片分组，编辑弹窗却是扁平表单，体验割裂 |
| 折叠缺失 | 编辑弹窗无法折叠不相关的分组，字段多时需上下滚动查找 |

### 11.2 适用范围

| 场景 | 是否需要分组 | 说明 |
|------|-------------|------|
| 编辑弹窗（新增/修改） | ✅ 必须分组 | 用 `rd-card` 包裹 `el-form`，每个卡片对应一个业务分组 |
| 查看详情弹窗 | ✅ 必须分组 | 与编辑弹窗分组保持一致，用 `rd-grid` + `rd-item` 展示 |


### 11.3 分组原则

#### 11.3.1 按业务语义分组，不要按字段类型分组

| ✅ 正确分组 | ❌ 错误分组 |
|------------|-----------|
| 基本信息（编码、名称、类型、状态） | 文本字段组（所有 input 放一起） |
| 生产归属（车间、产线） | 下拉字段组（所有 select 放一起） |
| 时间与工时（开始时间、结束时间、休息时长、可用工时） | 数字字段组（所有 input-number 放一起） |
| 联系信息（联系人、电话、地址） | 必填字段组 |
| 资质信息（证书编号、有效期、发证机构） | 选填字段组 |

#### 11.3.2 分组粒度——不多不少，3~6 字段一组

- **每组 3~6 个字段**为宜，太少（1~2 个）显得碎片化，太多（>8 个）失去分组意义
- 总字段数 ≤ 4 个时，可以只用一个「基本信息」卡片
- 总字段数 5~10 个时，分为 2~3 个卡片
- 总字段数 > 10 个时，分为 3~5 个卡片
- **「其他信息」卡片**始终放在最后，包含备注、创建时间等附属字段

#### 11.3.3 分组标题要直观易懂

| ✅ 好的标题 | ❌ 差的标题 |
|-----------|-----------|
| 基本信息 | 信息 |
| 生产归属 | 关联数据 |
| 时间与工时 | 时间字段 |
| 联系信息 | 人员信息 |
| 资质证照 | 证书 |
| 分类与登记 | 分类信息 |
| 其他信息 | 备注 |

#### 11.3.4 编辑弹窗与查看弹窗分组必须一致

同一个页面的编辑弹窗和查看弹窗，卡片分组数量、标题、顺序、包含的字段必须完全一致。区别仅在于：
- 编辑弹窗：卡片内用 `el-form-item` + `el-input` / `el-select` 等表单控件
- 查看弹窗：卡片内用 `rd-grid` + `rd-item` + `rd-label` + `rd-value` 只读布局

### 11.4 编辑弹窗分组实现

编辑弹窗的 `el-form` 内部用 `rd-page` > `rd-card` 包裹，每个卡片对应一个业务分组，带折叠按钮。

#### 11.4.1 代码模板

```html
<el-dialog v-model="open" width="700px" append-to-body draggable class="rd-dialog">
  <template #header>
    <div class="rd-detail-header">
      <div class="rd-detail-header-icon"><!-- SVG 图标 --></div>
      <span class="rd-detail-header-title">{{ title }}</span>
    </div>
  </template>
  <el-form ref="formRef" :model="form" :rules="rules" label-width="120px">
    <div class="rd-page">
      <!-- 卡片1：基本信息 -->
      <section class="rd-card">
        <div class="rd-card-header" @click="toggleCard('c0')">
          <div class="rd-card-title">
            <span class="rd-card-icon"><!-- SVG 18x18 --></span>
            基本信息
          </div>
          <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c0 }" aria-label="折叠">
            <svg width="16" height="16"><!-- 折叠箭头 --></svg>
          </button>
        </div>
        <div class="rd-card-body" v-show="!collapsedCards.c0">
          <el-row :gutter="20">
            <el-col :span="12"><el-form-item label="编码" prop="code"><el-input v-model="form.code" /></el-form-item></el-col>
            <el-col :span="12"><el-form-item label="名称" prop="name"><el-input v-model="form.name" /></el-form-item></el-col>
          </el-row>
        </div>
      </section>
      <!-- 卡片2：业务分组 -->
      <section class="rd-card">
        <div class="rd-card-header" @click="toggleCard('c1')">
          <div class="rd-card-title">
            <span class="rd-card-icon"><!-- SVG --></span>
            业务分组标题
          </div>
          <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c1 }" aria-label="折叠">
            <svg width="16" height="16"><!-- 折叠箭头 --></svg>
          </button>
        </div>
        <div class="rd-card-body" v-show="!collapsedCards.c1">
          <el-row :gutter="20">
            <el-col :span="12"><el-form-item label="字段A" prop="fieldA"><el-input v-model="form.fieldA" /></el-form-item></el-col>
            <el-col :span="12"><el-form-item label="字段B" prop="fieldB"><el-input v-model="form.fieldB" /></el-form-item></el-col>
          </el-row>
        </div>
      </section>
      <!-- 卡片3：其他信息（始终放最后） -->
      <section class="rd-card">
        <div class="rd-card-header" @click="toggleCard('c2')">
          <div class="rd-card-title">
            <span class="rd-card-icon"><!-- SVG --></span>
            其他信息
          </div>
          <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c2 }" aria-label="折叠">
            <svg width="16" height="16"><!-- 折叠箭头 --></svg>
          </button>
        </div>
        <div class="rd-card-body" v-show="!collapsedCards.c2">
          <el-form-item label="备注" prop="remark"><el-input v-model="form.remark" type="textarea" :rows="2" /></el-form-item>
        </div>
      </section>
    </div>
  </el-form>
  <template #footer>
    <el-button type="primary" @click="submitForm">确 定</el-button>
    <el-button @click="cancel">取 消</el-button>
  </template>
</el-dialog>
```

#### 11.4.2 折叠键注册

编辑弹窗卡片键使用 `c0` / `c1` / `c2` 前缀（card），查看弹窗卡片键使用 `vc0` / `vc1` / `vc2` 前缀（view card），统一在 `useDetailCard` 中注册：

```javascript
import { useDetailCard } from '@/composables/useDetailCard'

// c0/c1/c2 = 编辑弹窗卡片，vc0/vc1/vc2 = 查看弹窗卡片
const { collapsedCards, toggleCard } = useDetailCard(["c0","c1","c2","vc0","vc1","vc2"])
```

### 11.5 查看弹窗分组实现

查看弹窗的分组与编辑弹窗完全对应，仅布局方式不同（用 `rd-grid` 只读布局替代 `el-form` 表单布局）：

```html
<el-dialog v-model="viewOpen" width="700px" append-to-body draggable class="rd-dialog">
  <template #header>
    <div class="rd-detail-header">
      <div class="rd-detail-header-icon"><!-- SVG --></div>
      <span class="rd-detail-header-title">XX详情</span>
      <div class="rd-detail-header-sub" v-if="viewData.code">
        <div class="rd-detail-header-divider"></div>
        <span class="rd-detail-header-no">编码：{{ viewData.code }}</span>
      </div>
    </div>
  </template>
  <div class="rd-page">
    <!-- 卡片1：基本信息（与编辑弹窗对应） -->
    <section class="rd-card">
      <div class="rd-card-header" @click="toggleCard('vc0')">
        <div class="rd-card-title">
          <span class="rd-card-icon"><!-- SVG --></span>
          基本信息
        </div>
        <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.vc0 }" aria-label="折叠">
          <svg width="16" height="16"><!-- 折叠箭头 --></svg>
        </button>
      </div>
      <div class="rd-card-body" v-show="!collapsedCards.vc0" style="display:block">
        <div class="rd-grid">
          <div class="rd-item"><span class="rd-label">编码</span><div class="rd-value">{{ viewData.code || '-' }}</div></div>
          <div class="rd-item"><span class="rd-label">名称</span><div class="rd-value">{{ viewData.name || '-' }}</div></div>
        </div>
      </div>
    </section>
    <!-- 卡片2：业务分组（与编辑弹窗对应，始终显示） -->
    <section class="rd-card">
      <div class="rd-card-header" @click="toggleCard('vc1')">
        <div class="rd-card-title">
          <span class="rd-card-icon"><!-- SVG --></span>
          业务分组标题
        </div>
        <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.vc1 }" aria-label="折叠">
          <svg width="16" height="16"><!-- 折叠箭头 --></svg>
        </button>
      </div>
      <div class="rd-card-body" v-show="!collapsedCards.vc1" style="display:block">
        <div class="rd-grid">
          <div class="rd-item"><span class="rd-label">字段A</span><div class="rd-value">{{ viewData.fieldA || '-' }}</div></div>
          <div class="rd-item"><span class="rd-label">字段B</span><div class="rd-value">{{ viewData.fieldB || '-' }}</div></div>
        </div>
      </div>
    </section>
    <!-- 卡片3：其他信息（与编辑弹窗对应，始终显示） -->
    <section class="rd-card">
      <div class="rd-card-header" @click="toggleCard('vc2')">
        <div class="rd-card-title">
          <span class="rd-card-icon"><!-- SVG --></span>
          其他信息
        </div>
        <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.vc2 }" aria-label="折叠">
          <svg width="16" height="16"><!-- 折叠箭头 --></svg>
        </button>
      </div>
      <div class="rd-card-body" v-show="!collapsedCards.vc2" style="display:block">
        <div class="rd-grid">
          <div class="rd-item rd-item--full"><span class="rd-label">备注</span><div class="rd-value">{{ viewData.remark || '-' }}</div></div>
          <div class="rd-item"><span class="rd-label">创建时间</span><div class="rd-value">{{ viewData.createTime || '-' }}</div></div>
        </div>
      </div>
    </section>
  </div>
  <template #footer><el-button @click="viewOpen = false">关 闭</el-button></template>
</el-dialog>
```

### 11.6 分组示例

#### 11.6.1 资源管理（3 个卡片）

| 卡片 | 字段 | 图标语义 |
|------|------|----------|
| 基本信息 | 资源编码、产能单元、类型、状态 | 网格图标（核心标识） |
| 生产归属 | 车间、产线 | 工厂图标（生产归属关系） |
| 其他信息 | 备注 | 文档图标（附属信息） |

#### 11.6.2 班次管理（3 个卡片）

| 卡片 | 字段 | 图标语义 |
|------|------|----------|
| 基本信息 | 班次名称、状态 | 网格图标（核心标识） |
| 时间与工时 | 开始时间、结束时间、休息分钟、可用工时 | 时钟图标（时间与产能参数） |
| 其他信息 | 备注 | 文档图标（附属信息） |

#### 11.6.3 企业档案（3 个卡片）

| 卡片 | 字段 | 图标语义 |
|------|------|----------|
| 基本信息 | 企业名称、信用代码、行业类别、是否高危 | 企业图标 |
| 管理信息 | 法定代表人、安全负责人、安全管理机构、属地监管单位 | 人员图标 |
| 其他信息 | 备注 | 文档图标 |

#### 11.6.4 特种设备（3 个卡片）

| 卡片 | 字段 | 图标语义 |
|------|------|----------|
| 特种设备信息 | 设备编号、设备名称、型号规格、所属区域 | 设备图标 |
| 分类与登记 | 设备类别、特种子类、登记证号、检验有效期 | 证书图标 |
| 其他信息 | 责任人、备注 | 文档图标 |

### 11.7 注意事项

1. **禁止扁平表单**：编辑弹窗中禁止将所有字段直接放在 `el-form` 下没有任何分组标题的布局
2. **编辑与查看分组一致**：同一个页面的编辑弹窗和查看弹窗，卡片数量、标题、顺序必须完全一致
3. **查看弹窗卡片始终显示**：查看弹窗中所有卡片必须始终显示，**禁止使用 `v-if` 隐藏空数据卡片**。空字段统一显示 `-`，让用户能看到完整的分组结构。如果某卡片所有字段都为空，仍然显示该卡片，字段值显示为 `-`
4. **折叠键不冲突**：编辑弹窗用 `c0/c1/c2`，查看弹窗用 `vc0/vc1/vc2`，在同一 `useDetailCard` 调用中注册所有键
5. **el-select 宽度**：编辑弹窗中 `el-select` 必须添加 `style="width: 100%"`，确保下拉框撑满 `el-form-item`
6. **textarea 行数**：编辑弹窗中备注等长文本字段使用 `:rows="2"` 限制 textarea 高度，避免占用过多空间
7. **卡片图标选择**：每个卡片的 SVG 图标应与卡片标题语义相关（如时钟图标对应时间信息、工厂图标对应生产信息、文档图标对应备注信息）
8. **「其他信息」永远放最后**：所有页面最后一个卡片统一为「其他信息」，包含备注等附属字段，不要把备注放在「基本信息」卡片中
9. **分组必须细化到位（强制）**：字段数超过 6 个的"大杂烩"分组必须继续拆分，禁止出现"时间与金额""基本信息"混合 8 个以上字段、把联系人/链接/正文混入时间金额分组的做法。分组标题与内容严格对应：时间归「时间节点」类卡片、金额归「金额」类卡片、主体/单位归「招标与承接」「归属」类卡片、附件与正文/链接归「来源与正文」「附件」类卡片
10. **关键业务字段必须设为必填（强制）**：新增/编辑弹窗不能只要求名称类 1~2 个字段。判定标准——缺失后业务记录无法追溯、无法驱动后续流程或列表核心展示列的字段必须必填。已落地示例：招标公告（标题/信息类型/招标人/发布时间/截止时间）、投标项目（项目名称/招标人/负责人/递交截止）、保证金（项目/类型/金额/缴纳时间）、资质库（资料类型/名称/归属/发证日期）。必填通过 `rules` 前置校验实现，日期/下拉用 `trigger: 'change'`，输入框用 `trigger: 'blur'`

---

## 十二、详情页页签样式规范

### 12.1 适用场景

详情弹窗（el-dialog）中存在多个页签（el-tabs）时，必须统一使用本规范定义的页签样式，禁止使用 Element Plus 默认样式或 `type="border-card"` 等内置变体。参考实现：生产管控/工单管理的工单详情弹窗（`.wo-detail-tabs`）、设备管理/设备台账的设备详情弹窗（`.eq-detail-tabs`）。

### 12.2 使用方式

在详情弹窗的 `<el-tabs>` 上添加自定义 class（如 `wo-detail-tabs`、`eq-detail-tabs`、`xxx-detail-tabs`），然后在 `<style scoped>` 中统一覆写：

```vue
<el-tabs v-model="activeTab" class="eq-detail-tabs">
  <el-tab-pane label="设备详情" name="detail"> ... </el-tab-pane>
  <el-tab-pane label="工单记录" name="orders"> ... </el-tab-pane>
  <el-tab-pane label="变更日志" name="logs"> ... </el-tab-pane>
</el-tabs>
```

### 12.3 标准样式代码

```css
/* ===== 详情页签样式（统一规范） ===== */
.xxx-detail-tabs :deep(.el-tabs__header) { margin-bottom: 14px; }
.xxx-detail-tabs :deep(.el-tabs__nav-wrap::after) { height: 1px; background-color: #e2e8f0; }
.xxx-detail-tabs :deep(.el-tabs__item) { font-size: 14px; font-weight: 600; color: #64748b; padding: 0 20px; }
.xxx-detail-tabs :deep(.el-tabs__item.is-active) { color: #4f46e5; }
.xxx-detail-tabs :deep(.el-tabs__active-bar) { background-color: #4f46e5; height: 2px; border-radius: 2px; }
.xxx-detail-tabs :deep(.el-tab-pane) { min-height: 200px; }
```

### 12.4 设计要点

| 属性 | 值 | 说明 |
|------|-----|------|
| 字号 | 14px | 页签文字统一 14px |
| 字重 | 600 | 加粗，增强视觉层级 |
| 默认色 | `#64748b` (ink-500) | 未选中页签为中性灰色 |
| 激活色 | `#4f46e5` (brand-600) | 选中页签为品牌色靛紫 |
| 下划线高度 | 2px | 比默认 3px 更克制 |
| 下划线圆角 | 2px | 轻微圆角，柔和感 |
| 导航底线 | 1px `#e2e8f0` | 替换默认的 2px 蓝色线 |
| 页签间距 | `padding: 0 20px` | 左右各 20px 间距 |
| 最小高度 | 200px | 空内容时保持弹窗不塌陷 |

### 12.5 禁止事项

1. **禁止使用 `type="border-card"`**：自带边框和背景色，与卡片式详情页风格不搭
2. **禁止使用嵌套页签**：不要在一个页签内再放一层 `el-tabs`（如旧的"设备履历"页签下套"工单记录"+"变更日志"子页签），所有页签应平级展开
3. **禁止使用默认蓝色**：Element Plus 默认激活色 `#409eff` 与本项目品牌色 `#4f46e5` 不一致，必须覆写
4. **禁止页签文字过小**：不要低于 14px，影响可读性

### 12.6 页签内表格分页规范

当页签内容为列表/表格数据时，必须配置分页组件：

```vue
<el-tab-pane label="工单记录" name="orders">
  <el-table :data="historyOrders" border size="small" v-loading="ordersLoading">
    <!-- 列定义 -->
  </el-table>
  <el-empty v-if="!ordersLoading && historyOrders.length === 0" description="暂无工单记录" />
  <div class="xxx-pagination" v-if="ordersTotal > 0">
    <el-pagination
      v-model:current-page="ordersQuery.pageNum"
      v-model:page-size="ordersQuery.pageSize"
      :page-sizes="[5, 10, 20]"
      :total="ordersTotal"
      layout="total, sizes, prev, pager, next"
      @size-change="loadOrders"
      @current-change="loadOrders"
    />
  </div>
</el-tab-pane>
```

分页容器样式：
```css
.xxx-pagination {
  display: flex;
  align-items: center;
  justify-content: flex-end;
  padding: 12px 0 4px 0;
}
```

### 12.7 按需加载规范

页签数据应按需加载，用户切换到该页签时才发起请求，避免首次打开弹窗时加载所有数据：

```javascript
watch(activeTab, (val) => {
  if (val === 'orders' && !ordersLoaded.value) {
    loadOrders()
  }
  if (val === 'logs' && !logsLoaded.value) {
    loadLogs()
  }
})
```

### 12.8 参考页面

| 页面 | 路径 | class |
|------|------|-------|
| 工单详情（生产管控） | `mms/workorder/index.vue` | `.wo-detail-tabs` |
| 设备详情（设备管理） | `dms/equipment/view.vue` | `.eq-detail-tabs` |

## 流程表单设计规范（参照泛微e9，表单管理页）

### 数据表生成规则（泛微e9表设计）

1. **主表**：`flow_data_{表单Key}`，存主表字段 + `process_instance_id/create_by/create_time`。
2. **明细表**：`flow_data_{表单Key}_dt1`、`_dt2`…（多个明细表按序往后排），每张明细表**必须含 `mainid bigint NOT NULL`** 字段关联主表主键 `id`，并建 `idx_mainid` 索引。
3. **重复生成**：已存在的表不重建，仅 `ALTER TABLE` 补齐缺失字段列；不删除已有列（保证历史数据安全）。

### 字段结构（fields_json）

`{label, field, form, dtype, length, scale, options, required, table, order}`：
- `form` 表现形式：`text`单行文本框 / `textarea`多行文本框 / `browse`浏览按钮 / `check`Check框 / `select`选择框 / `attach`附件上传
- `dtype` 数据类型：`text`(varchar(length)) / `date`(datetime) / `float`(decimal(18,scale)) / `int`
- `table` 所属表：`main` / `dt1` / `dt2`…
- 旧结构 `{type:text/textarea/number/date/select}` 由前后端共同兼容归一化

### 编辑界面规范

1. **双页签**：「基本信息」（名称/Key/绑定流程Key/数据库表名只读/描述）+「编辑字段」。
2. **编辑字段页签**：主表/明细表N 卡片式子页签（页签标题带数据库表名，「＋」新增明细表并直接弹出添加字段），子页签可关闭删除（连带删除该表全部字段）。
3. **添加字段弹窗**：字段显示名*、数据库字段名称*（小写字母开头、当前表内唯一）、字段位置（主表/明细表N）、显示顺序、表现形式、类型、文本长度*（文本时）、小数位数（浮点时）、选项（选择框时）、必填。
4. **字段表格**：行内编辑 + 复选框批量删除 + `max-height` 固定高度滚动。

### 表单Key与流程绑定规则（泛微e9模式）

1. **表单Key自动生成**：新建表单用户只填「表单名称 / 表单描述 / 从已有表单复制」，Key 由后端生成为**唯一纯数字**（直接取表单自增主键 ID，如 `6`），保证表名简短（`flow_data_6`）；Key 仅作内部标识，界面只读展示。
2. **流程绑定在模型侧**：表单不再维护「绑定流程Key」；在【流程模型】新增弹窗或列表「表单」按钮中为模型选择关联表单（存于 Flowable 模型 metaInfo.formId）。**一个表单可关联多个流程模型**；发起流程时后端按模型绑定解析表单（`byProcess/{processKey}` 优先取模型绑定，旧 `process_key` 字段仅作历史兼容回退）。
3. 解除绑定：模型绑定弹窗清空并确定（后端 `unbind=true`）。

### 批量添加字段（泛微e9模式，表单编辑字段页签）

- 「编辑字段」工具栏在「添加字段」旁提供「**批量添加**」按钮（`type="primary" plain icon="DocumentAdd"`）。
- 点击弹出行内编辑批量弹窗：默认 5 行空白行 + 「再加一行」按钮，行内直接填写（字段显示名/数据库字段名称/表现形式/类型/文本长度/小数位数/选项/必填），单行可删除；避免逐个弹窗添加。
- 确定时校验：过滤全空行；每行必填完整、字段命名合法、不与已有字段重名；追加到当前页签对应的表（主表/明细表dtN），显示顺序自动续排。
- 与「添加字段」单个弹窗并存：单个适合精调，批量适合初始铺字段。
