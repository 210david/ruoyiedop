-- =====================================================================
-- 移动端 /app-api 初始化参数（幂等脚本，可重复执行）
-- 依据：《移动端独立化与产品分层规范.md》第 5~6 节
-- 内容：sys_config 移动端参数（模块清单、App 版本检查）
-- 说明：各客户按需修改参数值；模块清单未配置（或删空）时移动端按全部模块启用处理
-- =====================================================================

-- 1. 移动端模块清单（JSON 数组；key 对应移动端分组：wms/dms/flow）
--    各客户交付时按需增删条目、调整 enabled；未配置 = 全部启用
INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)
SELECT '移动端模块清单', 'app.mobile.modules',
       '[{"key":"wms","name":"仓库管理","enabled":true},{"key":"dms","name":"设备管理","enabled":true},{"key":"flow","name":"流程管理","enabled":true}]',
       'Y', 'admin', NOW(), '移动端首页/应用页渲染的模块清单（JSON），key 对应移动端分组'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key = 'app.mobile.modules');

-- 2. App 最新版本号（H5 模式暂不使用；App 上架后启用）
INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)
SELECT '移动端App最新版本', 'app.mobile.version.latest', '', 'Y', 'admin', NOW(), 'App 最新版本号，空 = 不检查更新'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key = 'app.mobile.version.latest');

-- 3. App 是否强制更新
INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)
SELECT '移动端App强制更新', 'app.mobile.version.force', 'false', 'Y', 'admin', NOW(), 'true = 客户端阻断使用直到升级'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key = 'app.mobile.version.force');

-- 4. App 安装包下载地址
INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)
SELECT '移动端App下载地址', 'app.mobile.version.url', '', 'Y', 'admin', NOW(), '安装包下载地址，供版本检查接口返回'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key = 'app.mobile.version.url');

-- 5. App 更新说明
INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)
SELECT '移动端App更新说明', 'app.mobile.version.note', '', 'Y', 'admin', NOW(), '更新说明文案，供版本检查接口返回'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key = 'app.mobile.version.note');

-- 6. PC 端「移动端管理」菜单（系统管理下；页面 ruoyi-ui/src/views/system/mobile/index.vue）
--    保存按钮依赖 system:config:edit 权限（与参数设置同口径），按需给角色分配
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT '移动端管理', 1, 12, 'mobile', 'system/mobile/index', '', '', 1, 0, 'C', '0', '0', 'system:mobile:list', 'phone', 'admin', NOW(), '移动端模块开关与 App 版本参数维护'
FROM DUAL
WHERE NOT EXISTS (
    SELECT 1 FROM sys_menu WHERE menu_name = '移动端管理' AND parent_id = 1 AND menu_type = 'C'
);
