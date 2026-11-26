-- ============================================================
-- 滇味鲜数字化运营平台系统改造 - 阶段1：基础数据
-- 内容：
--   1. 商品分类树表 wms_goods_category（销售视角分类，前台维护）
--   2. 客户分类树表 mk_customer_category（区域市场分类，前台维护）
--   3. wms_material 增加 goods_category_id（商品分类，成品使用）
--   4. mk_customer 增加 category_id（客户分类）
--   5. 客户商品价格表 mk_customer_price（客户×商品默认价，方案B）
--   6. 客户商品价格变更日志表 mk_customer_price_log
-- 说明：全部语句幂等（存在即跳过），可重复执行。
-- ============================================================

-- 1. 商品分类树表
CREATE TABLE IF NOT EXISTS wms_goods_category (
    category_id    BIGINT        NOT NULL AUTO_INCREMENT  COMMENT '商品分类ID',
    parent_id      BIGINT        DEFAULT 0                COMMENT '父分类ID（0=根）',
    category_name  VARCHAR(100)  NOT NULL                 COMMENT '分类名称',
    order_num      INT           DEFAULT 0                COMMENT '显示顺序',
    status         CHAR(1)       DEFAULT '0'              COMMENT '状态（0正常 1停用）',
    del_flag       CHAR(1)       DEFAULT '0'              COMMENT '删除标志（0存在 2删除）',
    create_by      VARCHAR(64)   DEFAULT ''               COMMENT '创建者',
    create_time    DATETIME                               COMMENT '创建时间',
    update_by      VARCHAR(64)   DEFAULT ''               COMMENT '更新者',
    update_time    DATETIME                               COMMENT '更新时间',
    remark         VARCHAR(500)                           COMMENT '备注',
    PRIMARY KEY (category_id),
    KEY idx_goods_cat_parent (parent_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='商品分类树（销售视角，成品分类）';

-- 2. 客户分类树表
CREATE TABLE IF NOT EXISTS mk_customer_category (
    category_id    BIGINT        NOT NULL AUTO_INCREMENT  COMMENT '客户分类ID',
    parent_id      BIGINT        DEFAULT 0                COMMENT '父分类ID（0=根）',
    category_name  VARCHAR(100)  NOT NULL                 COMMENT '分类名称（如：曲靖市场/超市市场）',
    order_num      INT           DEFAULT 0                COMMENT '显示顺序',
    status         CHAR(1)       DEFAULT '0'              COMMENT '状态（0正常 1停用）',
    del_flag       CHAR(1)       DEFAULT '0'              COMMENT '删除标志（0存在 2删除）',
    create_by      VARCHAR(64)   DEFAULT ''               COMMENT '创建者',
    create_time    DATETIME                               COMMENT '创建时间',
    update_by      VARCHAR(64)   DEFAULT ''               COMMENT '更新者',
    update_time    DATETIME                               COMMENT '更新时间',
    remark         VARCHAR(500)                           COMMENT '备注',
    PRIMARY KEY (category_id),
    KEY idx_cust_cat_parent (parent_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='客户分类树（区域市场分类）';

-- 3. 物料表增加商品分类字段
SET @col_exists = (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_material' AND COLUMN_NAME = 'goods_category_id');
SET @ddl = IF(@col_exists = 0,
    'ALTER TABLE wms_material ADD COLUMN goods_category_id BIGINT NULL COMMENT ''商品分类ID（wms_goods_category，成品使用）'' AFTER material_type',
    'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @idx_exists = (SELECT COUNT(*) FROM information_schema.STATISTICS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'wms_material' AND INDEX_NAME = 'idx_material_goods_cat');
SET @ddl = IF(@idx_exists = 0,
    'ALTER TABLE wms_material ADD INDEX idx_material_goods_cat (goods_category_id)',
    'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 4. 客户表增加分类字段
SET @col_exists = (SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_customer' AND COLUMN_NAME = 'category_id');
SET @ddl = IF(@col_exists = 0,
    'ALTER TABLE mk_customer ADD COLUMN category_id BIGINT NULL COMMENT ''客户分类ID（mk_customer_category）'' AFTER customer_type',
    'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @idx_exists = (SELECT COUNT(*) FROM information_schema.STATISTICS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mk_customer' AND INDEX_NAME = 'idx_customer_category');
SET @ddl = IF(@idx_exists = 0,
    'ALTER TABLE mk_customer ADD INDEX idx_customer_category (category_id)',
    'SELECT 1');
PREPARE stmt FROM @ddl; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 5. 客户商品价格表（方案B：下单带出默认价，改价回写）
CREATE TABLE IF NOT EXISTS mk_customer_price (
    price_id        BIGINT         NOT NULL AUTO_INCREMENT  COMMENT '价格ID',
    customer_id     BIGINT         NOT NULL                 COMMENT '客户ID（mk_customer）',
    material_id     BIGINT         NOT NULL                 COMMENT '物料ID（wms_material，成品）',
    default_price   DECIMAL(14,2)  NOT NULL DEFAULT 0       COMMENT '默认单价',
    effective_date  DATE                                    COMMENT '生效日期',
    price_locked    CHAR(1)        DEFAULT '0'              COMMENT '价格锁定（0未锁 1锁定，锁定后改价不回写）',
    status          CHAR(1)        DEFAULT '0'              COMMENT '状态（0正常 1停用）',
    del_flag        CHAR(1)        DEFAULT '0'              COMMENT '删除标志（0存在 2删除）',
    create_by       VARCHAR(64)    DEFAULT ''               COMMENT '创建者',
    create_time     DATETIME                                COMMENT '创建时间',
    update_by       VARCHAR(64)    DEFAULT ''               COMMENT '更新者',
    update_time     DATETIME                                COMMENT '更新时间',
    remark          VARCHAR(500)                            COMMENT '备注',
    PRIMARY KEY (price_id),
    UNIQUE KEY uk_customer_material (customer_id, material_id),
    KEY idx_price_customer (customer_id),
    KEY idx_price_material (material_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='客户商品价格表（客户×商品默认价）';

-- 6. 价格变更日志表（谁/何时/原价→新价/来源单据）
CREATE TABLE IF NOT EXISTS mk_customer_price_log (
    log_id        BIGINT         NOT NULL AUTO_INCREMENT  COMMENT '日志ID',
    price_id      BIGINT                                  COMMENT '价格ID',
    customer_id   BIGINT         NOT NULL                 COMMENT '客户ID',
    material_id   BIGINT         NOT NULL                 COMMENT '物料ID',
    old_price     DECIMAL(14,2)                           COMMENT '变更前价格',
    new_price     DECIMAL(14,2)  NOT NULL                 COMMENT '变更后价格',
    change_type   VARCHAR(20)    DEFAULT 'manual'         COMMENT '变更类型（manual手工维护 order_writeback单据回写）',
    order_no      VARCHAR(32)                             COMMENT '来源单据编号（回写时记录）',
    create_by     VARCHAR(64)    DEFAULT ''               COMMENT '操作人',
    create_time   DATETIME                                COMMENT '操作时间',
    PRIMARY KEY (log_id),
    KEY idx_price_log_cust (customer_id, material_id),
    KEY idx_price_log_time (create_time)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='客户商品价格变更日志';

-- 7. 初始化分类树根节点（幂等）
INSERT INTO wms_goods_category (parent_id, category_name, order_num, status, create_by, create_time, remark)
SELECT 0, '全部商品', 0, '0', 'admin', NOW(), '商品分类根节点'
WHERE NOT EXISTS (SELECT 1 FROM wms_goods_category WHERE parent_id = 0 AND category_name = '全部商品' AND del_flag = '0');

INSERT INTO mk_customer_category (parent_id, category_name, order_num, status, create_by, create_time, remark)
SELECT 0, '全部客户', 0, '0', 'admin', NOW(), '客户分类根节点'
WHERE NOT EXISTS (SELECT 1 FROM mk_customer_category WHERE parent_id = 0 AND category_name = '全部客户' AND del_flag = '0');

SELECT '阶段1基础数据升级完成' AS result;
