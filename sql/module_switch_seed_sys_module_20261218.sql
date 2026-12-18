-- =============================================================================
-- 模块开关种子数据（sys_module）：全新环境基线补齐
-- 生成日期：2026-12-18
--
-- 【背景】
--   打包规范 §3.3 的基础数据表清单未包含 sys_module，基线只建表结构、不含数据，
--   导致用基线初始化的全新环境里「系统管理 → 模块开关」页面没有可切换的卡片；
--   前端兜底清单（knownModules）里的 pdm / bi / integration 还会以「未登记」占位卡片
--   出现，点开关就报「模块【xxx】尚未在 sys_module 登记，请先执行 sql/module_switch_add_*.sql」。
--
-- 【内容】19 行，与开发库 dev 的 sys_module 状态一致：
--   15 个主模块：system / msg / mk / mms / qms / pms / wms / ai / flow / dms /
--                safety / hr / fin / bid / tool
--   4 个补登  ：pdm（产品设计）/ bi（决策支持）/ integration（系统集成）/ oa（综合办公）
--                —— pdm/bi/integration 是模块开关页内置卡片，不登记会重现「未登记」提示；
--                   oa 有菜单不在卡片清单里，不登记是静默缺失。
--   状态规则：与 sys_menu 对应根目录 status 一致 —— 仅 fin、tool 停用（'1'），其余启用（'0'）；
--             system、msg 为 is_core='1'（核心模块，页面不可关闭）。
--
-- 【幂等】
--   * INSERT IGNORE + 显式 module_id + uk_module_key 唯一键：重复执行零新增；
--   * 每行带 root_menu_id 存在性守卫：菜单不存在的行直接跳过，不会产生悬空 root_menu_id。
--
-- 【用法】
--   仅用于全新环境（基线导入后执行），或补齐缺行的老库：
--     mysql -uroot -p --default-character-set=utf8mb4 edop_cfsp < module_switch_seed_sys_module_20261218.sql
--   在线生产库不建议直接跑（会把停用模块按此表状态改写为启用）；
--   在线库的模块开关补登请用 upgrade_20261218_all.sql 段 5（只补 pdm/bi，不动其它模块状态）。
--
-- 【同步】
--   同一内容已并入打包基线 sql\baseline\edop_cfsp_baseline_20261201.sql 的 [B97] 段，
--   以及升级入口 sql\upgrade_20261218_all.sql 的段 5（pdm/bi 部分）。三处需保持一致。
-- =============================================================================

SET NAMES utf8mb4;

-- -----------------------------------------------------------------------------
-- 一、种子数据（19 行；root_menu_id 不存在的行自动跳过）
-- -----------------------------------------------------------------------------
INSERT IGNORE INTO `sys_module`
  (`module_id`, `module_name`, `module_key`, `root_menu_id`, `status`, `is_core`, `order_num`, `create_by`, `create_time`, `update_by`, `update_time`, `remark`)
