<template>
  <div class="app-container flowable-form-page">
    <!-- 筛选 -->
    <div class="surface filter-card" v-show="showSearch">
      <div class="filter-head">
        <div class="filter-title"><span class="glyph"></span> 筛选条件</div>
      </div>
      <div class="filter-bar">
        <div class="field">
          <label>表单名称</label>
          <div class="control">
            <el-input v-model="queryParams.formName" placeholder="请输入" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <label>流程分类</label>
          <div class="control">
            <el-select v-model="queryParams.category" placeholder="全部" clearable @change="handleQuery" style="width: 100%">
              <el-option v-for="d in flowable_category" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
      </div>
      <div class="filter-actions">
        <div class="filter-info"><el-icon><Filter /></el-icon> 支持回车快速搜索</div>
        <div class="filter-buttons">
          <el-button icon="RefreshLeft" @click="resetQuery">重置</el-button>
          <el-button type="primary" icon="Search" @click="handleQuery">搜索</el-button>
        </div>
      </div>
    </div>

    <!-- 列表 -->
    <div class="surface list-surface">
      <div class="toolbar">
        <div class="left">
          <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['flowable:form:add']">新增</el-button>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" />
        </div>
      </div>
      <div class="table-wrap">
        <el-table ref="tableRef" v-loading="loading" :data="list" border class="app-table" @header-dragend="onHeaderDragEnd">
          <el-table-column type="index" label="序号" width="85" align="center" />
          <el-table-column label="表单名称" prop="formName" key="formName" :min-width="colWidth('formName', 180)" align="center" show-overflow-tooltip resizable>
            <template #default="scope"><span class="col-strong">{{ scope.row.formName }}</span></template>
          </el-table-column>
          <el-table-column label="流程分类" prop="category" key="category" :min-width="colWidth('category', 110)" align="center" resizable>
            <template #default="scope">
              <span v-if="scope.row.category" class="badge violet">{{ categoryLabel(scope.row.category) }}</span>
              <span v-else class="badge gray"><span class="dot"></span>未分类</span>
            </template>
          </el-table-column>
          <el-table-column label="数据库表名" prop="tableName" key="tableName" :min-width="colWidth('tableName', 180)" align="center" show-overflow-tooltip resizable>
            <template #default="scope">
              <span v-if="scope.row.tableName" class="badge green"><span class="dot"></span>{{ scope.row.tableName }}</span>
              <span v-else class="badge gray"><span class="dot"></span>未生成</span>
            </template>
          </el-table-column>
          <el-table-column label="表单描述" prop="formDesc" key="formDesc" :min-width="colWidth('formDesc', 200)" align="center" show-overflow-tooltip resizable>
            <template #default="scope">{{ scope.row.formDesc || '—' }}</template>
          </el-table-column>
          <el-table-column label="字段数" prop="fieldCount" key="fieldCount" :min-width="colWidth('fieldCount', 90)" align="center" resizable>
            <template #default="scope">{{ fieldCount(scope.row.fieldsJson) }}</template>
          </el-table-column>
          <el-table-column label="创建时间" prop="createTime" key="createTime" :width="colWidth('createTime', 170)" resizable align="center" />
          <el-table-column label="操作" prop="action" key="action" :width="colWidth('action', 340)" resizable align="center" fixed="right" class-name="col-action">
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="primary" icon="Edit" @click="handleDesign(scope.row)" v-hasPermi="['flowable:form:edit']">设计</el-button>
                <el-button link type="success" icon="FullScreen" @click="handleDesign(scope.row, 'layout')" v-hasPermi="['flowable:form:edit']">页面设计</el-button>
                <el-button link type="warning" icon="Coin" @click="handleCreateTable(scope.row)" v-hasPermi="['flowable:form:table']">{{ scope.row.tableName ? '重建数据表' : '生成数据表' }}</el-button>
                <el-button link type="danger" icon="Delete" @click="handleDelete(scope.row)" v-hasPermi="['flowable:form:remove']"
                  :disabled="scope.row.systemFlow"
                  :title="scope.row.systemFlow ? '系统流程表单已与业务模块关联，不允许删除，只能新增或修改字段' : ''">删除</el-button>
              </div>
            </template>
          </el-table-column>
        </el-table>
      </div>
      <div class="pagination-container">
        <el-pagination background layout="total, prev, pager, next, sizes" :total="total"
          v-model:current-page="queryParams.pageNum" v-model:page-size="queryParams.pageSize" @change="getList" />
      </div>
    </div>

    <!-- ===== 新建自定义表单弹窗（名称/复制/描述） ===== -->
    <el-dialog v-model="addOpen" width="520px" append-to-body draggable class="rd-dialog" :close-on-click-modal="false">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="18" height="18" rx="2" ry="2"/><line x1="12" y1="8" x2="12" y2="16"/><line x1="8" y1="12" x2="16" y2="12"/></svg>
          </div>
          <span class="rd-detail-header-title">新建自定义表单</span>
        </div>
      </template>
      <el-form ref="addRef" :model="addFormData" :rules="addRules" label-width="120px" size="small">
        <el-form-item label="表单名称" prop="formName"><el-input v-model="addFormData.formName" placeholder="如：销售合同" maxlength="50" /></el-form-item>
        <el-form-item label="流程分类"><el-select v-model="addFormData.category" placeholder="请选择分类（可留空）" clearable style="width:100%">
          <el-option v-for="d in flowable_category" :key="d.value" :label="d.label" :value="d.value" />
        </el-select></el-form-item>
        <el-form-item label="从已有表单复制">
          <div class="copy-field">
            <el-input :model-value="copySourceName" readonly placeholder="未选择（字段将为空，可稍后在编辑字段中设计）">
              <template #suffix>
                <el-icon class="copy-clear" v-if="addFormData.copyFrom" @click="clearCopySource"><CircleClose /></el-icon>
              </template>
            </el-input>
            <el-button icon="Search" @click="openCopyPicker">浏览</el-button>
          </div>
          <div class="form-tip">选择后将复制该表单的全部字段设计；数据库表名保存后自动生成为 flow_data_+唯一数字，无需填写</div>
        </el-form-item>
        <el-form-item label="表单描述"><el-input v-model="addFormData.formDesc" type="textarea" :rows="3" maxlength="200" placeholder="表单用途说明" /></el-form-item>
      </el-form>
      <template #footer>
        <el-button type="primary" @click="submitAdd(true)">保存并进入详细设置</el-button>
        <el-button @click="submitAdd(false)">保 存</el-button>
        <el-button @click="addOpen = false">取 消</el-button>
      </template>
    </el-dialog>

    <!-- ===== 从已有表单复制：弹框选择器（按弹框选择器开发规范） ===== -->
    <el-dialog v-model="copyPickerOpen" width="640px" append-to-body draggable class="rd-dialog" title="从已有表单复制" :close-on-click-modal="false">
      <div class="copy-picker-bar">
        <el-input v-model="copyKeyword" placeholder="搜索表单名称" clearable @keyup.enter="loadCopyList">
          <template #prefix><el-icon><Search /></el-icon></template>
        </el-input>
        <el-button icon="Search" @click="loadCopyList">搜索</el-button>
      </div>
      <el-table :data="copyList" border size="small" max-height="360" highlight-current-row
        @current-change="onCopyRowSelect" @row-dblclick="confirmCopyPicker" class="copy-table">
        <el-table-column type="index" label="序号" width="60" align="center" />
        <el-table-column label="表单名称" prop="formName" min-width="160" align="center" show-overflow-tooltip>
          <template #default="scope"><span class="col-strong">{{ scope.row.formName }}</span></template>
        </el-table-column>
        <el-table-column label="表单描述" prop="formDesc" min-width="180" align="center" show-overflow-tooltip>
          <template #default="scope">{{ scope.row.formDesc || '—' }}</template>
        </el-table-column>
        <el-table-column label="字段数" width="80" align="center">
          <template #default="scope">{{ fieldCount(scope.row.fieldsJson) }}</template>
        </el-table-column>
        <el-table-column label="创建时间" prop="createTime" width="160" align="center" />
      </el-table>
      <template #footer>
        <el-button type="primary" :disabled="!copySelected" @click="confirmCopyPicker">确 定</el-button>
        <el-button @click="copyPickerOpen = false">取 消</el-button>
      </template>
    </el-dialog>

    <!-- ===== 表单设计弹窗（基本信息 / 编辑字段，参照 Excel 式设计） ===== -->
    <el-dialog v-model="open" width="1100px" append-to-body draggable class="rd-dialog" :close-on-click-modal="false" :show-close="false" fullscreen>
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M11 4H4a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2v-7"/><path d="M18.5 2.5a2.121 2.121 0 0 1 3 3L12 15l-4 1 1-4 9.5-9.5z"/></svg>
          </div>
          <span class="rd-detail-header-title">{{ layoutOnly ? '页面设计：' : '编辑表单：' }}{{ form.formName || '新建表单' }}</span>
          <!-- 保存 / 关闭放到顶部：底部页脚会占掉表格高度，导致表格底部滚动条被挡 -->
          <!-- 页面设计页签自带保存（网格设计器菜单栏 / 简易分组工具条），顶部不再重复放保存 -->
          <div class="rd-design-actions">
            <el-button v-if="layoutOnly" size="default" icon="Back" @click="exitLayoutOnly">返回表单配置</el-button>
            <el-button v-if="activeTab !== 'layout'" class="rd-head-btn" size="default" icon="Check" @click="submitForm()">保 存</el-button>
            <el-button class="rd-head-btn" size="default" icon="Close" @click="open = false">关 闭</el-button>
          </div>
        </div>
      </template>
      <el-tabs v-model="activeTab" class="form-design-tabs is-design-full" :class="{ 'is-layout-only': layoutOnly }">
        <!-- ===== 基本信息 ===== -->
        <el-tab-pane label="基本信息" name="basic">
          <el-form :model="form" label-width="110px" size="small" class="basic-form">
            <el-form-item label="表单名称" required><el-input v-model="form.formName" placeholder="如：销售合同" /></el-form-item>
            <el-form-item label="流程分类"><el-select v-model="form.category" placeholder="请选择分类（可留空）" clearable style="width:100%">
              <el-option v-for="d in flowable_category" :key="d.value" :label="d.label" :value="d.value" />
            </el-select></el-form-item>
            <el-form-item label="数据库表名">
              <div class="tbl-name-row">
                <span v-if="form.tableName" class="badge green"><span class="dot"></span>{{ form.tableName }}</span>
                <span v-else class="badge gray"><span class="dot"></span>{{ 'flow_data_' + (form.formKey || '{表单Key}') }}</span>
              </div>
              <div class="form-tip" v-if="!form.tableName">尚未生成数据表，点击列表"生成数据表"后按此名称创建（明细表自动追加 _dt1/_dt2…）</div>
            </el-form-item>
            <el-form-item label="表单Key"><el-input :model-value="form.formKey" disabled /><div class="form-tip">系统自动生成的唯一数字标识，用于数据表命名</div></el-form-item>
            <el-form-item label="表单描述"><el-input v-model="form.formDesc" type="textarea" :rows="2" maxlength="200" placeholder="表单用途说明" /></el-form-item>
          </el-form>
        </el-tab-pane>

        <!-- ===== 编辑字段 ===== -->
        <el-tab-pane label="编辑字段" name="fields">
          <div class="field-tab-bar">
            <el-tabs v-model="activeTableTab" type="card" class="table-tabs"
              @tab-remove="removeDetailTable">
              <el-tab-pane name="main" :closable="false">
                <template #label><span>主表 <span class="tab-tbl">( {{ mainTableName }} )</span></span></template>
              </el-tab-pane>
              <el-tab-pane v-for="dt in detailTables" :key="dt" :name="dt" :closable="true">
                <template #label><span>明细表{{ dt.slice(2) }} <span class="tab-tbl">( {{ mainTableName + '_' + dt }} )</span></span></template>
              </el-tab-pane>
              <el-tab-pane name="__add" :closable="false">
                <template #label><span class="tab-add">＋</span></template>
              </el-tab-pane>
            </el-tabs>
          </div>

          <div class="field-toolbar">
            <el-button size="small" type="primary" plain icon="Plus" @click="openAddField">添加字段</el-button>
            <el-button size="small" type="primary" plain icon="DocumentAdd" @click="openBatchAdd">批量添加</el-button>
            <el-button size="small" plain icon="Delete" :disabled="!checkedFields.length" @click="removeCheckedFields">删除选中</el-button>
            <span class="field-tip">当前表：{{ activeTableTab === 'main' ? mainTableName : mainTableName + '_' + activeTableTab }}<template v-if="activeTableTab !== 'main'">（明细表通过 mainid 字段关联主表主键，生成数据表时自动创建）</template></span>
          </div>

          <el-table ref="fieldTableRef" :data="pagedFields" border size="small" row-key="rowKey" @selection-change="onFieldSelChange" class="field-table" :max-height="fieldTableMaxHeight">
            <el-table-column width="36" align="center"><template #default><span class="drag-handle" title="拖动排序">☰</span></template></el-table-column>
            <el-table-column type="selection" width="45" align="center" :selectable="row => !row.sysField" />
            <el-table-column label="字段显示名" min-width="130" align="center"><template #default="scope"><el-input v-model="scope.row.label" placeholder="如：合同名称" size="small" /></template></el-table-column>
            <el-table-column label="数据库字段名称" min-width="130" align="center"><template #default="scope"><el-input v-model="scope.row.field" placeholder="小写英文，如 htmc" size="small" /></template></el-table-column>
            <el-table-column label="表现形式" width="130" align="center">
              <template #default="scope">
                <el-select v-model="scope.row.form" size="small" @change="onFormChange(scope.row)">
                  <el-option-group label="选择框">
                    <el-option v-for="(v, k) in SELECT_FORM_OPTIONS" :key="k" :label="v" :value="k" />
                  </el-option-group>
                  <el-option v-for="(v, k) in FORM_OPTIONS" :key="k" :label="v" :value="k" />
                </el-select>
              </template>
            </el-table-column>
            <el-table-column label="类型" width="110" align="center">
              <template #default="scope">
                <span v-if="isDtypeLocked(scope.row.form)" style="color:#909399">{{ DTYPE_OPTIONS[scope.row.dtype] || scope.row.dtype }}（自动）</span>
                <el-select v-else v-model="scope.row.dtype" size="small">
                  <el-option v-for="(v, k) in dtypeOptions(scope.row.form)" :key="k" :label="v" :value="k" />
                </el-select>
              </template>
            </el-table-column>
            <el-table-column label="文本长度" width="100" align="center">
              <template #default="scope"><el-input-number v-if="scope.row.dtype === 'text' && !isLengthLocked(scope.row)" v-model="scope.row.length" :min="1" :max="8000" :controls="false" size="small" style="width:100%" /><span v-else style="color:#cbd5e1">自动</span></template>
            </el-table-column>
            <el-table-column label="格式/配置" min-width="150" align="center">
              <template #default="scope">
                <!-- 多行文本：行数（默认4，可自定义1-20） -->
                <el-input-number v-if="scope.row.form === 'textarea'" v-model="scope.row.rows" :min="1" :max="20" :controls="false" size="small" style="width:80px" />
                <!-- 浏览框：数据源类型 + 是否多选（数据源能力决定开关可用性） -->
                <div v-else-if="scope.row.form === 'browse'" style="display:flex;gap:4px;align-items:center">
                  <el-select v-model="scope.row.browseType" size="small" style="flex:1;min-width:0" @change="onBrowseTypeChange(scope.row)">
                    <el-option v-for="(v, k) in BROWSE_TYPES" :key="k" :label="v" :value="k" />
                  </el-select>
                  <el-tooltip :content="browseSwitchTip(scope.row)" placement="top">
                    <el-switch v-model="scope.row.browseMultiple" size="small" :disabled="browseSwitchDisabled(scope.row)" />
                  </el-tooltip>
                </div>
                <!-- 附件：类型+数量 -->
                <div v-else-if="scope.row.form === 'attach'" style="display:flex;gap:4px">
                  <el-select v-model="scope.row.attachType" size="small" style="flex:1">
                    <el-option v-for="(v, k) in ATTACH_TYPES" :key="k" :label="v" :value="k" />
                  </el-select>
                  <el-input-number v-model="scope.row.attachLimit" :min="1" :max="20" :controls="false" size="small" style="width:64px" />
                </div>
                <!-- 选择框（下拉/单选/复选）：配置按钮弹出选项配置页 -->
                <el-button v-else-if="isSelForm(scope.row.form)" link type="primary" size="small" @click="openSelConfig(scope.row)">配置</el-button>
                <span v-else style="color:#cbd5e1">—</span>
              </template>
            </el-table-column>
            <el-table-column label="默认值" width="150" align="center">
              <template #default="scope">
                <el-tooltip :content="defaultSummary(scope.row) || '点击设置打开表单时的默认取值'" placement="top">
                  <el-button link type="primary" size="small" class="dft-cell" @click="openDefaultConfig(scope.row)">{{ defaultSummary(scope.row) || '设置' }}</el-button>
                </el-tooltip>
              </template>
            </el-table-column>
            <el-table-column label="小数位数" width="95" align="center">
              <template #default="scope"><el-input-number v-if="scope.row.dtype === 'float'" v-model="scope.row.scale" :min="1" :max="6" :controls="false" size="small" style="width:100%" /><span v-else style="color:#cbd5e1">—</span></template>
            </el-table-column>
            <el-table-column label="填写提示" min-width="120" align="center"><template #default="scope"><el-input v-model="scope.row.placeholder" placeholder="如：请输入合同名称" size="small" /></template></el-table-column>
            <el-table-column label="显示顺序" width="100" align="center"><template #default="scope"><el-input-number v-model="scope.row.order" :min="1" :max="999" :controls="false" size="small" style="width:100%" /></template></el-table-column>
          </el-table>
          <!-- 字段多时按页编辑，避免一屏堆上百行 -->
          <div class="field-pager" v-if="activeFields.length">
            <pagination :total="activeFields.length" v-model:page="fieldPageNum" v-model:limit="fieldPageSize"
              :page-sizes="[10, 20, 50, 100]" :auto-scroll="false" layout="total, sizes, prev, pager, next" />
          </div>
        </el-tab-pane>

        <!-- ===== 页面设计（类Excel设计器：拖拽布局/分栏/分组/说明行 + 预览） ===== -->
        <el-tab-pane label="页面设计" name="layout">
          <div class="layout-mode-bar">
            <el-button size="small" :type="layout.mode === 'grid' ? 'warning' : 'primary'" plain icon="Switch"
              @click="toggleLayoutMode">{{ layout.mode === 'grid' ? '切换为简易分组' : '切换为 Excel 网格' }}</el-button>
            <span class="field-tip">当前模式：{{ layout.mode === 'grid' ? 'Excel 网格' : '简易分组' }}<template v-if="layout.mode === 'grid'">，深蓝菜单栏 / 格式工具条 / 行列合并 / 单元格样式，操作见右上"帮助"</template></span>
          </div>
          <div class="ed-wrap" v-if="layout.mode !== 'grid'">
            <div class="ed-main">
              <div class="ed-toolbar">
                <el-button size="small" icon="RefreshLeft" :disabled="!canUndo" @click="undoLayout" title="撤销上一步">撤销</el-button>
                <el-button size="small" icon="RefreshRight" :disabled="!canRedo" @click="redoLayout" title="重做">重做</el-button>
                <el-button size="small" type="primary" plain icon="Plus" @click="addSection">添加分组</el-button>
                <el-button size="small" plain icon="MagicStick" @click="autoLayout">自动布局</el-button>
                <el-button size="small" plain icon="ChatLineSquare" @click="addNoteRow">插入说明行</el-button>
                <el-dropdown trigger="click" @command="addDetailBlock">
                  <el-button size="small" plain icon="Grid" :disabled="!detailTables.length">插入明细表</el-button>
                  <template #dropdown>
                    <el-dropdown-menu>
                      <el-dropdown-item v-for="dt in detailTables" :key="dt" :command="dt">明细表{{ dt.slice(2) }}（{{ mainTableName + '_' + dt }}）</el-dropdown-item>
                    </el-dropdown-menu>
                  </template>
                </el-dropdown>
                <el-button size="small" :type="layoutPreview ? 'primary' : 'default'" :icon="layoutPreview ? 'EditPen' : 'View'" @click="layoutPreview = !layoutPreview">{{ layoutPreview ? '返回设计' : '预览效果' }}</el-button>
                <!-- 简易分组模式没有设计器菜单栏，保存放这里（顶部保存已隐藏） -->
                <el-button size="small" type="primary" icon="Check" @click="submitForm(true)">保存布局</el-button>
                <span class="field-tip">像 Excel 一样操作：拖拽布局、右键合并/拆分单元格、Ctrl+Z 撤销、Delete 删除选中</span>
              </div>
              <div class="ed-canvas" v-if="!layoutPreview">
                <div class="ed-form-title">{{ form.formName || '流程名称' }}</div>
                <div class="ed-ruler">
                  <span class="ed-ruler-corner"></span>
                  <span class="ed-ruler-col ed-ruler-label">标签</span>
                  <span class="ed-ruler-col" v-for="c in 4" :key="c">{{ String.fromCharCode(65 + c) }}</span>
                </div>
                <div v-if="!layout.sections.length" class="ed-empty">暂无分组：点击"添加分组"或"自动布局"开始设计，也可直接把右侧字段拖到下方</div>
                <div class="ed-section" v-for="(sec, si) in layout.sections" :key="si"
                  @dragover.prevent @drop.prevent="onDropToSection($event, si)">
                  <div class="ed-sec-bar">
                    <el-button size="small" link :icon="sec.collapsed ? 'CaretRight' : 'CaretBottom'" @click="sec.collapsed = !sec.collapsed" :title="sec.collapsed ? '展开分组' : '折叠分组'" />
                    <el-tag size="small" type="info" effect="plain">分组{{ si + 1 }}</el-tag>
                    <input class="ed-sec-title" v-model="sec.title" placeholder="输入分组标题，如：基本信息" />
                    <span class="ed-sec-ops">
                      <el-button size="small" link icon="Top" title="上移" @click="moveSection(si, -1)" />
                      <el-button size="small" link icon="Bottom" title="下移" @click="moveSection(si, 1)" />
                      <el-button size="small" link type="primary" icon="Plus" title="添加行" @click="addRow(si)" />
                      <el-button size="small" link type="danger" icon="Delete" title="删除分组" @click="removeSection(si)" />
                    </span>
                  </div>
                  <div class="ed-row" v-show="!sec.collapsed" v-for="(row, ri) in sec.rows" :key="ri">
                    <div class="ed-row-cells" @dragover.prevent @drop.prevent="onDropToRow($event, si, ri)">
                      <div class="ed-cell" v-for="(cell, ci) in row" :key="ci"
                        :class="['ed-cell', { 'is-active': isCellActive(si, ri, ci), 'is-note': !!cell.note, 'is-detail': !!cell.detailTable, 'cell-b-all': cell.border === 'all', 'cell-b-bottom': cell.border === 'bottom', 'cell-b-none': cell.border === 'none' }]"
                        :style="[{ width: (cell.span / 24 * 100) + '%' }, cellStyle(cell)]"
                        draggable="true" @dragstart="onCellDragStart($event, si, ri, ci)"
                        @dragover.prevent.stop @drop.prevent.stop="onDropToCell($event, si, ri, ci)"
                        @click.stop="selectCell(si, ri, ci)"
                        @dblclick.stop="cellEdit(si, ri, ci)"
                        @contextmenu.prevent.stop="openCtxMenu($event, si, ri, ci)">
                        <div class="ed-cell-label">
                          <el-icon v-if="cell.note"><ChatLineSquare /></el-icon>
                          <el-icon v-if="cell.detailTable"><Grid /></el-icon>
                          <span v-if="cell.detailTable">{{ detailTableLabel(cell.detailTable) }}</span>
                          <span v-else>{{ cell.note ? (cell.noteLabel || '说明') : (cell.label || fieldShortLabel(cell.field) || '未选字段') }}</span>
                          <span class="ed-merge-badge" v-if="cell.span > 12 && !cell.detailTable" title="合并单元格：右键可拆分">{{ (cell.span / 24 * 4).toFixed(cell.span % 6 === 0 ? 0 : 1) }}格</span>
                        </div>
                        <div class="ed-cell-ctrl">
                          <span v-if="cell.detailTable" class="ed-detail-mini">
                            <div class="ed-detail-head">
                              <span class="ed-detail-th" style="width:36px">序号</span>
                              <span class="ed-detail-th" v-for="f in detailTableFields(cell.detailTable)" :key="f.field">{{ f.label }}</span>
                              <span class="ed-detail-th" v-if="!detailTableFields(cell.detailTable).length" style="flex:1">（该明细表暂无字段）</span>
                            </div>
                            <div class="ed-detail-tr" v-for="i in 3" :key="i"><span class="ed-detail-td" style="width:36px;color:#cbd5e1">{{ i }}</span><span class="ed-detail-td" v-for="f in detailTableFields(cell.detailTable)" :key="f.field"></span></div>
                            <div class="ed-detail-tr ed-detail-sum" v-if="(cell.detailSum || []).length">
                              <span class="ed-detail-td" :style="{width:36+'px',flex:'none'}">合计</span>
                              <span class="ed-detail-td" v-for="f in detailTableFields(cell.detailTable)" :key="f.field">{{ cell.detailSum.includes(f.field) ? 'Σ' : '' }}</span>
                            </div>
                          </span>
                          <span v-else-if="cell.note" class="ed-note-text">{{ cell.note || '（点击输入说明文字）' }}</span>
                          <template v-else-if="cell.field"><span class="ed-ctrl-demo"></span>{{ fieldShortLabel(cell.field) }}输入框</template>
                          <span v-else class="ed-cell-placeholder">拖入字段 / 双击编辑</span>
                        </div>
                      </div>
                    </div>
                    <div class="ed-row-ops">
                      <el-button size="small" link icon="Top" title="上移" @click.stop="moveRow(si, ri, -1)" />
                      <el-button size="small" link icon="Bottom" title="下移" @click.stop="moveRow(si, ri, 1)" />
                      <el-button size="small" link icon="Plus" title="在此行后插入" @click.stop="insertRow(si, ri)" />
                      <el-button size="small" link type="danger" icon="Delete" title="删除本行" @click.stop="removeRow(si, ri)" />
                    </div>
                  </div>
                  <div class="ed-sec-empty" v-show="!sec.collapsed" v-if="!sec.rows.length">空分组：把右侧字段拖到这里，或点击"行"添加</div>
                </div>
                <div class="ed-drop-last" @dragover.prevent @drop.prevent="onDropToEnd($event)">拖字段到此处 → 新建分组存放</div>
              </div>
              <div class="layout-preview" v-else>
                <div class="pv-form-title">{{ form.formName || '流程名称' }}</div>
                <template v-for="(sec, si) in previewSections" :key="si">
                  <div class="pv-section-title" v-if="sec.title">{{ sec.title }}</div>
                  <el-row :gutter="12" class="pv-row">
                    <el-col v-for="(c, idx) in sec.cells" :key="idx" :span="c.span">
                      <div v-if="c.detailTable" class="pv-detail">
                        <div class="pv-detail-title">{{ detailTableLabel(c.detailTable) }}</div>
                        <table class="pv-detail-table">
                          <thead><tr><th style="width:44px">序号</th><th v-for="f in detailTableFields(c.detailTable)" :key="f.field">{{ f.label }}</th></tr></thead>
                          <tbody>
                            <tr v-for="i in 3" :key="i"><td style="color:#cbd5e1">{{ i }}</td><td v-for="f in detailTableFields(c.detailTable)" :key="f.field"></td></tr>
                            <tr v-if="(c.detailSum || []).length" class="pv-detail-sum"><td>合计</td><td v-for="f in detailTableFields(c.detailTable)" :key="f.field">{{ c.detailSum.includes(f.field) ? 'Σ' : '' }}</td></tr>
                          </tbody>
                        </table>
                      </div>
                      <div v-else-if="c.note" class="pv-note" :style="cellStyle(c)">{{ c.note }}</div>
                      <div v-else class="pv-item" :class="{ 'pv-b-all': c.border === 'all', 'pv-b-bottom': c.border === 'bottom' }" :style="cellStyle(c)">
                        <span class="pv-label">{{ c.field ? mainFieldLabel(c.field) : '（未选字段）' }}</span><div class="pv-value">—</div>
                      </div>
                    </el-col>
                  </el-row>
                </template>
                <div v-if="!previewSections.length" class="layout-empty">未设计布局，发起时将按字段顺序单栏展示</div>
              </div>
            </div>
            <div class="ed-side">
              <div class="ed-side-title"><el-icon><Menu /></el-icon> 字段（拖拽到左侧画布）</div>
              <div class="ed-pool">
                <div class="ed-pool-item" v-for="f in unplacedFields" :key="f.field" draggable="true"
                  @dragstart="onPoolDragStart($event, f.field)" @dblclick="appendFieldToLastRow(f.field)" title="拖拽或双击添加">
                  <el-icon><Document /></el-icon><span class="pi-label">{{ f.label }}</span><em>{{ f.field }}</em>
                </div>
                <div class="ed-pool-empty" v-if="!unplacedFields.length">主表字段均已布局</div>
              </div>
              <div class="ed-side-title"><el-icon><Setting /></el-icon> 单元格属性</div>
              <div class="ed-props" v-if="activeCell && activeCell.detailTable">
                <div class="ed-prop"><label>明细表</label>
                  <el-select v-model="activeCell.detailTable" size="small">
                    <el-option v-for="dt in detailTables" :key="dt" :label="detailTableLabel(dt) + '（' + mainTableName + '_' + dt + '）'" :value="dt" />
                  </el-select>
                </div>
                <div class="ed-prop"><label>表尾合计字段（数值类）</label>
                  <el-select v-model="activeCell.detailSum" size="small" multiple collapse-tags style="width:100%" placeholder="选择需要自动合计的列">
                    <el-option v-for="f in detailTableFields(activeCell.detailTable)" :key="f.field" :label="f.label + '（' + f.field + '）'" :value="f.field" :disabled="f.dtype !== 'int' && f.dtype !== 'float'" />
                  </el-select>
                  <div class="form-tip">仅整数/浮点数字段可合计；勾选后明细表底部显示 Σ 合计行</div>
                </div>
                <el-button size="small" type="danger" link icon="Delete" @click="removeActiveCell">删除该明细表块</el-button>
              </div>
              <div class="ed-props" v-else-if="activeCell">
                <div class="ed-prop"><label>宽度{{ activeCell.span > 12 ? '（已合并 ' + activeCell.span + '/24）' : '' }}</label>
                  <el-select v-model="activeCell.span" size="small">
                    <el-option :value="6" label="1/4 宽" /><el-option :value="8" label="1/3 宽" />
                    <el-option :value="12" label="1/2 宽" /><el-option :value="24" label="整行" />
                    <el-option v-if="![6, 8, 12, 24].includes(activeCell.span)" :value="activeCell.span" :label="activeCell.span + '/24'" />
                  </el-select>
                </div>
                <div class="ed-prop" v-if="!activeCell.note"><label>字段</label>
                  <el-select v-model="activeCell.field" size="small" filterable clearable placeholder="选择字段">
                    <el-option v-for="f in mainFields" :key="f.field" :label="f.label + '（' + f.field + '）'" :value="f.field" />
                  </el-select>
                </div>
                <div class="ed-prop"><label>{{ activeCell.note ? '说明文字' : '显示标签（留空用字段显示名）' }}</label>
                  <el-input v-if="activeCell.note" v-model="activeCell.note" type="textarea" :rows="3" placeholder="如：有出差报销的必须填写出差天数" />
                  <el-input v-else v-model="activeCell.label" placeholder="留空使用字段显示名" />
                </div>
                <div class="ed-prop"><label>字体</label>
                  <el-select v-model="activeCell.fontFamily" size="small" clearable placeholder="默认">
                    <el-option v-for="f in FONT_OPTIONS" :key="f.v" :label="f.l" :value="f.v" />
                  </el-select>
                </div>
                <div class="ed-prop"><label>字号 / 字体样式</label>
                  <div class="ed-prop-row">
                    <el-select v-model="activeCell.fontSize" size="small" clearable placeholder="字号" style="width:86px">
                      <el-option v-for="s in [12, 13, 14, 16, 18, 20, 24, 28, 32, 36, 40, 48, 56, 64, 72]" :key="s" :label="s + 'px'" :value="s" />
                    </el-select>
                    <el-button size="small" :type="activeCell.bold ? 'primary' : 'default'" @click="activeCell.bold = !activeCell.bold" title="加粗"><b>B</b></el-button>
                    <el-button size="small" :type="activeCell.italic ? 'primary' : 'default'" @click="activeCell.italic = !activeCell.italic" title="斜体"><i>I</i></el-button>
                  </div>
                </div>
                <div class="ed-prop"><label>颜色</label>
                  <div class="ed-prop-row">
                    <span class="ed-color-item">文字<el-color-picker v-model="activeCell.color" size="small" /></span>
                    <span class="ed-color-item">背景<el-color-picker v-model="activeCell.bgColor" size="small" /></span>
                  </div>
                </div>
                <div class="ed-prop"><label>边框（单元格）</label>
                  <div class="ed-prop-row">
                    <el-select v-model="activeCell.border" size="small" clearable placeholder="无边框" style="width:100px">
                      <el-option value="all" label="四边框" /><el-option value="bottom" label="仅下边框" /><el-option value="none" label="隐藏边框" />
                    </el-select>
                    <el-color-picker v-model="activeCell.borderColor" size="small" />
                  </div>
                </div>
                <el-button size="small" link @click="clearCellStyle">清除全部样式</el-button>
                <el-button size="small" type="danger" link icon="Delete" @click="removeActiveCell">删除该单元格</el-button>
              </div>
              <div class="ed-props-empty" v-else>点选左侧单元格后在此设置属性</div>
            </div>
          </div>
          <!-- 单元格右键菜单 -->
          <div class="ed-ctxmenu" v-if="ctxMenu.show" :style="{ left: ctxMenu.x + 'px', top: ctxMenu.y + 'px' }" @click.stop>
            <div class="ed-ctx-item" @click="ctxAction('mergeRight')" v-if="canMergeRight">与右侧单元格合并</div>
            <div class="ed-ctx-item" @click="ctxAction('splitCell')" v-if="ctxCell && ctxCell.span > 6">拆分单元格</div>
            <div class="ed-ctx-sep"></div>
            <div class="ed-ctx-item" @click="ctxAction('insertRight')">向右插入单元格</div>
            <div class="ed-ctx-item" @click="ctxAction('insertRowBelow')">下方插入一行</div>
            <div class="ed-ctx-item" @click="ctxAction('duplicate')">复制单元格</div>
            <div class="ed-ctx-item" v-if="!ctxCell?.note" @click="ctxAction('toNote')">转为说明行</div>
            <div class="ed-ctx-item" @click="ctxAction('editLabel')">{{ ctxCell?.note ? '编辑说明文字' : '自定义标签' }}</div>
            <div class="ed-ctx-item danger" @click="ctxAction('del')">删除单元格</div>
          </div>
          <!-- Excel 网格设计器（P0） -->
          <ExcelGridDesigner v-if="layout.mode === 'grid'" :model-value="layout.grid"
            :fields="poolFields" :form="{ formName: form.formName, formKey: form.formKey }"
            :active="open && activeTab === 'layout'" fullscreen
            @update:model-value="v => (layout.grid = v)" @save="submitForm(true)" />
        </el-tab-pane>

        <el-tab-pane label="交互规则" name="rules">
          <RulePanel v-model="extJson" :fields="fields" :form-id="form.formId" />
        </el-tab-pane>
      </el-tabs>
    </el-dialog>

    <!-- ===== 添加字段弹窗（参照 Excel 式设计） ===== -->
    <el-dialog v-model="addFieldOpen" width="520px" append-to-body draggable class="rd-dialog" title="添加字段" :close-on-click-modal="false">
      <el-form ref="addFieldRef" :model="newField" :rules="fieldRules" label-width="120px" size="small">
        <el-form-item label="字段显示名" prop="label"><el-input v-model="newField.label" placeholder="如：合同名称" @input="autoFillFieldName(newField, newField.label)" /></el-form-item>
        <el-form-item label="数据库字段名称" prop="field">
          <el-input v-model="newField.field" placeholder="小写英文，如 htmc（自动取首字母，可修改）" @input="newField.autoField = false" />
          <div class="form-tip">仅允许小写字母开头的字母/数字/下划线</div>
        </el-form-item>
        <el-form-item label="字段位置">
          <el-select v-model="newField.table" style="width:100%">
            <el-option label="主表" value="main" />
            <el-option v-for="dt in detailTables" :key="dt" :label="'明细表' + dt.slice(2) + '（' + mainTableName + '_' + dt + '）'" :value="dt" />
          </el-select>
        </el-form-item>
        <el-form-item label="显示顺序"><el-input-number v-model="newField.order" :min="1" :max="999" :controls="false" style="width:160px" /></el-form-item>
        <el-form-item label="表现形式">
          <el-select v-model="newField.form" style="width:100%" @change="onNewFormChange">
            <el-option-group label="选择框">
              <el-option v-for="(v, k) in SELECT_FORM_OPTIONS" :key="k" :label="v" :value="k" />
            </el-option-group>
            <el-option v-for="(v, k) in FORM_OPTIONS" :key="k" :label="v" :value="k" />
          </el-select>
        </el-form-item>
        <el-form-item label="类型">
          <span v-if="isDtypeLocked(newField.form)" style="color:#909399">{{ DTYPE_OPTIONS[newField.dtype] || newField.dtype }}（随表现形式自动）</span>
          <el-select v-else v-model="newField.dtype" style="width:100%">
            <el-option v-for="(v, k) in dtypeOptions(newField.form)" :key="k" :label="v" :value="k" />
          </el-select>
        </el-form-item>
        <el-form-item label="文本长度" v-if="newField.dtype === 'text' && !isLengthLocked(newField)"><el-input-number v-model="newField.length" :min="1" :max="8000" :controls="false" style="width:160px" /></el-form-item>
        <el-form-item label="多行行数" v-if="newField.form === 'textarea'"><el-input-number v-model="newField.rows" :min="1" :max="20" :controls="false" style="width:160px" /><div class="form-tip">默认4行，可自定义1-20行</div></el-form-item>
        <el-form-item label="小数位数" v-if="newField.dtype === 'float'"><el-input-number v-model="newField.scale" :min="1" :max="6" :controls="false" style="width:160px" /></el-form-item>
        <el-form-item label="浏览数据源" v-if="newField.form === 'browse'">
          <div style="display:flex;gap:8px;width:100%;align-items:center">
            <el-select v-model="newField.browseType" style="flex:1" @change="onBrowseTypeChange(newField)">
              <el-option v-for="(v, k) in BROWSE_TYPES" :key="k" :label="v" :value="k" />
            </el-select>
            <el-switch v-model="newField.browseMultiple" :disabled="browseSwitchDisabled(newField)" active-text="多选" />
          </div>
          <div class="form-tip">人员/部门/岗位/角色/客户/供应商/物料/设备/合同/仓库/备件/产品/项目，点击浏览按钮弹框选择</div>
        </el-form-item>
        <el-form-item label="附件类型" v-if="newField.form === 'attach'">
          <div style="display:flex;gap:8px;width:100%">
            <el-select v-model="newField.attachType" style="flex:1">
              <el-option v-for="(v, k) in ATTACH_TYPES" :key="k" :label="v" :value="k" />
            </el-select>
            <el-input-number v-model="newField.attachLimit" :min="1" :max="20" :controls="false" style="width:100px" />
          </div>
          <div class="form-tip">类型约束+最大数量</div>
        </el-form-item>
        <el-form-item label="填写提示">
          <el-input v-model="newField.placeholder" placeholder="如：请输入合同名称（为空时显示系统默认提示）" />
          <div class="form-tip">作为输入框背景占位文字，用户输入后自动消失</div>
        </el-form-item>
        <el-form-item label="选项配置" v-if="isSelForm(newField.form)">
          <el-button type="primary" plain icon="Setting" size="small" @click="openSelConfig(newField)">配置选项</el-button>
          <span class="form-tip" style="margin-left:8px">设置显示值/实际值及排序，{{ SELECT_FORM_OPTIONS[newField.form] }}</span>
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button type="primary" @click="confirmAddField">确 定</el-button>
        <el-button @click="addFieldOpen = false">取 消</el-button>
      </template>
    </el-dialog>

    <!-- ===== 批量添加字段弹窗（多行直接填写） ===== -->
    <el-dialog v-model="batchOpen" width="1118px" append-to-body draggable class="rd-dialog" :close-on-click-modal="false">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="18" height="18" rx="2"/><line x1="12" y1="8" x2="12" y2="16"/><line x1="8" y1="12" x2="16" y2="12"/></svg>
          </div>
          <span class="rd-detail-header-title">批量添加字段：{{ activeTableTab === 'main' ? '主表（' + mainTableName + '）' : '明细表' + activeTableTab.slice(2) + '（' + mainTableName + '_' + activeTableTab + '）' }}</span>
        </div>
      </template>
      <div class="batch-toolbar">
        <el-button size="small" type="primary" plain icon="Plus" @click="addBatchRow">再加一行</el-button>
        <span class="field-tip">直接在表格中逐行填写，确定后一次性追加到当前表；字段显示名与数据库字段名称为必填</span>
      </div>
      <el-table :data="batchRows" border size="small" row-key="batchKey" max-height="360" class="field-table">
        <el-table-column type="index" label="序号" width="55" align="center" />
        <el-table-column label="字段显示名" min-width="130" align="center"><template #default="scope"><el-input v-model="scope.row.label" placeholder="如：合同名称" size="small" @input="autoFillFieldName(scope.row, scope.row.label)" /></template></el-table-column>
        <el-table-column label="数据库字段名称" min-width="130" align="center"><template #default="scope"><el-input v-model="scope.row.field" placeholder="小写英文，如 htmc（自动取首字母，可修改）" size="small" @input="scope.row.autoField = false" /></template></el-table-column>
        <el-table-column label="表现形式" width="125" align="center">
          <template #default="scope">
            <el-select v-model="scope.row.form" size="small" @change="onBatchFormChange(scope.row)">
              <el-option-group label="选择框">
                <el-option v-for="(v, k) in SELECT_FORM_OPTIONS" :key="k" :label="v" :value="k" />
              </el-option-group>
              <el-option v-for="(v, k) in FORM_OPTIONS" :key="k" :label="v" :value="k" />
            </el-select>
          </template>
        </el-table-column>
        <el-table-column label="类型" width="105" align="center">
          <template #default="scope">
            <span v-if="isDtypeLocked(scope.row.form)" style="color:#909399">{{ DTYPE_OPTIONS[scope.row.dtype] || scope.row.dtype }}（自动）</span>
            <el-select v-else v-model="scope.row.dtype" size="small">
              <el-option v-for="(v, k) in dtypeOptions(scope.row.form)" :key="k" :label="v" :value="k" />
            </el-select>
          </template>
        </el-table-column>
        <el-table-column label="文本长度" width="90" align="center">
          <template #default="scope"><el-input-number v-if="scope.row.dtype === 'text' && !isLengthLocked(scope.row)" v-model="scope.row.length" :min="1" :max="8000" :controls="false" size="small" style="width:100%" /><span v-else style="color:#cbd5e1">自动</span></template>
        </el-table-column>
        <el-table-column label="格式/配置" min-width="130" align="center">
          <template #default="scope">
            <el-input-number v-if="scope.row.form === 'textarea'" v-model="scope.row.rows" :min="1" :max="20" :controls="false" size="small" style="width:72px" />
            <div v-else-if="scope.row.form === 'browse'" style="display:flex;gap:4px;align-items:center">
              <el-select v-model="scope.row.browseType" size="small" style="flex:1;min-width:0" @change="onBrowseTypeChange(scope.row)">
                <el-option v-for="(v, k) in BROWSE_TYPES" :key="k" :label="v" :value="k" />
              </el-select>
              <el-switch v-model="scope.row.browseMultiple" size="small" :disabled="browseSwitchDisabled(scope.row)" />
            </div>
            <el-button v-else-if="isSelForm(scope.row.form)" link type="primary" size="small" @click="openSelConfig(scope.row)">配置</el-button>
            <span v-else style="color:#cbd5e1">—</span>
          </template>
        </el-table-column>
        <el-table-column label="填写提示" min-width="120" align="center"><template #default="scope"><el-input v-model="scope.row.placeholder" placeholder="背景提示文字" size="small" /></template></el-table-column>
        <el-table-column label="操作" width="60" align="center"><template #default="scope"><el-button link type="danger" icon="Delete" size="small" @click="removeBatchRow(scope.$index)" /></template></el-table-column>
      </el-table>
      <template #footer>
        <el-button type="primary" @click="confirmBatchAdd">确 定</el-button>
        <el-button @click="batchOpen = false">取 消</el-button>
      </template>
    </el-dialog>

    <!-- ===== 选择框选项配置弹窗（显示值/实际值/排序） ===== -->
    <el-dialog v-model="selCfgOpen" width="620px" append-to-body draggable class="rd-dialog" :close-on-click-modal="false">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="4" y1="6" x2="20" y2="6"/><line x1="4" y1="12" x2="20" y2="12"/><line x1="4" y1="18" x2="20" y2="18"/></svg>
          </div>
          <span class="rd-detail-header-title">选项配置：{{ selCfgField ? selCfgField.label || '（未命名字段）' : '' }}{{ selCfgField ? '（' + (SELECT_FORM_OPTIONS[selCfgField.form] || '') + '）' : '' }}</span>
        </div>
      </template>
      <div class="batch-toolbar">
        <el-button size="small" type="primary" plain icon="Plus" @click="selCfgAddRow">再加一行</el-button>
        <span class="field-tip">界面显示中文，数据库存储实际值；可上下移动调整显示顺序</span>
      </div>
      <el-table :data="selCfgRows" border size="small" row-key="cfgKey" max-height="320" class="field-table">
        <el-table-column type="index" label="序号" width="55" align="center" />
        <el-table-column label="显示值" min-width="140" align="center"><template #default="scope"><el-input v-model="scope.row.label" placeholder="如：解除" size="small" /></template></el-table-column>
        <el-table-column label="实际值" min-width="140" align="center"><template #default="scope"><el-input v-model="scope.row.value" placeholder="留空则存显示值" size="small" /></template></el-table-column>
        <el-table-column label="默认值" width="80" align="center">
          <template #default="scope">
            <!-- 复选勾选：可多选默认；下拉/点选单选：默认单选 -->
            <el-checkbox v-if="selCfgField && selCfgField.form === 'checkbox'" :model-value="defaultList.includes(scope.row.value)" @change="v => toggleMultiDefault(scope.row, v)" />
            <el-radio v-else v-model="selCfgDefault" :value="scope.row.value">&nbsp;</el-radio>
          </template>
        </el-table-column>
        <el-table-column label="排序" width="90" align="center">
          <template #default="scope">
            <el-button link type="primary" icon="Top" size="small" :disabled="scope.$index === 0" @click="selCfgMove(scope.$index, -1)" />
            <el-button link type="primary" icon="Bottom" size="small" :disabled="scope.$index === selCfgRows.length - 1" @click="selCfgMove(scope.$index, 1)" />
          </template>
        </el-table-column>
        <el-table-column label="操作" width="60" align="center"><template #default="scope"><el-button link type="danger" icon="Delete" size="small" @click="selCfgRemoveRow(scope.$index)" /></template></el-table-column>
      </el-table>
      <template #footer>
        <el-button type="primary" @click="confirmSelConfig">确 定</el-button>
        <el-button @click="selCfgOpen = false">取 消</el-button>
      </template>
    </el-dialog>

    <!-- ===== 字段默认值弹窗（当前用户 / 当前部门 / 当天日期时间 / 取表单字段 / 随人员带出部门） ===== -->
    <el-dialog v-model="dftOpen" width="540px" append-to-body draggable class="rd-dialog" :close-on-click-modal="false">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/></svg>
          </div>
          <span class="rd-detail-header-title">字段默认值：{{ dftField ? (dftField.label || dftField.field || '（未命名字段）') : '' }}</span>
        </div>
      </template>
      <el-form label-width="96px" size="small" class="basic-form">
        <el-form-item label="取值方式">
          <el-select v-model="dft.mode" placeholder="不设置（留空）" clearable style="width:100%" @change="onDftModeChange">
            <el-option v-for="m in dftModes" :key="m" :label="defaultModeLabel(dftField, m)" :value="m" />
          </el-select>
          <div class="form-tip">{{ dftModeTip }}</div>
        </el-form-item>
        <el-form-item v-if="dftNeedsPick" :label="defaultModeLabel(dftField, 'fixedPick')" required>
          <FormBrowse :f="dftPickField" v-model="dft.pickName" v-model:model-ids="dft.pickId" v-model:model-extra="dft.pickExtra" placeholder="点击从组织 / 基础数据里选一条" />
          <div class="form-tip">这里选中的就是打开表单时的默认值（名称 + ID 一起写入，用户还能改）</div>
        </el-form-item>
        <el-form-item v-if="dftNeedsSrc" label="来源字段" required>
          <el-select v-model="dft.src" placeholder="请选择来源字段" filterable style="width:100%">
            <el-option v-for="f in dftSources" :key="f.field" :label="(f.label || f.field) + '（' + f.field + '）'" :value="f.field" />
          </el-select>
          <div class="form-tip" v-if="!dftSources.length">{{ dftSrcTip }}</div>
        </el-form-item>
        <el-form-item v-if="dftCanFixed" label="固定值">
          <el-date-picker v-if="dftField && dftField.form === 'date'" v-model="dft.fixed" type="date" value-format="YYYY-MM-DD" format="YYYY-MM-DD" placeholder="选择日期" clearable style="width:100%" />
          <el-time-picker v-else-if="dftField && dftField.form === 'time'" v-model="dft.fixed" value-format="HH:mm:ss" format="HH:mm:ss" placeholder="选择时间" clearable style="width:100%" />
          <el-date-picker v-else-if="dftField && dftField.form === 'datetime'" v-model="dft.fixed" type="datetime" value-format="YYYY-MM-DD HH:mm:ss" format="YYYY-MM-DD HH:mm:ss" placeholder="选择日期时间" clearable style="width:100%" />
          <el-input v-else v-model="dft.fixed" placeholder="留空表示不填" maxlength="200" />
          <div class="form-tip">打开表单时直接填入该固定值（用户仍可修改）</div>
        </el-form-item>
        <div v-if="dftField && isSelForm(dftField.form)" class="form-tip" style="padding-left:96px">选项字段的固定默认值请在「格式/配置 → 配置」弹窗里勾选</div>
      </el-form>
      <template #footer>
        <el-button type="primary" @click="confirmDefaultConfig">确 定</el-button>
        <el-button @click="dftOpen = false">取 消</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup name="FlowForm">
