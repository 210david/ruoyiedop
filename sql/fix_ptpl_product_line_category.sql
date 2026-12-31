-- =============================================================
-- 方案 A：工艺参数模板「产品线」统一为产品分类（pdm_product_category.category_name）
-- 背景：产品线此前有三处来源且互不一致——
--   1) 模板页前端硬编码 ['姜粉','姜片','姜精油','日化']
--   2) 建表注释「姜粉/姜片/姜精油/日化」
--   3) 种子/手工数据实际填「软糖线」「烘焙线」
--   而工艺档案是经 产品(product.category_name) 关联模板的，
--   归一化字符串匹配脆弱。方案 A 后 product_line 一律存产品分类名，
--   与产品档案 category_name 同源，关联从模糊匹配变为精确相等。
-- 幂等：可重复执行；仅订正 product_line 为旧口径的行。
-- 执行范围：ruoyi_dtsp 库（DTSP 环境）。
-- =============================================================

-- 软糖线 → 果糕蜜饯类（姜汁软糖/姜黄软糖所在分类 901）
UPDATE pdm_craft_param_template
SET product_line = '果糕蜜饯类', update_by = 'admin', update_time = NOW()
WHERE product_line = '软糖线'
  AND EXISTS (SELECT 1 FROM pdm_product_category WHERE category_name = '果糕蜜饯类' AND del_flag = '0');

-- 烘焙线 → 酥饼烘焙类（云腿小酥饼/玫瑰花饼所在分类 902）
UPDATE pdm_craft_param_template
SET product_line = '酥饼烘焙类', update_by = 'admin', update_time = NOW()
WHERE product_line = '烘焙线'
  AND EXISTS (SELECT 1 FROM pdm_product_category WHERE category_name = '酥饼烘焙类' AND del_flag = '0');

-- 姜粉/姜片/姜精油/日化（旧硬编码口径）→ 就近映射到现有分类，未命中保持原值由人工确认
UPDATE pdm_craft_param_template
SET product_line = '果糕蜜饯类', update_by = 'admin', update_time = NOW()
WHERE product_line IN ('姜粉', '姜片', '姜精油', '日化')
  AND EXISTS (SELECT 1 FROM pdm_product_category WHERE category_name = '果糕蜜饯类' AND del_flag = '0');

-- 核对：执行后不应再有旧口径残留（期望返回 0 行）
SELECT template_no, template_name, product_line, process_name
FROM pdm_craft_param_template
WHERE product_line IN ('软糖线', '烘焙线', '姜粉', '姜片', '姜精油', '日化');
