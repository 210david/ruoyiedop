<template>
  <div class="app-container oa-list-page">
    <el-card shadow="never" class="schedule-card">
      <template #header>
        <div class="card-header">
          <div class="header-left">
            <span class="page-title">日程日历</span>
            <el-radio-group v-model="viewMode" size="small" style="margin-left: 16px" @change="handleViewChange">
              <el-radio-button label="calendar">日历视图</el-radio-button>
              <el-radio-button label="list">列表视图</el-radio-button>
            </el-radio-group>
          </div>
          <div class="header-right">
            <el-select v-model="queryParams.scheduleType" placeholder="全部类型" clearable size="small" style="width: 130px" @change="getList">
              <el-option v-for="d in oa_schedule_type" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
            <el-select v-model="queryParams.status" placeholder="全部状态" clearable size="small" style="width: 120px; margin-left: 8px" @change="getList">
              <el-option v-for="d in oa_schedule_status" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
            <el-checkbox v-model="onlyMine" style="margin-left: 12px" @change="getList">只看我的</el-checkbox>
            <el-button type="primary" plain size="small" icon="Plus" style="margin-left: 12px" @click="handleAdd" v-hasPermi="['oa:schedule:add']">新建日程</el-button>
          </div>
        </div>
      </template>

      <!-- 日历视图 -->
      <div v-show="viewMode === 'calendar'">
        <el-calendar v-model="calendarDate" :first-day-of-week="1">
          <template #date-cell="{ data }">
            <div class="calendar-cell" @click="handleDayClick(data.day)">
              <div class="cell-date" :class="{ 'is-today': data.isSelected }">{{ Number(data.day.split('-')[2]) }}</div>
              <div class="cell-events">
                <div
                  v-for="ev in eventsByDay(data.day).slice(0, 3)"
                  :key="ev.scheduleId"
                  class="event-item"
                  :style="{ background: ev.color || '#409EFF' }"
                  @click.stop="handleDetail(ev)"
                >
                  <span v-if="ev.allDay !== '1'" class="event-time">{{ formatHM(ev.startTime) }}</span>
                  <span class="event-title">{{ ev.title }}</span>
                </div>
                <div v-if="eventsByDay(data.day).length > 3" class="event-more">还有 {{ eventsByDay(data.day).length - 3 }} 项…</div>
              </div>
            </div>
          </template>
        </el-calendar>
        <div class="legend-bar" v-if="oa_schedule_type && oa_schedule_type.length">
          <span class="legend-item" v-for="(d, i) in oa_schedule_type" :key="d.value">
            <span class="legend-dot" :style="{ background: typeColors[i % typeColors.length] }"></span>{{ d.label }}
          </span>
        </div>
      </div>

      <!-- 列表视图 -->
      <div v-show="viewMode === 'list'">
        <el-table v-loading="loading" :data="scheduleList" @selection-change="handleSelectionChange" ref="tableRef" @header-dragend="onHeaderDragEnd">
          <el-table-column type="selection" width="55" align="center" />
          <el-table-column label="日程标题" prop="title" show-overflow-tooltip :min-width="colWidth('title', 160)" resizable />
          <el-table-column label="类型" prop="scheduleType" :width="colWidth('scheduleType', 100)" align="center" resizable>
            <template #default="scope">
              <dict-tag :options="oa_schedule_type" :value="scope.row.scheduleType" />
            </template>
          </el-table-column>
          <el-table-column label="开始时间" prop="startTime" :min-width="colWidth('startTime', 150)" align="center" resizable>
            <template #default="scope">{{ scope.row.allDay === '1' ? parseTime(scope.row.startTime, '{y}-{m}-{d}') + ' 全天' : scope.row.startTime }}</template>
          </el-table-column>
          <el-table-column label="结束时间" prop="endTime" :min-width="colWidth('endTime', 150)" align="center" resizable>
            <template #default="scope">{{ scope.row.endTime || '-' }}</template>
          </el-table-column>
          <el-table-column label="地点" prop="location" show-overflow-tooltip :min-width="colWidth('location', 120)" resizable />
          <el-table-column label="参与人" prop="participants" show-overflow-tooltip :min-width="colWidth('participants', 120)" resizable />
          <el-table-column label="所属人" prop="owner" :width="colWidth('owner', 100)" align="center" resizable />
          <el-table-column label="状态" prop="status" :width="colWidth('status', 90)" align="center" resizable>
            <template #default="scope">
              <dict-tag :options="oa_schedule_status" :value="scope.row.status" />
            </template>
          </el-table-column>
          <el-table-column label="操作" width="160" align="center" class-name="small-padding fixed-width">
            <template #default="scope">
              <el-button link type="primary" icon="Edit" @click="handleUpdate(scope.row)" v-hasPermi="['oa:schedule:edit']">修改</el-button>
              <el-button link type="primary" icon="Delete" @click="handleDelete(scope.row)" v-hasPermi="['oa:schedule:remove']">删除</el-button>
            </template>
          </el-table-column>
        </el-table>
        <pagination :total="total" v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize" @pagination="getList" />
      </div>
    </el-card>

    <!-- 详情 / 编辑对话框 -->
    <el-dialog :title="dialogTitle" v-model="dialogVisible" width="620px" append-to-body>
      <el-form ref="scheduleRef" :model="form" :rules="rules" label-width="90px">
        <el-form-item label="日程标题" prop="title">
          <el-input v-model="form.title" placeholder="请输入日程标题" />
        </el-form-item>
        <el-row :gutter="12">
          <el-col :span="12">
            <el-form-item label="日程类型" prop="scheduleType">
              <el-select v-model="form.scheduleType" placeholder="请选择" style="width: 100%">
                <el-option v-for="d in oa_schedule_type" :key="d.value" :label="d.label" :value="d.value" />
              </el-select>
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="状态" prop="status">
              <el-select v-model="form.status" placeholder="请选择" style="width: 100%">
                <el-option v-for="d in oa_schedule_status" :key="d.value" :label="d.label" :value="d.value" />
              </el-select>
            </el-form-item>
          </el-col>
        </el-row>
        <el-form-item label="全天" prop="allDay">
          <el-switch v-model="form.allDay" active-value="1" inactive-value="0" @change="handleAllDayChange" />
        </el-form-item>
        <el-row :gutter="12">
          <el-col :span="12">
            <el-form-item label="开始时间" prop="startTime">
              <el-date-picker v-if="form.allDay !== '1'" v-model="form.startTime" type="datetime" value-format="YYYY-MM-DD HH:mm" format="YYYY-MM-DD HH:mm" placeholder="开始时间" style="width: 100%" />
              <el-date-picker v-else v-model="form.startTime" type="date" value-format="YYYY-MM-DD" format="YYYY-MM-DD" placeholder="日期" style="width: 100%" />
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="结束时间" prop="endTime">
              <el-date-picker v-if="form.allDay !== '1'" v-model="form.endTime" type="datetime" value-format="YYYY-MM-DD HH:mm" format="YYYY-MM-DD HH:mm" placeholder="结束时间" style="width: 100%" />
              <el-date-picker v-else v-model="form.endTime" type="date" value-format="YYYY-MM-DD" format="YYYY-MM-DD" placeholder="结束日期" style="width: 100%" />
            </el-form-item>
          </el-col>
        </el-row>
        <el-form-item label="地点">
          <el-input v-model="form.location" placeholder="请输入地点" />
        </el-form-item>
        <el-form-item label="参与人">
          <div class="participant-box">
            <div class="participant-tags" v-if="selectedParticipants.length">
              <el-tag
                v-for="u in selectedParticipants"
                :key="u.userId"
                closable
                type="primary"
                effect="light"
                size="small"
                @close="removeParticipant(u)"
              >{{ u.nickName }}</el-tag>
            </div>
            <span v-else class="participant-empty">未选择</span>
            <el-button size="small" type="primary" plain icon="Plus" @click="openUserPicker">选择人员</el-button>
          </div>
        </el-form-item>
        <el-form-item label="提醒">
          <el-select v-model="form.reminder" style="width: 100%">
            <el-option label="不提醒" value="0" />
            <el-option label="提前5分钟" value="5" />
            <el-option label="提前15分钟" value="15" />
            <el-option label="提前30分钟" value="30" />
            <el-option label="提前1小时" value="60" />
            <el-option label="提前1天" value="1440" />
          </el-select>
        </el-form-item>
        <el-form-item label="日程内容">
          <el-input v-model="form.content" type="textarea" :rows="3" placeholder="请输入日程内容" />
        </el-form-item>
        <el-form-item label="备注">
          <el-input v-model="form.remark" type="textarea" :rows="2" placeholder="请输入备注" />
        </el-form-item>
      </el-form>
      <template #footer>
        <div class="dialog-footer">
          <el-button v-if="!isEdit" type="success" plain @click="submitForm('2')" :loading="submitLoading">标记完成</el-button>
          <el-button type="primary" @click="submitForm()" :loading="submitLoading">确 定</el-button>
          <el-button @click="cancel">取 消</el-button>
        </div>
      </template>
    </el-dialog>

    <!-- 参与人选择弹框 -->
    <user-picker ref="userPickerRef" title="选择参与人员" multiple @confirm="onUserPickerConfirm" />
  </div>
