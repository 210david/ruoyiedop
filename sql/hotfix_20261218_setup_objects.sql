-- =============================================================================
-- 补齐脚本：系统启用引导 / 首页配置 / 系统授权 / 数据回收站 / 到期提醒
-- 生成日期：2026-12-18
--
-- 【现象】
--   进入「系统管理 → 系统启用引导」报：
--     数据保存失败：Table 'edop_cfsp.sys_user_guide_done' doesn't exist
--     请检查表单字段与数据表是否一致，或联系管理员
--   打开「数据回收站」或删除流程实例时，还会继续报 flow_recycle_bin 不存在。
--
-- 【根因】
--   以下三个功能脚本只到过开发库，从未并入生产增量包（upgrade_*_all.sql）：
--     sql/add_setup_guide_home_license_recyclebin_20261202.sql  引导/首页配置/授权/回收站
--     sql/upgrade_20261203_flow_recycle_bin.sql                 流程实例回收站表
--     sql/safety_remind_config_20261207.sql                     到期提醒周期配置 + 定时任务
--   实测「基线 + upgrade_20261218_all.sql」建出的库仍缺：2 张表、13 个菜单（含 44 条授权）、
--   6 个 sys_config、1 条字典、2 个定时任务。页面能打开是因为菜单可能在其它批次补过，
--   但底层表和配置缺失，一保存/查询就报错。
--
-- 【内容】本脚本只补缺失对象，不做菜单全量同步、不改既有菜单归属（除下列守卫式归组）：
--   1) 表：sys_user_guide_done、flow_recycle_bin
--   2) 菜单：组织用户管理(90649063)、系统设置(90649064) 及引导/首页配置/授权/回收站 11 个子项
--   3) 角色授权：拥有系统管理相关菜单的角色，补授上述菜单（只增不删）
--   4) 配置：sys.setup.guide.enabled / sys.setup.guide.done / sys.home.systemName / sys.home.logo
--            safety.cert.remind.days / oa.vehicle.insurance.remind.days
--   5) 字典：safety_remind_type 增加 9=车辆保险到期
--   6) 定时任务：安全生产到期提醒扫描、车辆保险到期提醒扫描
--
-- 【幂等】全部 CREATE TABLE IF NOT EXISTS / INSERT ... WHERE NOT EXISTS；
--         菜单归组用 UPDATE ... AND parent_id = 1 守卫，已是目标结构时不生效。
-- 【用法】已有库（含生产）：
--   mysql -uroot -p --default-character-set=utf8mb4 edop_cfsp < hotfix_20261218_setup_objects.sql
--   全新环境不需要单独跑本脚本，内容已并入 upgrade_20261218_all.sql 段 6。
-- =============================================================================

SET NAMES utf8mb4;

