-- ============================================================
-- 系统管理菜单重组 + 系统启用引导/首页配置/系统授权/数据回收站 同步
-- 依照 YDDF（ruoyi_yddf）菜单结构，将系统管理扁平菜单重新分组：
--   系统管理
--   ├── 组织用户管理（部门/用户/岗位/角色）
--   ├── 系统设置（字典/菜单/参数/上传路径/开放接口/接口文档/引导/首页配置/系统授权/回收站）
--   ├── 通知公告
--   ├── 流程管理（子菜单排序对齐 YDDF）
--   ├── 日志管理（操作日志/登录日志/连接器授权）
--   ├── 系统监控
--   ├── 定时任务
--   └── 模块开关
-- 幂等脚本：重复执行无副作用。2026-12-02
-- ============================================================

-- 1. 用户引导完成记录表
CREATE TABLE IF NOT EXISTS sys_user_guide_done (
  user_id bigint NOT NULL COMMENT '用户ID',
  done_time datetime DEFAULT NULL COMMENT '完成时间',
  PRIMARY KEY (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='用户引导完成记录';

-- 2. 系统参数
INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)
SELECT t.* FROM (
  SELECT '系统启用引导开关' AS a, 'sys.setup.guide.enabled' AS b, 'true' AS c, 'Y' AS d, 'admin' AS e, NOW() AS f, '自动引导总开关：true=启用 false=关闭（对管理员和普通用户同时生效）' AS g
  UNION ALL SELECT '系统启用引导完成标记', 'sys.setup.guide.done', 'false', 'Y', 'admin', NOW(), '管理员系统引导完成标记：true=已完成'
  UNION ALL SELECT '首页配置-系统名称', 'sys.home.systemName', '', 'Y', 'admin', NOW(), '侧边栏标题及浏览器标签页名称，留空使用默认标题'
  UNION ALL SELECT '首页配置-系统Logo', 'sys.home.logo', '', 'Y', 'admin', NOW(), '侧边栏Logo图片URL，留空使用默认Logo'
) t
WHERE NOT EXISTS (SELECT 1 FROM sys_config c WHERE c.config_key = t.b);

-- 3. 分组目录（沿用 YDDF 菜单ID）
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649063, '组织用户管理', 1, 1, 'org-user', NULL, NULL, NULL, 1, 0, 'M', 0, 0, '', 'peoples', 'admin', NOW(), '组织与用户权限管理目录'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649063);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649064, '系统设置', 1, 2, 'sys-config', NULL, NULL, NULL, 1, 0, 'M', 0, 0, '', 'system', 'admin', NOW(), '系统基础配置目录'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649064);

-- 4. 菜单归组
UPDATE sys_menu SET parent_id = 90649063, order_num = 1 WHERE menu_id = 103;
UPDATE sys_menu SET parent_id = 90649063, order_num = 2 WHERE menu_id = 100;
UPDATE sys_menu SET parent_id = 90649063, order_num = 3 WHERE menu_id = 104;
UPDATE sys_menu SET parent_id = 90649063, order_num = 4 WHERE menu_id = 101;
UPDATE sys_menu SET parent_id = 90649064, order_num = 1 WHERE menu_id = 105;
UPDATE sys_menu SET parent_id = 90649064, order_num = 2 WHERE menu_id = 102;
UPDATE sys_menu SET parent_id = 90649064, order_num = 3 WHERE menu_id = 106;
UPDATE sys_menu SET parent_id = 90649064, order_num = 4 WHERE menu_id = 905883;
UPDATE sys_menu SET parent_id = 90649064, order_num = 5 WHERE menu_id = 119;
UPDATE sys_menu SET parent_id = 90649064, order_num = 6 WHERE menu_id = 118;
UPDATE sys_menu SET parent_id = 90649064, order_num = 7 WHERE menu_id = 120;
UPDATE sys_menu SET parent_id = 108, order_num = 3 WHERE parent_id = 1 AND menu_type = 'C' AND path = 'connectorGrant';

-- 5. 一级菜单排序对齐 YDDF
UPDATE sys_menu SET order_num = 8 WHERE menu_id = 107;
UPDATE sys_menu SET order_num = 9 WHERE menu_id = 108;
UPDATE sys_menu SET order_num = 15 WHERE menu_id = 2;
UPDATE sys_menu SET order_num = 16 WHERE menu_id = 110;
UPDATE sys_menu SET order_num = 17 WHERE menu_id = 906200;

-- 6. 流程管理子菜单排序对齐 YDDF
UPDATE sys_menu SET order_num = 1 WHERE parent_id = 905829 AND path = 'model';
UPDATE sys_menu SET order_num = 2 WHERE parent_id = 905829 AND path = 'definition';
UPDATE sys_menu SET order_num = 3 WHERE parent_id = 905829 AND path = 'form';
UPDATE sys_menu SET order_num = 3 WHERE parent_id = 905829 AND path = 'monitor';
UPDATE sys_menu SET order_num = 4 WHERE parent_id = 905829 AND path = 'category';
UPDATE sys_menu SET order_num = 6 WHERE parent_id = 905829 AND path = 'urgency';
UPDATE sys_menu SET order_num = 6 WHERE parent_id = 905829 AND path = 'ledgerConfig';
UPDATE sys_menu SET order_num = 7 WHERE parent_id = 905829 AND path = 'aigen';

