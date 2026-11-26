-- ============================================================
-- 价格政策合并功能 - 测试数据初始化（本地开发环境专用）
-- 日期：2026-11-26
-- 数据来源：用户提供的云南滇味鲜调味品有限公司销售清单照片
--           （客户「小货车主-钱美丽」，商品「老五香·4kg风味麻辣辣椒」2桶×50元）
-- 目的：验证「价格政策」页两个 Tab（政策列表 / 客户价目表）
--       及 type=4 客户商品价目价最高优先级取价链路
--
-- 原则：
--   1. 只增不删、不修改任何现有数据
--   2. 所有新增记录使用 90001+ 固定 ID 段 + TEST 标识，便于整体回滚
--   3. 幂等：可重复执行（依赖固定 ID + NOT EXISTS 判断）
--   4. 客户价（mk_customer_price）与政策（mk_price_policy type=4）成对写入，
--      与阶段2切流的双写机制保持一致
--
-- 回滚：见文件末尾 DELETE 语句（仅删 90001+ 段）
-- ============================================================

USE RUOYI_DWX;

-- ============================================================
-- 一、新增商品：图1「老五香·4kg风味麻辣辣椒」（成品，桶）
-- ============================================================
INSERT INTO wms_material
  (material_id, material_code, material_name, material_type, goods_category_id,
   spec_model, unit, barcode, safety_stock_min, safety_stock_max,
   cost_price, sale_price, status, del_flag, create_by, create_time, remark)
SELECT 90001, 'CP0090', '老五香风味麻辣辣椒', '2', NULL,
       '4kg/桶', '21', '6951234500090', 10.00, 200.00,
       35.00, 50.00, '0', '0', 'admin', NOW(), 'TEST-图1销售清单商品；单位21=桶'
WHERE NOT EXISTS (SELECT 1 FROM wms_material WHERE material_id = 90001);

-- ============================================================
-- 二、新增客户：图1「小货车主-钱美丽」（个人客户，陆良市场分类3）
-- ============================================================
INSERT INTO mk_customer
  (customer_id, customer_no, customer_name, customer_level, customer_source,
   customer_status, customer_type, category_id, address, contact_phone,
   first_contact_date, cooperation_date, total_amount, del_flag,
   create_by, create_time, remark)
SELECT 90001, 'KH0090', '小货车主-钱美丽', '3', '0',
       '2', '3', 3, '曲靖市陆良县青山工业园区', NULL,
       '2025-11-25', '2025-11-25', 100.00, '0',
       'admin', NOW(), 'TEST-图1销售清单客户；个人客户；陆良市场'
WHERE NOT EXISTS (SELECT 1 FROM mk_customer WHERE customer_id = 90001);

-- ============================================================
-- 三、客户商品价格（客户价目表 Tab 主数据，12 条）
--     覆盖：新增客户(90001) + 现有4客户(1/12/13/17) × 成品
--     其中 2 条锁定（price_locked=1），验证锁定不回写
-- ============================================================
INSERT INTO mk_customer_price
  (price_id, customer_id, material_id, default_price, effective_date,
   price_locked, status, del_flag, create_by, create_time, remark)
