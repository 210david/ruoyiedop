-- =============================================================================
-- 模块开关生产补齐脚本：产品设计（pdm）+ 决策支持（bi）
-- 生成日期：2026-12-18
--
-- 【现象】
--   「系统管理 → 模块开关」页面中，模块【产品设计】【决策支持】卡片显示
--   灰色「未登记 / 模块开关表未登记此模块，请执行补齐脚本」，顶部弹出
--   「模块【xxx】尚未在 sys_module 登记，请先执行 sql/module_switch_add_*.sql 补齐脚本」，
--   开关拨不动。
--
-- 【根因】
--   1) 生产库 sys_module 没有 module_key = 'pdm' / 'bi' 的记录：
--      module_switch_init.sql 种子数据只有 15 个模块（不含 pdm、bi），
--      module_switch_add_pdm.sql、module_switch_add_bi_integration.sql 未在生产执行；
--      生产此前只执行过 module_switch_add_integration.sql，所以「系统集成」已登记。
--   2) 旧脚本把决策支持顶层菜单写死为 9062263，而 2026-11-08 菜单重组后
--      当前环境的决策支持顶层目录是 9063031（path='bi'），9062263 已不存在。
--      若照旧脚本登记，模块能"登记上"但级联停用命中不到任何菜单 —— 开关看似正常、实际不生效。
--      本脚本改为从 sys_menu 动态解析顶层菜单 ID，并对已登记的脏 root_menu_id 做修复。
--
-- 【影响】
--   1) 这两个业务模块无法通过模块开关停用/启用；
--   2) 首页工作台/模块概览按 sys_module.status 过滤时，pdm/bi 不参与判断；
--   3) root_menu_id 指向不存在的菜单时，级联停用菜单树的行为静默失效。
--
-- 【说明】
--   * 幂等：重复执行不会产生重复记录；
--   * 前置保护：顶层菜单解析不到时不登记，避免登记到不存在的菜单树；
--   * 纯数据补齐，不改表结构，不需要重启后端；执行后刷新模块开关页面即可。
--
-- 【执行】
--   mysql -uroot -p RUOYI_CFSP < module_switch_add_pdm_bi_20261218.sql
--   或在生产库客户端里整段执行（建议先执行「〇、执行前备份」段）。
-- =============================================================================

SET NAMES utf8mb4;

-- -----------------------------------------------------------------------------
-- 〇、执行前备份留档（可选，建议执行一次）
-- -----------------------------------------------------------------------------
-- CREATE TABLE `sys_module_bak_20261218` AS SELECT * FROM `sys_module`;
-- CREATE TABLE `sys_job_bak_20261218`    AS SELECT * FROM `sys_job`;
-- CREATE TABLE `sys_role_bak_20261218`   AS SELECT * FROM `sys_role`;

-- -----------------------------------------------------------------------------
-- 一、执行前现状（留档对比用）
-- -----------------------------------------------------------------------------
SELECT '执行前模块清单' AS stage, module_id, module_name, module_key, root_menu_id, status, is_core, order_num
  FROM `sys_module`
 ORDER BY order_num, module_id;

-- 1.1 决策支持/产品设计顶层目录现状（确认菜单号与 path）
SELECT '顶层菜单现状' AS stage, menu_id, menu_name, parent_id, path, menu_type, status, visible
  FROM `sys_menu`
 WHERE (menu_name = '决策支持' AND parent_id = 0)
    OR menu_id = 11000
 ORDER BY menu_id;

-- -----------------------------------------------------------------------------
-- 二、解析顶层菜单 ID（不写死，兼容 9062263 / 9063031 两种历史号段）
--     产品设计：优先 11000（path='pdm' 目录），取不到再按名称兜底
--     决策支持：按名称取一级目录，若有多个取子菜单最多的那个
-- -----------------------------------------------------------------------------
SET @pdm_root := (SELECT `menu_id` FROM `sys_menu`
                   WHERE `menu_id` = 11000 AND `menu_type` = 'M'
                   LIMIT 1);

SET @pdm_root := IFNULL(@pdm_root,
                   (SELECT `menu_id` FROM `sys_menu`
                     WHERE `menu_name` = '产品设计' AND `menu_type` = 'M' AND `parent_id` = 0
                     ORDER BY `menu_id` LIMIT 1));

SET @bi_root := (SELECT m.`menu_id`
                   FROM `sys_menu` m
                  WHERE m.`menu_name` = '决策支持' AND m.`menu_type` = 'M' AND m.`parent_id` = 0
                  ORDER BY (SELECT COUNT(*) FROM `sys_menu` c WHERE c.`parent_id` = m.`menu_id`) DESC,
                           m.`menu_id` DESC
                  LIMIT 1);

