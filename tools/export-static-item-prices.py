#!/usr/bin/env python3
"""从 world 库导出 TTRL 本地物品售价表。"""

from __future__ import annotations

import argparse
import re
from pathlib import Path

import pymysql


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--config",
        type=Path,
        default=Path("run/config/mangosd.conf"),
        help="mangosd 配置文件",
    )
    parser.add_argument(
        "--output",
        type=Path,
        default=Path("TitanUI/Data/Titan_StaticItemPrices.lua"),
        help="输出 Lua 文件",
    )
    parser.add_argument(
        "--version",
        type=int,
        default=2026073002,
        help="静态数据版本号",
    )
    return parser.parse_args()


def read_world_database_config(path: Path) -> tuple[str, int, str, str, str]:
    text = path.read_text(encoding="utf-8")
    match = re.search(r'^\s*WorldDatabase\.Info\s*=\s*"([^"]+)"', text, re.M)
    if not match:
        raise RuntimeError(f"配置中未找到 WorldDatabase.Info: {path}")

    host, port, user, password, database = match.group(1).split(";")
    return host, int(port), user, password, database


def fetch_prices(config: tuple[str, int, str, str, str]) -> list[tuple[int, int]]:
    host, port, user, password, database = config
    query = """
        SELECT item.entry, COALESCE(item.sell_price, 0) AS sell_price
        FROM item_template item
        INNER JOIN (
            SELECT entry, MAX(patch) AS patch
            FROM item_template
            GROUP BY entry
        ) latest
            ON latest.entry = item.entry
           AND latest.patch = item.patch
        ORDER BY item.entry
    """

    connection = pymysql.connect(
        host=host,
        port=port,
        user=user,
        password=password,
        database=database,
        charset="utf8mb4",
        cursorclass=pymysql.cursors.Cursor,
    )
    try:
        with connection.cursor() as cursor:
            cursor.execute(query)
            return [(int(entry), int(price or 0)) for entry, price in cursor.fetchall()]
    finally:
        connection.close()


def write_lua(path: Path, version: int, rows: list[tuple[int, int]]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)

    lines = [
        "-- 由 TitanUI/tools/export-static-item-prices.py 生成。",
        "-- 只保存售价，避免 Vendor Values 基础显示依赖运行期 RPC。",
        "TTRL_STATIC_ITEM_PRICES = {",
        f"    version = {version},",
        "    prices = {",
    ]
    for entry, price in rows:
        lines.append(f"        [{entry}] = {price},")
    lines.extend(
        [
            "    },",
            "}",
            "",
        ]
    )
    path.write_text("\n".join(lines), encoding="utf-8")


def main() -> int:
    args = parse_args()
    config = read_world_database_config(args.config)
    rows = fetch_prices(config)
    write_lua(args.output, args.version, rows)
    print(f"已导出 {len(rows)} 条物品售价: {args.output}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
