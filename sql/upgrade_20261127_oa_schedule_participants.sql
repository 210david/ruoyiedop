-- ============================================================
-- 协同办公：日程参与人关联用户
-- biz_oa_schedule 增加 participant_ids（关联 sys_user.user_id）
-- 执行日期：2026-11-27
-- ============================================================

ALTER TABLE biz_oa_schedule
  ADD COLUMN participant_ids varchar(500) DEFAULT NULL COMMENT '参与人ID串(逗号分隔,关联sys_user.user_id)' AFTER participants;
