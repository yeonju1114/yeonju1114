#!/usr/bin/env python3
# Role: Run one data task card (append entries to a data/*.json array) with a local Ollama model, check, retry
# Usage: .venv/bin/python tools/run_local_task.py tasks/TASK-001-demon-crew-data.md   (env LOCAL_MODEL overrides model)
# Author: YeonJu / Version : 1.0
import importlib.util
import json
import os
import re
import shutil
import subprocess
import sys
import time
import urllib.error
import urllib.request
from collections import namedtuple
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OLLAMA_URL = "http://localhost:11434"
DEFAULT_MODEL = "qwen3:14b"
MAX_RETRIES = 3  # tasks/TEMPLATE.md retry policy (first try + 3 retries)
OPTIONS = {"temperature": 0.2, "num_ctx": 16384}
CARD_FIELDS = {"Target": "target", "Array key": "array_key", "Schema": "schema", "Check": "check"}

# ok: passed every check. stage: json | existing | validate | card | ok
Result = namedtuple("Result", "ok stage message violations")


# ---------- file format ----------

def _fmt(v):
    if isinstance(v, dict):
        return "{ " + ", ".join(f"{json.dumps(k)}: {_fmt(x)}" for k, x in v.items()) + " }"
    if isinstance(v, list):
        return "[" + ", ".join(_fmt(x) for x in v) + "]"
    if isinstance(v, float) and round(v, 2) == v:
        return f"{v:.2f}"  # data files write floats with 2 decimals (e.g. 0.20)
    return json.dumps(v, ensure_ascii=False)


def dump(doc, array_key):
    """Data file style: version line, then one array entry per line."""
    items = doc[array_key]
    lines = ["{", f'  "version": {json.dumps(doc["version"])},', f'  "{array_key}": [']
    for i, e in enumerate(items):
        lines.append("    " + _fmt(e) + ("," if i < len(items) - 1 else ""))
    lines += ["  ]", "}"]
    return "\n".join(lines) + "\n"


# ---------- card and prompt ----------

def parse_card(text):
    meta = {}
    for line in text.splitlines():
        m = re.match(r"^- (Target|Array key|Schema|Check):\s*`?([^`\s]+)`?", line)
        if m:
            meta[CARD_FIELDS[m.group(1)]] = m.group(2)
    missing = [k for k, v in CARD_FIELDS.items() if v not in meta]
    if missing:
        raise ValueError("card is missing field(s): " + ", ".join(missing))
    return meta


def build_prompt(root, card_text, meta, current_text):
    template = (root / "tasks/PROMPT_TEMPLATE.md").read_text(encoding="utf-8")
    fixed = template.split("```text", 1)[1].split("```", 1)[0].strip()
    spec = (root / "docs/MODULE_SPECS.md").read_text(encoding="utf-8")
    spec6 = "## 6." + spec.split("## 6.", 1)[1].split("## 7.", 1)[0]
    target, key, schema = meta["target"], meta["array_key"], meta["schema"]
    return f"""{fixed}

=== [Task] ===
{card_text}

=== [Spec] docs/MODULE_SPECS.md section 6 ===
{spec6}
=== [Spec] {schema} ===
{(root / schema).read_text(encoding="utf-8")}

=== [Tests] ===
python3 tools/validate_data.py must print "DATA CHECK OK", and the task card constraints must hold.

=== [Current file] {target} ===
{current_text}

=== [Output] ===
Return the COMPLETE new content of {target} as one JSON object with keys "version" and "{key}".
Keep every existing entry exactly as it is, and append the new entries at the end of "{key}".
"""


