-- ============================================================
-- EDOP YLSP 数据库增量升级脚本  2026-12-08
-- 唯一入口：本文件（幂等，可重复执行）
-- 前置：upgrade_20261207_all.sql 已执行（2026-12-07 生产基线）
-- 目标库：edop_ylsp
-- 章节：
--   [92.10] 决策支持菜单去重：修复升级后双「决策支持」顶级目录
--           与看板 404（两棵树同名路由冲突），保留完整树，标准树
--           对齐修正，重复树角色授权迁移后删除
--   [92.11] 仓库管理个人物品仓库：入库/出库类型字典 + 个人物品
--           仓库/仓区01/仓位01 三级结构（WH06）
--   [98]    sys_db_version 版本登记
--   [99]    升级后自检（7 项只读 PASS/FAIL）
-- 注意：升级后重启后端；用户退出重新登录（菜单/权限登录时加载）
-- ============================================================

SELECT 'SCRIPT_VERSION 20261208_YLSP_R1' AS script_version;

-- =====================================================================
-- [92.10] 决策支持菜单去重（2026-12-08）
-- 自动保留子树最完整的「决策支持」目录，删除重复树及其角色关联；
-- 重复树的角色授权先迁移到保留树同 perms / 同 path 节点（只增不减）；
-- 最后以标准树（固定 menu_id）UPSERT 对齐，修正保留树缺失/差异。
-- 幂等：无重复时零删除、零报错。
-- =====================================================================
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
SELECT d.menu_id, m.path, m.menu_type
FROM tmp_bi_del_ids d JOIN sys_menu m ON m.menu_id = d.menu_id
ORDER BY d.menu_id;

-- ---- 重复树角色授权迁移到保留树（perms 相同的 F / path+type 相同的 C/M，只增不减）----
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT DISTINCT rm.role_id, keep_m.menu_id
FROM sys_role_menu rm
JOIN tmp_bi_del_ids d ON rm.menu_id = d.menu_id
JOIN sys_menu del_m ON del_m.menu_id = d.menu_id
JOIN sys_menu keep_m
  ON ((del_m.perms IS NOT NULL AND del_m.perms <> '' AND keep_m.perms = del_m.perms)
   OR (COALESCE(del_m.perms,'') = '' AND del_m.path <> '' AND keep_m.path = del_m.path AND keep_m.menu_type = del_m.menu_type))
WHERE keep_m.menu_id NOT IN (SELECT menu_id FROM tmp_bi_del_ids)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = rm.role_id AND x.menu_id = keep_m.menu_id);


-- ---------- 3. 清理角色-菜单关联 ----------
DELETE rm FROM sys_role_menu rm
JOIN tmp_bi_del_ids d ON rm.menu_id = d.menu_id;

-- ---------- 4. 删除重复菜单节点 ----------
DELETE m FROM sys_menu m
JOIN tmp_bi_del_ids d ON m.menu_id = d.menu_id;


-- ---------- 6. 验证：应只剩一棵「决策支持」，且看板子菜单完整 ----------
SELECT menu_id, path,
       (SELECT COUNT(*) FROM sys_menu c WHERE c.parent_id = m.menu_id) AS direct_children
FROM sys_menu m
WHERE menu_name = '决策支持' AND parent_id = 0;

