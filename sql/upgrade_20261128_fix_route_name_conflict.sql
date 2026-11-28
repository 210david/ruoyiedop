-- ============================================================
-- 修复：菜单 path 跨目录同名导致前端路由 name 冲突
-- 机制：RuoYi 前端路由 name = route_name（空则取 path 首字母大写）。
--   不同目录下同名 path（如协同办公/常用工具 tool 与 生产管控/用具管理 tool）
--   生成同名路由，Vue Router 4 后注册者覆盖先注册者 → 先注册的菜单 404。
-- 修复：为所有参与同名冲突的菜单（C/M 类型、启用状态）设置唯一 route_name
--   格式：Path首字母大写_菜单ID，如 Tool_9070020
-- 幂等：重复执行结果一致
-- ============================================================

-- 1. 找出存在跨父级同名冲突的 path（C/M 类型、启用状态）
CREATE TEMPORARY TABLE tmp_conflict_paths AS
SELECT DISTINCT m1.path
FROM sys_menu m1
JOIN sys_menu m2
  ON m1.menu_id < m2.menu_id
 AND m1.path = m2.path
 AND m1.menu_type = m2.menu_type
 AND m1.menu_type IN ('C', 'M')
 AND m1.status = '0' AND m2.status = '0'
 AND m1.parent_id <> m2.parent_id;

-- 2. 为冲突菜单设置唯一 route_name（保留已有自定义 route_name 不动）
UPDATE sys_menu m
JOIN tmp_conflict_paths t ON m.path = t.path
SET m.route_name = CONCAT(UPPER(LEFT(m.path, 1)), SUBSTRING(m.path, 2), '_', m.menu_id)
WHERE m.menu_type IN ('C', 'M')
  AND m.status = '0'
  AND (m.route_name IS NULL OR m.route_name = '');

DROP TEMPORARY TABLE tmp_conflict_paths;
