-- =====================================================================
-- 修复: 隐藏空目录路由冲突导致「采购合同管理/销售合同管理」页面空白
-- 日期: 2026-12-07
-- 适用库: 生产库(菜单结构与 RuoYi 种子库同源)
--
-- 根因:
--   4427「合同和订单管理」(M 目录, path=contract, component=NULL, 无子菜单,
--   visible='1' 隐藏) 与 4428「采购合同管理」(C, path=contract,
--   component=pms/contract/index) 同级同 path 冲突。
--   getRouters 构建路由时 4427 的空目录路由在前, 抢占 /pms/contract,
--   点击菜单命中无组件路由 → 页面空白, 页签标题显示"合同和订单管理"。
--   4005「合同订单」与 4090「销售合同管理」存在同样冲突 (/mk/contract)。
--
-- 修复: 停用这两个隐藏空目录(无子菜单, 停用不影响任何正常菜单)。
--   RuoYi 菜单查询仅取 status='0', 停用后空路由不再生成。
-- 幂等: 可重复执行。
-- =====================================================================

-- 1) 停用冲突的隐藏空目录 (仅当其确实无在用子菜单时生效, 防御性条件)
UPDATE sys_menu d
   SET d.status = '1'
 WHERE d.menu_id IN (4005, 4427)
   AND d.menu_type = 'M'
   AND d.visible = '1'
   AND NOT EXISTS (SELECT 1 FROM
        (SELECT menu_id FROM sys_menu WHERE parent_id IN (4005, 4427) AND status = '0') k);

-- 2) 确认采购/销售合同菜单本身正常在用 (应为 status='0', visible='0')
UPDATE sys_menu SET status = '0', visible = '0'
 WHERE menu_id IN (4090, 4428) AND menu_type = 'C';

-- 3) 验证 (应查不到 4005/4427, 且 4090/4428 status='0')
SELECT menu_id, menu_name, path, component, menu_type, status, visible
  FROM sys_menu WHERE menu_id IN (4005, 4427, 4090, 4428);
