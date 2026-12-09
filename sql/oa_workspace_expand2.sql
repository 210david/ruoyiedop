-- =============================================================================
-- 协同办公模块功能扩展（二）：办公用品管理 / 文档管理
-- 内容：两张业务表 + 字典 + 菜单权限（挂协同办公 9064000 下，module_key=oa）
-- 幂等：可重复执行（建表 IF NOT EXISTS，字典/菜单 WHERE NOT EXISTS）
-- 执行：mysql -uroot -p'ZBrj@2026' --default-character-set=utf8mb4 RUOYI_ZBSL < sql/oa_workspace_expand2.sql
-- =============================================================================

-- ============================ 一、业务表 ============================

-- 1. 办公用品管理（biz_oa_supply）
CREATE TABLE IF NOT EXISTS `biz_oa_supply` (
  `supply_id`    bigint        NOT NULL AUTO_INCREMENT COMMENT '用品ID',
  `supply_code`  varchar(50)   DEFAULT NULL            COMMENT '用品编号',
  `supply_name`  varchar(200)  NOT NULL                COMMENT '用品名称',
  `supply_type`  char(1)       DEFAULT '0'             COMMENT '用品分类（0办公文具 1纸品耗材 2办公设备 3生活用品 9其他）',
  `spec`         varchar(100)  DEFAULT NULL            COMMENT '规格型号',
  `unit`         varchar(20)   DEFAULT NULL            COMMENT '计量单位',
  `total_qty`    int           DEFAULT 0               COMMENT '库存数量',
  `warn_qty`     int           DEFAULT 0               COMMENT '预警数量',
  `price`        decimal(12,2) DEFAULT NULL            COMMENT '单价（元）',
  `location`     varchar(100)  DEFAULT NULL            COMMENT '存放位置',
  `keeper_name`  varchar(64)   DEFAULT NULL            COMMENT '保管人',
  `status`       char(1)       DEFAULT '0'             COMMENT '状态（0库存充足 1库存不足 2停用）',
  `attachment`   varchar(500)  DEFAULT NULL            COMMENT '附件',
  `del_flag`     char(1)       DEFAULT '0'             COMMENT '删除标志（0存在 2删除）',
  `create_by`    varchar(64)   DEFAULT ''              COMMENT '创建者',
  `create_time`  datetime      DEFAULT NULL            COMMENT '创建时间',
  `update_by`    varchar(64)   DEFAULT ''              COMMENT '更新者',
  `update_time`  datetime      DEFAULT NULL            COMMENT '更新时间',
  `remark`       varchar(500)  DEFAULT NULL            COMMENT '备注',
  PRIMARY KEY (`supply_id`),
  KEY `idx_oa_supply_code` (`supply_code`),
  KEY `idx_oa_supply_type` (`supply_type`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='协同办公-办公用品台账表';

-- 2. 文档管理（biz_oa_document）
CREATE TABLE IF NOT EXISTS `biz_oa_document` (
  `doc_id`       bigint       NOT NULL AUTO_INCREMENT COMMENT '文档ID',
  `doc_code`     varchar(50)  DEFAULT NULL            COMMENT '文档编号',
  `doc_name`     varchar(200) NOT NULL                COMMENT '文档名称',
  `doc_type`     char(1)      DEFAULT '0'             COMMENT '文档分类（0规章制度 1技术文档 2合同协议 3培训资料 9其他）',
  `doc_level`    char(1)      DEFAULT '0'             COMMENT '密级（0公开 1内部 2保密 3机密）',
  `version`      varchar(20)  DEFAULT NULL            COMMENT '版本号',
  `author`       varchar(64)  DEFAULT NULL            COMMENT '编制人',
  `dept_name`    varchar(100) DEFAULT NULL            COMMENT '所属部门',
  `keywords`     varchar(200) DEFAULT NULL            COMMENT '关键词',
  `publish_date` date         DEFAULT NULL            COMMENT '发布日期',
  `status`       char(1)      DEFAULT '0'             COMMENT '状态（0草稿 1生效 2作废）',
  `attachment`   varchar(500) DEFAULT NULL            COMMENT '附件',
  `del_flag`     char(1)      DEFAULT '0'             COMMENT '删除标志（0存在 2删除）',
  `create_by`    varchar(64)  DEFAULT ''              COMMENT '创建者',
  `create_time`  datetime     DEFAULT NULL            COMMENT '创建时间',
  `update_by`    varchar(64)  DEFAULT ''              COMMENT '更新者',
  `update_time`  datetime     DEFAULT NULL            COMMENT '更新时间',
  `remark`       varchar(500) DEFAULT NULL            COMMENT '备注',
  PRIMARY KEY (`doc_id`),
  KEY `idx_oa_doc_code` (`doc_code`),
  KEY `idx_oa_doc_type` (`doc_type`),
  KEY `idx_oa_doc_level` (`doc_level`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='协同办公-文档管理表';

-- ============================ 二、字典 ============================

INSERT INTO sys_dict_type (dict_name, dict_type, dict_category, status, create_by, create_time, remark)
SELECT * FROM (
  SELECT 'OA用品分类' dict_name, 'oa_supply_type' dict_type, 'oa' dict_category, '0' status, 'admin' create_by, NOW() create_time, '协同办公-办公用品分类' remark
  UNION ALL SELECT 'OA用品状态', 'oa_supply_status', 'oa', '0', 'admin', NOW(), '协同办公-办公用品状态'
  UNION ALL SELECT 'OA文档分类', 'oa_doc_type', 'oa', '0', 'admin', NOW(), '协同办公-文档分类'
  UNION ALL SELECT 'OA文档密级', 'oa_doc_level', 'oa', '0', 'admin', NOW(), '协同办公-文档密级'
  UNION ALL SELECT 'OA文档状态', 'oa_doc_status', 'oa', '0', 'admin', NOW(), '协同办公-文档状态'
) t
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type d WHERE d.dict_type = t.dict_type);

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time)
SELECT * FROM (
  SELECT 1 dict_sort, '办公文具' dict_label, '0' dict_value, 'oa_supply_type' dict_type, 'primary' list_class, 'N' is_default, '0' status, 'admin' create_by, NOW() create_time
  UNION ALL SELECT 2, '纸品耗材', '1', 'oa_supply_type', 'success', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 3, '办公设备', '2', 'oa_supply_type', 'warning', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 4, '生活用品', '3', 'oa_supply_type', 'danger', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 9, '其他', '9', 'oa_supply_type', 'info', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 1, '库存充足', '0', 'oa_supply_status', 'success', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 2, '库存不足', '1', 'oa_supply_status', 'warning', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 3, '停用', '2', 'oa_supply_status', 'info', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 1, '规章制度', '0', 'oa_doc_type', 'primary', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 2, '技术文档', '1', 'oa_doc_type', 'success', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 3, '合同协议', '2', 'oa_doc_type', 'warning', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 4, '培训资料', '3', 'oa_doc_type', 'danger', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 9, '其他', '9', 'oa_doc_type', 'info', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 1, '公开', '0', 'oa_doc_level', 'success', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 2, '内部', '1', 'oa_doc_level', 'primary', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 3, '保密', '2', 'oa_doc_level', 'warning', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 4, '机密', '3', 'oa_doc_level', 'danger', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 1, '草稿', '0', 'oa_doc_status', 'info', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 2, '生效', '1', 'oa_doc_status', 'success', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 3, '作废', '2', 'oa_doc_status', 'danger', 'N', '0', 'admin', NOW()
) t
WHERE NOT EXISTS (
  SELECT 1 FROM sys_dict_data d WHERE d.dict_type = t.dict_type AND d.dict_value = t.dict_value
);

-- ============================ 三、菜单（挂协同办公 9064000） ============================

-- 1. 办公用品管理（order 8，接会议管理之后）
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064870, '办公用品管理', 9064000, 8, 'supply', 'oa/supply/index', 'OaSupply', 1, 0, 'C', '0', '0', 'oa:supply:list', 'shopping', 'admin', NOW(), '协同办公-办公用品管理'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064870);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT * FROM (
  SELECT 9064871 id, '用品查询' n, 9064870 p, 1 o, '#' path, NULL comp, NULL rn, 1 f, 0 c, 'F' t, '0' v, '0' s, 'oa:supply:query' pm, '#' ic, 'admin' cb, NOW() ct
  UNION ALL SELECT 9064872, '用品新增', 9064870, 2, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'oa:supply:add', '#', 'admin', NOW()
  UNION ALL SELECT 9064873, '用品修改', 9064870, 3, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'oa:supply:edit', '#', 'admin', NOW()
  UNION ALL SELECT 9064874, '用品删除', 9064870, 4, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'oa:supply:remove', '#', 'admin', NOW()
  UNION ALL SELECT 9064875, '用品导出', 9064870, 5, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'oa:supply:export', '#', 'admin', NOW()
  UNION ALL SELECT 9064876, '用品导入', 9064870, 6, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'oa:supply:import', '#', 'admin', NOW()
) t
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = t.id);

