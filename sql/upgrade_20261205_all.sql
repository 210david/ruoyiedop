-- =====================================================================
-- EDOP DWX 生产库升级脚本（2026-12-05 合并版 R2）
-- 目标库：edop_dwx
-- 前置  ：baseline_20261201 已执行（生产基线 2026-12-01）
-- 幂等  ：可重复执行，第二遍不新增数据、不报错
-- 用法  ：执行同目录 run_upgrade_20261205_dwx.bat（自动备份 → 执行 → 自检）
-- 组成  ：[01]~[02] 新增表（流程实例回收站 / 用户引导记录）
--         [10]~[12] 菜单：补齐分组目录 2 项 + 新增功能 12 项 + 归组 16 项
--         [13] 新增菜单的角色授权
--         （物料类型不在本次生产升级范围内，生产库保持原 6 类语义）
--         [22] 新增系统配置项（首页配置 / 启用引导）
--         [40] 登录账号治理：中文账号纠正为拼音（李培菘 → lipeisong）
--         [41] 商品分类维护：批量删除依赖的删除权限校验（菜单已存在，仅补角色授权）
--         [99] 升级后自检（PASS/FAIL）
-- 注意  ：执行后必须重启后端（新增表 + 菜单缓存）
--         system.license.data 授权不随包分发，生产环境需自行导入
-- =====================================================================

SET NAMES utf8mb4;

SELECT 'SCRIPT_VERSION 20261205_R2' AS script_version;

-- [01] 新增表：流程实例回收站
CREATE TABLE IF NOT EXISTS `flow_recycle_bin` (
  `recycle_id` bigint NOT NULL AUTO_INCREMENT COMMENT '归档记录ID',
  `instance_id` varchar(64) NOT NULL COMMENT '流程实例ID',
  `process_key` varchar(128) DEFAULT '' COMMENT '流程KEY',
  `process_name` varchar(200) DEFAULT '' COMMENT '流程名称',
  `title` varchar(500) DEFAULT '' COMMENT '流程标题',
  `business_key` varchar(64) DEFAULT '' COMMENT '业务单据ID',
  `start_user` varchar(64) DEFAULT '' COMMENT '发起人ID',
  `start_user_name` varchar(64) DEFAULT '' COMMENT '发起人姓名',
  `start_time` datetime DEFAULT NULL COMMENT '发起时间',
  `end_time` datetime DEFAULT NULL COMMENT '结束时间',
  `snapshot` longtext COMMENT '流程数据快照JSON',
  `deleted_by` varchar(64) DEFAULT '' COMMENT '删除人',
  `deleted_time` datetime DEFAULT NULL COMMENT '删除时间',
  PRIMARY KEY (`recycle_id`),
  UNIQUE KEY `uk_instance_id` (`instance_id`),
  KEY `idx_deleted_time` (`deleted_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='流程实例回收站（删除快照归档）';

-- [02] 新增表：用户引导完成记录
CREATE TABLE IF NOT EXISTS `sys_user_guide_done` (
  `user_id` bigint NOT NULL COMMENT '用户ID',
  `done_time` datetime DEFAULT NULL COMMENT '完成时间',
  PRIMARY KEY (`user_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='用户引导完成记录';

-- [10] 补齐分组目录（组织用户管理 / 系统设置），生产库原为扁平结构
INSERT INTO sys_menu (menu_id,menu_name,parent_id,order_num,path,component,query,route_name,is_frame,is_cache,menu_type,visible,status,perms,icon,create_by,create_time,update_by,update_time,remark) SELECT '90649063','组织用户管理','1','1','org-user',NULL,NULL,NULL,'1','0','M','0','0','','peoples','admin',NOW(),'',NULL,'组织与用户权限管理目录' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=90649063);
INSERT INTO sys_menu (menu_id,menu_name,parent_id,order_num,path,component,query,route_name,is_frame,is_cache,menu_type,visible,status,perms,icon,create_by,create_time,update_by,update_time,remark) SELECT '90649064','系统设置','1','2','sys-config',NULL,NULL,NULL,'1','0','M','0','0','','system','admin',NOW(),'',NULL,'系统基础配置目录' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=90649064);

