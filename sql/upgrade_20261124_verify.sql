-- ============================================================================
-- upgrade_20261124_verify.sql —— 升级后只读验收脚本
--
-- 用途：在升级完成后核对结果是否达标。本脚本【全部为只读 SELECT】，
--       不改动任何数据，可安全重复执行。
--
-- 用法：mysql -uroot -p --default-character-set=utf8mb4 ruoyi_zbsl < upgrade_20261124_verify.sql
--
-- 判读标准：每项的「期望」见各段注释。全部符合即升级成功。
-- ============================================================================

SET NAMES utf8mb4;

-- ----------------------------------------------------------------------------
-- 1. 关键表是否齐备（期望 present = 1）
-- ----------------------------------------------------------------------------
SELECT 'biz_oa_seal'             AS chk_table, COUNT(*) AS present FROM information_schema.tables WHERE table_schema=DATABASE() AND table_name='biz_oa_seal'
UNION ALL SELECT 'biz_oa_vehicle',           COUNT(*) FROM information_schema.tables WHERE table_schema=DATABASE() AND table_name='biz_oa_vehicle'
UNION ALL SELECT 'biz_oa_driver',            COUNT(*) FROM information_schema.tables WHERE table_schema=DATABASE() AND table_name='biz_oa_driver'
UNION ALL SELECT 'biz_oa_vehicle_insurance', COUNT(*) FROM information_schema.tables WHERE table_schema=DATABASE() AND table_name='biz_oa_vehicle_insurance'
UNION ALL SELECT 'flow_data_leave_form',     COUNT(*) FROM information_schema.tables WHERE table_schema=DATABASE() AND table_name='flow_data_leave_form'
UNION ALL SELECT 'flow_ledger',              COUNT(*) FROM information_schema.tables WHERE table_schema=DATABASE() AND table_name='flow_ledger'
UNION ALL SELECT 'flow_instance_ext',        COUNT(*) FROM information_schema.tables WHERE table_schema=DATABASE() AND table_name='flow_instance_ext'
UNION ALL SELECT 'food_batch',               COUNT(*) FROM information_schema.tables WHERE table_schema=DATABASE() AND table_name='food_batch'
UNION ALL SELECT 'pdm_product',              COUNT(*) FROM information_schema.tables WHERE table_schema=DATABASE() AND table_name='pdm_product'
UNION ALL SELECT 'ai_nav_intent',            COUNT(*) FROM information_schema.tables WHERE table_schema=DATABASE() AND table_name='ai_nav_intent';

-- ----------------------------------------------------------------------------
-- 2. 关键字段（期望：cost_price=1 / owner_dept_id=1 / user_id=1 / leader_id=1
--               driver_no=0 / insured_amount=0 —— 后两项为设计内删除）
-- ----------------------------------------------------------------------------
SELECT 'wms_material.cost_price'              AS chk_column, COUNT(*) AS present FROM information_schema.columns WHERE table_schema=DATABASE() AND table_name='wms_material' AND column_name='cost_price'
UNION ALL SELECT 'biz_oa_vehicle.owner_dept_id',       COUNT(*) FROM information_schema.columns WHERE table_schema=DATABASE() AND table_name='biz_oa_vehicle' AND column_name='owner_dept_id'
UNION ALL SELECT 'integration_user_binding.user_id',   COUNT(*) FROM information_schema.columns WHERE table_schema=DATABASE() AND table_name='integration_user_binding' AND column_name='user_id'
UNION ALL SELECT 'sys_dept.leader_id',                 COUNT(*) FROM information_schema.columns WHERE table_schema=DATABASE() AND table_name='sys_dept' AND column_name='leader_id'
UNION ALL SELECT 'biz_oa_driver.driver_no',            COUNT(*) FROM information_schema.columns WHERE table_schema=DATABASE() AND table_name='biz_oa_driver' AND column_name='driver_no'
UNION ALL SELECT 'insurance.insured_amount',           COUNT(*) FROM information_schema.columns WHERE table_schema=DATABASE() AND table_name='biz_oa_vehicle_insurance' AND column_name='insured_amount';

-- ----------------------------------------------------------------------------
-- 3. 用印表单（期望 has_seal_type=0 / has_seal_name=1）
-- ----------------------------------------------------------------------------
SELECT form_id,
       (layout_json LIKE '%"field":"seal_type"%') AS has_seal_type,
       (layout_json LIKE '%"field":"seal_name"%') AS has_seal_name
  FROM flow_form
 WHERE form_id = 17;