</template>

<script setup name="Schedule">
import { listOaSchedule, listMySchedule, getOaSchedule, addOaSchedule, updateOaSchedule, delOaSchedule } from "@/api/oa/schedule";
import { parseTime } from '@/utils/ruoyi';
import useUserStore from '@/store/modules/user';
import UserPicker from '@/components/UserPicker/index.vue';
import { useColumnResize } from '@/composables/useColumnResize'
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('oa_schedule_index')


const { proxy } = getCurrentInstance();
const { oa_schedule_type, oa_schedule_status } = proxy.useDict("oa_schedule_type", "oa_schedule_status");

const scheduleList = ref([]);
const loading = ref(true);
const showSearch = ref(true);
const ids = ref([]);
const total = ref(0);
const viewMode = ref("calendar");
const calendarDate = ref(new Date());
const onlyMine = ref(false);
const dialogVisible = ref(false);
const dialogTitle = ref("");
const isEdit = ref(false);
const submitLoading = ref(false);
const typeColors = ["#409EFF", "#67C23A", "#E6A23C", "#909399", "#9B59B6"];

const data = reactive({
  form: {},
  queryParams: {
    pageNum: 1,
    pageSize: 10,
    title: undefined,
    scheduleType: undefined,
    status: undefined,
    owner: undefined
  },
  rules: {
    title: [{ required: true, message: "日程标题不能为空", trigger: "blur" }],
    startTime: [{ required: true, message: "开始时间不能为空", trigger: "blur" }]
  }
});

