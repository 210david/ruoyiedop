-- =============================================================
-- 价格政策合并 - 阶段1：双跑校验（纯 SELECT / 全程只读 / 不切流）
-- 日期：2026-11-26
--
-- ★ 本脚本只做查询，不 INSERT / UPDATE / DELETE，不改代码、不改菜单
-- ★ 请在【执行迁移脚本之后】运行，且确认 Java 取价逻辑尚未切换
-- ★ 双跑含义：同一客户+商品，分别用旧链路与新链路取价，逐条比对
--
-- 旧链路（mk_customer_priceServiceImpl.getDefaultPrice）：
--   mk_customer_price.default_price（不校验生效日期）
--   -> 无记录时回退 wms_material.sale_price
--   -> 另有价格权限过滤；本脚本【绕过权限】比较全量数据，以便发现所有口径差异
--
-- 新链路（模拟扩展后的 MkPricePolicyServiceImpl.applyPrice，优先级）：
--   客户专价(type=1) -> 经销商供货价(type=3) -> 等级价(type=2)
--   -> 客户商品价目价(type=4，即本次迁移数据) -> wms_material.sale_price
--   政策均要求 del_flag='0' AND status='0' AND 有效期覆盖今天
--   经销商层级：parent_customer_id 为空=一级('1')，否则=二级('2')；仅经销商客户(type=2)适用
--
-- 判定口径：
--   OK   = 新旧取价金额一致（用 NULL 安全比较 <=>）
--   DIFF = 金额不一致，需业务确认后再决定切流策略
-- =============================================================

USE RUOYI_DWX;

-- =============================================================
-- 一、迁移保真汇总：源表每条有效记录是否都已迁出且价格一致
--     期望：total_src = migrated_ok，missing_migrate = 0，price_mismatch = 0
-- =============================================================
SELECT
    'A-迁移保真汇总' AS report,
    COUNT(*) AS total_src,
    COALESCE(SUM(CASE WHEN p.policy_id IS NULL THEN 1 ELSE 0 END), 0) AS missing_migrate,
    COALESCE(SUM(CASE WHEN p.policy_id IS NOT NULL AND cp.default_price <=> p.unit_price THEN 1 ELSE 0 END), 0) AS migrated_ok,
    COALESCE(SUM(CASE WHEN p.policy_id IS NOT NULL AND NOT (cp.default_price <=> p.unit_price) THEN 1 ELSE 0 END), 0) AS price_mismatch,
    COALESCE(SUM(CASE WHEN cp.price_locked = '1' THEN 1 ELSE 0 END), 0) AS src_locked_rows,
    COALESCE(SUM(CASE WHEN p.price_locked = '1' THEN 1 ELSE 0 END), 0) AS migrated_locked_rows
FROM mk_customer_price cp
LEFT JOIN mk_price_policy p ON p.policy_no = CONCAT('CPMIG', LPAD(cp.price_id, 10, '0'))
WHERE cp.del_flag = '0' AND cp.status = '0';

-- =============================================================
-- 二、双跑逐条明细：主集 = 客户商品价格有效记录（迁移影响范围）
-- =============================================================
SELECT
    c.customer_id,
    c.customer_name,
    c.customer_type,
    c.customer_level,
    CASE WHEN c.parent_customer_id IS NULL THEN '1' ELSE '2' END AS dealer_level,
    m.material_id,
    m.material_code,
    m.material_name,
    m.sale_price,

    -- 旧链路
    cp.default_price AS old_customer_price,
    COALESCE(cp.default_price, m.sale_price) AS old_price,
    '客户商品价' AS old_source,

    -- 新链路各优先级候选价
    pp1.unit_price AS cand_type1_customer,
    pp3.unit_price AS cand_type3_dealer,
    pp2.unit_price AS cand_type2_level,
    pp4.unit_price AS cand_type4_migrated,

    -- 新链路最终取价与来源
    COALESCE(pp1.unit_price, pp3.unit_price, pp2.unit_price, pp4.unit_price, m.sale_price) AS new_price,
    CASE
        WHEN pp1.policy_id IS NOT NULL THEN '客户专价(type1)'
        WHEN pp3.policy_id IS NOT NULL THEN '经销商供货价(type3)'
        WHEN pp2.policy_id IS NOT NULL THEN '等级价(type2)'
        WHEN pp4.policy_id IS NOT NULL THEN '客户商品价目价(type4)'
        ELSE '商品默认售价'
    END AS new_source,

    -- 双跑判定
    CASE
        WHEN COALESCE(cp.default_price, m.sale_price) <=> COALESCE(pp1.unit_price, pp3.unit_price, pp2.unit_price, pp4.unit_price, m.sale_price)
            THEN 'OK'
        WHEN pp1.policy_id IS NOT NULL THEN 'DIFF-被客户专价覆盖'
        WHEN pp3.policy_id IS NOT NULL THEN 'DIFF-被经销商供货价覆盖'
        WHEN pp2.policy_id IS NOT NULL THEN 'DIFF-被等级价覆盖'
        WHEN p4_mismatch.policy_id IS NOT NULL THEN 'DIFF-迁移价与源价不符'
        ELSE 'DIFF-兜底售价不一致'
    END AS dual_run_result