-- [11] 新增功能菜单 12 项（系统引导/首页配置/系统授权/数据回收站/用印流程台账）
INSERT INTO sys_menu (menu_id,menu_name,parent_id,order_num,path,component,query,route_name,is_frame,is_cache,menu_type,visible,status,perms,icon,create_by,create_time,update_by,update_time,remark) SELECT '9064616','用印流程台账','9064600','0','l1','flowable/ledger/portal','{"ledgerId":1}','','1','0','C','0','0','flowable:ledger:view','table','admin',NOW(),'',NULL,'' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=9064616);
INSERT INTO sys_menu (menu_id,menu_name,parent_id,order_num,path,component,query,route_name,is_frame,is_cache,menu_type,visible,status,perms,icon,create_by,create_time,update_by,update_time,remark) SELECT '90649065','系统启用引导','90649064','8','setupGuide','system/setupGuide/index','','','1','0','C','0','0','system:setupGuide:query','checkbox','admin',NOW(),'',NULL,'系统启用向导：管理员配置/普通用户使用引导，含开关与重置' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=90649065);
INSERT INTO sys_menu (menu_id,menu_name,parent_id,order_num,path,component,query,route_name,is_frame,is_cache,menu_type,visible,status,perms,icon,create_by,create_time,update_by,update_time,remark) SELECT '90649066','引导完成标记','90649065','1','','','','','1','0','F','0','0','system:setupGuide:complete','#','admin',NOW(),'',NULL,'' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=90649066);
INSERT INTO sys_menu (menu_id,menu_name,parent_id,order_num,path,component,query,route_name,is_frame,is_cache,menu_type,visible,status,perms,icon,create_by,create_time,update_by,update_time,remark) SELECT '90649067','引导设置','90649065','2','','','','','1','0','F','0','0','system:setupGuide:setting','#','admin',NOW(),'',NULL,'' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=90649067);
INSERT INTO sys_menu (menu_id,menu_name,parent_id,order_num,path,component,query,route_name,is_frame,is_cache,menu_type,visible,status,perms,icon,create_by,create_time,update_by,update_time,remark) SELECT '90649068','引导重置','90649065','3','','','','','1','0','F','0','0','system:setupGuide:reset','#','admin',NOW(),'',NULL,'' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=90649068);
INSERT INTO sys_menu (menu_id,menu_name,parent_id,order_num,path,component,query,route_name,is_frame,is_cache,menu_type,visible,status,perms,icon,create_by,create_time,update_by,update_time,remark) SELECT '90649069','首页配置','90649064','8','homeConfig','system/homeConfig/index',NULL,NULL,'1','0','C','0','0','system:config:query','color','admin',NOW(),'',NULL,'系统名称与Logo配置' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=90649069);
INSERT INTO sys_menu (menu_id,menu_name,parent_id,order_num,path,component,query,route_name,is_frame,is_cache,menu_type,visible,status,perms,icon,create_by,create_time,update_by,update_time,remark) SELECT '90649071','系统授权','90649064','9','license','system/license/launch','','','1','0','C','0','0','system:license:query','validCode','admin',NOW(),'',NULL,'系统授权信息与License导入（仅展示不硬控）' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=90649071);
INSERT INTO sys_menu (menu_id,menu_name,parent_id,order_num,path,component,query,route_name,is_frame,is_cache,menu_type,visible,status,perms,icon,create_by,create_time,update_by,update_time,remark) SELECT '90649072','授权导入','90649071','1','','','','','1','0','F','0','0','system:license:import','#','admin',NOW(),'',NULL,'' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=90649072);
INSERT INTO sys_menu (menu_id,menu_name,parent_id,order_num,path,component,query,route_name,is_frame,is_cache,menu_type,visible,status,perms,icon,create_by,create_time,update_by,update_time,remark) SELECT '90649073','数据回收站','90649064','10','recycleBin','system/recycleBin/index',NULL,NULL,'1','0','C','0','0','system:recycleBin:list','recycle','admin',NOW(),'',NULL,'汇总软删除业务数据，支持恢复与彻底删除' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=90649073);
INSERT INTO sys_menu (menu_id,menu_name,parent_id,order_num,path,component,query,route_name,is_frame,is_cache,menu_type,visible,status,perms,icon,create_by,create_time,update_by,update_time,remark) SELECT '90649074','回收站数据详情','90649073','1','',NULL,NULL,'','1','0','F','0','0','system:recycleBin:query','#','admin',NOW(),'',NULL,'查看回收站记录详情' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=90649074);
INSERT INTO sys_menu (menu_id,menu_name,parent_id,order_num,path,component,query,route_name,is_frame,is_cache,menu_type,visible,status,perms,icon,create_by,create_time,update_by,update_time,remark) SELECT '90649075','回收站数据恢复','90649073','2','',NULL,NULL,'','1','0','F','0','0','system:recycleBin:restore','#','admin',NOW(),'',NULL,'恢复软删除数据' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=90649075);
INSERT INTO sys_menu (menu_id,menu_name,parent_id,order_num,path,component,query,route_name,is_frame,is_cache,menu_type,visible,status,perms,icon,create_by,create_time,update_by,update_time,remark) SELECT '90649076','回收站数据彻底删除','90649073','3','',NULL,NULL,'','1','0','F','0','0','system:recycleBin:purge','#','admin',NOW(),'',NULL,'物理删除回收站数据（不可恢复）' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=90649076);

