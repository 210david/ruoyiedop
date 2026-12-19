-- =====================================================================
-- EDOP cfsp 数据库热修（2026-12-19）：历史消息跳转链接修正
-- 目标库：edop_cfsp
-- 背景：菜单迁移后，mk/pms 订单审批消息与 dms 备件预警消息的 redirect_url
--       指向已不存在的旧路径，消息中心点击「前往处理」提示
--       “处理页面暂未配置，请联系管理员”。
-- 处理：按业务单据回填单号，跳转改到现行页面并支持按单号定位；
--       单据已删除的历史消息跳到订单列表页。
-- 幂等：可重复执行，第二遍零变更。
-- 配套：生成端代码修复（mk/pms/dms 消息跳转）已在各分支代码仓提交。
-- =====================================================================

SET NAMES utf8mb4;

UPDATE sys_message m
JOIN mk_order o ON m.biz_id = o.order_id
SET m.redirect_url = CONCAT('/mk/order-execution/order?orderNo=', o.order_no)
WHERE m.biz_source = 'mk' AND m.redirect_url LIKE '/mk/contract/order?%';

UPDATE sys_message m
JOIN pms_purchase_order o ON m.biz_id = o.order_id
SET m.redirect_url = CONCAT('/pms/receive/order?orderNo=', o.order_no)
WHERE m.biz_source = 'pms' AND m.redirect_url LIKE '/pms/contract/order?%';

UPDATE sys_message SET redirect_url = CONCAT('/bi/statistics/dms/partflow', SUBSTRING(redirect_url, CHAR_LENGTH('/dms/dashboard/partflow') + 1))
WHERE redirect_url LIKE '/dms/dashboard/partflow%';

-- 兜底：业务单据已删除、无法回填单号的历史消息，跳转到订单列表页
UPDATE sys_message SET redirect_url = '/mk/order-execution/order'
WHERE redirect_url LIKE '/mk/contract/order?%';

UPDATE sys_message SET redirect_url = '/pms/receive/order'
WHERE redirect_url LIKE '/pms/contract/order?%';

-- 自检：应返回 PASS
SELECT 'HOTFIX_20261219_STALE_REDIRECTS' AS check_item,
       CASE WHEN NOT EXISTS (SELECT 1 FROM sys_message WHERE status = '1'
            AND (redirect_url LIKE '/mk/contract/order%'
                 OR redirect_url LIKE '/pms/contract/order%'
                 OR redirect_url LIKE '/dms/dashboard/partflow%'))
            THEN 'PASS' ELSE 'FAIL' END AS check_result;

-- 版本登记
CREATE TABLE IF NOT EXISTS sys_db_version (
  id BIGINT NOT NULL AUTO_INCREMENT COMMENT '主键',
  script_name VARCHAR(200) NOT NULL COMMENT '脚本文件名',
  script_version VARCHAR(50) NOT NULL COMMENT '脚本版本号',
  checksum VARCHAR(64) DEFAULT NULL COMMENT '脚本MD5',
  applied_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '执行时间',
  applied_by VARCHAR(64) DEFAULT NULL COMMENT '执行人',
  PRIMARY KEY (id),
  KEY idx_script_version (script_version)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='数据库版本登记';

INSERT INTO sys_db_version (script_name, script_version, checksum, applied_by)
SELECT 'hotfix_20261219_message_redirect.sql', '20261219_HOTFIX_R1', NULL, USER() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_db_version WHERE script_version = '20261219_HOTFIX_R1');

-- =====================================================================
-- [补列] 销售开单明细级仓库：mk_order_item 补 warehouse_id 列（2026-12-19 追加）
-- 背景：12/8 开发库执行了 sql/add_upgrade_mk_order_item_outbound_20261208.sql
--       （明细级发货仓库 + 明细备注），但该脚本未随任何升级包发布，生产库缺失，
--       导致销售开单保存/详情报 Unknown column 'oi.warehouse_id'。
-- 处理：幂等补列（列已存在则跳过，不动业务数据）。
-- =====================================================================

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_order_item' AND COLUMN_NAME = 'warehouse_id');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE mk_order_item ADD COLUMN warehouse_id bigint DEFAULT NULL COMMENT ''发货仓库ID（开单出库时按明细选择，默认一楼成品库）'' AFTER subtotal',
  'SELECT ''mk_order_item.warehouse_id already exists'' AS info');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_order_item' AND COLUMN_NAME = 'remark');
SET @sql := IF(@col_exists = 0,
  'ALTER TABLE mk_order_item ADD COLUMN remark varchar(500) DEFAULT NULL COMMENT ''明细备注（如赠品说明）''',
  'SELECT ''mk_order_item.remark already exists'' AS info');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 自检：应返回 PASS
SELECT 'MK_ITEM_COLS' AS check_item,
       CASE WHEN (SELECT COUNT(*) FROM information_schema.COLUMNS
            WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_order_item'
            AND COLUMN_NAME IN ('warehouse_id','remark')) = 2
            THEN 'PASS' ELSE 'FAIL' END AS check_result;
