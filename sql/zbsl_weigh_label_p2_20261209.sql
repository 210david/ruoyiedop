-- ============================================================
-- 中博塑料 称重打标-自动判定-合格证打印 P2 阶段 SQL
-- 依据：doc/中博塑料称重打标自动判定开发方案-2026-12-08.md §4/§4.1/§7
-- 执行前请先备份 qms_inspect_std / pdm_product / mms_finish_receipt
-- ============================================================

-- ---------- 1) 检验标准库扩展（复用 QMS，加 4 列承载物料关联与第二套公差） ----------
-- 条件式 ALTER：保证脚本幂等可重复执行
DELIMITER $$
DROP PROCEDURE IF EXISTS _add_col $$
CREATE PROCEDURE _add_col(IN tbl VARCHAR(64), IN col VARCHAR(64), IN ddl TEXT)
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns
                 WHERE table_schema = DATABASE() AND table_name = tbl AND column_name = col) THEN
    SET @s = CONCAT('ALTER TABLE `', tbl, '` ADD COLUMN ', ddl);
    PREPARE st FROM @s; EXECUTE st; DEALLOCATE PREPARE st;
  END IF;
END $$
DELIMITER ;

CALL _add_col('qms_inspect_std', 'material_id',  "material_id  BIGINT        DEFAULT NULL COMMENT '关联物料id(wms_material)，空=通用标准'");
CALL _add_col('qms_inspect_std', 'std_category', "std_category VARCHAR(16)   DEFAULT NULL COMMENT '标准类别: WEIGHT重量/SIZE尺寸/APPEAR外观'");
CALL _add_col('qms_inspect_std', 'gb_val_min',   "gb_val_min   DECIMAL(18,6) DEFAULT NULL COMMENT '国标下限(第二套公差)，空=同val_min'");
CALL _add_col('qms_inspect_std', 'gb_val_max',   "gb_val_max   DECIMAL(18,6) DEFAULT NULL COMMENT '国标上限，空=同val_max'");

SET @has_idx = (SELECT COUNT(*) FROM information_schema.statistics
                WHERE table_schema = DATABASE() AND table_name = 'qms_inspect_std' AND index_name = 'idx_std_material');
SET @sql_idx = IF(@has_idx = 0, 'ALTER TABLE `qms_inspect_std` ADD KEY idx_std_material (material_id, std_category)', 'SELECT 1');
PREPARE st FROM @sql_idx; EXECUTE st; DEALLOCATE PREPARE st;

-- ---------- 2) 产品皮重/参考长度 ----------
-- 皮重/参考长度维护入口：物料档案（wms_material，2026-12-09 调整；原 pdm_product 两列保留但不再使用）
CALL _add_col('wms_material', 'tare_weight',    "tare_weight    DECIMAL(10,3) DEFAULT 0 COMMENT '默认皮重kg(卷芯/纸管)，称重打标用'");
CALL _add_col('wms_material', 'nominal_length', "nominal_length DECIMAL(10,1) DEFAULT NULL COMMENT '参考长度m，称重打标用'");

-- ---------- 3) 完工入库单汇总字段 ----------
CALL _add_col('mms_finish_receipt', 'roll_qty',          "roll_qty          DECIMAL(10,0) DEFAULT NULL COMMENT '卷数(确认入库时按工单回写)'");
CALL _add_col('mms_finish_receipt', 'actual_net_weight', "actual_net_weight DECIMAL(18,3) DEFAULT NULL COMMENT '实际总净重kg(确认入库时按工单回写)'");

DROP PROCEDURE IF EXISTS _add_col;

