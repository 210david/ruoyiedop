<template>
  <div class="app-container pdm-craft-page">
    <!-- ===== Filter Card ===== -->
    <div class="surface filter-card" v-show="showSearch">
      <div class="filter-head">
        <div class="filter-title"><span class="glyph"></span> 工艺检索</div>
      </div>
      <div class="filter-bar">
        <div class="field"><div class="control">
            <el-input v-model="queryParams.productName" placeholder="产品名称" clearable @keyup.enter="getList">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field"><div class="control">
            <el-input v-model="queryParams.productCode" placeholder="产品编码" clearable @keyup.enter="getList">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field"><div class="control">
            <el-select v-model="queryParams.craftType" placeholder="工艺类型" clearable style="width: 100%">
              <el-option v-for="d in pdm_craft_type" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
      </div>
      <div class="filter-actions">
        <div class="filter-info">
          <el-icon><Filter /></el-icon> 支持回车快速搜索
        </div>
        <div class="filter-buttons">
          <el-button icon="RefreshLeft" @click="resetQuery">重置</el-button>
          <el-button type="primary" icon="Search" @click="handleQuery">搜索</el-button>
        </div>
      </div>
    </div>

    <!-- ===== Table Section ===== -->
    <div class="surface">
      <div class="toolbar">
        <div class="left">
          <el-button type="primary" plain icon="CopyDocument" :disabled="selected.length !== 1" @click="openCopy" v-hasPermi="['pdm:knowledge:copy']">复制为草稿</el-button>
          <el-button type="success" plain icon="Switch" :disabled="selected.length !== 2" @click="openCompare" v-hasPermi="['pdm:knowledge:query']">方案对比</el-button>
        </div>
        <div class="right">
          <el-tag type="info" effect="plain">知识库检索已发布工艺；可复制为新草稿，或选两份工艺进行方案对比</el-tag>
          <button type="button" class="tip-pill" @click="showStatusHelp = true"><el-icon><QuestionFilled /></el-icon><span>业务操作说明</span></button>
          <right-toolbar v-model:showSearch="showSearch" @queryTable="getList" />
        </div>
      </div>

      <div class="table-wrap">
        <el-table ref="tableRef" v-loading="loading" :data="craftList" border @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd" class="app-table">
          <el-table-column type="selection" width="55" align="center" />
          <el-table-column type="index" label="序号" :width="colWidth('序号', 85)" resizable align="center" />
          <el-table-column label="工艺编号" prop="craftNo" :width="colWidth('craftNo', 160)" resizable>
            <template #default="scope"><span class="col-mono">{{ scope.row.craftNo }}</span></template>
          </el-table-column>
          <el-table-column label="工艺名称" prop="craftName" :min-width="colWidth('craftName', 180)" resizable show-overflow-tooltip />
          <el-table-column label="工艺类型" prop="craftType" :width="colWidth('craftType', 100)" resizable align="center">
            <template #default="scope"><span class="badge" :class="scope.row.craftType === '1' ? 'blue' : 'amber'">{{ craftTypeLabel(scope.row.craftType) }}</span></template>
          </el-table-column>
          <el-table-column label="产品编码" prop="productCode" :width="colWidth('productCode', 140)" resizable>
            <template #default="scope"><span class="col-mono">{{ scope.row.productCode || '-' }}</span></template>
          </el-table-column>
          <el-table-column label="产品名称" prop="productName" :min-width="colWidth('productName', 150)" resizable show-overflow-tooltip />
          <el-table-column label="生效版本" prop="versionNo" :width="colWidth('versionNo', 90)" resizable align="center">
            <template #default="scope"><span class="badge green">{{ scope.row.versionNo || '-' }}</span></template>
          </el-table-column>
          <el-table-column label="发布时间" prop="publishTime" :width="colWidth('publishTime', 160)" resizable align="center">
            <template #default="scope">{{ scope.row.publishTime || '-' }}</template>
          </el-table-column>
        </el-table>
      </div>

      <pagination v-show="total > 0" :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
    </div>

    <!-- 复制为草稿对话框 -->
    <el-dialog v-model="copyOpen" width="520px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="9" y="9" width="13" height="13" rx="2" ry="2"/><path d="M5 15H4a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h9a2 2 0 0 1 2 2v1"/></svg></div>
          <span class="rd-detail-header-title">复制为草稿</span>
        </div>
      </template>
      <el-form label-width="100px">
        <el-alert type="info" :closable="false" show-icon style="margin-bottom: 16px"
          :title="`源工艺：${copySource.craftNo}（${copySource.craftName}），将复制基本信息+加工参数+操作规范为一份新的「编制中」工艺档案`" />
        <el-form-item label="新工艺名称">
          <el-input v-model="copyName" placeholder="留空默认「原名-副本」" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button type="primary" @click="submitCopy">确认复制</el-button>
        <el-button @click="copyOpen = false">取 消</el-button>
      </template>
    </el-dialog>

    <!-- 方案对比对话框 -->
    <el-dialog v-model="compareOpen" width="960px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <span class="rd-detail-header-title">工艺方案对比</span>
        </div>
      </template>
      <el-descriptions :column="2" border style="margin-bottom: 12px">
        <el-descriptions-item label="工艺A">{{ compareData.craftA && compareData.craftA.craftNo }}（{{ compareData.craftA && compareData.craftA.craftName }}）V{{ compareData.craftA && compareData.craftA.versionNo }}</el-descriptions-item>
        <el-descriptions-item label="工艺B">{{ compareData.craftB && compareData.craftB.craftNo }}（{{ compareData.craftB && compareData.craftB.craftName }}）V{{ compareData.craftB && compareData.craftB.versionNo }}</el-descriptions-item>
      </el-descriptions>
      <el-table :data="compareData.paramDiff || []" border size="small" max-height="480">
        <el-table-column label="工序" prop="processName" width="130" />
        <el-table-column label="参数" prop="paramKey" width="130" />
        <el-table-column label="A 值" width="110" align="center">
          <template #default="scope">{{ scope.row.valueA ?? '-' }}{{ scope.row.unitA || '' }}</template>
        </el-table-column>
        <el-table-column label="B 值" width="110" align="center">
          <template #default="scope">{{ scope.row.valueB ?? '-' }}{{ scope.row.unitB || '' }}</template>
        </el-table-column>
        <el-table-column label="A 允差" prop="toleranceA" width="90" align="center" />
        <el-table-column label="B 允差" prop="toleranceB" width="90" align="center" />
        <el-table-column label="差异" width="80" align="center">
          <template #default="scope">
            <span class="badge" :class="scope.row.diff ? 'red' : 'green'">{{ scope.row.diff ? '不同' : '一致' }}</span>
          </template>
        </el-table-column>
      </el-table>
      <template #footer>
        <el-button @click="compareOpen = false">关 闭</el-button>
      </template>
    </el-dialog>

    <!-- ===== 业务操作说明对话框 ===== -->
    <el-dialog v-model="showStatusHelp" title="工艺知识库业务操作说明" width="820px" append-to-body>
      <div class="status-help-content">
        <h4>一、业务释义</h4>
        <div class="highlight-card highlight-primary">
          <div class="highlight-card-title">什么是工艺知识库？</div>
          <div class="highlight-card-body">
            <strong>工艺知识库</strong>沉淀历史成熟工艺供新工艺编制参考：按产品/工序/关键字检索已发布工艺档案，可<strong>复制历史版本为草稿</strong>（drafts）快速编制，也可对两份工艺进行<strong>参数方案对比</strong>。
          </div>
        </div>
        <h4>二、使用方式</h4>
        <div class="status-flow">
          <div class="flow-item">
            <el-tag type="primary">检索工艺</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
            <el-tag size="small" type="primary">勾选 1 条「复制为草稿」</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
            <el-tag type="success">生成编制中副本</el-tag>
          </div>
        </div>
        <div class="status-flow" style="margin-top: 8px;">
          <div class="flow-item">
            <el-tag type="warning">勾选 2 条「方案对比」</el-tag>
            <el-icon class="flow-arrow"><ArrowRight /></el-icon>
            <el-tag type="success">按工序+参数对齐展示差异</el-tag>
          </div>
        </div>
        <h4>三、业务操作流程</h4>
        <el-timeline>
          <el-timeline-item type="primary" :hollow="true"><strong>检索：</strong>按产品、工序、关键字定位成熟工艺</el-timeline-item>
          <el-timeline-item type="warning" :hollow="true"><strong>复用：</strong>复制为草稿后到「工艺档案」继续修订发布</el-timeline-item>
          <el-timeline-item type="success" :hollow="true"><strong>对比：</strong>新旧工艺参数对照，确认升级差异</el-timeline-item>
        </el-timeline>
      </div>
      <template #footer><el-button type="primary" @click="showStatusHelp = false">我知道了</el-button></template>
    </el-dialog>
  </div>
