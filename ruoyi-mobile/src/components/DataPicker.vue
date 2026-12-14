<template>
  <van-popup
    :show="visible"
    position="bottom"
    round
    class="picker-popup"
    :style="{ height: '72%' }"
    @update:show="emit('update:visible', $event)"
  >
    <div class="picker-head">
      <span class="picker-title">{{ title }}</span>
      <van-icon name="cross" size="16" class="picker-close" @click="emit('update:visible', false)" />
    </div>

    <div class="picker-search">
      <van-search
        v-model="keyword"
        :placeholder="searchPlaceholder"
        shape="round"
        background="transparent"
        @update:model-value="onKeyword"
      />
    </div>

    <div class="picker-body">
      <div v-if="loading" class="picker-state">加载中...</div>
      <div v-else-if="!rows.length" class="picker-state">暂无可选数据</div>
      <div v-else class="picker-list">
        <button
          v-for="row in rows"
          :key="row.depth + '-' + row.id"
          type="button"
          class="picker-row"
          :style="{ paddingLeft: 14 + row.depth * 16 + 'px' }"
          @click="toggle(row)"
        >
          <span class="picker-main">
            <span class="picker-name">{{ row.name }}</span>
            <span v-if="row.sub" class="picker-sub">{{ row.sub }}</span>
          </span>
          <van-icon v-if="isChecked(row.id)" name="success" size="16" class="picker-check" />
        </button>
      </div>
    </div>

    <div v-if="multiple" class="picker-footer">
      <span class="picker-count">已选 {{ checked.length }} 项</span>
      <button type="button" class="picker-ok edop-btn edop-btn--md edop-btn--success" :disabled="!checked.length" @click="confirmMultiple">
        确定
      </button>
    </div>
  </van-popup>
</template>

<script lang="ts">
/** 选择结果项（confirm 事件载荷），供 DynForm / 业务页复用 */
export interface PickerItem {
  id: number | string
  name: string
  sub?: string
}
</script>

<script setup lang="ts">
import { computed, ref, watch } from 'vue'
import { get } from '@/utils/request'
import { listFlowUsers } from '@/api/flow'
import { listMaterialOptions, listSupplierOptions, listWarehouseOptions } from '@/api/wms'

interface PickerRow extends PickerItem {
  depth: number
}

const props = withDefaults(
  defineProps<{
    visible: boolean
    /** 数据源 key（与 PC FormBrowse BROWSE_SOURCES 对齐的移动端子集） */
    source: string
    title?: string
    multiple?: boolean
    /** 回显已选 ID */
    selectedIds?: (number | string)[]
  }>(),
  { title: '', multiple: false, selectedIds: () => [] }
)

const emit = defineEmits<{
  (e: 'update:visible', value: boolean): void
  (e: 'confirm', items: PickerItem[]): void
}>()

/**
 * 数据源注册表：与 PC 各 Picker 的后端接口同源（普通用户已实测可用）。
 * remoteSearch=true 时关键词走服务端查询，否则前端过滤（含 dept 树展开）。
 */
const SOURCES: Record<
  string,
  {
    label: string
    remoteSearch?: boolean
    searchPlaceholder?: string
    load: (keyword: string) => Promise<PickerRow[]>
  }