-- ---------- 4) 称重工位设备表 ----------
CREATE TABLE IF NOT EXISTS `mms_device` (
  id BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY COMMENT '工位id',
  device_code VARCHAR(64) NOT NULL COMMENT '工位编码',
  device_name VARCHAR(64) NOT NULL COMMENT '工位名称',
  dept_id BIGINT COMMENT '所属部门/车间',
  scale_port VARCHAR(32) COMMENT '秤串口/COM',
  scale_baud INT DEFAULT 9600,
  scale_protocol VARCHAR(16) DEFAULT 'SICS' COMMENT 'SICS/CONTINUOUS',
  printer_ip VARCHAR(64) COMMENT '打印机IP',
  printer_port INT DEFAULT 9100,
  printer_lang VARCHAR(16) DEFAULT 'ZPL2' COMMENT 'ZPL2/TSPL',
  resource_id BIGINT COMMENT '绑定产能单元/机台(mms_resource)，装机时配置一次',
  label_template_id BIGINT COMMENT '默认标签模板id',
  online_status CHAR(1) DEFAULT '0' COMMENT '0离线 1在线',
  last_heartbeat DATETIME COMMENT '最后心跳时间',
  create_by VARCHAR(64) DEFAULT '' COMMENT '创建者',
  create_time DATETIME COMMENT '创建时间',
  update_by VARCHAR(64) DEFAULT '' COMMENT '更新者',
  update_time DATETIME COMMENT '更新时间',
  remark VARCHAR(500) DEFAULT NULL COMMENT '备注',
  del_flag CHAR(1) DEFAULT '0' COMMENT '删除标志',
  UNIQUE KEY uk_device (device_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='称重工位设备表';

-- ---------- 5) 标签模板表 ----------
CREATE TABLE IF NOT EXISTS `mms_label_template` (
  id BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY COMMENT '模板id',
  template_code VARCHAR(64) NOT NULL COMMENT '模板编码',
  template_name VARCHAR(64) NOT NULL COMMENT '模板名称',
  printer_lang VARCHAR(16) DEFAULT 'TSPL' COMMENT 'TSPL/ZPL',
  label_width_mm DECIMAL(6,1) COMMENT '标签宽mm',
  label_height_mm DECIMAL(6,1) COMMENT '标签高mm',
  content MEDIUMTEXT NOT NULL COMMENT '模板正文,变量用${field}',
  version INT DEFAULT 1 COMMENT '版本',
  status CHAR(1) DEFAULT '0' COMMENT '0正常 1停用',
  create_by VARCHAR(64) DEFAULT '' COMMENT '创建者',
  create_time DATETIME COMMENT '创建时间',
  update_by VARCHAR(64) DEFAULT '' COMMENT '更新者',
  update_time DATETIME COMMENT '更新时间',
  remark VARCHAR(500) DEFAULT NULL COMMENT '备注',
  del_flag CHAR(1) DEFAULT '0' COMMENT '删除标志',
  UNIQUE KEY uk_tpl (template_code, version)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='标签模板表';

-- ---------- 6) 卷级明细表（一卷一码核心表） ----------
CREATE TABLE IF NOT EXISTS `mms_roll` (
  id BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY COMMENT '卷id',
  roll_code VARCHAR(64) NOT NULL COMMENT '卷码(唯一)',
  finish_id BIGINT COMMENT '完工入库单id',
  work_order_id BIGINT NOT NULL COMMENT '工单id',
  batch_no VARCHAR(64) COMMENT '批次号',
  device_id BIGINT COMMENT '称重工位id',
  machine_no VARCHAR(32) COMMENT '机台号',
  shift_no VARCHAR(16) COMMENT '班次',
  operator VARCHAR(64) COMMENT '操作工',
  width_mm DECIMAL(10,2) COMMENT '宽度mm',
  thickness_mm DECIMAL(10,4) COMMENT '厚度mm',
  nominal_length DECIMAL(10,1) COMMENT '参考长度m',
  gross_weight DECIMAL(10,3) COMMENT '毛重kg(秤值)',
  tare_weight DECIMAL(10,3) COMMENT '皮重kg',
  net_weight DECIMAL(10,3) COMMENT '净重kg(后端计算)',
  weight_source CHAR(1) DEFAULT '1' COMMENT '1自动秤 2手工补录(需特批)',
  scale_no VARCHAR(32) COMMENT '秤编号',
  weighed_time DATETIME COMMENT '称重时间',
  standard_id BIGINT COMMENT '检验标准id(qms_inspect_std.std_id)',
  std_snapshot VARCHAR(256) COMMENT '判定时标准快照:标称/内控上下限/国标上下限/皮重',
  judge_result CHAR(1) DEFAULT '0' COMMENT '0待判 1合格 2超内控在国标内 3不合格',
  judge_deviation DECIMAL(10,3) COMMENT '净重-标称kg',
  judge_time DATETIME COMMENT '判定时间',
  dispose_type CHAR(1) DEFAULT NULL COMMENT '2让步接收 3返工 4报废 5复检通过',
  dispose_by VARCHAR(64) COMMENT '处置人',
  dispose_time DATETIME COMMENT '处置时间',
  print_auth_no VARCHAR(64) COMMENT '打印授权号(一次性)',
  auth_expire_at DATETIME COMMENT '授权号有效期',
  agent_seq VARCHAR(64) COMMENT 'Agent提交序号(幂等键组成部分)',
  print_status CHAR(1) DEFAULT '0' COMMENT '0未授权 1已授权 2已打印 3补打 4作废',
  print_count INT DEFAULT 0 COMMENT '打印次数',
  print_time DATETIME COMMENT '打印时间',
  label_template_id BIGINT COMMENT '标签模板id',
  status CHAR(1) DEFAULT '0' COMMENT '0待称重 1已称重 2已判定 3已打印 4已入库 5已付货 6已结算 9作废',
  inbound_time DATETIME COMMENT '入库时间',
  outbound_time DATETIME COMMENT '付货时间',
  create_by VARCHAR(64) DEFAULT '' COMMENT '创建者',
  create_time DATETIME COMMENT '创建时间',
  update_by VARCHAR(64) DEFAULT '' COMMENT '更新者',
  update_time DATETIME COMMENT '更新时间',
  remark VARCHAR(500) DEFAULT NULL COMMENT '备注',
  del_flag CHAR(1) DEFAULT '0' COMMENT '删除标志',
  UNIQUE KEY uk_roll_code (roll_code),
  KEY idx_work_order (work_order_id),
  KEY idx_status (status),
  KEY idx_weigh_idem (work_order_id, device_id, agent_seq)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='卷级明细表';

-- ---------- 7) 卷码单号规则（复用 mk_number_rule） ----------
INSERT INTO `mk_number_rule` (`rule_code`, `rule_name`, `prefix`, `date_format`, `reset_type`, `seq_length`, `seq_start`, `step`, `current_seq`, `current_date_str`, `connector`, `module`, `status`, `create_by`, `create_time`, `remark`)
SELECT 'mms_roll_code', '称重卷码', 'ROLL', 'yyyyMMdd', '1', 4, 1, 1, 0, '', '-', 'mms', '0', 'admin', NOW(), '中博称重打标卷码：ROLL-yyyyMMdd-4位流水（按日重置）'
WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code='mms_roll_code');