-- 7. 四个新功能菜单（系统启用引导/首页配置/系统授权/数据回收站）
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649065, '系统启用引导', 90649064, 8, 'setupGuide', 'system/setupGuide/index', '', '', 1, 0, 'C', 0, 0, 'system:setupGuide:query', 'checkbox', 'admin', NOW(), '系统启用向导：管理员配置/普通用户使用引导，含开关与重置'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649065);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649066, '引导完成标记', 90649065, 1, '', '', '', '', 1, 0, 'F', 0, 0, 'system:setupGuide:complete', '#', 'admin', NOW(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649066);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649067, '引导设置', 90649065, 2, '', '', '', '', 1, 0, 'F', 0, 0, 'system:setupGuide:setting', '#', 'admin', NOW(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649067);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649068, '引导重置', 90649065, 3, '', '', '', '', 1, 0, 'F', 0, 0, 'system:setupGuide:reset', '#', 'admin', NOW(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649068);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649069, '首页配置', 90649064, 8, 'homeConfig', 'system/homeConfig/index', NULL, NULL, 1, 0, 'C', 0, 0, 'system:config:query', 'color', 'admin', NOW(), '系统名称与Logo配置'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649069);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649071, '系统授权', 90649064, 9, 'license', 'system/license/index', '', '', 1, 0, 'C', 0, 0, 'system:license:query', 'validCode', 'admin', NOW(), '系统授权信息与License导入（仅展示不硬控）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649071);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649072, '授权导入', 90649071, 1, '', '', '', '', 1, 0, 'F', 0, 0, 'system:license:import', '#', 'admin', NOW(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649072);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649073, '数据回收站', 90649064, 10, 'recycleBin', 'system/recycleBin/index', NULL, NULL, 1, 0, 'C', 0, 0, 'system:recycleBin:list', 'recycle', 'admin', NOW(), '汇总软删除业务数据，支持恢复与彻底删除'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649073);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649074, '回收站数据详情', 90649073, 1, '', NULL, NULL, '', 1, 0, 'F', 0, 0, 'system:recycleBin:query', '#', 'admin', NOW(), '查看回收站记录详情'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649074);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649075, '回收站数据恢复', 90649073, 2, '', NULL, NULL, '', 1, 0, 'F', 0, 0, 'system:recycleBin:restore', '#', 'admin', NOW(), '恢复软删除数据'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649075);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649076, '回收站数据彻底删除', 90649073, 3, '', NULL, NULL, '', 1, 0, 'F', 0, 0, 'system:recycleBin:purge', '#', 'admin', NOW(), '物理删除回收站数据（不可恢复）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649076);

-- 8. 角色授权：凡是拥有系统管理范围内任一菜单的角色，授予新目录与四个新功能菜单
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT DISTINCT r.role_id, m.mid
FROM sys_role r
JOIN (
  SELECT 90649063 AS mid UNION ALL SELECT 90649064 UNION ALL SELECT 90649069
  UNION ALL SELECT 90649071 UNION ALL SELECT 90649072
  UNION ALL SELECT 90649073 UNION ALL SELECT 90649074 UNION ALL SELECT 90649075 UNION ALL SELECT 90649076
) m
WHERE EXISTS (
  SELECT 1 FROM sys_role_menu rm JOIN sys_menu sm ON sm.menu_id = rm.menu_id
  WHERE rm.role_id = r.role_id
    AND (sm.menu_id = 1 OR sm.parent_id IN (1, 90649063, 90649064, 905829, 108, 2))
)
AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = r.role_id AND x.menu_id = m.mid);

-- ============================================================
-- YLSP 补齐缺失流程菜单（流程定义/流程监控/AI流程生成/表单规则配置按钮）
-- 依照 YDDF 流程管理子菜单结构，菜单ID使用 YLSP 独立分配段。2026-12-02
-- ============================================================

-- 流程定义
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649100, '流程定义', 905829, 2, 'definition', 'flowable/definition/index', '', '', 1, 0, 'C', 0, 0, 'flowable:definition:list', 'component', 'admin', NOW(), '流程定义管理菜单'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649100);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649101, '定义查询', 90649100, 1, '', '', '', '', 1, 0, 'F', 0, 0, 'flowable:definition:query', '#', 'admin', NOW(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649101);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649102, '定义挂起激活', 90649100, 2, '', '', '', '', 1, 0, 'F', 0, 0, 'flowable:definition:state', '#', 'admin', NOW(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649102);