-- ----------------------------------------------------------------------------
-- 4. 业务数据保全核对（本次升级不应减少任何既有业务数据）
--    期望：flow_leave 保持升级前的条数（升级前生产为 7 条）
-- ----------------------------------------------------------------------------
SELECT 'flow_leave' AS chk_biz, COUNT(*) AS rows_now FROM flow_leave
UNION ALL SELECT 'flow_data_travel_exp', COUNT(*) FROM flow_data_travel_exp
UNION ALL SELECT 'sys_user',             COUNT(*) FROM sys_user
UNION ALL SELECT 'sys_dept',             COUNT(*) FROM sys_dept
UNION ALL SELECT 'mk_customer',          COUNT(*) FROM mk_customer
UNION ALL SELECT 'wms_material',         COUNT(*) FROM wms_material;

-- ----------------------------------------------------------------------------
-- 5. 流程表单保留情况（期望 form_id 1/2/8 均存在；10 为测试表单已按设计清除）
-- ----------------------------------------------------------------------------
SELECT form_id, form_key, form_name
  FROM flow_form
 WHERE form_id IN (1, 2, 8, 10)
 ORDER BY form_id;

-- ----------------------------------------------------------------------------
-- 6. 菜单结构核对（期望 9064600 为 M 类型、perms 为空；
--                  9064619/9064620 业务全景图存在）
-- ----------------------------------------------------------------------------
SELECT menu_id, menu_name, parent_id, menu_type, path, IFNULL(perms,'(空)') AS perms
  FROM sys_menu
 WHERE menu_id IN (9064600, 9064610, 9064619, 9064620, 9064621, 9064622)
 ORDER BY menu_id;

-- ----------------------------------------------------------------------------
-- 7. 字典补充项（段8 的 24 条；期望 wms_unit 12~31 共 20 条，其余 4 条各 1 条）
-- ----------------------------------------------------------------------------
SELECT dict_type, COUNT(*) AS rows_cnt
  FROM sys_dict_data
 WHERE (dict_type='wms_unit' AND CAST(dict_value AS UNSIGNED) BETWEEN 12 AND 31)
    OR (dict_type='marketing_payment_method' AND dict_value='4')
    OR (dict_type='sys_message_biz_source' AND dict_value IN ('flow','pdm'))
    OR (dict_type='sys_role_category' AND dict_value='pdm')
 GROUP BY dict_type
 ORDER BY dict_type;

-- ----------------------------------------------------------------------------
-- 8. AI 导航意图 / 金蝶配置 / OA 字典
-- ----------------------------------------------------------------------------
SELECT COUNT(*) AS ai_nav_intent_rows FROM ai_nav_intent;          -- 期望 116
SELECT COUNT(*) AS kingdee_config_cnt FROM sys_config WHERE config_key LIKE 'kingdee.%';  -- 期望 5

SELECT dict_type, COUNT(*) AS rows_cnt FROM sys_dict_data
 WHERE dict_type IN ('oa_seal_type','oa_seal_status','oa_vehicle_type','oa_vehicle_status',
                     'oa_driver_status','oa_insurance_type','oa_insurance_status')
 GROUP BY dict_type ORDER BY dict_type;                             -- 期望 7 组，每组 > 0

-- ----------------------------------------------------------------------------
-- 9. 重复数据检查（期望全部返回 0 行）
-- ----------------------------------------------------------------------------
SELECT 'sys_dict_data' AS chk_dup, dict_type AS k1, dict_value AS k2, COUNT(*) AS c
  FROM sys_dict_data GROUP BY dict_type, dict_value HAVING c > 1;

SELECT 'sys_config' AS chk_dup, config_key AS k1, '' AS k2, COUNT(*) AS c
  FROM sys_config GROUP BY config_key HAVING c > 1;

SELECT 'sys_menu' AS chk_dup, CAST(menu_id AS CHAR) AS k1, '' AS k2, COUNT(*) AS c
  FROM sys_menu GROUP BY menu_id HAVING c > 1;

-- ----------------------------------------------------------------------------
-- 10. 汇总：表总数（本次升级后应为 481，与开发基线一致）
-- ----------------------------------------------------------------------------
SELECT COUNT(*) AS total_tables FROM information_schema.tables WHERE table_schema=DATABASE();

-- ============================================================================
-- 验收结束
-- ============================================================================
