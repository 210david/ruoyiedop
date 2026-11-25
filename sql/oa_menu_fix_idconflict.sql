-- =============================================================================
-- OA 菜单 ID 冲突修正：9064600（流程台账）/9064701-9064705（统计分析）已被占用
-- 图书管理 → 9064850 段；会议管理 → 9064860 段；通知公告 9064500 段无冲突保留
-- =============================================================================

-- 1. 清理我方误插入的图书按钮（错挂在 9064600 流程台账下）
DELETE FROM sys_menu WHERE menu_id BETWEEN 9064601 AND 9064606
  AND perms LIKE 'oa:book:%';

-- 2. 清理我方的会议 C 菜单（9064700）与会议导入按钮（9064706），迁移重建
DELETE FROM sys_menu WHERE menu_id = 9064700 AND perms = 'oa:meeting:list';
DELETE FROM sys_menu WHERE menu_id = 9064706 AND perms = 'oa:meeting:import';

-- 3. 图书管理（9064850 段）
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 9064850, '图书管理', 9064000, 6, 'book', 'oa/book/index', 'OaBook', 1, 0, 'C', '0', '0', 'oa:book:list', 'reading', 'admin', NOW(), '协同办公-图书管理'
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

-- 4. 会议管理（9064860 段）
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

-- 5. 复核：协同办公完整子树
SELECT menu_id, menu_name, order_num, path, component, perms
  FROM sys_menu WHERE parent_id = 9064000 ORDER BY order_num;
