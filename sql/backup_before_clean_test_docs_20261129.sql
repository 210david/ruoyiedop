-- MySQL dump 10.13  Distrib 8.0.42, for Win64 (x86_64)
--
-- Host: localhost    Database: RUOYI_DWX
-- ------------------------------------------------------
-- Server version	8.0.28

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!50503 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

--
-- Table structure for table `mk_contract`
--

DROP TABLE IF EXISTS `mk_contract`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mk_contract` (
  `contract_id` bigint NOT NULL AUTO_INCREMENT COMMENT '合同ID',
  `contract_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '合同编号',
  `contract_name` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '合同名称',
  `contract_type` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '合同类型（0新签 1续签 2增购 3升级）',
  `customer_id` bigint NOT NULL COMMENT '客户ID',
  `opportunity_id` bigint DEFAULT NULL COMMENT '关联商机ID',
  `contract_amount` decimal(14,2) NOT NULL COMMENT '合同金额',
  `sign_date` date NOT NULL COMMENT '签约日期',
  `effective_date` date NOT NULL COMMENT '生效日期',
  `expire_date` date DEFAULT NULL COMMENT '到期日期（为空表示长期有效）',
  `payment_method` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '付款方式（0一次性 1分期）',
  `contract_status` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '合同状态（0草稿 1审批中 2已生效 3已过期 4已终止）',
  `user_id` bigint DEFAULT NULL COMMENT '负责人ID',
  `dept_id` bigint DEFAULT NULL COMMENT '部门ID',
  `attachment` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '合同附件',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`contract_id`),
  UNIQUE KEY `uk_contract_no` (`contract_no`),
  KEY `idx_contract_customer` (`customer_id`),
  KEY `idx_contract_status` (`contract_status`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='合同表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mk_contract`
--

/*!40000 ALTER TABLE `mk_contract` DISABLE KEYS */;
INSERT INTO `mk_contract` VALUES (2,'HT202611270001','E2E测试合同-链路验证','1',1,NULL,3000.00,'2026-11-26','2026-11-26','2026-12-31','0','2',NULL,100,NULL,'0',NULL,'2026-11-27 00:35:39','','2026-11-27 00:35:50','端到端测试自动创建');
/*!40000 ALTER TABLE `mk_contract` ENABLE KEYS */;

--
-- Table structure for table `mk_contract_approve_log`
--

DROP TABLE IF EXISTS `mk_contract_approve_log`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mk_contract_approve_log` (
  `log_id` bigint NOT NULL AUTO_INCREMENT COMMENT '记录ID',
  `contract_id` bigint NOT NULL COMMENT '合同ID',
  `action_type` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '操作类型（1提交审批 2审批通过 3审批驳回 4终止）',
  `approve_opinion` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '审批意见',
  `approve_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '审批人',
  `approve_time` datetime DEFAULT NULL COMMENT '审批时间',
  PRIMARY KEY (`log_id`),
  KEY `idx_contract_id` (`contract_id`)
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='合同审批记录表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mk_contract_approve_log`
--

/*!40000 ALTER TABLE `mk_contract_approve_log` DISABLE KEYS */;
INSERT INTO `mk_contract_approve_log` VALUES (3,2,'1','提交审批','admin','2026-11-27 00:35:49'),(4,2,'2',NULL,'admin','2026-11-27 00:35:50');
/*!40000 ALTER TABLE `mk_contract_approve_log` ENABLE KEYS */;

--
-- Table structure for table `mk_order`
--

DROP TABLE IF EXISTS `mk_order`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mk_order` (
  `order_id` bigint NOT NULL AUTO_INCREMENT COMMENT '订单ID',
  `order_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '订单编号',
  `contract_id` bigint DEFAULT NULL COMMENT '关联合同ID',
  `customer_id` bigint NOT NULL COMMENT '客户ID',
  `order_amount` decimal(14,2) NOT NULL COMMENT '订单金额',
  `shipped_qty` decimal(18,4) DEFAULT '0.0000' COMMENT '已发货数量',
  `order_status` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '订单状态（0待发货 1已发货 2已完成 3已取消）',
  `logistics_company` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '物流公司',
  `tracking_no` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '物流单号',
  `deliver_time` datetime DEFAULT NULL COMMENT '发货时间',
  `finish_time` datetime DEFAULT NULL COMMENT '完成时间',
  `confirm_time` datetime DEFAULT NULL COMMENT '确认时间',
  `receive_time` datetime DEFAULT NULL COMMENT '签收时间',
  `receive_person` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '签收人',
  `cancel_reason` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '取消原因',
  `audit_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '审批人',
  `audit_time` datetime DEFAULT NULL COMMENT '审批时间',
  `audit_opinion` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '审批意见',
  `user_id` bigint DEFAULT NULL COMMENT '负责人ID',
  `dept_id` bigint DEFAULT NULL COMMENT '部门ID',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  `settle_type` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '结算方式（0现结 1账期）——个人客户强制0',
  PRIMARY KEY (`order_id`),
  UNIQUE KEY `uk_order_no` (`order_no`),
  KEY `idx_order_customer` (`customer_id`),
  KEY `idx_order_contract` (`contract_id`),
  KEY `idx_order_status` (`order_status`)
) ENGINE=InnoDB AUTO_INCREMENT=90011 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='订单表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mk_order`
--

/*!40000 ALTER TABLE `mk_order` DISABLE KEYS */;
INSERT INTO `mk_order` VALUES (1,'XS20261017001',NULL,1,7200.00,500.0000,'3',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'',NULL,'',4,104,'0','admin','2026-10-17 21:05:44','',NULL,'师宗县第一中学2026-2027学年食堂调味品首批供货（部分发货）','0'),(90001,'XS-TEST-20251125-004',NULL,90001,100.00,2.0000,'3',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'',NULL,'',NULL,NULL,'0','admin','2026-11-26 20:28:23','admin','2026-11-26 21:25:46','TEST-图1销售清单 XS-2025-11-25-004；钱美丽 老五香麻辣辣椒 2桶×50','0'),(90002,'XS-TEST-20261126-001',NULL,1,5850.00,500.0000,'2',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'admin','2026-11-26 21:00:12','88',NULL,NULL,'0','admin','2026-11-26 20:28:23','admin','2026-11-26 22:33:49','TEST-师宗一中；豆瓣酱300×11.5 + 香辣酱200×12.0；验证type4取价','0'),(90003,'SO202611260001',NULL,1,1.00,0.0000,'1',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,100,'2',NULL,'2026-11-26 20:51:53','admin','2026-11-26 20:51:53','SMOKE-NO-DRAFT-20261126','0'),(90004,'SO202611260002',NULL,1,1.00,0.0000,'0',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,100,'2',NULL,'2026-11-26 20:58:25','',NULL,'SMOKE-SAVE-DRAFT','0'),(90005,'SO202611260003',NULL,1,1.00,0.0000,'1',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,100,'2',NULL,'2026-11-26 20:58:25','admin','2026-11-26 20:58:25','SMOKE-SUBMIT-AUDIT','0'),(90009,'SO202611270001',2,1,1440.00,0.0000,'2',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'admin','2026-11-27 09:16:00','E2E测试审核通过',NULL,100,'2',NULL,'2026-11-27 09:14:48','admin','2026-11-27 09:16:00',NULL,'0'),(90010,'SO202611270002',2,1,1440.00,0.0000,'8',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'admin','2026-11-27 09:17:01','OK',NULL,100,'0',NULL,'2026-11-27 09:16:48','admin','2026-11-27 09:32:07',NULL,'0');
/*!40000 ALTER TABLE `mk_order` ENABLE KEYS */;

--
-- Table structure for table `mk_order_audit_log`
--

DROP TABLE IF EXISTS `mk_order_audit_log`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mk_order_audit_log` (
  `log_id` bigint NOT NULL AUTO_INCREMENT COMMENT '日志ID',
  `order_id` bigint NOT NULL COMMENT '订单ID',
  `audit_action` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '1' COMMENT '审核动作(1通过 2驳回)',
  `audit_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '审核人',
  `audit_time` datetime DEFAULT NULL COMMENT '审核时间',
  `audit_remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '审核意见',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  PRIMARY KEY (`log_id`),
  KEY `idx_log_order` (`order_id`)
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='销售订单审核日志';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mk_order_audit_log`
--

/*!40000 ALTER TABLE `mk_order_audit_log` DISABLE KEYS */;
INSERT INTO `mk_order_audit_log` VALUES (1,90002,'1','admin','2026-11-26 21:00:12','88',NULL),(2,90009,'1','admin','2026-11-27 09:16:00','E2E测试审核通过',NULL),(3,90010,'1','admin','2026-11-27 09:17:00','OK',NULL);
/*!40000 ALTER TABLE `mk_order_audit_log` ENABLE KEYS */;

--
-- Table structure for table `mk_order_item`
--

DROP TABLE IF EXISTS `mk_order_item`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mk_order_item` (
  `item_id` bigint NOT NULL AUTO_INCREMENT COMMENT '明细ID',
  `order_id` bigint NOT NULL COMMENT '订单ID',
  `line_no` int DEFAULT '0' COMMENT '行号',
  `material_id` bigint DEFAULT NULL COMMENT '物料ID（关联wms_material）',
  `material_code` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '物料编码',
  `product_name` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '商品名称',
  `product_spec` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '规格型号',
  `unit` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '单位',
  `quantity` decimal(18,2) DEFAULT NULL COMMENT '数量（支持小数）',
  `shipped_qty` decimal(18,2) DEFAULT '0.00' COMMENT '已发货数量',
  `unit_price` decimal(14,2) NOT NULL COMMENT '单价',
  `subtotal` decimal(14,2) NOT NULL COMMENT '小计',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`item_id`),
  KEY `idx_order_item_order` (`order_id`),
  KEY `idx_order_item_material` (`material_id`)
) ENGINE=InnoDB AUTO_INCREMENT=90011 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='订单明细表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mk_order_item`
--

/*!40000 ALTER TABLE `mk_order_item` DISABLE KEYS */;
INSERT INTO `mk_order_item` VALUES (1,1,1,12,'CP0001','豆瓣酱',NULL,'瓶',300.00,300.00,12.00,3600.00,'2026-10-17 21:05:44',NULL),(2,1,2,13,'CP0002','香辣酱',NULL,'瓶',200.00,200.00,12.00,2400.00,'2026-10-17 21:05:44',NULL),(3,1,3,15,'CP0004','酱腌菜',NULL,'袋',300.00,0.00,4.00,1200.00,'2026-10-17 21:05:44',NULL),(90001,90001,1,90001,'CP0090','老五香风味麻辣辣椒','4kg/桶','21',2.00,2.00,50.00,100.00,'2026-11-26 20:28:23','TEST-图1明细'),(90002,90002,1,12,'CP0001','豆瓣酱',NULL,'18',300.00,0.00,11.50,3450.00,'2026-11-26 20:28:23','TEST-type4命中价11.5'),(90003,90002,2,13,'CP0002','香辣酱',NULL,'18',200.00,0.00,12.00,2400.00,'2026-11-26 20:28:23','TEST-type4命中价12.0（压过type1=8.0）'),(90009,90010,1,12,'CP0001','豆瓣酱',NULL,'18',80.00,80.00,9.90,792.00,'2026-11-27 09:16:48',NULL),(90010,90010,2,13,'CP0002','香辣酱',NULL,'18',60.00,60.00,10.80,648.00,'2026-11-27 09:16:48',NULL);
/*!40000 ALTER TABLE `mk_order_item` ENABLE KEYS */;

--
-- Table structure for table `mk_order_return`
--

DROP TABLE IF EXISTS `mk_order_return`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mk_order_return` (
  `return_id` bigint NOT NULL AUTO_INCREMENT COMMENT '退货ID',
  `return_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '退货编号',
  `order_id` bigint NOT NULL COMMENT '订单ID',
  `shipment_id` bigint DEFAULT NULL COMMENT '关联发货单ID',
  `shipment_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '发货单号（冗余）',
  `order_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '订单编号',
  `customer_id` bigint DEFAULT NULL COMMENT '客户ID',
  `customer_name` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '客户名称',
  `warehouse_id` bigint DEFAULT NULL COMMENT '退货入库仓库ID',
  `warehouse_name` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '仓库名称（冗余）',
  `return_amount` decimal(14,2) NOT NULL COMMENT '退货金额',
  `total_qty` decimal(18,4) DEFAULT '0.0000' COMMENT '退货总数量',
  `return_reason` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '退货原因',
  `return_status` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '退货状态（0待审批 1已批准 2已驳回 3已退款）',
  `refund_amount` decimal(14,2) DEFAULT NULL COMMENT '退款金额',
  `refund_date` date DEFAULT NULL COMMENT '退款日期',
  `inbound_order_id` bigint DEFAULT NULL COMMENT '关联WMS入库单ID',
  `approve_opinion` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '审批意见',
  `approve_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '审批人',
  `approve_time` datetime DEFAULT NULL COMMENT '审批时间',
  `audit_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '审核人',
  `audit_time` datetime DEFAULT NULL COMMENT '审核时间',
  `audit_opinion` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '审核意见',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`return_id`),
  UNIQUE KEY `uk_return_no` (`return_no`),
  KEY `idx_return_order` (`order_id`)
) ENGINE=InnoDB AUTO_INCREMENT=12 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='订单退货表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mk_order_return`
--

