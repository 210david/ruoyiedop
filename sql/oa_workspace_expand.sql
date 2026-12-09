-- =============================================================================
-- 协同办公模块功能扩展：通知公告管理 / 图书管理 / 会议管理
-- 内容：三张业务表 + 字典 + 菜单权限（挂协同办公 9064000 下，module_key=oa）
-- 幂等：可重复执行（建表 IF NOT EXISTS，字典/菜单 WHERE NOT EXISTS）
-- 执行：mysql -uroot -p RUOYI_ZBSL < sql/oa_workspace_expand.sql
-- =============================================================================

-- ============================ 一、业务表 ============================

-- 1. 通知公告（biz_oa_notice）
CREATE TABLE IF NOT EXISTS `biz_oa_notice` (
  `notice_id`      bigint       NOT NULL AUTO_INCREMENT COMMENT '公告ID',
  `title`          varchar(200) NOT NULL                COMMENT '公告标题',
  `notice_type`    char(1)      DEFAULT '0'             COMMENT '公告类型（0通知 1公告 2制度）',
  `priority`       char(1)      DEFAULT '0'             COMMENT '重要级别（0普通 1重要 2紧急）',
  `content`        text                                 COMMENT '公告内容',
  `publish_dept`   varchar(100) DEFAULT NULL            COMMENT '发布部门',
  `publisher`      varchar(64)  DEFAULT NULL            COMMENT '发布人',
  `publish_time`   datetime     DEFAULT NULL            COMMENT '发布时间',
  `expire_date`    date         DEFAULT NULL            COMMENT '有效期至',
  `status`         char(1)      DEFAULT '0'             COMMENT '状态（0草稿 1已发布 2已撤下）',
  `attachment`     varchar(500) DEFAULT NULL            COMMENT '附件',
  `del_flag`       char(1)      DEFAULT '0'             COMMENT '删除标志（0存在 2删除）',
  `create_by`      varchar(64)  DEFAULT ''              COMMENT '创建者',
  `create_time`    datetime     DEFAULT NULL            COMMENT '创建时间',
  `update_by`      varchar(64)  DEFAULT ''              COMMENT '更新者',
  `update_time`    datetime     DEFAULT NULL            COMMENT '更新时间',
  `remark`         varchar(500) DEFAULT NULL            COMMENT '备注',
  PRIMARY KEY (`notice_id`),
  KEY `idx_oa_notice_status` (`status`),
  KEY `idx_oa_notice_type` (`notice_type`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='协同办公-通知公告表';

-- 2. 图书管理（biz_oa_book）
CREATE TABLE IF NOT EXISTS `biz_oa_book` (
  `book_id`       bigint       NOT NULL AUTO_INCREMENT COMMENT '图书ID',
  `book_code`     varchar(50)  DEFAULT NULL            COMMENT '图书编号',
  `book_name`     varchar(200) NOT NULL                COMMENT '图书名称',
  `book_type`     char(1)      DEFAULT '0'             COMMENT '图书分类（0管理制度 1技术标准 2培训教材 3党建读物 9其他）',
  `author`        varchar(100) DEFAULT NULL            COMMENT '作者',
  `press`         varchar(100) DEFAULT NULL            COMMENT '出版社',
  `isbn`          varchar(32)  DEFAULT NULL            COMMENT 'ISBN',
  `publish_date`  date         DEFAULT NULL            COMMENT '出版日期',
  `total_qty`     int          DEFAULT 1               COMMENT '馆藏册数',
  `available_qty` int          DEFAULT 1               COMMENT '可借册数',
  `location`      varchar(100) DEFAULT NULL            COMMENT '存放位置',
  `keeper_name`   varchar(64)  DEFAULT NULL            COMMENT '保管人',
  `status`        char(1)      DEFAULT '0'             COMMENT '状态（0在库可借 1已全部借出 2停用）',
  `attachment`    varchar(500) DEFAULT NULL            COMMENT '附件',
  `del_flag`      char(1)      DEFAULT '0'             COMMENT '删除标志（0存在 2删除）',
  `create_by`     varchar(64)  DEFAULT ''              COMMENT '创建者',
  `create_time`   datetime     DEFAULT NULL            COMMENT '创建时间',
  `update_by`     varchar(64)  DEFAULT ''              COMMENT '更新者',
  `update_time`   datetime     DEFAULT NULL            COMMENT '更新时间',
  `remark`        varchar(500) DEFAULT NULL            COMMENT '备注',
  PRIMARY KEY (`book_id`),
  KEY `idx_oa_book_code` (`book_code`),
  KEY `idx_oa_book_type` (`book_type`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='协同办公-图书台账表';

-- 3. 会议管理（biz_oa_meeting）
CREATE TABLE IF NOT EXISTS `biz_oa_meeting` (
  `meeting_id`     bigint       NOT NULL AUTO_INCREMENT COMMENT '会议ID',
  `title`          varchar(200) NOT NULL                COMMENT '会议主题',
  `meeting_type`   char(1)      DEFAULT '0'             COMMENT '会议类型（0例会 1专题会议 2培训会议 3其他）',
  `meeting_room`   varchar(100) DEFAULT NULL            COMMENT '会议室',
  `host_name`      varchar(64)  DEFAULT NULL            COMMENT '主持人',
  `recorder`       varchar(64)  DEFAULT NULL            COMMENT '记录人',
  `attendees`      varchar(500) DEFAULT NULL            COMMENT '参会人员',
  `attendee_count` int          DEFAULT 0               COMMENT '参会人数',
  `start_time`     datetime     DEFAULT NULL            COMMENT '开始时间',
  `end_time`       datetime     DEFAULT NULL            COMMENT '结束时间',
  `agenda`         text                                 COMMENT '会议议程',
  `summary`        text                                 COMMENT '会议纪要',
  `status`         char(1)      DEFAULT '0'             COMMENT '状态（0待开始 1进行中 2已结束 3已取消）',
  `attachment`     varchar(500) DEFAULT NULL            COMMENT '附件',
  `del_flag`       char(1)      DEFAULT '0'             COMMENT '删除标志（0存在 2删除）',
  `create_by`      varchar(64)  DEFAULT ''              COMMENT '创建者',
  `create_time`    datetime     DEFAULT NULL            COMMENT '创建时间',
  `update_by`      varchar(64)  DEFAULT ''              COMMENT '更新者',
  `update_time`    datetime     DEFAULT NULL            COMMENT '更新时间',
  `remark`         varchar(500) DEFAULT NULL            COMMENT '备注',
  PRIMARY KEY (`meeting_id`),
  KEY `idx_oa_meeting_status` (`status`),
  KEY `idx_oa_meeting_start` (`start_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='协同办公-会议管理表';

-- ============================ 二、字典 ============================

INSERT INTO sys_dict_type (dict_name, dict_type, dict_category, status, create_by, create_time, remark)
SELECT * FROM (
  SELECT 'OA公告类型' dict_name, 'oa_notice_type' dict_type, 'oa' dict_category, '0' status, 'admin' create_by, NOW() create_time, '协同办公-通知公告类型' remark
  UNION ALL SELECT 'OA公告级别', 'oa_notice_priority', 'oa', '0', 'admin', NOW(), '协同办公-通知公告重要级别'
  UNION ALL SELECT 'OA公告状态', 'oa_notice_status', 'oa', '0', 'admin', NOW(), '协同办公-通知公告状态'
  UNION ALL SELECT 'OA图书分类', 'oa_book_type', 'oa', '0', 'admin', NOW(), '协同办公-图书分类'
  UNION ALL SELECT 'OA图书状态', 'oa_book_status', 'oa', '0', 'admin', NOW(), '协同办公-图书状态'
  UNION ALL SELECT 'OA会议类型', 'oa_meeting_type', 'oa', '0', 'admin', NOW(), '协同办公-会议类型'
  UNION ALL SELECT 'OA会议状态', 'oa_meeting_status', 'oa', '0', 'admin', NOW(), '协同办公-会议状态'
) t
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type d WHERE d.dict_type = t.dict_type);

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time)
SELECT * FROM (
  SELECT 1 dict_sort, '通知' dict_label, '0' dict_value, 'oa_notice_type' dict_type, 'primary' list_class, 'N' is_default, '0' status, 'admin' create_by, NOW() create_time
  UNION ALL SELECT 2, '公告', '1', 'oa_notice_type', 'success', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 3, '制度', '2', 'oa_notice_type', 'info', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 1, '普通', '0', 'oa_notice_priority', 'info', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 2, '重要', '1', 'oa_notice_priority', 'warning', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 3, '紧急', '2', 'oa_notice_priority', 'danger', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 1, '草稿', '0', 'oa_notice_status', 'info', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 2, '已发布', '1', 'oa_notice_status', 'success', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 3, '已撤下', '2', 'oa_notice_status', 'warning', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 1, '管理制度', '0', 'oa_book_type', 'primary', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 2, '技术标准', '1', 'oa_book_type', 'success', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 3, '培训教材', '2', 'oa_book_type', 'warning', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 4, '党建读物', '3', 'oa_book_type', 'danger', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 9, '其他', '9', 'oa_book_type', 'info', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 1, '在库可借', '0', 'oa_book_status', 'success', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 2, '已全部借出', '1', 'oa_book_status', 'warning', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 3, '停用', '2', 'oa_book_status', 'info', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 1, '例会', '0', 'oa_meeting_type', 'primary', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 2, '专题会议', '1', 'oa_meeting_type', 'success', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 3, '培训会议', '2', 'oa_meeting_type', 'warning', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 4, '其他', '3', 'oa_meeting_type', 'info', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 1, '待开始', '0', 'oa_meeting_status', 'info', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 2, '进行中', '1', 'oa_meeting_status', 'primary', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 3, '已结束', '2', 'oa_meeting_status', 'success', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 4, '已取消', '3', 'oa_meeting_status', 'danger', 'N', '0', 'admin', NOW()
) t
WHERE NOT EXISTS (
  SELECT 1 FROM sys_dict_data d WHERE d.dict_type = t.dict_type AND d.dict_value = t.dict_value
);

-- ============================ 三、菜单（挂协同办公 9064000） ============================

-- 1. 通知公告管理
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064500, '通知公告管理', 9064000, 5, 'notice', 'oa/notice/index', 'OaNotice', 1, 0, 'C', '0', '0', 'oa:notice:list', 'message', 'admin', NOW(), '协同办公-通知公告管理'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064500);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT * FROM (
  SELECT 9064501 id, '公告查询' n, 9064500 p, 1 o, '#' path, NULL comp, NULL rn, 1 f, 0 c, 'F' t, '0' v, '0' s, 'oa:notice:query' pm, '#' ic, 'admin' cb, NOW() ct
  UNION ALL SELECT 9064502, '公告新增', 9064500, 2, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'oa:notice:add', '#', 'admin', NOW()
  UNION ALL SELECT 9064503, '公告修改', 9064500, 3, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'oa:notice:edit', '#', 'admin', NOW()
  UNION ALL SELECT 9064504, '公告删除', 9064500, 4, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'oa:notice:remove', '#', 'admin', NOW()
  UNION ALL SELECT 9064505, '公告导出', 9064500, 5, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'oa:notice:export', '#', 'admin', NOW()
  UNION ALL SELECT 9064506, '公告导入', 9064500, 6, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'oa:notice:import', '#', 'admin', NOW()
) t
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = t.id);

-- 2. 图书管理
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064850, '图书管理', 9064000, 6, 'book', 'oa/book/index', 'OaBook', 1, 0, 'C', '0', '0', 'oa:book:list', 'education', 'admin', NOW(), '协同办公-图书管理'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064850);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT * FROM (
  SELECT 9064851 id, '图书查询' n, 9064850 p, 1 o, '#' path, NULL comp, NULL rn, 1 f, 0 c, 'F' t, '0' v, '0' s, 'oa:book:query' pm, '#' ic, 'admin' cb, NOW() ct
  UNION ALL SELECT 9064852, '图书新增', 9064850, 2, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'oa:book:add', '#', 'admin', NOW()
  UNION ALL SELECT 9064853, '图书修改', 9064850, 3, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'oa:book:edit', '#', 'admin', NOW()
  UNION ALL SELECT 9064854, '图书删除', 9064850, 4, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'oa:book:remove', '#', 'admin', NOW()
  UNION ALL SELECT 9064855, '图书导出', 9064850, 5, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'oa:book:export', '#', 'admin', NOW()
  UNION ALL SELECT 9064856, '图书导入', 9064850, 6, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'oa:book:import', '#', 'admin', NOW()
) t
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = t.id);

-- 3. 会议管理
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064860, '会议管理', 9064000, 7, 'meeting', 'oa/meeting/index', 'OaMeeting', 1, 0, 'C', '0', '0', 'oa:meeting:list', 'date', 'admin', NOW(), '协同办公-会议管理'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064860);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT * FROM (
  SELECT 9064861 id, '会议查询' n, 9064860 p, 1 o, '#' path, NULL comp, NULL rn, 1 f, 0 c, 'F' t, '0' v, '0' s, 'oa:meeting:query' pm, '#' ic, 'admin' cb, NOW() ct
  UNION ALL SELECT 9064862, '会议新增', 9064860, 2, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'oa:meeting:add', '#', 'admin', NOW()
  UNION ALL SELECT 9064863, '会议修改', 9064860, 3, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'oa:meeting:edit', '#', 'admin', NOW()
  UNION ALL SELECT 9064864, '会议删除', 9064860, 4, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'oa:meeting:remove', '#', 'admin', NOW()
  UNION ALL SELECT 9064865, '会议导出', 9064860, 5, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'oa:meeting:export', '#', 'admin', NOW()
  UNION ALL SELECT 9064866, '会议导入', 9064860, 6, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'oa:meeting:import', '#', 'admin', NOW()
) t
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = t.id);

-- ============================ 四、复核 ============================
SELECT menu_id, menu_name, parent_id, order_num, path, component, perms
  FROM sys_menu WHERE parent_id = 9064000 ORDER BY order_num;
SELECT dict_type, COUNT(*) cnt FROM sys_dict_data
 WHERE dict_type LIKE 'oa_notice%' OR dict_type LIKE 'oa_book%' OR dict_type LIKE 'oa_meeting%'
 GROUP BY dict_type;