-- 2.1 解析结果（两个都应有值；为 NULL 说明菜单缺失，请先补 pdm/bi 菜单脚本，勿继续）
SELECT '产品设计顶层菜单ID' AS item, @pdm_root AS menu_id
UNION ALL
SELECT '决策支持顶层菜单ID', @bi_root;

-- -----------------------------------------------------------------------------
-- 三、历史手工数据兜底：已有同名模块但 module_key 为空时先补 key
--     （放在登记之前，避免与后续 INSERT 形成重复行）
-- -----------------------------------------------------------------------------
UPDATE `sys_module` SET `module_key` = 'pdm', `root_menu_id` = @pdm_root
 WHERE (`module_key` IS NULL OR `module_key` = '')
   AND `module_name` = '产品设计'
   AND @pdm_root IS NOT NULL;

UPDATE `sys_module` SET `module_key` = 'bi', `root_menu_id` = @bi_root
 WHERE (`module_key` IS NULL OR `module_key` = '')
   AND `module_name` = '决策支持'
   AND @bi_root IS NOT NULL;

-- -----------------------------------------------------------------------------
-- 四、登记产品设计（pdm）
--     is_core='0' 允许停用，status='0' 启用，order_num=16 与前端模块清单一致
-- -----------------------------------------------------------------------------
INSERT INTO `sys_module` (`module_name`, `module_key`, `root_menu_id`, `status`, `is_core`, `order_num`, `create_by`, `create_time`, `remark`)
SELECT '产品设计', 'pdm', @pdm_root, '0', '0', 16, 'admin', sysdate(), '产品设计模块（PDM），级联菜单及其子菜单'
  FROM DUAL
 WHERE @pdm_root IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM `sys_module` WHERE `module_key` = 'pdm');

-- -----------------------------------------------------------------------------
-- 五、登记决策支持（bi）
-- -----------------------------------------------------------------------------
INSERT INTO `sys_module` (`module_name`, `module_key`, `root_menu_id`, `status`, `is_core`, `order_num`, `create_by`, `create_time`, `remark`)
SELECT '决策支持', 'bi', @bi_root, '0', '0', 27, 'admin', sysdate(), '决策支持模块（BI），级联菜单及其子菜单、定时任务 module_key=bi'
  FROM DUAL
 WHERE @bi_root IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM `sys_module` WHERE `module_key` = 'bi');

-- -----------------------------------------------------------------------------
-- 六、修复已登记但 root_menu_id 失效/过期的记录
--     典型：曾执行旧版 module_switch_add_bi_integration.sql，写成 9062263（该菜单已不存在）
-- -----------------------------------------------------------------------------
UPDATE `sys_module` SET `root_menu_id` = @pdm_root, `update_by` = 'admin', `update_time` = sysdate()
 WHERE `module_key` = 'pdm'
   AND @pdm_root IS NOT NULL
   AND (`root_menu_id` IS NULL OR `root_menu_id` <> @pdm_root);

UPDATE `sys_module` SET `root_menu_id` = @bi_root, `update_by` = 'admin', `update_time` = sysdate()
 WHERE `module_key` = 'bi'
   AND @bi_root IS NOT NULL
   AND (`root_menu_id` IS NULL OR `root_menu_id` <> @bi_root);

-- -----------------------------------------------------------------------------
-- 七、角色归属回填（级联停用/恢复按 module_key 命中角色）
--     7.1 产品设计：pdm_manager / pdm_engineer / pdm_viewer
--     7.2 决策支持：bi_* 前缀角色（当前环境可能没有，有则回填）
-- -----------------------------------------------------------------------------
UPDATE `sys_role` SET `module_key` = 'pdm'
 WHERE `role_key` IN ('pdm_manager', 'pdm_engineer', 'pdm_viewer')
   AND (`module_key` IS NULL OR `module_key` = '');

UPDATE `sys_role` SET `module_key` = 'bi'
 WHERE `role_key` LIKE 'bi\_%'
   AND (`module_key` IS NULL OR `module_key` = '');

-- -----------------------------------------------------------------------------
-- 八、定时任务归属回填（BI 指标快照/阈值预警等任务）
--     产品设计当前无定时任务；后续新增时按 invoke_target 前缀补同样的 UPDATE
-- -----------------------------------------------------------------------------
UPDATE `sys_job` SET `module_key` = 'bi'
 WHERE (`module_key` IS NULL OR `module_key` = '')
   AND `invoke_target` LIKE 'biMetricSnapshotTask%';

