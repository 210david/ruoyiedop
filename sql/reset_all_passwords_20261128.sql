-- 重置所有用户密码为 zb@123456 (BCrypt)
UPDATE RUOYI_ZBSL.sys_user
SET password = '$2a$10$KWCXAPn4YxBUpPpN/H1c1O16T1Fvy.hcYzYeH0cZPIcGzsYADXXFK'
WHERE del_flag = '0';

SELECT user_id, user_name, 'zb@123456 已生效' AS result FROM RUOYI_ZBSL.sys_user WHERE del_flag = '0';
