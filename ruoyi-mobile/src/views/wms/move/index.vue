<template>
  <div class="wms-page edop-dark-page">
    <PageHeader
      title="调拨 / 移库"
      :subtitle="total ? `共 ${total} 张调拨单` : '仓库间调拨与库位移动'"
      fallback="/wms"
    >
      <template #extra>
        <button type="button" class="wms-create-btn" @click="openCreate">
          <van-icon name="plus" size="13" />
          新建
        </button>
        <button
          type="button"
          class="wms-filter-btn"
          :class="{ active: showFilter || !!filterMaterialName.trim() }"
          @click="showFilter = !showFilter"
        >
          <van-icon name="filter-o" size="14" />
          筛选
        </button>
      </template>
    </PageHeader>

    <div class="wms-content">
      <div v-if="showFilter" class="wms-filter-panel">
        <label class="wms-field">
          <span>物料</span>
          <input
            v-model="filterMaterialName"
            type="search"
            placeholder="物料名称 / 编码关键字"
            @keyup.enter="applyFilter"
          />
        </label>
        <div class="wms-filter-actions">
          <button type="button" class="wms-btn" @click="resetFilter">重置</button>
          <button type="button" class="wms-btn primary" @click="applyFilter">查询</button>
        </div>
      </div>

      <div class="wms-chips">
        <button
          v-for="chip in statusChips"
          :key="chip.value"
          type="button"
          class="wms-chip"
          :class="{ active: status === chip.value }"
          @click="changeStatus(chip.value)"
        >
          {{ chip.label }}
        </button>
      </div>

      <van-pull-refresh v-model="refreshing" @refresh="refresh">
        <van-list
          v-model:loading="loading"
          :finished="finished"
          :immediate-check="false"
          :finished-text="rows.length ? '没有更多了' : ''"
          @load="load"
        >
          <div class="wms-list">
            <div
              v-for="row in rows"
              :key="row.moveId"
              class="move-card edop-panel"
              role="button"
              tabindex="0"
              @click="router.push(`/wms/move/${row.moveId}`)"
            >
              <div class="move-head">
                <span class="move-no wms-mono">{{ row.moveNo }}</span>
                <span class="wms-tag" :style="tagStyle(statusMeta(row.status))">
                  {{ statusMeta(row.status).label }}
                </span>
              </div>
              <div class="move-material">
                <span class="mat-name">{{ row.materialName || '-' }}</span>
                <span class="mat-code wms-mono">{{ row.materialCode }}</span>
              </div>
              <div class="move-route">
                <div class="r-side">
                  <span class="r-cap">源</span>
                  <span class="r-wh">{{ row.fromWarehouseName || '-' }}</span>
                  <span v-if="row.fromLocationName" class="r-loc wms-mono">{{ row.fromLocationName }}</span>
                </div>
                <div class="r-mid">
                  <van-icon name="arrow" size="14" />
                  <span class="r-qty">{{ formatQty(row.moveQty) }}</span>
                </div>
                <div class="r-side right">
                  <span class="r-cap">目标</span>
                  <span class="r-wh">{{ row.toWarehouseName || '-' }}</span>
                  <span v-if="row.toLocationName" class="r-loc wms-mono">{{ row.toLocationName }}</span>
                </div>
              </div>
              <div class="move-foot">
                <span>数量 <b>{{ formatQty(row.moveQty) }}</b></span>
                <span v-if="row.batchNo">批次 {{ row.batchNo }}</span>
                <span
                  class="move-actions"
                  v-if="['0', '1', '3', '4'].includes(String(row.status))"
                >
                  <button
                    v-if="row.status === '0'"
                    type="button"
                    class="mini-btn edop-btn edop-btn--sm edop-btn--tonal"
                    @click="approve(row)"
                  >
                    审批
                  </button>
                  <button
                    v-if="row.status === '1'"
                    type="button"
                    class="mini-btn edop-btn edop-btn--sm edop-btn--success-ghost"
                    @click="execute(row)"
                  >
                    执行
                  </button>
                  <button
                    v-if="row.status === '0' || row.status === '1'"
                    type="button"
                    class="mini-btn edop-btn edop-btn--sm edop-btn--reject"
                    @click="voidOrder(row)"
                  >
                    作废
                  </button>
                  <!-- PC 状态 0/3/4 可删除，移动端同口径 -->
                  <button
                    v-if="row.status === '0' || row.status === '3' || row.status === '4'"
                    type="button"
                    class="mini-btn edop-btn edop-btn--sm edop-btn--ghost"
                    @click="deleteOrder(row)"
                  >
                    删除
                  </button>
                </span>
              </div>
            </div>
          </div>
        </van-list>

        <AppState v-if="!rows.length && (loading || !loaded)" type="loading" text="加载调拨单" />
        <AppState
          v-else-if="!rows.length && error"
          type="error"
          :text="errorText"
          @retry="retry"
        />
        <AppState v-else-if="!rows.length && loaded" type="empty" text="暂无调拨单" />
      </van-pull-refresh>
    </div>

    <van-popup
      v-model:show="createOpen"
      position="bottom"
      round
      class="wms-sheet-popup"
      :style="{ maxHeight: '90vh' }"
    >
      <div class="create-sheet">
        <div class="sheet-head">
          <div>
            <h3 class="sheet-title">新建调拨单</h3>
            <p class="sheet-sub">提交后进入待审批，审批通过后执行</p>
          </div>
          <button type="button" class="sheet-close" @click="createOpen = false">
            <van-icon name="cross" size="16" />
          </button>
        </div>

        <div class="sheet-body">
          <!-- 路线选择器：源仓库 / 交换 / 目标仓库 -->
          <div class="rp">
            <button type="button" class="rp-side" @click="sourceOpen = true">
              <span class="rp-cap">源仓库<i class="req">*</i></span>
              <span class="rp-val" :class="{ placeholder: !source }">
                <span>{{ source?.warehouseName || '请选择源仓库' }}</span>
                <TileIcon class="rp-ico" name="i-arrow" />
              </span>
              <span class="rp-sub">{{ sourceSub || '\u00A0' }}</span>
            </button>
            <button type="button" class="rp-swap" aria-label="交换源与目标" @click="swapRoute">
              <TileIcon class="rp-swap-ico" name="i-swap" />
            </button>
            <button type="button" class="rp-side right" @click="targetOpen = true">
              <span class="rp-cap">目标仓库<i class="req">*</i></span>
              <span class="rp-val" :class="{ placeholder: !target }">
                <span>{{ target?.warehouseName || '请选择目标仓库' }}</span>
                <TileIcon class="rp-ico" name="i-arrow" />
              </span>
              <span class="rp-sub">{{ targetSub || '\u00A0' }}</span>
            </button>
          </div>

          <button type="button" class="field-row" :disabled="!source" @click="openInventory">
            <span class="field-label">库存物料<i class="req">*</i></span>
            <span class="field-value" :class="{ placeholder: !inventory }">
              {{ inventory ? `${inventory.materialName} · ${inventory.materialCode}` : '请选择源仓库库存' }}
            </span>
            <TileIcon class="field-arrow" name="i-arrow" />
          </button>

          <div v-if="inventory" class="inv-sum">
            <span>批次 <b>{{ inventory.batchNo || '无' }}</b></span>
            <span class="mdot" />
            <span>源库位 <b>{{ inventory.locationName || '默认库位' }}</b></span>
            <span class="mdot" />
            <span>可用 <b>{{ formatQty(inventory.qty) }}{{ inventory.unit ? ` ${inventory.unit}` : '' }}</b></span>
          </div>

          <button
            v-if="target && target.enableLocation === 1"
            type="button"
            class="field-row"
            @click="openTargetLocation"
          >
            <span class="field-label">目标库位<i class="req">*</i></span>
            <span class="field-value" :class="{ placeholder: !targetLocation }">
              {{ targetLocation?.warehouseName || '请选择目标库位' }}
            </span>
            <TileIcon class="field-arrow" name="i-arrow" />
          </button>

          <label class="field-row">
            <span class="field-label">调拨数量<i class="req">*</i></span>
            <input
              v-model="moveQty"
              class="field-input"
              type="number"
              inputmode="decimal"
              min="0"
              :max="inventory?.qty"
              placeholder="0"
            />
            <span v-if="inventory?.unit" class="qty-unit">{{ inventory.unit }}</span>
            <button
              v-if="inventory"
              type="button"
              class="qty-all"
              @click="moveQty = String(Number(inventory.qty) || 0)"
            >
              全部
            </button>
          </label>

          <label class="field-row align-top">
            <span class="field-label">备注</span>
            <textarea v-model="remark" class="field-textarea" rows="2" placeholder="选填，如调拨原因" />
          </label>

          <p class="sheet-note">
            <TileIcon class="note-ico" name="i-info" />
            <span>源仓启用库位、目标仓启用库位，两端库位都需指定；提交时仅校验可用量，执行时才扣减。</span>
          </p>
        </div>

        <div class="sheet-foot">
          <button type="button" class="sheet-btn edop-btn edop-btn--md edop-btn--ghost" @click="createOpen = false">取消</button>
          <button
            type="button"
            class="sheet-btn edop-btn edop-btn--md edop-btn--primary"
            :disabled="submitting"
            @click="submitCreate"
          >
            {{ submitting ? '提交中...' : '提交调拨' }}
          </button>
        </div>
      </div>
    </van-popup>

    <OptionSheet
      v-model="sourceOpen"
      title="选择源仓库"
      :options="warehouseOptions"
      :loading="warehouseLoading"
      :selected-id="source?.warehouseId"
      @select="onSourceSelect"
    />
    <OptionSheet
      v-model="targetOpen"
      title="选择目标仓库"
      :options="targetWarehouseOptions"
      :loading="warehouseLoading"
      :selected-id="target?.warehouseId"
      @select="onTargetSelect"
    />
    <OptionSheet
      v-model="inventoryOpen"
      title="选择库存物料"
      :options="inventoryOptions"
      :loading="inventoryLoading"
      searchable
      search-placeholder="物料编码 / 名称"
      @search="searchInventory"
      @select="onInventorySelect"
    />
    <OptionSheet
      v-model="locationOpen"
      title="选择目标库位"
      :options="locationOptions"
      :loading="locationLoading"
      :selected-id="targetLocation?.warehouseId"
      @select="onLocationSelect"
    />

    <ApprovalSheet
      v-model="approveOpen"
      title="调拨审批"
      :subtitle="approveRow ? `${approveRow.moveNo} · ${approveRow.materialName || ''}` : ''"
      :loading="approveLoading"
      @submit="onApprovalSubmit"
    />
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { showConfirmDialog, showToast } from 'vant'
import PageHeader from '@/components/base/PageHeader.vue'
import AppState from '@/components/base/AppState.vue'
import TileIcon from '@/components/base/TileIcon.vue'
import OptionSheet from '../components/OptionSheet.vue'
import ApprovalSheet from '../components/ApprovalSheet.vue'
import {
  addMoveOrder,
  approveMoveOrder,
  delMoveOrder,
  executeMoveOrder,
  listInventory,
  listLocations,
  listMoveOrders,
  listWarehouseOptions,
  rejectMoveOrder,
  voidMoveOrder,
  type WmsInventory,
  type WmsLocation,
  type WmsMoveOrder,
  type WmsWarehouseInfo
} from '@/api/wms'
import { moveStatusMap, type DictMeta, type SheetOption } from '../dict'
import { usePagedList } from '@/composables/usePagedList'
import { tonePalette } from '@/utils/tone'