-- ---- 标准树对齐（固定 menu_id 全量 UPSERT，幂等）----
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `update_by`, `update_time`, `remark`) VALUES
('2110','仓储统计分析','9063052','1','statistics','wms/statistics/index','','WmsStatistics','1','0','C','0','0','wms:statistics:list','chart','admin','2026-07-14 23:28:01','',NULL,'仓库管理统计报表'),
('2111','统计查询','2110','1','','','','','1','0','F','0','0','wms:statistics:query','#','admin','2026-07-14 23:28:01','',NULL,''),
('3090','设备统计分析','9063053','20','overview','dms/dashboard/index','','DmsDashboard','1','0','C','0','0','dms:dashboard:list','chart','admin','2026-07-15 13:28:28','',NULL,'KPI看板'),
('3091','设备数据大屏','9063053','21','screen','dms/equipment/screen','','DmsEquipmentScreen','1','1','C','0','0','dms:equipment:query','monitor','admin','2026-07-25 17:38:12','',NULL,'设备全生命周期监控大屏'),
('3108','库存流水报表','9063053','1','partflow','dms/partstock/index','','DmsPartFlow','1','0','C','0','0','dms:partstock:list','chart','admin','2026-07-15 17:04:25','',NULL,''),
('3115','库存查询-query','3108','1','','','','','1','0','F','0','0','dms:partstock:query','#','admin','2026-07-15 17:27:27','',NULL,''),
('3116','库存导出','3108','2','','','','','1','0','F','0','0','dms:partstock:export','#','admin','2026-07-15 17:27:27','',NULL,''),
('3124','记录删除','3108','99','','','','','1','0','F','0','0','dms:partstock:remove','#','admin','2026-07-16 11:22:02','',NULL,'备件出入库记录删除权限（入库/出库/流水共用）'),
('4120','营销统计分析','9063054','22','dashboard','mk/dashboard/index','','MkDashboard','1','0','C','0','0','marketing:report:view','chart','admin','2026-07-19 13:27:35','',NULL,''),
('4156','销售人员分析','9063054','1','salesperson','mk/salespersonReport/index',NULL,'','1','0','C','0','0','marketing:report:view','chart','admin','2026-07-23 00:48:59','',NULL,'销售人员多维度分析统计报表'),
('4215','经销商专项报表','9063054','2','dealerReport','mk/dealerReport/index','','MkDealerReport','1','0','C','0','0','marketing:dealerReport:list','chart','admin','2026-11-03 16:52:55','',NULL,'分经销商销量/返利/账龄/流向汇总'),
('4216','报表导出','4215','1','','','','','1','0','F','0','0','marketing:dealerReport:export','#','admin','2026-11-03 16:52:55','',NULL,''),
('4461','采购统计分析','9063055','1','pms-dashboard','pms/dashboard/index','','PmsDashboard','1','0','C','0','0','pms:dashboard:view','chart','admin','2026-07-27 14:46:32','','2026-10-27 18:43:12','采购数据看板'),
('4544','质量统计分析','9063057','26','dashboard','qms/dashboard/index',NULL,'QmsDashboard','1','0','C','0','0','qms:dashboard:view','dashboard','admin','2026-08-07 09:25:55','',NULL,'质量KPI看板'),
('4583','推广分析','9063054','23','promotion','mk/promotionReport/index','','MkPromotionReport','1','0','C','0','0','marketing:promotionReport:view','dashboard','admin','2026-09-21 14:45:31','',NULL,''),
('4726','安全生产驾驶舱','9063056','28','dashboard','safety/dashboard/index',NULL,'SafetyDashboard','1','0','C','0','0','safety:dashboard:list','dashboard','admin','2026-08-08 10:12:02','',NULL,'安全驾驶舱菜单'),
('4851','数据报表','9063057','1','list','qms/report/index','','QmsReportList','1','0','C','0','0','qms:report:list','documentation','admin','2026-08-09 09:32:30','admin','2026-08-14 22:11:02','质量统计报表'),
('4870','学时统计','9063056','1','hours','safety/training/hours/index',NULL,'','1','0','C','0','0','safety:training:hours:list','chart','admin','2026-08-09 17:58:22','',NULL,'学时统计菜单'),
('5001','生产统计分析','9063058','27','dashboard','mms/dashboard/index','','M5001','1','0','C','0','0','mms:dashboard:list','dashboard','admin','2026-08-15 22:01:50','','2026-10-27 18:44:15',''),
('5215','OEE分析','9063058','1','oee','mms/oee/index','','','1','0','C','0','0','mms:oee:list','chart','admin','2026-08-16 10:27:36','','2026-10-27 18:44:15','OEE设备效率分析'),
('5216','生产日报','9063058','2','daily','mms/daily/index','','','1','0','C','0','0','mms:daily:list','documentation','admin','2026-08-16 10:27:36','','2026-10-27 18:44:15','生产日报'),
('5345','工单完工分析','9063058','3','finishAnalysis','mms/finishAnalysis/index','','','1','0','C','0','0','mms:finishAnalysis:list','chart','admin','2026-08-24 14:35:53','','2026-10-27 18:44:15','工单完工分析报表'),
('5346','完工分析查询','5345','1','','','','','1','0','F','0','1','mms:finishAnalysis:query','#','admin','2026-08-24 14:35:53','','2026-10-27 18:44:15',''),
('5347','完工分析导出','5345','2','','','','','1','0','F','0','1','mms:finishAnalysis:export','#','admin','2026-08-24 14:35:53','','2026-10-27 18:44:15',''),
('11440','统计分析','9063059','1','statistics','pdm/statistics/index','','PdmStatistics','1','0','C','0','0','pdm:statistics:view','chart','admin','2026-10-19 19:19:41','','2026-10-27 18:44:01','产品设计统计分析菜单'),
('11447','统计导出','11440','1','','','','','1','0','F','0','1','pdm:statistics:export','#','admin','2026-10-19 19:19:41','','2026-10-27 18:44:01',''),
('500108','看板视图','5001','1','','','','','1','0','F','0','1','mms:dashboard:view','#','admin','2026-08-25 20:12:33','','2026-10-27 18:44:15','生产看板视图权限'),
('521501','OEE导出','5215','2','','','','','1','0','F','0','1','mms:oee:export','#','admin','2026-08-25 20:12:33','','2026-10-27 18:44:15','OEE分析导出'),
('905403','学时统计导出','4870','1','#','',NULL,'','1','0','F','0','0','safety:training:hours:export','#','admin','2026-08-25 18:00:48','',NULL,''),
('905791','用量统计','9063061','1','usage','ai/usage/index',NULL,'AiUsage','1','0','C','0','0','ai:center:dashboard','chart','admin','2026-09-15 16:54:46','',NULL,''),
('905865','AI报告初稿','4851','100','',NULL,NULL,'','1','0','F','0','0','qms:ai:reportDraft','#','admin','2026-09-16 21:19:28','',NULL,''),
('905869','AI生产日报','5216','100','',NULL,NULL,'','1','0','F','0','1','mms:ai:dailyReport','#','admin','2026-09-16 21:19:28','','2026-10-27 18:44:15',''),
('905894','投标分析','9063054','24','dashboard','bid/dashboard/index',NULL,'BidDashboard','1','0','C','0','0','bid:dashboard:view','chart','admin','2026-09-20 23:12:24','',NULL,''),
('906110','资产负债表','9063062','1','balanceSheet','fin/report/index','','','1','0','C','0','0','fin:report:assets','chart','admin','2026-10-09 20:20:49','','2026-10-27 18:43:21','原财务报表页签独立菜单'),
('906111','利润表','9063062','2','incomeStatement','fin/report/index','','','1','0','C','0','0','fin:report:profit','chart','admin','2026-10-09 20:19:53','','2026-10-27 18:43:21','原财务报表页签独立菜单'),
('906112','现金流量表','9063062','3','cashFlow','fin/report/index','','','1','0','C','0','0','fin:report:cashflow','chart','admin','2026-10-09 20:19:53','','2026-10-27 18:43:21','原财务报表页签独立菜单'),
('906113','往来对账','9063062','4','reconciliation','fin/report/index','','','1','0','C','0','0','fin:report:ledger','chart','admin','2026-10-09 20:19:53','','2026-10-27 18:43:21','原财务报表页签独立菜单'),
('906114','账龄分析','9063062','5','aging','fin/report/index','','','1','0','C','0','0','fin:report:aging','chart','admin','2026-10-09 20:19:53','','2026-10-27 18:43:21','原财务报表页签独立菜单'),
('906148','统计报表','9063060','1','statistics','hr/statistics/index',NULL,'HrStatistics','1','0','C','0','1','hr:statistics:list','chart','admin','2026-10-12 15:47:12','','2026-10-27 18:43:56','HR统计报表菜单'),
('906149','报表查询','906148','1','#',NULL,NULL,'','1','0','F','0','1','hr:statistics:list','#','admin','2026-10-12 15:47:12','','2026-10-27 18:43:56',''),
('906150','报表导出','906148','2','#',NULL,NULL,'','1','0','F','0','1','hr:statistics:export','#','admin','2026-10-12 15:47:12','','2026-10-27 18:43:56',''),
('9063031','决策支持','0','60','bi',NULL,NULL,'','1','0','M','0','0',NULL,'chart','admin','2026-11-08 16:06:33','','2026-11-18 23:05:55',''),
('9063032','决策驾驶舱','9063031','1','dashboard','bi/dashboard/index',NULL,'BiDashboard','1','0','C','0','0','bi:dashboard:view','dashboard','admin','2026-11-08 16:06:33','',NULL,''),
('9063033','指标字典','9063031','2','metric','bi/metric/index',NULL,'BiMetric','1','0','C','0','0','bi:metric:list','dict','admin','2026-11-08 16:06:33','',NULL,''),
('9063034','指标查询','9063033','1','',NULL,NULL,'','1','0','F','0','0','bi:metric:query','#','admin','2026-11-08 16:06:33','',NULL,''),
('9063035','指标新增','9063033','2','',NULL,NULL,'','1','0','F','0','0','bi:metric:add','#','admin','2026-11-08 16:06:33','',NULL,''),
('9063036','指标修改','9063033','3','',NULL,NULL,'','1','0','F','0','0','bi:metric:edit','#','admin','2026-11-08 16:06:33','',NULL,''),
('9063037','指标删除','9063033','4','',NULL,NULL,'','1','0','F','0','0','bi:metric:remove','#','admin','2026-11-08 16:06:33','',NULL,''),
('9063038','指标导出','9063033','5','',NULL,NULL,'','1','0','F','0','0','bi:metric:export','#','admin','2026-11-08 16:06:33','',NULL,''),
('9063039','对账查询','9063033','6','',NULL,NULL,'','1','0','F','0','0','bi:metric:check','#','admin','2026-11-08 16:06:33','',NULL,''),
('9063040','销售看板','9063049','3','board-sales','bi/board/index',NULL,'BiBoardSales','1','0','C','0','0','bi:board:sales:view','money','admin','2026-11-08 16:06:34','',NULL,''),
('9063041','采购看板','9063049','4','board-purchase','bi/board/index',NULL,'BiBoardPurchase','1','0','C','0','0','bi:board:purchase:view','shopping','admin','2026-11-08 16:06:34','',NULL,''),
('9063042','生产看板','9063049','5','board-production','bi/board/index',NULL,'BiBoardProduction','1','0','C','0','0','bi:board:production:view','build','admin','2026-11-08 16:06:34','',NULL,''),
('9063043','库存看板','9063049','6','board-inventory','bi/board/index',NULL,'BiBoardInventory','1','0','C','0','0','bi:board:inventory:view','dict','admin','2026-11-08 16:06:34','',NULL,''),
('9063044','质量看板','9063049','7','board-quality','bi/board/index',NULL,'BiBoardQuality','1','0','C','0','0','bi:board:quality:view','validCode','admin','2026-11-08 16:06:34','',NULL,''),
('9063045','安全看板','9063049','8','board-safety','bi/board/index',NULL,'BiBoardSafety','1','0','C','0','0','bi:board:safety:view','warning','admin','2026-11-08 16:06:34','',NULL,''),
('9063046','设备看板','9063049','9','board-equipment','bi/board/index',NULL,'BiBoardEquipment','1','0','C','0','0','bi:board:equipment:view','server','admin','2026-11-08 16:06:34','',NULL,''),
('9063047','人力看板','9063049','10','board-hr','bi/board/index',NULL,'BiBoardHr','1','0','C','0','0','bi:board:hr:view','education','admin','2026-11-08 16:06:34','',NULL,''),
('9063048','投标看板','9063049','11','board-bid','bi/board/index',NULL,'BiBoardBid','1','0','C','0','0','bi:board:bid:view','documentation','admin','2026-11-08 16:06:34','',NULL,''),
('9063049','指标看板分析','9063031','3','board',NULL,NULL,'','1','0','M','0','0','','dashboard','admin','2026-11-08 21:28:15','',NULL,''),
('9063050','统计分析','9063031','4','statistics',NULL,NULL,'','1','0','M','0','0','','chart','admin','2026-11-08 21:28:15','',NULL,''),
('9063052','仓储管理','9063050','1','wms',NULL,NULL,'','1','0','M','0','0','','scan','admin','2026-11-08 21:28:15','',NULL,''),
('9063053','设备管理','9063050','2','dms',NULL,NULL,'','1','0','M','0','0','','server','admin','2026-11-08 21:28:15','',NULL,''),
('9063054','营销管理','9063050','3','mk',NULL,NULL,'','1','0','M','0','0','','money','admin','2026-11-08 21:28:15','',NULL,''),
('9063055','采购管理','9063050','4','pms',NULL,NULL,'','1','0','M','0','0','','shopping','admin','2026-11-08 21:28:15','',NULL,''),
('9063056','安全生产管理','9063050','5','safety',NULL,NULL,'','1','0','M','0','0','','shield','admin','2026-11-08 21:28:15','',NULL,''),
('9063057','质量管理','9063050','6','qms',NULL,NULL,'','1','0','M','0','0','','chart','admin','2026-11-08 21:28:15','',NULL,''),
('9063058','生产管控','9063050','7','mms',NULL,NULL,'','1','0','M','0','0','','tool','admin','2026-11-08 21:28:15','',NULL,''),
('9063059','产品设计','9063050','8','pdm',NULL,NULL,'','1','0','M','0','0','','component','admin','2026-11-08 21:28:15','',NULL,''),
('9063060','人力资源管理','9063050','9','hrStats',NULL,NULL,'','1','0','M','0','0','','people','admin','2026-11-08 21:28:15','',NULL,''),
('9063061','AI中心','9063050','10','ai',NULL,NULL,'','1','0','M','0','0','','skill','admin','2026-11-08 21:28:15','',NULL,''),
('9063062','财务管理','9063050','11','fin',NULL,NULL,'','1','0','M','0','0','','money','admin','2026-11-08 21:28:15','',NULL,'')
ON DUPLICATE KEY UPDATE `menu_name`=VALUES(`menu_name`), `parent_id`=VALUES(`parent_id`), `order_num`=VALUES(`order_num`), `path`=VALUES(`path`), `component`=VALUES(`component`), `query`=VALUES(`query`), `route_name`=VALUES(`route_name`), `is_frame`=VALUES(`is_frame`), `is_cache`=VALUES(`is_cache`), `menu_type`=VALUES(`menu_type`), `visible`=VALUES(`visible`), `status`=VALUES(`status`), `perms`=VALUES(`perms`), `icon`=VALUES(`icon`), `create_by`=VALUES(`create_by`), `create_time`=VALUES(`create_time`), `update_by`=VALUES(`update_by`), `update_time`=VALUES(`update_time`), `remark`=VALUES(`remark`);