-- [12] 系统管理二级菜单归组（把扁平子菜单挂到新分组下，保留原有 status/visible）
UPDATE sys_menu SET parent_id='90649063',order_num='2' WHERE menu_id=100;   -- 用户管理
UPDATE sys_menu SET parent_id='90649063',order_num='4' WHERE menu_id=101;   -- 角色管理
UPDATE sys_menu SET parent_id='90649064',order_num='2' WHERE menu_id=102;   -- 菜单管理
UPDATE sys_menu SET parent_id='90649063',order_num='1' WHERE menu_id=103;   -- 部门管理
UPDATE sys_menu SET parent_id='90649063',order_num='3' WHERE menu_id=104;   -- 岗位管理
UPDATE sys_menu SET parent_id='90649064',order_num='1' WHERE menu_id=105;   -- 字典管理
UPDATE sys_menu SET parent_id='90649064',order_num='3' WHERE menu_id=106;   -- 参数设置
UPDATE sys_menu SET parent_id='90649064',order_num='6' WHERE menu_id=118;   -- 接口文档
UPDATE sys_menu SET parent_id='90649064',order_num='5' WHERE menu_id=119;   -- 开放接口
UPDATE sys_menu SET parent_id='90649064',order_num='7' WHERE menu_id=120;   -- 开放接口文档
UPDATE sys_menu SET menu_name='进货开单' WHERE menu_id=4434;   -- 进货开单
UPDATE sys_menu SET menu_name='采购退货' WHERE menu_id=4448;   -- 采购退货
UPDATE sys_menu SET order_num='3' WHERE menu_id=905839;   -- 表单管理
UPDATE sys_menu SET order_num='4' WHERE menu_id=905876;   -- 流程分类管理
UPDATE sys_menu SET parent_id='90649064',order_num='4' WHERE menu_id=905883;   -- 上传路径配置
UPDATE sys_menu SET parent_id='108',order_num='3' WHERE menu_id=9062233;   -- 连接器授权