-- ---------- 8) 菜单与权限（挂在生产管理目录下；parent_id 请按现场实际目录调整） ----------
SET @parentId = (SELECT menu_id FROM sys_menu WHERE menu_name = '生产管理' AND parent_id = 0 LIMIT 1);
SET @parentId = IFNULL(@parentId, 0);

INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '卷明细管理', @parentId, 20, 'roll', 'mms/roll/index', 1, 0, 'C', '0', '0', 'mms:roll:list', 'list', 'admin', NOW(), '称重打标-卷明细菜单'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_name='卷明细管理' AND perms='mms:roll:list');

SET @rollMenu = (SELECT menu_id FROM sys_menu WHERE perms = 'mms:roll:list' LIMIT 1);
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT '卷明细查询', @rollMenu, 1, '#', '', 1, 0, 'F', '0', '0', 'mms:roll:query', '#', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='mms:roll:query');
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT '卷补打', @rollMenu, 2, '#', '', 1, 0, 'F', '0', '0', 'mms:roll:reprint', '#', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='mms:roll:reprint');
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT '卷作废', @rollMenu, 3, '#', '', 1, 0, 'F', '0', '0', 'mms:roll:void', '#', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='mms:roll:void');
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT '不合格处置', @rollMenu, 4, '#', '', 1, 0, 'F', '0', '0', 'mms:roll:dispose', '#', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='mms:roll:dispose');
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT '工位大屏', @parentId, 21, 'rollBoard', 'mms/roll/board', 1, 0, 'C', '0', '0', 'mms:roll:board', 'monitor', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='mms:roll:board');