// 支持首页待办提醒等入口带 ?status= 直达对应状态
const route = useRoute()
const router = useRouter()
const queryStatus = String(route.query.status || '')

const statusChips = [
  { label: '全部', value: '' },
  { label: '待审批', value: '0' },
  { label: '已批准', value: '1' },
  { label: '已完成', value: '2' },
  { label: '已作废', value: '3' },
  { label: '已驳回', value: '4' }
]
const status = ref(statusChips.some((item) => item.value === queryStatus) ? queryStatus : '')

const showFilter = ref(false)
const filterMaterialName = ref('')

const createOpen = ref(false)
const submitting = ref(false)
const approveOpen = ref(false)
const approveLoading = ref(false)
const approveRow = ref<WmsMoveOrder | null>(null)

const warehouseLoading = ref(false)
const inventoryLoading = ref(false)
const locationLoading = ref(false)

const warehouses = ref<WmsWarehouseInfo[]>([])
const inventories = ref<WmsInventory[]>([])
const locations = ref<WmsLocation[]>([])

const source = ref<WmsWarehouseInfo | null>(null)
const target = ref<WmsWarehouseInfo | null>(null)
const inventory = ref<WmsInventory | null>(null)
const targetLocation = ref<WmsLocation | null>(null)
const moveQty = ref('')
const remark = ref('')

