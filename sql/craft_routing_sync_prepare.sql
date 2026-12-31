-- =====================================================================
-- 前置准备：pdm 产品档案 → 物料库成品映射
-- 工艺路线同步生产管控的前置条件：mms_route.product_id 必须是物料库ID。
-- 本脚本：为 pdm 产品档案（CP- 开头成品）在物料库补建对应成品物料并回填 material_id。
-- 幂等：按 material_code 判重；仅处理 material_id 为空的产品档案。
-- =====================================================================

-- 一、物料库补建成品（成品类型=1，与产品档案同名同码同单位同规格）
INSERT INTO wms_material (material_code, material_name, material_type, spec_model, unit, status, del_flag, create_by, create_time, remark)
SELECT p.product_code, p.material_name, '1', IFNULL(p.spec_model, ''), IFNULL(p.unit, '件'), '0', '0', 'admin', NOW(),
       CONCAT('产品设计产品档案联动：', p.product_code)
FROM pdm_product p
WHERE p.del_flag = '0' AND p.material_id IS NULL
  AND NOT EXISTS (SELECT 1 FROM wms_material w WHERE w.material_code = p.product_code AND w.del_flag = '0');

-- 二、物料库已有同码物料时直接复用；新补建的回填 material_id
UPDATE pdm_product p
JOIN wms_material w ON w.material_code = p.product_code AND w.del_flag = '0'
SET p.material_id = w.material_id
WHERE p.del_flag = '0' AND p.material_id IS NULL;

-- 三、复核：产品档案应全部关联物料库
SELECT p.product_id, p.product_code, p.material_name, p.material_id,
       w.material_type, w.material_label
FROM pdm_product p
LEFT JOIN (SELECT material_id, material_type, material_name AS material_label FROM wms_material) w ON w.material_id = p.material_id
WHERE p.del_flag = '0';
