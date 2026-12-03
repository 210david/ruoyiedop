<template>
  <div class="app-container mk-list-page recycle-page">
    <!-- ===== 回收站主体（业务数据 + 流程实例共用左树） ===== -->
    <div class="surface list-surface">
      <div class="status-tabs">
        <div class="tabs-track">
          <button class="status-tab tab-all" :class="{ 'is-active': activeModule === 'all' }" @click="handleModuleClick('all')">
            <span class="dot"></span><span>全部模块</span><span class="count">{{ totalDeleted }}</span>
          </button>
          <button
            v-for="m in moduleList"
            :key="m.module"
            class="status-tab tab-module"
            :class="{ 'is-active': activeModule === m.module }"
            @click="handleModuleClick(m.module)"
          >
            <span class="dot"></span><span>{{ m.moduleLabel }}</span>
            <span class="count">{{ m.deletedCount }}</span>
            <span class="tbl-count">{{ m.tableCount }}张表</span>
          </button>
        </div>
      </div>

      <!-- ===== 主体：左树 + 右列表 ===== -->
      <div class="main-body table-layout">
        <!-- 左侧：数据表树（可收起） -->
        <div class="surface tree-panel" v-show="!asideCollapsed">
          <div class="tree-head">
            <div class="tree-title"><span class="glyph"></span> 数据表分类</div>
            <div class="tree-head-actions">
              <el-tooltip content="展开/折叠" placement="top"><el-icon class="tree-act" @click="toggleTreeExpand"><Sort /></el-icon></el-tooltip>
              <el-tooltip content="收起栏目" placement="top"><el-icon class="tree-act" @click="asideCollapsed = true"><Fold /></el-icon></el-tooltip>
            </div>
          </div>
          <div class="tree-search">
            <el-input v-model="treeFilterName" placeholder="搜索表名" clearable>
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
          <div class="tree-body" v-loading="overviewLoading">
            <el-tree
              ref="treeRef"
              :data="treeData"
              node-key="table"
              :props="{ label: 'label', children: 'children' }"
              :default-expanded-keys="defaultExpandedKeys"
              :expand-on-click-node="false"
              :filter-node-method="filterTreeNode"
              highlight-current
              @node-click="handleTreeNodeClick">
              <template #default="{ data }">
                <span class="tree-node">
                  <span class="tree-icon module" v-if="data.isModule"><el-icon><Folder /></el-icon></span>
                  <span class="tree-icon table" v-else><el-icon><Document /></el-icon></span>
                  <span class="tree-node-name">{{ data.label }}</span>
                  <span v-if="!data.isModule" class="cat-mini" :class="'cm-' + (data.category || 'general')">{{ catShortMap[data.category] || '一般' }}</span>
                  <span v-if="!data.isModule && data.deletedCount > 0" class="badge red"><span class="dot"></span>{{ data.deletedCount }}</span>
                  <span v-else-if="data.isModule && data.deletedCount > 0" class="tree-count">{{ data.deletedCount }}</span>
                </span>
              </template>
            </el-tree>
            <el-empty v-if="!overviewLoading && treeData.length === 0" description="无匹配数据表" :image-size="60" />
          </div>
        </div>

        <!-- 收起后的悬浮按钮 -->
        <button v-if="asideCollapsed" type="button" class="tree-toggle btn-soft is-outline" @click="asideCollapsed = false">
          <el-icon><Expand /></el-icon> 数据表分类
        </button>

        <!-- 右侧：回收站数据（业务数据表） -->
        <div class="list-panel" v-show="currentTable !== 'flow_recycle_bin'">
          <div class="list-head">
            <div class="list-title">
              <span class="glyph"></span>
              <span>{{ currentLabel || '请选择数据表' }}</span>
              <span class="table-mono" v-if="currentTable">{{ currentTable }}</span>
              <span v-if="currentTable" class="cat-tag" :class="'cat-' + currentCategory">{{ currentCategoryLabel }}</span>
              <el-tooltip v-if="currentTable && !currentRestorable" content="该表为一般数据，暂不支持恢复" placement="top">
                <span class="cat-lock"><el-icon><Lock /></el-icon>暂不支持恢复</span>
              </el-tooltip>
            </div>
            <div class="list-actions">
              <el-input
                v-model="keyword"
                placeholder="关键字搜索"
                clearable
                style="width: 180px"
                @keyup.enter="handleQuery"
                @clear="handleQuery"
              >
                <template #prefix><el-icon><Search /></el-icon></template>
              </el-input>
              <el-button icon="Refresh" @click="handleQuery">刷新</el-button>
              <el-tooltip :content="currentRestorable ? '' : '该表为一般数据，暂不支持恢复'" :disabled="currentRestorable" placement="top">
                <span>
                  <el-button
                    type="success"
                    plain
                    icon="RefreshLeft"
                    :disabled="multipleSelection.length === 0 || !currentRestorable"
                    v-hasPermi="['system:recycleBin:restore']"
                    @click="handleRestore()"
                  >批量恢复</el-button>
                </span>
              </el-tooltip>
              <el-button
                type="danger"
                plain
                icon="Delete"
                :disabled="multipleSelection.length === 0"
                v-hasPermi="['system:recycleBin:purge']"
                @click="handlePurge()"
              >批量彻底删除</el-button>
            </div>
          </div>

          <div class="list-tip">
            <el-icon><InfoFilled /></el-icon>
            <span>回收站汇总系统内软删除的业务数据；<b class="tip-core">仅「核心基础数据」「核心业务数据」支持恢复</b>，一般数据暂不支持恢复（仅可查询与彻底删除）；<b>彻底删除为物理删除，不可恢复</b>，请谨慎操作。</span>
          </div>

          <div class="table-wrap">
            <el-table
              ref="tableRef"
              v-loading="loading"
              :data="rows"
              border
              class="app-table"
              empty-text="该表回收站暂无数据"
              @selection-change="handleSelectionChange"
              @header-dragend="onHeaderDragEnd"
            >
              <el-table-column type="selection" width="45" align="center" />
              <el-table-column label="序号" type="index" :width="colWidth('序号', 70)" align="center" resizable :index="indexMethod" />
              <el-table-column label="ID" :prop="currentPk" :width="colWidth(currentPk, 70)" align="center" resizable show-overflow-tooltip>
                <template #default="scope"><span class="col-mono">{{ scope.row[currentPk] }}</span></template>
              </el-table-column>
              <el-table-column
                v-for="col in displayCols"
                :key="col"
                :prop="col"
                :label="colLabel(col)"
                :min-width="colWidth(col, 90)"
                resizable
                align="center"
                show-overflow-tooltip
              />
              <el-table-column label="删除人" prop="update_by" :min-width="colWidth('update_by', 90)" resizable align="center" show-overflow-tooltip>
                <template #default="scope">{{ scope.row.update_by || '-' }}</template>
              </el-table-column>
              <el-table-column label="删除时间" prop="update_time" :min-width="colWidth('update_time', 150)" align="center" resizable show-overflow-tooltip>
                <template #default="scope">
                  <span class="col-mono">{{ parseTime(scope.row.update_time) || '-' }}</span>
                </template>
              </el-table-column>
              <el-table-column label="操作" :width="colWidth('操作', 160)" align="center" fixed="right" resizable class-name="col-action">
                <template #default="scope">
                  <div class="action-btn-row">
                    <el-button link type="primary" icon="View" v-hasPermi="['system:recycleBin:query']" @click="handleDetail(scope.row)">详情</el-button>
                    <el-tooltip :content="currentRestorable ? '' : '一般数据暂不支持恢复'" :disabled="currentRestorable" placement="top">
                      <span>
                        <el-button link type="success" icon="RefreshLeft" :disabled="!currentRestorable" v-hasPermi="['system:recycleBin:restore']" @click="handleRestore([scope.row])">恢复</el-button>
                      </span>
                    </el-tooltip>
                    <el-button link type="danger" icon="Delete" v-hasPermi="['system:recycleBin:purge']" @click="handlePurge([scope.row])">彻底删除</el-button>
                  </div>
                </template>
              </el-table-column>
            </el-table>
          </div>

          <pagination
           
            v-model:limit="pageSize"
            v-model:page="pageNum"
            :total="total"
            @pagination="getList"
          />
        </div>

        <!-- 右侧：流程回收站列表（与业务列表共用左树布局） -->
        <div class="list-panel" v-show="currentTable === 'flow_recycle_bin'">
      <div class="list-head">
        <div class="list-title">
          <span class="glyph"></span>
          <span>流程回收站</span>
          <span class="cat-tag cat-coreBiz">流程监控删除的流程实例</span>
        </div>
        <div class="list-actions">
          <el-input
            v-model="flowKeyword"
            placeholder="标题/流程名/实例ID/发起人"
            clearable
            style="width: 220px"
            @keyup.enter="handleFlowQuery"
            @clear="handleFlowQuery"
          >
            <template #prefix><el-icon><Search /></el-icon></template>
          </el-input>
          <el-button icon="Refresh" @click="handleFlowQuery">刷新</el-button>
          <el-button
            type="success"
            plain
            icon="RefreshLeft"
            :disabled="flowSelection.length === 0"
            v-hasPermi="['system:recycleBin:restore']"
            @click="handleFlowRestore()"
          >批量恢复</el-button>
          <el-button
            type="danger"
            plain
            icon="Delete"
            :disabled="flowSelection.length === 0"
            v-hasPermi="['system:recycleBin:purge']"
            @click="handleFlowPurge()"
          >批量彻底删除</el-button>
        </div>
      </div>

      <div class="list-tip">
        <el-icon><InfoFilled /></el-icon>
        <span>流程监控中删除的流程实例会自动归档到此处（含审批记录、表单变量、审批意见）；<b class="tip-core">恢复</b>后流程重新回到历史记录中可查看；<b>彻底删除为物理删除，不可恢复</b>，请谨慎操作。</span>
      </div>

      <div class="table-wrap">
        <el-table
          ref="flowTableRef"
          v-loading="flowLoading"
          :data="flowRows"
          border
          class="app-table"
          empty-text="流程回收站暂无数据"
          @selection-change="flowSelection = $event"
          @header-dragend="onFlowHeaderDragEnd"
        >
          <el-table-column type="selection" width="45" align="center" />
          <el-table-column label="序号" type="index" :width="flowColWidth('序号', 70)" align="center" resizable :index="flowIndexMethod" />
          <el-table-column label="流程标题" prop="title" :min-width="flowColWidth('title', 180)" resizable show-overflow-tooltip />
          <el-table-column label="流程名称" prop="process_name" :min-width="flowColWidth('process_name', 130)" resizable show-overflow-tooltip />
          <el-table-column label="实例ID" prop="instance_id" :min-width="flowColWidth('instance_id', 120)" resizable align="center" show-overflow-tooltip>
            <template #default="scope"><span class="col-mono">{{ scope.row.instance_id }}</span></template>
          </el-table-column>
          <el-table-column label="发起人" prop="start_user_name" :min-width="flowColWidth('start_user_name', 90)" resizable align="center" show-overflow-tooltip>
            <template #default="scope">{{ scope.row.start_user_name || scope.row.start_user || '-' }}</template>
          </el-table-column>
          <el-table-column label="发起时间" prop="start_time" :min-width="flowColWidth('start_time', 150)" align="center" resizable show-overflow-tooltip>
            <template #default="scope"><span class="col-mono">{{ parseTime(scope.row.start_time) || '-' }}</span></template>
          </el-table-column>
          <el-table-column label="结束时间" prop="end_time" :min-width="flowColWidth('end_time', 150)" align="center" resizable show-overflow-tooltip>
            <template #default="scope"><span class="col-mono">{{ parseTime(scope.row.end_time) || '-' }}</span></template>
          </el-table-column>
          <el-table-column label="删除人" prop="deleted_by" :min-width="flowColWidth('deleted_by', 90)" resizable align="center" show-overflow-tooltip />
          <el-table-column label="删除时间" prop="deleted_time" :min-width="flowColWidth('deleted_time', 150)" align="center" resizable show-overflow-tooltip>
            <template #default="scope"><span class="col-mono">{{ parseTime(scope.row.deleted_time) || '-' }}</span></template>
          </el-table-column>
          <el-table-column label="操作" :width="flowColWidth('操作', 160)" align="center" fixed="right" resizable class-name="col-action">
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="primary" icon="View" v-hasPermi="['system:recycleBin:query']" @click="handleFlowDetail(scope.row)">详情</el-button>
                <el-button link type="success" icon="RefreshLeft" v-hasPermi="['system:recycleBin:restore']" @click="handleFlowRestore([scope.row])">恢复</el-button>
                <el-button link type="danger" icon="Delete" v-hasPermi="['system:recycleBin:purge']" @click="handleFlowPurge([scope.row])">彻底删除</el-button>
              </div>
            </template>
          </el-table-column>
        </el-table>
      </div>

      <pagination
        v-model:limit="flowPageSize"
        v-model:page="flowPageNum"
        :total="flowTotal"
        @pagination="getFlowList"
      />
        </div>
      </div>
    </div>

    <!-- 业务数据详情弹窗 -->
    <el-dialog v-model="detailOpen" width="780px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><el-icon><Document /></el-icon></div>
          <span class="rd-detail-header-title">回收站数据详情 - {{ currentLabel }}</span>
        </div>
      </template>
      <div class="rd-card">
        <div class="rd-card-body">
          <el-descriptions :column="2" border>
            <el-descriptions-item v-for="(val, key) in detailData" :key="key" :label="key" :class-name="'col-mono'">
              {{ formatDetailValue(val) }}
            </el-descriptions-item>
          </el-descriptions>
        </div>
      </div>
      <template #footer>
        <el-button @click="detailOpen = false">关 闭</el-button>
        <el-button v-if="currentRestorable" type="success" icon="RefreshLeft" v-hasPermi="['system:recycleBin:restore']" @click="handleRestore([detailRow]); detailOpen = false">恢复该记录</el-button>
      </template>
    </el-dialog>

    <!-- 流程回收站详情弹窗 -->
    <el-dialog v-model="flowDetailOpen" width="780px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><el-icon><Document /></el-icon></div>
          <span class="rd-detail-header-title">流程回收站详情</span>
        </div>
      </template>
      <div class="rd-card">
        <div class="rd-card-body">
          <el-descriptions :column="2" border>
            <el-descriptions-item label="流程标题">{{ flowDetailData.title || '-' }}</el-descriptions-item>
            <el-descriptions-item label="流程名称">{{ flowDetailData.process_name || '-' }}</el-descriptions-item>
            <el-descriptions-item label="流程实例ID"><span class="col-mono">{{ flowDetailData.instance_id || '-' }}</span></el-descriptions-item>
            <el-descriptions-item label="流程KEY"><span class="col-mono">{{ flowDetailData.process_key || '-' }}</span></el-descriptions-item>
            <el-descriptions-item label="业务单据ID"><span class="col-mono">{{ flowDetailData.business_key || '-' }}</span></el-descriptions-item>
            <el-descriptions-item label="发起人">{{ flowDetailData.start_user_name || flowDetailData.start_user || '-' }}</el-descriptions-item>
            <el-descriptions-item label="发起时间">{{ parseTime(flowDetailData.start_time) || '-' }}</el-descriptions-item>
            <el-descriptions-item label="结束时间">{{ parseTime(flowDetailData.end_time) || '-' }}</el-descriptions-item>
            <el-descriptions-item label="删除人">{{ flowDetailData.deleted_by || '-' }}</el-descriptions-item>
            <el-descriptions-item label="删除时间">{{ parseTime(flowDetailData.deleted_time) || '-' }}</el-descriptions-item>
          </el-descriptions>
          <el-divider content-position="left">快照归档摘要（恢复时回插的数据）</el-divider>
          <el-descriptions :column="3" border size="small">
            <el-descriptions-item v-for="(cnt, tbl) in flowDetailData.snapshotCounts || {}" :key="tbl" :label="tbl">
              {{ cnt }} 条
            </el-descriptions-item>
          </el-descriptions>
        </div>
      </div>
      <template #footer>
        <el-button @click="flowDetailOpen = false">关 闭</el-button>
        <el-button type="success" icon="RefreshLeft" v-hasPermi="['system:recycleBin:restore']" @click="handleFlowRestore([flowDetailRow]); flowDetailOpen = false">恢复该流程</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup name="RecycleBin">
