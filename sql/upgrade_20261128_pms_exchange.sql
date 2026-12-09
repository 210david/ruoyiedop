-- ============================================================
-- 20261128 采购换货管理 + 移除耗用登记菜单
-- 目标库：ruoyi_zbsl
-- 纪律：幂等可重跑（CREATE TABLE IF NOT EXISTS / WHERE NOT EXISTS）
-- 内容：
--   1. pms_exchange / pms_exchange_item 建表
--   2. 字典 pms_exchange_status
--   3. 编号规则 pms_exchange
--   4. 菜单：采购订单执行下新增「采购换货」
--   5. 移除「耗用登记」菜单（ZBSL 无对应前后端实现，页面空白）
-- ============================================================
SET NAMES utf8mb4;

-- ---------- 1. 建表 ----------
CREATE TABLE IF NOT EXISTS `pms_exchange` (
  `exchange_id`      bigint        NOT NULL AUTO_INCREMENT COMMENT '换货ID',
  `exchange_no`      varchar(64)   NOT NULL                COMMENT '换货单号',
  `order_id`         bigint                                 COMMENT '采购订单ID',
  `order_no`         varchar(64)                            COMMENT '采购订单号（冗余）',
  `supplier_id`      bigint                                 COMMENT '供应商ID',
  `supplier_name`    varchar(255)                           COMMENT '供应商名称（冗余）',
  `total_qty`        decimal(14,2) DEFAULT 0                COMMENT '换货总数量',
  `exchange_reason`  varchar(500)                           COMMENT '换货原因',
  `exchange_status`  char(1)       DEFAULT '0'              COMMENT '换货状态（0待审批 1已批准 2已驳回 3已完成，字典 pms_exchange_status）',
  `approve_opinion`  varchar(500)                           COMMENT '审批意见',
  `approve_by`       varchar(64)                            COMMENT '审批人',
  `approve_time`     datetime                               COMMENT '审批时间',
  `finish_date`      date                                   COMMENT '换货完成日期',
  `del_flag`         char(1)       DEFAULT '0'              COMMENT '删除标志',
  `create_by`        varchar(64)   DEFAULT ''               COMMENT '创建者',
  `create_time`      datetime                               COMMENT '创建时间',
  `update_by`        varchar(64)   DEFAULT ''               COMMENT '更新者',
  `update_time`      datetime                               COMMENT '更新时间',
  `remark`           varchar(500)                           COMMENT '备注',
  PRIMARY KEY (`exchange_id`),
  UNIQUE KEY `uk_exchange_no` (`exchange_no`),
  KEY `idx_exchange_status` (`exchange_status`),
  KEY `idx_exchange_order` (`order_id`),
  KEY `idx_exchange_supplier` (`supplier_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='采购换货表';

CREATE TABLE IF NOT EXISTS `pms_exchange_item` (
  `item_id`          bigint        NOT NULL AUTO_INCREMENT COMMENT '明细ID',
  `exchange_id`      bigint        NOT NULL                COMMENT '换货ID',
  `material_id`      bigint                                 COMMENT '物料ID',
  `material_code`    varchar(64)                            COMMENT '物料编码（冗余）',
  `material_name`    varchar(255)                           COMMENT '物料名称（冗余）',
  `spec_model`       varchar(255)                           COMMENT '规格型号（冗余）',
  `unit`             varchar(20)                            COMMENT '单位（冗余）',
  `exchange_qty`     decimal(14,2)                          COMMENT '换货数量',
  `exchange_reason`  varchar(500)                           COMMENT '换货原因',
  `del_flag`         char(1)       DEFAULT '0'              COMMENT '删除标志',
  PRIMARY KEY (`item_id`),
  KEY `idx_exchange_item_exchange` (`exchange_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='采购换货明细表';

-- ---------- 2. 字典 pms_exchange_status ----------
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark)
SELECT '采购换货状态','pms_exchange_status','0','admin',NOW(),'采购换货状态字典'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type='pms_exchange_status');

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time)
SELECT 1,'待审批','0','pms_exchange_status','','info','Y','0','admin',NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='pms_exchange_status' AND dict_value='0');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time)
SELECT 2,'已批准','1','pms_exchange_status','','primary','N','0','admin',NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='pms_exchange_status' AND dict_value='1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time)
SELECT 3,'已驳回','2','pms_exchange_status','','danger','N','0','admin',NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='pms_exchange_status' AND dict_value='2');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time)
SELECT 4,'已完成','3','pms_exchange_status','','success','N','0','admin',NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='pms_exchange_status' AND dict_value='3');

