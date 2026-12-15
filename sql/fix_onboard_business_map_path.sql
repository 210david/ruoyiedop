-- ---------------------------------------------------------------------------
-- 修复「新手上路 · 打开业务全景图」点击后 404（跳到 /noRedirect）
--
-- 现象：
--   普通用户（如「综合办公室负责人」role_id=616）在工作台「新手上路」
--   点击「打开业务全景图 → 去完成」，浏览器落在 /noRedirect 404 页。
--
-- 原因：
--   sys_role_onboard_task 里该角色的任务行（id=170）仍保留旧入口路径
--   menu_path = '/business-map'。而 sys_menu 中业务全景图已改造为
--   「M 目录(business-map) + C 子菜单(index)」结构，RuoYi 后端对一级
--   M 目录生成 redirect = 'noRedirect' 的路由。前端 OnboardCard 直接
--   router.push('/business-map') 命中该目录路由，被重定向到 /noRedirect，
--   最终落到 catch-all 404。
--   （同角色的另两条业务全景图任务行已是 '/business-map/index'，仅此行
--    由 office_manager 岗位模板种子数据写入且未被 fix_business_map_route.sql
--    覆盖。）
--
-- 修复（幂等，可重复执行）：
--   在生产服务器上执行：
--     mysql -uroot -p ruoyi_ylsp < sql/fix_onboard_business_map_path.sql
--
-- 注意：本地镜像库已于 2026-12-15 执行过本修复（id=170 → '/business-map/index'）。
-- ---------------------------------------------------------------------------

-- 1. 旧入口路径统一改写为子菜单路径
UPDATE sys_role_onboard_task
   SET menu_path  = '/business-map/index',
       update_time = NOW()
 WHERE menu_path = '/business-map';

-- 2. 兜底：历史 '//business-map' 等异常写法一并归一
UPDATE sys_role_onboard_task
   SET menu_path  = '/business-map/index',
       update_time = NOW()
 WHERE menu_path REGEXP '^/+/business-map$';

-- 3. 常用功能表兜底（如有用户固定了旧路径）
UPDATE sys_user_shortcut
   SET menu_path = '/business-map/index',
       update_time = NOW()
 WHERE menu_path REGEXP '^/+/business-map$' OR menu_path = '/business-map';

-- 4. 校验一：不应再有任何业务全景图旧路径
SELECT COUNT(*) AS old_path_rows
  FROM sys_role_onboard_task
 WHERE menu_path LIKE '%business-map%' AND menu_path <> '/business-map/index';
-- 期望：0

-- 5. 校验二：业务全景图菜单应为 1 条 M（path=business-map）+ 1 条 C（path=index）
SELECT menu_id, menu_name, parent_id, path, component, menu_type, perms
  FROM sys_menu
 WHERE path LIKE '%business-map%' OR component LIKE '%business-map%'
 ORDER BY parent_id, menu_id;
-- 期望：M 目录 component=Layout，C 子菜单 component=business-map/index

-- 6. 校验三：受影响任务行
SELECT id, role_id, seq, title, menu_path, update_time
  FROM sys_role_onboard_task
 WHERE menu_path LIKE '%business-map%';
-- 期望：所有行 menu_path = '/business-map/index'