SELECT * FROM (
  SELECT 90001 AS price_id, 90001 AS customer_id, 90001 AS material_id, 50.00 AS default_price, '2025-11-25' AS effective_date, '1' AS price_locked, '0' AS status, '0' AS del_flag, 'admin' AS create_by, NOW() AS create_time, 'TEST-图1 老五香麻辣辣椒 2桶×50元（锁定）' AS remark UNION ALL
  SELECT 90002, 90001, 12, 13.00, '2025-11-25', '0', '0', '0', 'admin', NOW(), 'TEST-钱美丽-豆瓣酱' UNION ALL
  SELECT 90003, 90001, 13, 13.50, '2025-11-25', '0', '0', '0', 'admin', NOW(), 'TEST-钱美丽-香辣酱' UNION ALL
  SELECT 90004, 1, 12, 11.50, '2026-01-01', '0', '0', '0', 'admin', NOW(), 'TEST-师宗一中-豆瓣酱（对比现有type1=6.5）' UNION ALL
  SELECT 90005, 1, 13, 12.00, '2026-01-01', '1', '0', '0', 'admin', NOW(), 'TEST-师宗一中-香辣酱（锁定）' UNION ALL
  SELECT 90006, 1, 14, 10.80, '2026-01-01', '0', '0', '0', 'admin', NOW(), 'TEST-师宗一中-风味豆豉' UNION ALL
  SELECT 90007, 12, 12, 12.20, '2026-01-01', '0', '0', '0', 'admin', NOW(), 'TEST-曲靖二院-豆瓣酱' UNION ALL
  SELECT 90008, 12, 13, 12.80, '2026-01-01', '0', '0', '0', 'admin', NOW(), 'TEST-曲靖二院-香辣酱' UNION ALL
  SELECT 90009, 13, 15, 4.50, '2026-01-01', '0', '0', '0', 'admin', NOW(), 'TEST-粮油批发部-酱腌菜' UNION ALL
  SELECT 90010, 14, 12, 12.60, '2026-01-01', '0', '0', '0', 'admin', NOW(), 'TEST-同乐商贸-豆瓣酱' UNION ALL
  SELECT 90011, 17, 13, 13.80, '2026-01-01', '0', '0', '0', 'admin', NOW(), 'TEST-沃尔玛-香辣酱' UNION ALL
  SELECT 90012, 17, 14, 11.50, '2026-01-01', '0', '0', '0', 'admin', NOW(), 'TEST-沃尔玛-风味豆豉'
) t
WHERE NOT EXISTS (SELECT 1 FROM mk_customer_price WHERE price_id = t.price_id);

-- ============================================================
-- 四、价格政策 type=4（客户商品价目价，12 条）
--     与上表客户价一一对应，值为有效期 1900-01-01 ~ 2099-12-31
--     验证：与现有 type=1(cust=1,mat=1,6.5) / type=2(level=2,mat=2,5.8)
--           同客户同物料对比时，type=4 应最高优先级命中
-- ============================================================
INSERT INTO mk_price_policy
  (policy_id, policy_no, policy_name, price_type, customer_id, customer_level,
   price_locked, material_id, unit_price, start_date, end_date,
   status, del_flag, create_by, create_time, remark)
