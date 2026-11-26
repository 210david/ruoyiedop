-- 2026-11-26 暂时关闭「营销管理」下的两个功能：推广管理(4552)、投标管理(905886)
-- 方式：仅设置 visible='1'，前端侧边栏隐藏；菜单/权限/业务数据均保留，可随时恢复。
-- 当前状态（执行前）：4552 visible=0 status=0; 905886 visible=0 status=0
USE RUOYI_DWX;

UPDATE sys_menu SET visible = '1' WHERE menu_id IN (4552, 905886);

-- 执行后校验：应看到两个菜单 visible 均为 1
SELECT menu_id, menu_name, parent_id, path, visible, status
FROM sys_menu
WHERE menu_id IN (4552, 905886);

-- 恢复显示（需要时执行）：
-- UPDATE sys_menu SET visible = '0' WHERE menu_id IN (4552, 905886);
