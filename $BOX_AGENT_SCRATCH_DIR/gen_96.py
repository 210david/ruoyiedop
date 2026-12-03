#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Generate [96] config/basic-data catch-up: menus, dict data, sys_config, approval switch seeds."""
import io, re, subprocess, sys

MYSQL = r"C:/Program Files/MySQL/MySQL Server 8.0/bin/mysql.exe"
PWD = "ZBrj@2026"
DEV, TGT = "ruoyi_yhny", "edop_yhny_pkg"

def rows(sql):
    r = subprocess.run([MYSQL, "-uroot", "-p"+PWD, "-N", "--default-character-set=utf8mb4", "-e", sql],
                       capture_output=True, text=True)
    if r.returncode != 0:
        sys.exit("ERR: " + r.stderr[:400])
    return [l.split("\t") for l in r.stdout.rstrip("\n").split("\n") if l != ""]

def q(v):
    if v is None or v == "NULL":
        return "NULL"
    return "'" + v.replace("\\", "\\\\").replace("'", "''") + "'"

out = io.StringIO()
out.write("""
-- =====================================================================
-- [96] 配置类基础数据补齐（菜单/字典/系统参数/审批开关种子，幂等）
-- 背景：R4 建表后审批开关页仍为空，参数设置缺「库存政策-允许负库存」，
--       部分菜单与字典项在生产库缺失。全部按开发库(ruoyi_yhny)对齐。
-- 来源：开发库导出，程序化生成，非手工转录；全部 NOT EXISTS 保护
-- =====================================================================
""")

# ---------- 1) sys_approval_switch seeds ----------
CHECK = rows(f"""SELECT COUNT(*) FROM {TGT}.sys_approval_switch;""")[0][0]
if CHECK == "0":
    seeds = rows(f"""SELECT switch_key, switch_name, switch_group, audit_enabled, effect_desc, order_num, remark
                     FROM {DEV}.sys_approval_switch ORDER BY order_num;""")
    out.write("\n-- ---------- 1) 审批开关种子数据（代码 isEnabled 引用的 15 个 key） ----------\n")
    for sk, name, grp, enabled, desc, order, remark in [(r + [""]*7)[:7] for r in seeds]:
        out.write(
            "INSERT INTO sys_approval_switch (switch_key, switch_name, switch_group, audit_enabled, effect_desc, order_num, create_time, remark)\n"
            f"SELECT {q(sk)}, {q(name)}, {q(grp)}, {q(enabled)}, {q(desc)}, {order or '0'}, sysdate(), {q(remark)}\n"
            "FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_approval_switch WHERE switch_key = %s);\n\n" % q(sk))
else:
    out.write("\n-- ---------- 1) 审批开关已有数据，跳过种子插入 ----------\n")

# ---------- 2) sys_config ----------
cfgs = rows(f"""SELECT config_name, config_key, config_value, config_type, remark FROM {DEV}.sys_config c1
                WHERE NOT EXISTS (SELECT 1 FROM {TGT}.sys_config c2 WHERE c2.config_key=c1.config_key);""")
out.write("\n-- ---------- 2) 系统参数（缺失项，按 config_key 判重） ----------\n")
for name, key, val, ctype, remark in [(r + [""]*5)[:5] for r in cfgs]:
    out.write(
        "INSERT INTO sys_config (config_name, config_key, config_value, config_type, create_by, create_time, remark)\n"
        f"SELECT {q(name)}, {q(key)}, {q(val)}, {q(ctype)}, 'admin', sysdate(), {q(remark)}\n"
        "FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key = %s);\n\n" % q(key))

# ---------- 3) dict data ----------
dicts = rows(f"""SELECT v1.dict_sort, v1.dict_label, v1.dict_value, v1.dict_type, v1.css_class, v1.list_class,
                        v1.is_default, v1.status, v1.remark
                 FROM {DEV}.sys_dict_data v1
                 WHERE NOT EXISTS (SELECT 1 FROM {TGT}.sys_dict_data v2
                   WHERE v2.dict_type=v1.dict_type AND v2.dict_value=v1.dict_value);""")
out.write("\n-- ---------- 3) 字典项（缺失项，按 dict_type+dict_value 判重） ----------\n")
for srt, label, value, dtype, css, lcls, isdef, status, remark in [(r + [""]*9)[:9] for r in dicts]:
    out.write(
        "INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark)\n"
        f"SELECT {srt or '0'}, {q(label)}, {q(value)}, {q(dtype)}, {q(css)}, {q(lcls)}, {q(isdef) if isdef else chr(39)+'N'+chr(39)}, {q(status) if status else chr(39)+'0'+chr(39)}, 'admin', sysdate(), {q(remark)}\n"
        "FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data WHERE dict_type = %s AND dict_value = %s);\n\n" % (q(dtype), q(value)))