SELECT * FROM (
  SELECT 90001 AS policy_id, 'PP-TEST-4-001' AS policy_no, 'TEST-钱美丽-老五香麻辣辣椒' AS policy_name, '4' AS price_type, 90001 AS customer_id, NULL AS customer_level, '1' AS price_locked, 90001 AS material_id, 50.0000 AS unit_price, '1900-01-01' AS start_date, '2099-12-31' AS end_date, '0' AS status, '0' AS del_flag, 'admin' AS create_by, NOW() AS create_time, 'TEST-图1；type4最高优先级；锁定' AS remark UNION ALL
  SELECT 90002, 'PP-TEST-4-002', 'TEST-钱美丽-豆瓣酱', '4', 90001, NULL, '0', 12, 13.0000, '1900-01-01', '2099-12-31', '0', '0', 'admin', NOW(), 'TEST-type4客户商品价' UNION ALL
  SELECT 90003, 'PP-TEST-4-003', 'TEST-钱美丽-香辣酱', '4', 90001, NULL, '0', 13, 13.5000, '1900-01-01', '2099-12-31', '0', '0', 'admin', NOW(), 'TEST-type4客户商品价' UNION ALL
  SELECT 90004, 'PP-TEST-4-004', 'TEST-师宗一中-豆瓣酱', '4', 1, NULL, '0', 12, 11.5000, '1900-01-01', '2099-12-31', '0', '0', 'admin', NOW(), 'TEST-与现有type1(mat=1)不同物料；验证type4命中' UNION ALL
  SELECT 90005, 'PP-TEST-4-005', 'TEST-师宗一中-香辣酱', '4', 1, NULL, '1', 13, 12.0000, '1900-01-01', '2099-12-31', '0', '0', 'admin', NOW(), 'TEST-锁定type4' UNION ALL
  SELECT 90006, 'PP-TEST-4-006', 'TEST-师宗一中-风味豆豉', '4', 1, NULL, '0', 14, 10.8000, '1900-01-01', '2099-12-31', '0', '0', 'admin', NOW(), 'TEST-type4客户商品价' UNION ALL
  SELECT 90007, 'PP-TEST-4-007', 'TEST-曲靖二院-豆瓣酱', '4', 12, NULL, '0', 12, 12.2000, '1900-01-01', '2099-12-31', '0', '0', 'admin', NOW(), 'TEST-type4客户商品价' UNION ALL
  SELECT 90008, 'PP-TEST-4-008', 'TEST-曲靖二院-香辣酱', '4', 12, NULL, '0', 13, 12.8000, '1900-01-01', '2099-12-31', '0', '0', 'admin', NOW(), 'TEST-type4客户商品价' UNION ALL
  SELECT 90009, 'PP-TEST-4-009', 'TEST-粮油批发部-酱腌菜', '4', 13, NULL, '0', 15, 4.5000, '1900-01-01', '2099-12-31', '0', '0', 'admin', NOW(), 'TEST-type4客户商品价' UNION ALL
  SELECT 90010, 'PP-TEST-4-010', 'TEST-同乐商贸-豆瓣酱', '4', 14, NULL, '0', 12, 12.6000, '1900-01-01', '2099-12-31', '0', '0', 'admin', NOW(), 'TEST-type4客户商品价' UNION ALL
  SELECT 90011, 'PP-TEST-4-011', 'TEST-沃尔玛-香辣酱', '4', 17, NULL, '0', 13, 13.8000, '1900-01-01', '2099-12-31', '0', '0', 'admin', NOW(), 'TEST-type4客户商品价' UNION ALL
  SELECT 90012, 'PP-TEST-4-012', 'TEST-沃尔玛-风味豆豉', '4', 17, NULL, '0', 14, 11.5000, '1900-01-01', '2099-12-31', '0', '0', 'admin', NOW(), 'TEST-type4客户商品价'
) t
WHERE NOT EXISTS (SELECT 1 FROM mk_price_policy WHERE policy_id = t.policy_id);

-- 补充一条 type=1 客户专价，与 type=4 同客户(1)+同物料(13)，
-- 用于验证「type=4 优先级 > type=1」：取价应得 12.0000（type4）而非 8.0000（type1）
INSERT INTO mk_price_policy
  (policy_id, policy_no, policy_name, price_type, customer_id, customer_level,
   price_locked, material_id, unit_price, start_date, end_date,
   status, del_flag, create_by, create_time, remark)
SELECT 90020, 'PP-TEST-1-001', 'TEST-师宗一中-香辣酱-type1对比', '1', 1, NULL,
       '0', 13, 8.0000, '1900-01-01', '2099-12-31', '0', '0', 'admin', NOW(),
       'TEST-优先级对比：type1=8.0，同客户同物料type4=12.0，应取12.0'
WHERE NOT EXISTS (SELECT 1 FROM mk_price_policy WHERE policy_id = 90020);

-- ============================================================
-- 五、销售订单（2 单 + 明细），验证订单取价链路
--     订单1：模拟图1（客户90001 钱美丽，老五香麻辣辣椒 2桶×50=100）
--     订单2：师宗一中（客户1，豆瓣酱300×11.5 + 香辣酱200×12.0 = 5850）
-- ============================================================
INSERT INTO mk_order
  (order_id, order_no, customer_id, order_amount, shipped_qty, order_status,
   settle_type, del_flag, create_by, create_time, remark)
SELECT 90001, 'XS-TEST-20251125-004', 90001, 100.00, 2.0000, '3', '0', '0', 'admin', NOW(),
       'TEST-图1销售清单 XS-2025-11-25-004；钱美丽 老五香麻辣辣椒 2桶×50'