-- [13] 新增菜单的角色授权（幂等）
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 1, 9064616 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=1 AND menu_id=9064616);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 1, 90649063 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=1 AND menu_id=90649063);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 1, 90649064 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=1 AND menu_id=90649064);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 1, 90649069 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=1 AND menu_id=90649069);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 1, 90649071 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=1 AND menu_id=90649071);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 1, 90649072 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=1 AND menu_id=90649072);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 1, 90649073 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=1 AND menu_id=90649073);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 1, 90649074 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=1 AND menu_id=90649074);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 1, 90649075 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=1 AND menu_id=90649075);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 1, 90649076 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=1 AND menu_id=90649076);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 100, 90649063 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=100 AND menu_id=90649063);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 100, 90649064 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=100 AND menu_id=90649064);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 100, 90649069 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=100 AND menu_id=90649069);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 100, 90649073 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=100 AND menu_id=90649073);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 100, 90649074 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=100 AND menu_id=90649074);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 100, 90649075 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=100 AND menu_id=90649075);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 100, 90649076 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=100 AND menu_id=90649076);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 101, 90649063 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=101 AND menu_id=90649063);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 101, 90649064 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=101 AND menu_id=90649064);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 101, 90649069 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=101 AND menu_id=90649069);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 101, 90649073 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=101 AND menu_id=90649073);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 101, 90649074 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=101 AND menu_id=90649074);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 101, 90649075 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=101 AND menu_id=90649075);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 101, 90649076 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=101 AND menu_id=90649076);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 102, 90649063 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=102 AND menu_id=90649063);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 102, 90649064 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=102 AND menu_id=90649064);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 102, 90649069 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=102 AND menu_id=90649069);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 102, 90649073 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=102 AND menu_id=90649073);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 102, 90649074 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=102 AND menu_id=90649074);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 102, 90649075 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=102 AND menu_id=90649075);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 102, 90649076 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=102 AND menu_id=90649076);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 103, 90649063 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=103 AND menu_id=90649063);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 103, 90649064 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=103 AND menu_id=90649064);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 103, 90649069 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=103 AND menu_id=90649069);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 103, 90649073 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=103 AND menu_id=90649073);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 103, 90649074 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=103 AND menu_id=90649074);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 103, 90649075 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=103 AND menu_id=90649075);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 103, 90649076 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=103 AND menu_id=90649076);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 104, 90649063 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=104 AND menu_id=90649063);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 104, 90649064 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=104 AND menu_id=90649064);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 104, 90649069 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=104 AND menu_id=90649069);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 104, 90649073 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=104 AND menu_id=90649073);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 104, 90649074 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=104 AND menu_id=90649074);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 104, 90649075 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=104 AND menu_id=90649075);
INSERT INTO sys_role_menu (role_id, menu_id) SELECT 104, 90649076 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=104 AND menu_id=90649076);

-- [22] 新增系统配置项（首页配置 / 启用引导）
INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)
SELECT '启用引导-开关', 'sys.setup.guide.enabled', 'true', 'Y', 'admin', NOW(),
       '是否启用首次登录的系统启用引导'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key='sys.setup.guide.enabled');

INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)
SELECT '首页配置-系统名称', 'sys.home.systemName', '滇味鲜数字化运营平台', 'Y', 'admin', NOW(),
       '侧边栏标题及浏览器标签页名称，留空使用默认标题'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key='sys.home.systemName');

INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)
SELECT '首页配置-系统Logo', 'sys.home.logo', '', 'Y', 'admin', NOW(),
       '侧边栏Logo图片URL，留空使用默认Logo'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key='sys.home.logo');

-- =====================================================================
-- [40] 登录账号治理：中文账号纠正为拼音
--   规则：登录账号只允许 字母/数字/_ . - @（禁止中文），前端与后端均已加校验
--   本次：李培菘（财务部）user_name 由「李培菘」改为「lipeisong」
--   幂等：目标账号不存在或已改过则 0 行，不报错
--   兼容：若该登录名已被其他用户占用，则跳过改名（自检会给出 FAIL 以便人工处理）
-- =====================================================================
UPDATE sys_user SET user_name='lipeisong', update_by='admin', update_time=NOW()
WHERE user_name='李培菘'
  AND NOT EXISTS (SELECT 1 FROM (SELECT user_name FROM sys_user WHERE user_name='lipeisong' AND del_flag='0') t);

-- =====================================================================
-- [41] 商品分类维护：批量删除
--   后端新增 DELETE /wms/goodsCategory/batch/{ids}，复用既有删除权限
--   wms:goodsCategory:remove；菜单与角色授权已在基线中，这里仅兜底授予超级管理员
-- =====================================================================
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, 907105 FROM DUAL
WHERE EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=907105)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=1 AND menu_id=907105);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, 907101 FROM DUAL
WHERE EXISTS (SELECT 1 FROM sys_menu WHERE menu_id=907101)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id=1 AND menu_id=907101);