SELECT v.`module_id`, v.`module_name`, v.`module_key`, v.`root_menu_id`, v.`status`, v.`is_core`, v.`order_num`,
       v.`create_by`, v.`create_time`, v.`update_by`, v.`update_time`, v.`remark`
  FROM (
        SELECT 100 AS `module_id`, '系统管理'     AS `module_name`, 'system'      AS `module_key`, 1       AS `root_menu_id`, '0' AS `status`, '1' AS `is_core`, 1  AS `order_num`, 'admin' AS `create_by`, NULL AS `create_time`, '' AS `update_by`, NULL AS `update_time`, '核心基础模块，不可关闭' AS `remark`
        UNION ALL SELECT 101, '消息中心',     'msg',         905404,  '0', '1', 2,  'admin', NULL, '', NULL, '核心基础模块，不可关闭'
        UNION ALL SELECT 102, '营销管理',     'mk',          4000,    '0', '0', 10, 'admin', NULL, '', NULL, NULL
        UNION ALL SELECT 103, '生产管控',     'mms',         5000,    '0', '0', 11, 'admin', NULL, '', NULL, NULL
        UNION ALL SELECT 104, '质量管理',     'qms',         4727,    '0', '0', 12, 'admin', NULL, '', NULL, NULL
        UNION ALL SELECT 105, '采购管理',     'pms',         4197,    '0', '0', 13, 'admin', NULL, '', NULL, NULL
        UNION ALL SELECT 106, '仓储物流',     'wms',         2000,    '0', '0', 14, 'admin', NULL, '', NULL, NULL
        UNION ALL SELECT 107, 'AI中心',       'ai',          905788,  '0', '0', 15, 'admin', NULL, '', NULL, NULL
        UNION ALL SELECT 115, '产品设计',     'pdm',         11000,   '0', '0', 16, 'admin', '2026-10-21 20:35:34', '', NULL, '产品设计模块（PDM），级联菜单 11000 及其子菜单'
        UNION ALL SELECT 108, '流程中心',     'flow',        905824,  '0', '0', 20, 'admin', NULL, '', NULL, NULL
        UNION ALL SELECT 118, '综合办公',     'oa',          9064000, '0', '0', 20, 'admin', '2026-11-18 23:05:50', '', NULL, '综合办公模块（印章/车辆/司机/保险），级联菜单 9064000 及其子菜单'
        UNION ALL SELECT 109, '设备管理',     'dms',         3000,    '0', '0', 21, 'admin', NULL, '', NULL, NULL
        UNION ALL SELECT 110, '安全生产管理', 'safety',      4638,    '0', '0', 22, 'admin', NULL, '', NULL, NULL
        UNION ALL SELECT 111, '人力资源管理', 'hr',          905538,  '0', '0', 23, 'admin', NULL, '', NULL, NULL
        UNION ALL SELECT 112, '财务管理',     'fin',         905938,  '1', '0', 24, 'admin', NULL, '', NULL, '当前阶段暂不启用'
        UNION ALL SELECT 113, '招投标管理',   'bid',         905886,  '0', '0', 25, 'admin', NULL, '', NULL, NULL
        UNION ALL SELECT 114, '系统工具',     'tool',        3,       '1', '0', 26, 'admin', NULL, '', NULL, '当前阶段暂不启用'
        UNION ALL SELECT 117, '决策支持',     'bi',          9063031, '0', '0', 27, 'admin', '2026-11-08 16:08:23', '', NULL, '决策支持模块（BI），级联菜单 9063031 及其子菜单、定时任务 module_key=bi'
        UNION ALL SELECT 116, '系统集成',     'integration', 9063000, '0', '0', 28, 'admin', '2026-11-08 10:42:22', '', NULL, '系统集成模块（钉钉/企业微信），级联菜单 9063000 及其子菜单、定时任务 module_key=integration'
       ) v
 WHERE v.`root_menu_id` IS NULL
    OR EXISTS (SELECT 1 FROM `sys_menu` s WHERE s.`menu_id` = v.`root_menu_id`);

-- -----------------------------------------------------------------------------
-- 二、自检（只读）
-- -----------------------------------------------------------------------------
SELECT 'MODULE_SEED_COUNT' AS check_item,
       CASE WHEN COUNT(*) >= 15 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM `sys_module`;

SELECT 'MODULE_ROOT_VALID' AS check_item,
       CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM `sys_module` m
WHERE m.`root_menu_id` IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM `sys_menu` s WHERE s.`menu_id` = m.`root_menu_id`);

SELECT 'MODULE_CORE_COUNT' AS check_item,
       CASE WHEN COUNT(*) = 2 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM `sys_module` WHERE `is_core` = '1';

SELECT 'MODULE_FRONTEND_KEYS' AS check_item,
       CASE WHEN COUNT(*) = 3 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM `sys_module` WHERE `module_key` IN ('pdm', 'bi', 'integration');

-- 结果明细
SELECT module_id, module_name, module_key, root_menu_id, status, is_core, order_num
  FROM `sys_module`
 ORDER BY order_num, module_id;
