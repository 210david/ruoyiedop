-- 修复：个人中心 404（生产环境）
--
-- 现象：打包部署后点击头像 > 个人中心（/user/profile）显示前端 404 页。
-- 根因：2026-11-03 营销考核升级脚本把「营销档案」菜单 path 定义为 'profile'，
--       后端 getRouters 按菜单 path 首字母大写生成路由名 → 动态路由 name='Profile'。
--       Vue Router 4 的 addRoute 遇到同名路由会先删除旧记录再注册，
--       与静态路由 name: 'Profile'（个人中心 /user/profile/:activeTab?）冲突，
--       个人中心路由被顶掉，导航落入兜底 404（/:pathMatch(.*)*）。
-- 修复：将「营销档案」菜单 path 改为 'salesProfile'（与组件目录 hr/salesProfile 一致），
--       路由名随之变为 'SalesProfile'，不再与静态路由冲突。
-- 回滚：UPDATE sys_menu SET path='profile' WHERE menu_id=(SELECT 营销档案ID) 即可（不建议）。

-- 1) 定位并更新菜单 path（按 perms 精确匹配，避免误改其他同名菜单）
UPDATE sys_menu
SET path = 'salesProfile'
WHERE perms = 'hr:salesProfile:list'
  AND path = 'profile'
  AND menu_type = 'C';

-- 2) 校验：应返回 1 行，path 已变为 salesProfile
SELECT menu_id, menu_name, parent_id, path, component, perms
FROM sys_menu
WHERE perms = 'hr:salesProfile:list';

-- 3) 校验：应返回 0 行（不存在 path='profile' 的 C 类型菜单）
SELECT COUNT(*) AS bad_profile_menus
FROM sys_menu
WHERE path = 'profile' AND menu_type = 'C';

-- 修改后需重新登录系统（或刷新页面重新拉取 getRouters）使动态路由重建生效。
