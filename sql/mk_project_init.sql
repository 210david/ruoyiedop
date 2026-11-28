-- ============================================================
-- 销售项目管理（营销管理下的项目管理）
-- 表：mk_project 销售项目
-- ============================================================

-- 1. 业务表
CREATE TABLE IF NOT EXISTS mk_project (
    project_id      BIGINT        NOT NULL AUTO_INCREMENT  COMMENT '项目ID',
    project_no      VARCHAR(32)   NOT NULL                 COMMENT '项目编号',
    project_name    VARCHAR(200)  NOT NULL                 COMMENT '项目名称',
    customer_id     BIGINT                                 COMMENT '客户ID',
    customer_name   VARCHAR(200)                           COMMENT '客户名称',
    project_type    VARCHAR(10)   DEFAULT '0'              COMMENT '项目类型（字典 mk_project_type）',
    project_status  VARCHAR(10)   DEFAULT '0'              COMMENT '项目状态（字典 mk_project_status）',
    priority        VARCHAR(10)   DEFAULT '1'              COMMENT '优先级（字典 mk_project_priority）',
    budget_amount   DECIMAL(14,2)                          COMMENT '项目预算',
    begin_date      DATE                                   COMMENT '开始日期',
    end_date        DATE                                   COMMENT '结束日期',
    content         TEXT                                   COMMENT '项目内容',
    goal            TEXT                                   COMMENT '项目目标',
    user_id         BIGINT                                 COMMENT '负责人ID',
    user_name       VARCHAR(64)                            COMMENT '负责人名称',
    dept_id         BIGINT                                 COMMENT '部门ID',
    dept_name       VARCHAR(200)                           COMMENT '部门名称',
    del_flag        CHAR(1)       DEFAULT '0'              COMMENT '删除标志',
    create_by       VARCHAR(64)   DEFAULT ''               COMMENT '创建者',
    create_time     DATETIME                               COMMENT '创建时间',
    update_by       VARCHAR(64)   DEFAULT ''               COMMENT '更新者',
    update_time     DATETIME                               COMMENT '更新时间',
    remark          VARCHAR(500)                           COMMENT '备注',
    PRIMARY KEY (project_id),
    UNIQUE KEY uk_project_no (project_no),
    KEY idx_project_customer (customer_id),
    KEY idx_project_status (project_status),
    KEY idx_project_user (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='销售项目表';

-- 2. 字典类型与数据
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark)
SELECT '销售项目类型', 'mk_project_type', '0', 'admin', NOW(), '销售项目类型字典'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'mk_project_type');

INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark)
SELECT '销售项目状态', 'mk_project_status', '0', 'admin', NOW(), '销售项目状态字典'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'mk_project_status');

INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark)
SELECT '销售项目优先级', 'mk_project_priority', '0', 'admin', NOW(), '销售项目优先级字典'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'mk_project_priority');

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 1, '技术改造', '0', 'mk_project_type', 'primary', 'Y', '0', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='mk_project_type' AND dict_value='0');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 2, '产品交付', '1', 'mk_project_type', 'success', 'N', '0', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='mk_project_type' AND dict_value='1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 3, '工程实施', '2', 'mk_project_type', 'info', 'N', '0', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='mk_project_type' AND dict_value='2');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 4, '服务项目', '3', 'mk_project_type', 'warning', 'N', '0', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='mk_project_type' AND dict_value='3');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 5, '其他', '4', 'mk_project_type', 'default', 'N', '0', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='mk_project_type' AND dict_value='4');

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 1, '筹备中', '0', 'mk_project_status', 'info', 'Y', '0', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='mk_project_status' AND dict_value='0');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 2, '进行中', '1', 'mk_project_status', 'primary', 'N', '0', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='mk_project_status' AND dict_value='1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 3, '已完成', '2', 'mk_project_status', 'success', 'N', '0', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='mk_project_status' AND dict_value='2');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 4, '已暂停', '3', 'mk_project_status', 'warning', 'N', '0', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='mk_project_status' AND dict_value='3');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 5, '已终止', '4', 'mk_project_status', 'danger', 'N', '0', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='mk_project_status' AND dict_value='4');

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 1, '高', '0', 'mk_project_priority', 'danger', 'N', '0', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='mk_project_priority' AND dict_value='0');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 2, '中', '1', 'mk_project_priority', 'primary', 'Y', '0', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='mk_project_priority' AND dict_value='1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, list_class, is_default, status, create_by, create_time, remark)
SELECT 3, '低', '2', 'mk_project_priority', 'info', 'N', '0', 'admin', NOW(), NULL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='mk_project_priority' AND dict_value='2');

-- 3. 编号规则
INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, current_seq, connector, prefix_field_enabled, status, create_by, create_time, remark, auto_enabled)
SELECT 'mk_project', 'mk', '销售项目编号', 'XM', 'yyyyMMdd', '1', 4, 1, 1, 0, '', '0', '0', 'admin', NOW(), '销售项目编号规则', '1'
WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code = 'mk_project');
