-- =============================================
-- 设备管理下新增「IoT管理」二级目录（对齐合同：IoT管理-设备数据采集/设备看板管理）
-- 内容：
--   1) 设备管理(3000)下新建「IoT管理」目录(M)，path=iot
--   2) 「设备数据采集」(3005, 含采集配置/数据记录/网关管理) 挪入 IoT管理
--   3) 「设备大屏」(9064699, dms/equipment/screen) 从 统计分析(3006) 挪入 IoT管理
--   4) 统计分析(3006) 挪空后隐藏 (visible='1')
-- 原则：挪动只改 parent_id/order_num（不动 path/component/perms/menu_id），
--       sys_role_menu 角色权限关联不受影响；
--       新目录按拥有 设备数据采集(3005) 的角色同步授权，保证原有可见角色仍可见
-- 幂等：先查后插/先查后更，可重复执行
-- =============================================

-- 一、新建「IoT管理」目录（按 path 判重）
SET @dmsId = (SELECT menu_id FROM sys_menu WHERE menu_name = '设备管理' AND menu_type = 'M' AND parent_id = 0 LIMIT 1);

INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, route_name,
    is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
SELECT 'IoT管理', @dmsId, 7, 'iot', NULL, '',
    1, 0, 'M', '0', '0', '', 'monitor', 'admin', sysdate()
FROM DUAL WHERE @dmsId IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM sys_menu WHERE path = 'iot' AND parent_id = @dmsId AND menu_type = 'M');
SET @iotId = (SELECT menu_id FROM sys_menu WHERE path = 'iot' AND parent_id = @dmsId AND menu_type = 'M' LIMIT 1);

-- 二、挪入「设备数据采集」(3005)
UPDATE sys_menu
SET parent_id = @iotId, order_num = 1
WHERE menu_id = 3005 AND @iotId IS NOT NULL
  AND parent_id <> @iotId;

-- 三、挪入「设备大屏」(9064699) 并按合同更名为「设备看板管理」
UPDATE sys_menu
SET parent_id = @iotId, order_num = 2
WHERE menu_id = 9064699 AND @iotId IS NOT NULL
  AND parent_id <> @iotId;

UPDATE sys_menu
SET menu_name = '设备看板管理'
WHERE menu_id = 9064699 AND menu_name = '设备大屏';

-- 四、统计分析(3006)挪空后隐藏（其原唯一子菜单为设备大屏）
UPDATE sys_menu
SET visible = '1'
WHERE menu_id = 3006 AND @iotId IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM (SELECT menu_id FROM sys_menu WHERE parent_id = 3006 AND visible = '0') t);

-- 五、新目录授权：给所有拥有「设备数据采集」(3005) 的角色同步授予 IoT管理 目录
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT DISTINCT rm.role_id, @iotId
FROM sys_role_menu rm
WHERE rm.menu_id = 3005 AND @iotId IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu t WHERE t.role_id = rm.role_id AND t.menu_id = @iotId);

-- 六、校验
SELECT menu_id, menu_name, parent_id, order_num, path, component, menu_type, visible
FROM sys_menu
WHERE parent_id = @dmsId AND visible = '0'
ORDER BY order_num;
SELECT m.menu_id, m.menu_name, m.parent_id, m.order_num, m.path, m.component, m.visible
FROM sys_menu m
WHERE m.parent_id = @iotId
ORDER BY m.order_num;
