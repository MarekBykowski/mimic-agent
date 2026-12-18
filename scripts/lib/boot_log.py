#!/usr/bin/env python3
"""Check a mimic serial log of the BMW image: did the guest boot, and which PLMS
components failed that should not have.

  boot_log.py check LOG [--ref LOG] [--expected FILE]   report, exit 0 = pass, 1 = fail, 2 = not finished
  boot_log.py learn LOG [LOG ...]                         print a new expected.json from good boots
"""
import argparse
import json
import os
import re
import sys
from collections import Counter

STATE_RE = re.compile(
    r"plmsctrl:\s+component_(\S+)\s+(STARTED|STARTING|FAULT|IDLE|SESSION_STOPPED)\b")
DONE = "MIMIC-QC-STATUS: done"
HERE = os.path.dirname(os.path.abspath(__file__))


def read(path):
    with open(path, "rb") as f:
        return f.read().decode("utf-8", "replace")


def states(text):
    """Last state of every component (plmsctrl prints the list more than once)."""
    last = {}
    for name, state in STATE_RE.findall(text):
        last[name] = state
    return last


def variant(text):
    if "mimic: TLMM at" in text:
        return "TLMM"
    if "PL061 at" in text:
        return "PL061"
    return "unknown"


def faults(st):
    return {n for n, s in st.items() if s == "FAULT"}


def learn(paths):
    boots = [states(read(p)) for p in paths]
    for p, st in zip(paths, boots):
        if not st:
            sys.exit(f"{p}: no plmsctrl component lines")
    fault_sets = [faults(st) for st in boots]
    started_sets = [{n for n, s in st.items() if s == "STARTED"} for st in boots]
    always = set.intersection(*fault_sets)
    expected = {
        "learned_from": [os.path.basename(os.path.dirname(os.path.abspath(p))) + "/" +
                         os.path.basename(p) for p in paths],
        "expected_faults": sorted(always),
        "flaky": sorted(set.union(*fault_sets) - always),
        "must_start": sorted(set.intersection(*started_sets)),
    }
    print(json.dumps(expected, indent=2))


def check(path, ref, expected_path):
    text = read(path)
    st = states(text)
    exp = json.load(open(expected_path))
    issues = exp.get("known_issues", [])
    done = DONE in text
    counts = Counter(st.values())

    expected_faults = set(exp["expected_faults"])
    flaky = set(exp["flaky"])
    must_start = set(exp["must_start"]) - flaky
    key = set(exp.get("key_components", []))

    fault = faults(st)
    unexpected = sorted(fault - expected_faults - flaky)
    flaky_now = sorted(fault & flaky)
    not_started = sorted(n for n in must_start if st.get(n) != "STARTED")
    key_down = sorted(n for n in key if st.get(n) != "STARTED")
    hits = [i for i in issues if i["pattern"] in text]

    print(f"log:      {path}")
    print(f"variant:  {variant(text)}")
    print(f"finished: {'yes' if done else 'NO (' + DONE + ' missing)'}")
    print(f"states:   {len(st)} components, " +
          ", ".join(f"{k} {counts[k]}" for k in
                    ("STARTED", "STARTING", "FAULT", "IDLE", "SESSION_STOPPED")))
    print(f"key components not STARTED: {', '.join(key_down) or '-'}")
    print(f"unexpected FAULT: {', '.join(unexpected) or '-'}")
    print(f"must-start not STARTED: {', '.join(not_started) or '-'}")
    print(f"flaky (ignored): {', '.join(flaky_now) or '-'}")
    for i in hits:
        print(f"known issue: '{i['pattern']}' -> {i['cause']}; fix: {i['fix']}")

    if ref:
        rst = states(read(ref))
        changed = sorted(n for n in set(st) | set(rst)
                         if st.get(n) != rst.get(n) and n not in flaky)
        print(f"vs {ref}:")
        for n in changed:
            print(f"  {n}: {rst.get(n, '-')} -> {st.get(n, '-')}")
        if not changed:
            print("  no change outside flaky components")

    if not st:
        verdict, code = "NOT FINISHED (no PLMS status report in the log)", 2
    elif hits:
        verdict, code = "FAIL", 1
    elif not done:
        verdict, code = "NOT FINISHED (states may be incomplete)", 2
    elif key_down or unexpected:
        verdict, code = "FAIL", 1
    elif not_started:
        verdict, code = "CHECK (finished, but some must-start components are not STARTED)", 1
    else:
        verdict, code = "PASS", 0
    print(f"verdict:  {verdict}")
    return code


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    c = sub.add_parser("check")
    c.add_argument("log")
    c.add_argument("--ref")
    c.add_argument("--expected", default=os.path.join(HERE, "expected.json"))
    l = sub.add_parser("learn")
    l.add_argument("logs", nargs="+")
    a = ap.parse_args()
    if a.cmd == "learn":
        learn(a.logs)
        return 0
    return check(a.log, a.ref, a.expected)


if __name__ == "__main__":
    sys.exit(main())
