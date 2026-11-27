-- ============================================================
-- 协同办公：日程日历安排功能
-- 1) 日程表 biz_oa_schedule
-- 2) 菜单与按钮权限（挂协同办公目录 9064000 下）
-- 执行日期：2026-11-27
-- ============================================================

-- ---------- 1. 日程表 ----------
CREATE TABLE IF NOT EXISTS biz_oa_schedule (
  schedule_id    bigint       NOT NULL AUTO_INCREMENT COMMENT '日程ID',
  title          varchar(100) NOT NULL COMMENT '日程标题',
  schedule_type  varchar(10)  DEFAULT '1' COMMENT '日程类型(oa_schedule_type: 1会议 2拜访 3出差 4培训 5其他)',
  start_time     datetime     NOT NULL COMMENT '开始时间',
  end_time       datetime     DEFAULT NULL COMMENT '结束时间',
  all_day        char(1)      DEFAULT '0' COMMENT '是否全天(0否 1是)',
  location       varchar(200) DEFAULT NULL COMMENT '地点',
  participants   varchar(1000) DEFAULT NULL COMMENT '参与人',
  content        varchar(2000) DEFAULT NULL COMMENT '日程内容',
  reminder       varchar(10)  DEFAULT '0' COMMENT '提醒(0不提醒 5提前5分钟 15提前15分钟 30提前30分钟 60提前1小时 1440提前1天)',
  color          varchar(20)  DEFAULT '#409EFF' COMMENT '日历显示颜色',
  owner          varchar(64)  DEFAULT NULL COMMENT '所属人(创建人账号)',
  status         char(1)      DEFAULT '0' COMMENT '状态(0待办 1进行中 2已完成 3已取消)',
  del_flag       char(1)      DEFAULT '0' COMMENT '删除标志(0存在 2删除)',
  create_by      varchar(64)  DEFAULT '' COMMENT '创建者',
  create_time    datetime     DEFAULT NULL COMMENT '创建时间',
  update_by      varchar(64)  DEFAULT '' COMMENT '更新者',
  update_time    datetime     DEFAULT NULL COMMENT '更新时间',
  remark         varchar(500) DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (schedule_id),
  KEY idx_oa_schedule_owner (owner),
  KEY idx_oa_schedule_start (start_time)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='日程安排';

-- ---------- 2. 日程类型字典 ----------
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark)
SELECT '日程类型', 'oa_schedule_type', '0', 'admin', sysdate(), '协同办公日程类型'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'oa_schedule_type');

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time)
SELECT 1, '会议', '1', 'oa_schedule_type', '', 'primary', 'Y', '0', 'admin', sysdate()
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'oa_schedule_type' AND dict_value = '1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time)
SELECT 2, '客户拜访', '2', 'oa_schedule_type', '', 'success', 'N', '0', 'admin', sysdate()
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'oa_schedule_type' AND dict_value = '2');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time)
SELECT 3, '出差', '3', 'oa_schedule_type', '', 'warning', 'N', '0', 'admin', sysdate()
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'oa_schedule_type' AND dict_value = '3');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time)
SELECT 4, '培训', '4', 'oa_schedule_type', '', 'info', 'N', '0', 'admin', sysdate()
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'oa_schedule_type' AND dict_value = '4');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time)
SELECT 5, '其他', '5', 'oa_schedule_type', '', 'default', 'N', '0', 'admin', sysdate()
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'oa_schedule_type' AND dict_value = '5');

-- ---------- 3. 日程状态字典 ----------
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark)
SELECT '日程状态', 'oa_schedule_status', '0', 'admin', sysdate(), '协同办公日程状态'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type WHERE dict_type = 'oa_schedule_status');

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time)
SELECT 1, '待办', '0', 'oa_schedule_status', '', 'primary', 'Y', '0', 'admin', sysdate()
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'oa_schedule_status' AND dict_value = '0');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time)
SELECT 2, '进行中', '1', 'oa_schedule_status', '', 'warning', 'N', '0', 'admin', sysdate()
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'oa_schedule_status' AND dict_value = '1');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time)
SELECT 3, '已完成', '2', 'oa_schedule_status', '', 'success', 'N', '0', 'admin', sysdate()
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'oa_schedule_status' AND dict_value = '2');
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time)
SELECT 4, '已取消', '3', 'oa_schedule_status', '', 'danger', 'N', '0', 'admin', sysdate()
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'oa_schedule_status' AND dict_value = '3');

-- ---------- 4. 菜单与按钮权限 ----------
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064910, '日程日历', 9064000, 10, 'schedule', 'oa/schedule/index', NULL, 'OaSchedule', 1, 0, 'C', '0', '0', 'oa:schedule:list', 'date', 'admin', sysdate(), '日程日历安排菜单'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064910);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064911, '日程查询', 9064910, 1, '#', NULL, NULL, '', 1, 0, 'F', '0', '0', 'oa:schedule:query',  '#', 'admin', sysdate(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064911);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064912, '日程新增', 9064910, 2, '#', NULL, NULL, '', 1, 0, 'F', '0', '0', 'oa:schedule:add',    '#', 'admin', sysdate(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064912);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064913, '日程修改', 9064910, 3, '#', NULL, NULL, '', 1, 0, 'F', '0', '0', 'oa:schedule:edit',   '#', 'admin', sysdate(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064913);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064914, '日程删除', 9064910, 4, '#', NULL, NULL, '', 1, 0, 'F', '0', '0', 'oa:schedule:remove', '#', 'admin', sysdate(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064914);
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064915, '日程导出', 9064910, 5, '#', NULL, NULL, '', 1, 0, 'F', '0', '0', 'oa:schedule:export', '#', 'admin', sysdate(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 9064915);
