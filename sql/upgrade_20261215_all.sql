-- ============================================================
-- EDOP YLSP 数据库增量升级脚本  2026-12-15
-- 唯一入口：本文件（幂等，可重复执行）
-- 前置：upgrade_20261211_all.sql 已执行（2026-12-11 生产包）
-- 目标库：edop_ylsp
-- 章节：
--   [92.13] 新手上路「打开业务全景图」404 修复：sys_role_onboard_task
--           与 sys_user_shortcut 中旧入口路径 '/business-map' 统一改写为
--           '/business-map/index'。根因：业务全景图菜单已为
--           「M 目录(business-map) + C 子菜单(index)」结构，RuoYi 对一级
--           M 目录路由生成 redirect='noRedirect'，前端 push 旧路径
--           '/business-map' 被重定向到 /noRedirect → catch-all 404。
--           （office_manager 岗位模板种子写入的任务行未被此前脚本覆盖）
--   [98]    sys_db_version 版本登记
--   [99]    升级后自检（4 项只读 PASS/FAIL）
-- 注意：升级后重启后端；用户退出重新登录（权限登录时加载）
-- ============================================================

SELECT 'SCRIPT_VERSION 20261215_YLSP_R1' AS script_version;

-- =====================================================================
-- [92.13] 新手上路「打开业务全景图」路径修复（2026-12-15）
-- 旧入口路径统一改写为子菜单路径；幂等，重跑影响 0 行。
-- =====================================================================

-- 92.13-1 任务表：'/business-map' → '/business-map/index'
UPDATE sys_role_onboard_task
   SET menu_path   = '/business-map/index',
       update_time = NOW()
 WHERE menu_path = '/business-map';

-- 92.13-2 任务表：历史 '//business-map' 等异常写法一并归一
UPDATE sys_role_onboard_task
   SET menu_path   = '/business-map/index',
       update_time = NOW()
 WHERE menu_path REGEXP '^/+/business-map$';

-- 92.13-3 常用功能表：用户手动固定过的旧路径一并改写
UPDATE sys_user_shortcut
   SET menu_path = '/business-map/index',
       update_time = NOW()
 WHERE menu_path REGEXP '^/+/business-map$' OR menu_path = '/business-map';

-- =====================================================================
-- [98] 版本登记（sys_db_version）
-- =====================================================================
INSERT INTO sys_db_version (script_name, script_version, checksum, applied_at, applied_by)
SELECT 'upgrade_20261215_all.sql', '20261215_YLSP_R1', 'BY_DEPLOY_SCRIPT', NOW(), CURRENT_USER()
ON DUPLICATE KEY UPDATE checksum = 'BY_DEPLOY_SCRIPT', applied_at = NOW(), applied_by = CURRENT_USER();

-- =====================================================================
-- [99] 升级后自检（只读，4 项全 PASS 才算成功）
-- =====================================================================

-- 99-01 任务表不再残留业务全景图旧路径
SELECT 'ONBOARD_OLD_PATH_CLEARED' AS check_item,
       CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_role_onboard_task
WHERE menu_path LIKE '%business-map%' AND menu_path <> '/business-map/index';

-- 99-02 任务表存在指向子菜单路径的任务行
SELECT 'ONBOARD_TASK_PATH_OK' AS check_item,
       CASE WHEN COUNT(*) >= 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_role_onboard_task
WHERE menu_path = '/business-map/index';

-- 99-03 业务全景图菜单为 M 目录 + C 子菜单结构（各 1 条）
SELECT 'BUSINESS_MAP_MENU_STRUCTURE' AS check_item,
       CASE WHEN COUNT(*) = 2 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu
WHERE (menu_type = 'M' AND parent_id = 0 AND path = 'business-map' AND component = 'Layout')
   OR (menu_type = 'C' AND path = 'index' AND component = 'business-map/index'
       AND parent_id IN (SELECT menu_id FROM (SELECT menu_id FROM sys_menu
                          WHERE menu_type = 'M' AND parent_id = 0 AND path = 'business-map') t));

-- 99-04 版本登记记录存在
SELECT 'DB_VERSION_REGISTERED' AS check_item, CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_db_version WHERE script_name = 'upgrade_20261215_all.sql';
