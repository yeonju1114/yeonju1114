# Role: Economy check (economy_design.md 2, 6): typical party + escort power per act vs mission threat, success chances
# Usage: python3 tools/sim_economy.py [root] [--check]   (--check: exit 1 when an act boss is outside 55-85%)
# Author: YeonJu / Version : 1.0
import json
import sys
from pathlib import Path

GRADE_POWER = [10.0, 20.0, 40.0, 80.0, 160.0]
ROLE_MATCH = 1.5
PARTY = 4
# act: (average grade, level, gear bonus) at the END of the act (economy_design.md 2-1, NEEDS CONFIRMATION by play data)
TYPICAL = {1: (1.5, 5, 0.0), 2: (2.5, 15, 0.15), 3: (3.0, 25, 0.30), 4: (3.5, 35, 0.45), 5: (4.0, 42, 0.60), 6: (4.5, 50, 0.80)}
SLOTS_BY_TIER = [0, 1, 1, 2, 2, 3, 3, 4]
SHIP_TIER_AT_ACT_END = {1: 2, 2: 4, 3: 5, 4: 6, 5: 7, 6: 8}
BOSS_RANGE = (0.55, 0.85)


def crew_power(grade: float, level: int, gear: float) -> float:
    lo = int(grade)
    hi = min(5, lo + 1)
    w = grade - lo
    base = (1 - w) * GRADE_POWER[lo - 1] + w * GRADE_POWER[hi - 1]
    return base * (1 + 0.02 * (level - 1)) * ROLE_MATCH * (1 + gear)


def chance(power: float, threat: float) -> float:
    return max(0.05, min(0.95, 0.25 + 0.5 * power / threat))


def main() -> int:
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    root = Path(args[0]) if args else Path(__file__).resolve().parent.parent
    missions = json.loads((root / "data" / "mission.json").read_text(encoding="utf-8"))["missions"]
    escorts = json.loads((root / "data" / "escort.json").read_text(encoding="utf-8"))["escorts"]
    bad = []
    print("act | party | escorts | boss threat | boss chance | request chances")
    for act in range(1, 7):
        g, lv, gear = TYPICAL[act]
        party = PARTY * crew_power(g, lv, gear)
        best = max([e["power"] for e in escorts if e["chapter"] <= act] or [0])
        slots = SLOTS_BY_TIER[SHIP_TIER_AT_ACT_END[act] - 1]
        esc = best * slots
        boss = [m for m in missions if m["chapter"] == act and m["type"] == "boss"]
        reqs = [m for m in missions if m["chapter"] == act and m["type"] != "boss" and m.get("system")]
        line = "-"
        if boss:
            b = boss[0]
            p = party + (esc if b.get("fleet") else 0)
            c = chance(p, b["difficulty"])
            line = "%6d | %4.0f%%" % (b["difficulty"], c * 100)
            if act >= 3 and not (BOSS_RANGE[0] <= c <= BOSS_RANGE[1]):
                bad.append("act %d boss chance %.0f%%" % (act, c * 100))
        rc = [chance(party, m["difficulty"]) for m in reqs]
        rtxt = "%.0f-%.0f%%" % (min(rc) * 100, max(rc) * 100) if rc else "-"
        print("%3d | %5.0f | %7.0f | %s | %s" % (act, party, esc, line, rtxt))
    for b in bad:
        print("OUT OF RANGE: " + b)
    if "--check" in sys.argv and bad:
        print("ECONOMY CHECK FAILED")
        return 1
    print("ECONOMY CHECK OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