-- 流程监控
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649103, '流程监控', 905829, 3, 'monitor', 'flowable/monitor/index', '', '', 1, 0, 'C', 0, 0, 'flowable:monitor:list', 'monitor', 'admin', NOW(), '流程监控管理菜单'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649103);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649104, '监控查询', 90649103, 1, '', '', '', '', 1, 0, 'F', 0, 0, 'flowable:monitor:query', '#', 'admin', NOW(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649104);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649105, '流程干预', 90649103, 2, '', '', '', '', 1, 0, 'F', 0, 0, 'flowable:monitor:intervene', '#', 'admin', NOW(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649105);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649106, '流程结束', 90649103, 3, '', '', '', '', 1, 0, 'F', 0, 0, 'flowable:monitor:end', '#', 'admin', NOW(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649106);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649107, '流程删除', 90649103, 4, '', '', '', '', 1, 0, 'F', 0, 0, 'flowable:monitor:remove', '#', 'admin', NOW(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649107);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649108, '流程重新发起', 90649103, 5, '', '', '', '', 1, 0, 'F', 0, 0, 'flowable:monitor:restart', '#', 'admin', NOW(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649108);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649109, '流程复活', 90649103, 6, '', '', '', '', 1, 0, 'F', 0, 0, 'flowable:monitor:revive', '#', 'admin', NOW(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649109);

-- AI流程生成
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649110, 'AI流程生成', 905829, 7, 'aigen', 'flowable/aigen/index', '', '', 1, 0, 'C', 0, 0, 'flowable:aigen:list', 'magic-stick', 'admin', NOW(), 'AI流程生成菜单'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649110);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649111, '任务查询', 90649110, 1, '', '', '', '', 1, 0, 'F', 0, 0, 'flowable:aigen:query', '#', 'admin', NOW(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649111);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649112, '方案解析', 90649110, 2, '', '', '', '', 1, 0, 'F', 0, 0, 'flowable:aigen:analyze', '#', 'admin', NOW(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649112);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649113, '生成草稿', 90649110, 3, '', '', '', '', 1, 0, 'F', 0, 0, 'flowable:aigen:generate', '#', 'admin', NOW(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649113);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649114, '任务删除', 90649110, 4, '', '', '', '', 1, 0, 'F', 0, 0, 'flowable:aigen:remove', '#', 'admin', NOW(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649114);

-- 表单管理-规则配置按钮
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649115, '规则配置', 905839, 6, '', '', '', '', 1, 0, 'F', 0, 0, 'flowable:form:rule', '#', 'admin', NOW(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649115);

-- 角色授权：拥有流程模型的角色授予新菜单
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT DISTINCT r.role_id, m.mid
FROM sys_role r
JOIN (
  SELECT 90649100 AS mid UNION ALL SELECT 90649101 UNION ALL SELECT 90649102
  UNION ALL SELECT 90649103 UNION ALL SELECT 90649104 UNION ALL SELECT 90649105
  UNION ALL SELECT 90649106 UNION ALL SELECT 90649107 UNION ALL SELECT 90649108
  UNION ALL SELECT 90649109 UNION ALL SELECT 90649110 UNION ALL SELECT 90649111
  UNION ALL SELECT 90649112 UNION ALL SELECT 90649113 UNION ALL SELECT 90649114
  UNION ALL SELECT 90649115
) m
WHERE EXISTS (SELECT 1 FROM sys_role_menu rm WHERE rm.role_id = r.role_id AND rm.menu_id = 905830)
AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = r.role_id AND x.menu_id = m.mid);

-- ============================================================
-- YLSP 补齐缺失的紧急程度管理菜单（代码已存在，仅缺菜单）2026-12-02
-- ============================================================

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649116, '紧急程度管理', 905829, 6, 'urgency', 'flowable/urgency/index', '', '', 1, 0, 'C', 0, 0, 'flowable:urgency:list', 'star', 'admin', NOW(), '流程紧急程度管理菜单'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649116);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649117, '紧急程度查询', 90649116, 1, '', '', '', '', 1, 0, 'F', 0, 0, 'flowable:urgency:query', '#', 'admin', NOW(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649117);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649118, '紧急程度新增', 90649116, 2, '', '', '', '', 1, 0, 'F', 0, 0, 'flowable:urgency:add', '#', 'admin', NOW(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649118);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649119, '紧急程度修改', 90649116, 3, '', '', '', '', 1, 0, 'F', 0, 0, 'flowable:urgency:edit', '#', 'admin', NOW(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649119);

INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 90649120, '紧急程度删除', 90649116, 4, '', '', '', '', 1, 0, 'F', 0, 0, 'flowable:urgency:remove', '#', 'admin', NOW(), ''
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 90649120);

INSERT INTO sys_role_menu (role_id, menu_id)
SELECT DISTINCT r.role_id, m.mid
FROM sys_role r
JOIN (SELECT 90649116 AS mid UNION ALL SELECT 90649117 UNION ALL SELECT 90649118 UNION ALL SELECT 90649119 UNION ALL SELECT 90649120) m
WHERE EXISTS (SELECT 1 FROM sys_role_menu rm WHERE rm.role_id = r.role_id AND rm.menu_id = 905830)
AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = r.role_id AND x.menu_id = m.mid);
