-- =============================================================================
-- 模块开关登记脚本：计划排程（aps，独立模块 ruoyi-aps）
-- 依据：统一开发规范 1.2 步骤 6（新模块上线必须登记 sys_module）
-- 适用：已执行过 module_switch_init 的环境（增量执行，幂等）
-- 执行：mysql -uroot -p 库名 < module_switch_add_aps.sql
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 一、登记模块（幂等：已存在则跳过）
-- 说明：root_menu_id 取计划排程顶层目录 21000；is_core='0' 允许停用
-- -----------------------------------------------------------------------------
INSERT INTO `sys_module` (`module_name`, `module_key`, `root_menu_id`, `status`, `is_core`, `order_num`, `create_by`, `create_time`, `remark`)
SELECT '计划排程', 'aps', 21000, '0', '0', 18, 'admin', sysdate(), '计划排程模块（APS），级联菜单 21000 及其子菜单'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM `sys_module` WHERE `module_key` = 'aps');

-- -----------------------------------------------------------------------------
-- 二、定时任务回填（计划排程模块当前无定时任务；兜底确认归属无遗留）
-- -----------------------------------------------------------------------------
UPDATE `sys_job` SET module_key = 'aps'
 WHERE invoke_target LIKE 'apsTask.%'
   AND (module_key IS NULL OR module_key = '');

-- -----------------------------------------------------------------------------
-- 三、执行结果复核（job_count 应为 0；cascade_menu_count 应含 21000 及全部子菜单）
-- -----------------------------------------------------------------------------
SELECT m.module_id, m.module_name, m.module_key, m.root_menu_id, m.status, m.is_core, m.order_num,
       (SELECT COUNT(*) FROM `sys_job` j WHERE j.module_key = m.module_key) AS job_count
  FROM `sys_module` m
 WHERE m.module_key = 'aps';

WITH RECURSIVE sub_menu AS (
  SELECT menu_id, menu_name FROM `sys_menu` WHERE menu_id = 21000
  UNION ALL
  SELECT cm.menu_id, cm.menu_name FROM `sys_menu` cm INNER JOIN sub_menu sm ON cm.parent_id = sm.menu_id
)
SELECT COUNT(*) AS cascade_menu_count FROM sub_menu;

-- =============================================================================
-- 回滚脚本（仅注释备用，需要时手工解除注释执行）
-- =============================================================================
-- DELETE FROM `sys_module` WHERE `module_key` = 'aps';