import { listForm, getForm, addForm, updateForm, delForm, createTable } from '@/api/flowable/form'
import { urgencyOptions } from '@/api/flowable/urgency'
import { Search, Filter, CircleClose } from '@element-plus/icons-vue'
import { useColumnResize } from '@/composables/useColumnResize'
import { pinyin } from 'pinyin-pro'
import ExcelGridDesigner from './designer/ExcelGridDesigner.vue'
import { parseLayout, sectionsToGrid, fieldsToGrid, serializeLayout, isFlowSysField } from './designer/converters'
import { BROWSE_TYPES, browseSupportsMultiple, browseForceMultiple } from '@/components/FormBrowse/sources.js'
import { defaultModeLabel, defaultModesOf, sourceFieldOptions, defaultSummary, isEmptyValue } from '@/views/flowable/common/field-defaults'
import FormBrowse from '@/components/FormBrowse/index.vue'
import RulePanel from '@/views/flowable/common/form-rules/RulePanel.vue'
import Sortable from 'sortablejs'

/** 中文名称 → 拼音首字母字段名（小写字母开头，仅含字母/数字/下划线），如：合同名称 → htmc */
function toFieldInitials(label) {
  if (!label) return ''
  const s = pinyin(String(label), { pattern: 'first', toneType: 'none', type: 'array', nonZh: 'concurrent' }).join('')
  return s.toLowerCase().replace(/[^a-z0-9_]/g, '').replace(/^[^a-z]+/, '').slice(0, 30)
}