/*!40000 ALTER TABLE `mk_order_return` DISABLE KEYS */;
INSERT INTO `mk_order_return` VALUES (6,'RT202611270001',90010,NULL,'',NULL,1,NULL,NULL,'',99.00,0.0000,'E2E测试-质量问题退货','1',NULL,NULL,NULL,'OK','admin','2026-11-27 09:18:26','',NULL,'','2',NULL,'2026-11-27 09:18:13','admin','2026-11-27 09:18:25',NULL),(7,'RT202611270002',90010,NULL,'',NULL,1,NULL,NULL,'',54.00,0.0000,'E2E复测-状态语义','2',NULL,NULL,NULL,'E2E驳回测试','admin','2026-11-27 09:25:04','',NULL,'','2',NULL,'2026-11-27 09:24:46','admin','2026-11-27 09:25:04',NULL),(8,'RT202611270003',90010,NULL,'',NULL,1,NULL,NULL,'',54.00,0.0000,'E2E复测-通过链','1',NULL,NULL,NULL,'OK','admin','2026-11-27 09:25:05','',NULL,'','2',NULL,'2026-11-27 09:25:04','admin','2026-11-27 09:25:04',NULL),(9,'RT202611270004',90010,NULL,'',NULL,1,NULL,NULL,'',54.00,0.0000,'复测驳回恢复','1',NULL,NULL,NULL,'系统自动审批（审批开关已关闭）','admin','2026-11-27 09:28:49','',NULL,'','2',NULL,'2026-11-27 09:28:48','admin','2026-11-27 09:28:48',NULL),(10,'RT202611270005',90010,NULL,'',NULL,1,NULL,NULL,'',54.00,0.0000,'人工审批模式复测','2',NULL,NULL,NULL,'fuCe','admin','2026-11-27 09:32:06','',NULL,'','2',NULL,'2026-11-27 09:31:50','admin','2026-11-27 09:32:06',NULL),(11,'RT202611270006',90010,NULL,'',NULL,1,NULL,NULL,'',54.00,0.0000,'人工审批通过链','3',54.00,'2026-11-27',NULL,'OK','admin','2026-11-27 09:32:07','',NULL,'','0',NULL,'2026-11-27 09:32:06','admin','2026-11-27 09:32:07',NULL);
/*!40000 ALTER TABLE `mk_order_return` ENABLE KEYS */;