-- =====================================================================
-- [92.11] 个人物品仓库（字典 + WH06 仓库/仓区/仓位三级结构）
-- =====================================================================
-- ---------- 1. 入库类型字典：个人物品入库 ----------
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 5, '个人物品入库', '4', 'wms_inbound_type', '', 'danger', 'N', '0', 'admin', NOW(), '个人物品入库'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_inbound_type' AND dict_value = '4');

-- ---------- 2. 出库类型字典：个人物品出库 ----------
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 5, '个人物品出库', '4', 'wms_outbound_type', '', 'danger', 'N', '0', 'admin', NOW(), '个人物品出库'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'wms_outbound_type' AND dict_value = '4');

-- 软删除记录会占用唯一编码（uk_warehouse_code 不区分删除标记），先物理清理
DELETE FROM wms_warehouse
 WHERE warehouse_code IN ('WH06', 'WH06A01', 'WH06A01L01') AND del_flag <> '0';

-- 若 WH06 已被有效记录占用但名称不一致，对齐为「个人物品仓库」（幂等）
UPDATE wms_warehouse SET warehouse_name = '个人物品仓库'
 WHERE warehouse_code = 'WH06' AND del_flag = '0' AND warehouse_name <> '个人物品仓库';

-- ---------- 3. 个人物品仓库（node_type=1） ----------
INSERT INTO wms_warehouse (parent_id, ancestors, warehouse_code, warehouse_name, node_type, status, del_flag, create_by, create_time, remark)
SELECT 0, '0', 'WH06', '个人物品仓库', '1', '0', '0', 'admin', NOW(), '个人物品专用仓库'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_warehouse WHERE warehouse_code = 'WH06' AND del_flag = '0');

