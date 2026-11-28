-- ============================================================
-- 订单状态字典补全：7=退货中、8=已退货
-- 背景：退货提交审批曾把订单置 6（与「已作废」撞码），已改为 7；
--       退款完成置 8。修复日期：2026-11-27
-- ============================================================
USE RUOYI_DWX;

-- 7=退货中
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 7, '退货中', '7', 'marketing_order_status', '', 'warning', 'N', '0', 'admin', NOW(), '退货审批中'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='marketing_order_status' AND dict_value='7');

-- 8=已退货
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 8, '已退货', '8', 'marketing_order_status', '', 'danger', 'N', '0', 'admin', NOW(), '退款完成'
WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type='marketing_order_status' AND dict_value='8');

-- 历史脏数据修正：退货流程误置 6 的订单（有退货单挂靠且非作废操作）恢复为 7 退货中
UPDATE mk_order o
SET o.order_status = '7'
WHERE o.order_status = '6'
  AND o.del_flag = '0'
  AND EXISTS (SELECT 1 FROM mk_order_return r WHERE r.order_id = o.order_id AND r.del_flag = '0' AND r.return_status IN ('0','1'))
  AND o.cancel_reason IS NULL;