-- 2. 文档管理（order 9）
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064880, '文档管理', 9064000, 9, 'document', 'oa/document/index', 'OaDocument', 1, 0, 'C', '0', '0', 'oa:doc:list', 'documentation', 'admin', NOW(), '协同办公-文档管理'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064880);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT * FROM (
  SELECT 9064881 id, '文档查询' n, 9064880 p, 1 o, '#' path, NULL comp, NULL rn, 1 f, 0 c, 'F' t, '0' v, '0' s, 'oa:doc:query' pm, '#' ic, 'admin' cb, NOW() ct
  UNION ALL SELECT 9064882, '文档新增', 9064880, 2, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'oa:doc:add', '#', 'admin', NOW()
  UNION ALL SELECT 9064883, '文档修改', 9064880, 3, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'oa:doc:edit', '#', 'admin', NOW()
  UNION ALL SELECT 9064884, '文档删除', 9064880, 4, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'oa:doc:remove', '#', 'admin', NOW()
  UNION ALL SELECT 9064885, '文档导出', 9064880, 5, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'oa:doc:export', '#', 'admin', NOW()
  UNION ALL SELECT 9064886, '文档导入', 9064880, 6, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'oa:doc:import', '#', 'admin', NOW()
) t
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = t.id);

-- ============================ 四、复核 ============================
SELECT menu_id, menu_name, parent_id, order_num, path, component, perms
  FROM sys_menu WHERE parent_id = 9064000 ORDER BY order_num;
SELECT dict_type, COUNT(*) cnt FROM sys_dict_data
 WHERE dict_type LIKE 'oa_supply%' OR dict_type LIKE 'oa_doc%'
 GROUP BY dict_type;