const sourceOpen = ref(false)
const targetOpen = ref(false)
const inventoryOpen = ref(false)
const locationOpen = ref(false)

const { rows, total, loading, finished, refreshing, error, errorText, loaded, load, refresh, reload, retry } =
  usePagedList<WmsMoveOrder>({
    errorFallback: '调拨单加载失败，请稍后重试',
    fetch: (query) =>
      listMoveOrders({
        ...query,
        ...(status.value ? { status: status.value } : {}),
        ...(filterMaterialName.value.trim()
          ? { materialName: filterMaterialName.value.trim() }
          : {})
      })
  })

const warehouseOptions = computed<SheetOption[]>(() =>
  warehouses.value.map((item) => ({
    id: item.warehouseId,
    title: item.warehouseName || '-',
    subtitle: item.warehouseCode || '',
    extra: item.enableLocation === 1 ? '库位管理' : '仓库级'
  }))
)

// 与 PC 一致：允许同仓库不同库位之间移库（是否合法由库位校验兜底）
const targetWarehouseOptions = computed<SheetOption[]>(() => warehouseOptions.value)

const inventoryOptions = computed<SheetOption[]>(() =>
  inventories.value.map((item) => ({
    id: item.inventoryId,
    title: item.materialName,
    subtitle: [item.materialCode, item.specModel, item.batchNo].filter(Boolean).join(' · '),
    extra: `可用 ${formatQty(item.qty)}`
  }))
)