import { nextTick } from 'vue'
import { getOverview, listRecycleRows, getRecycleDetail, restoreRows, purgeRows, listFlowRecycle, getFlowRecycleDetail, restoreFlow, purgeFlow } from '@/api/system/recycleBin'
import { useColumnResize } from '@/composables/useColumnResize'

const { proxy } = getCurrentInstance()
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('system_recycleBin_index')
// 流程实例表独立持久化列宽
const { colWidth: flowColWidth, onHeaderDragEnd: onFlowHeaderDragEnd, tableRef: flowTableRef, applySavedWidths: applyFlowSavedWidths } = useColumnResize('system_recycleBin_flow')

const overviewLoading = ref(false)
const overviewList = ref([])
const treeRef = ref(null)
const treeFilterName = ref('')

const activeModule = ref('all')
const asideCollapsed = ref(false)

const currentTable = ref('')
const currentLabel = ref('')
const currentPk = ref('id')
const displayCols = ref([])
const currentCategory = ref('general')
const currentCategoryLabel = ref('')
const currentRestorable = ref(true)

const loading = ref(false)
const rows = ref([])
const total = ref(0)
const pageNum = ref(1)
const pageSize = ref(10)
const keyword = ref('')
const multipleSelection = ref([])
const detailOpen = ref(false)
const detailData = ref({})
const detailRow = ref(null)

