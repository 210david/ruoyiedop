-- =====================================================================
-- 修复：项目管理模块按钮权限大面积缺失，导致非管理员看不到数据/提示无权限
--
-- 现象：普通用户打开 项目回款 / 工时填报 / 里程碑管理 / WBS任务分解 /
--       项目团队 / 变更管理 / 开票管理 / 项目采购台账 等页面，
--       提示"当前操作没有权限"或数据为空；仅 admin（超级管理员）正常。
-- 原因：后端各 Controller 的 @PreAuthorize 要求的 52 个 pjm:* 权限中，
--       有 29 个在 sys_menu 中没有任何按钮记录（如 pjm:payment:* 全部、
--       pjm:worklog:* 全部、pjm:milestone:* 全部、pjm:risk:* 全部、
--       pjm:task:list/query、pjm:member:list/query/edit、
--       pjm:change:list、pjm:invoice:list、pjm:pms:list、
--       pjm:project:close 等）。权限标识不存在 ⇒ 除 admin 外任何角色
--       都无法被授予 ⇒ 相关接口全部 403。
--       2026-12-07 已通过系统管理接口补建 29 个按钮权限菜单；
--       本脚本用于 DB 侧兜底校验 + 把新按钮批量授权给对应角色。
-- 说明：脚本幂等（NOT EXISTS 防重），已有记录会自动跳过。
-- 生效：执行后相关人员需退出并重新登录（权限在登录时加载缓存）。
-- =====================================================================

-- ---------------------------------------------
-- 1. 兜底校验：缺失的按钮权限（正常情况下应为 0 行）
-- ---------------------------------------------

