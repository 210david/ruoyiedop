-- ============================================================
-- 销售换货审批流升级（对齐销售退货审批）
-- 状态机：4=草稿 0=待审批 1=已完成(审批通过并过账) 2=已驳回
-- 日期：2026-11-26
-- ============================================================
USE RUOYI_DWX;


-- 一、mk_sale_exchange 增加审批三字段（幂等）
SET @dbname = DATABASE();

SET @col = (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA=@dbname AND TABLE_NAME='mk_sale_exchange' AND COLUMN_NAME='approve_opinion');
SET @sql = IF(@col=0,
  'ALTER TABLE mk_sale_exchange ADD COLUMN approve_opinion VARCHAR(500) NULL COMMENT ''审批意见'' AFTER summary',
  'SELECT 1');
PREPARE s FROM @sql; EXECUTE s; DEALLOCATE PREPARE s;

SET @col = (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA=@dbname AND TABLE_NAME='mk_sale_exchange' AND COLUMN_NAME='approve_by');
SET @sql = IF(@col=0,
  'ALTER TABLE mk_sale_exchange ADD COLUMN approve_by VARCHAR(64) NULL COMMENT ''审批人'' AFTER approve_opinion',
  'SELECT 1');
PREPARE s FROM @sql; EXECUTE s; DEALLOCATE PREPARE s;

SET @col = (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA=@dbname AND TABLE_NAME='mk_sale_exchange' AND COLUMN_NAME='approve_time');
SET @sql = IF(@col=0,
  'ALTER TABLE mk_sale_exchange ADD COLUMN approve_time DATETIME NULL COMMENT ''审批时间'' AFTER approve_by',
  'SELECT 1');
PREPARE s FROM @sql; EXECUTE s; DEALLOCATE PREPARE s;

-- 二、审批日志表（镜像 mk_order_return_approve_log）
CREATE TABLE IF NOT EXISTS mk_sale_exchange_approve_log (
  log_id          BIGINT       NOT NULL AUTO_INCREMENT COMMENT '记录ID',
  exchange_id     BIGINT       NOT NULL                COMMENT '换货单ID',
  action_type     CHAR(1)      NOT NULL                COMMENT '操作类型（1提交审批 2审批通过 3审批驳回）',
  approve_opinion VARCHAR(500) NULL                    COMMENT '审批意见',
  approve_by      VARCHAR(64)  NULL                    COMMENT '操作人',
  approve_time    DATETIME     NULL                    COMMENT '操作时间',
  PRIMARY KEY (log_id),
  KEY idx_seal_exchange_id (exchange_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='销售换货审批记录';

-- 三、存量数据迁移：旧草稿 status='0' → 新草稿 '4'（旧语义 0=草稿，新语义 0=待审批）
-- 注意：须在新版后端上线前执行
UPDATE mk_sale_exchange SET status = '4' WHERE status = '0';

-- 四、按钮权限：换货审批（镜像退货审批 marketing:return:approve）
DELETE FROM sys_role_menu WHERE menu_id IN (907134, 907135);
DELETE FROM sys_menu     WHERE menu_id IN (907134, 907135);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
VALUES (907134, '换货审批', 907132, 1, '', NULL, '', '', 1, 0, 'F', '0', '0', 'marketing:exchange:approve', '#', 'admin', sysdate(), '销售换货审批按钮'),
       (907135, '换货提交', 907132, 2, '', NULL, '', '', 1, 0, 'F', '0', '0', 'marketing:exchange:submit',  '#', 'admin', sysdate(), '销售换货提交审批按钮');

-- 授权给拥有换货页面菜单的角色
INSERT IGNORE INTO sys_role_menu (role_id, menu_id)
SELECT rm.role_id, m.menu_id FROM sys_role_menu rm
JOIN sys_menu m ON m.menu_id IN (907134, 907135)
WHERE rm.menu_id = 907132;

-- 验证：
-- SHOW COLUMNS FROM mk_sale_exchange LIKE 'approve%';
-- SELECT menu_id,menu_name,perms FROM sys_menu WHERE menu_id IN (907134,907135);
-- SELECT status,COUNT(*) FROM mk_sale_exchange GROUP BY status;  -- 不应再有 '0'
