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
-- Table structure for table `pms_supplier_catalog`
--

DROP TABLE IF EXISTS `pms_supplier_catalog`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `pms_supplier_catalog` (
  `catalog_id` bigint NOT NULL AUTO_INCREMENT COMMENT '清单ID',
  `supplier_id` bigint NOT NULL COMMENT '供应商ID',
  `supplier_name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '供应商名称（冗余）',
  `material_id` bigint DEFAULT NULL COMMENT '物料ID',
  `material_code` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '物料编码',
  `material_name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '物料名称',
  `spec_model` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '规格型号',
  `unit` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '计量单位',
  `unit_price` decimal(15,4) NOT NULL COMMENT '供货单价（不含税）',
  `tax_rate` decimal(5,2) DEFAULT '13.00' COMMENT '税率',
  `min_order_qty` decimal(15,4) DEFAULT '1.0000' COMMENT '最小起订量',
  `delivery_cycle` int DEFAULT NULL COMMENT '交货周期（天）',
  `currency` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT 'CNY' COMMENT '货币类型',
  `price_effective_date` date DEFAULT NULL COMMENT '价格生效日期',
  `price_expire_date` date DEFAULT NULL COMMENT '价格失效日期',
  `status` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '1' COMMENT '状态（字典 pms_catalog_status）',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志（0存在 2删除）',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`catalog_id`),
  KEY `idx_catalog_supplier` (`supplier_id`),
  KEY `idx_catalog_material` (`material_id`),
  KEY `idx_catalog_status` (`status`)
) ENGINE=InnoDB AUTO_INCREMENT=12 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='供应商供货清单表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `pms_supplier_catalog`
--

/*!40000 ALTER TABLE `pms_supplier_catalog` DISABLE KEYS */;
INSERT INTO `pms_supplier_catalog` VALUES (1,1,'陆良县芳华辣椒种植专业合作社',1,'YL0001','干辣椒',NULL,'公斤',12.0000,9.00,100.0000,7,'CNY',NULL,NULL,'0','0','admin','2026-10-17 20:13:20','',NULL,NULL),(2,2,'三宝镇鲜椒收购站',2,'YL0002','鲜辣椒',NULL,'公斤',8.5000,9.00,100.0000,7,'CNY',NULL,NULL,'0','0','admin','2026-10-17 20:13:20','',NULL,NULL),(3,3,'陆良滇陆豆业经营部',3,'YL0003','蚕豆',NULL,'公斤',6.8000,9.00,100.0000,7,'CNY',NULL,NULL,'0','0','admin','2026-10-17 20:13:20','',NULL,NULL),(4,4,'云南盐业曲靖配送中心',5,'YL0005','食盐',NULL,'公斤',5.2000,9.00,100.0000,7,'CNY',NULL,NULL,'0','0','admin','2026-10-17 20:13:20','',NULL,NULL),(5,5,'陆良面粉厂',4,'YL0004','小麦粉',NULL,'公斤',4.5000,9.00,100.0000,7,'CNY',NULL,NULL,'0','0','admin','2026-10-17 20:13:20','',NULL,NULL),(6,5,'陆良面粉厂',6,'YL0006','麸皮',NULL,'公斤',2.8000,9.00,100.0000,7,'CNY',NULL,NULL,'0','0','admin','2026-10-17 20:13:20','',NULL,NULL),(7,6,'曲靖市宏发玻璃制品有限公司',7,'FL0001','玻璃瓶',NULL,'个',0.8500,9.00,100.0000,7,'CNY',NULL,NULL,'0','0','admin','2026-10-17 20:13:20','',NULL,NULL),(8,7,'曲靖金盖包装有限公司',8,'FL0002','瓶盖',NULL,'个',0.1200,9.00,100.0000,7,'CNY',NULL,NULL,'0','0','admin','2026-10-17 20:13:20','',NULL,NULL),(9,7,'曲靖金盖包装有限公司',9,'FL0003','标签',NULL,'张',0.0800,9.00,100.0000,7,'CNY',NULL,NULL,'0','0','admin','2026-10-17 20:13:20','',NULL,NULL),(10,8,'陆良华丰纸箱厂',10,'FL0004','纸箱',NULL,'个',3.5000,9.00,100.0000,7,'CNY',NULL,NULL,'0','0','admin','2026-10-17 20:13:20','',NULL,NULL),(11,9,'曲靖众合调味配料商行',5,'YL0005','食盐',NULL,'公斤',5.0000,9.00,100.0000,7,'CNY',NULL,NULL,'0','0','admin','2026-10-17 20:13:20','',NULL,NULL);
/*!40000 ALTER TABLE `pms_supplier_catalog` ENABLE KEYS */;

--
-- Table structure for table `mk_rebate_policy`
--