-- -----------------------------------------------------------------------------
-- 一、缺表补齐
-- -----------------------------------------------------------------------------
-- 1.1 用户引导完成记录（系统启用引导页保存「已完成」时写入）
CREATE TABLE IF NOT EXISTS `sys_user_guide_done` (
  `user_id`   bigint   NOT NULL COMMENT '用户ID',
  `done_time` datetime DEFAULT NULL COMMENT '完成时间',
  PRIMARY KEY (`user_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='用户引导完成记录';

-- 1.2 流程实例回收站（删除流程实例前快照归档）
CREATE TABLE IF NOT EXISTS `flow_recycle_bin` (
  `recycle_id`      bigint       NOT NULL AUTO_INCREMENT COMMENT '归档记录ID',
  `instance_id`     varchar(64)  NOT NULL COMMENT '流程实例ID',
  `process_key`     varchar(128) DEFAULT '' COMMENT '流程KEY',
  `process_name`    varchar(200) DEFAULT '' COMMENT '流程名称',
  `title`           varchar(500) DEFAULT '' COMMENT '流程标题',
  `business_key`    varchar(64)  DEFAULT '' COMMENT '业务单据ID',
  `start_user`      varchar(64)  DEFAULT '' COMMENT '发起人ID',
  `start_user_name` varchar(64)  DEFAULT '' COMMENT '发起人姓名',
  `start_time`      datetime     DEFAULT NULL COMMENT '发起时间',
  `end_time`        datetime     DEFAULT NULL COMMENT '结束时间',
  `snapshot`        longtext     COMMENT '流程数据快照JSON（ACT_HI_*历史+变量大对象+审批意见+抄送+扩展）',
  `deleted_by`      varchar(64)  DEFAULT '' COMMENT '删除人',
  `deleted_time`    datetime     DEFAULT NULL COMMENT '删除时间',
  PRIMARY KEY (`recycle_id`),
  UNIQUE KEY `uk_instance_id` (`instance_id`),
  KEY `idx_deleted_time` (`deleted_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='流程实例回收站（删除快照归档）';

-- -----------------------------------------------------------------------------
-- 二、菜单补齐（系统管理下：组织用户管理 / 系统设置 + 引导、首页配置、授权、回收站）
-- -----------------------------------------------------------------------------
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649063, '组织用户管理', 1, 1, 'org-user', NULL, NULL, NULL, 1, 0, 'M', 0, 0, '', 'peoples', 'admin', NOW(), '组织与用户权限管理目录'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649063);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649064, '系统设置', 1, 2, 'sys-config', NULL, NULL, NULL, 1, 0, 'M', 0, 0, '', 'system', 'admin', NOW(), '系统基础配置目录'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649064);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649065, '系统启用引导', 90649064, 8, 'setupGuide', 'system/setupGuide/index', '', '', 1, 0, 'C', 0, 0, 'system:setupGuide:query', 'checkbox', 'admin', NOW(), '系统启用向导：管理员配置/普通用户使用引导，含开关与重置'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649065);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649066, '引导完成标记', 90649065, 1, '', '', '', '', 1, 0, 'F', 0, 0, 'system:setupGuide:complete', '#', 'admin', NOW(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649066);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649067, '引导设置', 90649065, 2, '', '', '', '', 1, 0, 'F', 0, 0, 'system:setupGuide:setting', '#', 'admin', NOW(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649067);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649068, '引导重置', 90649065, 3, '', '', '', '', 1, 0, 'F', 0, 0, 'system:setupGuide:reset', '#', 'admin', NOW(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649068);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649069, '首页配置', 90649064, 8, 'homeConfig', 'system/homeConfig/index', NULL, NULL, 1, 0, 'C', 0, 0, 'system:config:query', 'color', 'admin', NOW(), '系统名称与Logo配置'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649069);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649071, '系统授权', 90649064, 9, 'license', 'system/license/index', '', '', 1, 0, 'C', 0, 0, 'system:license:query', 'validCode', 'admin', NOW(), '系统授权信息与License导入（仅展示不硬控）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649071);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649072, '授权导入', 90649071, 1, '', '', '', '', 1, 0, 'F', 0, 0, 'system:license:import', '#', 'admin', NOW(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649072);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649073, '数据回收站', 90649064, 10, 'recycleBin', 'system/recycleBin/index', NULL, NULL, 1, 0, 'C', 0, 0, 'system:recycleBin:list', 'recycle', 'admin', NOW(), '汇总软删除业务数据，支持恢复与彻底删除'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649073);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649074, '回收站数据详情', 90649073, 1, '', NULL, NULL, '', 1, 0, 'F', 0, 0, 'system:recycleBin:query', '#', 'admin', NOW(), '查看回收站记录详情'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649074);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649075, '回收站数据恢复', 90649073, 2, '', NULL, NULL, '', 1, 0, 'F', 0, 0, 'system:recycleBin:restore', '#', 'admin', NOW(), '恢复软删除数据'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649075);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649076, '回收站数据彻底删除', 90649073, 3, '', NULL, NULL, '', 1, 0, 'F', 0, 0, 'system:recycleBin:purge', '#', 'admin', NOW(), '物理删除回收站数据（不可恢复）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649076);

-- -----------------------------------------------------------------------------
-- 三、菜单归组（守卫式：仅当菜单仍直接挂在「系统管理(1)」下时才移动，已是目标结构则跳过）
-- -----------------------------------------------------------------------------
UPDATE sys_menu SET parent_id = 90649063, order_num = 1 WHERE menu_id = 103 AND parent_id = 1;
UPDATE sys_menu SET parent_id = 90649063, order_num = 2 WHERE menu_id = 100 AND parent_id = 1;
UPDATE sys_menu SET parent_id = 90649063, order_num = 3 WHERE menu_id = 104 AND parent_id = 1;
UPDATE sys_menu SET parent_id = 90649063, order_num = 4 WHERE menu_id = 101 AND parent_id = 1;
UPDATE sys_menu SET parent_id = 90649064, order_num = 1 WHERE menu_id = 105 AND parent_id = 1;
UPDATE sys_menu SET parent_id = 90649064, order_num = 2 WHERE menu_id = 102 AND parent_id = 1;
UPDATE sys_menu SET parent_id = 90649064, order_num = 3 WHERE menu_id = 106 AND parent_id = 1;
UPDATE sys_menu SET parent_id = 90649064, order_num = 4 WHERE menu_id = 905883 AND parent_id = 1;
UPDATE sys_menu SET parent_id = 90649064, order_num = 5 WHERE menu_id = 119 AND parent_id = 1;
UPDATE sys_menu SET parent_id = 90649064, order_num = 6 WHERE menu_id = 118 AND parent_id = 1;
UPDATE sys_menu SET parent_id = 90649064, order_num = 7 WHERE menu_id = 120 AND parent_id = 1;

