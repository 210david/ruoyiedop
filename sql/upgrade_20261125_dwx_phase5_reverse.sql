-- ============================================================
-- 滇味鲜系统改造 - 阶段5：单据冲红机制
--   mk_bill_reverse 冲红记录表（原单与冲红单双向关联）
-- 幂等。
-- ============================================================

CREATE TABLE IF NOT EXISTS mk_bill_reverse (
    reverse_id     BIGINT         NOT NULL AUTO_INCREMENT  COMMENT '冲红ID',
    reverse_no     VARCHAR(32)    NOT NULL                 COMMENT '冲红单号（R-）',
    biz_type       VARCHAR(20)    NOT NULL                 COMMENT '业务类型（sale_billing销货 sale_return退货 sale_exchange换货 purchase_billing进货）',
    orig_no        VARCHAR(32)    NOT NULL                 COMMENT '原单号',
    reverse_amount DECIMAL(14,2)  NOT NULL DEFAULT 0       COMMENT '冲红金额（正数记录，业务上取负）',
    reverse_reason VARCHAR(500)   NOT NULL                 COMMENT '冲红原因（必填）',
    status         CHAR(1)        DEFAULT '1'              COMMENT '状态（1已冲红）',
    create_by      VARCHAR(64)    DEFAULT ''               COMMENT '操作人',
    create_time    DATETIME                                COMMENT '冲红时间',
    PRIMARY KEY (reverse_id),
    UNIQUE KEY uk_bill_reverse_no (reverse_no),
    KEY idx_reverse_orig (biz_type, orig_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='单据冲红记录（负数反向单）';

SELECT '阶段5冲红表结构完成' AS result;

-- 冲红菜单权限（管理员/主管角色使用；按钮权限，无页面）
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907150, '单据冲红', 4000, 43, '', '', '', '', 1, 0, 'F', '0', '0', 'mk:billReverse:do', '#', 'admin', sysdate(), '单据冲红按钮权限（原单保留+镜像负数单+库存往来对冲）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907150);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, m.menu_id FROM sys_menu m
WHERE m.menu_id = 907150
AND NOT EXISTS (SELECT 1 FROM sys_role_menu r WHERE r.role_id = 1 AND r.menu_id = m.menu_id);

-- 打印中心菜单（营销管理下）
INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)
SELECT 907161, '单据打印中心', 4000, 45, 'billPrint', 'mk/billPrint/index', '', 'MkBillPrint', 1, 0, 'C', '0', '0', 'mk:order:list', 'documentation', 'admin', sysdate(), '销货清单/退货/换货/进货单打印（XS-/XT-/XSH-/JH-）'
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = 907161);
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, m.menu_id FROM sys_menu m
WHERE m.menu_id = 907161
AND NOT EXISTS (SELECT 1 FROM sys_role_menu r WHERE r.role_id = 1 AND r.menu_id = m.menu_id);