# ---------- 4) sys_menu ----------
menus = rows(f"""SELECT menu_id, menu_name, parent_id, order_num, path, component, query, route_name,
                        is_frame, is_cache, menu_type, visible, status, perms, icon, remark
                 FROM {DEV}.sys_menu m1
                 WHERE NOT EXISTS (SELECT 1 FROM {TGT}.sys_menu m2 WHERE m2.menu_id=m1.menu_id)
                 ORDER BY menu_id;""")
out.write("\n-- ---------- 4) 菜单（缺失 menu_id，父级不存在则跳过） ----------\n")
parent_ids = set()
for r in menus:
    parent_ids.add(r[2])
for row in menus:
    mid, name, pid, order, path, comp, query, rname, ifr, ic, mtype, vis, st, perms, icon, remark = (list(row) + [""]*16)[:16]
    cond = ""
    if pid not in ("0", ""):
        cond = f"\n  AND EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = {pid})"
    out.write(
        "INSERT INTO sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, remark)\n"
        f"SELECT {mid}, {q(name)}, {pid}, {order or '0'}, {q(path)}, {q(comp)}, {q(query)}, {q(rname)}, "
        f"{ifr or '1'}, {ic or '0'}, {q(mtype)}, {q(vis) if vis else chr(39)+'0'+chr(39)}, {q(st) if st else chr(39)+'0'+chr(39)}, {q(perms)}, {q(icon)}, 'admin', sysdate(), {q(remark)}\n"
        f"FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_id = {mid}){cond};\n\n")

# ---------- 5) role_menu grant for newly inserted menus ----------
out.write("""
-- ---------- 5) 新插菜单授权（授给拥有其父菜单的角色） ----------
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT DISTINCT r.role_id, m.menu_id
FROM sys_menu m
JOIN sys_role_menu r ON r.menu_id = m.parent_id
WHERE m.menu_id IN (%s)
  AND NOT EXISTS (SELECT 1 FROM sys_role_menu x WHERE x.role_id = r.role_id AND x.menu_id = m.menu_id);
""" % ", ".join(row[0] for row in menus))

# ---------- self checks ----------
out.write("""
-- =====================================================================
-- [97] R5 基础数据自检（只读，PASS/FAIL）
-- =====================================================================

-- 97-01 审批开关种子（代码引用的 15 个 key）
SELECT 'SEC96_APPROVAL_SWITCH_SEED' AS check_item,
       CASE WHEN COUNT(*) >= 15 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_approval_switch
WHERE switch_key IN ('mk_order_audit','mk_sale_exchange','mk_order_return','mk_contract_approve',
  'mk_contract_change','mk_lead_pool_claim','mk_rebate_offset','mk_content_audit',
  'pms_request_audit','pms_inquiry_audit','pms_contract_audit','pms_contract_change_audit',
  'pms_order_audit','pms_receive_audit','pms_return_audit','pms_invoice_audit');

-- 97-02 库存负库存全局参数
SELECT 'SEC96_STOCK_NEGATIVE_POLICY' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_config WHERE config_key = 'wms.stock.allowNegative';

-- 97-03 营销/采购审批开关菜单
SELECT 'SEC96_APPROVAL_SWITCH_MENUS' AS check_item,
       CASE WHEN COUNT(*) = 2 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_menu WHERE path = 'approvalSwitch' AND menu_type = 'C' AND perms LIKE '%:switch:list';

-- 97-04 缺失字典项已补齐
SELECT 'SEC96_DICT_DATA' AS check_item,
       CASE WHEN COUNT(*) = 5 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_dict_data
WHERE (dict_type='oa_driver_status' AND dict_value='3')
   OR (dict_type='oa_seal_status' AND dict_value='3')
   OR (dict_type='wms_change_type' AND dict_value IN ('return_out','exchange_void_in','exchange_void_out'));

-- 97-05 版本登记更新为 R5
SELECT 'SEC97_DB_VERSION_R5' AS check_item,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS check_result
FROM sys_db_version WHERE script_name = 'upgrade_20261201_all.sql' AND script_version = '20261201_YHNY_R5';
""")

with io.open(sys.argv[1], "w", encoding="utf-8", newline="\n") as f:
    f.write(out.getvalue())
print("// switch=%d config=%d dict=%d menu=%d" % (len(rows(f"SELECT COUNT(*) FROM {DEV}.sys_approval_switch")), len(cfgs), len(dicts), len(menus)), file=sys.stderr)