FROM mk_customer_price cp
JOIN mk_customer c ON c.customer_id = cp.customer_id
JOIN wms_material m ON m.material_id = cp.material_id

-- 新链路候选1：客户专价 type=1
LEFT JOIN mk_price_policy pp1
       ON pp1.price_type = '1'
      AND pp1.customer_id = c.customer_id
      AND pp1.material_id = m.material_id
      AND pp1.del_flag = '0' AND pp1.status = '0'
      AND pp1.start_date <= CURDATE() AND pp1.end_date >= CURDATE()

-- 新链路候选2：经销商供货价 type=3（仅经销商客户，层级随上级推导）
LEFT JOIN mk_price_policy pp3
       ON c.customer_type = '2'
      AND pp3.price_type = '3'
      AND pp3.customer_level = (CASE WHEN c.parent_customer_id IS NULL THEN '1' ELSE '2' END)
      AND pp3.material_id = m.material_id
      AND pp3.del_flag = '0' AND pp3.status = '0'
      AND pp3.start_date <= CURDATE() AND pp3.end_date >= CURDATE()

-- 新链路候选3：等级价 type=2
LEFT JOIN mk_price_policy pp2
       ON pp2.price_type = '2'
      AND pp2.customer_level = c.customer_level
      AND pp2.material_id = m.material_id
      AND pp2.del_flag = '0' AND pp2.status = '0'
      AND pp2.start_date <= CURDATE() AND pp2.end_date >= CURDATE()

-- 新链路候选4：本次迁移的客户商品价目价 type=4
LEFT JOIN mk_price_policy pp4
       ON pp4.price_type = '4'
      AND pp4.customer_id = cp.customer_id
      AND pp4.material_id = cp.material_id
      AND pp4.del_flag = '0' AND pp4.status = '0'
      AND pp4.start_date <= CURDATE() AND pp4.end_date >= CURDATE()

-- 辅助：迁移价与源价不符的独立标记（避免上面 CASE 误判）
LEFT JOIN mk_price_policy p4_mismatch
       ON p4_mismatch.policy_no = CONCAT('CPMIG', LPAD(cp.price_id, 10, '0'))
      AND NOT (cp.default_price <=> p4_mismatch.unit_price)

WHERE cp.del_flag = '0' AND cp.status = '0'
ORDER BY dual_run_result, c.customer_id, m.material_id;

-- =============================================================
-- 三、双跑汇总统计
--     期望：diff_count = 0 才能安全切流；否则按 diff_reason 分布逐项评估
-- =============================================================
SELECT
    'B-双跑汇总' AS report,
    COUNT(*) AS total_pairs,
    COALESCE(SUM(CASE WHEN x.old_price <=> x.new_price THEN 1 ELSE 0 END), 0) AS ok_count,
    COALESCE(SUM(CASE WHEN NOT (x.old_price <=> x.new_price) THEN 1 ELSE 0 END), 0) AS diff_count,
    COALESCE(SUM(CASE WHEN x.new_source = '客户专价(type1)' THEN 1 ELSE 0 END), 0) AS hit_type1,
    COALESCE(SUM(CASE WHEN x.new_source = '经销商供货价(type3)' THEN 1 ELSE 0 END), 0) AS hit_type3,
    COALESCE(SUM(CASE WHEN x.new_source = '等级价(type2)' THEN 1 ELSE 0 END), 0) AS hit_type2,
    COALESCE(SUM(CASE WHEN x.new_source = '客户商品价目价(type4)' THEN 1 ELSE 0 END), 0) AS hit_type4,
    COALESCE(SUM(CASE WHEN x.new_source = '商品默认售价' THEN 1 ELSE 0 END), 0) AS hit_fallback
