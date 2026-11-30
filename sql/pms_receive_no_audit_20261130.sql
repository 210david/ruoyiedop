-- =============================================================
-- 收货验收去审核 + 去自动入库 数据迁移脚本
-- 适用库：RUOYI_DWX   日期：2026-11-30
-- 1) 历史「待审核(5)」单据迁移为「已验收(2)/部分验收(1)」
-- 2) 验收自动生成的草稿入库单作废，并解除收货单关联，避免被仓库确认造成重复入库
-- 幂等：重复执行结果一致
-- =============================================================

-- 1. 待审核 → 已验收/部分验收（存在不合格 → 部分验收）
UPDATE pms_receive
SET status = CASE WHEN IFNULL(unqualified_qty, 0) > 0 THEN '1' ELSE '2' END
WHERE status = '5';

-- 2. 解除与「验收自动生成草稿入库单」的关联
UPDATE pms_receive r
JOIN wms_inbound_order i ON i.order_id = r.inbound_order_id
SET r.inbound_order_id = NULL
WHERE i.status = '0' AND i.remark LIKE '收货单 %验收通过自动生成';

-- 3. 草稿入库单作废（已完成的入库单保留，货物已实际入库）
UPDATE wms_inbound_order
SET status = '4',
    remark = CONCAT(remark, '（已作废：验收不再生成入库单）')
WHERE status = '0' AND remark LIKE '收货单 %验收通过自动生成';

-- 4. 自检
SELECT status, COUNT(*) FROM pms_receive GROUP BY status;
SELECT order_id, order_no, status, remark FROM wms_inbound_order WHERE remark LIKE '%验收通过自动生成%';
