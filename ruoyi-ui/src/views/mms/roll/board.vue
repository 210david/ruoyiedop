<template>
  <div ref="boardRef" class="board-container" :class="{ 'is-fullscreen': isFullscreen }">
    <!-- 背景装饰 -->
    <div class="bg-grid"></div>
    <div class="bg-glow bg-glow-1"></div>
    <div class="bg-glow bg-glow-2"></div>

    <!-- 顶部 -->
    <header class="board-header">
      <div class="board-title">
        <span class="board-icon"><el-icon :size="22"><Monitor /></el-icon></span>
        <div>
          <h2>称重打标工位大屏</h2>
          <p class="sub-title">WEIGHING &amp; LABELING BOARD</p>
          <p>{{ deviceName || '全部工位' }} · 数据更新于 {{ lastUpdated }}</p>
        </div>
      </div>
      <div class="board-actions">
        <span class="clock"><span class="clock-time">{{ currentTime }}</span><span class="clock-date">{{ currentDate }}</span></span>
        <el-select v-model="deviceCode" placeholder="全部工位" clearable filterable class="board-select" style="width: 200px" @change="refresh">
          <el-option v-for="d in devices" :key="d.id" :label="d.deviceName" :value="d.deviceCode" />
        </el-select>
        <button type="button" class="board-btn" :class="{ 'is-spinning': loading }" @click="refresh" title="刷新">
          <el-icon :size="16"><Refresh /></el-icon>
        </button>
        <div class="auto-switch" @click="autoRefresh = !autoRefresh">
          <span class="switch-track" :class="{ 'is-on': autoRefresh }"><span class="switch-thumb"></span></span>
          <span class="switch-label">自动刷新</span>
        </div>
        <button type="button" class="board-btn" @click="toggleFullscreen" :title="isFullscreen ? '退出全屏' : '全屏'">
          <svg-icon :icon-class="isFullscreen ? 'exit-fullscreen' : 'fullscreen'" />
        </button>
      </div>
      <div class="glow-line"></div>
    </header>

    <!-- 统计卡片 -->
    <section class="stat-grid">
      <div class="stat-card" v-for="card in statCards" :key="card.key">
        <div class="stat-top">
          <span class="stat-chip" :class="card.cls"><el-icon :size="15"><component :is="card.icon" /></el-icon></span>
          <span class="stat-label">{{ card.label }}</span>
        </div>
        <div class="stat-value" :class="card.cls">
          <template v-if="card.key === 'rate'">{{ stats.qualifiedRate ?? 0 }}<span class="pct">%</span></template>
          <template v-else>{{ stats[card.key] ?? 0 }}<span class="stat-unit">卷</span></template>
        </div>
        <div class="stat-foot">{{ card.foot }}</div>
      </div>
    </section>

    <!-- 今日卷列表 -->
    <section class="board-table">
      <div class="table-head">
        <h3><el-icon><Tickets /></el-icon> 今日称重记录</h3>
        <span class="table-count">共 {{ todayRolls.length }} 卷</span>
      </div>
      <div class="table-card" v-loading="loading" element-loading-background="rgba(16,24,43,.6)">
        <el-table :data="todayRolls" size="large" class="dark-table" height="100%">
          <el-table-column label="卷码" prop="rollCode" min-width="180" show-overflow-tooltip><template #default="scope"><span class="mono"><span class="live-dot"></span>{{ scope.row.rollCode }}</span></template></el-table-column>
          <el-table-column label="机台" prop="machineNo" width="130" />
          <el-table-column label="班次" prop="shiftNo" width="80" align="center" />
          <el-table-column label="净重kg" prop="netWeight" width="110" align="right"><template #default="scope"><span class="num">{{ scope.row.netWeight }}</span></template></el-table-column>
          <el-table-column label="偏差kg" width="110" align="right"><template #default="scope"><span class="num" :class="deviationClass(scope.row)">{{ formatDeviation(scope.row.judgeDeviation) }}</span></template></el-table-column>
          <el-table-column label="判定" width="150" align="center"><template #default="scope"><span class="judge-badge" :class="judgeBadgeClass(scope.row.judgeResult)">{{ judgeMap[scope.row.judgeResult] || '待判' }}</span></template></el-table-column>
          <el-table-column label="打印" width="100" align="center"><template #default="scope"><span class="print-badge" :class="printBadgeClass(scope.row.printStatus)">{{ printMap[scope.row.printStatus] || '未授权' }}</span></template></el-table-column>
          <el-table-column label="称重时间" prop="weighedTime" width="170" align="center"><template #default="scope"><span class="time">{{ scope.row.weighedTime ? parseTime(scope.row.weighedTime) : '-' }}</span></template></el-table-column>
        </el-table>
        <div v-if="!todayRolls.length && !loading" class="empty-tip">
          <el-icon :size="30"><Tickets /></el-icon>
          <p>今日暂无称重记录</p>
        </div>
      </div>
    </section>
  </div>
