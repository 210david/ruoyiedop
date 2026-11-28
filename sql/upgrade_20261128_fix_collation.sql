-- ============================================================
-- 修复：新业务表 collation 与库默认不一致导致 Illegal mix of collations
-- 现象：部分接口（如 /fin/budget/list）500，日志报
--   Illegal mix of collations (utf8mb4_general_ci) and (utf8mb4_0900_ai_ci)
-- 原因：15 张新业务表建表时未显式指定 COLLATE，落成 MySQL 8 默认
--   utf8mb4_0900_ai_ci，与库默认 utf8mb4_general_ci 不一致
-- 修复：统一转换为库默认 collation
-- 幂等：已转换的表重复执行无实际变更
-- ============================================================

ALTER TABLE biz_oa_schedule        CONVERT TO CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
ALTER TABLE biz_oa_tool            CONVERT TO CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
ALTER TABLE mk_aftersale           CONVERT TO CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
ALTER TABLE mk_customer_change_log CONVERT TO CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
ALTER TABLE mk_dealer_profile      CONVERT TO CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
ALTER TABLE mk_dealer_sell_flow    CONVERT TO CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
ALTER TABLE mk_exchange            CONVERT TO CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
ALTER TABLE mk_exchange_item       CONVERT TO CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
ALTER TABLE mk_project             CONVERT TO CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
ALTER TABLE mk_rebate_offset       CONVERT TO CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
ALTER TABLE mk_team                CONVERT TO CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
ALTER TABLE mk_team_member         CONVERT TO CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
ALTER TABLE mms_tool               CONVERT TO CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
ALTER TABLE wms_logistics_waybill  CONVERT TO CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
ALTER TABLE wms_package            CONVERT TO CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
