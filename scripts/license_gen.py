#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
EDOP/YDDF 系统授权文件生成工具（厂商侧离线使用）

用法：
    python license_gen.py --customer "客户名称" --machine ABCD1234EFGH5678 \
        --max-users 50 --expire 2027-11-28 --output license.json

说明：
- 私钥与本工具同目录（license_private_key.pem），仅保存在厂商侧，禁止放入客户部署包。
- 客户在「系统授权」页面先复制机器标识码，申请时提供，生成时用 --machine 传入。
- 生成的 JSON 文件由客户在系统授权页面上传导入，验签通过即生效。
- 依赖：pip install cryptography
"""
import argparse
import base64
import datetime
import json
import os
import sys

from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import padding

KEY_FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "license_private_key.pem")


def load_private_key():
    if not os.path.exists(KEY_FILE):
        sys.exit(f"[ERROR] 私钥不存在: {KEY_FILE}（请妥善保管，勿外发）")
    with open(KEY_FILE, "rb") as f:
        return serialization.load_pem_private_key(f.read(), password=None)


def sign_payload(key, payload: str) -> str:
    signature = key.sign(
        payload.encode("utf-8"),
        padding.PKCS1v15(),
        hashes.SHA256(),
    )
    return base64.b64encode(signature).decode()


def build_license(customer, machine, max_users, expire, product="EDOP YDDF"):
    issued = datetime.date.today().isoformat()
    payload = f"{customer}|{product}|{machine}|{int(max_users)}|{issued}|{expire}"
    key = load_private_key()
    sign = sign_payload(key, payload)
    return {
        "customer": customer,
        "product": product,
        "machine": machine,
        "maxUsers": int(max_users),
        "issuedAt": issued,
        "expireAt": expire,
        "sign": sign,
    }


def main():
    parser = argparse.ArgumentParser(description="EDOP/YDDF 系统授权文件生成工具")
    parser.add_argument("--customer", required=True, help="客户名称")
    parser.add_argument("--machine", required=True, help="客户服务器机器标识码（16位）")
    parser.add_argument("--max-users", type=int, required=True, help="授权用户数")
    parser.add_argument("--expire", required=True, help="有效期至，格式 yyyy-MM-dd")
    parser.add_argument("--output", default="license.json", help="输出文件名，默认 license.json")
    args = parser.parse_args()

    try:
        datetime.date.fromisoformat(args.expire)
    except ValueError:
        sys.exit("[ERROR] --expire 日期格式应为 yyyy-MM-dd")

    license_data = build_license(args.customer, args.machine, args.max_users, args.expire)
    with open(args.output, "w", encoding="utf-8") as f:
        json.dump(license_data, f, ensure_ascii=False, indent=2)
    print(f"[OK] 授权文件已生成: {args.output}")
    print(f"     客户: {args.customer}")
    print(f"     机器码: {args.machine}")
    print(f"     用户数: {args.max_users}")
    print(f"     有效期至: {args.expire}")


if __name__ == "__main__":
    main()