def load_checker(path):
    spec = importlib.util.spec_from_file_location("card_check_" + Path(path).stem.replace("-", "_"), path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod.check


# ---------- verification ----------

def verify(reply, original, array_key, data_path, validate, card_check):
    """Writes the reply to data_path only while checking; restores the original unless all checks pass."""
    try:
        doc = json.loads(reply)
    except json.JSONDecodeError as e:
        return Result(False, "json", f"Output is not valid JSON: {e}", [])
    if not isinstance(doc, dict) or "version" not in doc or not isinstance(doc.get(array_key), list):
        return Result(False, "json", f'Output must be an object with keys "version" and "{array_key}".', [])
    old = original[array_key]
    if doc["version"] != original["version"] or doc[array_key][:len(old)] != old:
        return Result(False, "existing",
                      "Existing entries or version were modified or reordered. Keep them exactly and only append.", [])
    original_text = data_path.read_text(encoding="utf-8")
    data_path.write_text(dump(doc, array_key), encoding="utf-8")
    passed = False
    try:
        ok, out = validate()
        if not ok:
            return Result(False, "validate", "validate_data.py failed:\n" + out, [])
        violations = card_check(doc[array_key][len(old):], doc[array_key])
        if violations:
            return Result(False, "card", "Task card constraints violated:\n- " + "\n- ".join(violations), violations)
        passed = True
        return Result(True, "ok", out, [])
    finally:
        if not passed:
            data_path.write_text(original_text, encoding="utf-8")


def best_attempt(results):
    """1-based attempt that passed the schema with the fewest card violations, or None."""
    card = [(len(r.violations), i + 1) for i, r in enumerate(results) if r.stage == "card"]
    return min(card)[1] if card else None


def run_validate(root):
    res = subprocess.run([sys.executable, str(root / "tools/validate_data.py"), str(root)],
                         capture_output=True, text=True)
    out = (res.stdout + res.stderr).strip()
    return res.returncode == 0 and "DATA CHECK OK" in out, out


# ---------- Ollama ----------

def _server_up():
    try:
        with urllib.request.urlopen(OLLAMA_URL + "/api/version", timeout=2):
            return True
    except (urllib.error.URLError, OSError):
        return False


def start_ollama():
    """Returns the started process, or None if a server was already running."""
    if _server_up():
        return None
    exe = shutil.which("ollama")
    if exe is None:
        sys.exit("FAIL: ollama not found. Install it (brew install ollama) and pull the model first.")
    proc = subprocess.Popen([exe, "serve"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    for _ in range(60):
        if _server_up():
            return proc
        time.sleep(0.5)
    proc.terminate()
    sys.exit("FAIL: ollama serve did not start within 30s.")


def ask(model, messages):
    body = json.dumps({"model": model, "messages": messages, "stream": False, "think": False,
                       "format": "json", "options": OPTIONS}).encode()
    req = urllib.request.Request(OLLAMA_URL + "/api/chat", data=body, headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=1800) as r:
        return json.loads(r.read())["message"]["content"]


# ---------- main ----------

def main(argv):
    if len(argv) != 2:
        sys.exit("usage: run_local_task.py tasks/TASK-XXX-*.md")
    card_path = (ROOT / argv[1]).resolve() if not Path(argv[1]).is_absolute() else Path(argv[1])
    card_text = card_path.read_text(encoding="utf-8")
    meta = parse_card(card_text)
    model = os.environ.get("LOCAL_MODEL", DEFAULT_MODEL)
    data_path = ROOT / meta["target"]
    key = meta["array_key"]
    original_text = data_path.read_text(encoding="utf-8")
    original = json.loads(original_text)
    if dump(original, key) != original_text:
        sys.exit(f"FAIL: {meta['target']} is not in the one-entry-per-line format; reformat it first.")
    card_check = load_checker(ROOT / meta["check"])
    tag = card_path.stem
    log_dir = ROOT / "tasks/logs" / f"{tag}_{time.strftime('%Y%m%d-%H%M%S')}"
    log_dir.mkdir(parents=True, exist_ok=True)

    messages = [{"role": "user", "content": build_prompt(ROOT, card_text, meta, original_text)}]
    results = []
    proc = start_ollama()
    try:
        for attempt in range(1, MAX_RETRIES + 2):
            t0 = time.time()
            reply = ask(model, messages)
            (log_dir / f"attempt{attempt}.json").write_text(reply, encoding="utf-8")
            res = verify(reply, original, key, data_path, lambda: run_validate(ROOT), card_check)
            results.append(res)
            print(f"[{tag}] attempt {attempt} ({model}): {time.time() - t0:.0f}s -> {res.stage.upper()}")
            if res.ok:
                added = len(json.loads(reply)[key]) - len(original[key])
                print(f"OK: {added} entries appended to {meta['target']} (not committed; review before commit)")
                print(f"logs: {log_dir.relative_to(ROOT)}")
                return 0
            print("  " + res.message.replace("\n", "\n  ")[:1500])
            messages += [{"role": "assistant", "content": reply},
                         {"role": "user", "content": "Check failed. Fix it and return the complete file again.\n"
                                                     + res.message}]
    finally:
        if proc is not None:
            proc.terminate()
            proc.wait(timeout=30)
    assert data_path.read_text(encoding="utf-8") == original_text
    best = best_attempt(results)
    summary = [f"{tag}: failed after {len(results)} attempts ({model}); {meta['target']} restored"]
    summary += [f"attempt{i + 1}: {r.stage}" + (f" ({len(r.violations)} card violations)" if r.violations else "")
                for i, r in enumerate(results)]
    if best:
        summary.append(f"closest: attempt{best}.json")
        summary += ["  - " + m for m in results[best - 1].violations]
    summary.append("next: escalate to Claude Code with this log folder")
    (log_dir / "summary.txt").write_text("\n".join(summary) + "\n", encoding="utf-8")
    print("FAIL: " + "\n".join(summary))
    print(f"logs: {log_dir.relative_to(ROOT)}")
    return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