/** 输入显示名时自动填充数据库字段名称：仅在字段为空或之前是自动生成的情况下覆盖，用户手工修改过则不覆盖 */
function autoFillFieldName(target, label) {
  const gen = toFieldInitials(label)
  if (target.autoField || !target.field) {
    target.field = gen || undefined
    target.autoField = !!gen
  } else if (gen && target.field === gen) {
    target.autoField = true
  }
}

const { proxy } = getCurrentInstance()
const { flowable_category } = proxy.useDict('flowable_category')
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('flowable_form_index')
const list = ref([])
const loading = ref(true)
const showSearch = ref(true)
const total = ref(0)
const open = ref(false)
const activeTab = ref('basic')
/** 交互规则（ext_json）：规则面板与提交校验共用同一份规则定义 */
const extJson = ref('')
/** 进入弹窗的入口：layout=从列表「页面设计」直接进设计器（只看设计器，不显示页签）， form=从「设计」/新建进入（显示三个页签） */
const designEntry = ref('form')
const layoutOnly = computed(() => designEntry.value === 'layout' && activeTab.value === 'layout')
const activeTableTab = ref('main')
const addFieldOpen = ref(false)
const addFieldRef = ref(null)
const checkedFields = ref([])

// ===== 新建自定义表单弹窗状态 =====
const addOpen = ref(false)
const addRef = ref(null)
const addFormData = ref({})
const addRules = {
  formName: [{ required: true, message: '表单名称不能为空', trigger: 'blur' }]
}