/** 模块汇总（含总删除数） */
const moduleList = computed(() => {
  const map = new Map()
  let total = 0
  for (const item of overviewList.value) {
    total += item.deletedCount
    if (!map.has(item.module)) {
      map.set(item.module, { module: item.module, moduleLabel: item.moduleLabel || item.module, deletedCount: 0, tableCount: 0 })
    }
    const m = map.get(item.module)
    m.deletedCount += item.deletedCount
    m.tableCount += 1
  }
  return Array.from(map.values()).sort((a, b) => b.deletedCount - a.deletedCount)
})

const totalDeleted = computed(() => overviewList.value.reduce((s, i) => s + i.deletedCount, 0))

/** 左侧树：模块 -> 数据表 两级，跟随顶部模块 Tab 过滤；末尾追加虚拟「流程」模块（流程回收站） */
const treeData = computed(() => {
  const groups = moduleList.value
    .filter(m => activeModule.value === 'all' || m.module === activeModule.value)
    .map(m => ({
      isModule: true,
      table: 'module:' + m.module,
      label: m.moduleLabel,
      deletedCount: m.deletedCount,
      tableCount: m.tableCount,
      children: overviewList.value
        .filter(i => i.module === m.module)
        .map(i => ({ isModule: false, table: i.table, label: i.label, deletedCount: i.deletedCount, module: i.module, category: i.category }))
    }))
  groups.push({
    isModule: true,
    table: 'module:flow',
    label: '流程',
    deletedCount: flowTotal.value,
    tableCount: 1,
    module: 'flow',
    children: [{ isModule: false, table: 'flow_recycle_bin', label: '流程实例', deletedCount: flowTotal.value, module: 'flow', category: 'coreBiz' }]
  })
  return groups
})