-- ---------- 4. 个人物品仓区01（node_type=2，挂 WH06 下） ----------
INSERT INTO wms_warehouse (parent_id, ancestors, warehouse_code, warehouse_name, node_type, status, del_flag, create_by, create_time, remark)
SELECT w.warehouse_id, CONCAT('0,', w.warehouse_id), 'WH06A01', '个人物品仓区01', '2', '0', '0', 'admin', NOW(), '个人物品仓区'
FROM wms_warehouse w
WHERE w.warehouse_code = 'WH06' AND w.node_type = '1' AND w.del_flag = '0'
  AND NOT EXISTS (SELECT 1 FROM wms_warehouse a WHERE a.warehouse_code = 'WH06A01' AND a.del_flag = '0');

-- ---------- 5. 个人物品仓位01（node_type=3，挂仓区下，库位状态默认空闲） ----------
INSERT INTO wms_warehouse (parent_id, ancestors, warehouse_code, warehouse_name, node_type, area_type, location_type, capacity, location_status, status, del_flag, create_by, create_time, remark)
SELECT a.warehouse_id, CONCAT(a.ancestors, ',', a.warehouse_id), 'WH06A01L01', '个人物品仓位01', '3', NULL, '2', 0, '0', '0', '0', 'admin', NOW(), '个人物品仓位'
FROM wms_warehouse a
WHERE a.warehouse_code = 'WH06A01' AND a.node_type = '2' AND a.del_flag = '0'
  AND NOT EXISTS (SELECT 1 FROM wms_warehouse l WHERE l.warehouse_code = 'WH06A01L01' AND l.del_flag = '0');

