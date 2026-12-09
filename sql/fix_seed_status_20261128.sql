USE RUOYI_ZBSL;
-- 修正状态取值（与系统字典一致）
UPDATE mk_lead SET lead_status='4' WHERE lead_no='XS202611120001';                       -- 4=已转化
UPDATE mk_opportunity SET opportunity_status='1' WHERE opportunity_no='SJ202610160001';  -- 1=已赢单
UPDATE mk_opportunity SET opportunity_status='2' WHERE opportunity_no='SJ202611150001';  -- 2=已输单
UPDATE bid_project SET status='7' WHERE bid_no='TB202610180001';                          -- 7=中标
UPDATE bid_project SET status='8' WHERE bid_no IN ('TB202610250001','TB202611030001');   -- 8=未中标
UPDATE bid_project SET status='5' WHERE bid_no='TB202611180001';                          -- 5=已递交
UPDATE qms_capa SET capa_status='3' WHERE capa_no='CA202611080001';                       -- 3=已关闭
UPDATE qms_capa SET capa_status='2' WHERE capa_no IN ('CA202611200001','CA202611250001'); -- 2=整改中
-- 同步快照值：CAPA关闭率 2/3 -> 1/3
UPDATE bi_metric_snapshot SET metric_value=33.33 WHERE metric_code='QMS_CAPA_RATE' AND metric_date >= '2026-11-01';
