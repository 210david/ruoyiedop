-- MySQL dump 10.13  Distrib 8.0.28, for Win64 (x86_64)
--
-- Host: localhost    Database: RUOYI_ZBSL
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
-- Table structure for table `mms_workshop`
--

DROP TABLE IF EXISTS `mms_workshop`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mms_workshop` (
  `workshop_id` bigint NOT NULL AUTO_INCREMENT COMMENT '车间ID',
  `workshop_code` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `workshop_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `factory_id` bigint NOT NULL,
  `leader_user_id` bigint DEFAULT NULL,
  `status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（字典 mms_status）',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建人',
  `create_time` datetime DEFAULT NULL,
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新人',
  `update_time` datetime DEFAULT NULL,
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  PRIMARY KEY (`workshop_id`),
  UNIQUE KEY `uk_workshop_code` (`workshop_code`),
  KEY `idx_factory_id` (`factory_id`)
) ENGINE=InnoDB AUTO_INCREMENT=21 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='车间管理表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mms_workshop`
--

LOCK TABLES `mms_workshop` WRITE;
/*!40000 ALTER TABLE `mms_workshop` DISABLE KEYS */;
INSERT INTO `mms_workshop` VALUES (1,'W01','制粉车间',1,NULL,'0','0','admin','2026-11-25 18:38:37','',NULL,'清洗-破碎-分离-精制-脱水-干燥 主流程'),(2,'W02','包装车间',1,NULL,'0','0','admin','2026-11-25 18:38:37','',NULL,'自动包装机+码垛机械手（2025年自动化改造）'),(3,'W03','动力房',1,NULL,'0','0','admin','2026-11-25 18:38:37','',NULL,'空压机、配电'),(4,'W04','原料收储场',1,NULL,'0','0','admin','2026-11-25 18:38:37','',NULL,'收购季原料卸车、过磅、暂存');
/*!40000 ALTER TABLE `mms_workshop` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `mms_line`
--

DROP TABLE IF EXISTS `mms_line`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mms_line` (
  `line_id` bigint NOT NULL AUTO_INCREMENT COMMENT '产线ID',
  `line_code` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `line_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `workshop_id` bigint NOT NULL,
  `line_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0',
  `cycle_time` int DEFAULT '0',
  `status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（字典 mms_status）',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建人',
  `create_time` datetime DEFAULT NULL,
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新人',
  `update_time` datetime DEFAULT NULL,
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  PRIMARY KEY (`line_id`),
  UNIQUE KEY `uk_line_code` (`line_code`),
  KEY `idx_workshop_id` (`workshop_id`)
) ENGINE=InnoDB AUTO_INCREMENT=41 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='产线管理表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mms_line`
--

LOCK TABLES `mms_line` WRITE;
/*!40000 ALTER TABLE `mms_line` DISABLE KEYS */;
INSERT INTO `mms_line` VALUES (1,'L01','PE/PP管材挤出生产线',1,'0',45,'0','0','admin','2026-11-25 18:38:37','',NULL,'原料→精制塑料制品 主流程产线'),(2,'L02','自动包装线',2,'0',3,'0','0','admin','2026-11-25 18:38:37','',NULL,'25kg袋装 称重-封口-喷码-码垛');
/*!40000 ALTER TABLE `mms_line` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `mms_station`
--

DROP TABLE IF EXISTS `mms_station`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mms_station` (
  `station_id` bigint NOT NULL AUTO_INCREMENT COMMENT '工位ID',
  `station_code` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `station_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `line_id` bigint NOT NULL,
  `station_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0',
  `status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（字典 mms_status）',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建人',
  `create_time` datetime DEFAULT NULL,
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新人',
  `update_time` datetime DEFAULT NULL,
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  PRIMARY KEY (`station_id`),
  UNIQUE KEY `uk_station_code` (`station_code`),
  KEY `idx_line_id` (`line_id`)
) ENGINE=InnoDB AUTO_INCREMENT=121 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='工位管理表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mms_station`
--

LOCK TABLES `mms_station` WRITE;
/*!40000 ALTER TABLE `mms_station` DISABLE KEYS */;
INSERT INTO `mms_station` VALUES (1,'STA01','清洗除杂工位',1,'0','0','0','admin','2026-11-25 18:38:37','',NULL,NULL),(2,'STA02','锉磨破碎工位',1,'0','0','0','admin','2026-11-25 18:38:37','',NULL,NULL),(3,'STA03','纤维分离工位',1,'0','0','0','admin','2026-11-25 18:38:37','',NULL,NULL),(4,'STA04','旋流精制工位',1,'0','0','0','admin','2026-11-25 18:38:37','',NULL,NULL),(5,'STA05','真空脱水工位',1,'0','0','0','admin','2026-11-25 18:38:37','',NULL,NULL),(6,'STA06','气流干燥工位',1,'0','0','0','admin','2026-11-25 18:38:37','',NULL,NULL),(7,'STA07','称重灌装工位',2,'0','0','0','admin','2026-11-25 18:38:37','',NULL,NULL),(8,'STA08','封口工位',2,'0','0','0','admin','2026-11-25 18:38:37','',NULL,NULL),(9,'STA09','喷码工位',2,'0','0','0','admin','2026-11-25 18:38:37','',NULL,NULL),(10,'STA10','码垛工位',2,'0','0','0','admin','2026-11-25 18:38:37','',NULL,NULL);
/*!40000 ALTER TABLE `mms_station` ENABLE KEYS */;
UNLOCK TABLES;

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
) ENGINE=InnoDB AUTO_INCREMENT=64 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='工序管理表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mms_process`
--

