-- ============================================================
-- 中博塑料 称重打标 P2 追加：物料档案维护皮重/参考长度
-- 背景：客户无产品管理模块（pdm_product 无数据），工单 product_id 实际为
--       wms_material.material_id；皮重/参考长度改在物料档案维护，
--       称重任务下发与判定取数改为 物料优先、产品档案兜底。
-- 幂等：条件式 ALTER，可重复执行
-- ============================================================

DELIMITER $$
DROP PROCEDURE IF EXISTS _add_wms_col $$
CREATE PROCEDURE _add_wms_col(IN tbl VARCHAR(64), IN col VARCHAR(64), IN ddl TEXT)
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns
                 WHERE table_schema = DATABASE() AND table_name = tbl AND column_name = col) THEN
    SET @s = CONCAT('ALTER TABLE `', tbl, '` ADD COLUMN ', ddl);
    PREPARE st FROM @s; EXECUTE st; DEALLOCATE PREPARE st;
  END IF;
END $$
DELIMITER ;

CALL _add_wms_col('wms_material', 'tare_weight',    "tare_weight    DECIMAL(10,3) DEFAULT NULL COMMENT '默认皮重kg(卷芯/纸管)，称重打标净重=毛重-皮重'");
CALL _add_wms_col('wms_material', 'nominal_length', "nominal_length DECIMAL(10,1) DEFAULT NULL COMMENT '参考长度m，随称重任务下发用于合格证打印'");

DROP PROCEDURE IF EXISTS _add_wms_col;

-- 存量物料初始化：与 PDM 产品档案对齐（无产品档案时为空，由业务在物料管理补录）
-- 验证
SELECT '--- 物料皮重字段 ---' AS info;
SELECT material_id, material_code, material_name, tare_weight, nominal_length
  FROM wms_material WHERE material_id = 9013;
