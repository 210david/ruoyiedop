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
-- Table structure for table `mk_customer`
--

DROP TABLE IF EXISTS `mk_customer`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mk_customer` (
  `customer_id` bigint NOT NULL AUTO_INCREMENT COMMENT '客户ID',
  `customer_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '客户编号',
  `customer_name` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '企业名称',
  `credit_code` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '统一社会信用代码',
  `customer_level` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '3' COMMENT '客户等级（1KA 2重要 3普通 4潜在）',
  `customer_source` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '客户来源（字典）',
  `industry` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '所属行业（字典）',
  `company_size` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '企业规模（字典）',
  `province` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '省',
  `city` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '市',
  `district` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '区',
  `address` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '详细地址',
  `website` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '官网',
  `customer_status` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '客户状态（0活跃 1沉默 2流失）',
  `first_contact_date` date DEFAULT NULL COMMENT '首次接触时间',
  `cooperation_date` date DEFAULT NULL COMMENT '合作开始时间',
  `total_amount` decimal(14,2) DEFAULT '0.00' COMMENT '累计交易额',
  `user_id` bigint DEFAULT NULL COMMENT '负责人ID',
  `dept_id` bigint DEFAULT NULL COMMENT '部门ID',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志（0存在 2删除）',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  `credit_limit` decimal(14,2) DEFAULT '0.00' COMMENT '信用额度上限（0=不启用信用控制）',
  `credit_days` int DEFAULT '0' COMMENT '账期天数',
  `credit_status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '信用状态（0正常 1冻结）',
  `customer_type` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '1' COMMENT '客户类型（1企业客户 2经销商 3个人客户）',
  `category_id` bigint DEFAULT NULL COMMENT '客户分类ID（mk_customer_category）',
  `parent_customer_id` bigint DEFAULT NULL COMMENT '上级经销商ID（仅经销商使用）',
  `contact_phone` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '个人客户手机号（本期明文存储，接口层统一脱敏）',
  PRIMARY KEY (`customer_id`),
  UNIQUE KEY `uk_customer_no` (`customer_no`),
  UNIQUE KEY `uk_phone` (`contact_phone`),
  KEY `idx_customer_name` (`customer_name`),
  KEY `idx_customer_user` (`user_id`),
  KEY `idx_customer_dept` (`dept_id`),
  KEY `idx_customer_level` (`customer_level`),
  KEY `idx_customer_type` (`customer_type`),
  KEY `idx_parent` (`parent_customer_id`),
  KEY `idx_customer_category` (`category_id`)
) ENGINE=InnoDB AUTO_INCREMENT=90002 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='企业客户表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mk_customer`
--

/*!40000 ALTER TABLE `mk_customer` DISABLE KEYS */;
INSERT INTO `mk_customer` VALUES (1,'KH0001','师宗县第一中学',NULL,'3','0','教育',NULL,NULL,'曲靖市','师宗县',NULL,NULL,'0',NULL,NULL,0.00,NULL,NULL,'0','admin','2026-10-17 18:55:25','',NULL,NULL,0.00,0,'0','1',17,NULL,NULL),(11,'KH0002','陆良县中枢小学',NULL,'3','2','教育','0','云南省','曲靖市','陆良县','陆良县中枢街道',NULL,'0','2026-06-01','2026-09-01',0.00,4,104,'0','admin','2026-10-17 20:12:22','',NULL,'食堂调味品供货',50000.00,30,'0','1',3,NULL,NULL),(12,'KH0003','曲靖市第二人民医院',NULL,'2','2','医疗卫生','0','云南省','曲靖市','麒麟区','麒麟区文昌街',NULL,'0','2026-05-01','2026-06-01',0.00,4,104,'0','admin','2026-10-17 20:12:22','',NULL,'单位食堂供货',80000.00,45,'0','1',5,NULL,NULL),(13,'KH0004','曲靖市麒麟区粮油批发部',NULL,'2','1','批发零售','0','云南省','曲靖市','麒麟区','麒麟区南片区粮油市场',NULL,'0','2024-03-01','2024-04-01',0.00,5,104,'0','admin','2026-10-17 20:12:22','',NULL,'经销商批发',60000.00,30,'0','1',5,NULL,NULL),(14,'KH0005','陆良县同乐商贸经营部',NULL,'2','1','批发零售','0','云南省','曲靖市','陆良县','陆良县西门外街',NULL,'0','2024-01-01','2024-02-01',0.00,5,104,'0','admin','2026-10-17 20:12:22','',NULL,'经销商批发',50000.00,30,'0','1',3,NULL,NULL),(15,'KH0006','师宗县五龙商贸有限公司',NULL,'3','1','批发零售','0','云南省','曲靖市','师宗县','师宗县梧桐路',NULL,'0','2025-03-01','2025-04-01',0.00,5,104,'0','admin','2026-10-17 20:12:22','',NULL,'县级经销商',30000.00,15,'0','1',17,NULL,NULL),(16,'KH0007','陆良县客都购物中心',NULL,'2','1','零售商超','0','云南省','曲靖市','陆良县','陆良县中兴路',NULL,'0','2024-06-01','2024-07-01',0.00,6,104,'0','admin','2026-10-17 20:12:22','',NULL,'商超铺货',40000.00,45,'0','1',3,NULL,NULL),(17,'KH0008','曲靖沃尔玛百货（麒麟店）',NULL,'1','1','零售商超','0','云南省','曲靖市','麒麟区','麒麟区翠峰路',NULL,'0','2025-06-01','2025-08-01',0.00,6,104,'0','admin','2026-10-17 20:12:22','',NULL,'连锁商超铺货',80000.00,60,'0','1',5,NULL,NULL),(18,'KH0009','陆良县机关事务管理中心',NULL,'2','2','机关团体','0','云南省','曲靖市','陆良县','陆良县政务中心',NULL,'0','2025-09-01','2025-10-01',0.00,4,104,'0','admin','2026-10-17 20:12:22','',NULL,'单位食堂供货',50000.00,30,'0','1',3,NULL,NULL),(90001,'KH0090','小货车主-钱美丽',NULL,'3','0',NULL,NULL,NULL,NULL,NULL,'曲靖市陆良县青山工业园区',NULL,'2','2025-11-25','2025-11-25',100.00,NULL,NULL,'0','admin','2026-11-26 20:28:23','',NULL,'TEST-图1销售清单客户；个人客户；陆良市场',0.00,0,'0','3',3,NULL,NULL);
/*!40000 ALTER TABLE `mk_customer` ENABLE KEYS */;