-- -----------------------------------------------------------------------------
-- 九、执行结果复核
-- -----------------------------------------------------------------------------
-- 9.1 本次补齐的两条记录（pdm/bi 应各 1 行，root_menu_id 等于第二步解析结果）
SELECT '执行后模块清单' AS stage, m.module_id, m.module_name, m.module_key, m.root_menu_id,
       m.status, m.is_core, m.order_num,
       (SELECT COUNT(*) FROM `sys_role` r WHERE r.module_key = m.module_key AND r.del_flag = '0') AS role_count,
       (SELECT COUNT(*) FROM `sys_job` j WHERE j.module_key = m.module_key) AS job_count
  FROM `sys_module` m
 WHERE m.module_key IN ('pdm', 'bi')
 ORDER BY m.order_num;

-- 9.2 应登记模块缺失检查（期望返回 0 行）
--     返回的行 = 该 module_key 在 sys_module 中没有登记；前端未内置的模块不会显示为
--     占位卡片，属于"静默缺失"，需按 9.6 结果手工补登
SELECT k.module_key AS missing_module_key
  FROM (
        SELECT 'system' AS module_key UNION ALL SELECT 'msg'    UNION ALL SELECT 'mk'
        UNION ALL SELECT 'mms'  UNION ALL SELECT 'qms'    UNION ALL SELECT 'pms'
        UNION ALL SELECT 'wms'  UNION ALL SELECT 'ai'     UNION ALL SELECT 'flow'
        UNION ALL SELECT 'dms'  UNION ALL SELECT 'safety' UNION ALL SELECT 'hr'
        UNION ALL SELECT 'fin'  UNION ALL SELECT 'bid'    UNION ALL SELECT 'tool'
        UNION ALL SELECT 'integration' UNION ALL SELECT 'pdm' UNION ALL SELECT 'bi'
       ) k
  LEFT JOIN `sys_module` m ON m.module_key = k.module_key
 WHERE m.module_key IS NULL;

-- 9.3 全部模块 root_menu_id 有效性检查（期望返回 0 行；有行说明该模块级联会失效）
SELECT m.module_key, m.module_name, m.root_menu_id AS dangling_root_menu_id
  FROM `sys_module` m
 WHERE m.root_menu_id IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM `sys_menu` s WHERE s.menu_id = m.root_menu_id);

-- 9.4 级联菜单范围（停用模块会整树置停用，先确认范围符合预期）
WITH RECURSIVE sub_pdm AS (
  SELECT menu_id FROM `sys_menu` WHERE menu_id = @pdm_root
  UNION ALL
  SELECT cm.menu_id FROM `sys_menu` cm INNER JOIN sub_pdm sm ON cm.parent_id = sm.menu_id
)
SELECT '产品设计(pdm)' AS module_name, COUNT(*) AS cascade_menu_count FROM sub_pdm;

WITH RECURSIVE sub_bi AS (
  SELECT menu_id FROM `sys_menu` WHERE menu_id = @bi_root
  UNION ALL
  SELECT cm.menu_id FROM `sys_menu` cm INNER JOIN sub_bi sm ON cm.parent_id = sm.menu_id
)
SELECT '决策支持(bi)' AS module_name, COUNT(*) AS cascade_menu_count FROM sub_bi;

-- 9.5 模块状态汇总（模块开关页顶部统计应与之一致）
SELECT SUM(`status` = '0') AS enabled_count, SUM(`status` = '1') AS disabled_count, COUNT(*) AS total_count
  FROM `sys_module`;

-- 9.6 未登记为模块的一级菜单（信息项，不自动处理）
--     可能出现「综合办公」「系统管理」「消息中心」等：这些模块上线了菜单但没进 sys_module，
--     模块开关页上不会显示卡片（静默缺失）。如需纳入开关管理，按本脚本第四/五节同样方式补登。
SELECT s.menu_id, s.menu_name, s.path
  FROM `sys_menu` s
 WHERE s.parent_id = 0
   AND s.menu_type = 'M'
   AND s.status = '0'
   AND NOT EXISTS (SELECT 1 FROM `sys_module` m WHERE m.root_menu_id = s.menu_id)
 ORDER BY s.order_num, s.menu_id;

-- =============================================================================
-- 回滚脚本（仅注释备用）
-- 注意：回滚后模块开关页面会重新出现「未登记」占位卡片
-- =============================================================================
-- DELETE FROM `sys_module` WHERE `module_key` IN ('pdm', 'bi');
-- UPDATE `sys_role` SET `module_key` = NULL WHERE `module_key` IN ('pdm', 'bi');
-- UPDATE `sys_job`  SET `module_key` = NULL WHERE `module_key` = 'bi';