/** 默认展开键：空数组即默认全部收起 */
const defaultExpandedKeys = ref([])

watch(treeFilterName, val => {
  treeRef.value?.filter(val)
})
function filterTreeNode(value, data) {
  if (!value) return true
  const v = value.toLowerCase()
  if (data.isModule) {
    return (data.children || []).some(c =>
      (c.label || '').toLowerCase().includes(v) || (c.table || '').toLowerCase().includes(v)
    )
  }
  return (data.label || '').toLowerCase().includes(v) || (data.table || '').toLowerCase().includes(v)
}

/** 展开/折叠全部模块节点 */
function toggleTreeExpand() {
  const nodes = treeRef.value?.store?.nodesMap || {}
  const values = Object.values(nodes)
  const first = values[0]
  const expand = first ? !first.expanded : true
  values.forEach(n => { n.expanded = expand })
}

function handleTreeNodeClick(data) {
  if (!data.isModule) {
    selectTable(data)
  }
}

/** 加载概览，默认选中第一张有数据的表 */
function getOverviewList() {
  overviewLoading.value = true
  getOverview().then(res => {
    overviewList.value = res.data || []
    if (!currentTable.value) {
      const inModule = activeModule.value === 'all'
        ? overviewList.value
        : overviewList.value.filter(i => i.module === activeModule.value)
      const first = inModule.find(item => item.deletedCount > 0) || inModule[0]
      if (first) selectTable(first)
    }
  }).finally(() => {
    overviewLoading.value = false
  })
}

