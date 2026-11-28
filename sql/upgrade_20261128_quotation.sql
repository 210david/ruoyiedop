-- ============================================================
-- 报价管理模块升级脚本（销售管理）
-- 内容：报价单主子表、报价状态字典、报价单号编号规则、
--       报价管理菜单（销售管理下，商机之后/合同订单之前）+ 按钮权限 + 全量业务角色授权
-- 日期：2026-11-28
-- ============================================================

-- 1. 报价单主表
CREATE TABLE IF NOT EXISTS mk_quotation (
  quotation_id     bigint(20)    NOT NULL AUTO_INCREMENT COMMENT '报价单ID',
  quotation_no     varchar(50)   DEFAULT NULL COMMENT '报价单编号',
  opportunity_id   bigint(20)    DEFAULT NULL COMMENT '关联商机ID',
  customer_id      bigint(20)    DEFAULT NULL COMMENT '客户ID',
  quotation_amount decimal(14,2) DEFAULT NULL COMMENT '报价总金额',
  quotation_status char(1)       DEFAULT '0' COMMENT '报价状态（0草稿 1待审核 2已审核 3已转订单 5已驳回 6已作废）',
  valid_date       date          DEFAULT NULL COMMENT '报价有效期',
  audit_by         varchar(64)   DEFAULT NULL COMMENT '审核人',
  audit_time       datetime      DEFAULT NULL COMMENT '审核时间',
  audit_opinion    varchar(500)  DEFAULT NULL COMMENT '审核意见',
  cancel_reason    varchar(500)  DEFAULT NULL COMMENT '作废原因',
  user_id          bigint(20)    DEFAULT NULL COMMENT '负责人ID',
  dept_id          bigint(20)    DEFAULT NULL COMMENT '部门ID',
  del_flag         char(1)       DEFAULT '0' COMMENT '删除标志（0存在 2删除）',
  create_by        varchar(64)   DEFAULT '' COMMENT '创建者',
  create_time      datetime      DEFAULT NULL COMMENT '创建时间',
  update_by        varchar(64)   DEFAULT '' COMMENT '更新者',
  update_time      datetime      DEFAULT NULL COMMENT '更新时间',
  remark           varchar(500)  DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (quotation_id),
  KEY idx_quotation_customer (customer_id),
  KEY idx_quotation_opportunity (opportunity_id)
) ENGINE=InnoDB AUTO_INCREMENT=100 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='报价单表';

-- 2. 报价单明细表
CREATE TABLE IF NOT EXISTS mk_quotation_detail (
  detail_id     bigint(20)    NOT NULL AUTO_INCREMENT COMMENT '明细ID',
  quotation_id  bigint(20)    NOT NULL COMMENT '报价单ID',
  line_no       int(11)       DEFAULT NULL COMMENT '行号',
  material_id   bigint(20)    DEFAULT NULL COMMENT '物料ID',
  material_code varchar(64)   DEFAULT NULL COMMENT '物料编码',
  product_name  varchar(200)  DEFAULT NULL COMMENT '商品名称',
  product_spec  varchar(200)  DEFAULT NULL COMMENT '规格型号',
  unit          varchar(20)   DEFAULT NULL COMMENT '单位',
  quantity      int(11)       DEFAULT NULL COMMENT '数量',
  unit_price    decimal(14,2) DEFAULT NULL COMMENT '单价',
  subtotal      decimal(14,2) DEFAULT NULL COMMENT '小计',
  price_source  varchar(50)   DEFAULT NULL COMMENT '价格来源（政策取价标记）',
  create_time   datetime      DEFAULT NULL COMMENT '创建时间',
  remark        varchar(500)  DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (detail_id),
  KEY idx_quotation_detail_quotation (quotation_id)
) ENGINE=InnoDB AUTO_INCREMENT=100 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='报价单明细表';

-- 3. 报价状态字典
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark)
SELECT '报价状态', 'marketing_quotation_status', '0', 'admin', NOW(), '报价单状态字典'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'marketing_quotation_status');

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT * FROM (
  SELECT 1 AS dict_sort, '草稿' AS dict_label, '0' AS dict_value, 'marketing_quotation_status' AS dict_type, '' AS css_class, 'info' AS list_class, 'N' AS is_default, '0' AS status, 'admin' AS create_by, NOW() AS create_time, '新建报价单初始状态' AS remark UNION ALL
  SELECT 2, '待审核', '1', 'marketing_quotation_status', '', 'warning', 'N', '0', 'admin', NOW(), '已提交待审核' UNION ALL
  SELECT 3, '已审核', '2', 'marketing_quotation_status', '', 'primary', 'N', '0', 'admin', NOW(), '审核通过，报价正式生效' UNION ALL
  SELECT 4, '已转订单', '3', 'marketing_quotation_status', '', 'success', 'N', '0', 'admin', NOW(), '已转换为销售订单' UNION ALL
  SELECT 5, '已驳回', '5', 'marketing_quotation_status', '', 'danger', 'N', '0', 'admin', NOW(), '审核未通过' UNION ALL
  SELECT 6, '已作废', '6', 'marketing_quotation_status', '', 'danger', 'N', '0', 'admin', NOW(), '报价单已作废'
) t
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'marketing_quotation_status' AND dict_value = t.dict_value);

