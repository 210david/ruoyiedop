-- 重置所有用户密码为 yd@123456 (BCrypt)
UPDATE RUOYI_YDDF.sys_user
SET password = '$2a$10$219cbqV3i3LETdIITwMcg.FULrCpYNhxIWQp9PluuBsLvMP4zBL4.'
WHERE del_flag = '0';

SELECT user_id, user_name, 'yd@123456 已生效' AS result FROM RUOYI_YDDF.sys_user WHERE del_flag = '0';