function selectTable(item) {
  currentTable.value = item.table
  currentLabel.value = item.label
  currentCategory.value = item.category || 'general'
  currentCategoryLabel.value = item.categoryLabel || catLabelOf(currentCategory.value)
  currentRestorable.value = item.restorable !== undefined ? !!item.restorable : currentCategory.value !== 'general'
  keyword.value = ''
  pageNum.value = 1
  if (item.table === 'flow_recycle_bin') {
    // 流程回收站：右侧显示流程实例归档列表
    flowKeyword.value = ''
    flowPageNum.value = 1
    getFlowList()
  } else {
    getList()
  }
}

function handleSelectTable(item) {
  selectTable(item)
}

function handleModuleClick(mod) {
  activeModule.value = mod
  const list = mod === 'all' ? overviewList.value : overviewList.value.filter(i => i.module === mod)
  const first = list.find(item => item.deletedCount > 0) || list[0]
  if (first) selectTable(first)
}

/** 展示列名转中文标签 */
const colLabelMap = {
  no: '编号', code: '编码', name: '名称', title: '标题',
  employee_no: '员工编号', employee_name: '员工姓名', dept_name: '部门', dept_id: '部门',
  work_order_no: '工单号', material_code: '物料编码', material_name: '物料名称',
  batch_no: '批次号', supplier_name: '供应商', supplier_code: '供应商编码',
  partner_name: '往来单位', partner_code: '往来单位编码',
  plan_name: '方案名称', item_name: '项目名称', item_code: '项目编码',
  social_security_number: '社保编号', house_fund_number: '公积金编号',
  social_security_no: '社保编号', house_fund_no: '公积金编号',
  contact_phone: '手机号', id_card_no: '身份证号', bank_account: '银行账号',
  customer_name: '客户名称', customer_no: '客户编号', contract_no: '合同编号',
  order_no: '单据号', receipt_no: '入库单号', outbound_no: '出库单号',
  start_time: '开始时间', end_time: '结束时间', effective_date: '生效日期',
  qty: '数量', level: '级别', rate: '税率', year: '年度', is_default: '默认',
  spec_model: '规格型号', unit: '单位', status: '状态'
}
function colLabel(col) {
  if (colLabelMap[col]) return colLabelMap[col]
  if (col.endsWith('_no')) return col.replace(/_no$/, '') + '编号'
  if (col.endsWith('_name')) return col.replace(/_name$/, '') + '名称'
  if (col.endsWith('_code')) return col.replace(/_code$/, '') + '编码'
  if (col.endsWith('_time')) return col.replace(/_time$/, '') + '时间'
  if (col.endsWith('_date')) return col.replace(/_date$/, '') + '日期'
  if (col.endsWith('_qty')) return col.replace(/_qty$/, '') + '数量'
  if (col.endsWith('_amount')) return col.replace(/_amount$/, '') + '金额'
  if (col.endsWith('_by')) return '操作人'
  return col
}

