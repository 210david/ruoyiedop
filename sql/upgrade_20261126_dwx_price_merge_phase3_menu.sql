-- ============================================================
-- 价格政策合并 - 阶段3：收口菜单（客户价目表并入价格政策页）
-- 日期：2026-11-26
-- 说明：
--   1. 客户商品价格页的全部功能已抽成组件 CustomerPricePanel.vue，
--      嵌入价格政策页 Tab「客户价目表」，数据源与后端接口均未变。
--   2. 本脚本仅隐藏左侧菜单入口（visible='1'），不删除菜单/权限码。
--   3. 角色授权树查询（selectMenuTreeAll）不按 visible 过滤，
--      故已授权角色仍可在角色管理中看到并分配 mk:customerPrice:* 权限，
--      迁入 Tab 后功能照常可用。
-- 幂等：可重复执行，UPDATE 自带条件。
-- 回滚：见文件末尾。
-- ============================================================

USE RUOYI_DWX;

-- 1) 备份原菜单行（仅首次创建）
CREATE TABLE IF NOT EXISTS sys_menu_bak_20261126_price_merge AS
SELECT * FROM sys_menu
WHERE menu_id IN (907120, 907121, 907122, 907123, 907124);

-- 2) 隐藏客户商品价格菜单入口（visible: 0=显示, 1=隐藏）
UPDATE sys_menu
SET visible = '1', update_by = 'admin', update_time = NOW()
WHERE menu_id = 907120 AND visible = '0';

-- 3) 验证：907120 应变为 visible=1；价格政策 9062211 保持 visible=0
SELECT menu_id, menu_name, parent_id, menu_type, visible, status, perms
FROM sys_menu
WHERE menu_id IN (9062211, 907120, 907121, 907122, 907123, 907124)
ORDER BY menu_id;

-- ============================================================
-- 回滚（如需恢复旧菜单入口）：
--   UPDATE sys_menu SET visible='0', update_by='admin', update_time=NOW()
--   WHERE menu_id=907120;
-- 恢复后前端重新登录（或清缓存）即可见到「客户商品价格」菜单。
-- ============================================================