-- ---------- 3. 编号规则 ----------
INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, current_seq, connector, prefix_field_enabled, status, create_by, create_time, remark, auto_enabled)
SELECT 'pms_exchange','pms','采购换货单号','CGHH','yyyyMMdd','1',4,1,1,0,'','0','0','admin',NOW(),'采购换货单号规则（CGHH+yyyyMMdd+4位日重置序列）','1'
WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code='pms_exchange');

-- ---------- 4. 菜单：采购订单执行下新增「采购换货」 ----------
-- 父目录：采购订单执行（4441，若不存在则按名称查）
SET @execParentId = (SELECT menu_id FROM sys_menu WHERE menu_id = 4441 LIMIT 1);
SET @execParentId = IFNULL(@execParentId, (SELECT menu_id FROM sys_menu WHERE menu_name = '采购订单执行' LIMIT 1));

INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '采购换货', @execParentId, 5, 'exchange', 'pms/exchange/index', '', 'PmsExchange', 1, 0, 'C', '0', '0', 'pms:exchange:list', 'swap', 'admin', NOW(), '采购订单收货后与供应商换货处理'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_name='采购换货' AND parent_id=@execParentId AND menu_type='C');

SET @exMenuId = (SELECT menu_id FROM sys_menu WHERE menu_name='采购换货' AND parent_id=@execParentId AND menu_type='C' LIMIT 1);

INSERT INTO sys_menu (menu_name, parent_id, order_num, path, menu_type, visible, status, perms, create_by, create_time)
SELECT '换货查询', @exMenuId, 1, '', 'F', '0', '0', 'pms:exchange:query', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='pms:exchange:query' AND parent_id=@exMenuId);
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, menu_type, visible, status, perms, create_by, create_time)
SELECT '换货新增', @exMenuId, 2, '', 'F', '0', '0', 'pms:exchange:add', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='pms:exchange:add' AND parent_id=@exMenuId);
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, menu_type, visible, status, perms, create_by, create_time)
SELECT '换货修改', @exMenuId, 3, '', 'F', '0', '0', 'pms:exchange:edit', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='pms:exchange:edit' AND parent_id=@exMenuId);
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, menu_type, visible, status, perms, create_by, create_time)
SELECT '换货删除', @exMenuId, 4, '', 'F', '0', '0', 'pms:exchange:remove', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='pms:exchange:remove' AND parent_id=@exMenuId);
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, menu_type, visible, status, perms, create_by, create_time)
SELECT '换货导出', @exMenuId, 5, '', 'F', '0', '0', 'pms:exchange:export', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='pms:exchange:export' AND parent_id=@exMenuId);

-- 给采购相关角色授权（采购总监500 / 采购经理501 / 采购员502 若存在则授权，幂等）
INSERT IGNORE INTO sys_role_menu (role_id, menu_id)
SELECT r.role_id, m.menu_id
FROM sys_role r
JOIN sys_menu m ON (m.menu_id = @exMenuId OR (m.parent_id = @exMenuId))
WHERE r.role_key IN ('pms_director','pms_manager','pms_buyer')
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu rm2 WHERE rm2.role_id = r.role_id AND rm2.menu_id = m.menu_id);

-- ---------- 5. 移除「耗用登记」菜单 ----------
-- ZBSL 仓库无 pms/consumption 前后端实现，页面空白；先删按钮和角色关联，再停用隐藏菜单本身
SET @consumptionId = (SELECT menu_id FROM sys_menu WHERE menu_name='耗用登记' AND component='pms/consumption/index' LIMIT 1);
DELETE FROM sys_menu WHERE parent_id = @consumptionId;
DELETE FROM sys_role_menu WHERE menu_id = @consumptionId;
UPDATE sys_menu SET visible='1', status='1', remark=CONCAT(IFNULL(remark,''), '；2026-11-28 停用：ZBSL 无对应实现')
WHERE menu_id = @consumptionId;
