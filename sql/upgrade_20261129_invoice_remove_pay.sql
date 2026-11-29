-- =============================================================
-- 发票结算移除付款功能（付款统一走付款管理模块）
-- 日期：2026-11-29
-- 说明：
--   1. 发票状态字典去除 3已付款 / 6部分付款
--   2. 存量发票状态 3/6 迁移为 2已审批
--   3. 删除 pms:invoice:pay 按钮权限
-- =============================================================

USE ruoyi_dwx;

-- 1. 存量发票状态迁移（幂等）
UPDATE pms_invoice SET status = '2' WHERE status IN ('3', '6');

-- 2. 删除发票状态字典项（幂等：仅当存在时删除）
DELETE FROM sys_dict_data WHERE dict_type = 'pms_invoice_status' AND dict_value IN ('3', '6');

-- 3. 删除付款按钮权限（幂等）
DELETE FROM sys_menu WHERE perms = 'pms:invoice:pay';
