#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Generate [94] schema catch-up segment from dev DB information_schema + mysqldump tables."""
import io, re, subprocess, sys

MYSQL = r"C:/Program Files/MySQL/MySQL Server 8.0/bin/mysql.exe"
DUMP = r"C:/Program Files/MySQL/MySQL Server 8.0/bin/mysqldump.exe"
PWD = "ZBrj@2026"
DEV = "ruoyi_yhny"

NEW_TABLES = ["mk_bill_reverse","mk_customer_price","mk_customer_price_log","mk_price_role_auth",
    "mk_sale_exchange","mk_sale_exchange_approve_log","mk_sale_exchange_item","mk_sale_return",
    "mk_sale_return_item","mk_supplier_ap","pms_payment_plan","pms_payment_record","sys_approval_switch"]

def q(sql):
    r = subprocess.run([MYSQL, "-uroot", "-p"+PWD, "-N", "--default-character-set=utf8mb4", "-e", sql],
                       capture_output=True, text=True)
    if r.returncode != 0:
        sys.exit("query failed: " + r.stderr[:500])
    return [l.split("\t") for l in r.stdout.strip().split("\n") if l]

# ---- 1) missing columns (excluding those inside NEW_TABLES) ----
rows = q(f"""
SELECT c1.table_name, c1.column_name, c1.column_type, c1.is_nullable, c1.column_default, c1.column_comment, c1.extra
FROM information_schema.columns c1
WHERE c1.table_schema='{DEV}'
  AND NOT EXISTS (SELECT 1 FROM information_schema.columns c2
    WHERE c2.table_schema='edop_yhny_pkg' AND c2.table_name=c1.table_name AND c2.column_name=c1.column_name)
ORDER BY c1.table_name, c1.ordinal_position;""")

alter_lines = []
for row in rows:
    row = (list(row) + [None]*7)[:7]
    t, c, ctype, nullable, dflt, comment, extra = row
    if t in NEW_TABLES:
        continue
    parts = ["ADD COLUMN `%s` %s" % (c, ctype)]
    if dflt is not None and dflt != "NULL":
        parts.append("DEFAULT '%s'" % dflt if not dflt.isdigit() else "DEFAULT %s" % dflt)
    elif nullable == "YES" and "auto_increment" not in (extra or ""):
        parts.append("DEFAULT NULL")
    if comment:
        parts.append("COMMENT '%s'" % comment.replace("'", "''"))
    alter_lines.append((t, c, " ".join(parts)))

# ---- 2) new tables ----
r = subprocess.run([DUMP, "-uroot", "-p"+PWD, "--default-character-set=utf8mb4",
    "--no-data", "--no-tablespaces", "--skip-triggers", DEV] + NEW_TABLES,
    capture_output=True, text=True)
dump = r.stdout
tables_sql = []
for m in re.finditer(r"CREATE TABLE `(\w+)` \((.*?)\)\s*ENGINE=(.*?);", dump, re.S):
    name, body, tail = m.group(1), m.group(2), m.group(3)
    tail = re.sub(r"AUTO_INCREMENT=\d+\s*", "", tail)
    tables_sql.append("CREATE TABLE IF NOT EXISTS `%s` (\n%s\n) ENGINE=%s;" % (name, body, tail))

assert len(tables_sql) == len(NEW_TABLES), "got %d create stmts" % len(tables_sql)

from collections import OrderedDict
by_table = OrderedDict()
for t, c, ddl in alter_lines:
    by_table.setdefault(t, []).append((c, ddl))

out = io.StringIO()
out.write("""
-- =====================================================================
-- [94] 表结构补齐（对齐开发库 ruoyi_yhny，幂等）
-- 背景：R3 只合并了 11-24 之后的增量段，遗漏了此前 dwx 同步带来的
--       表结构变更（销售换货/销货退货/客户商品价格/单据冲红/付款计划/
--       审批开关等 13 张新表与约 24 个新列），新 jar 启动后相关功能
--       保存即报 Unknown column。
-- 来源：开发库 information_schema / mysqldump 程序化生成，非手工转录
-- 说明：13 张新表在开发库均为空表，无需数据迁移；仅补结构不改既有数据
-- =====================================================================
""")
for ddl in tables_sql:
    out.write(ddl + "\n\n")

for t, items in by_table.items():
    for c, ddl in items:
        esc = ddl.replace("'", "''")
        out.write(
            "SET @col_exists := (SELECT COUNT(*) FROM information_schema.COLUMNS\n"
            "  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = '%s' AND COLUMN_NAME = '%s');\n" % (t, c) +
            "SET @sql := IF(@col_exists = 0,\n  'ALTER TABLE `%s` %s',\n  'DO 0');\n" % (t, esc) +
            "PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;\n\n")

with io.open(sys.argv[1], "w", encoding="utf-8", newline="\n") as f:
    f.write(out.getvalue())
print("// %d tables, %d column alters -> %s" % (len(tables_sql), len(alter_lines), sys.argv[1]), file=sys.stderr)