// ===== 从已有表单复制：弹框选择器状态 =====
const copyPickerOpen = ref(false)
const copyKeyword = ref('')
const copyList = ref([])
const copySelected = ref(null)
const copySourceName = computed(() => copySelected.value ? copySelected.value.formName : '')

function openCopyPicker() {
  copyKeyword.value = ''
  copySelected.value = null
  loadCopyList()
  copyPickerOpen.value = true
}

function loadCopyList() {
  listForm({ pageNum: 1, pageSize: 1000, formName: copyKeyword.value || undefined }).then(res => {
    copyList.value = (res.rows || []).filter(f => f.formId !== form.value.formId)
  })
}

function onCopyRowSelect(row) { copySelected.value = row }

/** 确认选择：立即拉取源表单字段暂存，保存时直接使用 */
async function confirmCopyPicker() {
  if (!copySelected.value) return
  const src = await getForm(copySelected.value.formId)
  addFormData.value.copyFrom = copySelected.value.formId
  addFormData.value.copyFieldsJson = src.data.fieldsJson || '[]'
  copyPickerOpen.value = false
}

function clearCopySource() {
  addFormData.value.copyFrom = undefined
  addFormData.value.copyFieldsJson = undefined
  copySelected.value = null
}

// 表现形式（参照 Excel 式设计）：选择框组（下拉框/点选单选/复选勾选）+ 其他独立表现形式
const SELECT_FORM_OPTIONS = { select: '下拉框', radio: '点选单选', checkbox: '复选勾选' }
const FORM_OPTIONS = {
  text: '单行文本框', textarea: '多行文本框', browse: '浏览按钮', check: 'Check框',
  attach: '附件上传', date: '日期框', time: '时间框', datetime: '日期时间框',
  number: '数字框', switch: '开关框', rate: '评分框'
}
/** 选择框类表现形式（下拉/单选/复选共用选项配置与键值分离逻辑） */
const isSelForm = f => ['select', 'radio', 'checkbox'].includes(f)
/** 数据类型（dtype）：决定数据库列类型 */
const DTYPE_OPTIONS = { text: '文本', date: '日期', time: '时间', datetime: '日期时间', float: '浮点数', int: '整数' }
/** 浏览按钮多选开关是否可操作：数据源本身支持多选，且不是「只能多选」（如角色） */
function browseSwitchDisabled(row) {
  return !browseSupportsMultiple(row.browseType) || browseForceMultiple(row.browseType)
}
/** 多选开关的提示文案 */
function browseSwitchTip(row) {
  if (browseForceMultiple(row.browseType)) return '该数据源仅支持多选'
  if (!browseSupportsMultiple(row.browseType)) return '该数据源仅支持单选'
  return row.browseMultiple ? '已开启多选（可跨页勾选）' : '开启多选'
}
/** 切换浏览数据源：强制多选的数据源自动置为多选，不支持多选的数据源自动关掉 */
function onBrowseTypeChange(row) {
  if (browseForceMultiple(row.browseType)) row.browseMultiple = true
  else if (!browseSupportsMultiple(row.browseType)) row.browseMultiple = false
  // 数据源换了，原来指定的默认值 / 来源字段不再成立，清掉重新配
  row.defaultMode = undefined
  row.defaultField = undefined
  row.defaultValue = undefined
  row.defaultValueId = undefined
  row.defaultValueDept = undefined
}
/** 附件类型约束 */
const ATTACH_TYPES = { all: '不限类型', image: '图片(image/*)', doc: '文档(doc/pdf/xls…)', custom: '自定义后缀' }
/** 表现形式→默认dtype/长度/默认配置（新增字段与切换类型时应用） */
const FORM_DEFAULTS = {
  text:     { dtype: 'text', length: 500 },
  textarea: { dtype: 'text', rows: 4, length: 4000 },
  browse:   { dtype: 'text', browseType: 'user', browseMultiple: false, length: 1000 },
  check:    { dtype: 'text', length: 10 },
  select:   { dtype: 'text', length: 100, selectOptions: [] },
  attach:   { dtype: 'text', length: 2000, attachType: 'all', attachLimit: 5 },
  date:     { dtype: 'date' },
  time:     { dtype: 'time' },
  datetime: { dtype: 'datetime' },
  number:   { dtype: 'float', scale: 2 },
  radio:    { dtype: 'text', length: 100, selectOptions: [] },
  checkbox: { dtype: 'text', length: 200, selectOptions: [] },
  switch:   { dtype: 'text', length: 10 },
  rate:     { dtype: 'int' }
}

const data = reactive({
  form: {},
  fields: [],
  detailTables: [],
  newField: {},
  queryParams: { pageNum: 1, pageSize: 10, formName: undefined, category: undefined }
})
const { queryParams, form, fields, detailTables, newField } = toRefs(data)

const fieldRules = {
  label: [{ required: true, message: '字段显示名不能为空', trigger: 'blur' }],
  field: [
    { required: true, message: '数据库字段名称不能为空', trigger: 'blur' },
    { pattern: /^[a-z][a-z0-9_]{0,39}$/, message: '仅允许小写字母开头的字母/数字/下划线', trigger: 'blur' }
  ]
}

const mainTableName = computed(() => form.value.formKey ? 'flow_data_' + form.value.formKey : 'flow_data_{表单Key}')

/** 编辑表格可见字段：系统内置字段（标题/流程编号/紧急程度/签字意见/打印次数/流程状态）默认新增但不在字段编辑列表中展示，
    数据仍完整保留在 fields 中（发起页/详情渲染需要），仅列表隐藏，避免用户误以为是可删业务字段 */
const HIDDEN_SYS_FIELDS = new Set(['title', 'processNo', 'urgency', 'signOpinion', 'printCount', 'procStatus'])
const activeFields = computed(() => fields.value.filter(f =>
  (f.table || 'main') === activeTableTab.value && !HIDDEN_SYS_FIELDS.has(f.field)))

/** 字段分页（字段多的表单上百行，一屏堆不下）：仅影响展示，编辑仍写回 fields */
const fieldPageNum = ref(1)
const fieldPageSize = ref(20)
const pagedFields = computed(() => {
  const start = (fieldPageNum.value - 1) * fieldPageSize.value
  return activeFields.value.slice(start, start + fieldPageSize.value)
})
/** 切表页签 / 改每页条数 / 字段增减后把页码收回有效范围，避免停在空页 */
watch(activeTableTab, () => { fieldPageNum.value = 1; checkedFields.value = [] })
watch([fieldPageSize, () => activeFields.value.length], () => {
  const maxPage = Math.max(1, Math.ceil(activeFields.value.length / fieldPageSize.value))
  if (fieldPageNum.value > maxPage) fieldPageNum.value = maxPage
})

// ===== 字段列表拖动排序（拖拽手柄列触发，拖动后按新顺序重写显示顺序） =====
const fieldTableRef = ref(null)
function initFieldDragSort() {
  const table = fieldTableRef.value && fieldTableRef.value.$el
  const tbody = table && table.querySelector('.el-table__body-wrapper tbody')
  if (!tbody || tbody._dragInited) return
  tbody._dragInited = true
  Sortable.create(tbody, {
    handle: '.drag-handle',
    animation: 150,
    ghostClass: 'drag-ghost',
    onEnd: onFieldDragEnd
  })
}
function onFieldDragEnd(evt) {
  const { oldIndex, newIndex, item } = evt
  if (oldIndex == null || newIndex == null || oldIndex === newIndex) return
  // 还原 DOM 位置，交给 Vue 数据驱动重排，避免 el-table 行 DOM 与数据不一致
  const tbody = item.parentNode
  if (tbody) {
    if (newIndex > oldIndex) {
      const anchor = tbody.children[oldIndex]
      if (anchor) tbody.insertBefore(item, anchor)
    } else {
      const anchor = tbody.children[oldIndex + 1]
      if (anchor) tbody.insertBefore(item, anchor)
      else tbody.appendChild(item)
    }
  }
  // 仅当前表页签范围内重排，并按新顺序重写显示顺序（下标是「当前页」的，要加偏移量）
  const list = activeFields.value.slice()
  const offset = (fieldPageNum.value - 1) * fieldPageSize.value
  const from = offset + oldIndex
  const to = offset + newIndex
  if (from >= list.length || to >= list.length) return
  const moved = list.splice(from, 1)[0]
  list.splice(to, 0, moved)
  const others = fields.value.filter(f => (f.table || 'main') !== activeTableTab.value)
  fields.value = others.concat(list)
  list.forEach((f, i) => { f.order = i + 1 })
}
watch([() => open.value, activeTab, activeTableTab, () => fields.value.length], () => nextTick(initFieldDragSort), { flush: 'post' })
/** 翻页后清掉上一页的勾选，避免「删除选中」误删到看不见的行 */
watch(fieldPageNum, () => {
  if (fieldTableRef.value && fieldTableRef.value.clearSelection) fieldTableRef.value.clearSelection()
  checkedFields.value = []
})

function fieldCount(json) {
  try { return normalizeFields(JSON.parse(json || '[]')).length } catch (e) { return 0 }
}

/** 紧急程度可选档位（来自 flow_urgency_level 配置表；为空时回退内置默认档位） */
const urgencyOptionList = ref([])

/** 加载紧急程度配置（失败静默回退内置档位） */
async function loadUrgencyOptions() {
  try {
    const res = await urgencyOptions()
    urgencyOptionList.value = (res.data || []).map(o => ({
      label: o.customName || o.defaultName,
      value: o.levelValue
    }))
  } catch (e) {
    urgencyOptionList.value = []
  }
}

/** 签字意见：富文本存 HTML，长度上限（与后端 FlowSystemFields 保持一致） */
const SIGN_OPINION_LENGTH = 4000

