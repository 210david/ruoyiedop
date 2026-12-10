<template>
  <div class="app-container mk-list-page">
    <!-- ===== Filter Card ===== -->
    <div class="surface filter-card" v-show="showSearch">
      <div class="filter-head">
        <div class="filter-title"><span class="glyph"></span> 筛选条件</div>
      </div>
      <div class="filter-bar">
        <div class="field">
          <label>工位编码</label>
          <div class="control">
            <el-input v-model="queryParams.deviceCode" placeholder="请输入" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <label>工位名称</label>
          <div class="control">
            <el-input v-model="queryParams.deviceName" placeholder="请输入" clearable @keyup.enter="handleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <label>在线状态</label>
          <div class="control is-select">
            <el-select v-model="queryParams.onlineStatus" placeholder="全部" clearable @change="handleQuery">
              <template #prefix><el-icon><Filter /></el-icon></template>
              <el-option label="在线" value="1" />
              <el-option label="离线" value="0" />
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
          <button type="button" class="btn-soft is-primary" @click="handleAdd" v-hasPermi="['mms:device:add']">
            <el-icon><Plus /></el-icon> 新增
          </button>
          <button type="button" class="btn-soft is-outline" :disabled="single" @click="handleUpdate" v-hasPermi="['mms:device:edit']">
            <el-icon><Edit /></el-icon> 修改
          </button>
          <button type="button" class="btn-soft is-danger-outline" :disabled="multiple" @click="handleDelete" v-hasPermi="['mms:device:remove']">
            <el-icon><Delete /></el-icon> 删除
          </button>
          <div class="toolbar-divider"></div>
          <el-button type="warning" plain icon="Download" @click="handleExport" v-hasPermi="['mms:device:export']">导出</el-button>
        </div>
        <div class="right"><right-toolbar v-model:showSearch="showSearch" @queryTable="getList" :columns="columns" storageKey="mms_device_columns" /></div>
      </div>

      <!-- Table -->
      <div class="table-wrap">
        <el-table ref="tableRef" v-loading="loading" :data="deviceList" border class="app-table" @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd">
          <el-table-column type="selection" width="55" align="center" />
          <el-table-column type="index" label="序号" key="序号" :width="colWidth('序号', 85)" align="center" fixed="left" resizable :index="indexMethod" />
          <el-table-column v-if="columns.deviceCode.visible" label="工位编码" prop="deviceCode" key="deviceCode" :width="colWidth('deviceCode', 130)" resizable show-overflow-tooltip><template #default="scope"><span class="col-mono">{{ scope.row.deviceCode }}</span></template></el-table-column>
          <el-table-column v-if="columns.deviceName.visible" label="工位名称" prop="deviceName" key="deviceName" :width="colWidth('deviceName', 150)" resizable show-overflow-tooltip />
          <el-table-column v-if="columns.scalePort.visible" label="秤串口" prop="scalePort" key="scalePort" :width="colWidth('scalePort', 90)" align="center" />
          <el-table-column v-if="columns.scaleProtocol.visible" label="协议" prop="scaleProtocol" key="scaleProtocol" :width="colWidth('scaleProtocol', 110)" align="center"><template #default="scope"><el-tag v-if="scope.row.scaleProtocol" :type="scope.row.scaleProtocol === 'SICS' ? 'primary' : 'success'" disable-transitions>{{ scope.row.scaleProtocol }}</el-tag></template></el-table-column>
          <el-table-column v-if="columns.printerIp.visible" label="打印机IP:端口" prop="printerIp" key="printerIp" :width="colWidth('printerIp', 160)" align="center"><template #default="scope"><span v-if="scope.row.printerIp" class="col-mono">{{ scope.row.printerIp }}:{{ scope.row.printerPort }}</span><span v-else class="text-muted">—</span></template></el-table-column>
          <el-table-column v-if="columns.printerLang.visible" label="打印语言" prop="printerLang" key="printerLang" :width="colWidth('printerLang', 100)" align="center" />
          <el-table-column v-if="columns.resourceName.visible" label="绑定机台" prop="resourceName" key="resourceName" :width="colWidth('resourceName', 130)" resizable show-overflow-tooltip><template #default="scope"><span v-if="scope.row.resourceName">{{ scope.row.resourceName }}</span><span v-else class="text-muted">—</span></template></el-table-column>
          <el-table-column v-if="columns.onlineStatus.visible" label="在线状态" prop="onlineStatus" key="onlineStatus" :width="colWidth('onlineStatus', 100)" align="center"><template #default="scope"><span class="badge" :class="onlineBadgeClass(scope.row.onlineStatus)"><span class="dot"></span>{{ scope.row.onlineStatus === '1' ? '在线' : '离线' }}</span></template></el-table-column>
          <el-table-column v-if="columns.lastHeartbeat.visible" label="最后心跳" prop="lastHeartbeat" key="lastHeartbeat" :width="colWidth('lastHeartbeat', 160)" align="center"><template #default="scope"><span>{{ scope.row.lastHeartbeat ? parseTime(scope.row.lastHeartbeat) : '-' }}</span></template></el-table-column>
          <el-table-column label="操作" width="190" align="center" fixed="right" class-name="col-action">
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="primary" icon="View" @click="handleView(scope.row)">查看</el-button>
                <el-button link type="primary" icon="Edit" @click="handleUpdate(scope.row)" v-hasPermi="['mms:device:edit']">修改</el-button>
                <el-button link type="danger" icon="Delete" @click="handleDelete(scope.row)" v-hasPermi="['mms:device:remove']">删除</el-button>
              </div>
            </template>
          </el-table-column>
        </el-table>
      </div>
      <pagination :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
    </div>

    <!-- 新增/编辑弹窗 -->
    <el-dialog v-model="open" width="780px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="4" y="8" width="16" height="12" rx="2"/><line x1="4" y1="12" x2="20" y2="12"/><line x1="8" y1="4" x2="8" y2="8"/><line x1="16" y1="4" x2="16" y2="8"/></svg></div>
          <span class="rd-detail-header-title">{{ title }}</span>
        </div>
      </template>
      <el-form ref="deviceRef" :model="form" :rules="rules" label-width="120px">
        <div class="rd-page">
          <!-- 卡片1：基本信息 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('c0')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="18" height="18" rx="2" ry="2"/><line x1="9" y1="3" x2="9" y2="21"/><line x1="15" y1="3" x2="15" y2="21"/></svg></span>基本信息</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c0 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
            <div class="rd-card-body" v-show="!collapsedCards.c0">
              <el-row :gutter="20">
                <el-col :span="12"><el-form-item label="工位编码" prop="deviceCode"><el-input v-model="form.deviceCode" placeholder="请输入工位编码，保存后不可重复" /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="工位名称" prop="deviceName"><el-input v-model="form.deviceName" placeholder="请输入工位名称" /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="所属部门" prop="deptId"><el-tree-select v-model="form.deptId" :data="deptOptions" :props="{ value: 'id', label: 'label', children: 'children' }" value-key="id" node-key="id" placeholder="请选择所属部门" check-strictly clearable filterable style="width: 100%" /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="绑定机台" prop="resourceId"><el-select v-model="form.resourceId" placeholder="请选择产能单元/机台" clearable filterable style="width: 100%"><el-option v-for="r in resourceOptions" :key="r.resourceId" :label="r.resourceName" :value="r.resourceId" /></el-select></el-form-item></el-col>
              </el-row>
            </div>
          </section>
          <!-- 卡片2：称重配置 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('c1')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="4" y="8" width="16" height="12" rx="2"/><line x1="4" y1="12" x2="20" y2="12"/><line x1="8" y1="4" x2="8" y2="8"/><line x1="16" y1="4" x2="16" y2="8"/></svg></span>称重配置</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c1 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
            <div class="rd-card-body" v-show="!collapsedCards.c1">
              <el-row :gutter="20">
                <el-col :span="12"><el-form-item label="秤串口" prop="scalePort"><el-input v-model="form.scalePort" placeholder="如 COM3" /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="秤波特率" prop="scaleBaud"><el-input-number v-model="form.scaleBaud" :min="1" :controls="false" placeholder="默认 9600" style="width: 100%" /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="秤协议" prop="scaleProtocol"><el-select v-model="form.scaleProtocol" placeholder="请选择" style="width: 100%"><el-option label="SICS" value="SICS" /><el-option label="CONTINUOUS" value="CONTINUOUS" /></el-select></el-form-item></el-col>
              </el-row>
            </div>
          </section>
          <!-- 卡片3：打印配置 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('c2')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="6 9 6 2 18 2 18 9"/><path d="M6 18H4a2 2 0 0 1-2-2v-5a2 2 0 0 1 2-2h16a2 2 0 0 1 2 2v5a2 2 0 0 1-2 2h-2"/><rect x="6" y="14" width="12" height="8"/></svg></span>打印配置</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.c2 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
            <div class="rd-card-body" v-show="!collapsedCards.c2">
              <el-row :gutter="20">
                <el-col :span="12"><el-form-item label="打印机IP" prop="printerIp"><el-input v-model="form.printerIp" placeholder="请输入打印机IP" /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="打印端口" prop="printerPort"><el-input-number v-model="form.printerPort" :min="1" :max="65535" :controls="false" placeholder="默认 9100" style="width: 100%" /></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="打印语言" prop="printerLang"><el-select v-model="form.printerLang" placeholder="请选择" style="width: 100%"><el-option label="ZPL2" value="ZPL2" /><el-option label="TSPL" value="TSPL" /></el-select></el-form-item></el-col>
                <el-col :span="12"><el-form-item label="标签模板" prop="labelTemplateId"><el-select v-model="form.labelTemplateId" placeholder="请选择标签模板" clearable filterable style="width: 100%"><el-option v-for="t in templateOptions" :key="t.id" :label="t.templateName" :value="t.id" /></el-select></el-form-item></el-col>
              </el-row>
            </div>
          </section>
        </div>
      </el-form>
      <template #footer>
        <div class="dialog-footer"><el-button type="primary" @click="submitForm">确 定</el-button><el-button @click="cancel">取 消</el-button></div>
      </template>
    </el-dialog>

    <!-- 查看详情弹窗 -->
    <el-dialog v-model="viewOpen" width="780px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="4" y="8" width="16" height="12" rx="2"/><line x1="4" y1="12" x2="20" y2="12"/><line x1="8" y1="4" x2="8" y2="8"/><line x1="16" y1="4" x2="16" y2="8"/></svg></div>
          <span class="rd-detail-header-title">称重工位详情</span>
          <div class="rd-detail-header-sub" v-if="viewData.deviceCode">
            <div class="rd-detail-header-divider"></div>
            <span class="rd-detail-header-no">编码：{{ viewData.deviceCode }}</span>
          </div>
        </div>
      </template>
      <div class="rd-page" v-if="viewData">
        <!-- 卡片1：基本信息 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('vc0')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="18" height="18" rx="2" ry="2"/><line x1="9" y1="3" x2="9" y2="21"/><line x1="15" y1="3" x2="15" y2="21"/></svg></span>基本信息</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.vc0 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
          <div class="rd-card-body" v-show="!collapsedCards.vc0" style="display:block">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">工位编码</span><div class="rd-value col-mono">{{ viewData.deviceCode || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">工位名称</span><div class="rd-value">{{ viewData.deviceName || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">所属部门</span><div class="rd-value">{{ deptName(viewData.deptId) || (viewData.deptId != null ? viewData.deptId : '-') }}</div></div>
              <div class="rd-item"><span class="rd-label">绑定机台</span><div class="rd-value">{{ viewData.resourceName || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">在线状态</span><div class="rd-value"><span class="badge" :class="onlineBadgeClass(viewData.onlineStatus)"><span class="dot"></span>{{ viewData.onlineStatus === '1' ? '在线' : '离线' }}</span></div></div>
              <div class="rd-item"><span class="rd-label">最后心跳</span><div class="rd-value">{{ viewData.lastHeartbeat ? parseTime(viewData.lastHeartbeat) : '-' }}</div></div>
            </div>
          </div>
        </section>
        <!-- 卡片2：称重配置 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('vc1')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="4" y="8" width="16" height="12" rx="2"/><line x1="4" y1="12" x2="20" y2="12"/><line x1="8" y1="4" x2="8" y2="8"/><line x1="16" y1="4" x2="16" y2="8"/></svg></span>称重配置</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.vc1 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
          <div class="rd-card-body" v-show="!collapsedCards.vc1" style="display:block">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">秤串口</span><div class="rd-value">{{ viewData.scalePort || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">秤波特率</span><div class="rd-value">{{ viewData.scaleBaud != null ? viewData.scaleBaud : '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">秤协议</span><div class="rd-value">{{ viewData.scaleProtocol || '-' }}</div></div>
            </div>
          </div>
        </section>
        <!-- 卡片3：打印配置 -->
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('vc2')"><div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="6 9 6 2 18 2 18 9"/><path d="M6 18H4a2 2 0 0 1-2-2v-5a2 2 0 0 1 2-2h16a2 2 0 0 1 2 2v5a2 2 0 0 1-2 2h-2"/><rect x="6" y="14" width="12" height="8"/></svg></span>打印配置</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.vc2 }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button></div>
          <div class="rd-card-body" v-show="!collapsedCards.vc2" style="display:block">
            <div class="rd-grid">
              <div class="rd-item"><span class="rd-label">打印机IP</span><div class="rd-value col-mono">{{ viewData.printerIp || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">打印端口</span><div class="rd-value">{{ viewData.printerPort != null ? viewData.printerPort : '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">打印语言</span><div class="rd-value">{{ viewData.printerLang || '-' }}</div></div>
              <div class="rd-item"><span class="rd-label">标签模板</span><div class="rd-value">{{ templateName(viewData.labelTemplateId) }}</div></div>
            </div>
          </div>
        </section>
      </div>
      <template #footer><el-button @click="viewOpen = false">关 闭</el-button></template>
    </el-dialog>

    <!-- 业务操作说明对话框 -->
    <el-dialog v-model="showStatusHelp" title="称重工位业务操作说明" width="820px" append-to-body>
      <div class="status-help-content">
        <h4>一、在线状态说明</h4>
        <el-descriptions :column="1" border>
          <el-descriptions-item label="在线">工位程序心跳正常，可正常收发称重与打印指令</el-descriptions-item>
          <el-descriptions-item label="离线">超过心跳周期未上报，秤/打印机可能不可用，请检查工位电源与网络</el-descriptions-item>
        </el-descriptions>

        <h4>二、重点业务规则</h4>
        <div class="highlight-card">
          <p>• <strong>在线状态：</strong>由工位心跳自动维护，无需人工干预</p>
          <p>• <strong>工位编码：</strong>保存后不可重复，是称重现场与后台对接的唯一标识</p>
          <p>• <strong>秤配置：</strong>串口/波特率/协议需与现场电子秤实际参数一致（SICS / CONTINUOUS）</p>
          <p>• <strong>打印配置：</strong>打印机 IP、端口与打印语言（ZPL2 / TSPL）需与现场打印机匹配</p>
          <p>• <strong>标签模板：</strong>工位绑定模板后，合格证按该模板渲染打印；未绑定则无法打印</p>
        </div>
      </div>
      <template #footer>
        <el-button type="primary" @click="showStatusHelp = false">我知道了</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup name="Device">
import { listDevice, getDevice, addDevice, updateDevice, delDevice } from "@/api/mms/device";
import { listLabelTemplate } from "@/api/mms/labeltemplate";
import { listResource } from "@/api/mms/resource";
import { deptTreeSelect } from "@/api/system/user";
import { Search, Filter, WarningFilled, Plus, Edit, Delete } from '@element-plus/icons-vue'
import { useColumnResize } from '@/composables/useColumnResize'
import { useDetailCard } from '@/composables/useDetailCard'

const { proxy } = getCurrentInstance();

const deviceList = ref([]);
const loading = ref(true);
const showSearch = ref(true);
const showStatusHelp = ref(false);
const total = ref(0);
const open = ref(false);
const viewOpen = ref(false);
const viewData = ref({});
const title = ref("");
const ids = ref([]);
const single = ref(true);
const multiple = ref(true);
const templateOptions = ref([]);

// 部门树与产能单元选项（表单选择用）
const deptOptions = ref([]);
const resourceOptions = ref([]);
deptTreeSelect().then(res => { deptOptions.value = res.data || []; }).catch(() => {});
listResource({ pageNum: 1, pageSize: 100, status: '0' }).then(res => { resourceOptions.value = res.rows || []; }).catch(() => {});

/** 按 deptId 显示部门名称 */
function deptName(deptId) {
  let name = '';
  const walk = (nodes) => { for (const n of (nodes || [])) { if (n.id === deptId) { name = n.label; return true; } if (n.children && walk(n.children)) return true; } return false; };
  walk(deptOptions.value);
  return name;
}

// 弹窗卡片折叠：c0/c1/c2 = 编辑弹窗，vc0/vc1/vc2 = 查看弹窗
const { collapsedCards, toggleCard } = useDetailCard(["c0", "c1", "c2", "vc0", "vc1", "vc2"])

// 在线状态页签
const activeStatusTab = ref('all');
const statusCounts = ref({ all: 0, '1': 0, '0': 0 });
const statusTabList = [
  { value: '1', label: '在线' },
  { value: '0', label: '离线' }
];

// 列宽拖拽持久化（localStorage + 后端 tableConfig，管理员改动全局生效）
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('mms_device_index');

// 列显隐配置（配合 right-toolbar 的显隐列按钮，状态持久化）
const defaultColumns = {
  deviceCode: { label: '工位编码', visible: true },
  deviceName: { label: '工位名称', visible: true },
  scalePort: { label: '秤串口', visible: true },
  scaleProtocol: { label: '协议', visible: true },
  printerIp: { label: '打印机IP:端口', visible: true },
  printerLang: { label: '打印语言', visible: true },
  resourceName: { label: '绑定机台', visible: true },
  onlineStatus: { label: '在线状态', visible: true },
  lastHeartbeat: { label: '最后心跳', visible: true }
};
function loadColumnVisibility() {
  try {
    const saved = localStorage.getItem('mms_device_columns');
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
  queryParams: { pageNum: 1, pageSize: 10, deviceCode: null, deviceName: null, onlineStatus: null },
  rules: {
    deviceCode: [{ required: true, message: "工位编码不能为空", trigger: "blur" }],
    deviceName: [{ required: true, message: "工位名称不能为空", trigger: "blur" }],
    scaleProtocol: [{ required: true, message: "请选择秤协议", trigger: "change" }],
    printerLang: [{ required: true, message: "请选择打印语言", trigger: "change" }]
  }
});
const { queryParams, form, rules } = toRefs(data);

const activeFilterCount = computed(() => {
  let count = 0;
  if (queryParams.value.deviceCode) count++;
  if (queryParams.value.deviceName) count++;
  if (queryParams.value.onlineStatus) count++;
  return count;
});

/** 查询称重工位列表 */
function getList() {
  loading.value = true;
  listDevice(queryParams.value).then(response => {
    deviceList.value = response.rows;
    total.value = response.total;
    loading.value = false;
    applySavedWidths();
    loadStatusCounts();
  });
}

/** 导出称重工位（按当前筛选条件） */
function handleExport() {
  proxy.download('mms/device/export', { ...queryParams.value }, `device_${new Date().getTime()}.xlsx`);
}

/** 加载标签模板下拉（正常状态） */
function loadTemplateOptions() {
  listLabelTemplate({ pageNum: 1, pageSize: 100, status: '0' }).then(res => {
    templateOptions.value = res.rows || [];
  }).catch(() => {});
}

/** 按ID解析标签模板名称（详情展示用） */
function templateName(id) {
  if (id == null) return '-';
  const t = templateOptions.value.find(x => x.id === id);
  return t ? t.templateName : String(id);
}

function handleQuery() {
  queryParams.value.pageNum = 1;
  getList();
}

function resetQuery() {
  queryParams.value.deviceCode = null;
  queryParams.value.deviceName = null;
  queryParams.value.onlineStatus = null;
  handleQuery();
}

function handleStatusTabClick(status) {
  activeStatusTab.value = status;
  queryParams.value.onlineStatus = status === 'all' ? null : status;
  handleQuery();
}

/** 基于当前筛选条件（剔除在线状态与分页）统计在线/离线数量 */
function loadStatusCounts() {
  const query = { ...queryParams.value, pageNum: 1, pageSize: 9999, onlineStatus: null };
  listDevice(query).then(res => {
    const counts = { all: 0, '1': 0, '0': 0 };
    (res.rows || []).forEach(r => {
      const key = r.onlineStatus === '1' ? '1' : '0';
      counts[key]++;
      counts.all++;
    });
    statusCounts.value = counts;
  }).catch(() => { statusCounts.value = { all: 0, '1': 0, '0': 0 } });
}

function statusTabClass(value) {
  return { '1': 'tab-approved', '0': 'tab-void' }[value] || '';
}

function onlineBadgeClass(status) {
  return status === '1' ? 'green' : 'gray';
}

function handleSelectionChange(selection) {
  ids.value = selection.map(item => item.id);
  single.value = selection.length !== 1;
  multiple.value = !selection.length;
}

function reset() {
  form.value = {
    id: undefined, deviceCode: undefined, deviceName: undefined, deptId: undefined,
    scalePort: undefined, scaleBaud: 9600, scaleProtocol: 'SICS',
    printerIp: undefined, printerPort: 9100, printerLang: 'ZPL2',
    resourceId: undefined, resourceName: undefined, labelTemplateId: undefined
  };
  proxy.resetForm("deviceRef");
}

function handleAdd() {
  reset();
  open.value = true;
  title.value = "添加称重工位";
}

function handleUpdate(row) {
  reset();
  const id = row.id || ids.value[0];
  getDevice(id).then(response => {
    form.value = response.data;
    open.value = true;
    title.value = "修改称重工位";
  });
}

/** 查看 —— 独立只读弹窗 */
function handleView(row) {
  const id = row.id || ids.value[0];
  getDevice(id).then(response => {
    viewData.value = response.data || {};
    viewOpen.value = true;
  });
}

function submitForm() {
  proxy.$refs["deviceRef"].validate(valid => {
    if (valid) {
      if (form.value.id != null) {
        updateDevice(form.value).then(() => {
          proxy.$modal.msgSuccess("修改成功");
          open.value = false;
          getList();
        });
      } else {
        addDevice(form.value).then(() => {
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
  proxy.$modal.confirm('是否确认删除选中的称重工位？').then(() => {
    return delDevice(delIds);
  }).then(() => {
    getList();
    proxy.$modal.msgSuccess("删除成功");
  }).catch(() => {});
}

getList();
loadTemplateOptions();
</script>

<style scoped>
.toolbar-divider { width:1px; height:18px; background:var(--ink-200); margin:0 4px; }

.text-muted { color: #999; }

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