--
-- Table structure for table `mk_order_return_approve_log`
--

DROP TABLE IF EXISTS `mk_order_return_approve_log`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mk_order_return_approve_log` (
  `log_id` bigint NOT NULL AUTO_INCREMENT COMMENT '记录ID',
  `return_id` bigint NOT NULL COMMENT '退货ID',
  `action_type` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '操作类型（1提交审批 2审批通过 3审批驳回）',
  `approve_opinion` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '审批意见',
  `approve_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '审批人',
  `approve_time` datetime DEFAULT NULL COMMENT '审批时间',
  PRIMARY KEY (`log_id`),
  KEY `idx_return_id` (`return_id`)
) ENGINE=InnoDB AUTO_INCREMENT=14 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='订单退货审批记录表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mk_order_return_approve_log`
--

/*!40000 ALTER TABLE `mk_order_return_approve_log` DISABLE KEYS */;
INSERT INTO `mk_order_return_approve_log` VALUES (2,6,'1','提交审批','admin','2026-11-27 09:18:25'),(3,6,'2','OK','admin','2026-11-27 09:18:25'),(4,7,'1','提交审批','admin','2026-11-27 09:25:03'),(5,7,'3','E2E驳回测试','admin','2026-11-27 09:25:04'),(6,8,'1','提交审批','admin','2026-11-27 09:25:04'),(7,8,'2','OK','admin','2026-11-27 09:25:04'),(8,9,'1','提交审批','admin','2026-11-27 09:28:48'),(9,9,'2','系统自动审批（审批开关已关闭）','admin','2026-11-27 09:28:48'),(10,10,'1','提交审批','admin','2026-11-27 09:31:50'),(11,10,'3','fuCe','admin','2026-11-27 09:32:06'),(12,11,'1','提交审批','admin','2026-11-27 09:32:06'),(13,11,'2','OK','admin','2026-11-27 09:32:06');
/*!40000 ALTER TABLE `mk_order_return_approve_log` ENABLE KEYS */;

--
-- Table structure for table `mk_sale_exchange`
--