const locationOptions = computed<SheetOption[]>(() =>
  locations.value.map((item) => ({
    id: item.warehouseId,
    title: item.warehouseName || item.warehouseCode || '-'
  }))
)

// 路线选择器副标题：优先显示已选库位，其次仓库编码
const sourceSub = computed(() => inventory.value?.locationName || source.value?.warehouseCode || '')
const targetSub = computed(
  () => targetLocation.value?.warehouseName || target.value?.warehouseCode || ''
)

function statusMeta(code?: string) {
  return moveStatusMap[String(code)] || { label: '-', tone: 'neutral' as const }
}

// 曜石语义标签色（与设计稿 tag 底 14% 口径一致）
const obsidianTagPalette: Record<string, { color: string; background: string }> = {
  danger: { color: '#E48375', background: 'rgba(228, 131, 117, 0.14)' },
  warning: { color: '#DDA65C', background: 'rgba(221, 166, 92, 0.14)' },
  success: { color: '#5DBB8A', background: 'rgba(93, 187, 138, 0.14)' },
  primary: { color: '#8CB6F0', background: 'rgba(110, 159, 232, 0.14)' },
  neutral: { color: 'rgba(255, 255, 255, 0.62)', background: 'rgba(255, 255, 255, 0.08)' }
}

function tagStyle(meta: DictMeta) {
  const hit = obsidianTagPalette[meta.tone] || tonePalette[meta.tone] || tonePalette.neutral
  return { color: hit.color, background: hit.background }
}

function formatQty(value?: number | string | null) {
  const num = Number(value)
  if (!Number.isFinite(num)) return '0'
  return num.toLocaleString('zh-CN', { maximumFractionDigits: 2 })
}

function changeStatus(value: string) {
  if (status.value === value) return
  status.value = value
  reload()
}

function applyFilter() {
  showFilter.value = false
  reload()
}

function resetFilter() {
  filterMaterialName.value = ''
  reload()
}

async function loadWarehouses() {
  warehouseLoading.value = true
  try {
    const res = await listWarehouseOptions({ pageNum: 1, pageSize: 999, status: '0' })
    warehouses.value = (res.rows || []).filter((item) => !!item.warehouseId)
  } catch {
    warehouses.value = []
  } finally {
    warehouseLoading.value = false
  }
}

function openCreate() {
  resetCreate()
  createOpen.value = true
  if (!warehouses.value.length) void loadWarehouses()
}

function resetCreate() {
  source.value = null
  target.value = null
  inventory.value = null
  targetLocation.value = null
  moveQty.value = ''
  remark.value = ''
  inventories.value = []
  locations.value = []
}

async function onSourceSelect(option: SheetOption) {
  const picked = warehouses.value.find((item) => item.warehouseId === Number(option.id)) || null
  if (source.value?.warehouseId !== picked?.warehouseId) {
    inventory.value = null
    moveQty.value = ''
    inventories.value = []
  }
  source.value = picked
  if (target.value?.warehouseId === picked?.warehouseId) {
    target.value = null
    targetLocation.value = null
  }
}

async function onTargetSelect(option: SheetOption) {
  const picked = warehouses.value.find((item) => item.warehouseId === Number(option.id)) || null
  target.value = picked
  targetLocation.value = null
  locations.value = []
  if (picked && picked.enableLocation === 1) {
    void loadLocations(picked.warehouseId)
  }
}

function swapRoute() {
  if (!source.value && !target.value) return
  const prevSource = source.value
  const prevTarget = target.value
  // 源仓库变化：已选库存属于原源仓，需要清空
  if (prevSource?.warehouseId !== prevTarget?.warehouseId) {
    inventory.value = null
    moveQty.value = ''
    inventories.value = []
  }
  source.value = prevTarget
  target.value = prevSource
  // 与源/目标选择口径一致：源与目标为同一仓库时清空目标
  if (source.value && target.value && source.value.warehouseId === target.value.warehouseId) {
    target.value = null
  }
  targetLocation.value = null
  locations.value = []
  if (target.value && target.value.enableLocation === 1) {
    void loadLocations(target.value.warehouseId)
  }
}

