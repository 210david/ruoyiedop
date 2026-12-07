-- ============================================================
-- 物料类型字典口径统一（2026-12-07）
-- 依据：生产环境 36.138.249.234:8084 字典管理已调整为 6 类口径
--       半成品=7 / 饮原材料=8 / 包装材料=9 / 劳保用品=10 / 成品=11 / 原蜜=12
-- 说明：前端"成品→商品分类/基本条码"联动按字典标签"成品"动态解析
--       （见 ruoyi-ui material/index.vue isFinishedProduct），与本口径一致
-- 幂等：可重复执行，先清理后插入
-- 适用：RUOYI_YHNY（本地）及生产库升级
-- ============================================================

DELETE FROM sys_dict_data WHERE dict_type = 'wms_material_type';

INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)
VALUES
(1, '半成品',   '7',  'wms_material_type', '', 'default', 'N', '0', 'admin', NOW(), NULL),
(2, '饮原材料', '8',  'wms_material_type', '', 'default', 'N', '0', 'admin', NOW(), NULL),
(3, '包装材料', '9',  'wms_material_type', '', 'default', 'N', '0', 'admin', NOW(), NULL),
(4, '劳保用品', '10', 'wms_material_type', '', 'default', 'N', '0', 'admin', NOW(), NULL),
(5, '成品',     '11', 'wms_material_type', '', 'default', 'N', '0', 'admin', NOW(), '成品类型：商品分类必填，基本条码选填'),
(6, '原蜜',     '12', 'wms_material_type', '', 'default', 'N', '0', 'admin', NOW(), NULL);

-- 记录版本
INSERT INTO sys_db_version (script_name, script_version, applied_at, applied_by)
VALUES ('upgrade_20261207_material_type_dict.sql', '20261207_YHNY_DICT1', NOW(), 'root@localhost');