DROP TABLE IF EXISTS `mk_sale_exchange`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mk_sale_exchange` (
  `exchange_id` bigint NOT NULL AUTO_INCREMENT COMMENT '换货单ID',
  `exchange_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '换货单号（XSH-）',
  `customer_id` bigint NOT NULL COMMENT '客户ID',
  `order_no` varchar(32) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '关联原销售订单号',
  `out_warehouse_id` bigint NOT NULL COMMENT '换出仓库ID',
  `in_warehouse_id` bigint NOT NULL COMMENT '换入仓库ID',
  `out_amount` decimal(14,2) DEFAULT '0.00' COMMENT '换出金额合计',
  `in_amount` decimal(14,2) DEFAULT '0.00' COMMENT '换入金额合计',
  `diff_amount` decimal(14,2) DEFAULT '0.00' COMMENT '换货差额（换出-换入，正数应收/负数应付）',
  `summary` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '摘要',
  `approve_opinion` varchar(500) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '审批意见',
  `approve_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '审批人',
  `approve_time` datetime DEFAULT NULL COMMENT '审批时间',
  `status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '4' COMMENT '状态（4草稿 0待审批 1审批通过待换货 2已驳回 3已完成已换货）',
  `is_reversed` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '是否已冲红',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '',
  `create_time` datetime DEFAULT NULL,
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '',
  `update_time` datetime DEFAULT NULL,
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `stock_done` char(1) COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '是否已过账出入库 0否 1是',
  PRIMARY KEY (`exchange_id`),
  UNIQUE KEY `uk_sale_exchange_no` (`exchange_no`),
  KEY `idx_exchange_cust` (`customer_id`)
) ENGINE=InnoDB AUTO_INCREMENT=8 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='销售换货单（换出出库+换入入库）';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mk_sale_exchange`
--

/*!40000 ALTER TABLE `mk_sale_exchange` DISABLE KEYS */;
INSERT INTO `mk_sale_exchange` VALUES (1,'XSH-202611260001',1,'XS-TEST-SMOKE',1,1,21.00,21.00,0.00,'冒烟测试草稿',NULL,NULL,NULL,'4','0','2','admin','2026-11-26 21:25:31','','2026-11-26 21:25:32',NULL,'0'),(2,'XSH-202611260002',1,'TEST-ORD-A',1,2,20.00,24.00,-4.00,'冒烟测试-审批链路','同意换货','admin','2026-11-26 21:50:09','3','0','0','admin','2026-11-26 21:49:40','upgrade_status_split','2026-11-26 23:27:34',NULL,'1'),(3,'XSH-202611260003',1,'TEST-ORD-B',1,2,36.00,30.00,6.00,'冒烟-驳回后重新提交','测试完毕','admin','2026-11-26 21:51:06','2','0','2','admin','2026-11-26 21:50:52','admin','2026-11-26 21:51:06',NULL,'0'),(4,'XSH-202611260004',1,'TEST-ORD-C',1,2,10.00,12.00,-2.00,'冒烟-两步过账','通过','admin','2026-11-26 22:26:35','3','0','0','admin','2026-11-26 22:26:35','upgrade_status_split','2026-11-26 23:27:34',NULL,'1'),(7,'XSH-202611270001',1,'SO202611270002',5,5,49.50,54.00,-4.50,'E2E回归-换货','OK','admin','2026-11-27 09:19:10','3','0','0','admin','2026-11-27 09:18:59','admin','2026-11-27 09:19:10',NULL,'1');
/*!40000 ALTER TABLE `mk_sale_exchange` ENABLE KEYS */;

--
-- Table structure for table `mk_sale_exchange_approve_log`
--

DROP TABLE IF EXISTS `mk_sale_exchange_approve_log`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mk_sale_exchange_approve_log` (
  `log_id` bigint NOT NULL AUTO_INCREMENT COMMENT '记录ID',
  `exchange_id` bigint NOT NULL COMMENT '换货单ID',
  `action_type` char(1) NOT NULL COMMENT '操作类型（1提交审批 2审批通过 3审批驳回）',
  `approve_opinion` varchar(500) DEFAULT NULL COMMENT '审批意见',
  `approve_by` varchar(64) DEFAULT NULL COMMENT '操作人',
  `approve_time` datetime DEFAULT NULL COMMENT '操作时间',
  PRIMARY KEY (`log_id`),
  KEY `idx_seal_exchange_id` (`exchange_id`)
) ENGINE=InnoDB AUTO_INCREMENT=12 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='销售换货审批记录';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mk_sale_exchange_approve_log`
--

/*!40000 ALTER TABLE `mk_sale_exchange_approve_log` DISABLE KEYS */;
INSERT INTO `mk_sale_exchange_approve_log` VALUES (1,2,'1','提交审批','admin','2026-11-26 21:49:50'),(2,2,'2','同意换货','admin','2026-11-26 21:50:09'),(3,3,'1','提交审批','admin','2026-11-26 21:50:53'),(4,3,'3','数量有误，驳回重提','admin','2026-11-26 21:50:53'),(5,3,'1','提交审批','admin','2026-11-26 21:50:53'),(6,3,'3','测试完毕','admin','2026-11-26 21:51:06'),(7,4,'1','提交审批','admin','2026-11-26 22:26:35'),(8,4,'2','通过','admin','2026-11-26 22:26:35'),(10,7,'1','提交审批','admin','2026-11-27 09:19:10'),(11,7,'2','OK','admin','2026-11-27 09:19:10');
/*!40000 ALTER TABLE `mk_sale_exchange_approve_log` ENABLE KEYS */;

--
-- Table structure for table `mk_sale_exchange_item`
--

DROP TABLE IF EXISTS `mk_sale_exchange_item`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mk_sale_exchange_item` (
  `item_id` bigint NOT NULL AUTO_INCREMENT COMMENT '明细ID',
  `exchange_id` bigint NOT NULL COMMENT '换货单ID',
  `direction` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '方向（0换出 1换入）',
  `material_id` bigint NOT NULL COMMENT '物料ID',
  `quantity` int NOT NULL COMMENT '数量',
  `unit_price` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '单价',
  `subtotal` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '小计',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  PRIMARY KEY (`item_id`),
  KEY `idx_sei_exchange` (`exchange_id`)
) ENGINE=InnoDB AUTO_INCREMENT=27 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='销售换货明细';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mk_sale_exchange_item`
--

/*!40000 ALTER TABLE `mk_sale_exchange_item` DISABLE KEYS */;
INSERT INTO `mk_sale_exchange_item` VALUES (1,1,'0',12,2,10.50,21.00,NULL),(2,1,'1',13,1,21.00,21.00,NULL),(5,2,'0',12,2,10.00,20.00,NULL),(6,2,'1',13,2,12.00,24.00,NULL),(13,3,'0',13,3,12.00,36.00,NULL),(14,3,'1',12,3,10.00,30.00,NULL),(17,4,'0',12,1,10.00,10.00,NULL),(18,4,'1',13,1,12.00,12.00,NULL),(25,7,'0',12,5,9.90,49.50,NULL),(26,7,'1',13,5,10.80,54.00,NULL);
/*!40000 ALTER TABLE `mk_sale_exchange_item` ENABLE KEYS */;

--
-- Table structure for table `mk_shipment`
--

DROP TABLE IF EXISTS `mk_shipment`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mk_shipment` (
  `shipment_id` bigint NOT NULL AUTO_INCREMENT COMMENT '发货单ID',
  `shipment_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '发货单号',
  `order_id` bigint DEFAULT NULL COMMENT '销售订单ID',
  `order_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '销售订单号（冗余）',
  `contract_id` bigint DEFAULT NULL COMMENT '合同ID',
  `contract_no` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '合同编号',
  `customer_id` bigint DEFAULT NULL COMMENT '客户ID',
  `customer_name` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '客户名称（冗余）',
  `warehouse_id` bigint DEFAULT NULL COMMENT '出库仓库ID',
  `warehouse_name` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '仓库名称（冗余）',
  `status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（0待提交 1待审核 2审核通过 3已出库 4已签收 5已驳回 6已作废）',
  `shipment_date` date DEFAULT NULL COMMENT '发货日期',
  `logistics_company` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '物流公司',
  `tracking_no` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '物流单号',
  `deliver_time` datetime DEFAULT NULL COMMENT '实际发货时间',
  `outbound_order_id` bigint DEFAULT NULL COMMENT '关联WMS出库单ID',
  `total_qty` decimal(18,4) DEFAULT '0.0000' COMMENT '发货总数量',
  `total_amount` decimal(18,2) DEFAULT '0.00' COMMENT '发货总金额',
  `receiver_name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '收货人',
  `receiver_phone` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '收货电话',
  `receiver_address` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '收货地址',
  `shipper_id` bigint DEFAULT NULL COMMENT '发货人ID',
  `shipper_name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '发货人姓名',
  `outbound_order_no` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '出库单号（手动填写，关联仓库出库单）',
  `audit_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '审核人',
  `audit_time` datetime DEFAULT NULL COMMENT '审核时间',
  `audit_opinion` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '审核意见',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志（0正常 2删除）',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`shipment_id`),
  UNIQUE KEY `uk_shipment_no` (`shipment_no`),
  KEY `idx_shipment_order` (`order_id`),
  KEY `idx_shipment_customer` (`customer_id`),
  KEY `idx_shipment_status` (`status`)
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='销售发货单';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mk_shipment`
--

/*!40000 ALTER TABLE `mk_shipment` DISABLE KEYS */;
INSERT INTO `mk_shipment` VALUES (1,'FH20261017001',1,'XS20261017001',NULL,NULL,1,'师宗县第一中学',5,'成品库','2','2026-10-17',NULL,NULL,NULL,NULL,500.0000,6000.00,'李老师',NULL,'师宗县第一中学食堂',NULL,'刘洋',NULL,NULL,NULL,NULL,'0','admin','2026-10-17 21:05:44','',NULL,NULL),(2,'SH202611250001',1,'XS20261017001',NULL,NULL,1,'师宗县第一中学',NULL,NULL,'0',NULL,NULL,NULL,NULL,NULL,10.0000,40.00,'www',NULL,'www',NULL,NULL,NULL,NULL,NULL,NULL,'0',NULL,'2026-11-25 11:07:26','',NULL,NULL),(5,'SH202611270001',90010,'SO202611270002',NULL,NULL,1,'师宗县第一中学',5,'成品库','1','2026-11-27',NULL,NULL,NULL,8,140.0000,1440.00,NULL,NULL,NULL,NULL,NULL,'CK202611270001',NULL,NULL,NULL,'0','admin','2026-11-27 09:17:00','',NULL,'由销售开单出库自动生成，出库单号：CK202611270001');
/*!40000 ALTER TABLE `mk_shipment` ENABLE KEYS */;

--
-- Table structure for table `mk_shipment_detail`
--

DROP TABLE IF EXISTS `mk_shipment_detail`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mk_shipment_detail` (
  `detail_id` bigint NOT NULL AUTO_INCREMENT COMMENT '明细ID',
  `shipment_id` bigint NOT NULL COMMENT '发货单ID',
  `order_item_id` bigint DEFAULT NULL COMMENT '订单明细ID',
  `product_name` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '商品名称',
  `product_spec` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '规格型号',
  `material_id` bigint DEFAULT NULL COMMENT '物料ID',
  `material_code` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '物料编码（冗余）',
  `material_name` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '物料名称（冗余）',
  `spec_model` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '规格型号（冗余）',
  `unit` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '单位（冗余）',
  `batch_no` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '发货批次号（出库自动携带）',
  `order_qty` decimal(18,4) DEFAULT NULL COMMENT '订单数量',
  `ship_qty` decimal(18,4) DEFAULT NULL COMMENT '本次发货数量',
  `unit_price` decimal(18,2) DEFAULT NULL COMMENT '单价',
  `amount` decimal(18,2) DEFAULT NULL COMMENT '金额',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`detail_id`),
  KEY `idx_detail_shipment` (`shipment_id`)
) ENGINE=InnoDB AUTO_INCREMENT=9 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='销售发货单明细';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mk_shipment_detail`
--

/*!40000 ALTER TABLE `mk_shipment_detail` DISABLE KEYS */;
INSERT INTO `mk_shipment_detail` VALUES (1,1,NULL,'豆瓣酱',NULL,12,'CP0001','豆瓣酱',NULL,'瓶','CP20260920-01',300.0000,300.0000,12.00,3600.00,'0','admin','2026-10-17 21:05:44','',NULL,NULL),(2,1,NULL,'香辣酱',NULL,13,'CP0002','香辣酱',NULL,'瓶','CP20260920-02',200.0000,200.0000,12.00,2400.00,'0','admin','2026-10-17 21:05:44','',NULL,NULL),(3,2,3,'酱腌菜',NULL,NULL,NULL,NULL,NULL,'袋',NULL,NULL,10.0000,4.00,40.00,'0',NULL,'2026-11-25 11:07:26','',NULL,NULL),(7,5,90009,'豆瓣酱',NULL,NULL,NULL,NULL,NULL,'18',NULL,NULL,80.0000,9.90,792.00,'0','admin','2026-11-27 09:17:00','',NULL,'销售开单出库自动带出'),(8,5,90010,'香辣酱',NULL,NULL,NULL,NULL,NULL,'18',NULL,NULL,60.0000,10.80,648.00,'0','admin','2026-11-27 09:17:00','',NULL,'销售开单出库自动带出');
/*!40000 ALTER TABLE `mk_shipment_detail` ENABLE KEYS */;

--
-- Table structure for table `pms_purchase_order`
--

DROP TABLE IF EXISTS `pms_purchase_order`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `pms_purchase_order` (
  `order_id` bigint NOT NULL AUTO_INCREMENT COMMENT '订单ID',
  `order_no` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '采购单号',
  `request_id` bigint DEFAULT NULL COMMENT '关联申请ID',
  `request_no` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '关联申请单号（冗余）',
  `contract_id` bigint DEFAULT NULL COMMENT '关联合同ID',
  `contract_no` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '关联合同编号（冗余）',
  `supplier_id` bigint DEFAULT NULL COMMENT '供应商ID',
  `supplier_name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '供应商名称（冗余）',
  `warehouse_id` bigint DEFAULT NULL COMMENT '目标仓库ID',
  `status` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（字典 pms_order_status）',
  `order_date` date DEFAULT NULL COMMENT '采购日期',
  `expect_delivery_date` date DEFAULT NULL COMMENT '预计交货日期',
  `actual_delivery_date` date DEFAULT NULL COMMENT '实际交货日期',
  `total_qty` decimal(14,2) DEFAULT '0.00' COMMENT '总数量',
  `total_amount` decimal(14,2) DEFAULT '0.00' COMMENT '总金额',
  `received_amount` decimal(14,2) DEFAULT '0.00' COMMENT '已收金额',
  `paid_amount` decimal(10,2) DEFAULT '0.00' COMMENT '??????',
  `buyer_id` bigint DEFAULT NULL COMMENT '采购员ID',
  `buyer_name` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '采购员姓名（冗余）',
  `dept_id` bigint DEFAULT NULL COMMENT '部门ID',
  `dept_name` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '部门名称（冗余）',
  `payment_method` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '付款方式（字典 wms_payment_method）',
  `payment_days` int DEFAULT '0' COMMENT '账期天数',
  `settlement_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '结算方式（字典 wms_settlement_type）',
  `currency` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT 'CNY' COMMENT '结算币种（字典 wms_currency）',
  `delivery_address` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '交货地址',
  `audit_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '审批人',
  `audit_time` datetime DEFAULT NULL COMMENT '审批时间',
  `audit_opinion` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '审批意见',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志（0存在 2删除）',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`order_id`),
  UNIQUE KEY `uk_order_no` (`order_no`),
  KEY `idx_order_status` (`status`),
  KEY `idx_order_supplier` (`supplier_id`),
  KEY `idx_order_buyer` (`buyer_id`),
  KEY `idx_order_request` (`request_id`),
  KEY `idx_order_date` (`order_date`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='采购订单表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `pms_purchase_order`
--

/*!40000 ALTER TABLE `pms_purchase_order` DISABLE KEYS */;
INSERT INTO `pms_purchase_order` VALUES (1,'CG20261017001',NULL,NULL,NULL,NULL,1,'陆良县芳华辣椒种植专业合作社',1,'5','2026-10-15','2026-10-17','2026-10-17',1000.00,12000.00,12000.00,0.00,14,'曹阳',202,'采购组','1',30,'1','CNY','陆良县青山工业园区滇味鲜原料库',NULL,NULL,NULL,'0','admin','2026-10-17 21:04:16','',NULL,'干辣椒秋季备货采购（已全部入库）'),(2,'CG20261017002',NULL,NULL,NULL,NULL,6,'曲靖市宏发玻璃制品有限公司',3,'3','2026-10-17','2026-11-01',NULL,5000.00,4250.00,0.00,0.00,14,'曹阳',202,'采购组','2',45,'2','CNY','陆良县青山工业园区滇味鲜包材库',NULL,NULL,NULL,'0','admin','2026-10-17 21:05:44','',NULL,'玻璃瓶月度采购（待到货）');
/*!40000 ALTER TABLE `pms_purchase_order` ENABLE KEYS */;

--
-- Table structure for table `pms_purchase_order_detail`
--

DROP TABLE IF EXISTS `pms_purchase_order_detail`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `pms_purchase_order_detail` (
  `detail_id` bigint NOT NULL AUTO_INCREMENT COMMENT '明细ID',
  `order_id` bigint NOT NULL COMMENT '采购订单ID',
  `request_detail_id` bigint DEFAULT NULL COMMENT '关联申请明细ID',
  `material_id` bigint DEFAULT NULL COMMENT '物料ID',
  `material_code` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '物料编码（冗余）',
  `material_name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '物料名称（冗余）',
  `spec_model` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '规格型号（冗余）',
  `unit` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '单位（冗余）',
  `qty` decimal(14,2) DEFAULT NULL COMMENT '采购数量',
  `unit_price` decimal(14,2) DEFAULT NULL COMMENT '单价',
  `amount` decimal(14,2) DEFAULT NULL COMMENT '金额',
  `received_qty` decimal(14,2) DEFAULT '0.00' COMMENT '已收数量',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`detail_id`),
  KEY `idx_order_detail_order` (`order_id`),
  KEY `idx_order_detail_material` (`material_id`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='采购订单明细表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `pms_purchase_order_detail`
--

/*!40000 ALTER TABLE `pms_purchase_order_detail` DISABLE KEYS */;
INSERT INTO `pms_purchase_order_detail` VALUES (1,1,NULL,1,'YL0001','干辣椒',NULL,'公斤',1000.00,12.00,12000.00,1000.00,'0','admin','2026-10-17 21:04:16','',NULL,NULL),(2,2,NULL,7,'FL0001','玻璃瓶',NULL,'个',5000.00,0.85,4250.00,0.00,'0','admin','2026-10-17 21:05:44','',NULL,NULL);
/*!40000 ALTER TABLE `pms_purchase_order_detail` ENABLE KEYS */;

--
-- Table structure for table `wms_inbound_order`
--

DROP TABLE IF EXISTS `wms_inbound_order`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `wms_inbound_order` (
  `order_id` bigint NOT NULL AUTO_INCREMENT COMMENT '入库单ID',
  `order_no` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '入库单号',
  `order_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '入库类型（字典 wms_inbound_type）',
  `supplier_id` bigint DEFAULT NULL COMMENT '供应商ID',
  `warehouse_id` bigint NOT NULL COMMENT '目标仓库ID',
  `status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（0草稿 1待收货 2待上架 3已完成 4已作废）',
  `inbound_date` datetime DEFAULT NULL COMMENT '预计入库日期',
  `complete_date` datetime DEFAULT NULL COMMENT '实际完成日期',
  `total_qty` decimal(18,2) DEFAULT '0.00' COMMENT '总数量',
  `total_amount` decimal(18,2) DEFAULT '0.00' COMMENT '总金额',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  `dept_id` bigint DEFAULT NULL COMMENT '归属部门(数据权限)',
  PRIMARY KEY (`order_id`),
  UNIQUE KEY `uk_inbound_order_no` (`order_no`),
  KEY `idx_inbound_status` (`status`),
  KEY `idx_inbound_warehouse` (`warehouse_id`),
  KEY `idx_inbound_supplier` (`supplier_id`),
  KEY `idx_dept_id` (`dept_id`)
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='入库单头表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `wms_inbound_order`
--

/*!40000 ALTER TABLE `wms_inbound_order` DISABLE KEYS */;
INSERT INTO `wms_inbound_order` VALUES (1,'RK20261017001','1',1,1,'3','2026-10-17 00:00:00','2026-10-17 00:00:00',1000.00,12000.00,'0','admin','2026-10-17 21:04:16','',NULL,NULL,201),(2,'RK20261017002','2',NULL,4,'3','2026-10-16 00:00:00','2026-10-16 00:00:00',2600.00,0.00,'0','admin','2026-10-17 21:05:44','',NULL,NULL,201),(3,'RK20261017003','2',NULL,5,'3','2026-10-16 00:00:00','2026-10-16 00:00:00',3600.00,0.00,'0','admin','2026-10-17 21:05:44','',NULL,NULL,201),(4,'RK202611260001','0',NULL,1,'1','2026-11-26 00:00:00',NULL,1.00,1.00,'2',NULL,'2026-11-26 19:31:40','','2026-11-26 19:31:40','一步式冒烟测试-可删',NULL);
/*!40000 ALTER TABLE `wms_inbound_order` ENABLE KEYS */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb3 */ ;
/*!50003 SET character_set_results = utf8mb3 */ ;
/*!50003 SET collation_connection  = utf8_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'STRICT_TRANS_TABLES,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_wms_inbound_order_dept` BEFORE INSERT ON `wms_inbound_order` FOR EACH ROW BEGIN IF NEW.dept_id IS NULL AND NEW.create_by IS NOT NULL THEN SET NEW.dept_id = (SELECT u.dept_id FROM sys_user u WHERE u.user_name = NEW.create_by LIMIT 1); END IF; END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `wms_inbound_order_detail`
--

DROP TABLE IF EXISTS `wms_inbound_order_detail`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `wms_inbound_order_detail` (
  `detail_id` bigint NOT NULL AUTO_INCREMENT COMMENT '明细ID',
  `order_id` bigint NOT NULL COMMENT '入库单ID',
  `material_id` bigint NOT NULL COMMENT '物料ID',
  `plan_qty` decimal(18,2) DEFAULT '0.00' COMMENT '计划数量',
  `received_qty` decimal(18,2) DEFAULT '0.00' COMMENT '已收数量',
  `putaway_qty` decimal(18,2) DEFAULT '0.00' COMMENT '已上架数量',
  `batch_no` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '批次号',
  `batch_id` bigint DEFAULT NULL COMMENT '批次ID（food_batch）',
  `ext_batch_no` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '外部批次号（供应商批次）',
  `production_date` date DEFAULT NULL COMMENT '生产日期',
  `expiry_date` date DEFAULT NULL COMMENT '保质期至',
  `location_id` bigint DEFAULT NULL COMMENT '上架库位ID',
  `unit_price` decimal(18,2) DEFAULT '0.00' COMMENT '单价',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`detail_id`),
  KEY `idx_inbound_detail_order` (`order_id`),
  KEY `idx_inbound_detail_material` (`material_id`)
) ENGINE=InnoDB AUTO_INCREMENT=8 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='入库单明细表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `wms_inbound_order_detail`
--

/*!40000 ALTER TABLE `wms_inbound_order_detail` DISABLE KEYS */;
INSERT INTO `wms_inbound_order_detail` VALUES (1,1,1,1000.00,1000.00,1000.00,'GJ20261015-01',NULL,NULL,'2026-10-15','2027-10-15',NULL,12.00,'0','admin','2026-10-17 21:04:16','',NULL,NULL),(2,2,11,2600.00,2600.00,2600.00,'FJ20260601-01',NULL,NULL,'2026-06-01','2027-06-01',NULL,0.00,'0','admin','2026-10-17 21:05:44','',NULL,NULL),(3,3,12,1200.00,1200.00,1200.00,'CP20260920-01',NULL,NULL,'2026-09-20','2027-09-20',NULL,0.00,'0','admin','2026-10-17 21:05:44','',NULL,NULL),(4,3,13,1200.00,1200.00,1200.00,'CP20260920-02',NULL,NULL,'2026-09-20','2027-09-20',NULL,0.00,'0','admin','2026-10-17 21:05:44','',NULL,NULL),(5,3,14,800.00,800.00,800.00,'CP20260920-03',NULL,NULL,'2026-09-20','2027-09-20',NULL,0.00,'0','admin','2026-10-17 21:05:44','',NULL,NULL),(6,3,15,400.00,400.00,400.00,'CP20260920-04',NULL,NULL,'2026-09-20','2027-09-20',NULL,0.00,'0','admin','2026-10-17 21:05:44','',NULL,NULL),(7,4,15,1.00,0.00,0.00,NULL,NULL,NULL,NULL,NULL,NULL,1.00,'0',NULL,'2026-11-26 19:31:40','',NULL,NULL);
/*!40000 ALTER TABLE `wms_inbound_order_detail` ENABLE KEYS */;

--
-- Table structure for table `wms_inventory`
--

DROP TABLE IF EXISTS `wms_inventory`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `wms_inventory` (
  `inventory_id` bigint NOT NULL AUTO_INCREMENT COMMENT '库存ID',
  `material_id` bigint NOT NULL COMMENT '物料ID',
  `warehouse_id` bigint NOT NULL COMMENT '仓库ID',
  `location_id` bigint NOT NULL COMMENT '库位ID',
  `batch_no` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '批次号',
  `production_date` date DEFAULT NULL,
  `expiry_date` date DEFAULT NULL,
  `qty` decimal(18,2) DEFAULT '0.00' COMMENT '可用数量',
  `lock_qty` decimal(18,2) DEFAULT '0.00' COMMENT '锁定数量',
  `version` int DEFAULT '0' COMMENT '乐观锁版本号',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`inventory_id`),
  UNIQUE KEY `uk_inventory` (`material_id`,`warehouse_id`,`location_id`,`batch_no`),
  KEY `idx_inventory_material` (`material_id`),
  KEY `idx_inventory_warehouse` (`warehouse_id`),
  KEY `idx_inventory_location` (`location_id`)
) ENGINE=InnoDB AUTO_INCREMENT=16 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='库存表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `wms_inventory`
--