-- =====================================================================
-- ---- 清理临时表 ----
DROP TABLE IF EXISTS tmp_bi_del_ids;

-- =====================================================================
-- [92.12] 生产库功能缺失补齐（2026-12-08 分析发现）
-- 生产相对开发库缺失：4张日志表 + 加班申请表 + 用印流程台账菜单
-- + 食品批次临期预警任务；并清理菜单去重残留临时表。
-- 全部幂等，可重复执行。
-- =====================================================================

-- ---- 5 张缺失表（IF NOT EXISTS）----
CREATE TABLE IF NOT EXISTS `sys_oper_log` (
  `oper_id` bigint NOT NULL AUTO_INCREMENT COMMENT '日志主键',
  `title` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '模块标题',
  `business_type` int DEFAULT '0' COMMENT '业务类型（0其它 1新增 2修改 3删除）',
  `method` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '方法名称',
  `request_method` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '请求方式',
  `operator_type` int DEFAULT '0' COMMENT '操作类别（0其它 1后台用户 2手机端用户）',
  `oper_name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '操作人员',
  `dept_name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '部门名称',
  `oper_url` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '请求URL',
  `oper_ip` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '主机地址',
  `oper_location` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '操作地点',
  `oper_param` varchar(2000) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '请求参数',
  `json_result` varchar(2000) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '返回参数',
  `status` int DEFAULT '0' COMMENT '操作状态（0正常 1异常）',
  `error_msg` varchar(2000) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '错误消息',
  `oper_time` datetime DEFAULT NULL COMMENT '操作时间',
  `cost_time` bigint DEFAULT '0' COMMENT '消耗时间',
  PRIMARY KEY (`oper_id`),
  KEY `idx_sys_oper_log_bt` (`business_type`),
  KEY `idx_sys_oper_log_s` (`status`),
  KEY `idx_sys_oper_log_ot` (`oper_time`),
  KEY `idx_sys_oper_log_oname` (`oper_name`)
) ENGINE=InnoDB AUTO_INCREMENT=34 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='操作日志记录'
;