/** 系统内置字段（每个流程默认都有，用户无需添加，不可删除） */
const SYSTEM_FIELDS = [
  { field: 'title',       label: '标题',     form: 'text',     dtype: 'text', length: 200,  scale: 2, table: 'main', order: -4, sysField: true },
  { field: 'processNo',   label: '流程编号', form: 'text',     dtype: 'text', length: 64,   scale: 2, table: 'main', order: -4, sysField: true, readonly: true, placeholder: '提交后自动生成' },
  { field: 'urgency',     label: '紧急程度', form: 'radio',    dtype: 'text', length: 20,   scale: 2, table: 'main', order: -3, sysField: true,
    options: '1:普通,2:紧急,3:特急', selectOptions: [ { label: '普通', value: '1' }, { label: '紧急', value: '2' }, { label: '特急', value: '3' } ], defaultValue: '1' },
  { field: 'signOpinion', label: '签字意见', form: 'textarea', dtype: 'text', length: SIGN_OPINION_LENGTH, scale: 2, table: 'main', order: -2, sysField: true, rows: 3 },
  { field: 'printCount',  label: '打印次数', form: 'number',   dtype: 'int',  length: 11,   scale: 0, table: 'main', order: -1, sysField: true },
  { field: 'procStatus',  label: '流程状态', form: 'select',   dtype: 'text', length: 20,   scale: 2, table: 'main', order: 0,  sysField: true, defaultValue: '1',
    selectOptions: [ { label: '进行中', value: '1' }, { label: '已完成', value: '2' }, { label: '已撤销', value: '3' } ] }
]

/** 新建表单默认预置的业务字段：普通字段（非 sysField），可像管理员添加的字段一样删除、改默认值。
 *  字段名必须符合后端命名校验（小写字母开头的字母/数字/下划线），不能用驼峰。 */
const DEFAULT_APPLY_FIELDS = [
  { field: 'applicant', label: '申请人', form: 'browse', browseType: 'user', browseMultiple: false, dtype: 'text', length: 1000, scale: 2, table: 'main', order: 1, defaultMode: 'currentUser' },
  { field: 'apply_dept', label: '申请部门', form: 'browse', browseType: 'dept', browseMultiple: false, dtype: 'text', length: 1000, scale: 2, table: 'main', order: 2, defaultMode: 'currentDept' },
  { field: 'apply_date', label: '申请日期', form: 'date', dtype: 'date', scale: 2, table: 'main', order: 3, defaultMode: 'currentDate' }
]

/** 补齐系统内置字段（已存在则沿用用户配置，仅补 sysField 标记） */
function ensureSystemFields(list) {
  const arr = Array.isArray(list) ? [...list] : []
  arr.forEach(f => {
    // 紧急程度：固定用单选按钮组展示（圆点、档位平铺），并按配置表刷新选项
    if (f.field === 'urgency') {
      f.form = 'radio'
      f.rtype = 'radio'
      if (urgencyOptionList.value.length) f.selectOptions = urgencyOptionList.value.map(o => ({ ...o }))
      return
    }
    // 签字意见：历史表单里存的是 2000，仅放宽不收窄
    if (f.field === 'signOpinion' && !(Number(f.length) >= SIGN_OPINION_LENGTH)) {
      f.length = SIGN_OPINION_LENGTH
    }
  })
  const exist = new Set(arr.map(f => f.field))
  const missing = SYSTEM_FIELDS.filter(sys => !exist.has(sys.field))
  if (!missing.length) {
    arr.forEach(f => { if (SYSTEM_FIELDS.some(s => s.field === f.field)) f.sysField = true })
    return arr
  }
  const built = missing.map(sys => {
    const item = { ...sys, rowKey: 'r' + Math.random().toString(36).slice(2, 8) }
    if (item.field === 'urgency' && urgencyOptionList.value.length) {
      item.selectOptions = urgencyOptionList.value.map(o => ({ ...o }))
    }
    return item
  })
  const merged = [...built, ...arr]
  let mainIdx = 0
  merged.forEach(f => { if ((f.table || 'main') === 'main') f.order = ++mainIdx })
  return merged
}

/** 兼容旧结构 {type:text/textarea/number/date/select} → {form,dtype,length,scale,table} */
function normalizeFields(arr) {
  return (arr || []).map(f => {
    const n = { ...f, rowKey: f.rowKey || 'r' + Math.random().toString(36).slice(2, 8) }
    if (!n.form) {
      if (n.type === 'textarea') n.form = 'textarea'
      else if (n.type === 'select') n.form = 'select'
      else if (n.type === 'time') n.form = 'time'
      else n.form = 'text'
      if (n.type === 'number') n.dtype = 'float'
      else if (n.type === 'date') n.dtype = 'date'
      else if (n.type === 'time') n.dtype = 'time'
      else n.dtype = n.dtype || 'text'
    }
    n.dtype = n.dtype || 'text'
    n.length = n.length || 500
    n.scale = n.scale || 2
    n.table = n.table || 'main'
    n.order = n.order || 1
    // 旧选项字符串兼容：options逗号串 → selectOptions[{label,value}]
    if (isSelForm(n.form) && !n.selectOptions && n.options) {
      n.selectOptions = String(n.options).split(/[,，]/).map(s => s.trim()).filter(Boolean).map(s => ({ label: s, value: s }))
    }
    // 新类型默认值兜底
    if (n.form === 'textarea') n.rows = n.rows || 4
    // 浏览按钮存的是所选数据的名称文本，列类型恒为文本，历史误配的 dtype 一并纠正
    if (n.form === 'browse') { n.browseType = n.browseType || 'user'; n.dtype = 'text' }
    if (n.form === 'attach') { n.attachType = n.attachType || 'all'; n.attachLimit = n.attachLimit || 5 }
    return n
  })
}

function getList() {
  loading.value = true
  listForm(queryParams.value).then(res => {
    list.value = res.rows || []
    total.value = res.total
    loading.value = false
    applySavedWidths()
  }).catch(() => { loading.value = false })
}
/** 流程分类字典值 → 显示标签 */
function categoryLabel(value) {
  const item = (flowable_category.value || []).find(d => d.value == value)
  return item ? item.label : (value || '未分类')
}
function handleQuery() { queryParams.value.pageNum = 1; getList() }
function resetQuery() { queryParams.value.formName = undefined; queryParams.value.category = undefined; handleQuery() }

function handleAdd() {
  addFormData.value = { formName: undefined, category: undefined, copyFrom: undefined, copyFieldsJson: undefined, formDesc: undefined }
  copySelected.value = null
  addOpen.value = true
  nextTick(() => addRef.value && addRef.value.clearValidate())
}

/** 新建：保存(enterDesign=false 仅保存) / 保存并进入详细设置(enterDesign=true) */
function submitAdd(enterDesign) {
  addRef.value.validate(async valid => {
    if (!valid) return
    const copied = !!addFormData.value.copyFieldsJson
    // 未复制已有表单时，默认预置申请人/申请部门/申请日期（默认值分别为当前用户/当前部门/当天日期）
    const fieldsJson = addFormData.value.copyFieldsJson || JSON.stringify(DEFAULT_APPLY_FIELDS)
    const payload = { formName: addFormData.value.formName, category: addFormData.value.category || undefined, formDesc: addFormData.value.formDesc || undefined, fieldsJson }
    const res = await addForm(payload)
    const newId = res.data
    addOpen.value = false
    proxy.$modal.msgSuccess(copied ? '新建成功，已复制所选表单的全部字段' : '新建成功，已预置申请人/申请部门/申请日期，表单Key已自动生成')
    getList()
    if (enterDesign) {
      await loadUrgencyOptions()
      const detail = await getForm(newId)
      form.value = detail.data
      fields.value = ensureSystemFields(normalizeFields(safeParse(detail.data.fieldsJson)))
      layout.value = normalizeLayout(detail.data.layoutJson)
      extJson.value = detail.data.extJson || ''
      rebuildDetailTables()
      pruneMissingLayoutFields()
      activeTab.value = 'fields'
      designEntry.value = 'form'
      activeTableTab.value = 'main'
      fieldPageNum.value = 1
      open.value = true
    }
  })
}

async function handleDesign(row, tab = 'basic') {
  await loadUrgencyOptions()
  const res = await getForm(row.formId)
  form.value = res.data
  fields.value = ensureSystemFields(normalizeFields(safeParse(res.data.fieldsJson)))
  layout.value = normalizeLayout(res.data.layoutJson)
  extJson.value = res.data.extJson || ''
  undoStack.value = []
  redoStack.value = []
  rebuildDetailTables()
  pruneMissingLayoutFields()
  // 「设计」与「页面设计」都直接全屏打开（与页面设计弹框一致），无窗口态
  if (tab === 'layout') ensureGridMode()
  // 从「页面设计」按钮进入时只看设计器（不显示基本信息/编辑字段页签）
  designEntry.value = tab === 'layout' ? 'layout' : 'form'
  activeTab.value = tab
  activeTableTab.value = 'main'
  fieldPageNum.value = 1
  open.value = true
}

/** 「页面设计」专属视图 → 回到完整表单配置（重新显示三个页签） */
function exitLayoutOnly() {
  designEntry.value = 'form'
  activeTab.value = 'basic'
}

function safeParse(json) {
  try { return JSON.parse(json || '[]') } catch (e) { return [] }
}

function rebuildDetailTables() {
  const set = new Set(fields.value.map(f => f.table).filter(t => t && t !== 'main'))
  detailTables.value = [...set].sort()
}

function onFormChange(row) {
  applyFormDefaults(row)
}

/** 应用表现形式默认配置（保留用户已填项；切换类型后默认值失效清空） */
function applyFormDefaults(row) {
  const d = FORM_DEFAULTS[row.form] || {}
  row.dtype = d.dtype || row.dtype
  row.defaultValue = undefined
  // 取值方式随类型失效：人员/日期字段的「当前用户 / 当天日期」换个类型就没意义了，重新配
  row.defaultMode = undefined
  row.defaultField = undefined
  row.defaultValueId = undefined
  row.defaultValueDept = undefined
  if (d.length) row.length = d.length
  if (d.rows) row.rows = d.rows
  if (d.browseType) { row.browseType = d.browseType; row.browseMultiple = false }
  if (d.attachType) row.attachType = d.attachType
  if (d.attachLimit) row.attachLimit = d.attachLimit
  if (d.selectOptions) row.selectOptions = d.selectOptions
  if (d.scale) row.scale = d.scale
  if (row.form === 'textarea') { row.dtype = 'text'; row.length = Math.max(row.length || 4000, 4000) }
  if (row.form === 'date') row.dtype = 'date'
  if (row.form === 'time') row.dtype = 'time'
  if (row.form === 'datetime') row.dtype = 'datetime'
  if (row.form === 'number') row.dtype = row.dtype === 'int' ? 'int' : 'float'
  if (row.form === 'browse') row.dtype = 'text'
}

/** 数据类型（dtype）是否随表现形式锁定：选项类（check/下拉/点选/复选）、附件、日期、数字、浏览按钮均不允许改dtype */
function isDtypeLocked(form) { return ['date', 'time', 'datetime', 'number', 'textarea', 'check', 'select', 'radio', 'checkbox', 'attach', 'browse'].includes(form) }

/** 自由表现形式下可选的数据类型：日期/时间/日期时间只能通过表现形式（日期框/时间框/日期时间框）选择，避免两处重复 */
function dtypeOptions(form) {
  if (isDtypeLocked(form)) return DTYPE_OPTIONS
  const { date, time, datetime, ...rest } = DTYPE_OPTIONS
  return rest
}

/** 长度是否自动推导（browse/attach/check 等不需要用户填长度） */
function isLengthLocked(row) { return ['browse', 'attach', 'check', 'switch'].includes(row.form) }

// ===== 选择框选项配置弹窗（Excel 式：显示值/实际值/默认值/排序） =====
const selCfgOpen = ref(false)
const selCfgField = ref(null)
const selCfgRows = ref([])
const selCfgDefault = ref(undefined)
const defaultList = computed(() => String((selCfgField.value && selCfgField.value.defaultValue) || '').split(',').filter(Boolean))
function openSelConfig(row) {
  selCfgField.value = row
  selCfgRows.value = (row.selectOptions || []).map(o => ({
    cfgKey: 'c' + Math.random().toString(36).slice(2, 8),
    label: o.label, value: o.value !== undefined ? o.value : o.label
  }))
  selCfgDefault.value = row.form === 'checkbox' ? undefined : (row.defaultValue || undefined)
  selCfgOpen.value = true
}
function selCfgAddRow() { selCfgRows.value.push({ cfgKey: 'c' + Math.random().toString(36).slice(2, 8), label: undefined, value: undefined }) }
function selCfgRemoveRow(i) { selCfgRows.value.splice(i, 1) }
/** 复选勾选默认值：勾上追加、去掉移除（逗号分隔多值） */
function toggleMultiDefault(opt, on) {
  const row = selCfgField.value
  if (!row) return
  const cur = String(row.defaultValue || '').split(',').filter(Boolean)
  const next = on ? cur.concat(opt.value).filter((v, i, a) => a.indexOf(v) === i) : cur.filter(v => v !== opt.value)
  row.defaultValue = next.join(',')
}
function selCfgMove(i, dir) {
  const arr = selCfgRows.value
  const j = i + dir
  if (j < 0 || j >= arr.length) return
  const tmp = arr[i]; arr[i] = arr[j]; arr[j] = tmp
}
function confirmSelConfig() {
  const row = selCfgField.value
  if (!row) return
  row.selectOptions = selCfgRows.value
    .map(o => ({ label: (o.label || '').trim(), value: (o.value === undefined || o.value === null || o.value === '') ? (o.label || '').trim() : o.value.trim() }))
    .filter(o => o.label)
  if (row.selectOptions.length) {
    row.length = Math.max(...row.selectOptions.map(o => String(o.value || '').length), 10) * 2 + 20
  }
  // 默认值清洗：仅保留选项中存在的值（复选多值逗号分隔，单选去重取一个）
  if (row.form === 'checkbox') {
    row.defaultValue = String(row.defaultValue || '').split(',').filter(v => row.selectOptions.some(o => o.value === v.trim())).map(v => v.trim()).join(',')
  } else {
    const d = selCfgDefault.value
    row.defaultValue = d && row.selectOptions.some(o => o.value === d) ? d : undefined
  }
  selCfgOpen.value = false
}

function onNewFormChange() { applyFormDefaults(newField.value) }
function onBatchFormChange(row) { applyFormDefaults(row) }