--
-- Table structure for table `wms_supplier`
--

DROP TABLE IF EXISTS `wms_supplier`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `wms_supplier` (
  `supplier_id` bigint NOT NULL AUTO_INCREMENT COMMENT '供应商ID',
  `supplier_code` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '供应商编码',
  `supplier_name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '供应商名称',
  `supplier_short_name` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '供应商简称',
  `supplier_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '供应商类型',
  `supplier_level` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '供应商等级',
  `unified_credit_code` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '统一社会信用代码',
  `contact_person` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '联系人',
  `contact_phone` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '联系电话',
  `fixed_phone` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '固定电话',
  `email` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '邮箱',
  `fax` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '传真',
  `website` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '网址',
  `postcode` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '邮政编码',
  `address` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '地址',
  `legal_person` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '法人代表',
  `registered_capital` decimal(18,2) DEFAULT '0.00' COMMENT '注册资本（万元）',
  `enterprise_nature` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '企业性质',
  `business_scope` varchar(1000) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '经营范围',
  `established_date` date DEFAULT NULL COMMENT '成立日期',
  `bank_name` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '开户银行',
  `bank_branch` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '开户支行',
  `bank_account` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '银行账号',
  `tax_number` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '税号',
  `invoice_title` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '发票抬头',
  `invoice_address` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '发票地址',
  `invoice_phone` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '发票联系电话',
  `payment_method` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '付款方式',
  `payment_days` int DEFAULT '0' COMMENT '账期天数',
  `settlement_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '结算方式',
  `currency` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT 'CNY' COMMENT '结算币种',
  `delivery_cycle` int DEFAULT NULL COMMENT '交货周期',
  `min_order_amount` decimal(18,2) DEFAULT '0.00' COMMENT '最小订单金额',
  `cooperation_date` date DEFAULT NULL COMMENT '合作开始日期',
  `qualification_status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '资质状态',
  `status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（0正常 1停用）',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  `reeval_cycle_months` int DEFAULT '12' COMMENT '复评周期（月）',
  PRIMARY KEY (`supplier_id`),
  UNIQUE KEY `uk_supplier_code` (`supplier_code`),
  KEY `idx_supplier_type` (`supplier_type`),
  KEY `idx_supplier_level` (`supplier_level`),
  KEY `idx_unified_credit_code` (`unified_credit_code`)
) ENGINE=InnoDB AUTO_INCREMENT=11 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='供应商表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `wms_supplier`
--

/*!40000 ALTER TABLE `wms_supplier` DISABLE KEYS */;
INSERT INTO `wms_supplier` VALUES (1,'GYS0001','陆良县芳华辣椒种植专业合作社','芳华辣椒社','1','A','91530322MA6L12345X','王建国','13887123456',NULL,NULL,NULL,NULL,NULL,'曲靖市陆良县芳华镇','王建国',0.00,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'1',30,'1','CNY',7,0.00,'2024-09-01','1','0','0','admin','2026-10-17 20:11:34','',NULL,'干辣椒主供（农户合作社）',12),(2,'GYS0002','三宝镇鲜椒收购站','三宝收购站','1','B','92530302MA7X87654A','李有福','13987234567',NULL,NULL,NULL,NULL,NULL,'曲靖市麒麟区三宝镇','李有福',0.00,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'1',15,'1','CNY',3,0.00,'2024-08-20','1','0','0','admin','2026-10-17 20:11:34','',NULL,'鲜辣椒季节性收购（经纪人）',12),(3,'GYS0003','陆良滇陆豆业经营部','滇陆豆业','1','A','91530322MA6N23456Y','赵树明','13787345678',NULL,NULL,NULL,NULL,NULL,'曲靖市陆良县中枢街道','赵树明',0.00,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'1',30,'1','CNY',7,0.00,'2023-03-15','1','0','0','admin','2026-10-17 20:11:34','',NULL,'蚕豆/大豆供应商',12),(4,'GYS0004','云南盐业曲靖配送中心','云盐曲靖','2','A','91530300MA6K34567Z','张伟','13698765432',NULL,NULL,NULL,NULL,NULL,'曲靖市麒麟区南宁街道','张伟',0.00,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'2',30,'2','CNY',5,0.00,'2023-05-10','1','0','0','admin','2026-10-17 20:11:34','',NULL,'食盐供应（月结）',12),(5,'GYS0005','陆良面粉厂','陆良面粉厂','2','B','91530322MA6L45678B','钱进','13598765431',NULL,NULL,NULL,NULL,NULL,'曲靖市陆良县板桥镇','钱进',0.00,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'1',30,'1','CNY',7,0.00,'2023-06-01','1','0','0','admin','2026-10-17 20:11:34','',NULL,'小麦粉/麸皮',12),(6,'GYS0006','曲靖市宏发玻璃制品有限公司','宏发玻璃','3','A','91530302MA6M56789C','孙丽','13388887777',NULL,NULL,NULL,NULL,NULL,'曲靖市麒麟区沿江街道','孙丽',0.00,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'2',45,'2','CNY',15,0.00,'2023-01-01','1','0','0','admin','2026-10-17 20:11:34','',NULL,'玻璃瓶（月结）',12),(7,'GYS0007','曲靖金盖包装有限公司','金盖包装','3','B','91530302MA6N67890D','周斌','13266665555',NULL,NULL,NULL,NULL,NULL,'曲靖市经济技术开发区','周斌',0.00,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'2',45,'2','CNY',15,0.00,'2023-02-15','1','0','0','admin','2026-10-17 20:11:34','',NULL,'瓶盖/标签（月结）',12),(8,'GYS0008','陆良华丰纸箱厂','华丰纸箱','3','B','92530322MA6L78901E','吴刚','13155554444',NULL,NULL,NULL,NULL,NULL,'曲靖市陆良县马街镇','吴刚',0.00,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'1',30,'1','CNY',10,0.00,'2023-04-01','1','0','0','admin','2026-10-17 20:11:34','',NULL,'纸箱包装',12),(9,'GYS0009','曲靖众合调味配料商行','众合配料','2','B','92530302MA6M89012F','冯梅','13044443333',NULL,NULL,NULL,NULL,NULL,'曲靖市麒麟区寥廓街道','冯梅',0.00,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'1',30,'1','CNY',7,0.00,'2024-01-10','1','0','0','admin','2026-10-17 20:11:34','',NULL,'味精/香辛料等调味配料',12);
/*!40000 ALTER TABLE `wms_supplier` ENABLE KEYS */;

--
-- Table structure for table `wms_material`
--

DROP TABLE IF EXISTS `wms_material`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `wms_material` (
  `material_id` bigint NOT NULL AUTO_INCREMENT COMMENT '物料ID',
  `material_code` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '物料编码（唯一标识）',
  `material_name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '物料名称',
  `material_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '物料类型（字典 wms_material_type）',
  `goods_category_id` bigint DEFAULT NULL COMMENT '商品分类ID（wms_goods_category，成品使用）',
  `spec_model` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '规格型号',
  `unit` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '基本计量单位（字典 wms_unit）',
  `aux_unit` varchar(20) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '辅助计量单位（如：件/箱）',
  `aux_rate` decimal(18,4) DEFAULT NULL COMMENT '辅助单位换算率（1辅助单位=aux_rate×基本单位）',
  `barcode` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '物料条码',
  `safety_stock_min` decimal(18,2) DEFAULT '10.00',
  `safety_stock_max` decimal(18,2) DEFAULT '100.00',
  `is_batch_manage` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '是否批次管理（0否 1是）',
  `cost_price` decimal(18,2) DEFAULT NULL COMMENT '计价参考成本价（不含税，入库计价兜底，非采购价/销售价）',
  `sale_price` decimal(18,2) DEFAULT NULL COMMENT '商品默认售价',
  `status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（0正常 1停用）',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志（0存在 2删除）',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  `is_expiry_manage` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '是否效期管理（0否 1是）',
  `shelf_life_days` int DEFAULT NULL COMMENT '保质期天数',
  `expiry_alert_days` int DEFAULT '30' COMMENT '临期预警天数',
  `production_date` date DEFAULT NULL,
  `expiry_date` date DEFAULT NULL,
  PRIMARY KEY (`material_id`),
  UNIQUE KEY `uk_material_code` (`material_code`),
  KEY `idx_material_type` (`material_type`),
  KEY `idx_material_name` (`material_name`),
  KEY `idx_material_goods_cat` (`goods_category_id`)
) ENGINE=InnoDB AUTO_INCREMENT=90002 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='物料主数据表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `wms_material`
--