async function loadLocations(warehouseId: number) {
  locationLoading.value = true
  try {
    const res = await listLocations({ warehouseId, pageNum: 1, pageSize: 999 })
    locations.value = res.rows || []
  } catch {
    locations.value = []
  } finally {
    locationLoading.value = false
  }
}

function openTargetLocation() {
  locationOpen.value = true
  if (target.value && !locations.value.length) void loadLocations(target.value.warehouseId)
}

function onLocationSelect(option: SheetOption) {
  targetLocation.value =
    locations.value.find((item) => item.warehouseId === Number(option.id)) || null
}

function openInventory() {
  if (!source.value) {
    showToast('请先选择源仓库')
    return
  }
  inventoryOpen.value = true
  void searchInventory('')
}

async function searchInventory(keyword: string) {
  if (!source.value) return
  inventoryLoading.value = true
  try {
    const base = { pageNum: 1, pageSize: 50, warehouseId: source.value.warehouseId }
    if (!keyword) {
      const res = await listInventory(base)
      inventories.value = res.rows || []
    } else {
      const [byCode, byName] = await Promise.all([
        listInventory({ ...base, materialCode: keyword }),
        listInventory({ ...base, materialName: keyword })
      ])
      const merged = new Map<number, WmsInventory>()
      ;[...(byCode.rows || []), ...(byName.rows || [])].forEach((item) => {
        merged.set(item.inventoryId, item)
      })
      inventories.value = Array.from(merged.values())
    }
  } catch {
    inventories.value = []
  } finally {
    inventoryLoading.value = false
  }
}

function onInventorySelect(option: SheetOption) {
  inventory.value = inventories.value.find((item) => item.inventoryId === Number(option.id)) || null
  moveQty.value = ''
}

async function submitCreate() {
  if (submitting.value) return
  if (!source.value) {
    showToast('请选择源仓库')
    return
  }
  if (!target.value) {
    showToast('请选择目标仓库')
    return
  }
  if (!inventory.value) {
    showToast('请选择库存物料')
    return
  }
  if (target.value.enableLocation === 1 && !targetLocation.value) {
    showToast('请选择目标库位')
    return
  }
  const qty = Number(moveQty.value)
  if (!Number.isFinite(qty) || qty <= 0) {
    showToast('调拨数量必须大于0')
    return
  }
  if (qty > Number(inventory.value.qty) + 0.000001) {
    showToast(`调拨数量不能超过可用库存 ${formatQty(inventory.value.qty)}`)
    return
  }
  const fromLocationId = inventory.value.locationId || 0
  const toLocationId = target.value.enableLocation === 1 ? targetLocation.value?.warehouseId : 0
  if (
    source.value.warehouseId === target.value.warehouseId &&
    Number(fromLocationId) === Number(toLocationId)
  ) {
    showToast('源与目标相同，无需调拨')
    return
  }

  try {
    await showConfirmDialog({
      title: '确认提交调拨单？',
      message: '提交后进入待审批，审批通过后执行才会变更库存。'
    })
  } catch {
    return
  }

  submitting.value = true
  try {
    await addMoveOrder({
      warehouseId: source.value.warehouseId,
      warehouseName: source.value.warehouseName,
      fromWarehouseId: source.value.warehouseId,
      fromWarehouseName: source.value.warehouseName,
      toWarehouseId: target.value.warehouseId,
      toWarehouseName: target.value.warehouseName,
      materialId: inventory.value.materialId,
      materialCode: inventory.value.materialCode,
      materialName: inventory.value.materialName,
      specModel: inventory.value.specModel,
      unit: inventory.value.unit,
      batchNo: inventory.value.batchNo || '',
      fromLocationId,
      fromLocationName: inventory.value.locationName,
      toLocationId,
      toLocationName:
        target.value.enableLocation === 1 ? targetLocation.value?.warehouseName : undefined,
      moveQty: qty,
      remark: remark.value || undefined
    })
    showToast('调拨单已提交，等待审批')
    createOpen.value = false
    reload()
  } catch {
    // 请求拦截器已提示错误
  } finally {
    submitting.value = false
  }
}

function approve(row: WmsMoveOrder) {
  approveRow.value = row
  approveOpen.value = true
}