-- ---------- 9) 默认标签模板初始化（方案 §8：统一 ZPL II 为红线，TSPL 留作备查） ----------
-- ZPL2 主模板：100mm x 60mm，203dpi（8 dots/mm）≈ 800x480 dots；^CI28 开启 UTF-8 中文
-- 变量由后端 renderLabel 替换：${spec} 规格 / ${class} 类别 / ${nominalW} 标称净重 /
--   ${netW} 实测净重 / ${len} 参考长度 / ${machine} 机台 / ${shift} 班次 / ${qc} 质检 /
--   ${date} 日期 / ${rollCode} 卷码
INSERT INTO mms_label_template (template_code, template_name, printer_lang, label_width_mm, label_height_mm, content, version, status, create_by, create_time, remark)
SELECT 'ZBSL_CERT', '中博合格证(默认)', 'ZPL2', 100.0, 60.0,
'^XA
^CI28
^PW800
^LL480
^LH8,0
^FO8,16^A0N,32,32^FD聚乙烯吹塑农用地面覆盖薄膜  合格证^FS
^FO8,76^A0N,26,26^FD规格:${spec}  标准:GB13735-2017  类别:${class}^FS
^FO8,126^A0N,26,26^FD净重:${nominalW}kg  实测:${netW}kg  长度:${len}m^FS
^FO8,176^A0N,26,26^FD机号:${machine}  ${shift}班  质检:${qc}  ${date}^FS
^FO8,240^BQN,2,5^FDQA,${rollCode}^FS
^FO480,240^BY2,3,90^BCN,90,Y,N,N^FD${rollCode}^FS
^XZ',
1, '0', 'admin', NOW(), '方案§8默认模板：预印卡片空白区补打可变字段；版式以实测卡片为准，QR/Code128 位置待版式重排后调整'
WHERE NOT EXISTS (SELECT 1 FROM mms_label_template WHERE template_code='ZBSL_CERT');

-- TSPL 备查模板（方案 §8 原文，停用状态：仅当打印机走 TSPL 仿真时参考，红线仍为 ZPL II）INSERT INTO mms_label_template (template_code, template_name, printer_lang, label_width_mm, label_height_mm, content, version, status, create_by, create_time, remark)
SELECT 'ZBSL_CERT_TSPL', '中博合格证(TSPL备查)', 'TSPL', 100.0, 60.0,
'SIZE 100 mm, 60 mm
GAP 2 mm, 0
DIRECTION 1
CLS
TEXT 8,6,"3",0,1,1,"聚乙烯吹塑农用地面覆盖薄膜  合格证"
TEXT 8,18,"3",0,1,1,"规格:${spec}  标准:GB13735-2017  类别:${class}"
TEXT 8,30,"3",0,1,1,"净重:${nominalW}kg  实测:${netW}kg  长度:${len}m"
TEXT 8,42,"3",0,1,1,"机号:${machine}  ${shift}班  质检:${qc}  ${date}"
QRCODE 8,52,L,6,M,0,"${rollCode}"
BARCODE 60,52,"128",52,1,0,2,2,"${rollCode}"
PRINT 1,1',
1, '1', 'admin', NOW(), '方案§8 TSPL 原文备份；默认走 ZPL II（ZBSL_CERT），换机不改模板'
WHERE NOT EXISTS (SELECT 1 FROM mms_label_template WHERE template_code='ZBSL_CERT_TSPL');

