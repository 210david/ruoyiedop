-- =============================================
-- 决策支持>统计分析>生产管控 下新增「委外统计分析」菜单（对齐合同：统计分析-委外统计分析）
-- 内容：
--   1) 生产管控(9063058)下新增 C 菜单「委外统计分析」，path=outsourceStats，组件 mms/outsource/dashboard
--   2) 权限标识沿用 mms:dashboard:list（与生产统计分析一致，后端接口同权限）
--   3) 给所有拥有 生产统计分析(5001) 的角色同步授权，保证可见角色一致
-- 幂等：按 parent_id+path 判重，可重复执行
-- =============================================

SET @mmsStatsId = (SELECT menu_id FROM sys_menu WHERE menu_id = 9063058 AND menu_type = 'M' LIMIT 1);

INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, route_name,
    is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT '委外统计分析', @mmsStatsId, 28, 'outsourceStats', 'mms/outsource/dashboard', '',
    1, 0, 'C', '0', '0', 'mms:dashboard:list', 'shopping', 'admin', sysdate()
FROM DUAL WHERE @mmsStatsId IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM sys_menu WHERE path = 'outsourceStats' AND parent_id = @mmsStatsId AND menu_type = 'C');
SET @osStatsId = (SELECT menu_id FROM sys_menu WHERE path = 'outsourceStats' AND parent_id = @mmsStatsId AND menu_type = 'C' LIMIT 1);

-- 授权：与生产统计分析(5001)可见角色保持一致
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT DISTINCT rm.role_id, @osStatsId
FROM sys_role_menu rm
WHERE rm.menu_id = 5001 AND @osStatsId IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu t WHERE t.role_id = rm.role_id AND t.menu_id = @osStatsId);

-- 校验
SELECT menu_id, menu_name, parent_id, order_num, path, component, perms, visible
FROM sys_menu
WHERE parent_id = 9063058 AND visible = '0'
ORDER BY order_num;