-- -----------------------------------------------------------------------------
-- 四、角色授权（只增不删）
-- -----------------------------------------------------------------------------
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT DISTINCT r.role_id, m.mid
FROM sys_role r
JOIN (
  SELECT 90649063 AS mid UNION ALL SELECT 90649064
  UNION ALL SELECT 90649065 UNION ALL SELECT 90649066 UNION ALL SELECT 90649067 UNION ALL SELECT 90649068
  UNION ALL SELECT 90649069 UNION ALL SELECT 90649071 UNION ALL SELECT 90649072
  UNION ALL SELECT 90649073 UNION ALL SELECT 90649074 UNION ALL SELECT 90649075 UNION ALL SELECT 90649076
) m
WHERE EXISTS (
  SELECT 1 FROM sys_role_menu rm JOIN sys_menu sm ON sm.menu_id = rm.menu_id
  WHERE rm.role_id = r.role_id
    AND (sm.menu_id = 1 OR sm.parent_id IN (1, 90649063, 90649064, 905829, 108, 2))
)
AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = r.role_id AND x.menu_id = m.mid);

-- -----------------------------------------------------------------------------
-- 五、系统配置（引导/首页配置/到期提醒）
-- -----------------------------------------------------------------------------
INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)
SELECT t.a, t.b, t.c, t.d, 'admin', NOW(), t.g FROM (
  SELECT '系统启用引导开关' AS a, 'sys.setup.guide.enabled' AS b, 'true' AS c, 'Y' AS d, '自动引导总开关：true=启用 false=关闭（对管理员和普通用户同时生效）' AS g
  UNION ALL SELECT '系统启用引导完成标记', 'sys.setup.guide.done', 'false', 'Y', '管理员系统引导完成标记：true=已完成'
  UNION ALL SELECT '首页配置-系统名称', 'sys.home.systemName', '', 'Y', '侧边栏标题及浏览器标签页名称，留空使用默认标题'
  UNION ALL SELECT '首页配置-系统Logo', 'sys.home.logo', '', 'Y', '侧边栏Logo图片URL，留空使用默认Logo'
  UNION ALL SELECT '证照到期提前提醒天数', 'safety.cert.remind.days', '30', 'N', '证照有效期前N天生成到期提醒，可在证照管理列表页提醒配置中修改'
  UNION ALL SELECT '车辆保险到期提前提醒天数', 'oa.vehicle.insurance.remind.days', '30', 'N', '车辆保险到期前N天生成到期提醒，可在车辆管理列表页提醒配置中修改'
) t
WHERE NOT EXISTS (SELECT 1 FROM sys_config c WHERE c.config_key = t.b);

-- -----------------------------------------------------------------------------
-- 六、字典：提醒类型 9 = 车辆保险到期
-- -----------------------------------------------------------------------------
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 9, '车辆保险到期', '9', 'safety_remind_type', '', 'warning', 'N', '0', 'admin', NOW(), '车辆保险到期提醒'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'safety_remind_type' AND dict_value = '9');

-- -----------------------------------------------------------------------------
-- 七、定时任务：到期提醒扫描（每天 08:00）
-- -----------------------------------------------------------------------------
INSERT INTO sys_job (job_name, job_group, module_key, invoke_target, cron_expression, misfire_policy, concurrent, status, create_by, create_time, remark)
SELECT '安全生产到期提醒扫描', 'DEFAULT', 'safety', 'safetyRemindTask.scanExpiryRemind', '0 0 8 * * ?', '3', '1', '0', 'admin', NOW(), '证照/特种作业证/设备检验/应急物资/隐患超期/风险复评/危化品库存到期提醒扫描，同对象未处理提醒去重更新'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_job WHERE invoke_target = 'safetyRemindTask.scanExpiryRemind');

