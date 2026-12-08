-- ============================================================
-- 2026-12-08  决策支持菜单去重（修复：升级后出现两个「决策支持」+ 看板 404）
-- 原理：sys_menu 中存在两棵「决策支持」顶级目录树（path=bi 完整树 / path=/bi 残缺树），
--       两棵树生成同名路由互相冲突，看板路由被挤掉导致 404。
-- 策略：自动保留子孙节点最多的一棵（完整树），删除其余重复树及其角色关联。
--       幂等：无重复时执行零删除、零报错。
-- 适用：MySQL 8.0+（递归 CTE）
-- ============================================================

-- ---------- 1. 收集重复树（保留子树节点最多的一棵，其余整树待删） ----------
DROP TABLE IF EXISTS tmp_bi_del_ids;
CREATE TABLE tmp_bi_del_ids AS
WITH RECURSIVE
roots AS (
    SELECT menu_id, menu_name, path
    FROM sys_menu
    WHERE menu_name = '决策支持' AND parent_id = 0 AND menu_type = 'M'
),
root_cnt AS (
    SELECT r.menu_id, r.path,
           (WITH RECURSIVE t AS (
                SELECT menu_id FROM sys_menu WHERE menu_id = r.menu_id
                UNION ALL
                SELECT m.menu_id FROM sys_menu m JOIN t ON m.parent_id = t.menu_id
            ) SELECT COUNT(*) FROM t) AS node_cnt
    FROM roots r
),
keep AS (
    SELECT menu_id FROM root_cnt
    ORDER BY node_cnt DESC, menu_id ASC
    LIMIT 1
),
del AS (
    SELECT menu_id FROM roots WHERE menu_id NOT IN (SELECT menu_id FROM keep)
    UNION ALL
    SELECT m.menu_id FROM sys_menu m JOIN del ON m.parent_id = del.menu_id
)
SELECT menu_id FROM del;

-- ---------- 2. 展示将删除的菜单（人工核对用） ----------
SELECT d.menu_id, m.menu_name, m.path, m.menu_type
FROM tmp_bi_del_ids d JOIN sys_menu m ON m.menu_id = d.menu_id
ORDER BY d.menu_id;

-- ---------- 3. 清理角色-菜单关联 ----------
DELETE rm FROM sys_role_menu rm
JOIN tmp_bi_del_ids d ON rm.menu_id = d.menu_id;

-- ---------- 4. 删除重复菜单节点 ----------
DELETE m FROM sys_menu m
JOIN tmp_bi_del_ids d ON m.menu_id = d.menu_id;

-- ---------- 5. 清理临时表 ----------
DROP TABLE IF EXISTS tmp_bi_del_ids;

-- ---------- 6. 验证：应只剩一棵「决策支持」，且看板子菜单完整 ----------
SELECT menu_id, menu_name, path,
       (SELECT COUNT(*) FROM sys_menu c WHERE c.parent_id = m.menu_id) AS direct_children
FROM sys_menu m
WHERE menu_name = '决策支持' AND parent_id = 0;
