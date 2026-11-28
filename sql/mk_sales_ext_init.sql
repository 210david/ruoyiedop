-- ============================================================
-- 销售管理扩展：销售换货 / 团队管理 / 售后管理
-- ============================================================

-- ============ 1. 销售换货 ============
CREATE TABLE IF NOT EXISTS mk_exchange (
    exchange_id      BIGINT        NOT NULL AUTO_INCREMENT  COMMENT '换货ID',
    exchange_no      VARCHAR(32)   NOT NULL                 COMMENT '换货编号',
    order_id         BIGINT        NOT NULL                 COMMENT '订单ID',
    order_no         VARCHAR(32)                            COMMENT '订单编号',
    customer_id      BIGINT                                 COMMENT '客户ID',
    customer_name    VARCHAR(200)                           COMMENT '客户名称',
    total_qty        DECIMAL(18,4) DEFAULT '0.0000'         COMMENT '换货总数量',
    exchange_reason  VARCHAR(500)  NOT NULL                 COMMENT '换货原因',
    exchange_status  VARCHAR(10)   DEFAULT '0'              COMMENT '换货状态（0待审批 1已批准 2已驳回 3已完成）',
    approve_opinion  VARCHAR(500)                           COMMENT '审批意见',
    approve_by       VARCHAR(64)                            COMMENT '审批人',
    approve_time     DATETIME                               COMMENT '审批时间',
    finish_date      DATE                                   COMMENT '换货完成日期',
    del_flag         CHAR(1)       DEFAULT '0'              COMMENT '删除标志',
    create_by        VARCHAR(64)   DEFAULT ''               COMMENT '创建者',
    create_time      DATETIME                               COMMENT '创建时间',
    update_by        VARCHAR(64)   DEFAULT ''               COMMENT '更新者',
    update_time      DATETIME                               COMMENT '更新时间',
    remark           VARCHAR(500)                           COMMENT '备注',
    PRIMARY KEY (exchange_id),
    UNIQUE KEY uk_exchange_no (exchange_no),
    KEY idx_exchange_order (order_id),
    KEY idx_exchange_status (exchange_status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='销售换货表';

CREATE TABLE IF NOT EXISTS mk_exchange_item (
    item_id          BIGINT        NOT NULL AUTO_INCREMENT  COMMENT '明细ID',
    exchange_id      BIGINT        NOT NULL                 COMMENT '换货ID',
    order_item_id    BIGINT                                 COMMENT '订单明细ID',
    product_name     VARCHAR(200)                           COMMENT '商品名称（冗余）',
    product_spec     VARCHAR(255)                           COMMENT '规格型号（冗余）',
    unit             VARCHAR(20)                            COMMENT '单位（冗余）',
    order_qty        DECIMAL(14,2)                          COMMENT '订单数量',
    exchange_qty     DECIMAL(14,2)                          COMMENT '换货数量',
    exchange_reason  VARCHAR(500)                           COMMENT '换货原因',
    del_flag         CHAR(1)       DEFAULT '0'              COMMENT '删除标志',
    PRIMARY KEY (item_id),
    KEY idx_exchange_item_exchange (exchange_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='销售换货明细表';

-- ============ 2. 团队管理 ============
CREATE TABLE IF NOT EXISTS mk_team (
    team_id          BIGINT        NOT NULL AUTO_INCREMENT  COMMENT '团队ID',
    team_no          VARCHAR(32)   NOT NULL                 COMMENT '团队编号',
    team_name        VARCHAR(100)  NOT NULL                 COMMENT '团队名称',
    team_type        VARCHAR(10)   DEFAULT '0'              COMMENT '团队类型（字典 marketing_team_type）',
    leader_id        BIGINT                                 COMMENT '团队负责人ID',
    leader_name      VARCHAR(64)                            COMMENT '团队负责人名称',
    dept_id          BIGINT                                 COMMENT '所属部门ID',
    dept_name        VARCHAR(200)                           COMMENT '所属部门名称',
    member_count     INT           DEFAULT 0                COMMENT '成员数量',
    begin_date       DATE                                   COMMENT '成立日期',
    goal             TEXT                                   COMMENT '团队目标',
    team_status      VARCHAR(10)   DEFAULT '0'              COMMENT '团队状态（0启用 1停用）',
    del_flag         CHAR(1)       DEFAULT '0'              COMMENT '删除标志',
    create_by        VARCHAR(64)   DEFAULT ''               COMMENT '创建者',
    create_time      DATETIME                               COMMENT '创建时间',
    update_by        VARCHAR(64)   DEFAULT ''               COMMENT '更新者',
    update_time      DATETIME                               COMMENT '更新时间',
    remark           VARCHAR(500)                           COMMENT '备注',
    PRIMARY KEY (team_id),
    UNIQUE KEY uk_team_no (team_no),
    KEY idx_team_leader (leader_id),
    KEY idx_team_dept (dept_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='销售团队表';

CREATE TABLE IF NOT EXISTS mk_team_member (
    member_id        BIGINT        NOT NULL AUTO_INCREMENT  COMMENT '成员ID',
    team_id          BIGINT        NOT NULL                 COMMENT '团队ID',
    user_id          BIGINT        NOT NULL                 COMMENT '成员用户ID',
    user_name        VARCHAR(64)                            COMMENT '成员名称',
    member_role      VARCHAR(10)   DEFAULT '1'              COMMENT '团队角色（字典 marketing_team_role）',
    join_date        DATE                                   COMMENT '加入日期',
    duty             VARCHAR(200)                           COMMENT '职责分工',
    del_flag         CHAR(1)       DEFAULT '0'              COMMENT '删除标志',
    remark           VARCHAR(500)                           COMMENT '备注',
    PRIMARY KEY (member_id),
    KEY idx_team_member_team (team_id),
    KEY idx_team_member_user (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='销售团队成员表';

-- ============ 3. 售后管理 ============
CREATE TABLE IF NOT EXISTS mk_aftersale (
    aftersale_id     BIGINT        NOT NULL AUTO_INCREMENT  COMMENT '售后ID',
    aftersale_no     VARCHAR(64)   NOT NULL                 COMMENT '售后编号',
    customer_name    VARCHAR(200)                           COMMENT '客户名称',
    order_no         VARCHAR(32)                            COMMENT '关联销售订单编号',
    material_name    VARCHAR(200)                           COMMENT '涉事物料名称',
    material_code    VARCHAR(64)                            COMMENT '物料编码',
    batch_no         VARCHAR(64)                            COMMENT '批次号',
    aftersale_date   DATE                                   COMMENT '售后日期',
    aftersale_type   VARCHAR(20)                            COMMENT '售后类型（quality=质量, delivery=交期, service=服务）',
    defect_desc      TEXT                                   COMMENT '问题描述',
    severity         CHAR(1)                                COMMENT '严重程度（字典 marketing_aftersale_severity）',
    return_qty       DECIMAL(18,4)                          COMMENT '退货数量',
    return_amt       DECIMAL(18,2)                          COMMENT '退货金额',
    claim_amt        DECIMAL(18,2)                          COMMENT '索赔金额',
    handle_desc      TEXT                                   COMMENT '处理描述',
    handle_result    VARCHAR(20)                            COMMENT '处理结果（return=退货, exchange=换货, compensate=赔偿, close=关闭）',
    aftersale_status CHAR(1)       DEFAULT '0'              COMMENT '状态（字典 marketing_aftersale_status）',
    close_time       DATETIME                               COMMENT '关闭时间',
    del_flag         CHAR(1)       DEFAULT '0'              COMMENT '删除标志',
    dept_id          BIGINT                                 COMMENT '归属部门(数据权限)',
    create_by        VARCHAR(64)   DEFAULT ''               COMMENT '创建者',
    create_time      DATETIME                               COMMENT '创建时间',
    update_by        VARCHAR(64)   DEFAULT ''               COMMENT '更新者',
    update_time      DATETIME                               COMMENT '更新时间',
    remark           VARCHAR(500)                           COMMENT '备注',
    PRIMARY KEY (aftersale_id),
    UNIQUE KEY uk_aftersale_no (aftersale_no),
    KEY idx_aftersale_dept (dept_id),
    KEY idx_aftersale_status (aftersale_status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='售后管理表';

-- ============ 4. 字典 ============
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark) SELECT '销售换货状态','marketing_exchange_status','0','admin',NOW(),'销售换货状态字典' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type='marketing_exchange_status');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time) VALUES
(1,'待审批','0','marketing_exchange_status','','info','Y','0','admin',NOW()),
(2,'已批准','1','marketing_exchange_status','','primary','N','0','admin',NOW()),
(3,'已驳回','2','marketing_exchange_status','','danger','N','0','admin',NOW()),
(4,'已完成','3','marketing_exchange_status','','success','N','0','admin',NOW());
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark) SELECT '销售团队类型','marketing_team_type','0','admin',NOW(),'销售团队类型字典' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type='marketing_team_type');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time) VALUES
(1,'销售团队','0','marketing_team_type','','primary','Y','0','admin',NOW()),
(2,'渠道团队','1','marketing_team_type','','success','N','0','admin',NOW()),
(3,'大客户团队','2','marketing_team_type','','warning','N','0','admin',NOW()),
(4,'售后团队','3','marketing_team_type','','info','N','0','admin',NOW()),
(5,'其他','4','marketing_team_type','','default','N','0','admin',NOW());
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark) SELECT '团队角色','marketing_team_role','0','admin',NOW(),'团队角色字典' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type='marketing_team_role');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time) VALUES
(1,'队长','0','marketing_team_role','','danger','N','0','admin',NOW()),
(2,'成员','1','marketing_team_role','','primary','Y','0','admin',NOW());
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark) SELECT '售后类型','marketing_aftersale_type','0','admin',NOW(),'售后类型字典' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type='marketing_aftersale_type');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time) VALUES
(1,'质量售后','quality','marketing_aftersale_type','','danger','Y','0','admin',NOW()),
(2,'交期售后','delivery','marketing_aftersale_type','','warning','N','0','admin',NOW()),
(3,'服务售后','service','marketing_aftersale_type','','info','N','0','admin',NOW());
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark) SELECT '售后严重程度','marketing_aftersale_severity','0','admin',NOW(),'售后严重程度字典' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type='marketing_aftersale_severity');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time) VALUES
(1,'严重','1','marketing_aftersale_severity','','danger','N','0','admin',NOW()),
(2,'一般','2','marketing_aftersale_severity','','warning','Y','0','admin',NOW()),
(3,'轻微','3','marketing_aftersale_severity','','info','N','0','admin',NOW());
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark) SELECT '售后状态','marketing_aftersale_status','0','admin',NOW(),'售后状态字典' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type='marketing_aftersale_status');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time) VALUES
(1,'已登记','0','marketing_aftersale_status','','info','Y','0','admin',NOW()),
(2,'处理中','1','marketing_aftersale_status','','primary','N','0','admin',NOW()),
(3,'待确认','2','marketing_aftersale_status','','warning','N','0','admin',NOW()),
(4,'已关闭','3','marketing_aftersale_status','','success','N','0','admin',NOW());
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark) SELECT '售后处理结果','marketing_aftersale_result','0','admin',NOW(),'售后处理结果字典' WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type='marketing_aftersale_result');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time) VALUES
(1,'退货','return','marketing_aftersale_result','','warning','N','0','admin',NOW()),
(2,'换货','exchange','marketing_aftersale_result','','primary','N','0','admin',NOW()),
(3,'赔偿','compensate','marketing_aftersale_result','','danger','N','0','admin',NOW()),
(4,'直接关闭','close','marketing_aftersale_result','','info','N','0','admin',NOW());

-- ============ 5. 编号规则 ============
INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, current_seq, connector, prefix_field_enabled, status, create_by, create_time, remark, auto_enabled) SELECT 'mk_exchange','mk','销售换货单号','HH','yyyyMMdd','1',4,1,1,0,'','0','0','admin',NOW(),'销售换货单号规则','1' WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code='mk_exchange');
INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, current_seq, connector, prefix_field_enabled, status, create_by, create_time, remark, auto_enabled) SELECT 'mk_team','mk','销售团队编号','TD','yyyyMMdd','1',4,1,1,0,'','0','0','admin',NOW(),'销售团队编号规则','1' WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code='mk_team');
INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format, reset_type, seq_length, seq_start, step, current_seq, connector, prefix_field_enabled, status, create_by, create_time, remark, auto_enabled) SELECT 'mk_aftersale','mk','售后单号','SH','yyyyMMdd','1',4,1,1,0,'','0','0','admin',NOW(),'售后单号规则','1' WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code='mk_aftersale');