// ===== 字段默认值弹窗（打开表单时自动带出） =====
const dftOpen = ref(false)
const dftField = ref(null)
const dft = reactive({ mode: '', src: '', fixed: '', pickName: '', pickId: '', pickExtra: null })
/** 当前字段可选的取值方式（按表现形式 / 浏览数据源裁剪） */
const dftModes = computed(() => defaultModesOf(dftField.value))
/** 「指定人员 / 指定部门 / …」：直接用该字段自己的浏览选择器选一条固定值 */
const dftNeedsPick = computed(() => dft.mode === 'fixedPick')
const dftPickField = computed(() => ({ form: 'browse', browseType: (dftField.value && dftField.value.browseType) || 'user', browseMultiple: false }))
/** 来源字段候选：同一张表内，人员带出部门只列人员浏览字段，日期字段只列日期字段 */
const dftSources = computed(() => sourceFieldOptions(fields.value, dft.mode, dftField.value && dftField.value.field, dftField.value && dftField.value.table))
/** 来源字段为空时的提示：日期字段与人员带部门的原因不同 */
const dftSrcTip = computed(() => {
  const f = dftField.value
  if (dft.mode === 'fieldValue' && f && (f.form === 'date' || f.form === 'datetime')) {
    return '同一张表里没有其他日期字段可取值'
  }
  return '同一张表里没有可用字段：人员带出部门需要先有一个「人员」浏览字段'
})
const dftNeedsSrc = computed(() => dft.mode === 'fieldValue' || dft.mode === 'fieldUserDept' || dft.mode === 'fieldUserPost')
/** 该字段是否支持「固定值」方式（选项类走选项配置，附件/浏览按钮不适用） */
function canFixedForm(f) {
  return !!f && !isSelForm(f.form) && f.form !== 'attach' && f.form !== 'browse'
}
const dftCanFixed = computed(() => canFixedForm(dftField.value) && dft.mode === 'fixedValue')
const dftModeTip = computed(() => {
  switch (dft.mode) {
    case 'currentUser':
      return '打开表单时自动填当前登录人（名称 + ID 一起写入，还能直接打开选择器换人）'
    case 'currentDept':
      return '打开表单时自动填当前登录人所属部门'
    case 'currentDate':
      return '打开表单时填当天日期'
    case 'currentDatetime':
      return '打开表单时填当前时间（含时分秒）'
    case 'fixedValue':
      return dftField.value && (dftField.value.form === 'date' || dftField.value.form === 'datetime')
        ? '打开表单时直接填这里选定的日期'
        : '打开表单时直接填这里设定的值'
    case 'fixedPick':
      return '打开表单时自动填这里选中的那条记录（人员/部门等直接选，不用抄别的字段）'
    case 'fieldValue':
      return dftField.value && (dftField.value.form === 'date' || dftField.value.form === 'datetime')
        ? '打开表单时取同表另一个日期字段的值（如结束日期默认取开始日期）'
        : '跟着表单里另一个字段的值走，打开表单时取一次'
    case 'fieldUserDept':
      return '人员字段选了人，部门自动跟着变；人员清空时部门一起清空'
    case 'fieldUserPost':
      return '人员字段选了人，岗位自动跟着变；人员清空时岗位一起清空'
    default:
      return '不设置则打开表单时留空'
  }
})
function openDefaultConfig(row) {
  dftField.value = row
  let mode = row.defaultMode && row.defaultMode !== 'none' ? row.defaultMode : ''
  // 历史数据：只配了固定值没配方式，按「固定值」方式回显
  if (!mode && canFixedForm(row) && !isEmptyValue(row.defaultValue)) mode = 'fixedValue'
  dft.mode = mode
  dft.src = row.defaultField || ''
  dft.fixed = isEmptyValue(row.defaultValue) ? '' : Array.isArray(row.defaultValue) ? row.defaultValue.join('、') : String(row.defaultValue)
  // 指定人员/部门：回显已选中项
  const picked = mode === 'fixedPick'
  dft.pickName = picked && !isEmptyValue(row.defaultValue) ? String(row.defaultValue) : ''
  dft.pickId = picked && !isEmptyValue(row.defaultValueId) ? String(row.defaultValueId) : ''
  dft.pickExtra = picked && row.defaultValueDept ? { ...row.defaultValueDept } : null
  dftOpen.value = true
}
function onDftModeChange() {
  if (dft.mode !== 'fixedPick') {
    dft.pickName = ''
    dft.pickId = ''
    dft.pickExtra = null
  }
  // 切到当天日期/当前时间时清掉固定值，避免旧值继续生效
  if (dft.mode === 'currentDate' || dft.mode === 'currentDatetime') dft.fixed = ''
  if (!dftNeedsSrc.value) dft.src = ''
  else if (!dft.src && dftSources.value.length === 1) dft.src = dftSources.value[0].field
}
function confirmDefaultConfig() {
  const row = dftField.value
  if (!row) return
  if (dft.mode === 'fixedPick' && !dft.pickName) {
    proxy.$modal.msgWarning('请先在' + defaultModeLabel(row, 'fixedPick') + '里选一条')
    return
  }
  if (dftNeedsSrc.value && !dft.src) {
    proxy.$modal.msgWarning('请选择来源字段')
    return
  }
  row.defaultMode = dft.mode || undefined
  row.defaultField = dftNeedsSrc.value ? dft.src : undefined
  if (dft.mode === 'fixedPick') {
    row.defaultValue = dft.pickName
    row.defaultValueId = dft.pickId || undefined
    row.defaultValueDept = dft.pickExtra && dft.pickExtra.deptName ? { deptId: dft.pickExtra.deptId, deptName: dft.pickExtra.deptName } : undefined
  } else {
    row.defaultValueId = undefined
    row.defaultValueDept = undefined
    // 浏览类字段没有「固定值」输入框，切走「指定值」时名称也要清，否则旧名称会被当成固定值先铺上
    if (!dftCanFixed.value) row.defaultValue = undefined
  }
  if (dftCanFixed.value) {
    const v = String(dft.fixed || '').trim()
    row.defaultValue = !v ? undefined : row.dtype === 'int' || row.dtype === 'float' ? Number(v) : v
  }
  dftOpen.value = false
}

function openAddField() {
  newField.value = { label: undefined, field: undefined, autoField: true, table: activeTableTab.value === '__add' ? 'main' : activeTableTab.value, order: fields.value.length + 1, form: 'text', dtype: 'text', length: 500, scale: 2, options: undefined, placeholder: undefined, required: false }
  addFieldOpen.value = true
  nextTick(() => addFieldRef.value && addFieldRef.value.clearValidate())
}

function confirmAddField() {
  addFieldRef.value.validate(valid => {
    if (!valid) return
    const dup = fields.value.some(f => f.field === newField.value.field)
    if (dup) { proxy.$modal.msgWarning('数据库字段名称已存在：' + newField.value.field); return }
    fields.value.push({ rowKey: 'r' + Math.random().toString(36).slice(2, 8), ...newField.value })
    if (newField.value.table !== 'main' && !detailTables.value.includes(newField.value.table)) {
      detailTables.value.push(newField.value.table)
      detailTables.value.sort()
    }
    activeTableTab.value = newField.value.table
    addFieldOpen.value = false
  })
}

function onFieldSelChange(rows) { checkedFields.value = rows }

// ===== 批量添加字段 =====
const batchOpen = ref(false)
const batchRows = ref([])
function blankBatchRow() {
  return { batchKey: 'b' + Math.random().toString(36).slice(2, 8), label: undefined, field: undefined, autoField: true, form: 'text', dtype: 'text', length: 500, scale: 2, options: undefined, required: false }
}
function openBatchAdd() {
  batchRows.value = [blankBatchRow()]
  batchOpen.value = true
}
function addBatchRow() { batchRows.value.push(blankBatchRow()) }
function removeBatchRow(idx) { batchRows.value.splice(idx, 1) }
function confirmBatchAdd() {
  const rows = batchRows.value.filter(r => (r.label || '').trim() || (r.field || '').trim())
  if (!rows.length) { proxy.$modal.msgWarning('请至少填写一行字段'); return }
  let order = fields.value.length
  for (const r of rows) {
    if (!r.label || !r.field) { proxy.$modal.msgWarning('存在未填写完整的行（字段显示名/数据库字段名称）'); return }
    if (!/^[a-z][a-z0-9_]{0,39}$/.test(r.field)) { proxy.$modal.msgWarning('字段名[' + r.field + ']不合法：小写字母开头的字母/数字/下划线'); return }
  }
  const table = activeTableTab.value === '__add' ? 'main' : activeTableTab.value
  const seen = new Set(fields.value.filter(f => (f.table || 'main') === table).map(f => f.field))
  for (const r of rows) {
    if (seen.has(r.field)) { proxy.$modal.msgWarning('字段名[' + r.field + ']在当前表已存在或本批重复，请修改后再添加'); return }
    seen.add(r.field)
  }
  rows.forEach(r => {
    order++
    fields.value.push({ rowKey: 'r' + Math.random().toString(36).slice(2, 8), table, order, ...r })
  })
  if (table !== 'main' && !detailTables.value.includes(table)) {
    detailTables.value.push(table)
    detailTables.value.sort()
  }
  proxy.$modal.msgSuccess('已批量添加 ' + rows.length + ' 个字段')
  batchOpen.value = false
}

function removeCheckedFields() {
  // 系统流程表单（考勤/车辆/印章等）：已有字段不允许删除，只允许新增或修改
  if (form.value.systemFlow) { proxy.$modal.msgWarning('该表单属于系统流程，不允许删除已有字段，只能新增或修改字段'); return }
  // 系统内置字段（标题/紧急程度/签字意见/打印次数）不允许删除
  const keys = checkedFields.value.filter(r => !r.sysField).map(r => r.rowKey)
  if (!keys.length) { proxy.$modal.msgWarning('系统内置字段不可删除'); return }
  fields.value = fields.value.filter(f => !keys.includes(f.rowKey))
  rebuildDetailTables()
  pruneMissingLayoutFields()
  if (activeTableTab.value !== 'main' && !detailTables.value.includes(activeTableTab.value)) {
    activeTableTab.value = 'main'
  }
}

/**
 * 布局瘦身：移除字段定义中已不存在的字段格与标签格。
 * 删除字段后同步清理画布，避免设计器里残留已删除的字段（含历史已保存的残留）。
 */
function pruneMissingLayoutFields() {
  const known = new Set(fields.value.map(f => f.field))
  for (const sec of layout.value.sections) {
    sec.rows = sec.rows.map(row => row.filter(c => !(c && c.field && !known.has(c.field)))).filter(row => row.length)
  }
  const grid = layout.value.grid
  if (grid && Array.isArray(grid.cells)) {
    grid.cells = grid.cells.filter(c => {
      if (!c) return true
      if (c.type === 'field' && c.field && !known.has(c.field)) return false
      if (c.labelField && !known.has(c.labelField)) return false
      return true
    })
  }
}

function removeDetailTable(name) {
  if (form.value.systemFlow) { proxy.$modal.msgWarning('该表单属于系统流程，不允许删除明细表字段，只能新增或修改字段'); return }
  fields.value = fields.value.filter(f => f.table !== name)
  detailTables.value = detailTables.value.filter(t => t !== name)
  pruneMissingLayoutFields()
  // 同步清理布局中该明细表的占位块
  for (const sec of layout.value.sections) {
    sec.rows = sec.rows.filter(row => !(row.length === 1 && row[0].detailTable === name))
  }
  layout.value.sections = layout.value.sections.filter(sec => sec.rows.length || sec.title)
  activeTableTab.value = 'main'
}

// ===== 页面设计（类Excel布局设计器） =====
const layoutPreview = ref(false)
// 全屏弹窗，字段表格随视口撑高（无底部页脚；余量含底部字段分页器）
const viewportHeight = ref(typeof window !== 'undefined' ? window.innerHeight : 900)
const fieldTableMaxHeight = computed(() => Math.max(320, viewportHeight.value - 310))
function syncViewportHeight() { viewportHeight.value = window.innerHeight }
onMounted(() => window.addEventListener('resize', syncViewportHeight))
onBeforeUnmount(() => window.removeEventListener('resize', syncViewportHeight))
const layout = ref({ mode: 'section', sections: [], grid: null })

const mainFields = computed(() => fields.value.filter(f => (f.table || 'main') === 'main'))
const detailFields = computed(() => fields.value.filter(f => f.table && f.table !== 'main'))
/** 全部字段（主表在前、明细表在后），用于标签反查与网格设计器字段源 */
const poolFields = computed(() => [...mainFields.value, ...detailFields.value])

/** 已被布局占用的主表字段（说明行不占用字段） */
function placedFieldSet() {
  const used = new Set()
  for (const sec of layout.value.sections) for (const row of sec.rows) for (const c of row) if (c.field) used.add(c.field)
  return used
}
const unplacedFields = computed(() => {
  const used = placedFieldSet()
  // 简易模式字段池只放主表字段：明细表字段由「插入明细表」整块承载，拖成普通单元格会渲染不出来
  return mainFields.value.filter(f => !used.has(f.field))
})
function mainFieldLabel(field) {
  const f = poolFields.value.find(x => x.field === field)
  return f ? (f.label + '（' + f.field + '）') : (field || '（未选字段）')
}
function fieldShortLabel(field) {
  const f = poolFields.value.find(x => x.field === field)
  return f ? f.label : field || ''
}
function addSection() { layout.value.sections.push({ title: '', rows: [] }) }
function removeSection(si) { layout.value.sections.splice(si, 1); sel.value = null }
function moveSection(si, dir) {
  const arr = layout.value.sections
  const t = si + dir
  if (t < 0 || t >= arr.length) return
  const [s] = arr.splice(si, 1); arr.splice(t, 0, s)
}
function addRow(si) { layout.value.sections[si].rows.push([{ field: undefined, span: 12 }]) }
function insertRow(si, ri) { layout.value.sections[si].rows.splice(ri + 1, 0, [{ field: undefined, span: 12 }]) }
function removeRow(si, ri) { layout.value.sections[si].rows.splice(ri, 1); sel.value = null }
function moveRow(si, ri, dir) {
  const rows = layout.value.sections[si].rows
  const t = ri + dir
  if (t < 0 || t >= rows.length) return
  const [r] = rows.splice(ri, 1); rows.splice(t, 0, r)
}
function addNoteRow() {
  if (!layout.value.sections.length) addSection()
  const sec = layout.value.sections[layout.value.sections.length - 1]
  sec.rows.push([{ note: '', span: 24 }])
  sel.value = { si: layout.value.sections.length - 1, ri: sec.rows.length - 1, ci: 0 }
}

// ===== 明细表块（按 Excel 式表单设计：明细表整体作为占位块插入布局，含表头/空白行/表尾合计） =====
/** 明细表显示名：dt1 → 明细表1 */
function detailTableLabel(dt) {
  const idx = detailTables.value.indexOf(dt)
  return '明细表' + (idx >= 0 ? String(idx + 1) : dt.slice(2))
}
/** 明细表字段清单（按显示顺序） */
function detailTableFields(dt) {
  return fields.value.filter(f => f.table === dt).sort((a, b) => (a.order || 1) - (b.order || 1))
}
/** 插入明细表块：整行 24 格，独立占位（Excel 式：明细表区域不与其他字段混排） */
function addDetailBlock(dt) {
  if (!dt) return
  if (!layout.value.sections.length) addSection()
  const sec = layout.value.sections[layout.value.sections.length - 1]
  pushUndo()
  sec.rows.push([{ detailTable: dt, detailSum: [], span: 24 }])
  sel.value = { si: layout.value.sections.length - 1, ri: sec.rows.length - 1, ci: 0 }
}
function appendFieldToLastRow(field) {
  if (!layout.value.sections.length) addSection()
  const sec = layout.value.sections[layout.value.sections.length - 1]
  if (!sec.rows.length) sec.rows.push([])
  const row = sec.rows[sec.rows.length - 1]
  const usedSpan = row.reduce((s, c) => s + (c.span || 12), 0)
  if (usedSpan + 12 <= 24) row.push({ field, span: 12 })
  else sec.rows.push([{ field, span: 12 }])
}

// ---- 撤销/重做（快照栈，上限50步） ----
const undoStack = ref([])
const redoStack = ref([])
function pushUndo() {
  undoStack.value.push(JSON.stringify(layout.value))
  if (undoStack.value.length > 50) undoStack.value.shift()
  redoStack.value = []
}
const canUndo = computed(() => undoStack.value.length > 0)
const canRedo = computed(() => redoStack.value.length > 0)
function undoLayout() {
  if (!undoStack.value.length) return
  redoStack.value.push(JSON.stringify(layout.value))
  layout.value = JSON.parse(undoStack.value.pop())
  sel.value = null
}
function redoLayout() {
  if (!redoStack.value.length) return
  undoStack.value.push(JSON.stringify(layout.value))
  layout.value = JSON.parse(redoStack.value.pop())
  sel.value = null
}