/*!40000 ALTER TABLE `wms_material` DISABLE KEYS */;
INSERT INTO `wms_material` VALUES (1,'YL0001','干辣椒','0',NULL,'','3',NULL,NULL,NULL,10.00,100.00,'Y',NULL,NULL,'0','0','admin','2026-10-17 18:55:25','',NULL,NULL,'Y',NULL,30,NULL,NULL),(2,'YL0002','鲜辣椒','0',NULL,'','3',NULL,NULL,NULL,10.00,100.00,'Y',NULL,NULL,'0','0','admin','2026-10-17 18:55:25','',NULL,NULL,'Y',NULL,30,NULL,NULL),(3,'YL0003','蚕豆','0',NULL,'','3',NULL,NULL,NULL,10.00,100.00,'Y',NULL,NULL,'0','0','admin','2026-10-17 18:55:25','',NULL,NULL,'Y',NULL,30,NULL,NULL),(4,'YL0004','小麦粉','0',NULL,'','3',NULL,NULL,NULL,10.00,100.00,'Y',NULL,NULL,'0','0','admin','2026-10-17 18:55:25','',NULL,NULL,'Y',NULL,30,NULL,NULL),(5,'YL0005','食盐','0',NULL,'','3',NULL,NULL,NULL,10.00,100.00,'Y',NULL,NULL,'0','0','admin','2026-10-17 18:55:25','',NULL,NULL,'N',NULL,30,NULL,NULL),(6,'YL0006','麸皮','0',NULL,'','3',NULL,NULL,NULL,10.00,100.00,'Y',NULL,NULL,'0','0','admin','2026-10-17 18:55:25','',NULL,NULL,'Y',NULL,30,NULL,NULL),(7,'FL0001','玻璃瓶','3',NULL,'','0',NULL,NULL,NULL,10.00,100.00,'N',NULL,NULL,'0','0','admin','2026-10-17 18:55:25','',NULL,NULL,'N',NULL,30,NULL,NULL),(8,'FL0002','瓶盖','3',NULL,'','0',NULL,NULL,NULL,10.00,100.00,'N',NULL,NULL,'0','0','admin','2026-10-17 18:55:25','',NULL,NULL,'N',NULL,30,NULL,NULL),(9,'FL0003','标签','3',NULL,'','25',NULL,NULL,NULL,10.00,100.00,'N',NULL,NULL,'0','0','admin','2026-10-17 18:55:25','',NULL,NULL,'N',NULL,30,NULL,NULL),(10,'FL0004','纸箱','3',NULL,'','0',NULL,NULL,NULL,10.00,100.00,'N',NULL,NULL,'0','0','admin','2026-10-17 18:55:25','',NULL,NULL,'N',NULL,30,NULL,NULL),(11,'BCP0001','发酵酱料（半成品）','1',NULL,'','3',NULL,NULL,NULL,10.00,100.00,'Y',NULL,NULL,'0','0','admin','2026-10-17 18:55:25','',NULL,NULL,'Y',NULL,30,NULL,NULL),(12,'CP0001','豆瓣酱','2',NULL,'','18',NULL,NULL,NULL,10.00,100.00,'Y',NULL,NULL,'0','0','admin','2026-10-17 18:55:25','',NULL,NULL,'Y',NULL,30,NULL,NULL),(13,'CP0002','香辣酱','2',NULL,'','18',NULL,NULL,NULL,10.00,100.00,'Y',NULL,NULL,'0','0','admin','2026-10-17 18:55:25','',NULL,NULL,'Y',NULL,30,NULL,NULL),(14,'CP0003','风味豆豉','2',NULL,'','18',NULL,NULL,NULL,10.00,100.00,'Y',NULL,NULL,'0','0','admin','2026-10-17 18:55:25','',NULL,NULL,'Y',NULL,30,NULL,NULL),(15,'CP0004','酱腌菜','2',4,'','17','箱',5.0000,NULL,10.00,100.00,'Y',NULL,NULL,'0','0','admin','2026-10-17 18:55:25','','2026-11-26 20:04:27',NULL,'Y',NULL,30,NULL,NULL),(16,'MAT0022','冒烟成品-带条码','2',2,'S2','0',NULL,NULL,NULL,NULL,NULL,'0',NULL,NULL,'0','2','admin','2026-11-26 11:10:44','',NULL,NULL,'0',NULL,NULL,NULL,NULL),(90001,'CP0090','老五香风味麻辣辣椒','2',NULL,'4kg/桶','21',NULL,NULL,'6951234500090',10.00,200.00,'0',35.00,50.00,'0','0','admin','2026-11-26 20:28:23','',NULL,'TEST-图1销售清单商品；单位21=桶','0',NULL,30,NULL,NULL);
/*!40000 ALTER TABLE `wms_material` ENABLE KEYS */;

