-- =============================================================
-- 阶段2切流功能验证（全部 ROLLBACK，不留痕）
-- 验证新增 Mapper SQL 可执行、type=4 置顶优先级、回写改道与锁定语义
-- 前置：阶段1迁移脚本已执行（price_locked 字段已存在）
-- =============================================================

USE RUOYI_DWX;
START TRANSACTION;

-- 1. 构造旧表镜像记录（模拟页面新增客户商品价格）
INSERT INTO mk_customer_price (customer_id, material_id, default_price, effective_date, price_locked, status, create_by, create_time)
VALUES (12, 5, 20.00, '2026-01-01', '0', '0', 'cutflowtest', NOW());

-- 2. 模拟 syncType4Price 新建（对应 insertType4Policy）
INSERT INTO mk_price_policy (policy_no, policy_name, price_type, customer_id, customer_level,
    material_id, unit_price, start_date, end_date, status, del_flag, price_locked, create_by, create_time, remark)
VALUES ('PPTESTCUT001', '客户商品价目价', '4', 12, NULL, 5, 20.0000,
        '1900-01-01', '2099-12-31', '0', '0', '0', 'cutflowtest', NOW(), '阶段2切流同步创建');

-- 3. 验证 selectType4Price：type4 取价 SQL 可执行且命中
SELECT 'SELECT_TYPE4' AS check_point, policy_no, unit_price, price_locked
FROM mk_price_policy p
WHERE p.del_flag = '0' AND p.status = '0' AND p.price_type = '4'
  AND p.customer_id = 12 AND p.material_id = 5
  AND p.start_date <= CURDATE() AND p.end_date >= CURDATE()
ORDER BY p.policy_id DESC LIMIT 1;

-- 4. 验证 type=4 优先级高于 type=1（客户1+物料1 现有 type1 政策 6.50）
INSERT INTO mk_price_policy (policy_no, policy_name, price_type, customer_id, customer_level,
    material_id, unit_price, start_date, end_date, status, del_flag, price_locked, create_by, create_time, remark)
VALUES ('PPTESTCUT002', '客户商品价目价', '4', 1, NULL, 1, 30.0000,
        '1900-01-01', '2099-12-31', '0', '0', '0', 'cutflowtest', NOW(), '阶段2切流同步创建');

SELECT 'PRIORITY_CHECK' AS check_point,
    (SELECT unit_price FROM mk_price_policy WHERE price_type='4' AND customer_id=1 AND material_id=1
      AND del_flag='0' AND status='0' AND start_date<=CURDATE() AND end_date>=CURDATE()
      ORDER BY policy_id DESC LIMIT 1) AS type4_price,
    (SELECT unit_price FROM mk_price_policy WHERE price_type='1' AND customer_id=1 AND material_id=1
      AND del_flag='0' AND status='0' AND start_date<=CURDATE() AND end_date>=CURDATE()
      ORDER BY policy_id DESC LIMIT 1) AS type1_price;
-- 期望：type4_price=30.0000（applyPrice 将其置于 type1 之前，故新取价=30）

-- 5. 模拟 writeback 改道：20 -> 22（对应 updateType4Policy）
UPDATE mk_price_policy SET unit_price = 22.0000, update_by = 'cutflowtest', update_time = sysdate()
WHERE policy_no = 'PPTESTCUT001';
UPDATE mk_customer_price SET default_price = 22.00, update_by = 'cutflowtest', update_time = sysdate()
WHERE customer_id = 12 AND material_id = 5;

SELECT 'AFTER_WRITEBACK' AS check_point,
    (SELECT unit_price FROM mk_price_policy WHERE policy_no='PPTESTCUT001') AS type4_price,
    (SELECT default_price FROM mk_customer_price WHERE customer_id=12 AND material_id=5) AS legacy_price;
-- 期望：两表均为 22，取价走 type4 拿到新价，回写链路未断

-- 6. 验证 selectType4ForSync（含已删除，用于 upsert 判断）
SELECT 'SYNC_LOOKUP' AS check_point, policy_id, del_flag, price_locked, unit_price
FROM mk_price_policy p
WHERE p.price_type = '4' AND p.customer_id = 12 AND p.material_id = 5
ORDER BY p.policy_id DESC LIMIT 1;

-- 7. 验证价格锁定语义（锁定后 Java 层跳过回写，这里确认锁定值可读且可同步）
UPDATE mk_price_policy SET price_locked = '1' WHERE policy_no = 'PPTESTCUT001';
UPDATE mk_customer_price SET default_price = 22.00, price_locked = '1' WHERE customer_id = 12 AND material_id = 5;
SELECT 'LOCKED_CHECK' AS check_point, price_locked FROM mk_price_policy WHERE policy_no = 'PPTESTCUT001';

-- 全部回滚
ROLLBACK;

SELECT 'AFTER_ROLLBACK' AS check_point,
    (SELECT COUNT(*) FROM mk_price_policy WHERE create_by='cutflowtest') AS test_policy,
    (SELECT COUNT(*) FROM mk_customer_price WHERE create_by='cutflowtest') AS test_custprice,
    (SELECT unit_price FROM mk_price_policy WHERE policy_no='PP202610140001') AS type1_unchanged;
-- 期望：test_policy=0, test_custprice=0, type1_unchanged=6.5000
