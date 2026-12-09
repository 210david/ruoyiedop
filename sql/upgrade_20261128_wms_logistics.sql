-- ============================================================
-- 仓储物流：模块更名 + 物流管理（运单管理）功能
--
-- 变更内容：
--   1) 顶级菜单「仓储管理」(2000) 更名为「仓储物流」
--   2) 新增「物流管理」目录(2140)，挂在 2000 下、盘点管理(2005)之后（order_num=7），
--      原「仓储统计分析」(9064709) 顺延为 order_num=8
--   3) 新增「运单管理」菜单(2141)及按钮权限点(2142~2146)
--   4) 新增物流运单表 wms_logistics_waybill
--   5) 新增字典 wms_logistics_status（运单状态）
--   6) 新增编号规则 wms_logistics（WL + yyyyMMdd + 4位流水）
--   7) AI导航意图种子数据
--   8) 角色授权同步：admin 补齐；已授权父菜单的角色自动补授子菜单
--
-- 执行库：RUOYI_ZBSL（各环境同名库）
-- 执行日期：2026-11-28
-- 幂等性：表/菜单/字典/规则存在性均先判断，可重复执行
-- ============================================================

SET NAMES utf8mb4;

-- ---------- 1. 顶级菜单更名：仓储管理 -> 仓储物流 ----------
UPDATE sys_menu SET menu_name = '仓储物流' WHERE menu_id = 2000 AND menu_name <> '仓储物流';

-- 「物流管理」顺延在盘点管理(2005, order_num=6)之后
UPDATE sys_menu SET order_num = 8 WHERE menu_id = 9064709 AND order_num = 7;

-- ---------- 2. 物流运单表 ----------
CREATE TABLE IF NOT EXISTS wms_logistics_waybill (
    waybill_id      BIGINT        NOT NULL AUTO_INCREMENT COMMENT '运单ID',
    waybill_no      VARCHAR(64)   NOT NULL COMMENT '运单号',
    outbound_id     BIGINT        NULL COMMENT '关联出库单ID',
    outbound_no     VARCHAR(64)   NULL COMMENT '关联出库单号',
    carrier_name    VARCHAR(100)  NOT NULL COMMENT '物流公司（承运商）',
    tracking_no     VARCHAR(100)  NULL COMMENT '承运商物流单号',
    vehicle_no      VARCHAR(50)   NULL COMMENT '车牌号',
    driver_name     VARCHAR(50)   NULL COMMENT '司机姓名',
    driver_phone    VARCHAR(30)   NULL COMMENT '司机联系电话',
    origin          VARCHAR(200)  NULL COMMENT '发货地',
    destination     VARCHAR(200)  NOT NULL COMMENT '收货地址',
    receiver_name   VARCHAR(50)   NOT NULL COMMENT '收货人',
    receiver_phone  VARCHAR(30)   NULL COMMENT '收货人电话',
    total_qty       DECIMAL(18,2) NULL COMMENT '货物件数',
    weight          DECIMAL(18,2) NULL COMMENT '重量(kg)',
    freight_amount  DECIMAL(18,2) NULL COMMENT '运费(元)',
    ship_date       DATE          NULL COMMENT '发货日期',
    sign_date       DATETIME      NULL COMMENT '签收时间',
    status          CHAR(1)       NOT NULL DEFAULT '0' COMMENT '状态(0待发货 1运输中 2已签收 3已作废)',
    del_flag        CHAR(1)       DEFAULT '0' COMMENT '删除标志(0存在 2删除)',
    create_by       VARCHAR(64)   DEFAULT '' COMMENT '创建者',
    create_time     DATETIME      NULL COMMENT '创建时间',
    update_by       VARCHAR(64)   DEFAULT '' COMMENT '更新者',
    update_time     DATETIME      NULL COMMENT '更新时间',
    remark          VARCHAR(500)  NULL COMMENT '备注',
    dept_id         BIGINT        NULL COMMENT '部门ID（数据权限）',
    PRIMARY KEY (waybill_id),
    UNIQUE KEY uk_waybill_no (waybill_no),
    KEY idx_wlw_outbound (outbound_id),
    KEY idx_wlw_status (status),
    KEY idx_wlw_dept (dept_id)
) ENGINE=InnoDB AUTO_INCREMENT=1 DEFAULT CHARSET=utf8mb4 COMMENT='物流运单表';

