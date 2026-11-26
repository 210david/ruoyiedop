-- 2026-11-26 出入库一步式改造：隐藏「出库复核」菜单
-- 背景：仓管一人操作，出库拣货完成即完成，无需复核；后端复核接口本就不存在。
-- 方式：visible='1'（左侧菜单隐藏，路由/文件保留，避免破坏历史数据与懒加载）；恢复执行下方注释语句即可。
USE RUOYI_DWX;

UPDATE sys_menu SET visible = '1' WHERE menu_id = 2072 AND menu_name = '扫码复核';

-- 恢复显示：
-- UPDATE sys_menu SET visible = '0' WHERE menu_id = 2072;
