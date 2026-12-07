-- ============================================================
-- 流程台账前台菜单修复（幂等，可重复执行）
-- 日期：2026-12-07
-- 现象：台账配置里启用了 N 个台账，前台「流程台账」目录只显示部分菜单
-- 原因：历史升级脚本按 menu_id 9064600~9064699 整段删除菜单，已生成的
--       台账子菜单被清掉；台账授权(flow_ledger_grant)只控制数据范围，
--       菜单显示由 sys_menu 决定，与授权无关
-- 处理：为所有未删除的台账补建缺失的二级菜单，回写 menu_id，
--       同步菜单状态（停用台账的菜单同步停用），角色授权沿用「流程台账」目录
-- 执行：mysql -u<用户> -p <库名> < flow_ledger_menu_repair_20261207.sql
-- ============================================================

SET NAMES utf8mb4;

-- 0. flow_ledger 瀛樺湪浣嗙己 menu_id 鍒楁椂鍏堣ˉ鍒楋紙鍘嗗彶搴撴湭鎵ц flow_ledger_menu_20261118.sql 浼氬鑷村彴璐︽煡璇㈡姤 Unknown column 'menu_id'锛?SET @ddl := (SELECT IF(
    EXISTS(SELECT 1 FROM information_schema.TABLES
            WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'flow_ledger')
    AND NOT EXISTS(SELECT 1 FROM information_schema.COLUMNS
            WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'flow_ledger' AND COLUMN_NAME = 'menu_id'),
    'ALTER TABLE flow_ledger ADD COLUMN menu_id bigint(20) DEFAULT NULL COMMENT ''鍓嶅彴鑿滃崟ID'' AFTER order_num',
    'DO 0'));
PREPARE stmt_add_menu_id FROM @ddl;
EXECUTE stmt_add_menu_id;
DEALLOCATE PREPARE stmt_add_menu_id;

DROP PROCEDURE IF EXISTS sp_flow_ledger_menu_repair;
DELIMITER $$
CREATE PROCEDURE sp_flow_ledger_menu_repair()
BEGIN
  -- flow_ledger 表或 menu_id 列不存在时直接跳过（未启用台账功能的环境）
  IF NOT EXISTS (SELECT 1 FROM information_schema.TABLES
                  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'flow_ledger')
     OR NOT EXISTS (SELECT 1 FROM information_schema.COLUMNS
                  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'flow_ledger' AND COLUMN_NAME = 'menu_id')
     OR NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064600) THEN
    SELECT 'SKIP: flow_ledger 或「流程台账」目录菜单(9064600)不存在' AS repair_result;
  ELSE
    -- 1. 补建缺失的台账子菜单（按 path = l<ledger_id> 判重）
    INSERT INTO sys_menu(parent_id, menu_name, order_num, path, component, `query`,
                         is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
    SELECT 9064600, l.ledger_name, IFNULL(l.order_num, 0), CONCAT('l', l.ledger_id),
           'flowable/ledger/portal', CONCAT('{"ledgerId":', l.ledger_id, '}'),
           '1', '0', 'C', '0', IFNULL(l.status, '0'),
           'flowable:ledger:view', 'table', 'admin', NOW()
      FROM flow_ledger l
      LEFT JOIN sys_menu m ON m.parent_id = 9064600 AND m.path = CONCAT('l', l.ledger_id)
     WHERE l.del_flag = '0' AND m.menu_id IS NULL;

    -- 2. 回写台账关联菜单ID
    UPDATE flow_ledger l
      JOIN sys_menu m ON m.parent_id = 9064600 AND m.path = CONCAT('l', l.ledger_id)
       SET l.menu_id = m.menu_id
     WHERE l.del_flag = '0' AND IFNULL(l.menu_id, 0) <> m.menu_id;

    -- 3. 菜单状态与台账状态同步（停用台账的子菜单同步停用）
    UPDATE sys_menu m
      JOIN flow_ledger l ON l.menu_id = m.menu_id AND l.del_flag = '0'
       SET m.status = l.status, m.menu_name = l.ledger_name
     WHERE m.parent_id = 9064600;

    -- 4. 子菜单角色授权：沿用「流程台账」目录已授权的角色
    INSERT IGNORE INTO sys_role_menu(role_id, menu_id)
    SELECT DISTINCT rm.role_id, m.menu_id
      FROM sys_role_menu rm
      JOIN sys_menu m ON m.parent_id = 9064600 AND m.menu_type = 'C'
     WHERE rm.menu_id = 9064600;

    SELECT 'REPAIR_DONE' AS repair_result,
           (SELECT COUNT(*) FROM sys_menu WHERE parent_id = 9064600 AND menu_type = 'C') AS ledger_menu_count,
           (SELECT COUNT(*) FROM flow_ledger WHERE del_flag = '0') AS ledger_count;
  END IF;
END$$
DELIMITER ;

CALL sp_flow_ledger_menu_repair();
DROP PROCEDURE IF EXISTS sp_flow_ledger_menu_repair;
