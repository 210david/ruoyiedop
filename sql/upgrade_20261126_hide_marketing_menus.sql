-- 2026-11-26 暂时关闭「营销管理」下的两个功能：营销活动(4004)、推广管理(4552)
-- 方式：visible='1'（左侧菜单隐藏，路由保留）；恢复执行下方注释语句即可
USE RUOYI_DWX;

UPDATE sys_menu SET visible = '1' WHERE menu_id IN (4004, 4552);

-- 恢复显示：
-- UPDATE sys_menu SET visible = '0' WHERE menu_id IN (4004, 4552);