LOCK TABLES `mms_process` WRITE;
/*!40000 ALTER TABLE `mms_process` DISABLE KEYS */;
INSERT INTO `mms_process` VALUES (1,'PRC-YD-001','原料收购验收','0',0.00,0.00,'0','0','','','0','过磅、感官与塑料制品含量抽检（对接无人值守称重）','0','admin','2026-11-25 18:38:37','',NULL),(2,'PRC-YD-002','配料混料','0',0.00,0.00,'0','0','','','0','滚筒清洗，去泥沙石杂','0','admin','2026-11-25 18:38:37','',NULL),(3,'PRC-YD-003','挤出成型','0',0.00,0.00,'0','0','','','0','原料锉磨成塑浆','0','admin','2026-11-25 18:38:37','',NULL),(4,'PRC-YD-004','真空定径','0',0.00,0.00,'0','0','','','0','离心筛分离塑渣纤维','0','admin','2026-11-25 18:38:37','',NULL),(5,'PRC-YD-005','冷却定型','0',0.00,0.00,'0','0','','','0','16级旋流浓缩精制塑料制品乳','0','admin','2026-11-25 18:38:37','',NULL),(6,'PRC-YD-006','喷码印字','0',0.00,0.00,'0','0','','','0','塑料制品乳真空脱水成湿塑料制品','0','admin','2026-11-25 18:38:37','',NULL),(7,'PRC-YD-007','牵引切割','0',0.00,0.00,'0','0','','','0','干燥至水分≤18%','0','admin','2026-11-25 18:38:37','',NULL),(8,'PRC-YD-008','质量分拣','0',0.00,0.00,'0','0','','','0','成品筛分除磁除杂','0','admin','2026-11-25 18:38:37','',NULL),(9,'PRC-YD-009','过程检验','2',0.00,0.00,'0','0','','','0','工序抽检：水分/白度/粘度','0','admin','2026-11-25 18:38:37','',NULL),(10,'PRC-YD-010','成品检验','2',0.00,0.00,'0','0','','','0','出厂检测：GB/T 8887 指标','0','admin','2026-11-25 18:38:37','',NULL),(11,'PRC-YD-011','自动包装','3',0.00,0.00,'0','0','','','0','25kg袋自动称重包装+喷码生产日期批次','0','admin','2026-11-25 18:38:37','',NULL),(12,'PRC-YD-012','码垛入库','3',0.00,0.00,'0','0','','','0','机械手码垛、叉车转运入库','0','admin','2026-11-25 18:38:37','',NULL);
/*!40000 ALTER TABLE `mms_process` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `mms_resource`
--

DROP TABLE IF EXISTS `mms_resource`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mms_resource` (
  `resource_id` bigint NOT NULL AUTO_INCREMENT COMMENT '资源ID',
  `resource_code` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `resource_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `resource_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '资源类型（字典 mms_resource_type）',
  `rate` decimal(18,3) DEFAULT '0.000',
  `rate_unit` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT 'pcs/h',
  `batch_min` decimal(18,3) DEFAULT '0.000',
  `batch_max` decimal(18,3) DEFAULT '0.000',
  `efficiency` decimal(6,2) DEFAULT '100.00',
  `workshop_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '车间名称',
  `line_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '产线名称',
  `status` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（字典 mms_status）',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建人',
  `create_time` datetime DEFAULT NULL,
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新人',
  `update_time` datetime DEFAULT NULL,
  PRIMARY KEY (`resource_id`),
  UNIQUE KEY `uk_resource_code` (`resource_code`)
) ENGINE=InnoDB AUTO_INCREMENT=49 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='生产资源(设备/工作中心)表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mms_resource`
--

LOCK TABLES `mms_resource` WRITE;
/*!40000 ALTER TABLE `mms_resource` DISABLE KEYS */;
INSERT INTO `mms_resource` VALUES (1,'RES-YD-001','PE/PE给水管制粉线','1',25.000,'t/h',0.000,0.000,85.00,'制粉车间','PE/PE给水管制粉线','0','日处理原料约600吨（收购季两班）','0','admin','2026-11-25 18:38:37','',NULL),(2,'RES-YD-002','自动包装线','1',900.000,'bags/h',0.000,0.000,90.00,'包装车间','自动包装线','0','25kg/袋 理论900袋/h','0','admin','2026-11-25 18:38:37','',NULL);
/*!40000 ALTER TABLE `mms_resource` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `mms_team`
--

DROP TABLE IF EXISTS `mms_team`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mms_team` (
  `team_id` bigint NOT NULL AUTO_INCREMENT COMMENT '班组ID',
  `team_code` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '班组编号',
  `team_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '班组名称',
  `resource_id` bigint DEFAULT NULL COMMENT '所属产能单元ID',
  `leader` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '班组长',
  `phone` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '联系电话',
  `member_count` int DEFAULT '0' COMMENT '班组人数',
  `status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（字典 mms_team_status）',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志（0存在 2删除）',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`team_id`),
  UNIQUE KEY `uk_team_code` (`team_code`),
  KEY `idx_team_name` (`team_name`),
  KEY `idx_resource_id` (`resource_id`)
) ENGINE=InnoDB AUTO_INCREMENT=17 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='班组管理表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mms_team`
--

LOCK TABLES `mms_team` WRITE;
/*!40000 ALTER TABLE `mms_team` DISABLE KEYS */;
INSERT INTO `mms_team` VALUES (1,'BZ001','制粉生产一班',NULL,'许智','13800002001',12,'0','0','admin','2026-11-25 18:37:03','',NULL,'白班 主产线'),(2,'BZ002','制粉生产二班',NULL,'许智','13800002001',11,'0','0','admin','2026-11-25 18:37:03','',NULL,'夜班 主产线'),(3,'BZ003','包装班',NULL,'孙鹏','13800002007',8,'0','0','admin','2026-11-25 18:37:03','',NULL,'包装机+机械手码垛'),(4,'BZ004','机修班',NULL,'许智','13800002001',5,'0','0','admin','2026-11-25 18:37:03','',NULL,'设备维修保养'),(5,'BZ005','质检班',NULL,'吴梅','13800002008',4,'0','0','admin','2026-11-25 18:37:03','',NULL,'来料/工序/成品检验'),(6,'BZ006','原料收购班',NULL,'周燕','13800002006',6,'0','0','admin','2026-11-25 18:37:03','',NULL,'收购季原料过磅验收');
/*!40000 ALTER TABLE `mms_team` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `mms_device`
--

DROP TABLE IF EXISTS `mms_device`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mms_device` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '工位id',
  `device_code` varchar(64) NOT NULL COMMENT '工位编码',
  `device_name` varchar(64) NOT NULL COMMENT '工位名称',
  `dept_id` bigint DEFAULT NULL COMMENT '所属部门/车间',
  `scale_port` varchar(32) DEFAULT NULL COMMENT '秤串口/COM',
  `scale_baud` int DEFAULT '9600',
  `scale_protocol` varchar(16) DEFAULT 'SICS' COMMENT 'SICS/CONTINUOUS',
  `printer_ip` varchar(64) DEFAULT NULL COMMENT '打印机IP',
  `printer_port` int DEFAULT '9100',
  `printer_lang` varchar(16) DEFAULT 'ZPL2' COMMENT 'ZPL2/TSPL',
  `resource_id` bigint DEFAULT NULL COMMENT '绑定产能单元/机台(mms_resource)，装机时配置一次',
  `label_template_id` bigint DEFAULT NULL COMMENT '默认标签模板id',
  `online_status` char(1) DEFAULT '0' COMMENT '0离线 1在线',
  `last_heartbeat` datetime DEFAULT NULL COMMENT '最后心跳时间',
  `create_by` varchar(64) DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) DEFAULT NULL COMMENT '备注',
  `del_flag` char(1) DEFAULT '0' COMMENT '删除标志',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_device` (`device_code`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='称重工位设备表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mms_device`
--

LOCK TABLES `mms_device` WRITE;
/*!40000 ALTER TABLE `mms_device` DISABLE KEYS */;
INSERT INTO `mms_device` VALUES (1,'CB-CW-01','中博称重联调工位',NULL,'COM3',9600,'SICS','127.0.0.1',9100,'ZPL2',1,1,'1','2026-12-10 09:03:30','admin','2026-12-09 15:19:40','','2026-12-10 09:03:30',NULL,'0');
/*!40000 ALTER TABLE `mms_device` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `mms_bom`
--

DROP TABLE IF EXISTS `mms_bom`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mms_bom` (
  `bom_id` bigint NOT NULL AUTO_INCREMENT COMMENT 'BOM ID',
  `bom_no` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `bom_name` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `product_id` bigint DEFAULT NULL COMMENT '成品/主产品物料ID',
  `product_code` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '产品编码',
  `product_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '产品名称',
  `bom_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT 'BOM类型（字典 mms_bom_type）',
  `version` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '1.0' COMMENT '版本',
  `base_qty` decimal(18,6) DEFAULT '1.000000' COMMENT '基准数量(生产多少个产品)',
  `base_unit` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '基准单位',
  `status` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（字典 mms_bom_status）',
  `effective_date` date DEFAULT NULL,
  `expire_date` date DEFAULT NULL,
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建人',
  `create_time` datetime DEFAULT NULL,
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新人',
  `update_time` datetime DEFAULT NULL,
  PRIMARY KEY (`bom_id`),
  UNIQUE KEY `uk_bom_no` (`bom_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='物料清单(BOM)主表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mms_bom`
--

LOCK TABLES `mms_bom` WRITE;
/*!40000 ALTER TABLE `mms_bom` DISABLE KEYS */;
/*!40000 ALTER TABLE `mms_bom` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `mms_bom_detail`
--

DROP TABLE IF EXISTS `mms_bom_detail`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mms_bom_detail` (
  `detail_id` bigint NOT NULL AUTO_INCREMENT,
  `bom_id` bigint NOT NULL,
  `seq` int DEFAULT '0' COMMENT '行序号',
  `material_id` bigint NOT NULL,
  `material_code` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '物料编码',
  `material_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '物料名称',
  `spec_model` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '规格型号',
  `unit` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '单位',
  `usage_qty` decimal(18,6) NOT NULL DEFAULT '0.000000',
  `loss_rate` decimal(6,2) DEFAULT '0.00',
  `is_key_material` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0',
  `supply_type` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '1' COMMENT '供应方式（字典 mms_supply_type）',
  `pick_store_id` bigint DEFAULT NULL COMMENT '默认发料仓库ID',
  `is_phantom` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '是否虚拟件(0否 1是)',
  `bom_ref_id` bigint DEFAULT NULL COMMENT '引用BOM ID(子项为半成品时关联其BOM,支持多层级展开)',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建人',
  `create_time` datetime DEFAULT NULL,
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新人',
  `update_time` datetime DEFAULT NULL,
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  PRIMARY KEY (`detail_id`),
  KEY `idx_bom_id` (`bom_id`),
  KEY `idx_bom_ref_id` (`bom_ref_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='BOM明细表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mms_bom_detail`
--

LOCK TABLES `mms_bom_detail` WRITE;
/*!40000 ALTER TABLE `mms_bom_detail` DISABLE KEYS */;
/*!40000 ALTER TABLE `mms_bom_detail` ENABLE KEYS */;
UNLOCK TABLES;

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

