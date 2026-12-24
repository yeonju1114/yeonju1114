#!/usr/bin/env python3
# Role: Validate data/*.json against schemas plus cross-field rules
# Usage: python3 tools/validate_data.py [project_root]   (requires: pip install jsonschema)
# Author: YeonJu / Version : 1.0
import json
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
    chapters = [c["chapter"] for c in classes]
    if len(set(chapters)) != len(chapters):
        errors.append("ship_class.json: duplicate chapter")
    ordered = sorted(classes, key=lambda c: c["chapter"])
    prev_area = 0
    for c in ordered:
        area = c["grid_cols"] * c["grid_rows"]
        if area < prev_area:
            errors.append(f"ship_class.json: {c['id']} grid area must not shrink as chapter increases")
        prev_area = area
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


def check_text_keys(root: Path) -> list:
    """Every name_key in data/*.json must have Korean text in data/i18n/ko.json."""
    errors = []
    text_path = root / "data" / "i18n" / "ko.json"
    if not text_path.exists():
        return ["data/i18n/ko.json: missing"]
    text = load(text_path)
    for data_name, _schema, key in TARGETS:
        for entry in load(root / "data" / data_name)[key]:
            if entry["name_key"] not in text:
                errors.append(f"ko.json: no text for {entry['name_key']} ({data_name})")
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
    errors += check_text_keys(root)
    if errors:
        print("DATA CHECK FAILED")
        for e in errors:
            print("  - " + e)
        return 1
    print("DATA CHECK OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