</template>

<script setup name="RollBoard">
import { listRoll, boardStats, listDevices } from "@/api/mms/roll";
import { Monitor, Refresh, Odometer, CircleCheck, Warning, CircleClose, TrendCharts, Tickets } from '@element-plus/icons-vue'
import { useFullscreen } from '@vueuse/core'

const { proxy } = getCurrentInstance();
const route = useRoute();

const boardRef = ref(null);
const { isFullscreen, toggle: toggleFullscreen } = useFullscreen(boardRef);

const deviceCode = ref(route.query.deviceCode || '');
const deviceName = ref('');
const devices = ref([]);
const stats = ref({});
const todayRolls = ref([]);
const loading = ref(false);
const autoRefresh = ref(true);
const lastUpdated = ref(proxy.parseTime(new Date(), '{y}-{m}-{d} {h}:{i}:{s}'));
const now = ref(new Date());
let timer = null;
let clockTimer = null;

const judgeMap = { '0': '待判', '1': '合格', '2': '超内控在国标内', '3': '不合格' };
const printMap = { '0': '未授权', '1': '已授权', '2': '已打印', '3': '补打', '4': '已作废' };

const statCards = [
  { key: 'weighed', label: '今日称重', foot: '全部工位称重总量', icon: Odometer, cls: '' },
  { key: 'qualified', label: '合格', foot: '内控标准内正常放行', icon: CircleCheck, cls: 'ok' },
  { key: 'warn', label: '超内控待复检', foot: '超内控在国标内，黄牌提示', icon: Warning, cls: 'warn' },
  { key: 'reject', label: '不合格禁打', foot: '超国标，全链路禁打', icon: CircleClose, cls: 'danger' },
  { key: 'rate', label: '一次合格率', foot: '净重自动判定', icon: TrendCharts, cls: 'rate' }
];

const currentDate = computed(() => proxy.parseTime(now.value, '{y}-{m}-{d} {w}'));
const currentTime = computed(() => proxy.parseTime(now.value, '{h}:{i}:{s}'));

function judgeBadgeClass(result) {
  return { '1': 'is-ok', '2': 'is-warn', '3': 'is-danger' }[result] || 'is-pending';
}

function printBadgeClass(status) {
  return { '2': 'is-printed', '3': 'is-printed' }[status] || 'is-muted';
}

function deviationClass(row) {
  return { '1': 'is-ok-num', '2': 'is-warn-num', '3': 'is-danger-num' }[row.judgeResult] || '';
}

function formatDeviation(val) {
  if (val === null || val === undefined || val === '') return '—';
  const num = Number(val);
  return (num > 0 ? '+' : '') + num.toFixed(3);
}

function refresh() {
  loading.value = true;
  boardStats(deviceCode.value || undefined).then(response => {
    stats.value = response.data || {};
    if (deviceCode.value) {
      const d = devices.value.find(item => item.deviceCode === deviceCode.value);
      deviceName.value = d ? d.deviceName : deviceCode.value;
    } else {
      deviceName.value = '';
    }
    lastUpdated.value = proxy.parseTime(new Date(), '{y}-{m}-{d} {h}:{i}:{s}');
    loading.value = false;
  });
  listRoll({ pageNum: 1, pageSize: 20, deviceCode: deviceCode.value || undefined, params: {
    beginTime: proxy.parseTime(new Date(), '{y}-{m}-{d}'),
    endTime: proxy.parseTime(new Date(), '{y}-{m}-{d}')
  } }).then(response => {
    todayRolls.value = response.rows || [];
  });
}

