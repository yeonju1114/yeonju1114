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
    ("colony.json", "colony.schema.json", "colonies"),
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


def main() -> int:
    root = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent
    errors = []
    for data_name, schema_name, key in TARGETS:
        errors += check_schema(root, data_name, schema_name)
        errors += check_unique_ids(root, data_name, key)
    errors += check_crew_rules(root)
    if errors:
        print("DATA CHECK FAILED")
        for e in errors:
            print("  - " + e)
        return 1
    print("DATA CHECK OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
