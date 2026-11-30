-- =============================================================
-- 采购退货去自动出库单 数据迁移脚本
-- 适用库：RUOYI_DWX   日期：2026-11-30
-- 1) 审批自动生成的草稿出库单作废，并解除退货单关联
-- 2) 自检
-- =============================================================

-- 1. 解除与「审批自动生成草稿出库单」的关联
UPDATE pms_return r
JOIN wms_outbound_order o ON o.order_id = r.outbound_order_id
SET r.outbound_order_id = NULL
WHERE o.status = '0' AND o.remark LIKE '退货单 %审批通过自动生成%';

-- 2. 草稿出库单作废（已提交/已完成的历史单据保留，交由仓库处理，一键退货出库会拦截重复扣减）
UPDATE wms_outbound_order
SET status = '4',
    remark = CONCAT(remark, '（已作废：退货审批不再自动生成出库单）')
WHERE status = '0' AND remark LIKE '退货单 %审批通过自动生成%';

-- 3. 自检
SELECT order_id, order_no, status, remark FROM wms_outbound_order WHERE remark LIKE '%审批通过自动生成%';
SELECT return_id, return_no, status, outbound_order_id FROM pms_return;