LOCK TABLES `mms_route` WRITE;
/*!40000 ALTER TABLE `mms_route` DISABLE KEYS */;
/*!40000 ALTER TABLE `mms_route` ENABLE KEYS */;
UNLOCK TABLES;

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
  `ccp_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT 'CCP检验点(0否1是)',
  `humidity_max` decimal(6,2) DEFAULT NULL COMMENT '湿度上限(%)',
  `humidity_min` decimal(6,2) DEFAULT NULL COMMENT '湿度下限(%)',
  `loss_rate_max` decimal(6,2) DEFAULT NULL COMMENT '该工序最大损耗率(%)',
  `loss_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '主要损耗类型(字典food_loss_type)',
  `max_days` decimal(6,1) DEFAULT NULL COMMENT '最长时长(天)',
  `min_days` decimal(6,1) DEFAULT NULL COMMENT '最短时长(天)',
  `std_days` decimal(6,1) DEFAULT '0.0' COMMENT '标准时长(天)',
  `temp_max` decimal(6,2) DEFAULT NULL COMMENT '温度上限(℃)',
  `temp_min` decimal(6,2) DEFAULT NULL COMMENT '温度下限(℃)',
  PRIMARY KEY (`id`),
  KEY `idx_route_id` (`route_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='工艺路线工序表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mms_route_process`
--

LOCK TABLES `mms_route_process` WRITE;
/*!40000 ALTER TABLE `mms_route_process` DISABLE KEYS */;
/*!40000 ALTER TABLE `mms_route_process` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `mms_abnormal`
--

DROP TABLE IF EXISTS `mms_abnormal`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mms_abnormal` (
  `abnormal_id` bigint NOT NULL AUTO_INCREMENT COMMENT '异常ID',
  `abnormal_no` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '异常单号',
  `work_order_id` bigint DEFAULT NULL COMMENT '生产工单ID',
  `work_order_no` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '生产工单号',
  `resource_id` bigint DEFAULT NULL,
  `resource_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '资源名称',
  `product_code` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '产品编号',
  `product_name` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '产品名称',
  `spec_model` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '规格型号',
  `unit` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '单位',
  `abnormal_type` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '异常类型（字典 mms_abnormal_type）',
  `severity` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '严重程度（字典 mms_abnormal_severity）',
  `description` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci COMMENT '异常描述',
  `report_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '报工人',
  `report_time` datetime DEFAULT NULL COMMENT '报告时间',
  `response_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '响应人',
  `response_time` datetime DEFAULT NULL COMMENT '响应时间',
  `response_measure` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '响应措施（初步应对措施）',
  `impact_scope` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '影响范围（对生产的影响描述）',
  `estimated_restore_time` datetime DEFAULT NULL COMMENT '预计恢复时间',
  `response_remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '响应备注',
  `handle_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '处理人',
  `handle_time` datetime DEFAULT NULL COMMENT '处理时间',
  `close_time` datetime DEFAULT NULL COMMENT '关闭时间',
  `handle_result` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '处理结果',
  `handle_method` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '处理方式（字典 mms_abnormal_handle_method）',
  `root_cause` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '根本原因分析',
  `preventive_measure` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '预防措施',
  `downtime_hours` decimal(8,2) DEFAULT NULL COMMENT '实际停机时长(小时)',
  `need_pursuit` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '是否需要追纠(0=否,1=是)',
  `status` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（字典 mms_abnormal_status）',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建人',
  `create_time` datetime DEFAULT NULL,
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新人',
  `update_time` datetime DEFAULT NULL,
  `dept_id` bigint DEFAULT NULL COMMENT '归属部门(数据权限)',
  PRIMARY KEY (`abnormal_id`),
  UNIQUE KEY `uk_abnormal_no` (`abnormal_no`),
  KEY `idx_dept_id` (`dept_id`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='生产异常记录表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mms_abnormal`
--

LOCK TABLES `mms_abnormal` WRITE;
/*!40000 ALTER TABLE `mms_abnormal` DISABLE KEYS */;
INSERT INTO `mms_abnormal` VALUES (1,'YC202611190001',NULL,'WO202611170001',NULL,'挤出一号线','MAT0032','PE给水管',NULL,'吨','0','1','气流干燥机出口温度持续偏高，成品水分接近上限，需降速运行','sunpeng','2026-11-19 10:20:00','zhouyan','2026-11-19 10:35:00','切换备用干燥机组，降低进料速度并加密水分抽检','挤出一号线产能下降约20%，持续4小时',NULL,NULL,NULL,'2026-11-19 14:30:00','2026-11-19 16:00:00','散热器翅片积粉清理完成，温度恢复正常','1','散热器长期未清理导致换热效率下降','纳入每班清粉点检，散热器周清理',4.00,'0','2','关联维修单WX202611180001','0','sunpeng','2026-11-19 10:25:00','',NULL,200),(2,'YC202611240001',NULL,'WO202611200002',NULL,'挤出二号线','MAT0031','PPR冷热水管',NULL,'吨','2','0','二号线离心筛筛下物含渣偏高，导致成品细度波动','zhouyan','2026-11-24 15:10:00','zhouyan','2026-11-24 15:25:00','降低进料浓度，更换筛网并复检细度','影响约2小时产量，未产生不合格品',NULL,NULL,NULL,'2026-11-24 17:20:00','2026-11-24 18:00:00','更换80目筛网后细度合格','0','筛网磨损超期','筛网按运行小时数强制更换',2.00,'0','2','','0','zhouyan','2026-11-24 15:15:00','',NULL,200);
/*!40000 ALTER TABLE `mms_abnormal` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb3 */ ;
/*!50003 SET character_set_results = utf8mb3 */ ;
/*!50003 SET collation_connection  = utf8_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'STRICT_TRANS_TABLES,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_mms_abnormal_dept` BEFORE INSERT ON `mms_abnormal` FOR EACH ROW BEGIN IF NEW.dept_id IS NULL AND NEW.create_by IS NOT NULL THEN SET NEW.dept_id = (SELECT u.dept_id FROM sys_user u WHERE u.user_name = NEW.create_by LIMIT 1); END IF; END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `mms_dispatch`
--

DROP TABLE IF EXISTS `mms_dispatch`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mms_dispatch` (
  `dispatch_id` bigint NOT NULL AUTO_INCREMENT COMMENT '派工单ID',
  `dispatch_no` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `work_order_id` bigint NOT NULL COMMENT '生产工单ID',
  `work_order_no` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '生产工单号',
  `product_code` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '产品编码',
  `product_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '产品名称',
  `spec_model` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '规格型号',
  `unit` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '单位',
  `op_seq` int NOT NULL COMMENT '工序序号',
  `process_id` bigint DEFAULT NULL COMMENT '工序ID',
  `process_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '工序名称',
  `resource_id` bigint DEFAULT NULL,
  `resource_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '资源名称',
  `team_id` bigint DEFAULT NULL,
  `team_name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '班组名称',
  `user_ids` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '指派人员',
  `plan_qty` decimal(18,3) NOT NULL DEFAULT '0.000' COMMENT '计划数量',
  `good_qty` decimal(18,3) DEFAULT '0.000' COMMENT '合格数量',
  `defect_qty` decimal(18,3) DEFAULT '0.000' COMMENT '不良数量',
  `plan_start` datetime DEFAULT NULL,
  `plan_end` datetime DEFAULT NULL,
  `actual_start` datetime DEFAULT NULL,
  `actual_end` datetime DEFAULT NULL,
  `status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（字典 mms_dispatch_status）',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建人',
  `create_time` datetime DEFAULT NULL,
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新人',
  `update_time` datetime DEFAULT NULL,
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `dept_id` bigint DEFAULT NULL COMMENT '归属部门(数据权限)',
  PRIMARY KEY (`dispatch_id`),
  UNIQUE KEY `uk_dispatch_no` (`dispatch_no`),
  KEY `idx_wo_id` (`work_order_id`),
  KEY `idx_status` (`status`),
  KEY `idx_dept_id` (`dept_id`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='生产派工单表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mms_dispatch`
--

LOCK TABLES `mms_dispatch` WRITE;
/*!40000 ALTER TABLE `mms_dispatch` DISABLE KEYS */;
INSERT INTO `mms_dispatch` VALUES (1,'DD-LIANTIAO-01',3,'WO202611250003','PPR','PPR冷热水管（吨袋）','','kg',10,NULL,'称重工序',1,'PE/PE给水管制粉线',NULL,'','',100.000,0.000,0.000,NULL,NULL,NULL,NULL,'1','0','admin','2026-12-09 15:19:40','',NULL,NULL,NULL);
/*!40000 ALTER TABLE `mms_dispatch` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb3 */ ;
/*!50003 SET character_set_results = utf8mb3 */ ;
/*!50003 SET collation_connection  = utf8_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'STRICT_TRANS_TABLES,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_mms_dispatch_dept` BEFORE INSERT ON `mms_dispatch` FOR EACH ROW BEGIN IF NEW.dept_id IS NULL AND NEW.create_by IS NOT NULL THEN SET NEW.dept_id = (SELECT u.dept_id FROM sys_user u WHERE u.user_name = NEW.create_by LIMIT 1); END IF; END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `mms_work_order`
--

DROP TABLE IF EXISTS `mms_work_order`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mms_work_order` (
  `work_order_id` bigint NOT NULL AUTO_INCREMENT COMMENT '生产工单ID',
  `work_order_no` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `order_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '工单类型（字典 mms_order_type）',
  `source_type` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '3' COMMENT '来源类型（字典 mms_work_order_source_type）',
  `source_order_id` bigint DEFAULT NULL COMMENT '关联销售订单ID',
  `source_order_no` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '关联销售订单号',
  `mps_id` bigint DEFAULT NULL,
  `mps_no` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '主生产计划号',
  `demand_no` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '需求单号',
  `product_id` bigint NOT NULL,
  `product_code` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '产品编码',
  `product_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '产品名称',
  `spec_model` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '规格型号',
  `unit` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '单位',
  `plan_qty` decimal(18,3) NOT NULL,
  `bom_id` bigint DEFAULT NULL,
  `bom_no` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT 'BOM编号',
  `route_id` bigint DEFAULT NULL COMMENT '工艺路线ID',
  `route_no` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '工艺路线编号',
  `resource_id` bigint DEFAULT NULL,
  `resource_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '资源名称',
  `plan_start` datetime DEFAULT NULL,
  `plan_finish` datetime DEFAULT NULL,
  `actual_start` datetime DEFAULT NULL,
  `actual_finish` datetime DEFAULT NULL,
  `finished_qty` decimal(18,3) DEFAULT '0.000' COMMENT '完工数量',
  `qualified_qty` decimal(18,3) DEFAULT '0.000' COMMENT '合格数量',
  `defect_qty` decimal(18,3) DEFAULT '0.000' COMMENT '不良数量',
  `priority` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '1' COMMENT '优先级（字典 mms_priority）',
  `status` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（字典 mms_workorder_status）',
  `audit_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '审核人',
  `audit_time` datetime DEFAULT NULL,
  `audit_opinion` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `pause_reason` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '暂停原因',
  `close_remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '关闭备注',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建人',
  `create_time` datetime DEFAULT NULL,
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新人',
  `update_time` datetime DEFAULT NULL,
  `release_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '???',
  `release_time` datetime DEFAULT NULL COMMENT '????',
  `dept_id` bigint DEFAULT NULL COMMENT '归属部门(数据权限)',
  PRIMARY KEY (`work_order_id`),
  UNIQUE KEY `uk_work_order_no` (`work_order_no`),
  KEY `idx_dept_id` (`dept_id`)
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='生产工单表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mms_work_order`
--

LOCK TABLES `mms_work_order` WRITE;
/*!40000 ALTER TABLE `mms_work_order` DISABLE KEYS */;
INSERT INTO `mms_work_order` VALUES (1,'WO202611170001','0','3',NULL,'',NULL,'','',9011,'MAT0032','PPR冷热水管','','吨',120.000,NULL,'',NULL,'',NULL,'挤出一号线','2026-11-17 08:00:00','2026-11-18 20:00:00','2026-11-17 08:30:00','2026-11-18 22:30:00',118.500,117.200,1.300,'1','3','',NULL,NULL,'','','使用11月16-17日收购原料，出粉率12.1%','0','yangzhiqiang','2026-11-16 17:30:00','',NULL,NULL,NULL,200),(2,'WO202611200002','0','3',NULL,'',NULL,'','',9010,'MAT0031','PE给水管','','吨',80.000,NULL,'',NULL,'',NULL,'挤出二号线','2026-11-20 08:00:00','2026-11-23 18:00:00','2026-11-20 08:20:00',NULL,32.000,31.500,0.500,'1','2','',NULL,NULL,'','','执行中，进度40%','0','yangzhiqiang','2026-11-19 16:10:00','',NULL,NULL,NULL,200),(3,'WO202611250003','0','3',NULL,'',NULL,'','',9013,'MAT0034','PPR冷热水管（吨袋）','','吨',20.000,NULL,'',NULL,'',NULL,'挤出一号线','2026-11-26 08:00:00','2026-11-27 20:00:00',NULL,NULL,0.000,0.000,0.000,'2','1','',NULL,NULL,'','','吨袋大包装订单，待领料','0','yangzhiqiang','2026-11-25 15:40:00','',NULL,NULL,NULL,200),(5,'WO202610260001','0','3',NULL,'',NULL,'','',9011,'MAT0032','PPR冷热水管','','吨',100.000,NULL,'',NULL,'',NULL,'挤出一号线','2026-10-26 08:00:00','2026-10-28 20:00:00','2026-10-26 08:20:00','2026-10-28 21:10:00',98.600,97.800,0.800,'1','3','',NULL,NULL,'','','10月年度试生产，出粉率11.9%','0','yangzhiqiang','2026-11-20 16:40:00','',NULL,NULL,NULL,200);
/*!40000 ALTER TABLE `mms_work_order` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb3 */ ;
/*!50003 SET character_set_results = utf8mb3 */ ;
/*!50003 SET collation_connection  = utf8_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'STRICT_TRANS_TABLES,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_mms_work_order_dept` BEFORE INSERT ON `mms_work_order` FOR EACH ROW BEGIN IF NEW.dept_id IS NULL AND NEW.create_by IS NOT NULL THEN SET NEW.dept_id = (SELECT u.dept_id FROM sys_user u WHERE u.user_name = NEW.create_by LIMIT 1); END IF; END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `mms_roll`
--

DROP TABLE IF EXISTS `mms_roll`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mms_roll` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '卷id',
  `roll_code` varchar(64) NOT NULL COMMENT '卷码(唯一)',
  `finish_id` bigint DEFAULT NULL COMMENT '完工入库单id',
  `work_order_id` bigint NOT NULL COMMENT '工单id',
  `batch_no` varchar(64) DEFAULT NULL COMMENT '批次号',
  `device_id` bigint DEFAULT NULL COMMENT '称重工位id',
  `machine_no` varchar(32) DEFAULT NULL COMMENT '机台号',
  `shift_no` varchar(16) DEFAULT NULL COMMENT '班次',
  `operator` varchar(64) DEFAULT NULL COMMENT '操作工',
  `width_mm` decimal(10,2) DEFAULT NULL COMMENT '宽度mm',
  `thickness_mm` decimal(10,4) DEFAULT NULL COMMENT '厚度mm',
  `nominal_length` decimal(10,1) DEFAULT NULL COMMENT '参考长度m',
  `gross_weight` decimal(10,3) DEFAULT NULL COMMENT '毛重kg(秤值)',
  `tare_weight` decimal(10,3) DEFAULT NULL COMMENT '皮重kg',
  `net_weight` decimal(10,3) DEFAULT NULL COMMENT '净重kg(后端计算)',
  `weight_source` char(1) DEFAULT '1' COMMENT '1自动秤 2手工补录(需特批)',
  `scale_no` varchar(32) DEFAULT NULL COMMENT '秤编号',
  `weighed_time` datetime DEFAULT NULL COMMENT '称重时间',
  `standard_id` bigint DEFAULT NULL COMMENT '检验标准id(qms_inspect_std.std_id)',
  `std_snapshot` varchar(256) DEFAULT NULL COMMENT '判定时标准快照:标称/内控上下限/国标上下限/皮重',
  `judge_result` char(1) DEFAULT '0' COMMENT '0待判 1合格 2超内控在国标内 3不合格',
  `judge_deviation` decimal(10,3) DEFAULT NULL COMMENT '净重-标称kg',
  `judge_time` datetime DEFAULT NULL COMMENT '判定时间',
  `dispose_type` char(1) DEFAULT NULL COMMENT '2让步接收 3返工 4报废 5复检通过',
  `dispose_by` varchar(64) DEFAULT NULL COMMENT '处置人',
  `dispose_time` datetime DEFAULT NULL COMMENT '处置时间',
  `print_auth_no` varchar(64) DEFAULT NULL COMMENT '打印授权号(一次性)',
  `auth_expire_at` datetime DEFAULT NULL COMMENT '授权号有效期',
  `agent_seq` varchar(64) DEFAULT NULL COMMENT 'Agent提交序号(幂等键组成部分)',
  `print_status` char(1) DEFAULT '0' COMMENT '0未授权 1已授权 2已打印 3补打 4作废',
  `print_count` int DEFAULT '0' COMMENT '打印次数',
  `print_time` datetime DEFAULT NULL COMMENT '打印时间',
  `label_template_id` bigint DEFAULT NULL COMMENT '标签模板id',
  `status` char(1) DEFAULT '0' COMMENT '0待称重 1已称重 2已判定 3已打印 4已入库 5已付货 6已结算 9作废',
  `inbound_time` datetime DEFAULT NULL COMMENT '入库时间',
  `outbound_time` datetime DEFAULT NULL COMMENT '付货时间',
  `create_by` varchar(64) DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) DEFAULT NULL COMMENT '备注',
  `del_flag` char(1) DEFAULT '0' COMMENT '删除标志',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_roll_code` (`roll_code`),
  KEY `idx_work_order` (`work_order_id`),
  KEY `idx_status` (`status`),
  KEY `idx_weigh_idem` (`work_order_id`,`device_id`,`agent_seq`)
) ENGINE=InnoDB AUTO_INCREMENT=14 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='卷级明细表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mms_roll`
--

LOCK TABLES `mms_roll` WRITE;
/*!40000 ALTER TABLE `mms_roll` DISABLE KEYS */;
INSERT INTO `mms_roll` VALUES (2,'ROLL-202612090001',NULL,3,NULL,1,'挤出一号线','��','����',NULL,NULL,NULL,7.870,0.350,7.520,'1','MT-IND231-01','2026-12-09 15:35:55',1,'标称:7.5000;内控:[7.4000,7.6000];国标:[7.400000,7.750000];皮重:0.35','1',0.020,'2026-12-09 15:35:55',NULL,NULL,NULL,'AUTH20261209153628A8C403FF','2026-12-09 15:41:29','LIANTIAO-1001','2',1,'2026-12-09 15:36:29',NULL,'3',NULL,NULL,'openapi','2026-12-09 15:35:55','openapi',NULL,NULL,'0'),(3,'ROLL-202612090002',NULL,3,NULL,1,'挤出一号线',NULL,'openapi',NULL,NULL,NULL,8.250,0.350,7.900,'1',NULL,'2026-12-09 15:35:55',1,'标称:7.5000;内控:[7.4000,7.6000];国标:[7.400000,7.750000];皮重:0.35','3',0.400,'2026-12-09 15:35:55',NULL,NULL,NULL,NULL,NULL,'LIANTIAO-1002','0',0,NULL,NULL,'2',NULL,NULL,'openapi','2026-12-09 15:35:55',NULL,NULL,NULL,'0'),(4,'ROLL-202612090003',NULL,3,NULL,1,'挤出一号线',NULL,'openapi',NULL,NULL,NULL,7.870,0.350,7.520,'1','MOCK-SCALE','2026-12-09 00:00:00',1,'标称:7.5000;内控:[7.4000,7.6000];国标:[7.400000,7.750000];皮重:0.35','1',0.020,'2026-12-09 19:00:24',NULL,NULL,NULL,'AUTH202612091900249AB23A66','2026-12-09 19:05:24','24270','1',0,NULL,NULL,'2',NULL,NULL,'openapi','2026-12-09 19:00:24','openapi',NULL,NULL,'0'),(5,'ROLL-202612090004',NULL,3,NULL,1,'挤出一号线',NULL,'openapi',NULL,NULL,NULL,7.870,0.350,7.520,'1','MOCK-SCALE','2026-12-09 00:00:00',1,'标称:7.5000;内控:[7.4000,7.6000];国标:[7.400000,7.750000];皮重:0.35','1',0.020,'2026-12-09 19:00:50',NULL,NULL,NULL,'AUTH202612091900495EFB8DC0','2026-12-09 19:05:50','49476','2',1,'2026-12-09 19:00:50',NULL,'3',NULL,NULL,'openapi','2026-12-09 19:00:49','openapi',NULL,NULL,'0'),(6,'ROLL-202612090005',NULL,3,NULL,1,'挤出一号线',NULL,'openapi',NULL,NULL,NULL,8.250,0.350,7.900,'1','MOCK-SCALE','2026-12-09 00:00:00',1,'标称:7.5000;内控:[7.4000,7.6000];国标:[7.400000,7.750000];皮重:0.35','3',0.400,'2026-12-09 19:00:50',NULL,NULL,NULL,NULL,NULL,'49477','0',0,NULL,NULL,'2',NULL,NULL,'openapi','2026-12-09 19:00:49',NULL,NULL,NULL,'0'),(7,'ROLL-202612090006',NULL,3,NULL,1,'挤出一号线',NULL,'openapi',NULL,NULL,NULL,8.000,0.350,7.650,'1','MOCK-SCALE','2026-12-09 00:00:00',1,'标称:7.5000;内控:[7.4000,7.6000];国标:[7.400000,7.750000];皮重:0.35','2',0.150,'2026-12-09 19:00:50',NULL,NULL,NULL,NULL,NULL,'49478','0',0,NULL,NULL,'2',NULL,NULL,'openapi','2026-12-09 19:00:49',NULL,NULL,NULL,'0'),(8,'ROLL-202612090007',NULL,3,NULL,1,'挤出一号线',NULL,'openapi',NULL,NULL,NULL,7.870,0.350,7.520,'1','MOCK-SCALE','2026-12-09 00:00:00',1,'标称:7.5000;内控:[7.4000,7.6000];国标:[7.400000,7.750000];皮重:0.35','1',0.020,'2026-12-09 19:01:16',NULL,NULL,NULL,'AUTH202612091901154286B270','2026-12-09 19:06:16','75516','2',1,'2026-12-09 19:01:16',NULL,'3',NULL,NULL,'openapi','2026-12-09 19:01:15','openapi',NULL,NULL,'0'),(9,'ROLL-202612090008',NULL,3,NULL,1,'挤出一号线',NULL,'openapi',NULL,NULL,NULL,8.250,0.350,7.900,'1','MOCK-SCALE','2026-12-09 00:00:00',1,'标称:7.5000;内控:[7.4000,7.6000];国标:[7.400000,7.750000];皮重:0.35','3',0.400,'2026-12-09 19:01:16',NULL,NULL,NULL,NULL,NULL,'75517','0',0,NULL,NULL,'2',NULL,NULL,'openapi','2026-12-09 19:01:15',NULL,NULL,NULL,'0'),(10,'ROLL-202612090009',NULL,3,NULL,1,'挤出一号线',NULL,'openapi',NULL,NULL,NULL,8.000,0.350,7.650,'1','MOCK-SCALE','2026-12-09 00:00:00',1,'标称:7.5000;内控:[7.4000,7.6000];国标:[7.400000,7.750000];皮重:0.35','2',0.150,'2026-12-09 19:01:16',NULL,NULL,NULL,NULL,NULL,'75518','0',0,NULL,NULL,'2',NULL,NULL,'openapi','2026-12-09 19:01:15',NULL,NULL,NULL,'0'),(11,'ROLL-202612090010',NULL,3,NULL,1,'挤出一号线',NULL,'openapi',NULL,NULL,NULL,7.870,0.050,7.820,'1','CB-CW-01','2026-12-09 00:00:00',1,'标称:7.5000;内控:[7.4000,7.6000];国标:[7.400000,7.750000];皮重:0.050','3',0.320,'2026-12-09 23:08:00',NULL,NULL,NULL,NULL,NULL,'1796828044664','0',0,NULL,NULL,'2',NULL,NULL,'openapi','2026-12-09 23:08:00',NULL,NULL,NULL,'0'),(12,'ROLL-202612090011',NULL,3,NULL,1,'挤出一号线',NULL,'openapi',NULL,NULL,NULL,8.250,0.050,8.200,'1','CB-CW-01','2026-12-09 00:00:00',1,'标称:7.5000;内控:[7.4000,7.6000];国标:[7.400000,7.750000];皮重:0.050','3',0.700,'2026-12-09 23:08:00',NULL,NULL,NULL,NULL,NULL,'1796828044665','0',0,NULL,NULL,'2',NULL,NULL,'openapi','2026-12-09 23:08:00',NULL,NULL,NULL,'0'),(13,'ROLL-202612090012',NULL,3,NULL,1,'挤出一号线',NULL,'openapi',NULL,NULL,NULL,7.570,0.050,7.520,'1','CB-CW-01','2026-12-09 00:00:00',1,'标称:7.5000;内控:[7.4000,7.6000];国标:[7.400000,7.750000];皮重:0.050','1',0.020,'2026-12-09 23:13:29',NULL,NULL,NULL,'AUTH20261209231333A066CDB8','2026-12-09 23:18:33','1796828044666','2',1,'2026-12-09 23:13:34',NULL,'3',NULL,NULL,'openapi','2026-12-09 23:13:29','openapi',NULL,NULL,'0');
/*!40000 ALTER TABLE `mms_roll` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `qms_workshop`
--

DROP TABLE IF EXISTS `qms_workshop`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `qms_workshop` (
  `workshop_id` bigint NOT NULL AUTO_INCREMENT COMMENT '节点ID',
  `parent_id` bigint DEFAULT '0' COMMENT '父节点ID（0=根节点）',
  `workshop_code` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '节点编码',
  `workshop_name` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '节点名称',
  `node_type` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '层级类型（字典 qms_workshop_node_type）',
  `line_type` varchar(4) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '产线类型（0自动化 1半自动 2手工）',
  `cycle_time` int DEFAULT NULL COMMENT '节拍（秒）',
  `station_type` varchar(4) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '工位类型（0加工 1检验 2包装 3暂存）',
  `order_num` int DEFAULT '0' COMMENT '排序号',
  `status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（0正常 1停用）',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志（0存在 2删除）',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`workshop_id`),
  UNIQUE KEY `uk_workshop_code` (`workshop_code`),
  KEY `idx_parent_id` (`parent_id`)
) ENGINE=InnoDB AUTO_INCREMENT=50 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='车间/产线/工位表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `qms_workshop`
--

LOCK TABLES `qms_workshop` WRITE;
/*!40000 ALTER TABLE `qms_workshop` DISABLE KEYS */;
INSERT INTO `qms_workshop` VALUES (1,0,'QWS001','制粉车间','1',NULL,NULL,NULL,1,'0','0','admin','2026-11-25 18:38:37','',NULL,'工序检验区域'),(2,0,'QWS002','包装车间','1',NULL,NULL,NULL,2,'0','0','admin','2026-11-25 18:38:37','',NULL,'成品检验区域'),(3,0,'QWS003','原料收储场','1',NULL,NULL,NULL,3,'0','0','admin','2026-11-25 18:38:37','',NULL,'来料检验区域'),(4,1,'QL001','制粉线','2',NULL,NULL,NULL,1,'0','0','admin','2026-11-25 18:38:37','',NULL,''),(5,2,'QL002','包装线','2',NULL,NULL,NULL,1,'0','0','admin','2026-11-25 18:38:37','',NULL,''),(6,4,'QS001','精制工位检定点','3',NULL,NULL,NULL,1,'0','0','admin','2026-11-25 18:38:37','',NULL,'塑料制品乳浓度/白度抽检'),(7,4,'QS002','干燥工位检定点','3',NULL,NULL,NULL,2,'0','0','admin','2026-11-25 18:38:37','',NULL,'水分在线抽检'),(8,5,'QS003','称重灌装检定点','3',NULL,NULL,NULL,1,'0','0','admin','2026-11-25 18:38:37','',NULL,'净含量抽检'),(9,3,'QS004','过磅验收检定点','3',NULL,NULL,NULL,1,'0','0','admin','2026-11-25 18:38:37','',NULL,'原料塑料制品含量抽样');
/*!40000 ALTER TABLE `qms_workshop` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `qms_gauge`
--

DROP TABLE IF EXISTS `qms_gauge`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `qms_gauge` (
  `gauge_id` bigint NOT NULL AUTO_INCREMENT COMMENT '量检具ID',
  `gauge_no` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '量检具编号',
  `gauge_name` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '量检具名称',
  `gauge_type` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '量检具类型',
  `precision_val` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '精度',
  `measure_range` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '测量范围',
  `calib_cycle` int DEFAULT NULL COMMENT '校准周期（月）',
  `last_calib_date` date DEFAULT NULL COMMENT '上次校准日期',
  `next_calib_date` date DEFAULT NULL COMMENT '下次校准日期',
  `gauge_status` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '量检具状态（字典 qms_gauge_status）',
  `dept_id` bigint DEFAULT NULL COMMENT '使用部门ID',
  `status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（字典 qms_gauge_status）',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志（0存在 2删除）',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  PRIMARY KEY (`gauge_id`),
  UNIQUE KEY `uk_gauge_no` (`gauge_no`)
) ENGINE=InnoDB AUTO_INCREMENT=17 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='量检具台账表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `qms_gauge`
--

LOCK TABLES `qms_gauge` WRITE;
/*!40000 ALTER TABLE `qms_gauge` DISABLE KEYS */;
INSERT INTO `qms_gauge` VALUES (11,'TEST-GG-001','电子天平','称量类','0.0001g','0-220g',12,'2025-08-15','2026-08-15','0',NULL,'0','0','admin','2026-11-20 12:57:00','',NULL,'测试数据-万分之一电子天平'),(12,'TEST-GG-002','卡尔费休水分仪','分析类','0.001%','0.001%-100%',12,'2025-06-20','2026-06-20','2',NULL,'0','0','admin','2026-11-20 12:57:00','',NULL,'测试数据-水分测定仪待校准'),(13,'TEST-GG-003','数字卡尺','量具类','0.01mm','0-150mm',6,'2026-02-10','2026-08-10','0',NULL,'0','0','admin','2026-11-20 12:57:00','',NULL,'测试数据-数显卡尺'),(14,'TEST-GG-004','光谱分析仪','分析类','0.001%','0-100%',12,'2025-09-01','2026-09-01','0',NULL,'0','0','admin','2026-11-20 12:57:00','',NULL,'测试数据-直读光谱仪'),(15,'TEST-GG-005','温度记录仪','监测类','0.1℃','-40~250℃',12,'2025-11-15','2026-11-15','0',NULL,'0','0','admin','2026-11-20 12:57:00','','2026-11-20 15:40:39','测试数据-温度数据记录仪'),(16,'Gauge001','QT测试卡尺0901112923','1','0.02','0-150mm',12,NULL,'2027-01-10','0',NULL,'0','0',NULL,'2026-11-20 11:30:54','',NULL,NULL);
/*!40000 ALTER TABLE `qms_gauge` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `qms_inspect_std`
--

DROP TABLE IF EXISTS `qms_inspect_std`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `qms_inspect_std` (
  `std_id` bigint NOT NULL AUTO_INCREMENT COMMENT '标准ID',
  `std_code` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '标准编码',
  `std_name` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '检验项目名称',
  `inspect_method` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '检验方法',
  `unit` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '计量单位',
  `val_min` decimal(18,4) DEFAULT NULL COMMENT '标准下限',
  `val_max` decimal(18,4) DEFAULT NULL COMMENT '标准上限',
  `target_val` decimal(18,4) DEFAULT NULL COMMENT '目标值',
  `judge_rule` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '1' COMMENT '判定规则（字典 qms_judge_rule）',
  `industry_type` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '行业类型（字典 qms_industry_type）',
  `status` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（0正常 1停用）',
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志（0存在 2删除）',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注',
  `material_id` bigint DEFAULT NULL COMMENT '关联物料id(wms_material)，空=通用标准',
  `std_category` varchar(16) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '标准类别: WEIGHT重量/SIZE尺寸/APPEAR外观',
  `gb_val_min` decimal(18,6) DEFAULT NULL COMMENT '国标下限(第二套公差)，空=同val_min',
  `gb_val_max` decimal(18,6) DEFAULT NULL COMMENT '国标上限，空=同val_max',
  PRIMARY KEY (`std_id`),
  UNIQUE KEY `uk_std_code` (`std_code`),
  KEY `idx_std_material` (`material_id`,`std_category`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='检验标准库表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `qms_inspect_std`
--

LOCK TABLES `qms_inspect_std` WRITE;
/*!40000 ALTER TABLE `qms_inspect_std` DISABLE KEYS */;
INSERT INTO `qms_inspect_std` VALUES (1,'NZL-LIANTIAO','净质量(联调)','称重','kg',7.4000,7.6000,7.5000,'1',NULL,'0','0','admin','2026-12-09 15:19:40','',NULL,NULL,9013,'WEIGHT',7.400000,7.750000);
/*!40000 ALTER TABLE `qms_inspect_std` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `mms_demand`
--

DROP TABLE IF EXISTS `mms_demand`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mms_demand` (
  `demand_id` bigint NOT NULL AUTO_INCREMENT COMMENT '生产需求ID',
  `demand_no` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `demand_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '需求类型（字典 mms_demand_type）',
  `source_order_no` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '来源单据号',
  `product_id` bigint NOT NULL,
  `product_code` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '产品编码',
  `product_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '产品名称',
  `spec_model` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '规格型号',
  `unit` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '单位',
  `demand_qty` decimal(18,3) NOT NULL,
  `require_date` date NOT NULL,
  `priority` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '1' COMMENT '优先级',
  `customer_id` bigint DEFAULT NULL COMMENT '???ID',
  `customer_no` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '??????',
  `customer_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '客户名称',
  `status` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '状态（字典 mms_demand_status）',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `del_flag` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '0' COMMENT '删除标志',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建人',
  `create_time` datetime DEFAULT NULL,
  `update_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '更新人',
  `update_time` datetime DEFAULT NULL,
  `dept_id` bigint DEFAULT NULL COMMENT '归属部门(数据权限)',
  PRIMARY KEY (`demand_id`),
  UNIQUE KEY `uk_demand_no` (`demand_no`),
  KEY `idx_dept_id` (`dept_id`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='生产需求表';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mms_demand`
--

LOCK TABLES `mms_demand` WRITE;
/*!40000 ALTER TABLE `mms_demand` DISABLE KEYS */;
INSERT INTO `mms_demand` VALUES (1,'DM202611160001','0','',9011,'MAT0032','PPR冷热水管','','吨',60.000,'2026-11-30','1',9001,'KH202611250001','昆明恒泰建材有限公司','1','客户12月配货需求，折算12月上半月计划','0','zhaoming','2026-11-16 10:40:00','',NULL,104),(2,'DM202611210002','0','',9010,'MAT0031','PE给水管','','吨',30.000,'2026-12-05','0',9002,'KH202611250002','曲靖绿源塑料原料有限公司','0','塑料原料级PE给水管补单需求','0','wangli','2026-11-21 09:20:00','',NULL,104);
/*!40000 ALTER TABLE `mms_demand` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb3 */ ;
/*!50003 SET character_set_results = utf8mb3 */ ;
/*!50003 SET collation_connection  = utf8_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'STRICT_TRANS_TABLES,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_mms_demand_dept` BEFORE INSERT ON `mms_demand` FOR EACH ROW BEGIN IF NEW.dept_id IS NULL AND NEW.create_by IS NOT NULL THEN SET NEW.dept_id = (SELECT u.dept_id FROM sys_user u WHERE u.user_name = NEW.create_by LIMIT 1); END IF; END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2026-12-10  9:03:55
