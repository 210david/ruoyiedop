-- =============================================================
-- 价格政策合并 - 阶段1：数据迁移（只增不删 / 幂等 / 不切流）
-- 日期：2026-11-26
-- 目标：把 mk_customer_price 的有效记录复制为 mk_price_policy 的 price_type='4' 客户商品价目价
--
-- ★ 执行前请务必备份 mk_price_policy 与 mk_customer_price 两张表
-- ★ 本脚本【不删除、不修改】mk_customer_price 任何一行；旧取价链路保持原样
-- ★ 本脚本【不改】Java 代码、前端页面、菜单；双跑校验通过前不要切流
-- ★ 重复执行不会产生重复记录（以 policy_no='CPMIG'+price_id 为幂等键）
--
-- 关键映射决策（依据源码核对）：
--   1. 单价：DECIMAL(14,2) -> DECIMAL(14,4)，数值不变，仅补精度
--   2. 有效期：旧 getDefaultPrice/selectByCustomerAndMaterial 【完全不校验日期】，
--      只有 effective_date 一个记录字段；新 applyPrice 强制 start_date<=CURDATE()<=end_date。
--      故统一写入 1900-01-01 ~ 2099-12-31，原始 effective_date 保留在 remark 中，
--      否则历史数据迁完即刻失效、双跑必然不一致。
--   3. del_flag：源表删除写 '2'，政策表删除写 '1'；源只取 del_flag='0'，目标写 '0'
--   4. status：源 '0正常/1停用' 与目标 '0启用/1停用' 语义一致，直接保留
--   5. price_locked：政策表原本无此字段，幂等新增（仅 type=4 使用）
--
-- 手工回滚（仅在确认未切流且需要撤销迁移数据时执行）：
--   DELETE FROM mk_price_policy WHERE policy_no LIKE 'CPMIG%';
--   ALTER TABLE mk_price_policy DROP COLUMN price_locked;   -- 可选，确认无其他引用后
-- =============================================================

USE RUOYI_DWX;

-- ---------- 1. 政策表幂等新增 price_locked 字段 ----------
SET @col_exists = (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_price_policy' AND COLUMN_NAME = 'price_locked');
SET @ddl = IF(@col_exists = 0,
    'ALTER TABLE mk_price_policy ADD COLUMN price_locked CHAR(1) DEFAULT ''0'' COMMENT ''价格锁定（0未锁 1锁定；仅 price_type=4 使用）'' AFTER customer_level',
    'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- ---------- 2. 幂等新增取价复合索引（type + 客户 + 商品） ----------
SET @idx_exists = (SELECT COUNT(*) FROM information_schema.STATISTICS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_price_policy' AND INDEX_NAME = 'idx_pp_lookup');
SET @ddl = IF(@idx_exists = 0,
    'ALTER TABLE mk_price_policy ADD INDEX idx_pp_lookup (price_type, customer_id, material_id)',
    'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- ---------- 3. 字典：价格类型新增 4=客户商品价目价（幂等） ----------
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
SELECT 4, '客户商品价目价', '4', 'mk_price_type', '', 'info', 'N', '0', 'admin', NOW(), '价格政策合并迁移（2026-11-26）'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = 'mk_price_type' AND dict_value = '4');

-- ---------- 4. 数据迁移：客户商品价格 -> 价格政策 type=4 ----------
-- 幂等键：policy_no = 'CPMIG' + 10位补零的 price_id（源表 price_id 主键唯一）
-- 用 LEFT JOIN + IS NULL 而非 NOT EXISTS，规避 MySQL 目标表自引用限制
INSERT INTO mk_price_policy (
    policy_no, policy_name, price_type, customer_id, customer_level, material_id,
    unit_price, start_date, end_date, status, del_flag, price_locked,
    create_by, create_time, update_by, update_time, remark
)
SELECT
    CONCAT('CPMIG', LPAD(cp.price_id, 10, '0')),
    LEFT(CONCAT('【迁移】',
                COALESCE(c.customer_name, CAST(cp.customer_id AS CHAR)), '-',
                COALESCE(m.material_name, CAST(cp.material_id AS CHAR))), 200),
    '4',
    cp.customer_id,
    NULL,
    cp.material_id,
    cp.default_price,
    '1900-01-01',
    '2099-12-31',
    COALESCE(cp.status, '0'),
    '0',
    COALESCE(cp.price_locked, '0'),
    COALESCE(cp.create_by, 'migrate'),
    COALESCE(cp.create_time, NOW()),
    '',
    NULL,
    CONCAT('MIGRATE:customer_price#', cp.price_id,
           ';effective_date=', COALESCE(DATE_FORMAT(cp.effective_date, '%Y-%m-%d'), 'NULL'),
           ';src_price=', cp.default_price)
FROM mk_customer_price cp
LEFT JOIN mk_customer c ON c.customer_id = cp.customer_id
LEFT JOIN wms_material m ON m.material_id = cp.material_id
LEFT JOIN mk_price_policy p ON p.policy_no = CONCAT('CPMIG', LPAD(cp.price_id, 10, '0'))
WHERE cp.del_flag = '0'
  AND p.policy_id IS NULL;

-- ---------- 5. 迁移结果概览（只读输出） ----------
SELECT '阶段1迁移完成' AS result,
       (SELECT COUNT(*) FROM mk_customer_price WHERE del_flag = '0') AS src_active_rows,
       (SELECT COUNT(*) FROM mk_price_policy WHERE price_type = '4') AS migrated_rows,
       (SELECT COUNT(*) FROM mk_price_policy WHERE price_type = '4' AND status = '1') AS migrated_disabled_rows,
       (SELECT COUNT(*) FROM mk_price_policy WHERE price_type = '4' AND price_locked = '1') AS migrated_locked_rows;

-- ---------- 6. 逐条保真校验（只读输出，应全部 OK） ----------
SELECT
    cp.price_id                AS src_price_id,
    cp.customer_id,
    c.customer_name,
    cp.material_id,
    m.material_name,
    cp.default_price           AS src_price,
    p.unit_price               AS migrated_price,
    p.policy_no,
    CASE WHEN cp.default_price = p.unit_price THEN 'OK' ELSE 'DIFF' END AS fidelity_check
FROM mk_customer_price cp
LEFT JOIN mk_price_policy p ON p.policy_no = CONCAT('CPMIG', LPAD(cp.price_id, 10, '0'))
LEFT JOIN mk_customer c ON c.customer_id = cp.customer_id
LEFT JOIN wms_material m ON m.material_id = cp.material_id
WHERE cp.del_flag = '0'
ORDER BY fidelity_check DESC, cp.price_id;

-- =============================================================
-- 下一步：执行 upgrade_20261126_dwx_price_merge_phase1_dualcheck.sql
-- 双跑校验全部 OK 后，才进入阶段2（统一取价 + 菜单收口）
-- =============================================================
