-- =============================================
-- 新增检验计量单位字典 (qms_measure_unit)
-- 用途：质检项管理-检验标准「计量单位」字段（检验项目/标准值的计量单位）
-- 注意：与物料库存单位字典 wms_unit（个/件/箱/kg 等库存口径）无关
-- 幂等：重复执行前先清除本字典旧数据
-- =============================================

-- 1. 字典类型（先清除可能存在的脏数据）
DELETE FROM sys_dict_type WHERE dict_type = 'qms_measure_unit';
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark) VALUES
('检验计量单位', 'qms_measure_unit', '0', 'admin', NOW(), '检验标准/检验项目的计量单位字典（标准值、实测值口径）');

-- 2. 字典数据（先清除可能存在的脏数据）
DELETE FROM sys_dict_data WHERE dict_type = 'qms_measure_unit';
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) VALUES
-- 长度/尺寸
(1,  'mm',    '1',  'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '毫米'),
(2,  'cm',    '2',  'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '厘米'),
(3,  'm',     '3',  'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '米'),
(4,  'μm',    '4',  'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '微米（薄膜厚度常用）'),
(5,  '丝',    '5',  'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '1丝=0.01mm（塑料薄膜行业常用）'),
-- 质量/重量
(6,  'g',     '6',  'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '克'),
(7,  'kg',    '7',  'qms_measure_unit', '', '', 'Y', '0', 'admin', NOW(), '千克'),
(8,  't',     '8',  'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '吨'),
-- 比例/比率
(9,  '%',     '9',  'qms_measure_unit', '', '', 'Y', '0', 'admin', NOW(), '百分比（含水率/伸长率/合格率等）'),
(10, '‰',     '10', 'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '千分比'),
-- 温度
(11, '℃',     '11', 'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '摄氏度'),
-- 时间
(12, 's',     '12', 'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '秒'),
(13, 'min',   '13', 'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '分钟'),
(14, 'h',     '14', 'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '小时'),
-- 力/强度/压力
(15, 'N',     '15', 'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '牛顿（拉断力/冲击力等）'),
(16, 'kN',    '16', 'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '千牛'),
(17, 'MPa',   '17', 'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '兆帕（拉伸强度等）'),
(18, 'kPa',   '18', 'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '千帕'),
(19, 'kgf',   '19', 'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '千克力'),
(20, 'gf',    '20', 'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '克力'),
-- 密度/克重
(21, 'g/cm³', '21', 'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '克每立方厘米（密度）'),
(22, 'g/m²',  '22', 'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '克每平方米（克重/面密度）'),
-- 体积/流量
(23, 'L',     '23', 'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '升'),
(24, 'mL',    '24', 'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '毫升'),
(25, 'L/min', '25', 'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '升每分钟（流量）'),
-- 角度
(26, '°',     '26', 'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '度（角度）'),
-- 化学/其他物性
(27, 'pH',    '27', 'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), 'pH值'),
(28, 'μS/cm', '28', 'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '微西门子每厘米（电导率）'),
(29, '目',    '29', 'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '目数（筛网/印刷网线）'),
(30, 'Shore A', '30', 'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '邵氏硬度A'),
(31, 'Shore D', '31', 'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '邵氏硬度D'),
-- 透光/光学
(32, 'Haze',  '32', 'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '雾度（%）口径记录'),
(33, 'cd/m²', '33', 'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '亮度单位'),
-- 计数类
(34, '次',    '34', 'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '次数（循环/冲击次数等）'),
(35, '个',    '35', 'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '个'),
(36, '件',    '36', 'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '件'),
(37, '卷',    '37', 'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '卷'),
(38, '条',    '38', 'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '条'),
(39, '层',    '39', 'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '层（复合膜层数等）'),
(40, '色',    '40', 'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '印刷色数'),
(41, '对',    '41', 'qms_measure_unit', '', '', 'N', '0', 'admin', NOW(), '对');

-- 3. 验证结果
SELECT '--- 检验计量单位字典类型 ---' AS info;
SELECT dict_name, dict_type, status FROM sys_dict_type WHERE dict_type = 'qms_measure_unit';

SELECT '--- 检验计量单位字典数据 ---' AS info;
SELECT dict_sort, dict_label, dict_value, dict_type FROM sys_dict_data WHERE dict_type = 'qms_measure_unit' ORDER BY dict_sort;
