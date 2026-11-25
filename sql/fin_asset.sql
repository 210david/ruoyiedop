-- =============================================================================
-- 财务管理模块扩展：固定资产管理
-- 内容：fin_asset 表 + 字典 4 组 + 菜单（C 906155 + 按钮 9061561-9061565）+ 编码规则
-- 挂载：财务管理-日常核算 906101 下，order 7
-- 幂等：可重复执行（建表 IF NOT EXISTS，字典/菜单/规则 WHERE NOT EXISTS）
-- 执行：mysql -uroot -p'***' --default-character-set=utf8mb4 RUOYI_YDDF < sql/fin_asset.sql
-- =============================================================================

-- ============================ 一、业务表 ============================

CREATE TABLE IF NOT EXISTS `fin_asset` (
  `asset_id`        bigint         NOT NULL AUTO_INCREMENT COMMENT '资产ID',
  `asset_code`      varchar(64)    DEFAULT NULL            COMMENT '资产编号（留空自动生成 ZC 前缀）',
  `asset_name`      varchar(200)   NOT NULL                COMMENT '资产名称',
  `category`        char(1)        DEFAULT '2'             COMMENT '资产分类（字典 fin_asset_category）',
  `spec_model`      varchar(200)   DEFAULT NULL            COMMENT '规格型号',
  `source`          char(1)        DEFAULT '1'             COMMENT '资产来源（字典 fin_asset_source）',
  `purchase_date`   date           DEFAULT NULL            COMMENT '购置日期',
  `original_value`  decimal(18,2)  DEFAULT 0.00            COMMENT '资产原值',
  `salvage_rate`    decimal(5,2)   DEFAULT 5.00            COMMENT '预计残值率(%)',
  `useful_life`     int            DEFAULT 5               COMMENT '预计使用年限(年)',
  `dep_method`      char(1)        DEFAULT '1'             COMMENT '折旧方法（字典 fin_dep_method）',
  `dep_start_date`  date           DEFAULT NULL            COMMENT '开始折旧日期',
  `monthly_dep`     decimal(18,2)  DEFAULT 0.00            COMMENT '月折旧额（系统按原值/年限/残值率自动计算）',
  `accumulated_dep` decimal(18,2)  DEFAULT 0.00            COMMENT '累计折旧',
  `net_value`       decimal(18,2)  DEFAULT 0.00            COMMENT '资产净值（原值-累计折旧，系统自动计算）',
  `use_dept`        varchar(128)   DEFAULT NULL            COMMENT '使用部门',
  `keeper`          varchar(64)    DEFAULT NULL            COMMENT '使用人/保管人',
  `location`        varchar(200)   DEFAULT NULL            COMMENT '存放地点',
  `invoice_no`      varchar(64)    DEFAULT NULL            COMMENT '发票号',
  `status`          char(1)        DEFAULT '0'             COMMENT '资产状态（字典 fin_asset_status）',
  `del_flag`        char(1)        DEFAULT '0'             COMMENT '删除标志',
  `create_by`       varchar(64)    DEFAULT ''              COMMENT '创建者',
  `create_time`     datetime       DEFAULT NULL            COMMENT '创建时间',
  `update_by`       varchar(64)    DEFAULT ''              COMMENT '更新者',
  `update_time`     datetime       DEFAULT NULL            COMMENT '更新时间',
  `remark`          varchar(500)   DEFAULT NULL            COMMENT '备注',
  PRIMARY KEY (`asset_id`),
  KEY `idx_fin_asset_code` (`asset_code`),
  KEY `idx_fin_asset_category` (`category`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='财务-固定资产表';

-- ============================ 二、字典 ============================

INSERT INTO sys_dict_type (dict_name, dict_type, dict_category, status, create_by, create_time, remark)
SELECT * FROM (
  SELECT '固定资产分类' dict_name, 'fin_asset_category' dict_type, 'fin' dict_category, '0' status, 'admin' create_by, NOW() create_time, '财务-固定资产分类' remark
  UNION ALL SELECT '固定资产状态', 'fin_asset_status', 'fin', '0', 'admin', NOW(), '财务-固定资产状态'
  UNION ALL SELECT '折旧方法', 'fin_dep_method', 'fin', '0', 'admin', NOW(), '财务-固定资产折旧方法'
  UNION ALL SELECT '固定资产来源', 'fin_asset_source', 'fin', '0', 'admin', NOW(), '财务-固定资产来源'
) t
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type d WHERE d.dict_type = t.dict_type);

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time)
SELECT * FROM (
  SELECT 1 dict_sort, '房屋建筑物' dict_label, '1' dict_value, 'fin_asset_category' dict_type, 'primary' list_class, 'N' is_default, '0' status, 'admin' create_by, NOW() create_time
  UNION ALL SELECT 2, '机器设备', '2', 'fin_asset_category', 'success', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 3, '运输工具', '3', 'fin_asset_category', 'warning', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 4, '电子设备', '4', 'fin_asset_category', 'danger', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 5, '办公家具', '5', 'fin_asset_category', 'info', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 9, '其他', '9', 'fin_asset_category', 'gray', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 1, '在用', '0', 'fin_asset_status', 'green', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 2, '闲置', '1', 'fin_asset_status', 'gray', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 3, '维修中', '2', 'fin_asset_status', 'amber', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 4, '报废', '3', 'fin_asset_status', 'red', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 5, '处置', '4', 'fin_asset_status', 'violet', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 1, '年限平均法', '1', 'fin_dep_method', 'primary', 'Y', '0', 'admin', NOW()
  UNION ALL SELECT 2, '工作量法', '2', 'fin_dep_method', 'info', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 3, '双倍余额递减法', '3', 'fin_dep_method', 'warning', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 4, '年数总和法', '4', 'fin_dep_method', 'danger', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 1, '购入', '1', 'fin_asset_source', 'primary', 'Y', '0', 'admin', NOW()
  UNION ALL SELECT 2, '自建', '2', 'fin_asset_source', 'success', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 3, '调入', '3', 'fin_asset_source', 'warning', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 4, '投资转入', '4', 'fin_asset_source', 'info', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 9, '其他', '9', 'fin_asset_source', 'gray', 'N', '0', 'admin', NOW()
) t
WHERE NOT EXISTS (
  SELECT 1 FROM sys_dict_data d WHERE d.dict_type = t.dict_type AND d.dict_value = t.dict_value
);

