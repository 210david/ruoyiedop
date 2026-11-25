-- =============================================================================
-- 人力资源模块扩展：招聘管理 + 培训管理（复制安全生产-教育培训子模块）
-- 内容：hr_training_* 5张表 + hr_recruit_* 2张表 + 字典 + 菜单 + 编码规则
-- 挂载：人力资源管理 905538 下（招聘管理 9064890 / 培训管理 9064900）
-- 幂等：可重复执行（建表 IF NOT EXISTS，字典/菜单/规则 WHERE NOT EXISTS）
-- 执行：mysql -uroot -p'ZBrj@2026' --default-character-set=utf8mb4 RUOYI_YDDF < sql/hr_training_recruit.sql
-- =============================================================================

-- ============================ 一、业务表 ============================

CREATE TABLE `hr_training_course` (
  `course_id` bigint NOT NULL AUTO_INCREMENT COMMENT '课程ID',
  `course_code` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '课程编号',
  `course_name` varchar(255) COLLATE utf8mb4_general_ci NOT NULL COMMENT '课程名称',
  `course_type` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '课程类别（字典 hr_course_type）',
  `course_form` varchar(20) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '课程形式（字典 hr_course_form：内训/外训/视频）',
  `hours` decimal(10,2) DEFAULT NULL COMMENT '标准课时',
  `instructor` varchar(128) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '默认讲师',
  `description` text COLLATE utf8mb4_general_ci COMMENT '课程描述',
  `material_url` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '课件地址',
  `enterprise_id` bigint DEFAULT NULL COMMENT '所属企业ID',
  `status` char(1) COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（0正常 1停用）',
  `del_flag` char(1) COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`course_id`),
  UNIQUE KEY `uk_course_code` (`course_code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='人力资源-培训课程库表';

CREATE TABLE `hr_training_plan` (
  `plan_id` bigint NOT NULL AUTO_INCREMENT COMMENT '计划ID',
  `plan_code` varchar(64) COLLATE utf8mb4_general_ci NOT NULL COMMENT '计划编号',
  `plan_name` varchar(255) COLLATE utf8mb4_general_ci NOT NULL COMMENT '计划名称',
  `plan_type` varchar(32) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '计划类型',
  `plan_year` varchar(10) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '年度',
  `target_persons` text COLLATE utf8mb4_general_ci COMMENT '培训对象（JSON格式，存储用户ID、姓名、部门）',
  `total_hours` decimal(10,2) DEFAULT NULL COMMENT '总课时',
  `plan_status` varchar(20) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '计划状态',
  `enterprise_id` bigint DEFAULT NULL COMMENT '所属企业ID',
  `status` char(1) COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态',
  `del_flag` char(1) COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  `dept_id` bigint DEFAULT NULL COMMENT '归属部门(数据权限)',
  PRIMARY KEY (`plan_id`),
  UNIQUE KEY `uk_plan_code` (`plan_code`),
  KEY `idx_dept_id` (`dept_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='人力资源-培训计划表';

CREATE TABLE `hr_training_record` (
  `record_id` bigint NOT NULL AUTO_INCREMENT COMMENT '记录ID',
  `plan_id` bigint DEFAULT NULL COMMENT '关联计划ID',
  `course_id` bigint DEFAULT NULL COMMENT '关联课程ID',
  `trainer_id` bigint DEFAULT NULL COMMENT '培训讲师ID（关联sys_user.user_id）',
  `course_name` varchar(255) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '课程名称',
  `course_type` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '课程类别',
  `training_date` date DEFAULT NULL COMMENT '培训日期',
  `training_location` varchar(255) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '培训地点',
  `hours` decimal(10,2) DEFAULT NULL COMMENT '课时',
  `trainer` varchar(128) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '培训讲师',
  `attachment` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '附件',
  `enterprise_id` bigint DEFAULT NULL COMMENT '所属企业ID',
  `del_flag` char(1) COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  `dept_id` bigint DEFAULT NULL COMMENT '归属部门(数据权限)',
  PRIMARY KEY (`record_id`),
  KEY `idx_dept_id` (`dept_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='人力资源-培训记录表';

CREATE TABLE `hr_training_attendee` (
  `attendee_id` bigint NOT NULL AUTO_INCREMENT COMMENT '签到记录ID',
  `record_id` bigint NOT NULL COMMENT '关联培训记录ID',
  `user_id` bigint DEFAULT NULL COMMENT '参训人员ID（关联sys_user）',
  `user_name` varchar(128) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '参训人员姓名',
  `dept_id` bigint DEFAULT NULL COMMENT '所属部门ID',
  `dept_name` varchar(128) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '所属部门名称',
  `sign_in_status` char(1) COLLATE utf8mb4_general_ci DEFAULT '1' COMMENT '签到状态（1已签到 0未签到 2请假）',
  `sign_in_time` datetime DEFAULT NULL COMMENT '签到时间',
  `sign_in_method` varchar(20) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '签到方式（字典 hr_sign_in_method）',
  `exam_score` decimal(5,2) DEFAULT NULL COMMENT '考试分数',
  `is_pass` char(1) COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '是否合格（0不合格 1合格）',
  `exam_time` datetime DEFAULT NULL COMMENT '考试时间',
  `enterprise_id` bigint DEFAULT NULL COMMENT '所属企业ID',
  `del_flag` char(1) COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`attendee_id`),
  KEY `idx_record_id` (`record_id`),
  KEY `idx_user_id` (`user_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='人力资源-培训参训人员签到表';

CREATE TABLE `hr_training_cert` (
  `cert_id` bigint NOT NULL AUTO_INCREMENT COMMENT '证书ID',
  `cert_no` varchar(64) COLLATE utf8mb4_general_ci NOT NULL COMMENT '证书编号',
  `cert_name` varchar(255) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '证书名称',
  `cert_type` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '证书类型（字典 hr_cert_type）',
  `user_id` bigint DEFAULT NULL COMMENT '获证人员ID（关联sys_user）',
  `user_name` varchar(128) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '获证人员姓名',
  `dept_id` bigint DEFAULT NULL COMMENT '所属部门ID',
  `dept_name` varchar(128) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '所属部门名称',
  `record_id` bigint DEFAULT NULL COMMENT '关联培训记录ID',
  `course_id` bigint DEFAULT NULL COMMENT '关联课程ID',
  `issue_date` date DEFAULT NULL COMMENT '发证日期',
  `expire_date` date DEFAULT NULL COMMENT '有效期至',
  `issue_org` varchar(255) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '发证机构',
  `attachment` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '证书文件地址',
  `remind_status` varchar(20) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '提醒状态',
  `enterprise_id` bigint DEFAULT NULL COMMENT '所属企业ID',
  `status` char(1) COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（0正常 1停用）',
  `del_flag` char(1) COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`cert_id`),
  UNIQUE KEY `uk_cert_no` (`cert_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='人力资源-培训证书表';


-- 招聘需求表
CREATE TABLE IF NOT EXISTS `hr_recruit_demand` (
  `demand_id`     bigint       NOT NULL AUTO_INCREMENT COMMENT '需求ID',
  `demand_code`   varchar(64)  DEFAULT NULL            COMMENT '需求编号',
  `post_name`     varchar(200) NOT NULL                COMMENT '岗位名称',
  `dept_name`     varchar(128) DEFAULT NULL            COMMENT '招聘部门',
  `headcount`     int          DEFAULT 1               COMMENT '招聘人数',
  `post_type`     varchar(20)  DEFAULT '0'             COMMENT '岗位类型（字典 hr_recruit_post_type）',
  `salary_range`  varchar(100) DEFAULT NULL            COMMENT '薪资范围',
  `work_place`    varchar(200) DEFAULT NULL            COMMENT '工作地点',
  `requirement`   text                                 COMMENT '任职要求',
  `publish_date`  date         DEFAULT NULL            COMMENT '发布日期',
  `deadline`      date         DEFAULT NULL            COMMENT '截止日期',
  `status`        char(1)      DEFAULT '0'             COMMENT '状态（0招聘中 1已满员 2已关闭）',
  `attachment`    varchar(500) DEFAULT NULL            COMMENT '附件',
  `del_flag`      char(1)      DEFAULT '0'             COMMENT '删除标志',
  `create_by`     varchar(64)  DEFAULT ''              COMMENT '创建者',
  `create_time`   datetime     DEFAULT NULL            COMMENT '创建时间',
  `update_by`     varchar(64)  DEFAULT ''              COMMENT '更新者',
  `update_time`   datetime     DEFAULT NULL            COMMENT '更新时间',
  `remark`        varchar(500) DEFAULT NULL            COMMENT '备注',
  PRIMARY KEY (`demand_id`),
  KEY `idx_hr_demand_code` (`demand_code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='人力资源-招聘需求表';

-- 招聘候选人表
CREATE TABLE IF NOT EXISTS `hr_recruit_candidate` (
  `candidate_id`     bigint        NOT NULL AUTO_INCREMENT COMMENT '候选人ID',
  `candidate_code`   varchar(64)   DEFAULT NULL            COMMENT '候选人编号',
  `candidate_name`   varchar(64)   NOT NULL                COMMENT '候选人姓名',
  `post_name`        varchar(200)  DEFAULT NULL            COMMENT '应聘岗位',
  `phone`            varchar(32)   DEFAULT NULL            COMMENT '联系电话',
  `email`            varchar(128)  DEFAULT NULL            COMMENT '电子邮箱',
  `education`        char(1)       DEFAULT '2'             COMMENT '学历（字典 hr_education）',
  `work_years`       int           DEFAULT NULL            COMMENT '工作年限',
  `channel`          char(1)       DEFAULT '1'             COMMENT '来源渠道（字典 hr_recruit_channel）',
  `expected_salary`  varchar(100)  DEFAULT NULL            COMMENT '期望薪资',
  `interview_time`   datetime      DEFAULT NULL            COMMENT '面试时间',
  `interview_result` char(1)       DEFAULT '0'             COMMENT '面试结果（0待定 1通过 2不通过）',
  `status`           char(1)       DEFAULT '0'             COMMENT '状态（0初筛 1面试中 2待录用 3已录用 4不合适 5人才库）',
  `attachment`       varchar(500)  DEFAULT NULL            COMMENT '简历附件',
  `del_flag`         char(1)       DEFAULT '0'             COMMENT '删除标志',
  `create_by`        varchar(64)   DEFAULT ''              COMMENT '创建者',
  `create_time`      datetime      DEFAULT NULL            COMMENT '创建时间',
  `update_by`        varchar(64)   DEFAULT ''              COMMENT '更新者',
  `update_time`      datetime      DEFAULT NULL            COMMENT '更新时间',
  `remark`           varchar(500)  DEFAULT NULL            COMMENT '备注',
  PRIMARY KEY (`candidate_id`),
  KEY `idx_hr_candidate_code` (`candidate_code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='人力资源-招聘候选人表';

-- ============================ 二、字典（培训字典从安全模块同款复制） ============================

INSERT INTO sys_dict_type (dict_name, dict_type, dict_category, status, create_by, create_time, remark)
SELECT * FROM (
  SELECT 'HR课程类别' dict_name, 'hr_course_type' dict_type, 'hr' dict_category, '0' status, 'admin' create_by, NOW() create_time, '人力资源-培训课程类别（复制自safety_course_type）' remark
  UNION ALL SELECT 'HR课程形式', 'hr_course_form', 'hr', '0', 'admin', NOW(), '人力资源-培训课程形式（复制自safety_course_form）'
  UNION ALL SELECT 'HR培训计划类型', 'hr_training_plan_type', 'hr', '0', 'admin', NOW(), '人力资源-培训计划类型（复制自safety_training_plan_type）'
  UNION ALL SELECT 'HR证书类型', 'hr_cert_type', 'hr', '0', 'admin', NOW(), '人力资源-培训证书类型（复制自safety_cert_type）'
  UNION ALL SELECT 'HR招聘岗位类型', 'hr_recruit_post_type', 'hr', '0', 'admin', NOW(), '人力资源-招聘岗位类型'
  UNION ALL SELECT 'HR招聘需求状态', 'hr_recruit_demand_status', 'hr', '0', 'admin', NOW(), '人力资源-招聘需求状态'
  UNION ALL SELECT 'HR学历', 'hr_education', 'hr', '0', 'admin', NOW(), '人力资源-学历'
  UNION ALL SELECT 'HR招聘渠道', 'hr_recruit_channel', 'hr', '0', 'admin', NOW(), '人力资源-招聘来源渠道'
  UNION ALL SELECT 'HR面试结果', 'hr_recruit_result', 'hr', '0', 'admin', NOW(), '人力资源-面试结果'
  UNION ALL SELECT 'HR候选人状态', 'hr_recruit_candidate_status', 'hr', '0', 'admin', NOW(), '人力资源-候选人状态'
) t
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type d WHERE d.dict_type = t.dict_type);

-- 培训相关字典数据：直接从 safety 同款字典复制
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, css_class, remark)
SELECT dict_sort, dict_label, dict_value, 'hr_course_type', list_class, is_default, status, 'admin', NOW(), css_class, '复制自safety_course_type'
FROM sys_dict_data src WHERE dict_type='safety_course_type'
  AND NOT EXISTS (SELECT 1 FROM sys_dict_data d WHERE d.dict_type='hr_course_type' AND d.dict_value=src.dict_value);

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, css_class, remark)
SELECT dict_sort, dict_label, dict_value, 'hr_course_form', list_class, is_default, status, 'admin', NOW(), css_class, '复制自safety_course_form'
FROM sys_dict_data src WHERE dict_type='safety_course_form'
  AND NOT EXISTS (SELECT 1 FROM sys_dict_data d WHERE d.dict_type='hr_course_form' AND d.dict_value=src.dict_value);

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, css_class, remark)
SELECT dict_sort, dict_label, dict_value, 'hr_training_plan_type', list_class, is_default, status, 'admin', NOW(), css_class, '复制自safety_training_plan_type'
FROM sys_dict_data src WHERE dict_type='safety_training_plan_type'
  AND NOT EXISTS (SELECT 1 FROM sys_dict_data d WHERE d.dict_type='hr_training_plan_type' AND d.dict_value=src.dict_value);

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, css_class, remark)
SELECT dict_sort, dict_label, dict_value, 'hr_cert_type', list_class, is_default, status, 'admin', NOW(), css_class, '复制自safety_cert_type'
FROM sys_dict_data src WHERE dict_type='safety_cert_type'
  AND NOT EXISTS (SELECT 1 FROM sys_dict_data d WHERE d.dict_type='hr_cert_type' AND d.dict_value=src.dict_value);

-- 招聘相关字典数据
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time)
SELECT * FROM (
  SELECT 1 dict_sort, '技术岗' dict_label, '0' dict_value, 'hr_recruit_post_type' dict_type, 'primary' list_class, 'N' is_default, '0' status, 'admin' create_by, NOW() create_time
  UNION ALL SELECT 2, '生产岗', '1', 'hr_recruit_post_type', 'success', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 3, '职能岗', '2', 'hr_recruit_post_type', 'warning', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 4, '销售岗', '3', 'hr_recruit_post_type', 'danger', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 9, '其他', '9', 'hr_recruit_post_type', 'info', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 1, '招聘中', '0', 'hr_recruit_demand_status', 'success', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 2, '已满员', '1', 'hr_recruit_demand_status', 'primary', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 3, '已关闭', '2', 'hr_recruit_demand_status', 'info', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 0, '高中及以下', '0', 'hr_education', 'info', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 1, '大专', '1', 'hr_education', 'info', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 2, '本科', '2', 'hr_education', 'primary', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 3, '硕士', '3', 'hr_education', 'warning', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 4, '博士', '4', 'hr_education', 'danger', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 1, '内部推荐', '0', 'hr_recruit_channel', 'primary', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 2, '网络招聘', '1', 'hr_recruit_channel', 'success', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 3, '校园招聘', '2', 'hr_recruit_channel', 'warning', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 4, '猎头推荐', '3', 'hr_recruit_channel', 'danger', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 5, '现场招聘', '4', 'hr_recruit_channel', 'info', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 9, '其他', '9', 'hr_recruit_channel', 'info', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 1, '待定', '0', 'hr_recruit_result', 'info', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 2, '通过', '1', 'hr_recruit_result', 'success', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 3, '不通过', '2', 'hr_recruit_result', 'danger', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 1, '初筛', '0', 'hr_recruit_candidate_status', 'info', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 2, '面试中', '1', 'hr_recruit_candidate_status', 'warning', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 3, '待录用', '2', 'hr_recruit_candidate_status', 'primary', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 4, '已录用', '3', 'hr_recruit_candidate_status', 'success', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 5, '不合适', '4', 'hr_recruit_candidate_status', 'danger', 'N', '0', 'admin', NOW()
  UNION ALL SELECT 6, '人才库', '5', 'hr_recruit_candidate_status', 'gray', 'N', '0', 'admin', NOW()
) t
WHERE NOT EXISTS (
  SELECT 1 FROM sys_dict_data d WHERE d.dict_type = t.dict_type AND d.dict_value = t.dict_value
);

-- ============================ 三、编码规则 ============================

INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, current_seq, connector, status, auto_enabled, create_by, create_time, remark)
SELECT * FROM (
  SELECT 'hr_training_course' rule_code, 'hr' module, '培训课程编号' rule_name, 'KC' prefix, 'yyyyMMdd' date_format, '1' reset_type, 4 seq_length, 1 seq_start, 1 step, 0 current_seq, '-' connector, '0' status, '1' auto_enabled, 'admin' create_by, NOW() create_time, '人力资源-培训课程编号（复制安全培训规则）' remark
  UNION ALL SELECT 'hr_training_plan', 'hr', '培训计划编号', 'PX', 'yyyyMMdd', '1', 4, 1, 1, 0, '-', '0', '1', 'admin', NOW(), '人力资源-培训计划编号（复制安全培训规则）'
  UNION ALL SELECT 'hr_recruit_demand', 'hr', '招聘需求编号', 'XQ', 'yyyyMMdd', '1', 4, 1, 1, 0, '-', '0', '1', 'admin', NOW(), '人力资源-招聘需求编号'
  UNION ALL SELECT 'hr_recruit_candidate', 'hr', '候选人编号', 'HXR', 'yyyyMMdd', '1', 4, 1, 1, 0, '-', '0', '1', 'admin', NOW(), '人力资源-候选人编号'
) t
WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule r WHERE r.rule_code = t.rule_code);

-- ============================ 四、菜单（挂人力资源管理 905538） ============================

-- 1. 招聘管理（目录）
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064890, '招聘管理', 905538, 4, 'recruit', NULL, NULL, 1, 0, 'M', '0', '0', '', 'peoples', 'admin', NOW(), '人力资源-招聘管理'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064890);

-- 1.1 招聘需求
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064891, '招聘需求', 9064890, 1, 'demand', 'hr/recruit/demand/index', 'HrRecruitDemand', 1, 0, 'C', '0', '0', 'hr:recruit:demand:list', 'form', 'admin', NOW(), '人力资源-招聘需求'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064891);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT * FROM (
  SELECT 90648911 id, '需求查询' n, 9064891 p, 1 o, '#' path, NULL comp, NULL rn, 1 f, 0 c, 'F' t, '0' v, '0' s, 'hr:recruit:demand:query' pm, '#' ic, 'admin' cb, NOW() ct
  UNION ALL SELECT 90648912, '需求新增', 9064891, 2, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'hr:recruit:demand:add', '#', 'admin', NOW()
  UNION ALL SELECT 90648913, '需求修改', 9064891, 3, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'hr:recruit:demand:edit', '#', 'admin', NOW()
  UNION ALL SELECT 90648914, '需求删除', 9064891, 4, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'hr:recruit:demand:remove', '#', 'admin', NOW()
  UNION ALL SELECT 90648915, '需求导出', 9064891, 5, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'hr:recruit:demand:export', '#', 'admin', NOW()
) t
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = t.id);

-- 1.2 候选人管理
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064892, '候选人管理', 9064890, 2, 'candidate', 'hr/recruit/candidate/index', 'HrRecruitCandidate', 1, 0, 'C', '0', '0', 'hr:recruit:candidate:list', 'user', 'admin', NOW(), '人力资源-招聘候选人'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064892);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT * FROM (
  SELECT 90648921 id, '候选人查询' n, 9064892 p, 1 o, '#' path, NULL comp, NULL rn, 1 f, 0 c, 'F' t, '0' v, '0' s, 'hr:recruit:candidate:query' pm, '#' ic, 'admin' cb, NOW() ct
  UNION ALL SELECT 90648922, '候选人新增', 9064892, 2, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'hr:recruit:candidate:add', '#', 'admin', NOW()
  UNION ALL SELECT 90648923, '候选人修改', 9064892, 3, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'hr:recruit:candidate:edit', '#', 'admin', NOW()
  UNION ALL SELECT 90648924, '候选人删除', 9064892, 4, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'hr:recruit:candidate:remove', '#', 'admin', NOW()
  UNION ALL SELECT 90648925, '候选人导出', 9064892, 5, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'hr:recruit:candidate:export', '#', 'admin', NOW()
) t
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = t.id);

-- 2. 培训管理（目录，复制安全生产-教育培训）
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064900, '培训管理', 905538, 5, 'training', NULL, NULL, 1, 0, 'M', '0', '0', '', 'education', 'admin', NOW(), '人力资源-培训管理（复制安全培训）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064900);

-- 2.1 课程管理
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064901, '课程管理', 9064900, 1, 'course', 'hr/training/course/index', 'HrTrainingCourse', 1, 0, 'C', '0', '0', 'hr:training:course:list', 'education', 'admin', NOW(), '人力资源-培训课程'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064901);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT * FROM (
  SELECT 90649011 id, '课程查询' n, 9064901 p, 1 o, '#' path, NULL comp, NULL rn, 1 f, 0 c, 'F' t, '0' v, '0' s, 'hr:training:course:query' pm, '#' ic, 'admin' cb, NOW() ct
  UNION ALL SELECT 90649012, '课程新增', 9064901, 2, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'hr:training:course:add', '#', 'admin', NOW()
  UNION ALL SELECT 90649013, '课程修改', 9064901, 3, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'hr:training:course:edit', '#', 'admin', NOW()
  UNION ALL SELECT 90649014, '课程删除', 9064901, 4, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'hr:training:course:remove', '#', 'admin', NOW()
  UNION ALL SELECT 90649015, '课程导出', 9064901, 5, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'hr:training:course:export', '#', 'admin', NOW()
) t
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = t.id);

-- 2.2 培训计划
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064902, '培训计划', 9064900, 2, 'plan', 'hr/training/plan/index', 'HrTrainingPlan', 1, 0, 'C', '0', '0', 'hr:training:plan:list', 'date-range', 'admin', NOW(), '人力资源-培训计划'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064902);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT * FROM (
  SELECT 90649021 id, '计划查询' n, 9064902 p, 1 o, '#' path, NULL comp, NULL rn, 1 f, 0 c, 'F' t, '0' v, '0' s, 'hr:training:plan:query' pm, '#' ic, 'admin' cb, NOW() ct
  UNION ALL SELECT 90649022, '计划新增', 9064902, 2, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'hr:training:plan:add', '#', 'admin', NOW()
  UNION ALL SELECT 90649023, '计划修改', 9064902, 3, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'hr:training:plan:edit', '#', 'admin', NOW()
  UNION ALL SELECT 90649024, '计划删除', 9064902, 4, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'hr:training:plan:remove', '#', 'admin', NOW()
  UNION ALL SELECT 90649025, '计划导出', 9064902, 5, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'hr:training:plan:export', '#', 'admin', NOW()
) t
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = t.id);

-- 2.3 培训记录
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064903, '培训记录', 9064900, 3, 'record', 'hr/training/record/index', 'HrTrainingRecord', 1, 0, 'C', '0', '0', 'hr:training:record:list', 'edit', 'admin', NOW(), '人力资源-培训记录'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064903);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT * FROM (
  SELECT 90649031 id, '记录查询' n, 9064903 p, 1 o, '#' path, NULL comp, NULL rn, 1 f, 0 c, 'F' t, '0' v, '0' s, 'hr:training:record:query' pm, '#' ic, 'admin' cb, NOW() ct
  UNION ALL SELECT 90649032, '记录新增', 9064903, 2, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'hr:training:record:add', '#', 'admin', NOW()
  UNION ALL SELECT 90649033, '记录修改', 9064903, 3, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'hr:training:record:edit', '#', 'admin', NOW()
  UNION ALL SELECT 90649034, '记录删除', 9064903, 4, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'hr:training:record:remove', '#', 'admin', NOW()
  UNION ALL SELECT 90649035, '记录导出', 9064903, 5, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'hr:training:record:export', '#', 'admin', NOW()
) t
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = t.id);

-- 2.4 参训人员
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064904, '参训人员', 9064900, 4, 'attendee', 'hr/training/attendee/index', 'HrTrainingAttendee', 1, 0, 'C', '0', '0', 'hr:training:attendee:list', 'peoples', 'admin', NOW(), '人力资源-培训参训人员'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064904);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT * FROM (
  SELECT 90649041 id, '参训查询' n, 9064904 p, 1 o, '#' path, NULL comp, NULL rn, 1 f, 0 c, 'F' t, '0' v, '0' s, 'hr:training:attendee:query' pm, '#' ic, 'admin' cb, NOW() ct
  UNION ALL SELECT 90649042, '参训新增', 9064904, 2, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'hr:training:attendee:add', '#', 'admin', NOW()
  UNION ALL SELECT 90649043, '参训修改', 9064904, 3, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'hr:training:attendee:edit', '#', 'admin', NOW()
  UNION ALL SELECT 90649044, '参训删除', 9064904, 4, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'hr:training:attendee:remove', '#', 'admin', NOW()
  UNION ALL SELECT 90649045, '参训导出', 9064904, 5, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'hr:training:attendee:export', '#', 'admin', NOW()
  UNION ALL SELECT 90649046, '参训导入', 9064904, 6, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'hr:training:attendee:import', '#', 'admin', NOW()
) t
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = t.id);

-- 2.5 证书管理
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064905, '证书管理', 9064900, 5, 'cert', 'hr/training/cert/index', 'HrTrainingCert', 1, 0, 'C', '0', '0', 'hr:training:cert:list', 'documentation', 'admin', NOW(), '人力资源-培训证书'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064905);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT * FROM (
  SELECT 90649051 id, '证书查询' n, 9064905 p, 1 o, '#' path, NULL comp, NULL rn, 1 f, 0 c, 'F' t, '0' v, '0' s, 'hr:training:cert:query' pm, '#' ic, 'admin' cb, NOW() ct
  UNION ALL SELECT 90649052, '证书新增', 9064905, 2, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'hr:training:cert:add', '#', 'admin', NOW()
  UNION ALL SELECT 90649053, '证书修改', 9064905, 3, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'hr:training:cert:edit', '#', 'admin', NOW()
  UNION ALL SELECT 90649054, '证书删除', 9064905, 4, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'hr:training:cert:remove', '#', 'admin', NOW()
  UNION ALL SELECT 90649055, '证书导出', 9064905, 5, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'hr:training:cert:export', '#', 'admin', NOW()
) t
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = t.id);

-- 2.6 学时统计
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064906, '学时统计', 9064900, 6, 'hours', 'hr/training/hours/index', 'HrTrainingHours', 1, 0, 'C', '0', '0', 'hr:training:hours:list', 'chart', 'admin', NOW(), '人力资源-培训学时统计'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064906);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT * FROM (
  SELECT 90649061 id, '学时查询' n, 9064906 p, 1 o, '#' path, NULL comp, NULL rn, 1 f, 0 c, 'F' t, '0' v, '0' s, 'hr:training:hours:query' pm, '#' ic, 'admin' cb, NOW() ct
  UNION ALL SELECT 90649062, '学时导出', 9064906, 2, '#', NULL, NULL, 1, 0, 'F', '0', '0', 'hr:training:hours:export', '#', 'admin', NOW()
) t WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = t.id);

-- ============================ 五、复核 ============================
SELECT menu_id, menu_name, parent_id, order_num, path, component, perms, menu_type
  FROM sys_menu WHERE parent_id IN (9064890, 9064900) OR menu_id IN (9064890, 9064900) ORDER BY menu_id, order_num;
SELECT dict_type, COUNT(*) cnt FROM sys_dict_data
 WHERE dict_type LIKE 'hr_course%' OR dict_type LIKE 'hr_training%' OR dict_type LIKE 'hr_cert%' OR dict_type LIKE 'hr_recruit%' OR dict_type = 'hr_education'
 GROUP BY dict_type;
SELECT rule_code, rule_name, prefix FROM mk_number_rule WHERE rule_code LIKE 'hr\_%';
