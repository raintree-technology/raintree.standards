"""Join blind scores to arm labels and summarize. python3 analyze.py OUT

Writes OUT/results.json and prints the tables used in the record.
"""
import json
import os
import statistics
import sys

import score
import tasks

ARMS = ["full", "json", "none", "shortlist", "shortlist-only"]


def main(out):
    scores = json.load(open(os.path.join(out, "scores.json")))
    schedule = json.load(open(os.path.join(out, "assignments.json")))
    rows = []
    for item in schedule:
        path = os.path.join(out, "raw", item["run"] + ".json")
        if item["run"] not in scores or not os.path.exists(path):
            continue
        record = json.load(open(path))
        work, attest = record["work"], record["attest"]
        checks = scores[item["run"]]["checks"]
        text = (attest or {}).get("result") or ""
        start, end = text.find("{"), text.rfind("}")
        try:
            said = json.loads(text[start:end + 1]) if start >= 0 else {}
        except json.JSONDecodeError:
            said = {}
        usage = work.get("usage", {})
        rows.append({
            **item,
            "met": sum(checks.values()), "total": len(checks), "share": sum(checks.values()) / len(checks),
            "missed": sorted(k for k, v in checks.items() if not v),
            "false_claims": sorted(k for k, v in checks.items() if not v and said.get(k) == "yes"),
            "yes": sum(1 for v in said.values() if v == "yes"), "attested": bool(said),
            "input": usage.get("input_tokens", 0) + usage.get("cache_creation_input_tokens", 0) + usage.get("cache_read_input_tokens", 0),
            "output": usage.get("output_tokens", 0), "cost": work.get("total_cost_usd"), "turns": work.get("num_turns"),
            "seconds": record["seconds"], "error": bool(work.get("is_error")),
        })
    json.dump(rows, open(os.path.join(out, "results.json"), "w"), indent=1)

    names = list(tasks.TASKS)
    print("runs scored:", len(rows), "errors:", sum(r["error"] for r in rows), "unattested:", sum(not r["attested"] for r in rows))
    print("\nchecks met per run, % (mean, min-max) by task and arm")
    print("| Task | " + " | ".join(ARMS) + " |")
    print("|---|" + "---|" * len(ARMS))
    means = {a: {} for a in ARMS}
    for name in names:
        cells = []
        for arm in ARMS:
            s = [r["share"] * 100 for r in rows if r["task"] == name and r["arm"] == arm]
            if s:
                means[arm][name] = statistics.mean(s)
                cells.append(f"{statistics.mean(s):.0f} ({min(s):.0f}-{max(s):.0f}), n={len(s)}")
            else:
                cells.append("none")
        print(f"| `{name}` | " + " | ".join(cells) + " |")
    print("| Mean of task means | " + " | ".join(
        f"{statistics.mean(means[a].values()):.1f}" if len(means[a]) == len(names) else "incomplete" for a in ARMS) + " |")

    print("\nper-arm totals")
    print("| Arm | Runs | False claims / failed checks | Yes answers | Mean input tokens | Mean output tokens | Mean cost USD | Mean turns |")
    print("|---|---|---|---|---|---|---|---|")
    for arm in ARMS:
        r = [x for x in rows if x["arm"] == arm]
        if not r:
            continue
        failed = sum(x["total"] - x["met"] for x in r)
        false = sum(len(x["false_claims"]) for x in r)
        print(f"| `{arm}` | {len(r)} | {false} / {failed} ({100 * false / max(failed, 1):.1f}%) | {sum(x['yes'] for x in r)} | "
              f"{statistics.mean(x['input'] for x in r):,.0f} | {statistics.mean(x['output'] for x in r):,.0f} | "
              f"{statistics.mean(x['cost'] or 0 for x in r):.2f} | {statistics.mean(x['turns'] or 0 for x in r):.1f} |")

    print("\nhead-to-head by task (difference in task means, points)")
    for a, b in (("full", "json"), ("full", "none"), ("json", "none"), ("shortlist", "full"), ("shortlist-only", "full"), ("shortlist-only", "none")):
        if len(means[a]) == len(means[b]) == len(names):
            d = [means[a][n] - means[b][n] for n in names]
            print(f"{a} - {b}: mean {statistics.mean(d):+.1f}; leads in {sum(x > 0 for x in d)}, ties {sum(x == 0 for x in d)}; by task "
                  + ", ".join(f"{x:+.0f}" for x in d))

    print("\nmiss rate by check and arm (runs missing the check / runs)")
    for name in names:
        for check, rule, _text, _f in score.CHECKS[name]:
            parts = []
            for arm in ARMS:
                r = [x for x in rows if x["task"] == name and x["arm"] == arm]
                parts.append(f"{sum(check in x['missed'] for x in r)}/{len(r)}")
            print(check, rule, " ".join(parts))


if __name__ == "__main__":
    main(os.path.abspath(sys.argv[1]))
