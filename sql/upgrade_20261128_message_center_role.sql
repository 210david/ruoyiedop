-- ============================================================
-- 修复：消息中心菜单未分配给全部角色，导致普通用户点击顶部铃铛 404
-- 将「消息中心」(menu_id=905404) 及其按钮权限补分配给所有启用业务角色
-- 测试/特殊账号角色（mms_none、dstest、edop_mcp_readonly）不分配
-- 幂等：重复执行不产生重复记录
-- ============================================================

-- 1. 所有启用且未分配消息中心的业务角色 → 分配消息中心目录(905404)
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT r.role_id, 905404
FROM sys_role r
WHERE r.status = '0' AND r.del_flag = '0'
  AND r.role_key NOT IN ('mms_none', 'dstest', 'edop_mcp_readonly')
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu rm WHERE rm.role_id = r.role_id AND rm.menu_id = 905404);

-- 2. 同步分配「消息查询」按钮权限(905405，消息中心的直接子节点)
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT r.role_id, 905405
FROM sys_role r
WHERE r.status = '0' AND r.del_flag = '0'
  AND r.role_key NOT IN ('mms_none', 'dstest', 'edop_mcp_readonly')
  AND EXISTS (SELECT 1 FROM sys_role_menu rm WHERE rm.role_id = r.role_id AND rm.menu_id = 905404)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu rm WHERE rm.role_id = r.role_id AND rm.menu_id = 905405);