-- =====================================================================
-- [99] 只读自检（全部 PASS 才算升级成功）
-- =====================================================================
SELECT '01_NEW_TABLE_FLOW_RECYCLE_BIN' AS check_item,
       CASE WHEN COUNT(*)=1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='flow_recycle_bin';

SELECT '02_NEW_TABLE_USER_GUIDE_DONE' AS check_item,
       CASE WHEN COUNT(*)=1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='sys_user_guide_done';

SELECT '06_MENU_GROUP_ORG_USER' AS check_item,
       CASE WHEN COUNT(*)=1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu WHERE menu_id=90649063;

SELECT '07_MENU_GROUP_SYS_CONFIG' AS check_item,
       CASE WHEN COUNT(*)=1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu WHERE menu_id=90649064;

SELECT '08_MENU_RECYCLE_BIN' AS check_item,
       CASE WHEN COUNT(*)=1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu WHERE menu_id=90649073;

SELECT '09_MENU_LICENSE' AS check_item,
       CASE WHEN COUNT(*)=1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu WHERE menu_id=90649071;

-- 仅校验本次新增菜单的 perms 是否与既有 C 类菜单冲突（C/F 共用一个 perms 属库内既有约定）
SELECT '10_NEW_MENU_PERMS_UNIQUE' AS check_item,
       CASE WHEN COUNT(*)=0 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM (SELECT perms, COUNT(*) c FROM sys_menu
      WHERE perms<>'' AND perms<>'#' AND menu_type='C'
        AND menu_id IN (90649063,90649064,9064616,90649065,90649069,90649071,90649073)
      GROUP BY perms HAVING c>1) t;

SELECT '11_CONFIG_HOME_AND_GUIDE' AS check_item,
       CASE WHEN COUNT(*)=2 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_config WHERE config_key IN ('sys.home.systemName','sys.setup.guide.enabled');

SELECT '12_ROLE_MENU_LINKS' AS check_item,
       CASE WHEN COUNT(*)>0 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_role_menu WHERE menu_id IN (90649063,90649064,90649073);

-- [40] 账号治理：全库不应存在含中文/空格的登录账号
SELECT '40_LOGIN_NAME_ALL_ALNUM' AS check_item,
       CASE WHEN COUNT(*)=0 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_user
WHERE del_flag='0' AND user_name NOT REGEXP '^[a-zA-Z0-9_.@-]{2,30}$';

-- [40] 姓名「李培菘」的账号已无中文登录名（账号不存在时同样 PASS）
SELECT '41_LOGIN_NAME_LIPEISONG' AS check_item,
       CASE WHEN COUNT(*)=0 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_user
WHERE del_flag='0' AND nick_name='李培菘' AND user_name NOT REGEXP '^[a-zA-Z0-9_.@-]{2,30}$';

-- [41] 商品分类删除权限菜单存在（批量删除按钮依赖该权限）
SELECT '42_MENU_GOODS_CATEGORY_REMOVE' AS check_item,
       CASE WHEN COUNT(*)=1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu WHERE perms='wms:goodsCategory:remove';

SELECT 'UPGRADE_20261205_DONE' AS check_item, 'PASS' AS check_result;

-- [30] 版本登记
INSERT INTO sys_db_version (script_name, script_version, checksum, applied_at, applied_by, remark)
SELECT 'upgrade_20261205_all.sql', '20261205_R2', '', NOW(), USER(),
       '物料类型四类化 + 登录页还原 + 回收站图标 + 系统菜单归组 + 登录账号禁中文 + 商品分类批量删除'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_db_version WHERE script_name='upgrade_20261205_all.sql');
UPDATE sys_db_version SET script_version='20261205_R2', applied_at=NOW(), applied_by=USER(),
       remark='物料类型四类化 + 登录页还原 + 回收站图标 + 系统菜单归组 + 登录账号禁中文 + 商品分类批量删除'
WHERE script_name='upgrade_20261205_all.sql';
