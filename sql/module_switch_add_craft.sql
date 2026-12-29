-- =============================================================================
-- 模块开关登记脚本：工艺设计（craft，研发管理-工艺设计）
-- 依据：统一开发规范 1.2 步骤 6（新模块上线必须登记 sys_module）
-- 说明：工艺设计为 ruoyi-pdm 内新增业务功能，独立顶级菜单 20000，
--       按“功能菜单挂载的一级模块”口径登记为独立模块开关，便于级联停用。
-- 适用：已执行过 module_switch_init 的环境（增量执行，幂等）
-- 执行：mysql -uroot -p 库名 < module_switch_add_craft.sql
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 一、登记模块（幂等：已存在则跳过）
-- 说明：root_menu_id 取工艺设计顶层目录 20000；is_core='0' 允许停用；
--       status='0' 启用
-- -----------------------------------------------------------------------------
INSERT INTO `sys_module` (`module_name`, `module_key`, `root_menu_id`, `status`, `is_core`, `order_num`, `create_by`, `create_time`, `remark`)
SELECT '工艺设计', 'craft', 20000, '0', '0', 17, 'admin', sysdate(), '工艺设计模块（研发管理-工艺设计），级联菜单 20000 及其子菜单'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM `sys_module` WHERE `module_key` = 'craft');

-- -----------------------------------------------------------------------------
-- 二、定时任务回填（工艺设计模块当前无定时任务；此处兜底确认归属无遗留）
-- -----------------------------------------------------------------------------
UPDATE `sys_job` SET module_key = 'craft'
 WHERE invoke_target LIKE 'pdmCraftTask.%'
   AND (module_key IS NULL OR module_key = '');

-- -----------------------------------------------------------------------------
-- 三、执行结果复核（job_count 应为 0；cascade_menu_count 应含 20000 及全部子菜单）
-- -----------------------------------------------------------------------------
SELECT m.module_id, m.module_name, m.module_key, m.root_menu_id, m.status, m.is_core, m.order_num,
       (SELECT COUNT(*) FROM `sys_job` j WHERE j.module_key = m.module_key) AS job_count
  FROM `sys_module` m
 WHERE m.module_key = 'craft';

WITH RECURSIVE sub_menu AS (
  SELECT menu_id, menu_name FROM `sys_menu` WHERE menu_id = 20000
  UNION ALL
  SELECT cm.menu_id, cm.menu_name FROM `sys_menu` cm INNER JOIN sub_menu sm ON cm.parent_id = sm.menu_id
)
SELECT COUNT(*) AS cascade_menu_count FROM sub_menu;

-- =============================================================================
-- 回滚脚本（仅注释备用，需要时手工解除注释执行）
-- =============================================================================
-- DELETE FROM `sys_module` WHERE `module_key` = 'craft';
