#!/usr/bin/env python3
"""从 DBC 导出 TTRL 调试 ID 索引。"""

from __future__ import annotations

import argparse
import struct
from pathlib import Path


SPELL_NAME_FIELD = 124
SPELL_RANK_FIELD = 133
SKILL_NAME_FIELD = 7
SKILL_LINE_ABILITY_SPELL_FIELD = 2


class DbcFile:
    def __init__(self, path: Path) -> None:
        self.path = path
        self.data = path.read_bytes()
        magic, record_count, field_count, record_size, string_size = struct.unpack_from("<4s4I", self.data, 0)
        if magic != b"WDBC":
            raise RuntimeError(f"{path} 不是 WDBC 文件")
        if record_size != field_count * 4:
            raise RuntimeError(f"{path} 不是纯 4 字节字段 DBC: fields={field_count}, record_size={record_size}")

        self.record_count = record_count
        self.field_count = field_count
        self.record_size = record_size
        self.records_offset = 20
        self.strings_offset = self.records_offset + self.record_count * self.record_size
        self.strings = self.data[self.strings_offset:self.strings_offset + string_size]
        self.records = [
            list(struct.unpack_from("<" + "I" * self.field_count, self.data, self.records_offset + i * self.record_size))
            for i in range(self.record_count)
        ]

    def string_at(self, offset: int) -> str:
        if offset <= 0 or offset >= len(self.strings):
            return ""
        end = self.strings.find(b"\0", offset)
        if end < 0:
            return ""
        return self.strings[offset:end].decode("utf-8", "replace")


def lua_quote(value: str) -> str:
    escaped = (
        value.replace("\\", "\\\\")
        .replace('"', '\\"')
        .replace("\n", "\\n")
        .replace("\r", "\\r")
        .replace("\t", "\\t")
    )
    return f'"{escaped}"'


def spell_key(name: str, rank: str) -> str:
    return f"{name}\t{rank or ''}"


def load_spellbook_spell_ids(path: Path) -> set[int]:
    dbc = DbcFile(path)
    ids: set[int] = set()
    for record in dbc.records:
        if len(record) > SKILL_LINE_ABILITY_SPELL_FIELD:
            spell_id = int(record[SKILL_LINE_ABILITY_SPELL_FIELD])
            if spell_id > 0:
                ids.add(spell_id)
    return ids


def build_spell_index(spell_path: Path, ability_path: Path) -> dict[str, int]:
    spell_dbc = DbcFile(spell_path)
    if spell_dbc.field_count != 173:
        raise RuntimeError(f"{spell_path} 字段数量不是 Spell.dbc 预期的 173: {spell_dbc.field_count}")

    spellbook_ids = load_spellbook_spell_ids(ability_path)
    by_key: dict[str, int] = {}

    def add_record(record: list[int], overwrite: bool) -> None:
        name = spell_dbc.string_at(record[SPELL_NAME_FIELD])
        if not name:
            return
        rank = spell_dbc.string_at(record[SPELL_RANK_FIELD])
        key = spell_key(name, rank)
        spell_id = int(record[0])
        if overwrite or key not in by_key:
            by_key[key] = spell_id

    for record in spell_dbc.records:
        add_record(record, False)

    for record in spell_dbc.records:
        if int(record[0]) in spellbook_ids:
            add_record(record, True)

    return by_key


def build_skill_index(skill_path: Path) -> dict[str, int]:
    skill_dbc = DbcFile(skill_path)
    by_name: dict[str, int] = {}
    for record in skill_dbc.records:
        name = skill_dbc.string_at(record[SKILL_NAME_FIELD])
        skill_id = int(record[0])
        if name and name not in by_name:
            by_name[name] = skill_id
    return by_name


def write_lua(path: Path, version: int, spells: dict[str, int], skills: dict[str, int]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    lines = [
        "-- 由 TitanUI/tools/export-debug-id-data.py 生成。",
        "-- 用于调试 tooltip 显示物品、法术和技能线 ID。",
        "TTRL_STATIC_DEBUG_IDS = {",
        f"    version = {version},",
        "    spellsByNameRank = {",
    ]
    for key in sorted(spells):
        lines.append(f"        [{lua_quote(key)}] = {spells[key]},")
    lines.extend(
        [
            "    },",
            "    skillsByName = {",
        ]
    )
    for key in sorted(skills):
        lines.append(f"        [{lua_quote(key)}] = {skills[key]},")
    lines.extend(["    },", "}", ""])
    path.write_text("\n".join(lines), encoding="utf-8")


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--dbc-root", type=Path, default=Path("run/data/5875/dbc"), help="DBC 目录")
    parser.add_argument(
        "--output",
        type=Path,
        default=Path("TitanUI/Data/Titan_StaticDebugIDs.lua"),
        help="输出 Lua 文件",
    )
    parser.add_argument("--version", type=int, default=2026073001, help="静态调试数据版本号")
    return parser.parse_args()


def main() -> int:
    args = parse_args()
    spell_path = args.dbc_root / "Spell.dbc"
    ability_path = args.dbc_root / "SkillLineAbility.dbc"
    skill_path = args.dbc_root / "SkillLine.dbc"
    spells = build_spell_index(spell_path, ability_path)
    skills = build_skill_index(skill_path)
    write_lua(args.output, args.version, spells, skills)
    print(f"已导出 {len(spells)} 条法术索引、{len(skills)} 条技能线索引: {args.output}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
