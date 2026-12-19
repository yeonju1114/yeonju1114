# Role: Card constraint checker for TASK-001 (demon crew data), used by tools/run_local_task.py
# Usage: check(new_items, all_items) -> list of violation messages (empty = OK)
# Author: YeonJu / Version : 1.0
from collections import Counter

WANT_GRADES = {1: 4, 2: 3, 3: 2, 4: 1}
OTHER_ROLES = ("mining", "explore", "repair")


def check(new, all_items):
    v = []
    if len(new) != 10:
        v.append(f"Add exactly 10 entries (you added {len(new)}).")
    g = Counter(e.get("grade") for e in new)
    if dict(g) != WANT_GRADES:
        v.append("Grade counts must be grade1=4, grade2=3, grade3=2, grade4=1 (yours: "
                 + ", ".join(f"grade{k}={g.get(k, 0)}" for k in sorted(set(g) | set(WANT_GRADES), key=str)) + ").")
    combat = sum(e.get("role") == "combat" for e in new)
    if combat != 6:
        v.append(f"Exactly 6 new entries must have role combat (yours: {combat}); "
                 "the other 4 use mining/explore/repair.")
    if any(e.get("role") not in ("combat",) + OTHER_ROLES for e in new):
        v.append("Roles must be combat, mining, explore or repair.")
    return v