DROP TABLE IF EXISTS `mk_rebate_policy`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mk_rebate_policy` (
  `policy_id` bigint NOT NULL AUTO_INCREMENT COMMENT '阶梯ID',
  `policy_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '政策编号（同编号多行=阶梯组）',
  `policy_name` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '政策名称',
  `customer_id` bigint DEFAULT NULL COMMENT '客户ID（空=全部客户）',
  `basis` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '1' COMMENT '考核口径（1金额 2数量）',
  `period_type` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '1' COMMENT '周期类型（1月 2季 3年）',
  `tier_min` decimal(14,2) NOT NULL COMMENT '阶梯下限（含）',
  `tier_max` decimal(14,2) DEFAULT NULL COMMENT '阶梯上限（含，空=不封顶）',
  `rebate_rate` decimal(5,2) NOT NULL COMMENT '返利比例%',
  `start_date` date NOT NULL COMMENT '生效日期',
  `end_date` date NOT NULL COMMENT '失效日期',
  `status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（0启用 1停用）',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`policy_id`),
  KEY `idx_rp_no` (`policy_no`),
  KEY `idx_rp_customer` (`customer_id`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='返利政策（阶梯组）';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mk_rebate_policy`
--

/*!40000 ALTER TABLE `mk_rebate_policy` DISABLE KEYS */;
INSERT INTO `mk_rebate_policy` VALUES (1,'RP202610140001','CFSP-Demo-Rebate-Q4',1,'1','1',0.00,9999.00,1.50,'2026-10-01','2026-12-31','0','0','admin','2026-10-14 19:14:05','',NULL,'P2B6'),(2,'RP202610140001','CFSP-Demo-Rebate-Q4',1,'1','1',10000.00,NULL,3.00,'2026-10-01','2026-12-31','0','0','admin','2026-10-14 19:14:05','',NULL,'P2B6');
/*!40000 ALTER TABLE `mk_rebate_policy` ENABLE KEYS */;

--
-- Table structure for table `mk_rebate_settle`
--

DROP TABLE IF EXISTS `mk_rebate_settle`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mk_rebate_settle` (
  `settle_id` bigint NOT NULL AUTO_INCREMENT COMMENT '结算ID',
  `settle_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '结算单号',
  `customer_id` bigint NOT NULL COMMENT '客户ID',
  `customer_name` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '客户名称',
  `period` varchar(6) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '核算期间yyyyMM',
  `policy_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '政策编号',
  `policy_name` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '政策名称',
  `achieve_amount` decimal(14,2) DEFAULT '0.00' COMMENT '达成额',
  `rebate_rate` decimal(5,2) DEFAULT '0.00' COMMENT '返利比例%',
  `rebate_amount` decimal(14,2) DEFAULT '0.00' COMMENT '返利金额',
  `status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（0待兑现 1已兑现）',
  `redeem_type` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '兑现方式（抵货款/现金等）',
  `redeem_date` datetime DEFAULT NULL COMMENT '兑现时间',
  `redeem_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '兑现人',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  `offset_status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '冲抵状态（0未冲抵 1部分冲抵 2全部冲抵）',
  `offset_amount` decimal(14,2) DEFAULT '0.00' COMMENT '已冲抵累计金额',
  PRIMARY KEY (`settle_id`),
  UNIQUE KEY `uk_settle_no` (`settle_no`),
  KEY `idx_rs_customer` (`customer_id`),
  KEY `idx_rs_period` (`period`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='返利结算';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mk_rebate_settle`
--

/*!40000 ALTER TABLE `mk_rebate_settle` DISABLE KEYS */;
/*!40000 ALTER TABLE `mk_rebate_settle` ENABLE KEYS */;

--
-- Table structure for table `mk_rebate_offset`
--

DROP TABLE IF EXISTS `mk_rebate_offset`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mk_rebate_offset` (
  `offset_id` bigint NOT NULL AUTO_INCREMENT COMMENT '冲抵ID',
  `settle_id` bigint NOT NULL COMMENT '返利结算单ID',
  `offset_amount` decimal(14,2) NOT NULL COMMENT '本次冲抵金额',
  `offset_date` date NOT NULL COMMENT '冲抵日期',
  `audit_status` char(1) DEFAULT '0' COMMENT '审批状态（0待财务审核 1审核通过 2驳回）——一级审批，财务审核通过即生效',
  `audit_by` varchar(64) DEFAULT NULL COMMENT '审核人',
  `audit_time` datetime DEFAULT NULL COMMENT '审核时间',
  `audit_opinion` varchar(500) DEFAULT NULL COMMENT '审核意见',
  `msg_id` bigint DEFAULT NULL COMMENT '财务待办消息ID（消息中心推送，红票开票依据）',
  `create_by` varchar(64) DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`offset_id`),
  KEY `idx_offset_settle` (`settle_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='返利冲抵台账';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mk_rebate_offset`
--

/*!40000 ALTER TABLE `mk_rebate_offset` DISABLE KEYS */;
/*!40000 ALTER TABLE `mk_rebate_offset` ENABLE KEYS */;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2026-11-29 11:30:16