/*!40000 ALTER TABLE `wms_inventory` DISABLE KEYS */;
INSERT INTO `wms_inventory` VALUES (1,1,1,0,'GJ20261015-01','2026-10-15','2027-10-15',1000.00,0.00,0,'0','admin','2026-10-17 21:05:44','',NULL,NULL),(2,11,4,0,'FJ20260601-01','2026-06-01','2027-06-01',2600.00,0.00,0,'0','admin','2026-10-17 21:05:44','',NULL,NULL),(3,12,5,0,'CP20260920-01','2026-09-20','2027-09-20',815.00,0.00,0,'0','admin','2026-10-17 21:05:44','admin','2026-11-27 09:19:10',NULL),(4,13,5,0,'CP20260920-02','2026-09-20','2027-09-20',940.00,0.00,0,'0','admin','2026-10-17 21:05:44','admin','2026-11-27 09:17:00',NULL),(5,14,5,0,'CP20260920-03','2026-09-20','2027-09-20',800.00,0.00,0,'0','admin','2026-10-17 21:05:44','',NULL,NULL),(6,15,5,0,'CP20260920-04','2026-09-20','2027-09-20',400.00,0.00,0,'0','admin','2026-10-17 21:05:44','',NULL,NULL),(8,12,3,0,'',NULL,NULL,0.00,0.00,0,'0','admin','2026-11-26 21:39:54','admin','2026-11-26 21:48:07',NULL),(9,12,1,0,'',NULL,NULL,-3.00,0.00,0,'0','admin','2026-11-26 21:50:09','admin','2026-11-26 23:35:35',NULL),(10,13,2,0,'',NULL,NULL,3.00,0.00,0,'0','admin','2026-11-26 21:50:09','admin','2026-11-26 23:35:35',NULL),(15,13,5,0,'',NULL,NULL,5.00,0.00,0,'0','admin','2026-11-27 09:19:10','admin','2026-11-27 09:19:10',NULL);
/*!40000 ALTER TABLE `wms_inventory` ENABLE KEYS */;

