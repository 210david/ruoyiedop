-- =============================================================
-- 采购计划更名预购管理（业务确认：现有采购计划即预购管理）
-- 1. 菜单：采购计划 → 预购管理（同时取消隐藏）
-- 2. AI导航意图：同步更名
-- 3. 字典：采购计划状态/类型 → 预购单状态/类型
-- 4. 编码规则：采购计划编号 → 预购单编号
-- =============================================================

-- 1. 菜单更名并显示
UPDATE sys_menu
SET menu_name = '预购管理',
    visible = '0',
    remark = '预购管理（原采购计划）'
WHERE component = 'pms/plan/index' AND menu_type = 'C';

-- 2. AI导航意图同步
UPDATE ai_nav_intent
SET title = '预购管理',
    aliases = '预购管理,预购,预购单,采购计划,需求计划',
    examples = '预购单在哪编,预购管理在哪'
WHERE intent_key = 'pms_4418';

-- 3. 字典名更名
UPDATE sys_dict_type SET dict_name = '预购单状态' WHERE dict_type = 'pms_plan_status';
UPDATE sys_dict_type SET dict_name = '预购单类型' WHERE dict_type = 'pms_plan_type';

-- 4. 编码规则名更名
UPDATE mk_number_rule SET rule_name = '预购单编号' WHERE rule_code = 'PMS_PLAN';

SELECT menu_id, menu_name, visible, remark FROM sys_menu WHERE component = 'pms/plan/index';
