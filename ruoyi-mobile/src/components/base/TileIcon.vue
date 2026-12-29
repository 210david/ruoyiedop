<template>
  <svg
    v-if="markup"
    class="tile-svg"
    viewBox="0 0 24 24"
    fill="none"
    stroke="currentColor"
    stroke-width="1.7"
    stroke-linecap="round"
    stroke-linejoin="round"
    aria-hidden="true"
    v-html="markup"
  />
  <VanIcon v-else :name="name" />
</template>

<script setup lang="ts">
import { computed } from 'vue'
import { Icon as VanIcon } from 'vant'

/**
 * 宫格定制线性图标（对齐设计稿 design/obsidian/home-v1.html 与 apps-v1.html）
 * 24 视窗 / stroke 1.7 / 圆角端点；未收录的名称回退 Vant 图标。
 */
const GLYPHS: Record<string, string> = {
  /* ===== apps-v1 sprite ===== */
  // 库存箱体（仓库管理）
  'i-box':
    '<path d="M4 7.6 12 4l8 3.6v8.8L12 20l-8-3.6z"/><path d="M4 7.6 12 11.2l8-3.6M12 11.2V20"/>',
  // 单据（入库单）
  'i-doc':
    '<path d="M6.5 4.2h7L17.5 8v11.8H6.5z"/><path d="M13.5 4.2V8h4"/><path d="M9 12.2h5M9 15.6h3.2"/>',
  // 扫码（扫码收货/发货/查设备）
  'i-scan':
    '<path d="M4 8V5.2h2.8M20 8V5.2h-2.8M4 16v2.8h2.8M20 16v2.8h-2.8"/><path d="M4.4 12h15.2"/>',
  // 列表（出库单）
  'i-list': '<path d="M5 6.4h14M5 12h14M5 17.6h9"/>',
  // 调拨（调拨移库）
  'i-swap':
    '<path d="M4 8.2h13M13.6 4.6 17 8.2l-3.4 3.6"/><path d="M20 15.8H7M10.4 12.2 7 15.8l3.4 3.6"/>',
  // 天平（盘点）
  'i-scale':
    '<path d="M12 4.4v15.2M6.6 8.2h10.8M6.6 8.2 4 14h5.2zM17.4 8.2 14.8 14H20z"/><path d="M8.6 19.6h6.8"/>',
  // 搜索（库存查询）
  'i-search': '<circle cx="11" cy="11" r="6"/><path d="M15.4 15.4 20 20"/>',
  // 警示三角（库存预警/故障报修）
  'i-warn': '<path d="M12 4.6 20.8 19.4H3.2z"/><path d="M12 10v4.2M12 17.4v.2"/>',
  // 九宫格（应用/设备台账）
  'i-grid':
    '<rect x="4" y="4" width="6.6" height="6.6" rx="1.8"/><rect x="13.4" y="4" width="6.6" height="6.6" rx="1.8"/><rect x="4" y="13.4" width="6.6" height="6.6" rx="1.8"/><rect x="13.4" y="13.4" width="6.6" height="6.6" rx="1.8"/>',
  // 服务器机架（设备管理）
  'i-cluster':
    '<rect x="5" y="4.4" width="14" height="5.6" rx="1.6"/><rect x="5" y="12.4" width="14" height="5.6" rx="1.6"/><path d="M8.4 7.2h.2M8.4 15.2h.2M11.4 7.2h4.6M11.4 15.2h4.6"/>',
  // 勾选清单（点检任务）
  'i-check-list':
    '<path d="M4 7.2h3.4M4 12h3.4M4 16.8h3.4"/><path d="M11 7.2h9M11 12h9M11 16.8h5.6"/>',
  // 齿轮（维修工单）
  'i-gear':
    '<circle cx="12" cy="12" r="3.1"/><path d="M12 3.6v2M12 18.4v2M3.6 12h2M18.4 12h2M6.1 6.1l1.5 1.5M16.4 16.4l1.5 1.5M17.9 6.1l-1.5 1.5M7.6 16.4l-1.5 1.5"/>',
  // 时钟（保养计划/待保养）
  'i-clock': '<circle cx="12" cy="12" r="8.2"/><path d="M12 7.4V12l3.2 2.1"/>',
  // 流程指引（流程中心）
  'i-guide': '<path d="M4.2 7.4h7.6a4 4 0 0 1 4 4v5.4"/><path d="M13 13.6l3 3 3-3"/>',
  // 待办清单（待办流程）
  'i-todo':
    '<path d="M6.4 4.6h11.2v14.8H6.4z"/><path d="M9 9.2h5.6M9 12.8h5.6M9 16.4h3.4"/>',
  // 通过（已办流程）
  'i-pass': '<circle cx="12" cy="12" r="8"/><path d="M8.4 12.2l2.6 2.6 4.6-5.2"/>',
  // 档案（我发起的）
  'i-record':
    '<path d="M5.6 4.4h12.8v15.2H5.6z"/><path d="M8.8 8.6h6.4M8.8 12.4h6.4M8.8 16.2h3.6"/>',

  /* ===== home-v1 待办提醒 ===== */
  // 待收货（卡车）
  logistics:
    '<path d="M2.8 7.4h8.6v8.8H2.8z"/><path d="M11.4 10.6h3.9l3.1 3.1v2.5h-7z"/><circle cx="6.4" cy="18.2" r="1.7"/><circle cx="16.4" cy="18.2" r="1.7"/>',
  // 待上架（货架）
  bars:
    '<path d="M4.6 5.4v13.2M19.4 5.4v13.2M4.6 9.4h14.8M4.6 14.6h14.8"/><path d="M7.8 9.4v2.2M12 9.4v2.2M16.2 9.4v2.2"/>',
  // 待拣货（拣货袋）
  'bag-o':
    '<path d="M6.4 8.2h11.2l-.9 11.2a1.6 1.6 0 0 1-1.6 1.4H8.9a1.6 1.6 0 0 1-1.6-1.4z"/><path d="M9.2 8.2V6.6a2.8 2.8 0 0 1 5.6 0v1.6"/>',
  // 待盘点（剪贴板）
  records:
    '<path d="M8.2 4.4h7.6a1.8 1.8 0 0 1 1.8 1.8v13.4a1.8 1.8 0 0 1-1.8 1.8H8.2a1.8 1.8 0 0 1-1.8-1.8V6.2a1.8 1.8 0 0 1 1.8-1.8Z"/><path d="M9.6 3.4h4.8v3H9.6z"/><path d="M9.4 11.4h5.2M9.4 15h3.4"/>',
  // 待调拨审批（双向调拨箭头）
  exchange:
    '<path d="M3.8 8.2h13.4M13.8 4.8l3.4 3.4-3.4 3.4"/><path d="M20.2 15.8H6.8M10.2 12.4l-3.4 3.4 3.4 3.4"/>',
  // 待点检（日历勾检）
  'calendar-o':
    '<rect x="4.4" y="6" width="15.2" height="13.4" rx="1.8"/><path d="M4.4 10.2h15.2M8.6 3.6v3.4M15.4 3.6v3.4"/><path d="M8.6 13.8h2.2M13.2 13.8h2.2M8.6 16.8h2.2"/>',
  // 待审批（审批单据）
  'guide-o':
    '<path d="M7 3.6h6.5L18 8.1V20a.9.9 0 0 1-.9.9H7a.9.9 0 0 1-.9-.9V4.5A.9.9 0 0 1 7 3.6Z"/><path d="M13.5 3.6V8.1H18"/><path d="M9 13.2h6M9 16.6h3.6"/>',

  /* ===== wms-v1 快捷操作（仓库管理现场作业） ===== */
  // 新建入库（箭头落入托盘）
  'i-down': '<path d="M12 4v11.6M7.6 11.6 12 16l4.4-4.4"/><path d="M5 19.6h14"/>',
  // 新建出库（箭头升出托盘）
  'i-up': '<path d="M12 20V8.4M7.6 12.4 12 8l4.4 4.4"/><path d="M5 4.4h14"/>',
  // 扫码发货（二维码）
  'i-qr':
    '<rect x="4" y="4" width="6" height="6" rx="1.4"/><rect x="14" y="4" width="6" height="6" rx="1.4"/><rect x="4" y="14" width="6" height="6" rx="1.4"/><path d="M14 14h2.6v2.6H14zM18.4 14H20v2.6h-1.6zM14 18.4h1.6V20H14zM17.4 18.4H20V20h-2.6"/>',

  /* ===== 各模块设计稿补充字形 ===== */
  // 铃铛（消息中心）
  'i-bell':
    '<path d="M12 3.2a5.6 5.6 0 0 0-5.6 5.6c0 4.6-2.1 5.7-2.1 7.6h15.4c0-1.9-2.1-3-2.1-7.6A5.6 5.6 0 0 0 12 3.2Z"/><path d="M9.7 19.4a2.3 2.3 0 0 0 4.6 0"/>',
  // 预警三角（业务预警）
  'i-alert': '<path d="M12 3.6 21 19.4H3z"/><path d="M12 9v5M12 16.6v.4"/>',
  // 审批单（审批消息）
  'i-audit':
    '<path d="M6 3.6h8.4L19 8.2V20a1 1 0 0 1-1 1H6a1 1 0 0 1-1-1V4.6a1 1 0 0 1 1-1z"/><path d="M14 3.8v4.6h4.6M8.6 12.6l1.8 1.8 3.6-3.6"/>',
  // 筛选（漏斗横线）
  'i-filter': '<path d="M4 6h16M7 12h10M10 18h4"/>',
  // 信息提示
  'i-info': '<circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8v.5"/>',
  // 礼盒（备件出库）
  'i-gift':
    '<path d="M4.4 9.6h15.2v9.8H4.4z"/><path d="M4.4 9.6V6.6h15.2v3"/><path d="M12 6.6v12.8"/><path d="M12 6.6c-1.9 0-3.6-1-3.6-2.5S10.1 2.3 12 6.6zM12 6.6c1.9 0 3.6-1 3.6-2.5S13.9 2.3 12 6.6z"/>',
  // 加号（新增）
  'i-plus': '<path d="M12 5.2v13.6M5.2 12h13.6"/>',
  // 定位（设备位置）
  'i-location':
    '<path d="M12 21c4-4.4 6-7.5 6-10a6 6 0 1 0-12 0c0 2.5 2 5.6 6 10z"/><circle cx="12" cy="10.6" r="2.2"/>',
  // 剪贴板（点检执行）
  'i-clipboard':
    '<rect x="5.4" y="5.4" width="13.2" height="14.6" rx="2"/><path d="M9.2 5.4V4.2h5.6v1.2M9 10h6M9 13.6h6M9 17.2h3.4"/>',
  // 扳手（维修）
  'i-wrench':
    '<path d="M14.2 4.4a4.6 4.6 0 0 0 5.6 6l-9.2 9.2a2.6 2.6 0 0 1-3.7 0l-1.9-1.9a2.6 2.6 0 0 1 0-3.7z"/><path d="M5.6 18.4h.2"/>',
  // 查看（眼睛）
  'i-eye':
    '<path d="M2.6 12S6 6.4 12 6.4 21.4 12 21.4 12 18 17.6 12 17.6 2.6 12 2.6 12z"/><circle cx="12" cy="12" r="2.6"/>',
  // 编辑（铅笔）
  'i-edit': '<path d="M4.6 19.4h3.2L19 8.4a2 2 0 0 0-2.8-2.8L4.6 16.2z"/><path d="M14.6 6.6 17.4 9.4"/>',
  // 草稿（单据短行）
  'i-draft': '<path d="M6.4 4.6h11.2v14.8H6.4z"/><path d="M9 9.2h6M9 12.8h6"/><path d="M9 16.4h2.4"/>',
  // 右箭头（链接入口）
  'i-arrow': '<path d="M9 5.4 15.6 12 9 18.6"/>',
  // 返回（仓库管理页头）
  'i-back': '<path d="M14.4 5.4 8 12l6.4 6.6"/>',
  // 盘点勾选（仓库管理快捷操作，与 apps 的天平图标区分）
  'i-scale-check':
    '<rect x="4.6" y="4.6" width="14.8" height="14.8" rx="3.2"/><path d="M8.4 12.2l2.4 2.4 4.8-5"/>',
  // 扫码横线（新建入库页头扫码）
  'i-scan-line':
    '<path d="M4 8V5.2h2.8M20 8V5.2h-2.8M4 16v2.8h2.8M20 16v2.8h-2.8"/><path d="M3.6 12h16.8"/>',
  // 勾选（提交按钮）
  'i-check': '<path d="M5.4 12.6 9.8 17l8.8-9.4"/>',
  // 删除（明细行）
  'i-trash':
    '<path d="M5.6 7.4h12.8M9.4 7.4V5.6h5.2v1.8"/><path d="M7.2 7.4l.8 11.2a1.6 1.6 0 0 0 1.6 1.4h4.8a1.6 1.6 0 0 0 1.6-1.4l.8-11.2"/>',
  // 盾牌（入库方式提示）
  'i-shield':
    '<path d="M12 3.8 19 6.4v5.2c0 4.2-2.8 6.9-7 8.6-4.2-1.7-7-4.4-7-8.6V6.4z"/><path d="M9.2 12.1 11.4 14.4l3.4-3.6"/>',

  /* ===== 兼容别名（首页待办/常用应用使用的 Vant 名称） ===== */
  'clock-o':
    '<circle cx="12" cy="12" r="8.2"/><path d="M12 7.4V12l3.2 2.1"/>',
  'setting-o':
    '<circle cx="12" cy="12" r="3.1"/><path d="M12 3.6v2M12 18.4v2M3.6 12h2M18.4 12h2M6.1 6.1l1.5 1.5M16.4 16.4l1.5 1.5M17.9 6.1l-1.5 1.5M7.6 16.4l-1.5 1.5"/>',
  'cluster-o':
    '<rect x="5" y="4.4" width="14" height="5.6" rx="1.6"/><rect x="5" y="12.4" width="14" height="5.6" rx="1.6"/><path d="M8.4 7.2h.2M8.4 15.2h.2M11.4 7.2h4.6M11.4 15.2h4.6"/>'
}

const props = defineProps<{ name?: string }>()

const markup = computed(() => GLYPHS[props.name?.trim() ?? ''])
</script>