// ---- 单元格右键菜单 ----
const ctxMenu = reactive({ show: false, x: 0, y: 0, si: 0, ri: 0, ci: 0 })
const ctxCell = computed(() => {
  const sec = layout.value.sections[ctxMenu.si]
  const row = sec && sec.rows[ctxMenu.ri]
  return row ? row[ctxMenu.ci] : null
})
function openCtxMenu(e, si, ri, ci) {
  selectCell(si, ri, ci)
  const wrap = e.currentTarget.closest('.ed-wrap')
  const rect = wrap ? wrap.getBoundingClientRect() : { left: 0, top: 0 }
  ctxMenu.x = Math.min(e.clientX - rect.left, 620)
  ctxMenu.y = Math.min(e.clientY - rect.top, 360)
  ctxMenu.si = si; ctxMenu.ri = ri; ctxMenu.ci = ci
  ctxMenu.show = true
}
function closeCtxMenu() { ctxMenu.show = false }
// ---- 合并/拆分单元格（横向合并：并入右侧相邻单元格，宽度累加） ----
const canMergeRight = computed(() => {
  const { si, ri, ci } = ctxMenu
  const row = layout.value.sections[si]?.rows?.[ri]
  if (!row || ci >= row.length - 1) return false
  const cur = row[ci], nxt = row[ci + 1]
  if (cur.detailTable || nxt.detailTable) return false
  return (cur.span + nxt.span) <= 24
})
function ctxAction(action) {
  const { si, ri, ci } = ctxMenu
  const sec = layout.value.sections[si]
  const row = sec && sec.rows[ri]
  const cell = row && row[ci]
  if (!cell) { ctxMenu.show = false; return }
  if (action !== 'mergeRight' && action !== 'splitCell') ctxMenu.show = false
  else ctxMenu.show = false
  pushUndo()
  if (action === 'mergeRight') {
    const nxt = row[ci + 1]
    if (!nxt) return
    cell.span = (cell.span || 12) + (nxt.span || 12)
    // 内容合并策略：本格为空则吸收右格内容，否则丢弃右格内容
    if (!cell.field && !cell.note && !cell.label) { cell.field = nxt.field; cell.note = nxt.note; cell.label = nxt.label }
    row.splice(ci + 1, 1)
  }
  else if (action === 'splitCell') {
    const span = cell.span || 12
    if (span <= 6 || cell.detailTable) return
    const half = span / 2
    cell.span = half
    row.splice(ci + 1, 0, { field: undefined, span: half })
    selectCell(si, ri, ci + 1)
  }
  else if (action === 'insertRight') { row.splice(ci + 1, 0, { field: undefined, span: 12 }); selectCell(si, ri, ci + 1) }
  else if (action === 'insertRowBelow') { sec.rows.splice(ri + 1, 0, [{ field: undefined, span: 12 }]); selectCell(si, ri + 1, 0) }
  else if (action === 'duplicate') { row.splice(ci + 1, 0, { ...cell }); selectCell(si, ri, ci + 1) }
  else if (action === 'toNote') { cell.note = ''; delete cell.field; cell.span = 24; cell.noteLabel = undefined }
  else if (action === 'editLabel') { cellEdit(si, ri, ci) }
  else if (action === 'del') { removeActiveCell() }
}
function cellEdit(si, ri, ci) {
  const row = layout.value.sections[si]?.rows?.[ri]
  const cell = row && row[ci]
  if (!cell) return
  selectCell(si, ri, ci)
  proxy.$prompt(cell.note ? '请输入说明文字' : '自定义标签（留空使用字段显示名）', cell.note ? '编辑说明行' : '自定义标签', {
    confirmButtonText: '确 定', cancelButtonText: '取 消',
    inputValue: cell.note || cell.label || ''
  }).then(({ value }) => {
    pushUndo()
    if (cell.note) cell.note = value || ''
    else cell.label = value || undefined
  }).catch(() => {})
}

// ---- 单元格样式 ----
const FONT_OPTIONS = [
  { l: '默认', v: undefined }, { l: '微软雅黑', v: 'Microsoft YaHei' }, { l: '宋体', v: 'SimSun' },
  { l: '黑体', v: 'SimHei' }, { l: '楷体', v: 'KaiTi' }, { l: '仿宋', v: 'FangSong' }, { l: '等线', v: 'DengXian' }
]
/** 单元格样式 → 内联样式对象（设计器与发起页共用同一规则） */
function cellStyle(cell) {
  if (!cell) return {}
  const s = {}
  if (cell.fontFamily) s.fontFamily = cell.fontFamily
  if (cell.fontSize) s.fontSize = cell.fontSize + 'px'
  if (cell.bold) s.fontWeight = '700'
  if (cell.italic) s.fontStyle = 'italic'
  if (cell.color) s.color = cell.color
  if (cell.bgColor) s.backgroundColor = cell.bgColor
  if (cell.borderColor) s.borderColor = cell.borderColor
  return s
}
function clearCellStyle() {
  const c = activeCell.value
  if (!c) return
  pushUndo()
  ;['fontFamily', 'fontSize', 'bold', 'italic', 'color', 'bgColor', 'border', 'borderColor'].forEach(k => { delete c[k] })
}

// ---- 键盘：Delete 删除选中单元格，Ctrl+Z 撤销 ----
function onLayoutKeydown(e) {
  if (!open.value || activeTab.value !== 'layout' || layoutPreview.value) return
  const tag = (e.target.tagName || '').toLowerCase()
  if (tag === 'input' || tag === 'textarea' || e.target.isContentEditable) return
  if (e.key === 'Delete' && sel.value) { pushUndo(); removeActiveCell(); e.preventDefault() }
  else if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'z' && !e.shiftKey) { if (canUndo.value) { undoLayout(); e.preventDefault() } }
  else if ((e.ctrlKey || e.metaKey) && (e.key.toLowerCase() === 'y' || (e.shiftKey && e.key.toLowerCase() === 'z'))) { if (canRedo.value) { redoLayout(); e.preventDefault() } }
}
window.addEventListener('keydown', onLayoutKeydown)
onBeforeUnmount(() => window.removeEventListener('keydown', onLayoutKeydown))
watch(() => ctxMenu.show, v => { if (!v) return; document.addEventListener('click', closeCtxMenu, { once: true }) })

// ---- 拖拽 ----
const dragField = ref(null)
const sel = ref(null) // {si, ri, ci}
const activeCell = computed(() => {
  const s = sel.value
  if (!s) return null
  const row = (layout.value.sections[s.si] || {}).rows?.[s.ri]
  return row ? (row[s.ci] || null) : null
})
function selectCell(si, ri, ci) { sel.value = { si, ri, ci } }
function isCellActive(si, ri, ci) { const s = sel.value; return !!s && s.si === si && s.ri === ri && s.ci === ci }
function removeActiveCell() {
  const s = sel.value
  if (!s) return
  const row = layout.value.sections[s.si]?.rows?.[s.ri]
  if (row) row.splice(s.ci, 1)
  sel.value = null
}
function onPoolDragStart(e, field) {
  dragField.value = field
  if (e.dataTransfer) e.dataTransfer.setData('text/plain', 'field:' + field)
}
function onCellDragStart(e, si, ri, ci) {
  if (e.dataTransfer) e.dataTransfer.setData('text/plain', 'cell:' + si + ':' + ri + ':' + ci)
}
/** 拖入单元格：字段 → 插到该单元格后；单元格 → 换位 */
function onDropToCell(e, si, ri, ci) {
  const data = e.dataTransfer ? e.dataTransfer.getData('text/plain') || '' : ''
  if (data.startsWith('cell:')) {
    const [x, xsi, xri, xci] = data.split(':')
    if (+xsi === si && +xri === ri && +xci === ci) return
    const srcRow = layout.value.sections[+xsi]?.rows?.[+xri]
    if (!srcRow) return
    const [cell] = srcRow.splice(+xci, 1)
    const dstRow = layout.value.sections[si].rows[ri]
    dstRow.splice(ci > srcRow.length ? ci : ci, 0, cell)
    return
  }
  const field = dragField.value || (data.startsWith('field:') ? data.slice(6) : null)
  if (!field) return
  const sec = layout.value.sections[si]
  if (!sec) { appendFieldToLastRow(field); dragField.value = null; return }
  if (!sec.rows.length) sec.rows.push([])
  const row = sec.rows[Math.min(ri, sec.rows.length - 1)]
  const usedSpan = row.reduce((s, c) => s + (c.span || 12), 0)
  row.splice(Math.min(ci + 1, row.length), 0, { field, span: usedSpan + 12 > 24 ? 24 : 12 })
  dragField.value = null
}
/** 拖入行空白：追加到该行末尾 */
function onDropToRow(e, si, ri) {
  const data = e.dataTransfer ? e.dataTransfer.getData('text/plain') || '' : ''
  if (data.startsWith('cell:')) { onDropToCell(e, si, ri, 999); return }
  const field = dragField.value || (data.startsWith('field:') ? data.slice(6) : null)
  if (!field) return
  onDropToCell(e, si, ri, 999)
}
function onDropToSection(e, si) {
  const data = e.dataTransfer ? e.dataTransfer.getData('text/plain') || '' : ''
  const field = dragField.value || (data.startsWith('field:') ? data.slice(6) : null)
  if (!field) return
  const sec = layout.value.sections[si]
  if (!sec) return
  sec.rows.push([{ field, span: 12 }])
  dragField.value = null
}
function onDropToEnd(e) {
  const data = e.dataTransfer ? e.dataTransfer.getData('text/plain') || '' : ''
  const field = dragField.value || (data.startsWith('field:') ? data.slice(6) : null)
  if (!field) return
  layout.value.sections.push({ title: '', rows: [[{ field, span: 12 }]] })
  dragField.value = null
}

/** 自动布局：顶部先铺「流程标题 / 流程编号 / 紧急程度」，再按两栏排业务字段，明细表块放最后 */
function autoLayout() {
  const secs = []
  // 顶部固定字段：放在所有分组前面（流程标题整行，流程编号与紧急程度并排）
  const topFields = ['title', 'processNo', 'urgency'].map(k => mainFields.value.find(f => f.field === k)).filter(Boolean)
  if (topFields.length) {
    const rows = []
    let topRow = []
    for (const f of topFields) {
      topRow.push({ field: f.field, span: f.field === 'title' ? 24 : 12 })
      if (f.field === 'title' || topRow.length === 2) { rows.push(topRow); topRow = [] }
    }
    if (topRow.length) rows.push(topRow)
    secs.push({ title: '', rows })
  }
  const basic = { title: '基本信息', rows: [] }
  let row = []
  // 系统字段已在顶部分组铺排，其余业务字段两栏排列
  for (const f of mainFields.value.filter(f => !isFlowSysField(f.field))) {
    row.push({ field: f.field, span: 12 })
    if (row.length === 2) { basic.rows.push(row); row = [] }
  }
  if (row.length) basic.rows.push(row)
  if (basic.rows.length) secs.push(basic)
  // 明细表整行占位：明细字段由明细表块承载，不再拆成普通字段
  for (const dt of detailTables.value) secs.push({ title: '', rows: [[{ detailTable: dt, detailSum: [], span: 24 }]] })
  layout.value = { sections: secs }
  proxy.$modal.msgSuccess('已生成布局：顶部为流程标题/流程编号/紧急程度，业务字段两栏，明细表在末尾')
}

/** 预览：含未布局字段回退区与明细表块（与发起页渲染口径一致） */
const previewSections = computed(() => {
  const detailKeys = new Set(fields.value.filter(f => f.table && f.table !== 'main').map(f => f.field))
  // 明细表字段只在明细表块里展示，不能当普通字段渲染
  const list = layout.value.sections.map(sec => ({
    title: sec.title,
    cells: sec.rows.flat().filter(c => c && ((c.field && !detailKeys.has(c.field)) || c.note || c.detailTable)).map(c => ({ ...c }))
  }))
  // 未布局字段回退区：仅主表业务字段（明细字段由明细表块承载，系统字段需主动放置）
  const rest = unplacedFields.value.filter(f => (!f.table || f.table === 'main') && !isFlowSysField(f.field))
  if (rest.length) list.push({ title: '其他信息', cells: rest.map(f => ({ field: f.field, span: 12 })) })
  // 布局中未出现的明细表：追加明细表块，避免明细字段缺失或被错当普通字段
  const placedDt = new Set(layout.value.sections.flatMap(s => s.rows.flat()).filter(c => c && c.detailTable).map(c => c.detailTable))
  for (const dt of detailTables.value) {
    if (!placedDt.has(dt)) list.push({ title: '', cells: [{ detailTable: dt, detailSum: [], span: 24 }] })
  }
  return list
})

/** 单元格合法宽度：标准值(6/8/12/24)直接放行，合并宽度(6<x<24)放行，其余归一为默认 */
function cellSpan(c) {
  const s = Number(c.span)
  if ([6, 8, 12, 24].includes(s)) return s
  if (s > 6 && s < 24) return s
  return c.note ? 24 : 12
}

function normalizeLayout(json) {
  const p = parseLayout(json)
  const sections = p.sections.map(s => ({
    title: s.title || '',
    collapsed: !!s.collapsed,
    rows: (Array.isArray(s.rows) ? s.rows : [])
      .map(r => (Array.isArray(r) ? r : []).filter(c => c && typeof c === 'object' && (c.field || c.note || c.detailTable)).map(c => {
        // 明细表块：整行占位，仅保留明细表 key 与合计字段配置
        if (c.detailTable) {
          return { detailTable: c.detailTable, detailSum: Array.isArray(c.detailSum) ? c.detailSum.filter(x => detailTableFields(c.detailTable).some(f => f.field === x)) : [], span: 24 }
        }
        const n = { field: c.note ? undefined : c.field, note: c.note || undefined, label: c.label || undefined, noteLabel: c.noteLabel || undefined, span: cellSpan(c) }
        for (const k of ['fontFamily', 'fontSize', 'bold', 'italic', 'color', 'bgColor', 'border', 'borderColor']) if (c[k] !== undefined && c[k] !== null && c[k] !== '') n[k] = c[k]
        return n
      }))
      .filter(r => r.length)
  }))
  return { mode: p.grid ? 'grid' : 'section', sections, grid: p.grid }
}

/** 确保 Excel 网格模式：无网格时按旧布局/字段一键初始化（旧布局保留不丢） */
function ensureGridMode() {
  if (!layout.value.grid) {
    layout.value.grid = (layout.value.sections && layout.value.sections.length)
      ? sectionsToGrid(layout.value.sections)
      : fieldsToGrid(mainFields.value)
    proxy.$modal.msgSuccess('已初始化 Excel 网格，可继续拖拽布局与格式化，操作见右上"帮助"')
  }
  layout.value.mode = 'grid'
}

/** 顶部模式切换按钮：grid ↔ section 双向切换（互不销毁，双布局并存） */
function toggleLayoutMode() {
  if (layout.value.mode === 'grid') {
    layout.value.mode = 'section'
  } else {
    ensureGridMode()
  }
}


// "+" 添加明细表页签：新增后直接弹出添加字段
watch(activeTableTab, v => {
  if (v === '__add') {
    const used = new Set(['main', ...detailTables.value])
    let i = 1
    while (used.has('dt' + i)) i++
    const dt = 'dt' + i
    detailTables.value.push(dt)
    detailTables.value.sort()
    nextTick(() => { activeTableTab.value = dt; openAddField() })
  }
})

function submitForm(keepOpen) {
  if (!form.value.formName || !form.value.formKey) { proxy.$modal.msgWarning('请填写表单名称与表单Key'); return }
  if (!/^[a-z0-9][a-z0-9_]{0,39}$/.test(form.value.formKey)) { proxy.$modal.msgWarning('表单Key仅允许小写字母/数字开头的字母、数字、下划线'); return }
  for (const f of fields.value) {
    if (!f.label || !f.field) { proxy.$modal.msgWarning('存在未填写完整（显示名/字段名）的字段'); return }
    if (!f.sysField && !/^[a-z][a-z0-9_]{0,39}$/.test(f.field)) { proxy.$modal.msgWarning('字段名[' + f.field + ']不合法：小写字母开头的字母/数字/下划线'); return }
    if (f.dtype === 'text' && (!f.length || f.length < 1)) { proxy.$modal.msgWarning('字段[' + f.label + ']请填写文本长度'); return }
  }
  // 同一张表内数据库字段名不得重复（主表与明细表为独立物理表，跨表允许同名）
  const seen = {}
  for (const f of fields.value) {
    const key = (f.table || 'main') + '.' + f.field
    if (seen[key]) { proxy.$modal.msgWarning('字段名[' + f.field + ']在' + (f.table === 'main' || !f.table ? '主表' : '明细表 ' + f.table + ' ') + '中重复出现（' + seen[key] + ' / ' + f.label + '），请修改后再保存'); return }
    seen[key] = f.label
  }
  const payload = {
    formId: form.value.formId, formKey: form.value.formKey, formName: form.value.formName,
    category: form.value.category || undefined,
    formDesc: form.value.formDesc || undefined,
    processKey: form.value.processKey || undefined,
    fieldsJson: JSON.stringify(fields.value.map(({ rowKey, ...rest }) => rest)),
    layoutJson: serializeLayout({ mode: layout.value.mode, sections: layout.value.sections.map(s => ({ title: s.title, rows: s.rows })), grid: layout.value.grid }),
    extJson: extJson.value || undefined
  }
  if (form.value.formId) {
    updateForm(payload).then(() => {
      proxy.$modal.msgSuccess('保存成功')
      if (!keepOpen) open.value = false
      getList()
    })
  } else {
    addForm(payload).then(() => {
      proxy.$modal.msgSuccess('新增成功')
      if (!keepOpen) open.value = false
      getList()
    })
  }
}