/** 查询回收站数据列表 */
function getList() {
  if (!currentTable.value) return
  loading.value = true
  listRecycleRows({
    tableName: currentTable.value,
    keyword: keyword.value,
    pageNum: pageNum.value,
    pageSize: pageSize.value
  }).then(res => {
    rows.value = res.data.rows || []
    total.value = res.data.total || 0
    currentPk.value = res.data.pk || 'id'
    displayCols.value = res.data.display || []
    if (res.data.category) {
      currentCategory.value = res.data.category
      currentCategoryLabel.value = res.data.categoryLabel || catLabelOf(res.data.category)
      currentRestorable.value = res.data.restorable !== undefined ? !!res.data.restorable : res.data.category !== 'general'
    }
    applySavedWidths()
  }).finally(() => {
    loading.value = false
  })
}

function handleQuery() {
  pageNum.value = 1
  getList()
}

function indexMethod(index) {
  return (pageNum.value - 1) * pageSize.value + index + 1
}

function handleSelectionChange(selection) {
  multipleSelection.value = selection
}

function idsOf(list) {
  return list.map(row => String(row[currentPk.value]))
}

/** 数据分类显示名 */
function catLabelOf(category) {
  return { coreBasic: '核心基础数据', coreBiz: '核心业务数据', general: '一般数据' }[category] || '一般数据'
}
/** 数据分类树节点短标签 */
const catShortMap = { coreBasic: '基础', coreBiz: '业务', general: '一般' }

/** 恢复（批量/单条） */
function handleRestore(target) {
  if (!currentRestorable.value) {
    proxy.$modal.msgWarning('该表为一般数据，暂不支持恢复，仅可查询与彻底删除')
    return
  }
  const list = target && Array.isArray(target) ? target : multipleSelection.value
  const ids = idsOf(list)
  proxy.$modal.confirm(`确认恢复选中的 ${ids.length} 条记录？恢复后数据回到原业务模块。`).then(() => {
    return restoreRows({ tableName: currentTable.value, ids })
  }).then(() => {
    proxy.$modal.msgSuccess(`已恢复 ${ids.length} 条记录`)
    getList()
    getOverviewList()
  }).catch(() => {})
}

/** 彻底删除（批量/单条），物理删除不可恢复 */
function handlePurge(target) {
  const list = target && Array.isArray(target) ? target : multipleSelection.value
  const ids = idsOf(list)
  proxy.$modal.confirm(`彻底删除选中的 ${ids.length} 条记录？该操作为物理删除，删除后不可恢复！`).then(() => {
    return purgeRows({ tableName: currentTable.value, ids })
  }).then(() => {
    proxy.$modal.msgSuccess(`已彻底删除 ${ids.length} 条记录`)
    getList()
    getOverviewList()
  }).catch(() => {})
}

/** 查看单条详情（全部列） */
function handleDetail(row) {
  detailRow.value = row
  getRecycleDetail({ tableName: currentTable.value, id: String(row[currentPk.value]) }).then(res => {
    detailData.value = res.data || {}
    detailOpen.value = true
  })
}

/** 详情值格式化 */
function formatDetailValue(val) {
  if (val === null || val === undefined || val === '') return '-'
  return String(val)
}