WHERE NOT EXISTS (SELECT 1 FROM mk_order WHERE order_id = 90001);

INSERT INTO mk_order_item
  (item_id, order_id, line_no, material_id, material_code, product_name, product_spec,
   unit, quantity, shipped_qty, unit_price, subtotal, create_time, remark)
SELECT 90001, 90001, 1, 90001, 'CP0090', '老五香风味麻辣辣椒', '4kg/桶',
       '21', 2.00, 2.00, 50.00, 100.00, NOW(), 'TEST-图1明细'
WHERE NOT EXISTS (SELECT 1 FROM mk_order_item WHERE item_id = 90001);

INSERT INTO mk_order
  (order_id, order_no, customer_id, order_amount, shipped_qty, order_status,
   settle_type, del_flag, create_by, create_time, remark)
SELECT 90002, 'XS-TEST-20261126-001', 1, 5850.00, 500.0000, '0', '0', '0', 'admin', NOW(),
       'TEST-师宗一中；豆瓣酱300×11.5 + 香辣酱200×12.0；验证type4取价'
WHERE NOT EXISTS (SELECT 1 FROM mk_order WHERE order_id = 90002);

INSERT INTO mk_order_item (item_id, order_id, line_no, material_id, material_code, product_name, unit, quantity, unit_price, subtotal, create_time, remark)
SELECT 90002, 90002, 1, 12, 'CP0001', '豆瓣酱', '18', 300.00, 11.50, 3450.00, NOW(), 'TEST-type4命中价11.5' UNION ALL
SELECT 90003, 90002, 2, 13, 'CP0002', '香辣酱', '18', 200.00, 12.00, 2400.00, NOW(), 'TEST-type4命中价12.0（压过type1=8.0）'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM mk_order_item WHERE item_id = 90002);

-- ============================================================
-- 六、成品库存（图1商品 + 主要成品，在成品库 warehouse_id=5）
--     food_batch + food_batch_stock 成对写入
-- ============================================================
INSERT INTO food_batch
  (batch_id, batch_code, material_id, material_code, source_type, source_bill_type,
   produce_date, receive_date, shelf_life_days, expire_date, qty, qty_unit,
   batch_status, expire_status, del_flag, create_by, create_time, remark)
SELECT * FROM (
  SELECT 90001 AS batch_id, 'B-TEST-001' AS batch_code, 90001 AS material_id, 'CP0090' AS material_code, '1' AS source_type, 'TEST' AS source_bill_type, '2025-11-20' AS produce_date, '2025-11-25' AS receive_date, 365 AS shelf_life_days, '2026-11-20' AS expire_date, 120.00 AS qty, '21' AS qty_unit, '1' AS batch_status, '1' AS expire_status, '0' AS del_flag, 'admin' AS create_by, NOW() AS create_time, 'TEST-图1老五香麻辣辣椒成品批次' AS remark UNION ALL
  SELECT 90002, 'B-TEST-002', 12, 'CP0001', '1', 'TEST', '2026-11-20', '2026-11-25', 365, '2027-11-20', 500.00, '18', '1', '1', '0', 'admin', NOW(), 'TEST-豆瓣酱成品批次' UNION ALL
  SELECT 90003, 'B-TEST-003', 13, 'CP0002', '1', 'TEST', '2026-11-20', '2026-11-25', 365, '2027-11-20', 400.00, '18', '1', '1', '0', 'admin', NOW(), 'TEST-香辣酱成品批次' UNION ALL
  SELECT 90004, 'B-TEST-004', 14, 'CP0003', '1', 'TEST', '2026-11-20', '2026-11-25', 365, '2027-11-20', 300.00, '18', '1', '1', '0', 'admin', NOW(), 'TEST-风味豆豉成品批次' UNION ALL
  SELECT 90005, 'B-TEST-005', 15, 'CP0004', '1', 'TEST', '2026-11-20', '2026-11-25', 365, '2027-11-20', 200.00, '17', '1', '1', '0', 'admin', NOW(), 'TEST-酱腌菜成品批次'
) t
WHERE NOT EXISTS (SELECT 1 FROM food_batch WHERE batch_id = t.batch_id);