--
-- Table structure for table `wms_inventory_log`
--

DROP TABLE IF EXISTS `wms_inventory_log`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `wms_inventory_log` (
  `log_id` bigint NOT NULL AUTO_INCREMENT COMMENT '流水ID',
  `material_id` bigint NOT NULL COMMENT '物料ID',
  `warehouse_id` bigint NOT NULL COMMENT '仓库ID',
  `location_id` bigint DEFAULT NULL COMMENT '库位ID',
  `batch_no` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '批次号',
  `change_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '变动类型（字典 wms_change_type）',
  `change_qty` decimal(18,2) NOT NULL COMMENT '变动数量（正增负减）',
  `before_qty` decimal(18,2) DEFAULT '0.00' COMMENT '变动前数量',
  `after_qty` decimal(18,2) DEFAULT '0.00' COMMENT '变动后数量',
  `ref_order_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '关联单据类型',
  `ref_order_no` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '关联业务单据号',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '操作人',
  `create_time` datetime DEFAULT NULL COMMENT '操作时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`log_id`),
  KEY `idx_log_material` (`material_id`),
  KEY `idx_log_warehouse` (`warehouse_id`),
  KEY `idx_log_ref_order` (`ref_order_no`),
  KEY `idx_log_create_time` (`create_time`)
) ENGINE=InnoDB AUTO_INCREMENT=26 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='库存流水表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `wms_inventory_log`
--

