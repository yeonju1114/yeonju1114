#!/usr/bin/env python3
# Role: Validate data/*.json against schemas plus cross-field rules, and locale/strings.csv keys
# Usage: python3 tools/validate_data.py [project_root]   (requires: pip install jsonschema)
# Author: YeonJu / Version : 1.0
import csv
import json
import re
import sys
from pathlib import Path

from jsonschema import Draft202012Validator

GRADE_EFFICIENCY = {1: 0.05, 2: 0.10, 3: 0.20, 4: 0.40, 5: 0.80}
TARGETS = [
    ("crew.json", "crew.schema.json", "crew"),
    ("ship_class.json", "ship_class.schema.json", "ship_classes"),
    ("module.json", "module.schema.json", "modules"),
    ("decoration.json", "decoration.schema.json", "decorations"),
    ("mission.json", "mission.schema.json", "missions"),
    ("item.json", "item.schema.json", "items"),
    ("ship_part.json", "ship_part.schema.json", "parts"),
    ("npc_ship.json", "npc_ship.schema.json", "ships"),
]


def load(path: Path):
    with path.open(encoding="utf-8") as fh:
        return json.load(fh)


def check_schema(root: Path, data_name: str, schema_name: str) -> list:
    data = load(root / "data" / data_name)
    schema = load(root / "data" / "schema" / schema_name)
    validator = Draft202012Validator(schema)
    errors = []
    for err in sorted(validator.iter_errors(data), key=lambda e: list(e.path)):
        loc = "/".join(str(p) for p in err.path) or "(root)"
        errors.append(f"{data_name}: {loc}: {err.message}")
    return errors


def check_unique_ids(root: Path, data_name: str, key: str) -> list:
    data = load(root / "data" / data_name)
    seen = set()
    errors = []
    for item in data.get(key, []):
        item_id = item.get("id")
        if item_id in seen:
            errors.append(f"{data_name}: duplicate id {item_id}")
        seen.add(item_id)
    return errors


def check_crew_rules(root: Path) -> list:
    errors = []
    for c in load(root / "data" / "crew.json").get("crew", []):
        expected = GRADE_EFFICIENCY.get(c.get("grade"))
        if expected is not None and abs(c.get("base_efficiency", -1) - expected) > 1e-9:
            errors.append(f"crew.json: {c['id']} base_efficiency must be {expected} for grade {c['grade']}")
        if c.get("race") != c.get("portrait_parts", {}).get("base"):
            errors.append(f"crew.json: {c['id']} portrait_parts.base must equal race")
        slots = {1: 0, 2: 1, 3: 1, 4: 2, 5: 3}.get(c.get("grade"), 0)
        if len(c.get("traits", [])) > slots:
            errors.append(f"crew.json: {c['id']} has more traits than grade {c['grade']} allows ({slots})")
        id_race = c["id"].split("_")[1] if "_" in c["id"] else ""
        if id_race != c.get("race"):
            errors.append(f"crew.json: {c['id']} id race part must equal race")
    return errors


def check_ship_class_rules(root: Path) -> list:
    errors = []
    classes = load(root / "data" / "ship_class.json").get("ship_classes", [])
    tiers = [c["tier"] for c in classes]
    if len(set(tiers)) != len(tiers):
        errors.append("ship_class.json: duplicate tier")
    chapters = {c["chapter"] for c in classes}
    if chapters != set(range(1, len(chapters) + 1)):
        errors.append("ship_class.json: every chapter from 1 needs at least one ship class")
    ordered = sorted(classes, key=lambda c: c["tier"])
    prev = (0, 0, 0)
    for c in ordered:
        if c["chapter"] < prev[2]:
            errors.append(f"ship_class.json: {c['id']} chapter must not drop as tier increases")
        if c["grid_cols"] < prev[0] or c["grid_rows"] < prev[1]:
            errors.append(f"ship_class.json: {c['id']} frame must not shrink as tier increases")
        prev = (c["grid_cols"], c["grid_rows"], c["chapter"])
        start = c.get("start_hull")
        if start and (start["cols"] > c["grid_cols"] or start["rows"] > c["grid_rows"]):
            errors.append(f"ship_class.json: {c['id']} start_hull must fit inside the grid")
    if ordered and ordered[0].get("buy_price"):
        errors.append("ship_class.json: the first ship is not sold")
    for c in ordered[1:]:
        if not c.get("buy_price"):
            errors.append(f"ship_class.json: {c['id']} needs buy_price (shipyard)")
    return errors


def check_item_rules(root: Path) -> list:
    errors = []
    items = load(root / "data" / "item.json").get("items", [])
    materials = {i["id"] for i in items if i["kind"] == "material"}
    for i in items:
        if i["kind"] == "equipment":
            if "slot" not in i or "craft" not in i:
                errors.append(f"item.json: {i['id']} equipment needs slot and craft")
                continue
            if i.get("power", 0) <= 0 and i.get("work", 0) <= 0:
                errors.append(f"item.json: {i['id']} equipment needs power or work > 0")
            for m in i["craft"]["materials"]:
                if m not in materials:
                    errors.append(f"item.json: {i['id']} craft uses unknown material {m}")
        elif "slot" in i or "craft" in i or "power" in i or "work" in i:
            errors.append(f"item.json: {i['id']} material must not have slot, craft, power or work")
    for p in load(root / "data" / "ship_part.json").get("parts", []):
        for k in p["cost"]:
            if k != "credit" and k not in materials:
                errors.append(f"ship_part.json: {p['id']} cost uses unknown material {k}")
    return errors


