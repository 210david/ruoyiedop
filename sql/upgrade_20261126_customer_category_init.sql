-- 2026-11-26 按管家婆辉煌II TOP 截图初始化客户区域分类（幂等：同父同名已存在则跳过）
-- 扁平结构：全部挂 parent_id=0 顶级，与商品分类维护页一致的展示方式
USE RUOYI_DWX;

INSERT INTO mk_customer_category (parent_id, category_name, order_num, status, del_flag, create_by, create_time)
SELECT 0, t.name, t.ord, '0', '0', 'admin', NOW() FROM (
  SELECT '滇西南市场' AS name, 1 AS ord UNION ALL
  SELECT '陆良市场', 2 UNION ALL
  SELECT '楚雄市场', 3 UNION ALL
  SELECT '曲靖市场', 4 UNION ALL
  SELECT '昆明市场', 5 UNION ALL
  SELECT '原料公司采购', 6 UNION ALL
  SELECT '嵩明市场', 7 UNION ALL
  SELECT '个旧市场', 8 UNION ALL
  SELECT '临沧市场', 9 UNION ALL
  SELECT '保山市场', 10 UNION ALL
  SELECT '文山市场', 11 UNION ALL
  SELECT '泸西市场', 12 UNION ALL
  SELECT '贵州兴义', 13 UNION ALL
  SELECT '建水市场', 14 UNION ALL
  SELECT '石林市场', 15 UNION ALL
  SELECT '师宗市场', 16 UNION ALL
  SELECT '大理市场', 17
) t
WHERE NOT EXISTS (SELECT 1 FROM mk_customer_category c WHERE c.parent_id=0 AND c.category_name=t.name AND c.del_flag='0');