/*!40000 ALTER TABLE `wms_inventory_log` DISABLE KEYS */;
INSERT INTO `wms_inventory_log` VALUES (3,12,1,NULL,'','exchange_out',-2.00,0.00,0.00,'trade_billing','XSH-202611260002','admin','2026-11-26 21:50:09','销售换货换出出库（负库存欠货）'),(4,13,2,NULL,'','exchange_in',2.00,0.00,0.00,'trade_billing','XSH-202611260002','admin','2026-11-26 21:50:09','销售换货换入入库'),(5,12,1,NULL,'','exchange_out',-1.00,0.00,0.00,'trade_billing','XSH-202611260004','admin','2026-11-26 22:26:36','销售换货换出出库（负库存欠货）'),(6,13,2,NULL,'','exchange_in',1.00,0.00,0.00,'trade_billing','XSH-202611260004','admin','2026-11-26 22:26:36','销售换货换入入库'),(22,12,5,NULL,'CP20260920-01','outbound',-80.00,900.00,820.00,'sale_billing','CK202611270001','admin','2026-11-27 09:17:00','销售开单快速出库'),(23,13,5,NULL,'CP20260920-02','outbound',-60.00,1000.00,940.00,'sale_billing','CK202611270001','admin','2026-11-27 09:17:00','销售开单快速出库'),(24,12,5,NULL,'CP20260920-01','exchange_out',-5.00,820.00,815.00,'trade_billing','XSH-202611270001','admin','2026-11-27 09:19:10','销售换货换出出库'),(25,13,5,NULL,'','exchange_in',5.00,0.00,5.00,'trade_billing','XSH-202611270001','admin','2026-11-27 09:19:10','销售换货换入入库');
/*!40000 ALTER TABLE `wms_inventory_log` ENABLE KEYS */;