-- ---------- 10) 称重工位/标签模板管理菜单与权限 ----------
SET @deviceMenu = (SELECT menu_id FROM sys_menu WHERE menu_name = '称重工位' AND perms = 'mms:device:list' LIMIT 1);
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT '称重工位', @parentId, 22, 'device', 'mms/device/index', 1, 0, 'C', '0', '0', 'mms:device:list', 'server', 'admin', NOW()
WHERE @deviceMenu IS NULL;
SET @deviceMenu = (SELECT menu_id FROM sys_menu WHERE perms = 'mms:device:list' LIMIT 1);
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT '工位查询', @deviceMenu, 1, '#', '', 1, 0, 'F', '0', '0', 'mms:device:query', '#', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='mms:device:query');
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT '工位新增', @deviceMenu, 2, '#', '', 1, 0, 'F', '0', '0', 'mms:device:add', '#', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='mms:device:add');
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT '工位修改', @deviceMenu, 3, '#', '', 1, 0, 'F', '0', '0', 'mms:device:edit', '#', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='mms:device:edit');
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT '工位删除', @deviceMenu, 4, '#', '', 1, 0, 'F', '0', '0', 'mms:device:remove', '#', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='mms:device:remove');

SET @tplMenu = (SELECT menu_id FROM sys_menu WHERE menu_name = '标签模板' AND perms = 'mms:labelTemplate:list' LIMIT 1);
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT '标签模板', @parentId, 23, 'labelTemplate', 'mms/labeltemplate/index', 1, 0, 'C', '0', '0', 'mms:labelTemplate:list', 'documentation', 'admin', NOW()
WHERE @tplMenu IS NULL;
SET @tplMenu = (SELECT menu_id FROM sys_menu WHERE perms = 'mms:labelTemplate:list' LIMIT 1);
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT '模板查询', @tplMenu, 1, '#', '', 1, 0, 'F', '0', '0', 'mms:labelTemplate:query', '#', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='mms:labelTemplate:query');
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT '模板新增', @tplMenu, 2, '#', '', 1, 0, 'F', '0', '0', 'mms:labelTemplate:add', '#', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='mms:labelTemplate:add');
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT '模板修改', @tplMenu, 3, '#', '', 1, 0, 'F', '0', '0', 'mms:labelTemplate:edit', '#', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='mms:labelTemplate:edit');
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT '模板删除', @tplMenu, 4, '#', '', 1, 0, 'F', '0', '0', 'mms:labelTemplate:remove', '#', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='mms:labelTemplate:remove');

SET @rollMenu = (SELECT menu_id FROM sys_menu WHERE perms = 'mms:roll:list' LIMIT 1);
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT '卷明细导出', @rollMenu, 5, '#', '', 1, 0, 'F', '0', '0', 'mms:roll:export', '#', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='mms:roll:export');

SET @deviceMenu = (SELECT menu_id FROM sys_menu WHERE perms = 'mms:device:list' LIMIT 1);
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT '称重工位导出', @deviceMenu, 5, '#', '', 1, 0, 'F', '0', '0', 'mms:device:export', '#', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='mms:device:export');

SET @tplMenu2 = (SELECT menu_id FROM sys_menu WHERE perms = 'mms:labelTemplate:list' LIMIT 1);
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT '标签模板导出', @tplMenu2, 5, '#', '', 1, 0, 'F', '0', '0', 'mms:labelTemplate:export', '#', 'admin', NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE perms='mms:labelTemplate:export');