function handleCreateTable(row) {
  proxy.$modal.confirm('将按当前字段定义生成数据表 ' + 'flow_data_' + row.formKey + '（明细表自动追加 _dt1/_dt2…，已存在的表仅补齐缺失列，并把变窄的文本列放宽，如签字意见 2000→4000）。确认执行？')
    .then(() => createTable(row.formId))
    .then(res => { proxy.$modal.msgSuccess('数据表已就绪：' + res.data); getList() })
    .catch(e => { if (e !== 'cancel' && e !== 'close') proxy.$modal.msgError('生成数据表失败：' + (e?.message || e)) })
}

function handleDelete(row) {
  if (row.systemFlow) {
    proxy.$modal.msgWarning('表单「' + row.formName + '」属于系统流程，已与考勤/车辆/印章等业务模块关联，不允许删除，只能新增或修改字段')
    return
  }
  proxy.$modal.confirm('确认删除表单"' + row.formName + '"？已产生业务数据（表单数据或流程实例）的表单不允许删除；其数据表不会被删除').then(() => delForm(row.formId)).then(() => {
    proxy.$modal.msgSuccess('删除成功'); getList()
  }).catch(e => { if (e !== 'cancel' && e !== 'close') proxy.$modal.msgError('删除失败：' + (e?.message || e)) })
}

getList()
onActivated(() => { getList() })
</script>

<style lang="scss" scoped>
@use '../model/flow-model.scss';

.basic-form { padding: 8px 12px 0; }
.field-tab-bar { margin: 0 12px; }
.field-tab-bar .tab-tbl { font-size: 12px; color: var(--ink-500, #64748b); }
.field-tab-bar .tab-add { font-weight: 700; color: var(--brand-600, #4f46e5); }
.field-toolbar { display: flex; align-items: center; gap: 8px; margin: 10px 12px; }
.field-tip { font-size: 12px; color: var(--ink-500, #94a3b8); margin-left: 8px; }
/* 字段默认值单元格：摘要过长省略，完整内容看悬浮提示 */
.dft-cell { max-width: 138px; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; display: inline-block; vertical-align: middle; }
.field-table { margin: 0 12px 8px; }
/* 字段分页：贴右、紧挨表格，别把表格挤小 */
.field-pager { padding: 0 12px 4px; }
/* 字段列表拖动排序：手柄样式 + 拖拽占位高亮 */
.field-table .drag-handle { cursor: move; color: var(--ink-400, #94a3b8); font-size: 14px; user-select: none; }
.field-table .drag-handle:hover { color: var(--brand-600, #4f46e5); }
.field-table .drag-ghost { opacity: 0.6; background: var(--brand-50, #eef2ff); }
.form-tip { font-size: 12px; color: var(--ink-500, #94a3b8); line-height: 1.4; margin-top: 4px; }
.copy-field { display: flex; gap: 8px; width: 100%; }
.copy-field .el-input { flex: 1; }
.copy-clear { cursor: pointer; color: var(--ink-400, #94a3b8); }
.copy-clear:hover { color: var(--red-500, #ef4444); }
.copy-picker-bar { display: flex; gap: 8px; margin-bottom: 10px; }
.copy-table { width: 100%; }
.batch-toolbar { display: flex; align-items: center; gap: 8px; margin: 0 12px 10px; }
.tbl-name-row { line-height: 28px; }

/* ===== 明细表块（按 Excel 式表单设计） ===== */
.ed-cell.is-detail { background: #f8fafc; }
.ed-detail-mini { display: block; width: 100%; font-size: 11px; }
.ed-detail-head { display: flex; background: #fef3c7; border: 1px solid #fcd34d; border-radius: 3px 3px 0 0; }
.ed-detail-th { flex: 1; padding: 3px 6px; color: #92400e; font-weight: 600; border-right: 1px solid #fde68a; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
.ed-detail-th:last-child { border-right: none; }
.ed-detail-tr { display: flex; border: 1px solid #e2e8f0; border-top: none; background: #fff; }
.ed-detail-td { flex: 1; min-height: 16px; padding: 2px 6px; border-right: 1px dashed #eef2f7; text-align: center; color: #334155; }
.ed-detail-td:last-child { border-right: none; }
.ed-detail-sum { background: #f8fafc; color: #7c3aed; font-weight: 600; }
/* 预览态明细表 */
.pv-detail { border: 1px solid #e2e8f0; border-radius: 6px; overflow: hidden; margin: 2px 0 8px; }
.pv-detail-title { font-size: 13px; font-weight: 600; color: #0f172a; background: #f8fafc; padding: 5px 10px; border-bottom: 1px solid #e2e8f0; }
.pv-detail-table { width: 100%; border-collapse: collapse; font-size: 12px; }
.pv-detail-table th { background: #fef3c7; color: #92400e; padding: 5px 8px; border: 1px solid #fde68a; font-weight: 600; }
.pv-detail-table td { border: 1px solid #eef2f7; padding: 5px 8px; height: 22px; text-align: center; color: #94a3b8; }
.pv-detail-sum td { background: #f8fafc; color: #7c3aed; font-weight: 600; }

/* ===== 页面设计（类Excel布局设计器） ===== */
.ed-wrap { display: flex; gap: 12px; margin: 0 12px 10px; align-items: flex-start; position: relative; }
.ed-main { flex: 1; min-width: 0; }
.ed-toolbar { display: flex; align-items: center; gap: 8px; margin-bottom: 10px; flex-wrap: wrap; }
.ed-canvas { max-height: 470px; overflow: auto; display: flex; flex-direction: column; gap: 10px; padding-right: 2px; }
/* 简易模式顶部流程名称：与发起页表单标题一致 */
.ed-form-title { text-align: center; font-size: 16px; font-weight: 700; color: #0f172a; padding: 6px 0; }
.ed-ruler { display: flex; border: 1px solid #e2e8f0; border-radius: 6px 6px 0 0; background: #f1f5f9; overflow: hidden; }
.ed-ruler-corner { width: 42px; flex: none; border-right: 1px solid #e2e8f0; }
.ed-ruler-label { width: 110px; flex: none; }
.ed-ruler-col { flex: 1; text-align: center; font-size: 11px; color: #64748b; padding: 3px 0; border-right: 1px dashed #dbe3ec; font-family: Consolas, monospace; }
.ed-ruler-col:last-child { border-right: none; }
.ed-empty { text-align: center; color: var(--ink-400, #94a3b8); font-size: 13px; padding: 40px 0; border: 1px dashed #cbd5e1; border-radius: 8px; }
.ed-section { border: 1px solid #e2e8f0; border-radius: 8px; background: #fff; }
.ed-sec-bar { display: flex; align-items: center; gap: 8px; background: #f8fafc; border-bottom: 1px solid #e2e8f0; padding: 5px 8px; border-radius: 8px 8px 0 0; }
.ed-sec-title { flex: 1; border: 1px dashed transparent; background: transparent; font-size: 13px; font-weight: 600; color: #0f172a; padding: 3px 6px; border-radius: 4px; outline: none; min-width: 0; }
.ed-sec-title:hover { border-color: #cbd5e1; background: #fff; }
.ed-sec-title:focus { border-color: var(--brand-600, #4f46e5); background: #fff; }
.ed-sec-ops { display: flex; align-items: center; gap: 0; flex: none; }
.ed-row { display: flex; align-items: stretch; border-bottom: 1px dashed #eef2f7; }
.ed-row:last-of-type { border-bottom: none; }
.ed-row-cells { flex: 1; display: flex; min-width: 0; padding: 6px 0 6px 8px; gap: 0; }
.ed-cell { box-sizing: border-box; border: 1px solid #dbe3ec; border-left: none; background: #fbfcfe; cursor: grab; position: relative; display: flex; min-width: 0; }
.ed-cell:first-child { border-left: 1px solid #dbe3ec; }
.ed-cell:hover { border-color: #94a3b8; }
.ed-cell.is-active { border: 1px solid var(--brand-600, #4f46e5); box-shadow: 0 0 0 2px rgba(79, 70, 229, .12); z-index: 1; }
.ed-cell.is-note { background: #fffbeb; border-color: #fcd34d; }
.ed-cell-label { width: 96px; flex: none; font-size: 12px; color: #475569; background: #f1f5f9; border-right: 1px solid #dbe3ec; padding: 8px 6px; display: flex; align-items: center; gap: 4px; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
.ed-cell.is-note .ed-cell-label { background: #fef3c7; }
.ed-cell-ctrl { flex: 1; font-size: 12px; color: #94a3b8; padding: 8px 8px; display: flex; align-items: center; gap: 6px; min-width: 0; background-image: repeating-linear-gradient(to right, transparent 0, transparent calc(25% - 1px), #eef2f7 calc(25% - 1px), #eef2f7 25%); }
.ed-cell-placeholder { color: #cbd5e1; }
.ed-note-text { color: #b45309; font-size: 12px; }
.ed-ctrl-demo { width: 40%; height: 14px; border: 1px solid #dbe3ec; border-radius: 3px; background: #fff; flex: none; }
.ed-row-ops { width: 34px; flex: none; display: flex; flex-direction: column; justify-content: center; align-items: center; gap: 0; opacity: .25; transition: opacity .15s; }
.ed-row:hover .ed-row-ops { opacity: 1; }
.ed-sec-empty { font-size: 12px; color: var(--ink-400, #94a3b8); text-align: center; padding: 10px 0; }
.ed-drop-last { border: 1px dashed #cbd5e1; border-radius: 8px; text-align: center; font-size: 12px; color: #94a3b8; padding: 10px 0; margin-top: 2px; }
.ed-drop-last:hover { border-color: var(--brand-600, #4f46e5); color: var(--brand-600, #4f46e5); }
.ed-side { width: 230px; flex: none; border: 1px solid #e2e8f0; border-radius: 8px; background: #fff; max-height: 500px; overflow: auto; }
.ed-side-title { display: flex; align-items: center; gap: 6px; font-size: 13px; font-weight: 600; color: #0f172a; padding: 8px 10px; border-bottom: 1px solid #f1f5f9; position: sticky; top: 0; background: #fff; }
.ed-pool { padding: 8px; display: flex; flex-direction: column; gap: 6px; }
.ed-pool-item { display: flex; align-items: center; gap: 6px; border: 1px solid #e2e8f0; border-radius: 6px; padding: 6px 8px; cursor: grab; font-size: 12px; background: #fafbfc; }
.ed-pool-item:hover { border-color: var(--brand-600, #4f46e5); color: var(--brand-600, #4f46e5); }
.ed-pool-item .pi-label { flex: 1; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
.ed-pool-item em { font-style: normal; color: #94a3b8; font-size: 11px; }
.ed-pool-empty { font-size: 12px; color: #94a3b8; text-align: center; padding: 8px 0; }
.ed-props { padding: 10px; display: flex; flex-direction: column; gap: 10px; }
.ed-prop label { display: block; font-size: 12px; color: #64748b; margin-bottom: 4px; }
.ed-props-empty { font-size: 12px; color: #94a3b8; text-align: center; padding: 14px 8px; }
.ed-cell.cell-b-none { border-color: transparent !important; }
.ed-cell.cell-b-none .ed-cell-label { border-right-color: transparent; background: transparent; }
.ed-cell.cell-b-all { outline: 1px solid #94a3b8; outline-offset: -1px; }
.ed-cell.cell-b-bottom { border-bottom-width: 2px; }
.ed-props .ed-prop-row { display: flex; align-items: center; gap: 6px; flex-wrap: wrap; }
.ed-color-item { display: flex; align-items: center; gap: 4px; font-size: 12px; color: #64748b; }
.ed-ctx-sep { height: 1px; background: #f1f5f9; margin: 4px 8px; }
.ed-merge-badge { margin-left: auto; font-size: 10px; color: #7c3aed; background: #f5f3ff; border: 1px solid #ddd6fe; border-radius: 4px; padding: 0 4px; flex: none; }
.ed-cell-label { justify-content: flex-start; gap: 4px; }
.ed-ctxmenu { position: absolute; z-index: 30; background: #fff; border: 1px solid #e2e8f0; border-radius: 8px; box-shadow: 0 8px 24px rgba(15, 23, 42, .12); padding: 4px; min-width: 148px; }
.ed-ctx-item { font-size: 13px; color: #334155; padding: 7px 12px; border-radius: 6px; cursor: pointer; }
.ed-ctx-item:hover { background: #f1f5f9; }
.ed-ctx-item.danger { color: #ef4444; }
.ed-ctx-item.danger:hover { background: #fef2f2; }
/* 预览态不显示默认背景框，只保留内容（用户设置的边框由 pv-b-* 条件类渲染） */
.layout-preview { margin: 0; padding: 14px 16px; max-height: 470px; overflow: auto; }
/* 预览顶部流程名称：与发起页表单标题一致 */
.pv-form-title { text-align: center; font-size: 16px; font-weight: 700; color: #0f172a; margin: 2px 0 12px; }
.pv-section-title { font-size: 14px; font-weight: 600; color: #0f172a; border-left: 3px solid var(--brand-600, #4f46e5); padding-left: 8px; margin: 6px 0 10px; }
.pv-row { margin-bottom: 4px; }
/* 预览态不显示默认线框，只显示用户设置的边框（pv-b-all / pv-b-bottom 由 c.border 条件类控制） */
.pv-item { display: flex; align-items: flex-start; padding: 6px 4px; min-height: 34px; }
.pv-label { width: 120px; flex: none; font-size: 13px; color: var(--ink-500, #64748b); }
.pv-value { flex: 1; font-size: 13px; color: #cbd5e1; }
.pv-note { background: #fffbeb; border: 1px dashed #fcd34d; border-radius: 6px; color: #b45309; font-size: 12px; padding: 6px 10px; margin: 2px 0 6px; }
.pv-b-all { border: 1px solid #94a3b8; border-radius: 4px; padding: 4px; }
.pv-b-bottom { border-bottom: 2px solid #94a3b8; }
.layout-mode-bar { display: flex; align-items: center; gap: 10px; margin: 0 12px 8px; }
/* 设计弹窗顶部操作区（保存 / 关闭）——放在蓝底标题条右侧，两个按钮同一样式 */
.rd-detail-header-title { min-width: 0; overflow: hidden; text-overflow: ellipsis; }
.rd-design-actions {
  margin-left: auto; margin-right: 8px; flex: none;
  display: flex; align-items: center; gap: 8px;
}
.rd-design-actions :deep(.el-button) { height: 32px; font-size: 13px; font-weight: 600; padding: 0 14px; }
.rd-head-btn { background: #fff; border-color: #fff; color: #1d4ed8; }
.rd-head-btn:hover, .rd-head-btn:focus { background: #eff6ff; border-color: #eff6ff; color: #1d4ed8; }
/* 从列表「页面设计」进入时只看设计器：隐藏「基本信息 / 编辑字段」页签头 */
.form-design-tabs.is-layout-only :deep(.el-tabs__header) { display: none; }
.form-design-tabs.is-layout-only :deep(.el-tabs__content) { padding-top: 0; }
/* 全屏设计（设计 / 页面设计）：基本信息列限制宽度，其它布局区随视口撑高，避免大片留白 */
.form-design-tabs.is-design-full .basic-form { max-width: 900px; }
.form-design-tabs.is-design-full .ed-canvas,
.form-design-tabs.is-design-full .ed-side,
.form-design-tabs.is-design-full .layout-preview { max-height: calc(100vh - 260px); }
</style>