const { queryParams, form, rules } = toRefs(data);

/** 日历数据（全量拉取当月前后日程） */
const calendarEvents = ref([]);

/** 列表查询 */
function getList() {
  loading.value = true;
  const params = { ...queryParams.value };
  if (onlyMine.value) {
    params.owner = useUserStore().name;
  } else {
    params.owner = undefined;
  }
  listOaSchedule(params).then(response => {
    scheduleList.value = response.rows;
    total.value = response.total;
    loading.value = false; applySavedWidths();
  });
  loadCalendar();
}

/** 日历事件加载（按当前日历月份附近范围） */
function loadCalendar() {
  const params = {
    pageNum: 1,
    pageSize: 1000,
    scheduleType: queryParams.value.scheduleType,
    status: queryParams.value.status
  };
  const req = onlyMine.value
    ? listMySchedule({ scheduleType: params.scheduleType, status: params.status })
    : listOaSchedule(params);
  req.then(response => {
    const rows = response.rows || response.data || [];
    calendarEvents.value = rows;
  });
}

/** 按天分组 */
function eventsByDay(day) {
  return calendarEvents.value.filter(ev => {
    const s = (ev.startTime || "").slice(0, 10);
    const e = (ev.endTime || "").slice(0, 10);
    if (ev.allDay === "1") {
      return e ? (day >= s && day <= e) : day === s;
    }
    return s === day;
  }).sort((a, b) => (a.startTime || "").localeCompare(b.startTime || ""));
}