CREATE TABLE IF NOT EXISTS `sys_logininfor` (
  `info_id` bigint NOT NULL AUTO_INCREMENT COMMENT '访问ID',
  `user_name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '用户账号',
  `ipaddr` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '登录IP地址',
  `login_location` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '登录地点',
  `browser` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '浏览器类型',
  `os` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '操作系统',
  `login_device` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '登录设备类型（PC/手机/平板）',
  `status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '登录状态（0成功 1失败）',
  `msg` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '提示消息',
  `login_time` datetime DEFAULT NULL COMMENT '访问时间',
  PRIMARY KEY (`info_id`),
  KEY `idx_sys_logininfor_s` (`status`),
  KEY `idx_sys_logininfor_lt` (`login_time`),
  KEY `idx_sys_logininfor_uname` (`user_name`)
) ENGINE=InnoDB AUTO_INCREMENT=111 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='系统访问记录'
;

CREATE TABLE IF NOT EXISTS `sys_job_log` (
  `job_log_id` bigint NOT NULL AUTO_INCREMENT COMMENT '任务日志ID',
  `job_name` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '任务名称',
  `job_group` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '任务组名',
  `invoke_target` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '调用目标字符串',
  `job_message` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '日志信息',
  `status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '执行状态（0正常 1失败）',
  `exception_info` varchar(2000) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '异常信息',
  `start_time` datetime DEFAULT NULL COMMENT '执行开始时间',
  `end_time` datetime DEFAULT NULL COMMENT '执行结束时间',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  PRIMARY KEY (`job_log_id`),
  KEY `idx_sys_job_log_ctime` (`create_time`)
) ENGINE=InnoDB AUTO_INCREMENT=3179 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='定时任务调度日志表'
;

CREATE TABLE IF NOT EXISTS `sys_alarm_log` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'Primary key',
  `alarm_type` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT 'Alarm type',
  `alarm_level` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT 'Alarm level (INFO/WARN/ERROR)',
  `alarm_title` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT 'Alarm title',
  `alarm_detail` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci COMMENT 'Alarm detail',
  `status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT 'Status (0=unprocessed 1=processed)',
  `create_time` datetime DEFAULT NULL COMMENT 'Create time',
  `handle_time` datetime DEFAULT NULL COMMENT 'Handle time',
  `handle_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT 'Handler',
  PRIMARY KEY (`id`),
  KEY `idx_alarm_type` (`alarm_type`),
  KEY `idx_alarm_level` (`alarm_level`),
  KEY `idx_status` (`status`),
  KEY `idx_create_time` (`create_time`)
) ENGINE=InnoDB AUTO_INCREMENT=2716 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='System alarm log'
;

CREATE TABLE IF NOT EXISTS `flow_data_overtime_apply` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `title` varchar(200) DEFAULT NULL COMMENT 'title',
  `processNo` varchar(64) DEFAULT NULL COMMENT 'process no',
  `urgency` varchar(20) DEFAULT NULL,
  `signOpinion` varchar(4000) DEFAULT NULL,
  `printCount` int DEFAULT NULL,
  `procStatus` varchar(20) DEFAULT NULL,
  `applicant` varchar(1000) DEFAULT NULL,
  `apply_dept` varchar(1000) DEFAULT NULL,
  `post_name` varchar(1000) DEFAULT NULL,
  `apply_date` date DEFAULT NULL,
  `overtime_date` date DEFAULT NULL,
  `overtime_type` varchar(20) DEFAULT NULL,
  `start_time` datetime DEFAULT NULL,
  `end_time` datetime DEFAULT NULL,
  `overtime_hours` decimal(18,2) DEFAULT NULL,
  `reason` varchar(500) DEFAULT NULL,
  `attachment` varchar(2000) DEFAULT NULL,
  `process_instance_id` varchar(64) DEFAULT NULL,
  `create_by` varchar(64) DEFAULT NULL,
  `create_time` datetime DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_title` (`title`(191)),
  KEY `idx_urgency` (`urgency`),
  KEY `idx_process_no` (`processNo`),
  KEY `idx_process_instance` (`process_instance_id`),
  KEY `idx_create_time` (`create_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='overtime apply flow data'
;

-- ---- 用印流程台账菜单（C，flowable:ledger:view）----
INSERT INTO `sys_menu` (`menu_id`, `menu_name`, `parent_id`, `order_num`, `path`, `component`, `query`, `route_name`, `is_frame`, `is_cache`, `menu_type`, `visible`, `status`, `perms`, `icon`, `create_by`, `create_time`, `update_by`, `update_time`, `remark`) VALUES
('90649121', '用印流程台账', '9064600', '0', 'l1', 'flowable/ledger/portal', '{"ledgerId":1}', '', '1', '0', 'C', '0', '0', 'flowable:ledger:view', 'table', 'admin', '2026-12-07 23:34:22', '', NULL, '')
ON DUPLICATE KEY UPDATE `menu_name`=VALUES(`menu_name`), `status`=VALUES(`status`), `visible`=VALUES(`visible`);

-- ---- 台账菜单角色授权：拥有任意 C 级菜单的角色补授（只增）----
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT DISTINCT rm.role_id, m.menu_id
FROM sys_role_menu rm
JOIN sys_menu granted ON granted.menu_id = rm.menu_id AND granted.menu_type = 'C'
JOIN sys_menu m ON m.perms = 'flowable:ledger:view'
WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = rm.role_id AND x.menu_id = m.menu_id);

-- ---- 食品批次临期预警任务 ----
INSERT INTO sys_job (job_name, job_group, invoke_target, cron_expression, misfire_policy, concurrent, status, create_by, create_time)
SELECT '食品批次临期预警与过期自动冻结', 'DEFAULT', 'foodBatchAlertTask.pushAlerts()', '0 0 8 * * ?', '3', '1', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_job WHERE invoke_target='foodBatchAlertTask.pushAlerts()');

-- ---- 清理菜单去重残留临时表 ----
DROP TABLE IF EXISTS tmp_bi_del_ids;

-- =====================================================================
-- [98] 版本登记（sys_db_version）
-- =====================================================================
INSERT INTO sys_db_version (script_name, script_version, checksum, applied_at, applied_by)
SELECT 'upgrade_20261208_all.sql', '20261208_YLSP_R1', 'BY_DEPLOY_SCRIPT', NOW(), CURRENT_USER()
ON DUPLICATE KEY UPDATE checksum = 'BY_DEPLOY_SCRIPT', applied_at = NOW(), applied_by = CURRENT_USER();

-- =====================================================================
-- [99] 升级后自检（只读，7 项全 PASS 才算成功）
-- =====================================================================

-- 99-01 「决策支持」顶级目录仅剩 1 个
SELECT 'BI_MENU_SINGLE_ROOT' AS check_item, CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu WHERE menu_name = '决策支持' AND parent_id = 0 AND menu_type = 'M';

-- 99-02 看板菜单 9 个（销售/采购/生产/库存/质量/安全/设备/人力/投标）
SELECT 'BI_BOARD_MENUS_9' AS check_item, CASE WHEN COUNT(*) = 9 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu WHERE component = 'bi/board/index' AND menu_type = 'C';

-- 99-03 决策驾驶舱菜单存在且组件正确
SELECT 'BI_DASHBOARD_MENU' AS check_item, CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu WHERE component = 'bi/dashboard/index' AND menu_type = 'C' AND status = '0';

-- 99-04 指标字典菜单存在且组件正确
SELECT 'BI_METRIC_MENU' AS check_item, CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu WHERE component = 'bi/metric/index' AND menu_type = 'C' AND status = '0';

-- 99-05 入库类型字典含「个人物品入库」
SELECT 'DICT_PERSONAL_INBOUND' AS check_item, CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_dict_data WHERE dict_type = 'wms_inbound_type' AND dict_value = '4';

-- 99-06 出库类型字典含「个人物品出库」
SELECT 'DICT_PERSONAL_OUTBOUND' AS check_item, CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_dict_data WHERE dict_type = 'wms_outbound_type' AND dict_value = '4';

-- 99-07 个人物品仓库三级结构齐全（WH06/WH06A01/WH06A01L01）
SELECT 'WMS_PERSONAL_WAREHOUSE' AS check_item, CASE WHEN COUNT(*) = 3 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM wms_warehouse WHERE warehouse_code IN ('WH06','WH06A01','WH06A01L01') AND del_flag = '0';

-- 99-08 操作日志表存在
SELECT 'TBL_SYS_OPER_LOG' AS check_item, CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'sys_oper_log';

-- 99-09 登录日志表存在
SELECT 'TBL_SYS_LOGININFOR' AS check_item, CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'sys_logininfor';

-- 99-10 加班申请表存在
SELECT 'TBL_FLOW_OVERTIME' AS check_item, CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'flow_data_overtime_apply';

-- 99-11 用印流程台账菜单存在
SELECT 'MENU_FLOW_LEDGER' AS check_item, CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu WHERE perms = 'flowable:ledger:view' AND menu_type = 'C' AND status = '0';

-- 99-12 临期预警任务已注册
SELECT 'JOB_FOOD_BATCH_ALERT' AS check_item, CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_job WHERE invoke_target = 'foodBatchAlertTask.pushAlerts()';
