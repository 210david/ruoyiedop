-- ============================================================
-- 修复商品表 unit 存了中文标签而非字典编码的历史数据
-- 现象：unit 字段存「袋」「瓶」等标签，字典编码实际是 17、18 等，
--       导致前端 unitLabel/dict-tag 查不到显示「-」。
-- 方案：按 sys_dict_data(wms_unit) 的 label→value 动态映射修正。
-- 幂等：已是编码的行 JOIN 不上，不受影响，可重复执行。
-- ============================================================

UPDATE wms_material m
JOIN sys_dict_data d
  ON d.dict_type = 'wms_unit'
 AND d.dict_label = m.unit
SET m.unit = d.dict_value;

-- 「公斤」在字典中的标签是 kg（value=3），单独映射
UPDATE wms_material SET unit = '3' WHERE unit = '公斤';

-- 自检：应返回 0 行（不再有标签形态的 unit）
SELECT 'still_bad' AS check_name, COUNT(*) AS bad_cnt
FROM wms_material m
WHERE m.del_flag = '0'
  AND m.unit IS NOT NULL
  AND NOT EXISTS (
    SELECT 1 FROM sys_dict_data d
    WHERE d.dict_type = 'wms_unit' AND d.dict_value = m.unit
  )
  AND m.unit NOT REGEXP '^[0-9]+$';