-- ---------- 3. 菜单：物流管理目录 + 运单管理 + 按钮权限 ----------
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, remark)
SELECT 2140, '物流管理', 2000, 7, 'logistics', '', '', '', 1, 0, 'M', '0', '0', '', 'guide', '' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 2140);
UPDATE sys_menu SET menu_name='物流管理', parent_id=2000, order_num=7, path='logistics', component='', query='', route_name='', is_frame=1, is_cache=0, menu_type='M', visible='0', status='0', perms='', icon='guide', remark='' WHERE menu_id=2140 AND (NOT (menu_name <=> '物流管理') OR NOT (parent_id <=> 2000) OR NOT (order_num <=> 7) OR NOT (path <=> 'logistics'));

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, remark)
SELECT 2141, '运单管理', 2140, 1, 'waybill', 'wms/logistics/index', '', 'WmsLogisticsWaybill', 1, 0, 'C', '0', '0', 'wms:logistics:list', 'list', '物流运单登记与跟踪' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 2141);
UPDATE sys_menu SET menu_name='运单管理', parent_id=2140, order_num=1, path='waybill', component='wms/logistics/index', query='', route_name='WmsLogisticsWaybill', is_frame=1, is_cache=0, menu_type='C', visible='0', status='0', perms='wms:logistics:list', icon='list', remark='物流运单登记与跟踪' WHERE menu_id=2141 AND (NOT (menu_name <=> '运单管理') OR NOT (parent_id <=> 2140) OR NOT (order_num <=> 1) OR NOT (path <=> 'waybill'));

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, remark)
SELECT 2142, '运单查询', 2141, 1, '', '', '', '', 1, 0, 'F', '0', '0', 'wms:logistics:query', '#', '' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 2142);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, remark)
SELECT 2143, '运单新增', 2141, 2, '', '', '', '', 1, 0, 'F', '0', '0', 'wms:logistics:add', '#', '' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 2143);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, remark)
SELECT 2144, '运单修改', 2141, 3, '', '', '', '', 1, 0, 'F', '0', '0', 'wms:logistics:edit', '#', '' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 2144);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, remark)
SELECT 2145, '运单删除', 2141, 4, '', '', '', '', 1, 0, 'F', '0', '0', 'wms:logistics:remove', '#', '' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 2145);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, remark)
SELECT 2146, '运单导出', 2141, 5, '', '', '', '', 1, 0, 'F', '0', '0', 'wms:logistics:export', '#', '' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 2146);

-- ---------- 4. 字典：物流状态 ----------
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark)
SELECT '物流状态', 'wms_logistics_status', '0', 'admin', sysdate(), '物流运单状态' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'wms_logistics_status');

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT t.sort, t.label, t.val, 'wms_logistics_status', '', t.tag, 'N', '0', 'admin', sysdate(), NULL FROM (
    SELECT 1 AS sort, '待发货' AS label, '0' AS val, 'info'    AS tag UNION ALL
    SELECT 2, '运输中', '1', 'primary' UNION ALL
    SELECT 3, '已签收', '2', 'success' UNION ALL
    SELECT 4, '已作废', '3', 'danger'
) t
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_logistics_status' AND dict_value = t.val);

-- ---------- 5. 编号规则：物流运单号 ----------
INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, current_seq, connector, prefix_field, prefix_field_dict_type, prefix_field_enabled, status, create_by, create_time, remark, auto_enabled)
SELECT 'wms_logistics', 'wms', '物流运单号规则', 'WL', 'yyyyMMdd', '1', 4, 1, 1, 0, NULL, NULL, NULL, '0', '0', 'admin', sysdate(), '运单取号：WL+yyyyMMdd+4位日重置序列', '1' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code = 'wms_logistics');

-- ---------- 6. AI 导航意图 ----------
INSERT INTO ai_nav_intent (intent_key, menu_id, module_code, title, aliases, examples, nav_query, sort_no, status, create_by)
SELECT 'wms_logistics_waybill', 2141, 'wms', '物流运单', '运单,物流管理,发货跟踪,物流跟踪,承运商', '运单在哪维护,怎么建运单,物流单在哪里', NULL, 19, '0', 'admin' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM ai_nav_intent WHERE intent_key = 'wms_logistics_waybill');

-- ---------- 7. 角色授权同步 ----------
-- B1. 管理员（role_id=1）补齐全量菜单授权
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, m.menu_id FROM sys_menu m
WHERE m.menu_id IN (2140, 2141, 2142, 2143, 2144, 2145, 2146)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = 1 AND x.menu_id = m.menu_id);

-- B2. 其他启用角色：已授权父菜单时自动补授新子菜单（跳过 admin）
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT r.role_id, m.menu_id
FROM sys_menu m
JOIN sys_role r ON r.role_id <> 1 AND r.status = '0' AND r.del_flag = '0'
JOIN sys_role_menu rp ON rp.role_id = r.role_id AND rp.menu_id = m.parent_id
WHERE m.menu_id IN (2140, 2141, 2142, 2143, 2144, 2145, 2146)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = r.role_id AND x.menu_id = m.menu_id);

-- ---------- 8. 核查（只读） ----------
SELECT menu_id, menu_name, parent_id, order_num, menu_type FROM sys_menu
WHERE menu_id IN (2000, 2005, 2140, 2141, 2142, 2143, 2144, 2145, 2146, 9064709)
ORDER BY parent_id, order_num;

SELECT COUNT(*) AS role_menu_rows FROM sys_role_menu WHERE menu_id BETWEEN 2140 AND 2146;
SELECT dict_value, dict_label, list_class FROM sys_dict_data WHERE dict_type = 'wms_logistics_status' ORDER BY dict_sort;
SELECT rule_code, rule_name, prefix, auto_enabled FROM mk_number_rule WHERE rule_code = 'wms_logistics';
