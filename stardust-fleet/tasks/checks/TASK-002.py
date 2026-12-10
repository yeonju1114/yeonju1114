# Role: Card constraint checker for TASK-002 (decoration data), used by tools/run_local_task.py
# Usage: check(new_items, all_items) -> list of violation messages (empty = OK)
# Author: YeonJu / Version : 1.0
import re
from collections import Counter

STYLES = ("ruin", "neon", "cozy", "tech", "organic", "void")
CATEGORIES = ("furniture", "plant", "light", "art", "banner")
POINT_RANGE = {1: (1, 2), 2: (3, 4), 3: (5, 6), 4: (7, 8), 5: (9, 10)}


def check(new, all_items):
    v = []
    if len(new) != 14:
        v.append(f"Add exactly 14 entries (you added {len(new)}), so the total becomes 20.")
    styles = Counter(e.get("style") for e in all_items)
    for s in STYLES:
        if styles.get(s, 0) < 2:
            v.append(f"Style {s} needs at least 2 entries in total (has {styles.get(s, 0)}).")
    cats = {e.get("category") for e in all_items}
    for c in CATEGORIES:
        if c not in cats:
            v.append(f"Category {c} is missing.")
    for e in new:
        lo, hi = POINT_RANGE.get(e.get("grade"), (0, -1))
        if not lo <= e.get("ambience_points", -1) <= hi:
            v.append(f"{e.get('id')}: grade {e.get('grade')} needs ambience_points {lo}-{hi}.")
    if sum(e.get("grade") == 5 for e in new) > 1:
        v.append("At most 1 new grade-5 entry.")
    if sum(e.get("source") == "shop" for e in new) < 6:
        v.append("At least 6 new entries must have source shop.")
    for e in new:
        if not re.fullmatch(r"deco_%s_\d\d" % re.escape(str(e.get("category"))), str(e.get("id"))):
            v.append(f"{e.get('id')}: id must be deco_<category>_<2 digits>.")
    return v