> = {
  user: {
    label: '人员',
    remoteSearch: true,
    searchPlaceholder: '姓名 / 账号',
    load: async (kw) => {
      const res = await listFlowUsers(kw || undefined)
      const list = Array.isArray(res) ? res : res.data || []
      return (list as any[]).map((u) => ({
        id: u.userId,
        name: u.nickName || u.userName || String(u.userId),
        sub: [u.deptName, u.postName].filter(Boolean).join(' · '),
        depth: 0
      }))
    }
  },
  dept: {
    label: '部门',
    searchPlaceholder: '部门名称',
    load: async () => {
      const res = await get<any[]>('/flowable/picker/depts')
      const tree = Array.isArray(res) ? res : res.data || []
      const out: PickerRow[] = []
      const walk = (nodes: any[], depth: number) => {
        for (const node of nodes || []) {
          out.push({ id: node.id, name: node.label || node.name, depth })
          if (node.children?.length) walk(node.children, depth + 1)
        }
      }
      walk(tree, 0)
      return out
    }
  },
  post: {
    label: '岗位',
    remoteSearch: true,
    searchPlaceholder: '岗位名称',
    load: async (kw) => {
      const res = await get<any[]>('/system/post/list', { pageNum: 1, pageSize: 200, postName: kw || undefined })
      return (res.rows || []).map((p: any) => ({
        id: p.postId,
        name: p.postName,
        sub: p.postCode || '',
        depth: 0
      }))
    }
  },
  oaSeal: {
    label: '印章',
    searchPlaceholder: '印章名称',
    load: async () => {
      const res = await get<any[]>('/oa/seal/pickerList', { pageNum: 1, pageSize: 100 })
      return (res.rows || []).map((s: any) => ({
        id: s.sealId,
        name: s.sealName,
        sub: [s.sealType, s.keeperName].filter(Boolean).join(' · '),
        depth: 0
      }))
    }
  },
  oaVehicle: {
    label: '车辆',
    searchPlaceholder: '车牌号',
    load: async () => {
      const res = await get<any[]>('/oa/vehicle/pickerList', { pageNum: 1, pageSize: 100 })
      return (res.rows || []).map((v: any) => ({
        id: v.vehicleId,
        name: v.plateNo,
        sub: [v.vehicleType, v.brandModel].filter(Boolean).join(' · '),
        depth: 0
      }))
    }
  },
  oaDriver: {
    label: '司机',
    searchPlaceholder: '司机姓名',
    load: async () => {
      const res = await get<any[]>('/oa/driver/pickerList', { pageNum: 1, pageSize: 100 })
      return (res.rows || []).map((d: any) => ({
        id: d.driverId,
        name: d.driverName,
        sub: [d.phone, d.licenseType].filter(Boolean).join(' · '),
        depth: 0
      }))
    }
  },
  project: {
    label: '项目',
    remoteSearch: true,
    searchPlaceholder: '项目名称',
    load: async (kw) => {
      const res = await get<any[]>('/bid/project/list', { pageNum: 1, pageSize: 50, projectName: kw || undefined })
      return (res.rows || []).map((p: any) => ({
        id: p.projectId,
        name: p.projectName || p.bidNo,
        sub: p.bidNo && p.projectName ? p.bidNo : '',
        depth: 0
      }))
    }
  },
  warehouse: {
    label: '仓库',
    remoteSearch: true,
    searchPlaceholder: '仓库名称',
    load: async (kw) => {
      const res = await listWarehouseOptions({ pageNum: 1, pageSize: 200, status: '0', warehouseName: kw || undefined } as any)
      return (res.rows || []).map((w: any) => ({
        id: w.warehouseId,
        name: w.warehouseName,
        sub: w.warehouseCode || '',
        depth: 0
      }))
    }
  },
  material: {
    label: '物料',
    remoteSearch: true,
    searchPlaceholder: '物料编码 / 名称',
    load: async (kw) => {
      const base = { pageNum: 1, pageSize: 50, status: '0' }
      const res = kw
        ? await listMaterialOptions({ ...base, materialName: kw } as any)
        : await listMaterialOptions(base)
      return (res.rows || []).map((m: any) => ({
        id: m.materialId,
        name: m.materialName,
        sub: [m.materialCode, m.specModel].filter(Boolean).join(' · '),
        depth: 0
      }))
    }
  },
  supplier: {
    label: '供应商',
    remoteSearch: true,
    searchPlaceholder: '供应商名称',
    load: async (kw) => {
      const res = await listSupplierOptions({
        pageNum: 1,
        pageSize: 50,
        status: '0',
        supplierName: kw || undefined
      } as any)
      return (res.rows || []).map((s: any) => ({
        id: s.supplierId,
        name: s.supplierName,
        sub: s.supplierCode || '',
        depth: 0
      }))
    }
  },
  customer: {
    label: '客户',
    remoteSearch: true,
    searchPlaceholder: '客户名称',
    load: async (kw) => {
      const res = await get<any[]>('/mk/customer/list', { pageNum: 1, pageSize: 50, customerName: kw || undefined })
      return (res.rows || []).map((c: any) => ({
        id: c.customerId,
        name: c.customerName,
        sub: [c.customerCode, c.contactPerson].filter(Boolean).join(' · '),
        depth: 0
      }))
    }
  },
  part: {
    label: '备件',
    remoteSearch: true,
    searchPlaceholder: '备件名称',
    load: async (kw) => {
      const res = await get<any[]>('/dms/sparepart/list', { pageNum: 1, pageSize: 50, partName: kw || undefined })
      return (res.rows || []).map((p: any) => ({
        id: p.partId,
        name: p.partName || p.partCode,
        sub: p.partCode && p.partName ? p.partCode : '',
        depth: 0
      }))
    }
  },
  equipment: {
    label: '设备',
    remoteSearch: true,
    searchPlaceholder: '设备名称 / 编码',
    load: async (kw) => {
      const res = await get<any[]>('/dms/equipment/list', { pageNum: 1, pageSize: 50, equipmentName: kw || undefined })
      return (res.rows || []).map((e: any) => ({
        id: e.equipmentId,
        name: e.equipmentName || e.equipmentCode,
        sub: e.equipmentCode && e.equipmentName ? e.equipmentCode : '',
        depth: 0
      }))
    }
  }
}