function formatHM(t) {
  return t ? t.slice(11, 16) : "";
}

function handleViewChange() {
  if (viewMode.value === "list") getList();
}

function handleDayClick(day) {
  reset();
  form.value.startTime = day;
  form.value.endTime = day;
  dialogTitle.value = "新建日程";
  isEdit.value = false;
  dialogVisible.value = true;
}

/** 表单重置 */
function reset() {
  form.value = {
    scheduleId: undefined,
    title: undefined,
    scheduleType: "1",
    startTime: undefined,
    endTime: undefined,
    allDay: "0",
    location: undefined,
    participants: undefined,
    participantIds: undefined,
    content: undefined,
    reminder: "0",
    status: "0",
    remark: undefined
  };
  proxy.resetForm("scheduleRef");
  selectedParticipants.value = [];
}

function handleAdd() {
  reset();
  dialogTitle.value = "新建日程";
  isEdit.value = false;
  dialogVisible.value = true;
}

/** 取消关闭对话框 */
function cancel() {
  dialogVisible.value = false;
  reset();
}

/** 详情查看（点击日历事件） */
function handleDetail(row) {
  getOaSchedule(row.scheduleId).then(response => {
    form.value = response.data;
    parseParticipants(response.data || {});
    dialogTitle.value = "日程详情";
    isEdit.value = true;
    dialogVisible.value = true;
  });
}

function handleUpdate(row) {
  reset();
  getOaSchedule(row.scheduleId).then(response => {
    form.value = response.data;
    parseParticipants(response.data || {});
    dialogTitle.value = "修改日程";
    isEdit.value = true;
    dialogVisible.value = true;
  });
}

function handleAllDayChange() {
  if (form.value.startTime) {
    const d = String(form.value.startTime).slice(0, 10);
    form.value.startTime = d;
    if (form.value.endTime) {
      form.value.endTime = String(form.value.endTime).slice(0, 10);
    }
  }
}

function handleSelectionChange(selection) {
  ids.value = selection.map(item => item.scheduleId);
}

/** ===== 参与人选择 ===== */
const userPickerRef = ref(null);
const selectedParticipants = ref([]);

function openUserPicker() {
  userPickerRef.value.open(selectedParticipants.value.map(u => u.userId));
}

function onUserPickerConfirm(users) {
  selectedParticipants.value = users || [];
  syncParticipants();
}

function removeParticipant(u) {
  selectedParticipants.value = selectedParticipants.value.filter(x => x.userId !== u.userId);
  syncParticipants();
}

/** 同步到表单：ID 串关联用户，姓名串用于展示/导出 */
function syncParticipants() {
  form.value.participantIds = selectedParticipants.value.map(u => u.userId).join(",");
  form.value.participants = selectedParticipants.value.map(u => u.nickName).join(",");
}

/** 编辑回显：根据 ID 串还原已选人员 */
function parseParticipants(row) {
  const idStr = row.participantIds || "";
  const nameStr = row.participants || "";
  const ids = idStr ? idStr.split(",").filter(Boolean) : [];
  const names = nameStr ? nameStr.split(",") : [];
  selectedParticipants.value = ids.map((id, i) => ({ userId: id, nickName: names[i] || "" }));
}