</template>

<script setup name="PdmCraftKnowledge">
import { listCraft } from '@/api/pdm/craft'
import { copyCraftAsDraft, compareCraft } from '@/api/pdm/craftRouting'
import { useColumnResize } from '@/composables/useColumnResize'
import { Search, QuestionFilled, ArrowRight, Filter } from '@element-plus/icons-vue'

const { proxy } = getCurrentInstance()
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('pdm_knowledge_index')
const { pdm_craft_type } = proxy.useDict('pdm_craft_type')

const craftList = ref([])
const loading = ref(true)
const showSearch = ref(true)
const showStatusHelp = ref(false)
const selected = ref([])
const total = ref(0)
const copyOpen = ref(false)
const copySource = ref({})
const copyName = ref('')
const compareOpen = ref(false)
const compareData = ref({})

const data = reactive({
  queryParams: { pageNum: 1, pageSize: 10, productName: undefined, productCode: undefined, craftType: undefined, craftStatus: '1', params: {} }
})
const { queryParams } = toRefs(data)

function getList() {
  loading.value = true
  listCraft(queryParams.value).then(response => {
    craftList.value = response.rows
    total.value = response.total
    loading.value = false
    applySavedWidths()
  })
}

function craftTypeLabel(v) { const item = pdm_craft_type.value.find(d => d.value == v); return item ? item.label : '-' }

function handleQuery() {
  queryParams.value.pageNum = 1
  getList()
}

function resetQuery() {
  queryParams.value.productName = undefined
  queryParams.value.productCode = undefined
  queryParams.value.craftType = undefined
  handleQuery()
}

function handleSelectionChange(selection) {
  selected.value = selection
}

function openCopy() {
  copySource.value = selected.value[0]
  copyName.value = ''
  copyOpen.value = true
}

function submitCopy() {
  copyCraftAsDraft(copySource.value.craftId, copyName.value || undefined).then(res => {
    proxy.$modal.msgSuccess('已复制为草稿，请到「工艺档案」继续修订')
    copyOpen.value = false
  })
}

function openCompare() {
  compareCraft(selected.value[0].craftId, selected.value[1].craftId).then(res => {
    compareData.value = res.data || {}
    compareOpen.value = true
  })
}

getList()
</script>

<style src="@/composables/mms-list-styles.scss" lang="scss" scoped></style>
<style scoped>
@import '@/views/pdm/style-craft.css';
</style>
