-- =============================================================
-- 阶段1 双跑逻辑验证（测试数据全部 ROLLBACK，不留痕）
-- 用途：源表为空时，用 4 个典型用例验证迁移映射与双跑差异识别是否正确
-- 执行：mysql -u root RUOYI_DWX < 本文件
-- 注意：迁移脚本的 DDL（price_locked 字段、索引、字典）需先执行完毕
-- =============================================================

USE RUOYI_DWX;
START TRANSACTION;

-- 构造客户商品价格测试数据（price_id 由自增产生，事务回滚后不留痕）
INSERT INTO mk_customer_price (customer_id, material_id, default_price, effective_date, price_locked, status, create_by, create_time)
VALUES
    (12, 3, 10.00, '2026-01-01', '0', '0', 'dualtest', NOW()),
    (1,  1, 12.00, '2026-01-01', '0', '0', 'dualtest', NOW()),
    (12, 2, 13.00, '2026-01-01', '0', '0', 'dualtest', NOW()),
    (11, 4, 15.00, '2026-01-01', '1', '0', 'dualtest', NOW());

-- 执行与主迁移脚本完全一致的核心 INSERT（幂等键 CPMIG+price_id）
INSERT INTO mk_price_policy (
    policy_no, policy_name, price_type, customer_id, customer_level, material_id,
    unit_price, start_date, end_date, status, del_flag, price_locked,
    create_by, create_time, update_by, update_time, remark
)
SELECT
    CONCAT('CPMIG', LPAD(cp.price_id, 10, '0')),
    LEFT(CONCAT('【迁移】', COALESCE(c.customer_name, CAST(cp.customer_id AS CHAR)), '-', COALESCE(m.material_name, CAST(cp.material_id AS CHAR))), 200),
    '4', cp.customer_id, NULL, cp.material_id,
    cp.default_price, '1900-01-01', '2099-12-31',
    COALESCE(cp.status, '0'), '0', COALESCE(cp.price_locked, '0'),
    COALESCE(cp.create_by, 'migrate'), COALESCE(cp.create_time, NOW()), '', NULL,
    CONCAT('MIGRATE:customer_price#', cp.price_id,
           ';effective_date=', COALESCE(DATE_FORMAT(cp.effective_date, '%Y-%m-%d'), 'NULL'),
           ';src_price=', cp.default_price)
FROM mk_customer_price cp
LEFT JOIN mk_customer c ON c.customer_id = cp.customer_id
LEFT JOIN wms_material m ON m.material_id = cp.material_id
LEFT JOIN mk_price_policy p ON p.policy_no = CONCAT('CPMIG', LPAD(cp.price_id, 10, '0'))
WHERE cp.del_flag = '0' AND p.policy_id IS NULL;

-- 预期验证点：
--   客户12+物料3 -> OK（无更高优先级政策，迁移价 10.00）
--   客户1 +物料1 -> DIFF-被客户专价覆盖（现有 type=1 政策 6.50）
--   客户12+物料2 -> DIFF-被等级价覆盖（现有 type=2 政策 5.80，客户 level=2）
--   客户11+物料4 -> OK（迁移价 15.00，price_locked=1 应同步迁移）

SELECT
    c.customer_id,
    m.material_id,
    cp.default_price AS old_price,
    COALESCE(pp1.unit_price, pp3.unit_price, pp2.unit_price, pp4.unit_price, m.sale_price) AS new_price,
    pp4.unit_price AS migrated_type4_price,
    p.price_locked AS migrated_locked,
    CASE
        WHEN COALESCE(cp.default_price, m.sale_price) <=> COALESCE(pp1.unit_price, pp3.unit_price, pp2.unit_price, pp4.unit_price, m.sale_price) THEN 'OK'
        WHEN pp1.policy_id IS NOT NULL THEN 'DIFF-被客户专价覆盖'
        WHEN pp3.policy_id IS NOT NULL THEN 'DIFF-被经销商供货价覆盖'
        WHEN pp2.policy_id IS NOT NULL THEN 'DIFF-被等级价覆盖'
        WHEN p.policy_id IS NOT NULL AND NOT (cp.default_price <=> p.unit_price) THEN 'DIFF-迁移价与源价不符'
        ELSE 'DIFF-兜底售价不一致'
    END AS dual_run_result
FROM mk_customer_price cp
JOIN mk_customer c ON c.customer_id = cp.customer_id
JOIN wms_material m ON m.material_id = cp.material_id
LEFT JOIN mk_price_policy pp1
       ON pp1.price_type='1' AND pp1.customer_id=c.customer_id AND pp1.material_id=m.material_id
      AND pp1.del_flag='0' AND pp1.status='0' AND pp1.start_date<=CURDATE() AND pp1.end_date>=CURDATE()
LEFT JOIN mk_price_policy pp3
       ON c.customer_type='2' AND pp3.price_type='3'
      AND pp3.customer_level=(CASE WHEN c.parent_customer_id IS NULL THEN '1' ELSE '2' END)
      AND pp3.material_id=m.material_id
      AND pp3.del_flag='0' AND pp3.status='0' AND pp3.start_date<=CURDATE() AND pp3.end_date>=CURDATE()
LEFT JOIN mk_price_policy pp2
       ON pp2.price_type='2' AND pp2.customer_level=c.customer_level AND pp2.material_id=m.material_id
      AND pp2.del_flag='0' AND pp2.status='0' AND pp2.start_date<=CURDATE() AND pp2.end_date>=CURDATE()
LEFT JOIN mk_price_policy pp4
       ON pp4.price_type='4' AND pp4.customer_id=cp.customer_id AND pp4.material_id=cp.material_id
      AND pp4.del_flag='0' AND pp4.status='0' AND pp4.start_date<=CURDATE() AND pp4.end_date>=CURDATE()
LEFT JOIN mk_price_policy p ON p.policy_no = CONCAT('CPMIG', LPAD(cp.price_id, 10, '0'))
WHERE cp.del_flag='0' AND cp.create_by='dualtest'
ORDER BY c.customer_id, m.material_id;

-- 迁移保真校验（应全部 OK）
SELECT
    cp.customer_id, cp.material_id,
    cp.default_price AS src_price,
    p.unit_price AS migrated_price,
    p.price_locked AS migrated_locked,
    p.start_date, p.end_date,
    CASE WHEN cp.default_price <=> p.unit_price THEN 'OK' ELSE 'DIFF' END AS fidelity_check
FROM mk_customer_price cp
LEFT JOIN mk_price_policy p ON p.policy_no = CONCAT('CPMIG', LPAD(cp.price_id, 10, '0'))
WHERE cp.del_flag='0' AND cp.create_by='dualtest'
ORDER BY cp.customer_id, cp.material_id;

-- 全部回滚：测试客户价与迁移政策一并撤销
ROLLBACK;

-- 回滚后确认（应均为 0）
SELECT 'AFTER_ROLLBACK' AS status,
       (SELECT COUNT(*) FROM mk_customer_price WHERE create_by='dualtest') AS test_cust_price,
       (SELECT COUNT(*) FROM mk_price_policy WHERE create_by='dualtest') AS test_policy,
       (SELECT COUNT(*) FROM mk_price_policy WHERE price_type='4') AS type4_rows;
