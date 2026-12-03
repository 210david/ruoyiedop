-- 流程实例回收站（2026-12-03）
-- 流程监控删除流程实例前自动快照归档，支持在系统回收站中恢复或彻底删除
CREATE TABLE IF NOT EXISTS `flow_recycle_bin` (
  `recycle_id` bigint NOT NULL AUTO_INCREMENT COMMENT '归档记录ID',
  `instance_id` varchar(64) NOT NULL COMMENT '流程实例ID',
  `process_key` varchar(128) DEFAULT '' COMMENT '流程KEY',
  `process_name` varchar(200) DEFAULT '' COMMENT '流程名称',
  `title` varchar(500) DEFAULT '' COMMENT '流程标题',
  `business_key` varchar(64) DEFAULT '' COMMENT '业务单据ID',
  `start_user` varchar(64) DEFAULT '' COMMENT '发起人ID',
  `start_user_name` varchar(64) DEFAULT '' COMMENT '发起人姓名',
  `start_time` datetime DEFAULT NULL COMMENT '发起时间',
  `end_time` datetime DEFAULT NULL COMMENT '结束时间',
  `snapshot` longtext COMMENT '流程数据快照JSON（ACT_HI_*历史+变量大对象+审批意见+抄送+扩展）',
  `deleted_by` varchar(64) DEFAULT '' COMMENT '删除人',
  `deleted_time` datetime DEFAULT NULL COMMENT '删除时间',
  PRIMARY KEY (`recycle_id`),
  UNIQUE KEY `uk_instance_id` (`instance_id`),
  KEY `idx_deleted_time` (`deleted_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='流程实例回收站（删除快照归档）';