-- 1.1 项目立项(906203)：项目结项
INSERT INTO `sys_menu` (`menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT '项目结项', 906203, 11, '', NULL, NULL, 1, 0, 'F', '0', '0', 'pjm:project:close', '#', 'admin', NOW(), '补建按钮权限（后端接口必需）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'pjm:project:close');

-- 1.2 WBS任务分解(906214)：WBS任务查询/详情
INSERT INTO `sys_menu` (`menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 'WBS任务查询', 906214, 1, '', NULL, NULL, 1, 0, 'F', '0', '0', 'pjm:task:list', '#', 'admin', NOW(), '补建按钮权限（后端接口必需）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'pjm:task:list');
INSERT INTO `sys_menu` (`menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT 'WBS任务详情', 906214, 2, '', NULL, NULL, 1, 0, 'F', '0', '0', 'pjm:task:query', '#', 'admin', NOW(), '补建按钮权限（后端接口必需）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'pjm:task:query');

-- 1.3 项目团队(906215)：成员列表查询/详情/修改
INSERT INTO `sys_menu` (`menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT '成员列表查询', 906215, 1, '', NULL, NULL, 1, 0, 'F', '0', '0', 'pjm:member:list', '#', 'admin', NOW(), '补建按钮权限（后端接口必需）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'pjm:member:list');
INSERT INTO `sys_menu` (`menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT '成员详情', 906215, 2, '', NULL, NULL, 1, 0, 'F', '0', '0', 'pjm:member:query', '#', 'admin', NOW(), '补建按钮权限（后端接口必需）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'pjm:member:query');
INSERT INTO `sys_menu` (`menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT '成员修改', 906215, 3, '', NULL, NULL, 1, 0, 'F', '0', '0', 'pjm:member:edit', '#', 'admin', NOW(), '补建按钮权限（后端接口必需）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'pjm:member:edit');

-- 1.4 变更管理(906223)：变更列表查询
INSERT INTO `sys_menu` (`menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT '变更列表查询', 906223, 6, '', NULL, NULL, 1, 0, 'F', '0', '0', 'pjm:change:list', '#', 'admin', NOW(), '补建按钮权限（后端接口必需）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'pjm:change:list');

-- 1.5 项目采购台账(906229)：采购台账查询
INSERT INTO `sys_menu` (`menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT '采购台账查询', 906229, 1, '', NULL, NULL, 1, 0, 'F', '0', '0', 'pjm:pms:list', '#', 'admin', NOW(), '补建按钮权限（后端接口必需）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'pjm:pms:list');

-- 1.6 项目看板(906230)：风险查询/详情/新增/修改/删除
INSERT INTO `sys_menu` (`menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT '风险查询', 906230, 1, '', NULL, NULL, 1, 0, 'F', '0', '0', 'pjm:risk:list', '#', 'admin', NOW(), '补建按钮权限（后端接口必需）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'pjm:risk:list');
INSERT INTO `sys_menu` (`menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT '风险详情', 906230, 2, '', NULL, NULL, 1, 0, 'F', '0', '0', 'pjm:risk:query', '#', 'admin', NOW(), '补建按钮权限（后端接口必需）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'pjm:risk:query');
INSERT INTO `sys_menu` (`menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT '风险新增', 906230, 3, '', NULL, NULL, 1, 0, 'F', '0', '0', 'pjm:risk:add', '#', 'admin', NOW(), '补建按钮权限（后端接口必需）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'pjm:risk:add');
INSERT INTO `sys_menu` (`menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT '风险修改', 906230, 4, '', NULL, NULL, 1, 0, 'F', '0', '0', 'pjm:risk:edit', '#', 'admin', NOW(), '补建按钮权限（后端接口必需）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'pjm:risk:edit');
INSERT INTO `sys_menu` (`menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT '风险删除', 906230, 5, '', NULL, NULL, 1, 0, 'F', '0', '0', 'pjm:risk:remove', '#', 'admin', NOW(), '补建按钮权限（后端接口必需）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'pjm:risk:remove');

-- 1.7 里程碑管理(906601)：查询/详情/新增/修改/删除
INSERT INTO `sys_menu` (`menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT '里程碑查询', 906601, 1, '', NULL, NULL, 1, 0, 'F', '0', '0', 'pjm:milestone:list', '#', 'admin', NOW(), '补建按钮权限（后端接口必需）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'pjm:milestone:list');
INSERT INTO `sys_menu` (`menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT '里程碑详情', 906601, 2, '', NULL, NULL, 1, 0, 'F', '0', '0', 'pjm:milestone:query', '#', 'admin', NOW(), '补建按钮权限（后端接口必需）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'pjm:milestone:query');
INSERT INTO `sys_menu` (`menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT '里程碑新增', 906601, 3, '', NULL, NULL, 1, 0, 'F', '0', '0', 'pjm:milestone:add', '#', 'admin', NOW(), '补建按钮权限（后端接口必需）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'pjm:milestone:add');
INSERT INTO `sys_menu` (`menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT '里程碑修改', 906601, 4, '', NULL, NULL, 1, 0, 'F', '0', '0', 'pjm:milestone:edit', '#', 'admin', NOW(), '补建按钮权限（后端接口必需）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'pjm:milestone:edit');
INSERT INTO `sys_menu` (`menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT '里程碑删除', 906601, 5, '', NULL, NULL, 1, 0, 'F', '0', '0', 'pjm:milestone:remove', '#', 'admin', NOW(), '补建按钮权限（后端接口必需）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'pjm:milestone:remove');

-- 1.8 项目回款(906602)：查询/详情/新增/修改/删除
INSERT INTO `sys_menu` (`menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT '回款查询', 906602, 1, '', NULL, NULL, 1, 0, 'F', '0', '0', 'pjm:payment:list', '#', 'admin', NOW(), '补建按钮权限（后端接口必需）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'pjm:payment:list');
INSERT INTO `sys_menu` (`menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT '回款详情', 906602, 2, '', NULL, NULL, 1, 0, 'F', '0', '0', 'pjm:payment:query', '#', 'admin', NOW(), '补建按钮权限（后端接口必需）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'pjm:payment:query');
INSERT INTO `sys_menu` (`menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT '回款新增', 906602, 3, '', NULL, NULL, 1, 0, 'F', '0', '0', 'pjm:payment:add', '#', 'admin', NOW(), '补建按钮权限（后端接口必需）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'pjm:payment:add');
INSERT INTO `sys_menu` (`menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT '回款修改', 906602, 4, '', NULL, NULL, 1, 0, 'F', '0', '0', 'pjm:payment:edit', '#', 'admin', NOW(), '补建按钮权限（后端接口必需）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'pjm:payment:edit');
INSERT INTO `sys_menu` (`menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT '回款删除', 906602, 5, '', NULL, NULL, 1, 0, 'F', '0', '0', 'pjm:payment:remove', '#', 'admin', NOW(), '补建按钮权限（后端接口必需）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'pjm:payment:remove');

-- 1.9 工时填报(906604)：查询/详情/新增/修改/删除
INSERT INTO `sys_menu` (`menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT '工时查询', 906604, 1, '', NULL, NULL, 1, 0, 'F', '0', '0', 'pjm:worklog:list', '#', 'admin', NOW(), '补建按钮权限（后端接口必需）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'pjm:worklog:list');
INSERT INTO `sys_menu` (`menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT '工时详情', 906604, 2, '', NULL, NULL, 1, 0, 'F', '0', '0', 'pjm:worklog:query', '#', 'admin', NOW(), '补建按钮权限（后端接口必需）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'pjm:worklog:query');
INSERT INTO `sys_menu` (`menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT '工时新增', 906604, 3, '', NULL, NULL, 1, 0, 'F', '0', '0', 'pjm:worklog:add', '#', 'admin', NOW(), '补建按钮权限（后端接口必需）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'pjm:worklog:add');
INSERT INTO `sys_menu` (`menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT '工时修改', 906604, 4, '', NULL, NULL, 1, 0, 'F', '0', '0', 'pjm:worklog:edit', '#', 'admin', NOW(), '补建按钮权限（后端接口必需）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'pjm:worklog:edit');
INSERT INTO `sys_menu` (`menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT '工时删除', 906604, 5, '', NULL, NULL, 1, 0, 'F', '0', '0', 'pjm:worklog:remove', '#', 'admin', NOW(), '补建按钮权限（后端接口必需）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'pjm:worklog:remove');

-- 1.10 开票管理(906605)：开票列表查询
INSERT INTO `sys_menu` (`menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `remark`)
SELECT '开票列表查询', 906605, 7, '', NULL, NULL, 1, 0, 'F', '0', '0', 'pjm:invoice:list', '#', 'admin', NOW(), '补建按钮权限（后端接口必需）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms = 'pjm:invoice:list');

-- ---------------------------------------------
-- 2. 批量授权：把各按钮权限授予所有已分配其父菜单的角色
--    （已能看到该页面的角色，自动获得对应按钮权限）
-- ---------------------------------------------
INSERT INTO `sys_role_menu` (`role_id`, `menu_id`)
SELECT rm.role_id, b.menu_id
FROM sys_role_menu rm
JOIN sys_menu b
  ON b.parent_id IN (906203, 906214, 906215, 906223, 906229, 906230, 906601, 906602, 906604, 906605)
 AND b.menu_type = 'F'
 AND b.perms LIKE 'pjm:%'
WHERE rm.menu_id = b.parent_id
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu t WHERE t.role_id = rm.role_id AND t.menu_id = b.menu_id);

-- ---------------------------------------------
-- 3. 验证
-- ---------------------------------------------
-- 3.1 后端必需权限是否齐备（期望：无缺失记录）
SELECT perms FROM sys_menu WHERE perms LIKE 'pjm:%' AND menu_type = 'F' ORDER BY perms;

-- 3.2 各角色已获得的回款按钮权限
SELECT rm.role_id, r.role_name, m.menu_name, m.perms
FROM sys_role_menu rm
JOIN sys_menu m ON m.menu_id = rm.menu_id
LEFT JOIN sys_role r ON r.role_id = rm.role_id
WHERE m.perms LIKE 'pjm:payment:%';