--
-- Table structure for table `fin_ar_order`
--

DROP TABLE IF EXISTS `fin_ar_order`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `fin_ar_order` (
  `ar_id` bigint NOT NULL AUTO_INCREMENT COMMENT '应收单ID',
  `company_id` bigint DEFAULT '0' COMMENT '预留账套ID',
  `ar_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '应收单号（AR+yyyyMMdd+4位）',
  `source_module` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL DEFAULT 'mk' COMMENT '来源模块 mk/manual',
  `source_type` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '来源类型 shipment/manual',
  `source_id` bigint NOT NULL DEFAULT '0' COMMENT '来源单据ID（mk_shipment.shipment_id）',
  `source_key` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '来源单据号（发货单号）',
  `partner_id` bigint DEFAULT NULL COMMENT '往来单位ID（fin_partner）',
  `partner_name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '客户名称（冗余）',
  `customer_id` bigint DEFAULT NULL COMMENT '客户ID（mk_shipment.customer_id，只读引用）',
  `ar_date` date NOT NULL COMMENT '应收日期（发货日期）',
  `period` varchar(6) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '会计期间（由 ar_date 派生）',
  `amount_excl_tax` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '不含税金额（由total_amount 按税率拆分）',
  `tax_amount` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '销项税额',
  `total_amount` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '价税合计（= mk_shipment.total_amount）',
  `received_amount` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '已收金额（从 mk_payment_record 同步）',
  `bad_debt_amount` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '已计提坏账',
  `tax_rate` decimal(10,4) NOT NULL DEFAULT '0.1300' COMMENT '税率（默认13%，可配置）',
  `invoice_no` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '销项发票号码',
  `invoice_code` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '销项发票代码',
  `invoice_date` date DEFAULT NULL COMMENT '开票日期',
  `due_date` date DEFAULT NULL COMMENT '到期日（按客户账期推算）',
  `payment_days` int NOT NULL DEFAULT '0' COMMENT '账期天数',
  `status` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL DEFAULT 'OPEN' COMMENT '状态 OPEN未核销/PARTIAL部分核销/SETTLED已核销/VOID已作废',
  `dept_id` bigint DEFAULT NULL COMMENT '归属部门ID',
  `user_id` bigint DEFAULT NULL COMMENT '制单人ID',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL DEFAULT '0' COMMENT '删除标志 0存在 2删除',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`ar_id`),
  UNIQUE KEY `uk_ar_source` (`source_module`,`source_type`,`source_id`,`del_flag`),
  KEY `idx_ar_period` (`period`),
  KEY `idx_ar_partner` (`partner_id`),
  KEY `idx_ar_status` (`status`),
  KEY `idx_ar_due` (`due_date`),
  KEY `idx_ar_dept` (`dept_id`),
  KEY `idx_ar_user` (`user_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='应收单表（FM-2 应收管理）';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `fin_ar_order`
--

/*!40000 ALTER TABLE `fin_ar_order` DISABLE KEYS */;
/*!40000 ALTER TABLE `fin_ar_order` ENABLE KEYS */;

--
-- Table structure for table `fin_ap_order`
--

DROP TABLE IF EXISTS `fin_ap_order`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `fin_ap_order` (
  `ap_id` bigint NOT NULL AUTO_INCREMENT COMMENT '应付单ID',
  `company_id` bigint DEFAULT '0' COMMENT '预留账套ID',
  `ap_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '应付单号（fin_ap_order 规则生成 AP+yyyyMMdd+4位）',
  `source_module` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL DEFAULT 'pms' COMMENT '来源模块 pms/manual',
  `source_type` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '来源类型 invoice/manual',
  `source_id` bigint NOT NULL DEFAULT '0' COMMENT '来源单据ID（pms_invoice.invoice_id）',
  `source_key` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '来源单据号（发票号）',
  `partner_id` bigint DEFAULT NULL COMMENT '往来单位ID（fin_partner.partner_id）',
  `partner_name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '往来单位名称（冗余）',
  `supplier_id` bigint DEFAULT NULL COMMENT '供应商ID（pms_invoice.supplier_id，只读引用）',
  `ap_date` date NOT NULL COMMENT '应付日期（发票日期）',
  `period` varchar(6) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '会计期间（由 ap_date 派生）',
  `amount_excl_tax` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '不含税金额',
  `tax_amount` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '税额',
  `total_amount` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '价税合计',
  `paid_amount` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '已付金额（从 pms 同步）',
  `tax_rate` decimal(10,4) NOT NULL DEFAULT '0.0000' COMMENT '税率（自 pms_invoice.tax_rate 同步，10位4小数）',
  `invoice_no` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '发票号码',
  `invoice_code` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '发票代码',
  `invoice_date` date DEFAULT NULL COMMENT '发票日期',
  `due_date` date DEFAULT NULL COMMENT '到期日（按供应商账期推算）',
  `payment_days` int NOT NULL DEFAULT '0' COMMENT '账期天数（自 wms_supplier.payment_days 同步）',
  `status` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL DEFAULT 'OPEN' COMMENT '状态 OPEN未核销/PARTIAL部分核销/SETTLED已核销/VOID已作废',
  `dept_id` bigint DEFAULT NULL COMMENT '归属部门ID（BizDeptFillAspect 自动填充）',
  `user_id` bigint DEFAULT NULL COMMENT '制单人ID',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL DEFAULT '0' COMMENT '删除标志 0存在 2删除',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`ap_id`),
  UNIQUE KEY `uk_ap_source` (`source_module`,`source_type`,`source_id`,`del_flag`),
  KEY `idx_ap_period` (`period`),
  KEY `idx_ap_partner` (`partner_id`),
  KEY `idx_ap_status` (`status`),
  KEY `idx_ap_due` (`due_date`),
  KEY `idx_ap_dept` (`dept_id`),
  KEY `idx_ap_user` (`user_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='应付单表（FM-3 应付管理）';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `fin_ap_order`
--

/*!40000 ALTER TABLE `fin_ap_order` DISABLE KEYS */;
/*!40000 ALTER TABLE `fin_ap_order` ENABLE KEYS */;

--
-- Table structure for table `mms_process`
--

DROP TABLE IF EXISTS `mms_process`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mms_process` (
  `process_id` bigint NOT NULL AUTO_INCREMENT COMMENT '工序ID',
  `process_code` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '工序编码',
  `process_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `process_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0',
  `std_time` decimal(10,2) DEFAULT '0.00' COMMENT '标准工时(秒)',
  `prep_time` decimal(10,2) DEFAULT '0.00' COMMENT '准备时间(秒)',
  `is_key_process` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '是否关键工序',
  `is_outsource` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '是否委外',
  `workshop_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '车间名称',
  `line_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '产线名称',
  `status` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（字典 mms_status）',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建人',
  `create_time` datetime DEFAULT NULL,
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新人',
  `update_time` datetime DEFAULT NULL,
  PRIMARY KEY (`process_id`),
  UNIQUE KEY `uk_process_code` (`process_code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='工序管理表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mms_process`
--

/*!40000 ALTER TABLE `mms_process` DISABLE KEYS */;
/*!40000 ALTER TABLE `mms_process` ENABLE KEYS */;

--
-- Table structure for table `mms_route`
--

DROP TABLE IF EXISTS `mms_route`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mms_route` (
  `route_id` bigint NOT NULL AUTO_INCREMENT COMMENT '工艺路线ID',
  `route_no` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `route_name` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `product_id` bigint NOT NULL,
  `product_code` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '产品编码',
  `product_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '产品名称',
  `version` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '1.0' COMMENT '版本',
  `effective_date` date DEFAULT NULL COMMENT '生效日期',
  `expire_date` date DEFAULT NULL COMMENT '失效日期',
  `status` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（字典 mms_route_status）',
  `audit_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '审核人',
  `audit_time` datetime DEFAULT NULL COMMENT '审核时间',
  `audit_remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '审核意见',
  `default_workshop` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '默认车间',
  `default_line` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '默认产线',
  `total_std_time` decimal(10,2) DEFAULT '0.00' COMMENT '总标准工时(自动汇总)',
  `process_count` int DEFAULT '0' COMMENT '工序数量',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建人',
  `create_time` datetime DEFAULT NULL,
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新人',
  `update_time` datetime DEFAULT NULL,
  PRIMARY KEY (`route_id`),
  UNIQUE KEY `uk_route_no` (`route_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='工艺路线表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mms_route`
--

/*!40000 ALTER TABLE `mms_route` DISABLE KEYS */;
/*!40000 ALTER TABLE `mms_route` ENABLE KEYS */;

--
-- Table structure for table `mms_route_process`
--

DROP TABLE IF EXISTS `mms_route_process`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mms_route_process` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `route_id` bigint NOT NULL COMMENT '工艺路线ID',
  `process_id` bigint DEFAULT NULL COMMENT '关联工序ID(可选)',
  `process_code` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '工序编码',
  `process_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '工序名称',
  `process_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '工序类型',
  `workshop` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '车间',
  `line` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '产线',
  `step_seq` int NOT NULL,
  `std_time` decimal(10,2) DEFAULT '0.00' COMMENT '标准工时(秒)',
  `prep_time` decimal(10,2) DEFAULT '0.00' COMMENT '准备时间(小时)',
  `is_key_process` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '是否关键工序',
  `is_outsource` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '是否委外',
  `resource_id` bigint DEFAULT NULL COMMENT '绑定产能单元ID',
  `resource_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '产能单元名称',
  `equip_id` bigint DEFAULT NULL COMMENT '绑定设备ID',
  `equip_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '设备名称',
  `mold_id` bigint DEFAULT NULL COMMENT '模具/工装ID',
  `mold_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '模具/工装名称',
  `sop_id` bigint DEFAULT NULL COMMENT '作业指导书ID',
  `sop_no` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '作业指导书编号',
  `sop_name` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '作业指导书名称',
  `param_template` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci COMMENT '工艺参数模板JSON',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建人',
  `create_time` datetime DEFAULT NULL,
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新人',
  `update_time` datetime DEFAULT NULL,
  `std_days` decimal(6,1) DEFAULT '0.0' COMMENT '标准时长(天)',
  `min_days` decimal(6,1) DEFAULT NULL COMMENT '最短时长(天)',
  `max_days` decimal(6,1) DEFAULT NULL COMMENT '最长时长(天)',
  `temp_min` decimal(6,2) DEFAULT NULL COMMENT '温度下限(℃)',
  `temp_max` decimal(6,2) DEFAULT NULL COMMENT '温度上限(℃)',
  `humidity_min` decimal(6,2) DEFAULT NULL COMMENT '湿度下限(%)',
  `humidity_max` decimal(6,2) DEFAULT NULL COMMENT '湿度上限(%)',
  `ccp_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT 'CCP检验点(0否1是)',
  `loss_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '主要损耗类型(字典food_loss_type)',
  `loss_rate_max` decimal(6,2) DEFAULT NULL COMMENT '该工序最大损耗率(%)',
  PRIMARY KEY (`id`),
  KEY `idx_route_id` (`route_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='工艺路线工序表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mms_route_process`
--

/*!40000 ALTER TABLE `mms_route_process` DISABLE KEYS */;
/*!40000 ALTER TABLE `mms_route_process` ENABLE KEYS */;

--
-- Table structure for table `mk_customer_price`
--

DROP TABLE IF EXISTS `mk_customer_price`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mk_customer_price` (
  `price_id` bigint NOT NULL AUTO_INCREMENT COMMENT '价格ID',
  `customer_id` bigint NOT NULL COMMENT '客户ID（mk_customer）',
  `material_id` bigint NOT NULL COMMENT '物料ID（wms_material，成品）',
  `default_price` decimal(14,2) NOT NULL DEFAULT '0.00' COMMENT '默认单价',
  `effective_date` date DEFAULT NULL COMMENT '生效日期',
  `price_locked` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '价格锁定（0未锁 1锁定，锁定后改价不回写）',
  `status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（0正常 1停用）',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志（0存在 2删除）',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`price_id`),
  UNIQUE KEY `uk_customer_material` (`customer_id`,`material_id`),
  KEY `idx_price_customer` (`customer_id`),
  KEY `idx_price_material` (`material_id`)
) ENGINE=InnoDB AUTO_INCREMENT=90013 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='客户商品价格表（客户×商品默认价）';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mk_customer_price`
--

/*!40000 ALTER TABLE `mk_customer_price` DISABLE KEYS */;
INSERT INTO `mk_customer_price` VALUES (90001,90001,90001,50.00,'2025-11-25','1','0','0','admin','2026-11-26 20:28:23','',NULL,'TEST-图1 老五香麻辣辣椒 2桶×50元（锁定）'),(90002,90001,12,13.00,'2025-11-25','0','0','0','admin','2026-11-26 20:28:23','',NULL,'TEST-钱美丽-豆瓣酱'),(90003,90001,13,13.50,'2025-11-25','0','0','0','admin','2026-11-26 20:28:23','',NULL,'TEST-钱美丽-香辣酱'),(90004,1,12,11.50,'2026-01-01','0','0','0','admin','2026-11-26 20:28:23','',NULL,'TEST-师宗一中-豆瓣酱（对比现有type1=6.5）'),(90005,1,13,12.00,'2026-01-01','1','0','0','admin','2026-11-26 20:28:23','',NULL,'TEST-师宗一中-香辣酱（锁定）'),(90006,1,14,10.80,'2026-01-01','0','0','0','admin','2026-11-26 20:28:23','',NULL,'TEST-师宗一中-风味豆豉'),(90007,12,12,12.20,'2026-01-01','0','0','0','admin','2026-11-26 20:28:23','',NULL,'TEST-曲靖二院-豆瓣酱'),(90008,12,13,12.80,'2026-01-01','0','0','0','admin','2026-11-26 20:28:23','',NULL,'TEST-曲靖二院-香辣酱'),(90009,13,15,4.50,'2026-01-01','0','0','0','admin','2026-11-26 20:28:23','',NULL,'TEST-粮油批发部-酱腌菜'),(90010,14,12,12.60,'2026-01-01','0','0','0','admin','2026-11-26 20:28:23','',NULL,'TEST-同乐商贸-豆瓣酱'),(90011,17,13,13.80,'2026-01-01','0','0','0','admin','2026-11-26 20:28:23','',NULL,'TEST-沃尔玛-香辣酱'),(90012,17,14,11.50,'2026-01-01','0','0','0','admin','2026-11-26 20:28:23','',NULL,'TEST-沃尔玛-风味豆豉');
/*!40000 ALTER TABLE `mk_customer_price` ENABLE KEYS */;

--
-- Table structure for table `mk_price_policy`
--

DROP TABLE IF EXISTS `mk_price_policy`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mk_price_policy` (
  `policy_id` bigint NOT NULL AUTO_INCREMENT COMMENT '政策ID',
  `policy_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '政策编号',
  `policy_name` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '政策名称',
  `price_type` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '1' COMMENT '价格类型（1客户专价 2等级价）',
  `customer_id` bigint DEFAULT NULL COMMENT '客户ID（客户专价必填）',
  `customer_level` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '客户等级（等级价必填）',
  `price_locked` char(1) COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '价格锁定（0未锁 1锁定；仅 price_type=4 使用）',
  `material_id` bigint NOT NULL COMMENT '物料ID',
  `unit_price` decimal(14,4) NOT NULL COMMENT '政策单价',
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
  UNIQUE KEY `uk_pp_no` (`policy_no`),
  KEY `idx_pp_customer` (`customer_id`),
  KEY `idx_pp_material` (`material_id`),
  KEY `idx_pp_lookup` (`price_type`,`customer_id`,`material_id`)
) ENGINE=InnoDB AUTO_INCREMENT=90022 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='价格政策';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mk_price_policy`
--

/*!40000 ALTER TABLE `mk_price_policy` DISABLE KEYS */;
INSERT INTO `mk_price_policy` VALUES (1,'PP202610140001','CFSP-Demo-CustPrice-MAT001','1',1,NULL,'0',1,6.5000,'2026-10-01','2026-12-31','0','0','admin','2026-10-14 19:14:05','',NULL,'P2B6'),(2,'PP202610140002','CFSP-Demo-LevelPrice-MAT002','2',NULL,'2','0',2,5.8000,'2026-10-01','2026-12-31','0','0','admin','2026-10-14 19:14:05','',NULL,'P2B6'),(3,'PP202610160001','22222','1',1,NULL,'0',11,11.0000,'2026-10-16','2026-10-30','0','0','admin','2026-10-16 10:24:46','',NULL,'222'),(90001,'PP-TEST-4-001','TEST-钱美丽-老五香麻辣辣椒','4',90001,NULL,'1',90001,50.0000,'1900-01-01','2099-12-31','0','0','admin','2026-11-26 20:28:23','',NULL,'TEST-图1；type4最高优先级；锁定'),(90002,'PP-TEST-4-002','TEST-钱美丽-豆瓣酱','4',90001,NULL,'0',12,13.0000,'1900-01-01','2099-12-31','0','0','admin','2026-11-26 20:28:23','',NULL,'TEST-type4客户商品价'),(90003,'PP-TEST-4-003','TEST-钱美丽-香辣酱','4',90001,NULL,'0',13,13.5000,'1900-01-01','2099-12-31','0','0','admin','2026-11-26 20:28:23','',NULL,'TEST-type4客户商品价'),(90004,'PP-TEST-4-004','TEST-师宗一中-豆瓣酱','4',1,NULL,'0',12,11.5000,'1900-01-01','2099-12-31','0','0','admin','2026-11-26 20:28:23','',NULL,'TEST-与现有type1(mat=1)不同物料；验证type4命中'),(90005,'PP-TEST-4-005','TEST-师宗一中-香辣酱','4',1,NULL,'1',13,12.0000,'1900-01-01','2099-12-31','0','0','admin','2026-11-26 20:28:23','',NULL,'TEST-锁定type4'),(90006,'PP-TEST-4-006','TEST-师宗一中-风味豆豉','4',1,NULL,'0',14,10.8000,'1900-01-01','2099-12-31','0','0','admin','2026-11-26 20:28:23','',NULL,'TEST-type4客户商品价'),(90007,'PP-TEST-4-007','TEST-曲靖二院-豆瓣酱','4',12,NULL,'0',12,12.2000,'1900-01-01','2099-12-31','0','0','admin','2026-11-26 20:28:23','',NULL,'TEST-type4客户商品价'),(90008,'PP-TEST-4-008','TEST-曲靖二院-香辣酱','4',12,NULL,'0',13,12.8000,'1900-01-01','2099-12-31','0','0','admin','2026-11-26 20:28:23','',NULL,'TEST-type4客户商品价'),(90009,'PP-TEST-4-009','TEST-粮油批发部-酱腌菜','4',13,NULL,'0',15,4.5000,'1900-01-01','2099-12-31','0','0','admin','2026-11-26 20:28:23','',NULL,'TEST-type4客户商品价'),(90010,'PP-TEST-4-010','TEST-同乐商贸-豆瓣酱','4',14,NULL,'0',12,12.6000,'1900-01-01','2099-12-31','0','0','admin','2026-11-26 20:28:23','',NULL,'TEST-type4客户商品价'),(90011,'PP-TEST-4-011','TEST-沃尔玛-香辣酱','4',17,NULL,'0',13,13.8000,'1900-01-01','2099-12-31','0','0','admin','2026-11-26 20:28:23','',NULL,'TEST-type4客户商品价'),(90012,'PP-TEST-4-012','客户商品价目价','4',17,NULL,'0',14,11.5000,'1900-01-01','2099-12-31','0','0','admin','2026-11-26 20:28:23','admin','2026-11-29 10:43:42','TEST-type4å®¢æ·ååä»·'),(90020,'PP-TEST-1-001','TEST-师宗一中-香辣酱-type1对比','1',1,NULL,'0',13,8.0000,'1900-01-01','2099-12-31','0','1','admin','2026-11-26 20:28:23','',NULL,'TEST-优先级对比：type1=8.0，同客户同物料type4=12.0，应取12.0'),(90021,'PP202611290001','专价-x-x','1',1,NULL,'0',13,9.0000,'2026-01-01','2026-12-31','0','1','admin','2026-11-29 10:39:38','',NULL,NULL);
/*!40000 ALTER TABLE `mk_price_policy` ENABLE KEYS */;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2026-11-29 11:21:46