const keyword = ref('')
const loading = ref(false)
const allRows = ref<PickerRow[]>([])
const checked = ref<(number | string)[]>([])

const sourceDef = computed(() => SOURCES[props.source])
const title = computed(() => props.title || (sourceDef.value ? `选择${sourceDef.value.label}` : '选择数据'))

const rows = computed<PickerRow[]>(() => {
  if (sourceDef.value?.remoteSearch) return allRows.value
  const text = keyword.value.trim().toLowerCase()
  if (!text) return allRows.value
  return allRows.value.filter((row) => `${row.name} ${row.sub || ''}`.toLowerCase().includes(text))
})

const searchPlaceholder = computed(() => sourceDef.value?.searchPlaceholder || '搜索')

watch(
  () => props.visible,
  (open) => {
    if (!open) return
    keyword.value = ''
    checked.value = [...(props.selectedIds || [])]
    if (sourceDef.value) void loadRows('')
  }
)

async function loadRows(keywordValue: string) {
  if (!sourceDef.value) return
  loading.value = true
  try {
    allRows.value = await sourceDef.value.load(keywordValue)
  } catch {
    allRows.value = []
  } finally {
    loading.value = false
  }
}

let keywordTimer = 0

function onKeyword(value: string) {
  if (sourceDef.value?.remoteSearch) {
    window.clearTimeout(keywordTimer)
    keywordTimer = window.setTimeout(() => void loadRows(value.trim()), 300)
  }
}

function isChecked(id: number | string) {
  return checked.value.some((v) => String(v) === String(id))
}

function toggle(row: PickerRow) {
  if (!props.multiple) {
    emit('update:visible', false)
    emit('confirm', [{ id: row.id, name: row.name }])
    return
  }
  if (isChecked(row.id)) {
    checked.value = checked.value.filter((v) => String(v) !== String(row.id))
  } else {
    checked.value = [...checked.value, row.id]
  }
}

function confirmMultiple() {
  const items = checked.value
    .map((id) => rows.value.find((row) => String(row.id) === String(id)) || allRows.value.find((row) => String(row.id) === String(id)))
    .filter(Boolean)
    .map((row) => ({ id: row!.id, name: row!.name }))
  emit('update:visible', false)
  emit('confirm', items)
}
</script>

<style scoped lang="scss">
.picker-popup {
  background: #0c1526;
}

.picker-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 14px 16px 4px;
}

.picker-title {
  font-size: 14px;
  font-weight: 600;
  color: var(--edop-text-on-dark);
}

.picker-close {
  padding: 4px;
  color: var(--edop-text-on-dark-3);
}

.picker-search {
  padding: 2px 4px;
}

.picker-search :deep(.van-search) {
  padding: 6px 8px;
}

.picker-search :deep(.van-search__content) {
  background: rgba(255, 255, 255, 0.06);
}

.picker-search :deep(.van-field__control) {
  color: var(--edop-text-on-dark);
}

.picker-search :deep(.van-search ::placeholder),
.picker-search :deep(input::placeholder) {
  color: var(--edop-text-on-dark-4);
}

.picker-body {
  height: calc(100% - 118px);
  overflow-y: auto;
  padding: 0 16px 10px;
}

.picker-state {
  padding: 40px 0;
  font-size: 12px;
  color: var(--edop-text-on-dark-4);
  text-align: center;
}

.picker-list {
  display: flex;
  flex-direction: column;
}

.picker-row {
  display: flex;
  align-items: center;
  gap: 10px;
  width: 100%;
  min-height: 46px;
  padding: 8px 0;
  font-family: inherit;
  text-align: left;
  background: none;
  border: none;
  border-bottom: 1px solid var(--edop-dark-border-weak);
}

.picker-row:last-child {
  border-bottom: none;
}

.picker-main {
  display: flex;
  flex: 1;
  flex-direction: column;
  gap: 2px;
  min-width: 0;
}

.picker-name {
  font-size: 13px;
  color: var(--edop-text-on-dark);
  overflow: hidden;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.picker-sub {
  font-size: 10px;
  color: var(--edop-text-on-dark-4);
  overflow: hidden;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.picker-check {
  flex: none;
  color: var(--edop-color-success, #30c48d);
}

.picker-footer {
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 10px 16px calc(var(--edop-safe-area-bottom) + 10px);
  border-top: 1px solid var(--edop-dark-border);
}

.picker-count {
  font-size: 12px;
  color: var(--edop-text-on-dark-3);
}
</style>