/** 提交（可选直接标记完成） */
function submitForm(completeStatus) {
  proxy.$refs["scheduleRef"].validate(valid => {
    if (!valid) return;
    const payload = { ...form.value };
    if (completeStatus) payload.status = completeStatus;
    submitLoading.value = true;
    if (payload.scheduleId != null) {
      updateOaSchedule(payload).then(() => {
        proxy.$modal.msgSuccess("修改成功");
        dialogVisible.value = false;
        submitLoading.value = false;
        getList();
      }).catch(() => { submitLoading.value = false; });
    } else {
      addOaSchedule(payload).then(() => {
        proxy.$modal.msgSuccess("新增成功");
        dialogVisible.value = false;
        submitLoading.value = false;
        getList();
      }).catch(() => { submitLoading.value = false; });
    }
  });
}

/** 删除 */
function handleDelete(row) {
  const scheduleIds = row.scheduleId || ids.value;
  proxy.$modal.confirm('是否确认删除日程编号为"' + scheduleIds + '"的数据项？').then(() => {
    return delOaSchedule(scheduleIds);
  }).then(() => {
    getList();
    proxy.$modal.msgSuccess("删除成功");
  }).catch(() => {});
}

getList();
</script>

<style scoped>
.schedule-card :deep(.el-card__header) {
  padding: 12px 20px;
}
.card-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
}
.header-left {
  display: flex;
  align-items: center;
}
.page-title {
  font-size: 16px;
  font-weight: 600;
}
.calendar-cell {
  height: 100%;
  min-height: 72px;
  cursor: pointer;
}
.cell-date {
  font-size: 13px;
  font-weight: 500;
  color: #303133;
}
.cell-date.is-today {
  color: #409eff;
  font-weight: 700;
}
.cell-events {
  margin-top: 2px;
}
.event-item {
  display: flex;
  align-items: center;
  gap: 4px;
  color: #fff;
  font-size: 12px;
  line-height: 18px;
  padding: 0 6px;
  border-radius: 3px;
  margin-bottom: 2px;
  overflow: hidden;
  white-space: nowrap;
  text-overflow: ellipsis;
}
.event-time {
  opacity: 0.9;
  flex-shrink: 0;
}
.event-title {
  overflow: hidden;
  text-overflow: ellipsis;
}
.event-more {
  font-size: 12px;
  color: #909399;
  padding-left: 2px;
}
.legend-bar {
  display: flex;
  gap: 16px;
  padding: 8px 4px 0;
}
.legend-item {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  font-size: 12px;
  color: #606266;
}
.legend-dot {
  width: 10px;
  height: 10px;
  border-radius: 2px;
  display: inline-block;
}
.participant-box {
  display: flex;
  align-items: center;
  gap: 8px;
  width: 100%;
}
.participant-tags {
  flex: 1;
  display: flex;
  flex-wrap: wrap;
  gap: 4px;
}
.participant-empty {
  flex: 1;
  color: #c0c4cc;
  font-size: 13px;
}

/* 列表视图撑满剩余高度，分页固定卡片底部 */
.schedule-card {
  flex: 1;
  display: flex;
  flex-direction: column;
}
.schedule-card :deep(.el-card__body) {
  flex: 1;
  display: flex;
  flex-direction: column;
}
.schedule-card :deep(.el-card__body) > div[v-show] {
  flex: 1;
  display: flex;
  flex-direction: column;
}
.schedule-card :deep(.el-table) {
  flex: 1;
  display: flex;
  flex-direction: column;
}
.schedule-card :deep(.el-table .el-table__inner-wrapper) {
  flex: 1;
  display: flex;
  flex-direction: column;
}
.schedule-card :deep(.el-table .el-table__body-wrapper) {
  flex: 1;
}
.schedule-card :deep(.pagination-container) {
  margin-top: 0;
  padding: 10px 0 0;
  border-top: 1px solid var(--el-border-color-lighter);
  flex-shrink: 0;
}
</style>