--
-- Table structure for table `wms_outbound_order`
--

DROP TABLE IF EXISTS `wms_outbound_order`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `wms_outbound_order` (
  `order_id` bigint NOT NULL AUTO_INCREMENT COMMENT '出库单ID',
  `order_no` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '出库单号',
  `order_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '出库类型（字典 wms_outbound_type）',
  `warehouse_id` bigint NOT NULL COMMENT '出库仓库ID',
  `status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（0草稿 1待拣货 2复核中 3已完成 4已作废）',
  `wave_id` bigint DEFAULT NULL COMMENT '所属波次ID',
  `outbound_date` datetime DEFAULT NULL COMMENT '预计出库日期',
  `complete_date` datetime DEFAULT NULL COMMENT '实际完成日期',
  `total_qty` decimal(18,2) DEFAULT '0.00' COMMENT '总数量',
  `red_flag` char(1) COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '冲红标识（0正常 1红字反冲）',
  `red_ref_no` varchar(50) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '红冲关联单号（冲红单存原单号；原单非空=已冲红）',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  `dept_id` bigint DEFAULT NULL COMMENT '归属部门(数据权限)',
  PRIMARY KEY (`order_id`),
  UNIQUE KEY `uk_outbound_order_no` (`order_no`),
  KEY `idx_outbound_status` (`status`),
  KEY `idx_outbound_warehouse` (`warehouse_id`),
  KEY `idx_outbound_wave` (`wave_id`),
  KEY `idx_dept_id` (`dept_id`),
  KEY `idx_red_flag` (`red_flag`)
) ENGINE=InnoDB AUTO_INCREMENT=9 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='出库单头表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `wms_outbound_order`
--

/*!40000 ALTER TABLE `wms_outbound_order` DISABLE KEYS */;
INSERT INTO `wms_outbound_order` VALUES (8,'CK202611270001','0',5,'3',NULL,'2026-11-27 09:17:00','2026-11-27 09:17:00',140.00,'0',NULL,'0','admin','2026-11-27 09:17:00','',NULL,'销售开单出库，关联订单：SO202611270002',100);
/*!40000 ALTER TABLE `wms_outbound_order` ENABLE KEYS */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb3 */ ;
/*!50003 SET character_set_results = utf8mb3 */ ;
/*!50003 SET collation_connection  = utf8_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'STRICT_TRANS_TABLES,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_wms_outbound_order_dept` BEFORE INSERT ON `wms_outbound_order` FOR EACH ROW BEGIN IF NEW.dept_id IS NULL AND NEW.create_by IS NOT NULL THEN SET NEW.dept_id = (SELECT u.dept_id FROM sys_user u WHERE u.user_name = NEW.create_by LIMIT 1); END IF; END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `wms_outbound_order_detail`
--

DROP TABLE IF EXISTS `wms_outbound_order_detail`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `wms_outbound_order_detail` (
  `detail_id` bigint NOT NULL AUTO_INCREMENT COMMENT '明细ID',
  `order_id` bigint NOT NULL COMMENT '出库单ID',
  `material_id` bigint NOT NULL COMMENT '物料ID',
  `batch_no` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '指定批次号',
  `batch_id` bigint DEFAULT NULL COMMENT '批次ID（food_batch）',
  `fefo_batch_no` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT 'FEFO推荐批次号',
  `change_reason` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '换批原因（与FEFO推荐不一致时必填）',
  `plan_qty` decimal(18,2) DEFAULT '0.00' COMMENT '计划数量',
  `actual_qty` decimal(18,2) DEFAULT '0.00' COMMENT '实际复核数量',
  `location_id` bigint DEFAULT NULL COMMENT '拣货库位ID',
  `pick_qty` decimal(18,2) DEFAULT '0.00' COMMENT '已拣货数量',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  `material_code` varchar(64) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '商品编码冗余',
  `material_name` varchar(128) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '商品名称冗余',
  `spec_model` varchar(128) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '规格型号冗余',
  `unit` varchar(32) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '计量单位冗余',
  PRIMARY KEY (`detail_id`),
  KEY `idx_outbound_detail_order` (`order_id`),
  KEY `idx_outbound_detail_material` (`material_id`)
) ENGINE=InnoDB AUTO_INCREMENT=9 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='出库单明细表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `wms_outbound_order_detail`
--

/*!40000 ALTER TABLE `wms_outbound_order_detail` DISABLE KEYS */;
INSERT INTO `wms_outbound_order_detail` VALUES (7,8,12,'CP20260920-01',NULL,NULL,NULL,80.00,80.00,NULL,80.00,'0','',NULL,'',NULL,NULL,NULL,NULL,NULL,NULL),(8,8,13,'CP20260920-02',NULL,NULL,NULL,60.00,60.00,NULL,60.00,'0','',NULL,'',NULL,NULL,NULL,NULL,NULL,NULL);
/*!40000 ALTER TABLE `wms_outbound_order_detail` ENABLE KEYS */;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2026-11-29 11:24:58
