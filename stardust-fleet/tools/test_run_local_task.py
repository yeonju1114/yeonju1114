#!/usr/bin/env python3
# Role: Unit tests for tools/run_local_task.py and tasks/checks/*.py (no model, no network)
# Usage: python3 tools/test_run_local_task.py [project_root]
# Author: YeonJu / Version : 1.0
import copy
import json
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import run_local_task as rlt  # noqa: E402

CARD1 = ROOT / "tasks/TASK-001-demon-crew-data.md"
CARD2 = ROOT / "tasks/TASK-002-decoration-data.md"


def load(rel):
    return json.loads((ROOT / rel).read_text(encoding="utf-8"))


def demon_split():
    """Current crew.json split into (entries before TASK-001, entries TASK-001 added)."""
    items = load("data/crew.json")["crew"]
    new = [e for e in items if e["race"] == "demon" and e["id"] != "crew_demon_001"]
    return items, new


def deco_split():
    """decoration.json as TASK-002 left it: 6 entries before, 14 added (later entries came from v2.3)."""
    items = load("data/decoration.json")["decorations"][:20]
    return items, items[6:]


class FormatTest(unittest.TestCase):
    def test_dump_reproduces_data_files(self):
        for rel, key in (("data/crew.json", "crew"), ("data/decoration.json", "decorations")):
            text = (ROOT / rel).read_text(encoding="utf-8")
            self.assertEqual(rlt.dump(json.loads(text), key), text, rel)


class CardTest(unittest.TestCase):
    def test_parse_card_fields(self):
        meta = rlt.parse_card(CARD1.read_text(encoding="utf-8"))
        self.assertEqual(meta["target"], "data/crew.json")
        self.assertEqual(meta["array_key"], "crew")
        self.assertEqual(meta["schema"], "data/schema/crew.schema.json")
        self.assertEqual(meta["check"], "tasks/checks/TASK-001.py")

    def test_parse_card_missing_field_raises(self):
        with self.assertRaises(ValueError):
            rlt.parse_card("# TASK\n- Target: `data/crew.json`\n")

    def test_prompt_contains_card_file_and_output_rule(self):
        card = CARD1.read_text(encoding="utf-8")
        meta = rlt.parse_card(card)
        current = (ROOT / meta["target"]).read_text(encoding="utf-8")
        prompt = rlt.build_prompt(ROOT, card, meta, current)
        self.assertIn("[Role]", prompt)
        self.assertIn(card, prompt)
        self.assertIn(current, prompt)
        self.assertIn('keys "version" and "crew"', prompt)


class VerifyTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.path = Path(self.tmp.name) / "data.json"
        self.original = {"version": 1, "items": [{"id": "a", "v": 0.20}]}
        self.original_text = rlt.dump(self.original, "items")
        self.path.write_text(self.original_text, encoding="utf-8")
        self.ok_validate = lambda: (True, "DATA CHECK OK")
        self.no_card = lambda new, all_items: []

    def tearDown(self):
        self.tmp.cleanup()

    def run_verify(self, reply, validate=None, check=None):
        return rlt.verify(reply, self.original, "items", self.path,
                          validate or self.ok_validate, check or self.no_card)

    def appended(self):
        doc = copy.deepcopy(self.original)
        doc["items"].append({"id": "b", "v": 0.1})
        return doc

    def test_accepts_append_and_writes_file(self):
        res = self.run_verify(json.dumps(self.appended()))
        self.assertTrue(res.ok, res.message)
        self.assertEqual(res.stage, "ok")
        self.assertEqual(self.path.read_text(encoding="utf-8"), rlt.dump(self.appended(), "items"))

    def test_rejects_invalid_json(self):
        res = self.run_verify("{not json")
        self.assertEqual(res.stage, "json")
        self.assertEqual(self.path.read_text(encoding="utf-8"), self.original_text)

    def test_rejects_modified_existing_entry(self):
        doc = self.appended()
        doc["items"][0]["v"] = 0.5
        self.assertEqual(self.run_verify(json.dumps(doc)).stage, "existing")

    def test_rejects_changed_version(self):
        doc = self.appended()
        doc["version"] = 2
        self.assertEqual(self.run_verify(json.dumps(doc)).stage, "existing")

    def test_validator_failure_restores_file(self):
        res = self.run_verify(json.dumps(self.appended()), validate=lambda: (False, "bad schema"))
        self.assertEqual(res.stage, "validate")
        self.assertIn("bad schema", res.message)
        self.assertEqual(self.path.read_text(encoding="utf-8"), self.original_text)

    def test_card_violations_restore_file_and_count(self):
        res = self.run_verify(json.dumps(self.appended()), check=lambda new, all_items: ["x", "y"])
        self.assertEqual(res.stage, "card")
        self.assertEqual(res.violations, ["x", "y"])
        self.assertEqual(self.path.read_text(encoding="utf-8"), self.original_text)

    def test_best_attempt_prefers_fewest_card_violations(self):
        results = [rlt.Result(False, "json", "", []), rlt.Result(False, "card", "", ["a", "b"]),
                   rlt.Result(False, "card", "", ["a"]), rlt.Result(False, "validate", "", [])]
        self.assertEqual(rlt.best_attempt(results), 3)
        self.assertIsNone(rlt.best_attempt([rlt.Result(False, "json", "", [])]))


class CheckerTest(unittest.TestCase):
    def test_task001_accepts_merged_data(self):
        check = rlt.load_checker(ROOT / "tasks/checks/TASK-001.py")
        items, new = demon_split()
        self.assertEqual(check(new, items), [])

    def test_task001_rejects_grade_and_combat_counts(self):
        check = rlt.load_checker(ROOT / "tasks/checks/TASK-001.py")
        items, new = demon_split()
        bad = copy.deepcopy(new)
        demo = [e for e in bad if e["grade"] == 1]
        demo[0]["grade"] = 2  # 3/4/2/1 instead of 4/3/2/1
        other = next(e for e in bad if e["role"] != "combat")
        other["role"] = "combat"  # 7 combat
        msgs = check(bad, items)
        self.assertTrue(any("Grade counts" in m for m in msgs), msgs)
        self.assertTrue(any("role combat" in m for m in msgs), msgs)

    def test_task001_rejects_wrong_count(self):
        check = rlt.load_checker(ROOT / "tasks/checks/TASK-001.py")
        items, new = demon_split()
        self.assertTrue(any("exactly 10" in m for m in check(new[:9], items)))

    def test_task002_accepts_merged_data(self):
        check = rlt.load_checker(ROOT / "tasks/checks/TASK-002.py")
        items, new = deco_split()
        self.assertEqual(check(new, items), [])

    def test_task002_rejects_count_points_and_id(self):
        check = rlt.load_checker(ROOT / "tasks/checks/TASK-002.py")
        items, new = deco_split()
        bad = copy.deepcopy(new)
        bad[0]["ambience_points"] = 10 if bad[0]["grade"] != 5 else 1
        bad[1]["id"] = "deco_wrong"
        extra = dict(bad[2], id="deco_art_99")
        bad.append(extra)
        msgs = check(bad, items[:6] + bad)
        self.assertTrue(any("exactly 14" in m for m in msgs), msgs)
        self.assertTrue(any("ambience_points" in m for m in msgs), msgs)
        self.assertTrue(any("deco_<category>" in m for m in msgs), msgs)


if __name__ == "__main__":
    result = unittest.main(argv=[sys.argv[0]], exit=False, verbosity=1).result
    ok = result.wasSuccessful() and result.testsRun > 0
    print(f"TOOL TESTS {'OK' if ok else 'FAILED'} ({result.testsRun} run)")
    sys.exit(0 if ok else 1)