INSERT INTO sys_job (job_name, job_group, module_key, invoke_target, cron_expression, misfire_policy, concurrent, status, create_by, create_time, remark)
SELECT '车辆保险到期提醒扫描', 'DEFAULT', 'oa', 'oaVehicleRemindTask.scanVehicleInsuranceRemind', '0 0 8 * * ?', '3', '1', '0', 'admin', NOW(), '车辆保险到期提醒扫描，提前天数可在车辆管理提醒配置中设置'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_job WHERE invoke_target = 'oaVehicleRemindTask.scanVehicleInsuranceRemind');


-- -----------------------------------------------------------------------------
-- 九、补列：销售开单明细的发货仓库 / 明细备注
--     背景：2026-12-08「开单出库明细级仓库」脚本（add_upgrade_mk_order_item_outbound_20261208.sql）
--           未并入增量包，生产库缺 mk_order_item.warehouse_id，打开订单明细或保存开单时报
--           Unknown column 'oi.warehouse_id' in 'field list'。
--     幂等：先查 information_schema，列不存在才 ALTER。
-- -----------------------------------------------------------------------------
SET @fix_col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_order_item' AND COLUMN_NAME = 'warehouse_id');
SET @fix_col_sql := IF(@fix_col_exists = 0,
  'ALTER TABLE mk_order_item ADD COLUMN warehouse_id bigint DEFAULT NULL COMMENT ''发货仓库ID（开单出库时按明细选择，默认一楼成品库）'' AFTER subtotal',
  'SET @fix_noop := 1');
PREPARE fix_col_stmt FROM @fix_col_sql; EXECUTE fix_col_stmt; DEALLOCATE PREPARE fix_col_stmt;

SET @fix_col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_order_item' AND COLUMN_NAME = 'remark');
SET @fix_col_sql := IF(@fix_col_exists = 0,
  'ALTER TABLE mk_order_item ADD COLUMN remark varchar(500) DEFAULT NULL COMMENT ''明细备注（如赠品说明）''',
  'SET @fix_noop := 1');
PREPARE fix_col_stmt FROM @fix_col_sql; EXECUTE fix_col_stmt; DEALLOCATE PREPARE fix_col_stmt;

-- -----------------------------------------------------------------------------
-- 十、自检（只读）
-- -----------------------------------------------------------------------------
SELECT 'FIX_20261218_TABLES' AS check_item,
       CASE WHEN COUNT(*) = 2 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME IN ('sys_user_guide_done', 'flow_recycle_bin');

SELECT 'FIX_20261218_MENUS' AS check_item,
       CASE WHEN COUNT(*) = 13 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu m
JOIN (
  SELECT 90649063 AS mid, '组织用户管理' AS nm UNION ALL SELECT 90649064, '系统设置'
  UNION ALL SELECT 90649065, '系统启用引导' UNION ALL SELECT 90649066, '引导完成标记'
  UNION ALL SELECT 90649067, '引导设置'     UNION ALL SELECT 90649068, '引导重置'
  UNION ALL SELECT 90649069, '首页配置'     UNION ALL SELECT 90649071, '系统授权'
  UNION ALL SELECT 90649072, '授权导入'     UNION ALL SELECT 90649073, '数据回收站'
  UNION ALL SELECT 90649074, '回收站数据详情' UNION ALL SELECT 90649075, '回收站数据恢复'
  UNION ALL SELECT 90649076, '回收站数据彻底删除'
) e ON e.mid = m.menu_id AND e.nm = m.menu_name;

SELECT 'FIX_20261218_CONFIGS' AS check_item,
       CASE WHEN COUNT(*) = 6 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_config WHERE config_key IN ('sys.setup.guide.enabled','sys.setup.guide.done','sys.home.systemName','sys.home.logo','safety.cert.remind.days','oa.vehicle.insurance.remind.days');

SELECT 'FIX_20261218_DICT' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_dict_data WHERE dict_type = 'safety_remind_type' AND dict_value = '9';

SELECT 'FIX_20261218_JOBS' AS check_item,
       CASE WHEN COUNT(*) = 2 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_job WHERE invoke_target IN ('safetyRemindTask.scanExpiryRemind', 'oaVehicleRemindTask.scanVehicleInsuranceRemind');

SELECT 'FIX_20261218_GRANTS' AS check_item,
       CASE WHEN COUNT(*) >= 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_role_menu WHERE menu_id = 90649065;


SELECT 'FIX_20261218_ORDER_ITEM_COL' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_order_item' AND COLUMN_NAME = 'warehouse_id';

-- 结果明细
SELECT menu_id, menu_name, parent_id, menu_type, perms FROM sys_menu WHERE menu_id BETWEEN 90649063 AND 90649076 ORDER BY menu_id;
