-- 2026-11-26 按管家婆辉煌II TOP截图初始化一级商品分类（幂等：同父同名已存在则跳过）
-- 根节点: id=1 全部商品; 「蘸碟·香辣酱」已建(id=3, order_num=1), 下方序号1..32 依次排 order_num=2..33
USE RUOYI_DWX;

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '五香酸菜', 2, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='五香酸菜' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '香辣五香豆瓣', 3, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='香辣五香豆瓣' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '排骨五香香辣酱', 4, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='排骨五香香辣酱' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '火锅底酱', 5, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='火锅底酱' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '野生料', 6, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='野生料' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '其他', 7, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='其他' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '单蘸·烧酱', 8, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='单蘸·烧酱' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '万家腊红油辣酱', 9, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='万家腊红油辣酱' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '剁椒·风味蘸', 10, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='剁椒·风味蘸' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '香辣五·五香香辣蘸', 11, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='香辣五·五香香辣蘸' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '香辣五·香菜·麻辣香料', 12, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='香辣五·香菜·麻辣香料' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '单蘸·干碟蘸', 13, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='单蘸·干碟蘸' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '单蘸·烧烤蘸', 14, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='单蘸·烧烤蘸' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '单蘸·水碟蘸', 15, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='单蘸·水碟蘸' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '单蘸·麻味蘸', 16, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='单蘸·麻味蘸' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '单蘸·泰国酸辣', 17, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='单蘸·泰国酸辣' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '香辣五·大蒜蘸', 18, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='香辣五·大蒜蘸' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '椒木五·南辣拌', 19, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='椒木五·南辣拌' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '椒木五·有辣·生辣', 20, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='椒木五·有辣·生辣' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '椒木五·口口香·麻辣', 21, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='椒木五·口口香·麻辣' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '椒木五·红油辣', 22, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='椒木五·红油辣' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '椒木五·豌豆酱', 23, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='椒木五·豌豆酱' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '椒木五·酸汤酱香酱', 24, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='椒木五·酸汤酱香酱' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '椒木·蘸', 25, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='椒木·蘸' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '椒木·木姜子', 26, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='椒木·木姜子' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '龙方·五阳', 27, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='龙方·五阳' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '椒木五·鸡枞蘸', 28, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='椒木五·鸡枞蘸' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '千金', 29, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='千金' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '辣辣', 30, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='辣辣' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '干碟·辣椒菜', 31, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='干碟·辣椒菜' AND del_flag='0');

INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 1, '香辣五香香辣香', 32, '0', '0', 'admin', NOW() FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id=1 AND category_name='香辣五香香辣香' AND del_flag='0');