INSERT INTO food_batch_stock
  (bs_id, material_id, warehouse_id, location_id, batch_id, qty, qty_locked, version, create_by, create_time)
SELECT * FROM (
  SELECT 90001 AS bs_id, 90001 AS material_id, 5 AS warehouse_id, 1 AS location_id, 90001 AS batch_id, 120.00 AS qty, 0.00 AS qty_locked, 0 AS version, 'admin' AS create_by, NOW() AS create_time UNION ALL
  SELECT 90002, 12, 5, 1, 90002, 500.00, 0.00, 0, 'admin', NOW() UNION ALL
  SELECT 90003, 13, 5, 1, 90003, 400.00, 0.00, 0, 'admin', NOW() UNION ALL
  SELECT 90004, 14, 5, 1, 90004, 300.00, 0.00, 0, 'admin', NOW() UNION ALL
  SELECT 90005, 15, 5, 1, 90005, 200.00, 0.00, 0, 'admin', NOW()
) t
WHERE NOT EXISTS (SELECT 1 FROM food_batch_stock WHERE bs_id = t.bs_id);

-- ============================================================
-- 七、验证查询
-- ============================================================
SELECT 'RESULT' AS s,
  (SELECT COUNT(*) FROM wms_material WHERE material_id >= 90001) AS new_material,
  (SELECT COUNT(*) FROM mk_customer WHERE customer_id >= 90001) AS new_customer,
  (SELECT COUNT(*) FROM mk_customer_price WHERE price_id >= 90001) AS cust_price,
  (SELECT COUNT(*) FROM mk_price_policy WHERE policy_id >= 90001) AS policy_type4,
  (SELECT COUNT(*) FROM mk_order WHERE order_id >= 90001) AS orders,
  (SELECT COUNT(*) FROM mk_order_item WHERE item_id >= 90001) AS order_items,
  (SELECT COUNT(*) FROM food_batch WHERE batch_id >= 90001) AS batch,
  (SELECT COUNT(*) FROM food_batch_stock WHERE bs_id >= 90001) AS batch_stock;

-- type=4 最高优先级验证：客户1+物料13，type4=12.0 应压过 type1=8.0
SELECT 'PRIORITY_CHECK' AS s,
       (SELECT unit_price FROM mk_price_policy WHERE price_type='4' AND customer_id=1 AND material_id=13 AND del_flag='0' ORDER BY policy_id DESC LIMIT 1) AS type4_price,
       (SELECT unit_price FROM mk_price_policy WHERE price_type='1' AND customer_id=1 AND material_id=13 AND del_flag='0' ORDER BY policy_id DESC LIMIT 1) AS type1_price,
       (SELECT default_price FROM mk_customer_price WHERE customer_id=1 AND material_id=13 AND del_flag='0' ORDER BY price_id DESC LIMIT 1) AS customer_price;

-- ============================================================
-- 回滚（仅删除本次 TEST 数据，不影响任何现有数据）：
-- DELETE FROM food_batch_stock WHERE bs_id BETWEEN 90001 AND 90010;
-- DELETE FROM food_batch WHERE batch_id BETWEEN 90001 AND 90010;
-- DELETE FROM mk_order_item WHERE item_id BETWEEN 90001 AND 90030;
-- DELETE FROM mk_order WHERE order_id BETWEEN 90001 AND 90010;
-- DELETE FROM mk_price_policy WHERE policy_id BETWEEN 90001 AND 90030;
-- DELETE FROM mk_customer_price WHERE price_id BETWEEN 90001 AND 90030;
-- DELETE FROM mk_customer WHERE customer_id BETWEEN 90001 AND 90010;
-- DELETE FROM wms_material WHERE material_id BETWEEN 90001 AND 90010;
-- ============================================================