-- ============================ 三、编码规则 ============================

INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, current_seq, connector, status, auto_enabled, create_by, create_time, remark)
SELECT 'fin_asset', 'fin', '固定资产编号', 'ZC', 'yyyyMMdd', '1', 4, 1, 1, 0, '', '0', '1', 'admin', NOW(), '财务-固定资产编号（FA 前缀语义为资产，取 ZC）'
WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule r WHERE r.rule_code = 'fin_asset');

-- ============================ 四、菜单 ============================

-- 1. 固定资产管理（C 菜单，挂日常核算 906101）
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 906155, '固定资产管理', 906101, 7, 'asset', 'fin/asset/index', 'FinAsset', 1, 0, 'C', '0', '0', 'fin:asset:list', 'money', 'admin', NOW(), '财务-固定资产管理'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 906155);

-- 1.1 按钮权限
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT * FROM (
  SELECT 9061561 id, '资产查询' n, 906155 p, 1 o, '#' path, NULL comp, NULL rn, 1 f, 0 c, 'F' t, '0' v, '0' s, 'fin:asset:query' pm, '#' ic, 'admin' cb, NOW() ct
  UNION ALL SELECT 9061562, '资产新增', 906155, 2, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'fin:asset:add', '#', 'admin', NOW()
  UNION ALL SELECT 9061563, '资产修改', 906155, 3, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'fin:asset:edit', '#', 'admin', NOW()
  UNION ALL SELECT 9061564, '资产删除', 906155, 4, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'fin:asset:remove', '#', 'admin', NOW()
  UNION ALL SELECT 9061565, '资产导出', 906155, 5, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'fin:asset:export', '#', 'admin', NOW()
) t
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = t.id);

-- ============================ 五、复核 ============================
SELECT menu_id, menu_name, path, component, perms, menu_type FROM sys_menu WHERE menu_id = 906155 OR parent_id = 906155 ORDER BY menu_id;
SELECT dict_type, COUNT(*) cnt FROM sys_dict_data WHERE dict_type IN ('fin_asset_category','fin_asset_status','fin_dep_method','fin_asset_source') GROUP BY dict_type;
SELECT rule_code, rule_name, prefix FROM mk_number_rule WHERE rule_code = 'fin_asset';
