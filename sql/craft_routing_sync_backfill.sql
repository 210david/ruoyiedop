-- =====================================================================
-- 历史已发布工艺路线补同步到生产管控（mms_route）
-- 适用：同步机制上线前已发布的 pdm_craft_routing（routing_status='1'）
-- 说明：本脚本按 GX202612300001 现状编写（2 道工序，产品 CP-JF-001）；
--       其他历史路线请按同结构补数据行。幂等：mms_route 按 source_no 判重。
-- 注意：mms_route.product_id 必须是物料库(wms_material)ID；
--       pdm 产品档案 material_id 为空时需先在物料库建立对应成品并回填关联。
-- =====================================================================

-- 一、补同步已发布的工艺路线（仅 routing_status='1' 且未同步过）
INSERT INTO mms_route (route_no, route_name, product_id, product_code, product_name, version,
                       status, audit_by, audit_time, total_std_time, source_no,
                       del_flag, create_by, create_time, remark)
SELECT r.routing_no, r.routing_name, p.material_id, r.product_code, r.product_name, r.version_no,
       '2', '工艺设计补同步', NOW(),
       ROUND(IFNULL((SELECT SUM(l.standard_hours) FROM pdm_craft_routing_line l WHERE l.routing_id = r.routing_id), 0), 2),
       r.routing_no,
       '0', 'admin', NOW(), CONCAT('工艺设计下发：', r.routing_no, '（历史数据补同步）')
FROM pdm_craft_routing r
LEFT JOIN pdm_product p ON p.product_id = r.product_id
WHERE r.routing_status = '1' AND r.del_flag = '0'
  AND NOT EXISTS (SELECT 1 FROM mms_route m WHERE m.source_no = r.routing_no AND m.del_flag = '0');

-- 二、补同步工序明细（与 pdm 工序行一一对应；重跑前先清掉本次路线的明细避免重复）
DELETE rp FROM mms_route_process rp
JOIN mms_route m ON m.route_id = rp.route_id
JOIN pdm_craft_routing r ON r.routing_no = m.source_no
WHERE r.routing_status = '1';

INSERT INTO mms_route_process (route_id, process_name, step_seq, std_time, prep_time,
                               is_key_process, is_outsource, del_flag, create_by, create_time, remark)
SELECT m.route_id, l.process_name, l.op_seq, IFNULL(l.standard_hours, 0), IFNULL(l.prepare_hours, 0),
       '0', '0', '0', 'admin', NOW(), l.operation_desc
FROM pdm_craft_routing_line l
JOIN pdm_craft_routing r ON r.routing_id = l.routing_id
JOIN mms_route m ON m.source_no = r.routing_no
WHERE r.routing_status = '1' AND m.del_flag = '0';

-- 三、回写 pdm 侧同步回执（sync_route_id）
UPDATE pdm_craft_routing r
JOIN mms_route m ON m.source_no = r.routing_no AND m.del_flag = '0'
SET r.sync_route_id = m.route_id
WHERE r.routing_status = '1' AND r.sync_route_id IS NULL;

-- 四、复核：两边数量与明细数应一致
SELECT r.routing_no, r.routing_name, r.routing_status, r.sync_route_id,
       (SELECT COUNT(*) FROM pdm_craft_routing_line l WHERE l.routing_id = r.routing_id) AS pdm_lines,
       (SELECT COUNT(*) FROM mms_route_process rp WHERE rp.route_id = m.route_id AND rp.del_flag = '0') AS mms_lines
FROM pdm_craft_routing r
LEFT JOIN mms_route m ON m.source_no = r.routing_no
WHERE r.del_flag = '0';