function startTimer() {
  stopTimer();
  timer = setInterval(refresh, 10000);
}

function stopTimer() {
  if (timer) { clearInterval(timer); timer = null; }
}

watch(autoRefresh, val => (val ? startTimer() : stopTimer()));
watch(deviceCode, refresh);

onMounted(() => {
  listDevices().then(response => {
    devices.value = response.data || [];
    refresh();
  });
  if (autoRefresh.value) { startTimer(); }
  clockTimer = setInterval(() => { now.value = new Date(); }, 1000);
});

onBeforeUnmount(() => {
  stopTimer();
  if (clockTimer) { clearInterval(clockTimer); clockTimer = null; }
});
</script>

<style scoped>
.board-container {
  position: relative;
  display: flex;
  flex-direction: column;
  min-height: calc(100vh - 84px);
  margin: -10px;
  padding: 22px 28px 26px;
  background: linear-gradient(160deg, #0a1020 0%, #121c36 55%, #0a1020 100%);
  color: #c8d3e8;
  overflow: hidden;
}
.board-container.is-fullscreen { min-height: 100vh; }

/* ===== 背景装饰 ===== */
.bg-grid {
  position: absolute; inset: 0; pointer-events: none;
  background-image: linear-gradient(rgba(255,255,255,.03) 1px, transparent 1px), linear-gradient(90deg, rgba(255,255,255,.03) 1px, transparent 1px);
  background-size: 44px 44px;
  mask-image: radial-gradient(ellipse 90% 70% at 50% 0%, #000 40%, transparent 100%);
}
.bg-glow { position: absolute; border-radius: 50%; filter: blur(90px); pointer-events: none; }
.bg-glow-1 { width: 480px; height: 320px; top: -140px; right: 6%; background: rgba(64, 158, 255, 0.13); }
.bg-glow-2 { width: 420px; height: 300px; bottom: -160px; left: 4%; background: rgba(79, 70, 229, 0.10); }

.board-header { position: relative; display: flex; justify-content: space-between; align-items: center; margin-bottom: 20px; flex-wrap: wrap; gap: 12px; }
.glow-line { position: absolute; left: 0; right: 0; bottom: -10px; height: 1px; background: linear-gradient(90deg, rgba(64,158,255,.7), rgba(64,158,255,.08) 55%, transparent); }

/* ===== 顶部标题 ===== */
.board-title { display: flex; align-items: center; gap: 14px; }
.board-title h2 { margin: 0; color: #fff; font-size: 22px; letter-spacing: 2px; text-shadow: 0 0 18px rgba(64, 158, 255, 0.45); }
.sub-title { margin: 2px 0 0 !important; color: rgba(64, 158, 255, 0.75) !important; font-size: 10px !important; letter-spacing: 3px; }
.board-title p { margin: 3px 0 0; color: #7f8db0; font-size: 13px; }
.board-icon { display: flex; align-items: center; justify-content: center; width: 44px; height: 44px; border-radius: 10px; background: rgba(64, 158, 255, 0.18); color: #409eff; box-shadow: 0 0 0 1px rgba(64, 158, 255, 0.25) inset, 0 0 22px rgba(64, 158, 255, 0.25); }

/* ===== 顶部操作区 ===== */
.board-actions { position: relative; display: flex; align-items: center; gap: 14px; z-index: 1; }
.clock { display: flex; flex-direction: column; align-items: flex-end; line-height: 1.2; }
.clock-time { font-size: 18px; font-weight: 600; color: #dfe6f3; font-feature-settings: "tnum" 1; letter-spacing: 1px; }
.clock-date { font-size: 12px; color: #7f8db0; }
.board-actions :deep(.el-select__wrapper) { background: rgba(255, 255, 255, 0.08); box-shadow: 0 0 0 1px rgba(255, 255, 255, 0.18) inset; min-height: 34px; }
.board-actions :deep(.el-select__wrapper.is-hovering) { box-shadow: 0 0 0 1px rgba(64, 158, 255, 0.55) inset; }
.board-actions :deep(.el-select__placeholder) { color: #dfe6f3; }
.board-actions :deep(.el-select__selected-item) { color: #dfe6f3; }
.board-actions :deep(.el-select__suffix) { color: #7f8db0; }
.board-btn { display: flex; align-items: center; justify-content: center; width: 34px; height: 34px; border-radius: 8px; border: 1px solid rgba(255, 255, 255, 0.18); background: rgba(255, 255, 255, 0.08); color: #dfe6f3; cursor: pointer; transition: all .15s; }
.board-btn:hover { background: rgba(64, 158, 255, 0.2); border-color: rgba(64, 158, 255, 0.5); color: #fff; }
.board-btn .svg-icon { width: 16px; height: 16px; }
.board-btn.is-spinning .el-icon { animation: spin 1s linear infinite; }
@keyframes spin { from { transform: rotate(0deg); } to { transform: rotate(360deg); } }
.auto-switch { display: flex; align-items: center; gap: 8px; cursor: pointer; user-select: none; }
.switch-track { position: relative; width: 38px; height: 20px; border-radius: 999px; background: rgba(255, 255, 255, 0.15); transition: background .2s; }
.switch-track.is-on { background: #409eff; box-shadow: 0 0 12px rgba(64, 158, 255, 0.45); }
.switch-thumb { position: absolute; top: 2px; left: 2px; width: 16px; height: 16px; border-radius: 50%; background: #fff; transition: left .2s; }
.switch-track.is-on .switch-thumb { left: 20px; }
.switch-label { font-size: 13px; color: #9fb0d0; }

/* ===== 统计卡片 ===== */
.stat-grid { position: relative; display: grid; grid-template-columns: repeat(5, 1fr); gap: 16px; margin-bottom: 22px; }
.stat-card { position: relative; padding: 16px 18px; border-radius: 14px; background: rgba(255, 255, 255, 0.05); border: 1px solid rgba(255, 255, 255, 0.09); box-shadow: 0 6px 18px -8px rgba(0, 0, 0, 0.45); overflow: hidden; transition: transform .2s, border-color .2s, box-shadow .2s; }
.stat-card:hover { transform: translateY(-2px); border-color: rgba(64, 158, 255, 0.35); box-shadow: 0 10px 24px -8px rgba(64, 158, 255, 0.25); }
.stat-card::after { content: ''; position: absolute; top: 0; left: 0; right: 0; height: 3px; background: linear-gradient(90deg, #5c6b8a, transparent); }
.stat-card.ok::after { background: linear-gradient(90deg, #67c23a, transparent); }
.stat-card.warn::after { background: linear-gradient(90deg, #e6a23c, transparent); }
.stat-card.danger::after { background: linear-gradient(90deg, #f56c6c, transparent); }
.stat-card.rate::after { background: linear-gradient(90deg, #409eff, transparent); }
.stat-top { display: flex; align-items: center; gap: 8px; }
.stat-chip { display: flex; align-items: center; justify-content: center; width: 26px; height: 26px; border-radius: 8px; background: rgba(255, 255, 255, 0.08); color: #9fb0d0; }
.stat-chip.ok { color: #67c23a; background: rgba(103, 194, 58, 0.15); }
.stat-chip.warn { color: #e6a23c; background: rgba(230, 162, 60, 0.15); }
.stat-chip.danger { color: #f56c6c; background: rgba(245, 108, 108, 0.15); }
.stat-chip.rate { color: #409eff; background: rgba(64, 158, 255, 0.15); }
.stat-label { font-size: 13px; color: #9fb0d0; }
.stat-value { font-size: 38px; font-weight: 700; color: #fff; line-height: 1.15; margin-top: 10px; font-feature-settings: "tnum" 1; }
.stat-value.ok { text-shadow: 0 0 16px rgba(103, 194, 58, 0.35); }
.stat-value.warn { text-shadow: 0 0 16px rgba(230, 162, 60, 0.35); }
.stat-value.danger { text-shadow: 0 0 16px rgba(245, 108, 108, 0.35); }
.stat-value.rate { color: #409eff; text-shadow: 0 0 18px rgba(64, 158, 255, 0.5); }
.stat-value .stat-unit { font-size: 13px; font-weight: 400; color: #64708f; margin-left: 8px; }
.stat-value .pct { font-size: 18px; margin-left: 2px; }
.stat-foot { font-size: 12px; color: #64708f; margin-top: 6px; }

/* ===== 今日记录 ===== */
.table-head { display: flex; align-items: center; justify-content: space-between; margin-bottom: 12px; }
.table-head h3 { display: flex; align-items: center; gap: 8px; color: #dfe6f3; font-size: 15px; margin: 0; }
.table-count { font-size: 12px; color: #64708f; }
.table-card { position: relative; height: calc(100vh - 460px); min-height: 320px; border-radius: 12px; overflow: hidden; border: 1px solid rgba(255, 255, 255, 0.09); background: rgba(255, 255, 255, 0.03); }
.board-container.is-fullscreen .table-card { flex: 1; height: auto; min-height: 0; }

/* 强制覆盖全局 ruoyi.scss 的表头白底 */
.dark-table { --el-table-bg-color: transparent; --el-table-tr-bg-color: transparent; --el-table-header-text-color: #9fb0d0; --el-table-text-color: #dfe6f3; --el-table-border-color: rgba(255, 255, 255, 0.07); --el-table-row-hover-bg-color: rgba(64, 158, 255, 0.08); }
.dark-table :deep(.el-table__header-wrapper th),
.dark-table :deep(.el-table__fixed-header-wrapper th) { background-color: rgba(255, 255, 255, 0.06) !important; color: #9fb0d0 !important; height: 44px; font-size: 13px; letter-spacing: .04em; }
.dark-table :deep(.el-table__body td) { padding: 13px 0; background-color: transparent; }
.dark-table :deep(.el-table__body tr) { background-color: transparent; }
.dark-table :deep(.el-table__body tr.el-table__row:nth-child(even) td) { background-color: rgba(255, 255, 255, 0.02); }
.dark-table :deep(.el-table__inner-wrapper::before),
.dark-table :deep(.el-table__border-left-patch) { display: none; }
.dark-table :deep(.el-scrollbar__bar) { opacity: 0.3; }

.mono { font-family: ui-monospace, "JetBrains Mono", Menlo, monospace; font-size: 14px; color: #e6ecf8; letter-spacing: .01em; display: inline-flex; align-items: center; }
.live-dot { width: 6px; height: 6px; border-radius: 50%; background: #67c23a; box-shadow: 0 0 8px rgba(103, 194, 58, 0.8); margin-right: 10px; animation: pulse 2s ease-in-out infinite; }
@keyframes pulse { 0%, 100% { opacity: 1; } 50% { opacity: 0.35; } }
.num { font-feature-settings: "tnum" 1; font-variant-numeric: tabular-nums; }
.num.is-ok-num { color: #95d475; }
.num.is-warn-num { color: #eebe77; }
.num.is-danger-num { color: #f89898; }
.judge-badge { display: inline-flex; align-items: center; padding: 4px 12px; border-radius: 999px; font-size: 12px; font-weight: 600; line-height: 1; }
.judge-badge.is-pending { background: rgba(159, 176, 208, 0.15); color: #9fb0d0; }
.judge-badge.is-ok { background: rgba(103, 194, 58, 0.18); color: #95d475; }
.judge-badge.is-warn { background: rgba(230, 162, 60, 0.18); color: #eebe77; }
.judge-badge.is-danger { background: rgba(245, 108, 108, 0.18); color: #f89898; }
.print-badge { display: inline-flex; align-items: center; padding: 3px 10px; border-radius: 999px; font-size: 12px; line-height: 1; background: rgba(159, 176, 208, 0.12); color: #9fb0d0; }
.print-badge.is-printed { background: rgba(64, 158, 255, 0.15); color: #79bbff; }
.time { color: #9fb0d0; font-size: 13px; font-feature-settings: "tnum" 1; }
.empty-tip { position: absolute; inset: 0; display: flex; flex-direction: column; align-items: center; justify-content: center; color: #64708f; }
.empty-tip p { margin: 10px 0 0; font-size: 13px; }

/* ===== 响应式 ===== */
@media (max-width: 1200px) { .stat-grid { grid-template-columns: repeat(3, 1fr); } }
@media (max-width: 760px) { .stat-grid { grid-template-columns: repeat(2, 1fr); } }
</style>