async function onApprovalSubmit(action: 'pass' | 'reject', opinion: string) {
  if (!approveRow.value || approveLoading.value) return
  approveLoading.value = true
  try {
    if (action === 'pass') {
      await approveMoveOrder(approveRow.value.moveId, opinion)
      showToast('审批通过')
    } else {
      await rejectMoveOrder(approveRow.value.moveId, opinion)
      showToast('已驳回')
    }
    approveOpen.value = false
    reload()
  } catch {
    // 请求拦截器已提示错误
  } finally {
    approveLoading.value = false
  }
}

async function execute(row: WmsMoveOrder) {
  try {
    await showConfirmDialog({
      title: '确认执行调拨？',
      message: '执行后将扣减源库位库存并增加目标库位库存。'
    })
  } catch {
    return
  }
  try {
    await executeMoveOrder(row.moveId)
    showToast('调拨完成')
    reload()
  } catch {
    // 已提示
  }
}

async function voidOrder(row: WmsMoveOrder) {
  try {
    await showConfirmDialog({ title: '确认作废该调拨单？', message: `调拨单 ${row.moveNo}` })
  } catch {
    return
  }
  try {
    await voidMoveOrder(row.moveId)
    showToast('已作废')
    reload()
  } catch {
    // 已提示
  }
}

/** 删除调拨单（与 PC 状态 0/3/4 的「删除」同口径） */
async function deleteOrder(row: WmsMoveOrder) {
  try {
    await showConfirmDialog({
      title: '确认删除',
      message: `确认删除调拨单「${row.moveNo}」？删除后不可恢复。`
    })
  } catch {
    return
  }
  try {
    await delMoveOrder(row.moveId)
    showToast('已删除')
    reload()
  } catch {
    // 已提示
  }
}

onMounted(reload)
</script>

<style scoped lang="scss">
.move-card {
  padding: var(--edop-card-pad) var(--edop-page-x);
}

.move-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: var(--edop-card-gap);
}

