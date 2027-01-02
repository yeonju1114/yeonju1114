#!/usr/bin/env python3
# Role: Fill crew.json look_slots (hair, face mark, prop) for gacha crew from the v3.9-b tables; same input -> same output
# Usage: python3 tools/gen_crew_looks.py [project_root] [--check]   (--check: fail if crew.json would change)
# Author: YeonJu / Version : 1.0
import json
import re
import sys
import zlib
from pathlib import Path

# parts_props_design.md 2: lead hair, marks and props are never given to gacha crew
HAIR = {  # style -> races that can wear it
    "short": ["human", "cyborg", "demon"], "bob": ["human"], "tied": ["human", "demon"], "long": ["human", "demon"],
    "crop_tail": ["cyborg"], "spiky": ["human", "cyborg"], "slick": ["demon"], "braid": ["human", "demon"],
    "antenna": ["android"], "ear_fins": ["android", "xeno"], "crest": ["xeno"], "halo": ["ether"],
}
MARKS = {  # mark -> (races or None for all, min grade)
    "spots": (None, 1), "cheek_line": (None, 1), "square_glasses": (["human", "cyborg", "demon", "xeno"], 1),
    "eyepatch": (["human", "cyborg", "demon"], 4), "goggles": (None, 1), "nose_bandage": (["human", "cyborg", "demon", "xeno"], 1),
    "chin_scar": (None, 1), "mole": (["human", "cyborg", "demon", "xeno"], 1), "lens_glow": (["android", "cyborg"], 1),
    "glow_lines": (["ether", "xeno"], 4),
}
ROLE_PROPS = {"mining": ["pickaxe", "ore_sack"], "refining": ["flask", "tongs"], "trade": ["coin_pouch", "ledger"],
              "combat": ["baton", "shield_badge"], "explore": ["compass", "spyglass"], "repair": ["oil_can", "toolbox"]}
COMMON_PROPS = [("thermos", 1), ("lunchbox", 1), ("music_box", 4)]


def pick(crew: dict, last: dict) -> dict:
    h = zlib.crc32(crew["id"].encode("utf-8"))
    race, grade, role = crew["race"], int(crew["grade"]), crew["role"]
    hairs = [k for k, races in HAIR.items() if race in races]
    marks = [k for k, (races, g) in MARKS.items() if (races is None or race in races) and grade >= g]
    common = [k for k, g in COMMON_PROPS if grade >= g]
    props = ROLE_PROPS.get(role, []) if (h >> 16) % 10 < 7 else common
    props = props or common
    out = {"hair": hairs[h % len(hairs)], "mark": marks[(h >> 8) % len(marks)], "prop": props[(h >> 20) % len(props)]}
    for slot, pool in (("hair", hairs), ("mark", marks), ("prop", props)):  # next one when the previous crew of the race has it
        if last.get(race, {}).get(slot) == out[slot] and len(pool) > 1:
            out[slot] = pool[(pool.index(out[slot]) + 1) % len(pool)]
    last[race] = out
    return out


def fmt(v) -> str:
    """crew.json row style: { "k": v, ... } with spaces inside braces."""
    if isinstance(v, dict):
        return "{ " + ", ".join(f"{json.dumps(k)}: {fmt(x)}" for k, x in v.items()) + " }" if v else "{}"
    if isinstance(v, list):
        return "[" + ", ".join(fmt(x) for x in v) + "]"
    return json.dumps(v, ensure_ascii=False)


def main() -> int:
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    root = Path(args[0]) if args else Path(__file__).resolve().parent.parent
    path = root / "data" / "crew.json"
    text = path.read_text(encoding="utf-8")
    data = json.loads(text)
    last: dict = {}
    looks = {}
    for crew in data["crew"]:
        if not crew.get("identity"):
            looks[crew["id"]] = pick(crew, last)
    out = []
    for line in text.split("\n"):  # edit rows in place so number formatting (0.20) stays as written
        m = re.search(r'"id": "([^"]+)"', line)
        if m and line.lstrip().startswith("{"):
            line = re.sub(r', "look_slots": \{[^}]*\}', "", line)
            if m.group(1) in looks:
                tail = "," if line.rstrip().endswith(",") else ""
                body = line.rstrip().rstrip(",")
                line = body[:-2] + ', "look_slots": ' + fmt(looks[m.group(1)]) + " }" + tail
        out.append(line)
    new = "\n".join(out)
    if "--check" in sys.argv:
        if new != text:
            print("CREW LOOKS OUT OF DATE: run python3 tools/gen_crew_looks.py")
            return 1
        print("CREW LOOKS OK")
        return 0
    path.write_text(new, encoding="utf-8")
    print(f"look_slots written for {len(looks)} crew")
    return 0


if __name__ == "__main__":
    sys.exit(main())