getOverviewList()
// 加载流程回收站数量（左侧树「流程 - 流程实例」角标）
listFlowRecycle({ pageNum: 1, pageSize: 1 }).then(res => {
  flowTotal.value = (res.data && res.data.total) || 0
}).catch(() => {})

/** ===== 流程回收站 ===== */
const flowLoading = ref(false)
const flowRows = ref([])
const flowTotal = ref(0)
const flowPageNum = ref(1)
const flowPageSize = ref(10)
const flowKeyword = ref('')
const flowSelection = ref([])
const flowDetailOpen = ref(false)
const flowDetailData = ref({})
const flowDetailRow = ref(null)

function getFlowList() {
  flowLoading.value = true
  listFlowRecycle({
    keyword: flowKeyword.value,
    pageNum: flowPageNum.value,
    pageSize: flowPageSize.value
  }).then(res => {
    flowRows.value = (res.data && res.data.rows) || []
    flowTotal.value = (res.data && res.data.total) || 0
    nextTick(() => applyFlowSavedWidths())
  }).finally(() => {
    flowLoading.value = false
  })
}

function handleFlowQuery() {
  flowPageNum.value = 1
  getFlowList()
}

function flowIndexMethod(index) {
  return (flowPageNum.value - 1) * flowPageSize.value + index + 1
}

/** 恢复流程实例（批量/单条） */
function handleFlowRestore(target) {
  const list = target && Array.isArray(target) ? target : flowSelection.value
  const ids = list.map(row => row.recycle_id)
  proxy.$modal.confirm(`确认恢复选中的 ${ids.length} 条流程？恢复后流程将重新回到历史记录中（流程监控/详情可查）。`).then(() => {
    return restoreFlow(ids)
  }).then(() => {
    proxy.$modal.msgSuccess(`已恢复 ${ids.length} 条流程`)
    getFlowList()
  }).catch(e => {
    if (e !== 'cancel' && e !== 'close') proxy.$modal.msgError('恢复失败：' + (e?.message || e))
  })
}

/** 彻底删除流程快照（批量/单条），物理删除不可恢复 */
function handleFlowPurge(target) {
  const list = target && Array.isArray(target) ? target : flowSelection.value
  const ids = list.map(row => row.recycle_id)
  proxy.$modal.confirm(`彻底删除选中的 ${ids.length} 条流程归档？该操作为物理删除，删除后流程数据将永久丢失，不可恢复！`).then(() => {
    return purgeFlow(ids)
  }).then(() => {
    proxy.$modal.msgSuccess(`已彻底删除 ${ids.length} 条记录`)
    getFlowList()
  }).catch(e => {
    if (e !== 'cancel' && e !== 'close') proxy.$modal.msgError('删除失败：' + (e?.message || e))
  })
}

/** 查看流程归档详情（含快照摘要） */
function handleFlowDetail(row) {
  flowDetailRow.value = row
  getFlowRecycleDetail(row.recycle_id).then(res => {
    flowDetailData.value = res.data || {}
    flowDetailOpen.value = true
  })
}
</script>