FROM (
    SELECT
        COALESCE(cp.default_price, m.sale_price) AS old_price,
        COALESCE(pp1.unit_price, pp3.unit_price, pp2.unit_price, pp4.unit_price, m.sale_price) AS new_price,
        CASE
            WHEN pp1.policy_id IS NOT NULL THEN '客户专价(type1)'
            WHEN pp3.policy_id IS NOT NULL THEN '经销商供货价(type3)'
            WHEN pp2.policy_id IS NOT NULL THEN '等级价(type2)'
            WHEN pp4.policy_id IS NOT NULL THEN '客户商品价目价(type4)'
            ELSE '商品默认售价'
        END AS new_source
    FROM mk_customer_price cp
    JOIN mk_customer c ON c.customer_id = cp.customer_id
    JOIN wms_material m ON m.material_id = cp.material_id
    LEFT JOIN mk_price_policy pp1
           ON pp1.price_type = '1' AND pp1.customer_id = c.customer_id AND pp1.material_id = m.material_id
          AND pp1.del_flag = '0' AND pp1.status = '0' AND pp1.start_date <= CURDATE() AND pp1.end_date >= CURDATE()
    LEFT JOIN mk_price_policy pp3
           ON c.customer_type = '2' AND pp3.price_type = '3'
          AND pp3.customer_level = (CASE WHEN c.parent_customer_id IS NULL THEN '1' ELSE '2' END)
          AND pp3.material_id = m.material_id
          AND pp3.del_flag = '0' AND pp3.status = '0' AND pp3.start_date <= CURDATE() AND pp3.end_date >= CURDATE()
    LEFT JOIN mk_price_policy pp2
           ON pp2.price_type = '2' AND pp2.customer_level = c.customer_level AND pp2.material_id = m.material_id
          AND pp2.del_flag = '0' AND pp2.status = '0' AND pp2.start_date <= CURDATE() AND pp2.end_date >= CURDATE()
    LEFT JOIN mk_price_policy pp4
           ON pp4.price_type = '4' AND pp4.customer_id = cp.customer_id AND pp4.material_id = cp.material_id
          AND pp4.del_flag = '0' AND pp4.status = '0' AND pp4.start_date <= CURDATE() AND pp4.end_date >= CURDATE()
    WHERE cp.del_flag = '0' AND cp.status = '0'
) x;

-- =============================================================
-- 四、边界数据检查（只读）：以下问题不影响双跑，但需在切流前确认
-- =============================================================

-- 4.1 停用但有价目记录（迁移保留 status='1'，新旧链路均不取价）
SELECT '4.1-停用记录' AS report,
       COUNT(*) AS disabled_src_rows,
       COALESCE(SUM(CASE WHEN p.policy_id IS NULL THEN 1 ELSE 0 END), 0) AS missing_migrate
FROM mk_customer_price cp
LEFT JOIN mk_price_policy p ON p.policy_no = CONCAT('CPMIG', LPAD(cp.price_id, 10, '0'))
WHERE cp.del_flag = '0' AND cp.status = '1';

-- 4.2 原始生效日期晚于今天（旧逻辑不校验；迁移已强制放开有效期，这里仅作业务提示）
SELECT '4.2-未来生效日期' AS report,
       COUNT(*) AS future_effective_rows
FROM mk_customer_price cp
WHERE cp.del_flag = '0' AND cp.status = '0' AND cp.effective_date > CURDATE();

-- 4.3 客户已删除/商品已删除的价目（迁移按原样复制，取价时联查不到名称但不影响金额）
SELECT '4.3-孤儿记录' AS report,
       COALESCE(SUM(CASE WHEN c.customer_id IS NULL THEN 1 ELSE 0 END), 0) AS orphan_customer,
       COALESCE(SUM(CASE WHEN m.material_id IS NULL THEN 1 ELSE 0 END), 0) AS orphan_material
FROM mk_customer_price cp
LEFT JOIN mk_customer c ON c.customer_id = cp.customer_id
LEFT JOIN wms_material m ON m.material_id = cp.material_id
WHERE cp.del_flag = '0';

-- =============================================================
-- 结论口径：
--   A.missing_migrate=0 且 A.price_mismatch=0 -> 迁移保真通过
--   B.diff_count=0 -> 新旧取价完全一致，可进入阶段2切流评估
--   B.diff_count>0 -> 先看 hit_type1/3/2 分布，确认是否业务上允许高优先级政策覆盖
--   任一项未通过前，不要修改 Java 取价逻辑、不要收口菜单、不要删除旧表
-- =============================================================