-- 4. 报价单号编号规则（BJ + yyyyMMdd + 4位流水，按天重置）
INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, current_seq, current_date_str, connector, prefix_field, prefix_field_dict_type, prefix_field_enabled, status, create_by, create_time, auto_enabled, remark)
SELECT 'quotation', 'mk', '报价单号规则', 'BJ', 'yyyyMMdd', '1', 4, 1, 1, 0, NULL, '', NULL, NULL, '0', '0', 'admin', NOW(), '1', '报价管理模块报价单号规则'
WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code = 'quotation');

-- 5. 销售管理菜单顺移：order_num>=7 的兄弟菜单整体后移一位（7-13 → 8-14）
UPDATE sys_menu SET order_num = order_num + 1 WHERE parent_id = 4000 AND order_num >= 7;

-- 6. 报价管理菜单（C，order_num=7）+ 按钮权限
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark)
SELECT * FROM (
  SELECT 90650100 AS menu_id, '报价管理' AS menu_name, 4000 AS parent_id, 7 AS order_num, 'quotation' AS path, 'mk/quotation/index' AS component, '' AS query, '' AS route_name, 1 AS is_frame, 0 AS is_cache, 'C' AS menu_type, '0' AS visible, '0' AS status, 'marketing:quotation:list' AS perms, 'ticket' AS icon, 'admin' AS create_by, NOW() AS create_time, '' AS update_by, NULL AS update_time, '报价管理菜单' AS remark UNION ALL
  SELECT 90650101, '报价查询', 90650100, 1, '', '', '', '', 1, 0, 'F', '0', '0', 'marketing:quotation:query', '#', 'admin', NOW(), '', NULL, '' UNION ALL
  SELECT 90650102, '报价新增', 90650100, 2, '', '', '', '', 1, 0, 'F', '0', '0', 'marketing:quotation:add', '#', 'admin', NOW(), '', NULL, '' UNION ALL
  SELECT 90650103, '报价修改', 90650100, 3, '', '', '', '', 1, 0, 'F', '0', '0', 'marketing:quotation:edit', '#', 'admin', NOW(), '', NULL, '' UNION ALL
  SELECT 90650104, '报价删除', 90650100, 4, '', '', '', '', 1, 0, 'F', '0', '0', 'marketing:quotation:remove', '#', 'admin', NOW(), '', NULL, '' UNION ALL
  SELECT 90650105, '报价导出', 90650100, 5, '', '', '', '', 1, 0, 'F', '0', '0', 'marketing:quotation:export', '#', 'admin', NOW(), '', NULL, '' UNION ALL
  SELECT 90650106, '报价提交', 90650100, 6, '', '', '', '', 1, 0, 'F', '0', '0', 'marketing:quotation:edit', '#', 'admin', NOW(), '', NULL, '提交审核（复用修改权限）' UNION ALL
  SELECT 90650107, '报价作废', 90650100, 7, '', '', '', '', 1, 0, 'F', '0', '0', 'marketing:quotation:cancel', '#', 'admin', NOW(), '', NULL, '' UNION ALL
  SELECT 90650108, '报价审核', 90650100, 8, '', '', '', '', 1, 0, 'F', '0', '0', 'marketing:quotation:approve', '#', 'admin', NOW(), '', NULL, '' UNION ALL
  SELECT 90650109, '报价转订单', 90650100, 9, '', '', '', '', 1, 0, 'F', '0', '0', 'marketing:quotation:convert', '#', 'admin', NOW(), '', NULL, ''
) t
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = t.menu_id);

-- 7. 全量启用业务角色授权报价管理子树（幂等）
INSERT INTO sys_role_menu (role_id, menu_id)
WITH RECURSIVE
subtree AS (
  SELECT m.menu_id, m.status
  FROM sys_menu m
  WHERE m.menu_id = 90650100
  UNION ALL
  SELECT c.menu_id, c.status
  FROM sys_menu c
  JOIN subtree p ON c.parent_id = p.menu_id
  WHERE c.status = '0'
)
SELECT r.role_id, s.menu_id
FROM sys_role r
CROSS JOIN subtree s
WHERE r.status = '0' AND r.del_flag = '0'
  AND r.role_key NOT IN ('mms_none', 'dstest', 'edop_mcp_readonly')
  AND s.status = '0'
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu rm WHERE rm.role_id = r.role_id AND rm.menu_id = s.menu_id);