<style scoped lang="scss">
.recycle-page {
  .status-tabs {
    padding-right: 12px;
  }
  .tab-module .tbl-count {
    font-size: 12px;
    color: var(--ink-400);
    font-weight: 400;
  }
  .main-body {
    display: flex;
    min-height: calc(100vh - 240px);
  }

  /* 左侧树面板（参照仓库管理页） */
  .table-layout { display: flex; gap: 8px; align-items: flex-start; }
  .tree-panel { flex: 0 0 260px; margin-bottom: 0; position: sticky; top: 10px; }
  .tree-head { display: flex; align-items: center; justify-content: space-between; padding: 12px 14px; border-bottom: 1px solid var(--ink-200); background: var(--ink-50); }
  .tree-title { display: flex; align-items: center; gap: 8px; font-size: 14px; font-weight: 600; color: var(--ink-700); }
  .tree-title .glyph { width: 4px; height: 14px; background: var(--brand-600); border-radius: 2px; }
  .tree-head-actions { display: flex; gap: 10px; }
  .tree-act { color: var(--ink-500); cursor: pointer; font-size: 16px; transition: color .15s; }
  .tree-act:hover { color: var(--brand-600); }
  .tree-search { padding: 10px 12px 6px; }
  .tree-body { padding: 4px 8px 10px; max-height: calc(100vh - 300px); overflow-y: auto; }
  .tree-body :deep(.el-tree) { background: transparent; }
  .tree-body :deep(.el-tree-node__content) { height: 32px; border-radius: 6px; }
  .tree-node { display: inline-flex; align-items: center; gap: 7px; overflow: hidden; flex: 1; }
  .tree-icon { display: inline-flex; align-items: center; justify-content: center; width: 22px; height: 22px; border-radius: 6px; flex-shrink: 0; font-size: 14px; }
  .tree-icon.module { background: var(--brand-50); color: var(--brand-600); border: 1px solid var(--brand-200); }
  .tree-icon.table { background: var(--ink-100); color: var(--ink-500); border: 1px solid var(--ink-200); }
  .tree-node-name { flex: 1; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; font-size: 13px; color: var(--ink-700); }
  .tree-count { font-size: 12px; font-weight: 600; color: var(--red-700); background: var(--red-50); border-radius: 999px; padding: 1px 7px; }
  .tree-toggle { flex-shrink: 0; }

  /* 序号/ID 等窄列表头禁止换行竖排 */
  :deep(.el-table th .cell) { white-space: nowrap; }
  /* 收紧本页单元格内边距，窄列表头不截断 */
  :deep(.el-table th.el-table__cell) { padding: 10px 8px; }
  :deep(.el-table td.el-table__cell) { padding: 10px 8px; }
  :deep(.el-table .cell) { padding: 0 6px; }
  /* 操作列按钮保持一行 */
  /* 操作列：按钮自动换行（与其他业务列表一致，一行两个） */
  :deep(.el-table .col-action .cell) { display: block; }
  :deep(.el-table .col-action .action-btn-row) { flex-wrap: wrap; justify-content: center; row-gap: 2px; }
  :deep(.el-table .col-action .el-button) { margin: 0 3px; padding: 2px 2px; white-space: nowrap; }

  /* 右侧列表 */
  .list-panel {
    flex: 1;
    min-width: 0;
    display: flex;
    flex-direction: column;
  }
  .list-head {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 12px;
    padding: 12px 16px;
    border-bottom: 1px solid var(--ink-200);
    flex-wrap: wrap;
  }
  .list-title {
    display: flex;
    align-items: center;
    gap: 8px;
    font-size: 15px;
    font-weight: 600;
    color: var(--ink-900);
    .glyph {
      width: 4px;
      height: 14px;
      background: var(--brand-600);
      border-radius: 2px;
    }
    .table-mono {
      font-family: ui-monospace, "JetBrains Mono", Menlo, monospace;
      font-size: 12px;
      font-weight: 400;
      color: var(--ink-400);
      background: var(--ink-100);
      padding: 2px 8px;
      border-radius: 999px;
    }
    /* 数据分类标签：核心基础/核心业务/一般 */
    .cat-tag {
      font-size: 12px;
      font-weight: 600;
      padding: 2px 9px;
      border-radius: 999px;
      line-height: 1.4;
      &.cat-coreBasic { color: var(--brand-600); background: var(--brand-50); border: 1px solid var(--brand-200); }
      &.cat-coreBiz { color: var(--blue-600, #2563eb); background: rgba(37, 99, 235, .08); border: 1px solid rgba(37, 99, 235, .25); }
      &.cat-general { color: var(--ink-500); background: var(--ink-100); border: 1px solid var(--ink-200); }
    }
    .cat-lock {
      display: inline-flex;
      align-items: center;
      gap: 4px;
      font-size: 12px;
      font-weight: 400;
      color: var(--ink-400);
      .el-icon { font-size: 13px; }
    }
  }
  .list-actions {
    display: flex;
    align-items: center;
    gap: 8px;
    flex-wrap: wrap;
  }
  .list-tip {
    display: flex;
    align-items: center;
    gap: 6px;
    padding: 8px 16px;
    font-size: 13px;
    color: var(--ink-500);
    background: var(--ink-50);
    border-bottom: 1px solid var(--ink-100);
    .el-icon {
      color: var(--blue-500);
      font-size: 14px;
      flex-shrink: 0;
    }
    b {
      color: var(--red-700);
      font-weight: 600;
    }
    b.tip-core {
      color: var(--brand-600);
    }
  }

  /* 左侧树分类小标签 */
  .cat-mini {
    flex-shrink: 0;
    font-size: 11px;
    line-height: 1;
    padding: 2px 5px;
    border-radius: 4px;
    &.cm-coreBasic { color: var(--brand-600); background: var(--brand-50); }
    &.cm-coreBiz { color: var(--blue-600, #2563eb); background: rgba(37, 99, 235, .08); }
    &.cm-general { color: var(--ink-400); background: var(--ink-100); }
  }
}
</style>
