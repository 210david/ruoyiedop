-- ============================================================
-- 前台业务菜单全量授权（所有启用业务角色）
-- 范围：除「系统管理」外，所有启用(status='0')的顶级业务目录整棵子树
--   业务全景图 / 流程中心 / 协同办公 / 仓储管理 / 设备管理 / 销售管理 /
--   采购管理 / 质量管理 / 财务管理 / 人力资源管理 / 生产管控 / 消息中心 /
--   决策支持 / AI中心 / 系统集成
-- 排除：停用目录(项目管理/产品设计/安全生产管理/系统工具，status='1')、
--       测试角色(mms_none/dstest/edop_mcp_readonly)
-- 幂等：重复执行不产生重复记录
-- ============================================================

-- 1. 递归收集所有启用业务目录的子树菜单 ID
-- 2. 排除停用子菜单(status='1' 的菜单本身不可见，授权无害但一并排除更干净)
-- 3. 批量插入缺失的 sys_role_menu 记录
INSERT INTO sys_role_menu (role_id, menu_id)
WITH RECURSIVE
-- 所有启用状态的顶级业务目录（排除系统管理、系统工具）
biz_roots AS (
  SELECT menu_id FROM sys_menu
  WHERE parent_id = 0
    AND menu_type = 'M'
    AND status = '0'
    AND menu_name NOT IN ('系统管理', '系统工具')
),
-- 递归展开子树（含目录自身），跳过停用节点
subtree AS (
  SELECT m.menu_id, m.status
  FROM sys_menu m
  JOIN biz_roots r ON m.menu_id = r.menu_id
  UNION ALL
  SELECT c.menu_id, c.status
  FROM sys_menu c
  JOIN subtree p ON c.parent_id = p.menu_id
  WHERE c.status = '0'
)
-- 所有启用业务角色 × 子树全量菜单，插入缺失项
SELECT r.role_id, s.menu_id
FROM sys_role r
CROSS JOIN subtree s
WHERE r.status = '0' AND r.del_flag = '0'
  AND r.role_key NOT IN ('mms_none', 'dstest', 'edop_mcp_readonly')
  AND s.status = '0'
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu rm WHERE rm.role_id = r.role_id AND rm.menu_id = s.menu_id);
