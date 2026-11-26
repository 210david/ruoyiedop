-- ============================================================
-- 销售换货状态拆分：1=审批通过（待一键换货）、3=已完成（已过账）
-- 背景：原 status=1 同时表示"审批通过"与"已完成"，靠 stock_done 隐式区分，
--       导致筛选"已通过"会混入已完成单据、列表看不到"审批通过"阶段。
-- 口径（与销售开单 2/3/4、退货 5/6 一致）：
--   4 草稿  0 待审批  1 审批通过（可一键换货）  2 已驳回  3 已完成（不可再换货）
-- 幂等：可重复执行；存量 status=1 且 stock_done=1 迁移为 3。
-- ============================================================

-- 1) 更新字段注释
ALTER TABLE `mk_sale_exchange`
  MODIFY COLUMN `status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci
  DEFAULT '4' COMMENT '状态（4草稿 0待审批 1审批通过待换货 2已驳回 3已完成已换货）';

-- 2) 存量已过账单据迁移为"已完成"（stock_done=1 表示库存已双向过账）
UPDATE `mk_sale_exchange`
   SET `status` = '3', `update_time` = NOW(), `update_by` = 'upgrade_status_split'
 WHERE `del_flag` = '0'
   AND `status` = '1'
   AND `stock_done` = '1';

-- 3) 校验：迁移后 1/3 分布
SELECT status, stock_done, COUNT(*) AS cnt
  FROM mk_sale_exchange
 WHERE del_flag = '0'
 GROUP BY status, stock_done
 ORDER BY status, stock_done;
