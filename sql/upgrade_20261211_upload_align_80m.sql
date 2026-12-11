-- =============================================================
-- 升级脚本：单文件上传上限统一调整为 80MB
-- 日期：2026-12-11
-- 说明：
--   1. 前端上传组件（FileUpload / ImageUpload）默认上限已统一为 80MB，
--      并放开常用附件格式（文档/图片/压缩包），个别特殊页面除外；
--   2. 本脚本将后台参数 system.upload.maxFileSizeMb 统一为 80，
--      与 nginx client_max_body_size 80m 对齐（后端 multipart 100MB 留余量）；
--   3. 环境中该参数已存在时直接更新为 80；缺失时按 80 插入。
--
-- 注意：该参数为后台「参数设置」可维护项，若业务上需要更大的上限，
--       修改后需同步确认 nginx client_max_body_size 不低于该值。
--
-- 幂等：重复执行只会把该参数维持在 80，不会产生重复记录。
-- 适用：已有数据的客户库增量升级（新服务器首装由全量脚本覆盖）
-- =============================================================

INSERT INTO `sys_config`
    (`config_name`, `config_key`, `config_value`, `config_type`, `remark`, `create_by`, `create_time`)
SELECT '单文件上传上限(MB)', 'system.upload.maxFileSizeMb', '80', 'N',
       '各模块上传文件大小上限，需与 nginx client_max_body_size 保持一致（当前 80m）', 'admin', sysdate()
WHERE NOT EXISTS (
    SELECT 1 FROM `sys_config` WHERE `config_key` = 'system.upload.maxFileSizeMb'
);

UPDATE `sys_config`
SET `config_value` = '80',
    `remark` = '各模块上传文件大小上限，需与 nginx client_max_body_size 保持一致（当前 80m）'
WHERE `config_key` = 'system.upload.maxFileSizeMb';

-- 校验查询
-- SELECT config_key, config_value FROM sys_config
--  WHERE config_key = 'system.upload.maxFileSizeMb';