def check_module_rules(root: Path) -> list:
    errors = []
    max_cells = {c["chapter"]: c["grid_cols"] * c["grid_rows"] for c in
                 load(root / "data" / "ship_class.json").get("ship_classes", [])}
    for m in load(root / "data" / "module.json").get("modules", []):
        if m["category"] == "production":
            if m["main_resource"] is None or m["main_role"] is None:
                errors.append(f"module.json: {m['id']} production module needs main_resource and main_role")
            if m["base_per_sec"] <= 0:
                errors.append(f"module.json: {m['id']} production module needs base_per_sec > 0")
            if min(m["slots_by_level"]) < 2:
                errors.append(f"module.json: {m['id']} production module needs at least 2 crew slots")
        else:
            if m["main_resource"] is not None or m["base_per_sec"] != 0:
                errors.append(f"module.json: {m['id']} non-production module must have no resource and base_per_sec 0")
        area = m["size"]["w"] * m["size"]["h"]
        first_chapter_cells = max_cells.get(m["unlock_chapter"])
        if first_chapter_cells is not None and area > first_chapter_cells:
            errors.append(f"module.json: {m['id']} does not fit the ship at unlock_chapter {m['unlock_chapter']}")
    return errors


LOCALE_FILE = Path("locale") / "strings.csv"
LOCALE_COLUMNS = ["keys", "ko", "en"]
UI_KEY_PATTERN = re.compile(r'"(ui\.[a-z_.]+)"')
OPTIONAL_KEY_DATA = [("crew.json", "crew"), ("decoration.json", "decorations"), ("ship_class.json", "ship_classes")]


def check_locale(root: Path) -> tuple:
    """Returns (errors, notes). Required: module name_keys, room resources, ui.* strings used in scripts."""
    path = root / LOCALE_FILE
    if not path.exists():
        return [f"{LOCALE_FILE}: missing"], []
    raw = path.read_bytes()
    if raw.startswith(b"\xef\xbb\xbf"):
        return [f"{LOCALE_FILE}: must be UTF-8 without BOM"], []
    rows = list(csv.reader(raw.decode("utf-8").splitlines()))
    errors = []
    header = rows[0] if rows else []
    if header[:3] != LOCALE_COLUMNS:
        return [f"{LOCALE_FILE}: header must start with {','.join(LOCALE_COLUMNS)}"], []
    ko_col = header.index("ko")
    strings = {}
    for line_no, row in enumerate(rows[1:], start=2):
        if not row or not row[0]:
            continue
        if row[0] in strings:
            errors.append(f"{LOCALE_FILE}:{line_no}: duplicate key {row[0]}")
        ko = row[ko_col] if len(row) > ko_col else ""
        if not ko.strip():
            errors.append(f"{LOCALE_FILE}:{line_no}: empty ko for {row[0]}")
        strings[row[0]] = ko
    required = set()
    for m in load(root / "data" / "module.json").get("modules", []):
        required.add(m["name_key"])
        if m.get("main_resource"):
            required.add("res." + m["main_resource"])
        for res_id in m.get("build_cost", {}):
            required.add("res." + res_id)
    for data_name, _schema, key in TARGETS:  # beta: every data name_key has text (no optional ones left)
        for item in load(root / "data" / data_name).get(key, []):
            required.add(item["name_key"])
    for script in (root / "scripts").rglob("*.gd"):
        required.update(UI_KEY_PATTERN.findall(script.read_text(encoding="utf-8")))
    for key in sorted(required - set(strings)):
        errors.append(f"{LOCALE_FILE}: missing key {key}")
    missing_optional = 0
    for data_name, key in OPTIONAL_KEY_DATA:
        for item in load(root / "data" / data_name).get(key, []):
            if item.get("name_key") and item["name_key"] not in strings:
                missing_optional += 1
    notes = [f"{missing_optional} crew/decoration/ship class name_keys not translated yet"] if missing_optional else []
    return errors, notes


def check_npc_rules(root: Path) -> list:
    """Every mission npc_ship names a ship in npc_ship.json (ship_design.md 10)."""
    ships = {e["id"] for e in load(root / "data" / "npc_ship.json").get("ships", [])}
    errors = []
    for m in load(root / "data" / "mission.json").get("missions", []):
        if m.get("npc_ship") and m["npc_ship"] not in ships:
            errors.append(f"mission.json: {m['id']} npc_ship {m['npc_ship']} not in npc_ship.json")
    return errors


def main() -> int:
    root = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent
    errors = []
    for data_name, schema_name, key in TARGETS:
        errors += check_schema(root, data_name, schema_name)
        errors += check_unique_ids(root, data_name, key)
    errors += check_crew_rules(root)
    errors += check_ship_class_rules(root)
    errors += check_module_rules(root)
    errors += check_item_rules(root)
    errors += check_npc_rules(root)
    locale_errors, notes = check_locale(root)
    errors += locale_errors
    for n in notes:
        print("NOTE: " + n)
    if errors:
        print("DATA CHECK FAILED")
        for e in errors:
            print("  - " + e)
        return 1
    print("DATA CHECK OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