.move-no {
  overflow: hidden;
  font-size: var(--edop-font-size-12);
  color: var(--edop-text-on-dark-2);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.move-material {
  margin: 8px 0 0;
  overflow: hidden;
  font-size: var(--edop-font-size-13);
  font-weight: 500;
  color: var(--edop-text-on-dark);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.move-material .wms-mono {
  margin-left: 6px;
  font-size: 10px;
  font-weight: 400;
  color: var(--edop-text-on-dark-3);
}

.move-route {
  display: flex;
  flex-direction: column;
  gap: 5px;
  margin-top: 8px;
  padding: 8px 10px;
  background: rgba(255, 255, 255, 0.035);
  border: 1px solid var(--edop-dark-border-weak);
  border-radius: var(--edop-radius-8);
}

.route-line {
  display: flex;
  align-items: center;
  gap: 6px;
  min-width: 0;
}

.route-label {
  flex: none;
  padding: 1px 5px;
  font-size: 9px;
  color: var(--edop-text-on-dark-3);
  background: rgba(255, 255, 255, 0.06);
  border-radius: var(--edop-radius-circle);
}

.route-label.target {
  color: var(--edop-color-primary-lift);
  background: rgba(110, 159, 232, 0.16);
}

.route-text {
  min-width: 0;
  overflow: hidden;
  font-size: 11px;
  color: var(--edop-text-on-dark);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.move-foot {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 10px;
  margin-top: 8px;
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
}

.move-foot b {
  font-weight: 600;
  color: var(--edop-text-on-dark);
}

.move-actions {
  display: flex;
  gap: 6px;
  margin-left: auto;
}

/* 卡片迷你按钮样式由公共类 edop-btn--sm/-pill/-tonal/-success-ghost/-reject 提供 */

.create-sheet {
  display: flex;
  flex-direction: column;
  max-height: 90vh;
  color: var(--edop-text-on-dark);
}

.sheet-head {
  display: flex;
  flex: none;
  align-items: flex-start;
  justify-content: space-between;
  gap: var(--edop-space-12);
  padding: 8px var(--edop-page-x) 10px;
}

.sheet-title {
  margin: 0;
  font-size: var(--edop-font-size-16);
  font-weight: 600;
}

.sheet-sub {
  margin: 3px 0 0;
  font-size: 10px;
  color: var(--edop-text-on-dark-3);
}

.sheet-close {
  display: flex;
  flex: none;
  align-items: center;
  justify-content: center;
  width: 28px;
  height: 28px;
  padding: 0;
  color: var(--edop-text-on-dark-2);
  background: var(--edop-dark-surface);
  border: 1px solid var(--edop-dark-border);
  border-radius: var(--edop-radius-circle);
}

.sheet-body {
  flex: 1;
  padding: 0 var(--edop-page-x) var(--edop-card-gap);
  overflow-y: auto;
}

.field-row {
  display: flex;
  align-items: center;
  gap: var(--edop-space-12);
  width: 100%;
  min-height: 44px;
  padding: 8px 0;
  font-family: inherit;
  text-align: left;
  background: none;
  border: none;
  border-bottom: 1px solid var(--edop-dark-border-weak);
}

.field-row.align-top {
  align-items: flex-start;
}

.field-row:disabled {
  opacity: 0.55;
}

.field-label {
  flex: none;
  width: 76px;
  font-size: var(--edop-font-size-12);
  color: var(--edop-text-on-dark-3);
}

.field-value {
  flex: 1;
  min-width: 0;
  overflow: hidden;
  font-size: var(--edop-font-size-13);
  color: var(--edop-text-on-dark);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.field-value.placeholder {
  color: var(--edop-text-on-dark-4);
}

.field-arrow {
  flex: none;
  width: 12px;
  height: 12px;
  color: var(--edop-text-on-dark-4);
}

.field-input,
.field-textarea {
  flex: 1;
  min-width: 0;
  padding: 0;
  font-family: inherit;
  font-size: var(--edop-font-size-13);
  color: var(--edop-text-on-dark);
  background: transparent;
  border: none;
  outline: none;
  color-scheme: dark;
}

.field-textarea {
  resize: none;
  line-height: 1.5;
}

.req {
  margin-left: 2px;
  font-style: normal;
  color: var(--edop-color-danger);
}

.qty-all {
  flex: none;
  padding: 5px 10px;
  font-family: inherit;
  font-size: 11px;
  color: var(--edop-color-primary-lift);
  background: rgba(110, 159, 232, 0.14);
  border: 1px solid rgba(110, 159, 232, 0.32);
  border-radius: var(--edop-radius-circle);
}

.sheet-foot {
  display: flex;
  flex: none;
  justify-content: center;
  gap: var(--edop-space-12);
  padding: 10px var(--edop-space-16) calc(var(--edop-safe-area-bottom) + 10px);
  background: rgba(15, 20, 28, 0.96);
  border-top: 1px solid var(--edop-dark-border-weak);
}

/* 弹层按钮样式由公共类 edop-btn--lg/-block/-ghost/-primary 提供 */

/* ========== 设计基线 V1 对齐（design-preview/wms-move-v1.html） ========== */
.move-card {
  padding: 8px var(--edop-card-pad) 7px;
  overflow: hidden;
  background: var(--edop-surface-1);
  border: 1px solid var(--edop-border);
  border-radius: var(--edop-radius-card);
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);
}

.move-no {
  flex: none;
  font-size: var(--edop-font-sm);
  color: var(--edop-text-1);
}

.move-material {
  display: flex;
  align-items: baseline;
  gap: 5px;
  margin: 4px 0 0;
  min-width: 0;
}

.mat-name {
  flex: none;
  max-width: 62%;
  overflow: hidden;
  font-size: var(--edop-font-size-13);
  font-weight: 500;
  line-height: 1.35;
  color: var(--edop-text-1);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.mat-code {
  flex: 1;
  min-width: 0;
  overflow: hidden;
  font-size: 10px;
  line-height: 1.35;
  color: var(--edop-text-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

/* 源 → 目标 路线块 */
.move-route {
  flex-direction: row;
  align-items: stretch;
  gap: 4px;
  margin-top: 6px;
  padding: 6px var(--edop-card-pad);
  background: var(--edop-dark-surface);
  border: 1px solid var(--edop-dark-border-weak);
  border-radius: var(--edop-radius-10);
}

.r-side {
  flex: 1;
  min-width: 0;
  display: flex;
  flex-direction: column;
  gap: 1px;
}

.r-side.right {
  align-items: flex-end;
  text-align: right;
}

.r-cap {
  font-size: 10px;
  line-height: 1.2;
  color: var(--edop-text-on-dark-4);
}

.r-wh {
  max-width: 100%;
  overflow: hidden;
  font-size: var(--edop-font-sm);
  font-weight: 500;
  line-height: 1.3;
  color: var(--edop-text-1);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.r-loc {
  font-size: 10px;
  line-height: 1.2;
  color: var(--edop-text-3);
}

.r-mid {
  flex: none;
  width: 54px;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: 2px;
  color: var(--edop-color-primary-lift);
}

.r-qty {
  font-size: 10px;
  line-height: 1.2;
  color: var(--edop-color-warning);
  white-space: nowrap;
  font-variant-numeric: tabular-nums;
}

.move-foot {
  gap: 6px;
  margin-top: 6px;
  padding-top: 6px;
  border-top: 1px solid var(--edop-dark-border-weak);
  font-variant-numeric: tabular-nums;
}

.move-foot b {
  font-weight: 500;
  color: var(--edop-text-2);
}

/* 弹层字段行贴近设计稿 */
.field-row {
  gap: 8px;
  min-height: 38px;
  padding: 6px 0;
}

.field-label {
  width: 62px;
  font-size: var(--edop-font-sm);
  line-height: 1.4;
}

.field-value {
  text-align: right;
  font-size: var(--edop-font-size-13);
  line-height: 1.45;
}

.field-input {
  text-align: right;
  font-size: var(--edop-font-md);
  font-weight: 600;
  font-variant-numeric: tabular-nums;
}

.qty-all {
  height: 24px;
  padding: 0 7px;
  font-size: 10px;
  color: var(--edop-color-primary-lift);
  background: rgba(110, 159, 232, 0.12);
  border: 1px solid rgba(110, 159, 232, 0.2);
  border-radius: 6px;
}

/* 路线选择器（源仓库 / 交换 / 目标仓库） */
.rp {
  position: relative;
  display: flex;
  align-items: stretch;
  gap: 6px;
  margin: 8px 0 2px;
  padding: 8px;
  background: rgba(110, 159, 232, 0.05);
  border: 1px solid rgba(110, 159, 232, 0.16);
  border-radius: 12px;
}

.rp-side {
  flex: 1;
  min-width: 0;
  display: flex;
  flex-direction: column;
  gap: 2px;
  padding: 0;
  font-family: inherit;
  text-align: left;
  background: none;
  border: none;
}

.rp-side.right {
  align-items: flex-end;
  text-align: right;
}

.rp-cap {
  font-size: 9.5px;
  line-height: 1.2;
  color: var(--edop-text-4);
}

.rp-val {
  display: flex;
  align-items: center;
  gap: 2px;
  max-width: 100%;
  font-size: 13px;
  font-weight: 500;
  line-height: 1.35;
  color: #ffffff;
}

.rp-val span {
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.rp-val.placeholder {
  color: var(--edop-text-4);
}

.rp-ico {
  flex: none;
  width: 11px;
  height: 11px;
  color: rgba(255, 255, 255, 0.28);
}

.rp-sub {
  max-width: 100%;
  overflow: hidden;
  font-family: ui-monospace, SFMono-Regular, Menlo, Consolas, monospace;
  font-size: 9.5px;
  line-height: 1.2;
  color: var(--edop-text-3);
  white-space: nowrap;
  text-overflow: ellipsis;
}

.rp-swap {
  flex: none;
  align-self: center;
  display: grid;
  place-items: center;
  width: 28px;
  height: 28px;
  padding: 0;
  color: var(--edop-color-primary-lift);
  background: rgba(110, 159, 232, 0.14);
  border: 1px solid rgba(110, 159, 232, 0.26);
  border-radius: 50%;
  transition: transform var(--edop-duration) var(--edop-ease);
}

.rp-swap:active {
  transform: rotate(180deg) scale(0.94);
}

.rp-swap-ico {
  width: 14px;
  height: 14px;
}

/* 选中库存摘要行 */
.inv-sum {
  display: flex;
  align-items: center;
  flex-wrap: wrap;
  gap: 6px;
  margin: 6px 0 0;
  padding: 6px var(--edop-card-pad);
  font-size: 10px;
  line-height: 1.3;
  color: var(--edop-text-3);
  background: rgba(255, 255, 255, 0.035);
  border: 1px solid rgba(255, 255, 255, 0.05);
  border-radius: 9px;
}

.inv-sum b {
  font-weight: 500;
  color: rgba(255, 255, 255, 0.72);
  font-variant-numeric: tabular-nums;
}

.mdot {
  flex: none;
  width: 2px;
  height: 2px;
  background: rgba(255, 255, 255, 0.2);
  border-radius: 50%;
}

.qty-unit {
  flex: none;
  font-size: var(--edop-font-xs);
  color: var(--edop-text-3);
}

/* 表单底部提示条 */
.sheet-note {
  display: flex;
  align-items: flex-start;
  gap: 4px;
  margin: 8px 0 2px;
  font-size: 10px;
  line-height: 1.5;
  color: var(--edop-text-3);
}

.note-ico {
  flex: none;
  width: 11px;
  height: 11px;
  margin-top: 1px;
  color: var(--edop-color-primary-lift);
}
</style>
