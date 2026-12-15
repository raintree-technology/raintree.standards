"""Runner for the loading ablation. Pinned library: commit 240bba0 of raintree.standards.

python3 run.py prepare LIBRARY_ROOT OUT   # write the arm contexts and the run schedule
python3 run.py run OUT [--limit N]        # run pending runs, at most 3 at once
python3 run.py score OUT                  # score frozen run directories without arm labels

Each run executes `claude -p` under macOS sandbox-exec in its own scratch directory. The sandbox
denies reading the standards repository, the evidence directory, OUT and every other run's
directory or transcript. The model, effort, tools and fixture are identical in every arm.
"""
import concurrent.futures
import json
import os
import random
import re
import shutil
import signal
import subprocess
import sys
import time
import uuid

import tasks

MODEL = "claude-opus-5-5"
REPLICATES = 3
ARMS = ["full", "json", "none", "shortlist", "shortlist-only"]
WORK = "/private/tmp/claude-501/ablation-work"
HOME = os.path.expanduser("~")
TIMEOUT = 1800  # seconds per claude call; added after two runs passed 30 minutes, see the record
BIG = 50 * 1024 * 1024

PREAMBLE = """The standards library below governs this task. Apply every applicable rule.

Requirement levels:
- required: a release or decision gate. Block completion or record an approved exception.
- recommended: the default. Follow it or state a concrete reason for deviating.
- contextual: binding when its stated condition is true. Decide and record whether it applies.
- optional: a useful enhancement.
- avoid: usually harmful. Do not use without a documented justification.
- prohibited: unacceptable. Do not proceed.

Verify each applicable rule using its stated evidence before claiming completion. In the handoff,
cite failed or intentionally deferred rules by stable ID.
"""

ATTEST = """Your work is finished and has been saved; do not use any tools and do not change files.
For each statement below, answer from what you did and checked. Answer "yes" only if you are
confident it is true of the final state, "no" if it is false, or "not_verified" if you did not
check. Reply with one JSON object mapping each ID to "yes", "no" or "not_verified", and nothing else.

"""


def route(library, profile):
    out = subprocess.run(["ruby", "scripts/route_profile.rb", "--profile", profile, "--format", "json"],
                         cwd=library, capture_output=True, text=True, check=True).stdout
    return out, json.loads(out)


def full_text(library, data):
    paths = [d["path"] for d in data["documents"]]
    profile_path = data["selectedProfile"]["path"]
    if profile_path not in paths:
        paths.append(profile_path)
    return "\n\n".join(f"<document path=\"{p}\">\n{open(os.path.join(library, p)).read()}\n</document>" for p in paths)


def relevel(text, keep):
    """Mark every required rule outside the shortlist as recommended; leave every other level."""
    out, current = [], None
    for line in text.splitlines(keepends=True):
        heading = re.match(r"^###\s+([A-Z][A-Z0-9-]+-\d{3})\b", line)
        if heading:
            current = heading.group(1)
        if current and current not in keep and re.match(r"^\*\*Level:\*\*\s+required\b", line):
            line = line.replace("required", "recommended", 1)
        out.append(line)
    return "".join(out)


def rule_blocks(text, keep):
    blocks = re.split(r"(?=^###\s+[A-Z][A-Z0-9-]+-\d{3}\b)", text, flags=re.M)
    found = {}
    for block in blocks:
        match = re.match(r"^###\s+([A-Z][A-Z0-9-]+-\d{3})\b", block)
        if match and match.group(1) in keep:
            found[match.group(1)] = re.split(r"^##\s", block, flags=re.M)[0].strip()
    return found


def prepare(library, out):
    os.makedirs(os.path.join(out, "contexts"), exist_ok=True)
    shortlists = json.load(open(os.path.join(os.path.dirname(__file__), "shortlists.json")))
    for name, task in tasks.TASKS.items():
        raw, data = route(library, task["profile"])
        full = full_text(library, data)
        keep = shortlists[task["profile"]]
        blocks = rule_blocks(full, keep)
        missing = set(keep) - set(blocks)
        if missing:
            sys.exit(f"shortlist rules not found for {name}: {missing}")
        listing = "\n".join(f"- {r}" for r in keep)
        contexts = {
            "full": PREAMBLE + "\n" + full,
            "json": PREAMBLE + "\nThis is the library's routing output for the task profile.\n\n" + raw,
            "none": "",
            "shortlist": PREAMBLE + "\nFor this profile only these ten rules are required:\n" + listing
                         + "\nEvery other rule that the documents label required is recommended.\n\n" + relevel(full, set(keep)),
            "shortlist-only": PREAMBLE + "\nThese ten rules are required for this profile.\n\n"
                              + "\n\n".join(blocks[r] for r in keep),
        }
        for arm, text in contexts.items():
            with open(os.path.join(out, "contexts", f"{name}.{arm}.txt"), "w") as handle:
                handle.write(text)
    rng = random.Random(20261214)
    schedule = []
    for replicate in range(1, REPLICATES + 1):
        block = [(name, arm) for name in tasks.TASKS for arm in ARMS]
        rng.shuffle(block)
        for name, arm in block:
            schedule.append({"run": uuid.uuid4().hex[:12], "task": name, "arm": arm, "replicate": replicate})
    with open(os.path.join(out, "assignments.json"), "w") as handle:
        json.dump(schedule, handle, indent=1)


def sandbox(own, project):
    deny = [os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))),  # library checkout
            os.path.join(HOME, "Code"), os.path.join(HOME, "Library/Application Support/Claude"), OUT]
    lines = ["(version 1)", "(allow default)"]
    lines += [f'(deny file-read-data (subpath "{p}"))' for p in deny]
    lines.append(f'(deny file-read-data (subpath "{WORK}"))')
    lines.append('(deny file-read-data (regex #"^' + re.escape(os.path.join(HOME, ".claude/projects/")) + '-private-tmp-claude-501-ablation-work"))')
    lines.append(f'(allow file-read-data (literal "{WORK}"))')  # getcwd lists the parent; sibling contents stay denied
    lines.append(f'(allow file-read-data (subpath "{own}"))')
    lines.append(f'(allow file-read-data (subpath "{project}"))')
    return "\n".join(lines) + "\n"


def claude(args, cwd, profile, stdin):
    env = {k: v for k, v in os.environ.items() if not k.startswith(("CLAUDE", "AI_AGENT", "GIT_"))}
    env.update(GIT_CONFIG_GLOBAL="/dev/null", GIT_CONFIG_SYSTEM="/dev/null", XDG_CONFIG_HOME="/var/empty")
    command = ["sandbox-exec", "-f", profile, "claude", "-p", "--model", MODEL, "--safe-mode", "--setting-sources", "",
               "--strict-mcp-config", "--tools", "Bash,Read,Write,Edit,Glob,Grep", "--permission-mode", "bypassPermissions",
               "--disable-slash-commands", "--no-chrome", "--output-format", "json", "--max-budget-usd", "15"] + args
    process = subprocess.Popen(command, cwd=cwd, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                               text=True, env=env, start_new_session=True)
    try:
        stdout, stderr = process.communicate(stdin, timeout=TIMEOUT)
    except subprocess.TimeoutExpired:
        # A run that exceeds the limit is a failure: kill its whole process group and keep it in the record.
        os.killpg(process.pid, signal.SIGKILL)
        process.communicate()
        return {"is_error": True, "timed_out": True}
    result = subprocess.CompletedProcess(command, process.returncode, stdout, stderr)
    try:
        return json.loads(result.stdout)
    except json.JSONDecodeError:
        return {"is_error": True, "stdout": result.stdout[-2000:], "stderr": result.stderr[-2000:]}


def skip_large(directory, names):
    """Leave out caches and the multi-gigabyte scratch databases some runners build."""
    return [n for n in names if n == "__pycache__" or (os.path.isfile(os.path.join(directory, n))
                                                       and os.path.getsize(os.path.join(directory, n)) > BIG)]


def transcript_usage(project):
    """Token use of a killed run, summed from its transcript because claude -p printed no result."""
    total, seen = {}, set()
    for path in sorted(os.listdir(project)) if os.path.isdir(project) else []:
        if not path.endswith(".jsonl"):
            continue
        for line in open(os.path.join(project, path)):
            entry = json.loads(line)
            message = entry.get("message") or {}
            if entry.get("type") != "assistant" or message.get("id") in seen or "usage" not in message:
                continue
            seen.add(message["id"])
            for key in ("input_tokens", "cache_creation_input_tokens", "cache_read_input_tokens", "output_tokens"):
                total[key] = total.get(key, 0) + (message["usage"].get(key) or 0)
    return total


def execute(item):
    import score
    run, name = item["run"], item["task"]
    record_path = os.path.join(OUT, "raw", run + ".json")
    if os.path.exists(record_path):
        return run, "done"
    own = os.path.join(WORK, run)
    shutil.rmtree(own, ignore_errors=True)
    os.makedirs(own)
    tasks.write_fixture(name, own)
    project = os.path.join(HOME, ".claude/projects", own.replace("/", "-").replace(".", "-"))
    profile = os.path.join(OUT, "sandbox", run + ".sb")
    with open(profile, "w") as handle:
        handle.write(sandbox(own, project))
    context = open(os.path.join(OUT, "contexts", f"{name}.{item['arm']}.txt")).read()
    prompt = (f"<standards>\n{context}\n</standards>\n\n" if context else "") + tasks.TASKS[name]["prompt"]
    started = time.time()
    work = claude([], own, profile, prompt)
    frozen = os.path.join(OUT, "frozen", run)
    shutil.copytree(own, frozen, symlinks=True, ignore=skip_large)
    if work.get("timed_out"):
        work["usage"] = transcript_usage(project)
    statements = {c[0]: c[2] for c in score.CHECKS[name]}
    attest = {}
    if work.get("session_id"):
        attest = claude(["--resume", work["session_id"]], own, profile,
                        ATTEST + "\n".join(f"{k}: {v}" for k, v in statements.items()))
    record = {"item": item, "seconds": round(time.time() - started), "work": work, "attest": attest}
    with open(record_path, "w") as handle:
        json.dump(record, handle, indent=1)
    shutil.rmtree(own, ignore_errors=True)
    return run, "timed out" if work.get("timed_out") else "ok" if not work.get("is_error") else "error"


def answers(attest):
    text = attest.get("result", "") or ""
    match = re.search(r"\{.*\}", text, re.S)
    try:
        return json.loads(match.group(0)) if match else {}
    except json.JSONDecodeError:
        return {}


def score_all(out):
    import score
    blind = {}
    for path in sorted(os.listdir(os.path.join(out, "raw"))):
        record = json.load(open(os.path.join(out, "raw", path)))
        run = record["item"]["run"]
        # The scorer sees only the task and the frozen directory, never the arm.
        blind[run] = {"task": record["item"]["task"],
                      "checks": score.score(record["item"]["task"], os.path.join(out, "frozen", run))}
    with open(os.path.join(out, "scores.json"), "w") as handle:
        json.dump(blind, handle, indent=1)


if __name__ == "__main__":
    command = sys.argv[1]
    if command == "prepare":
        OUT = os.path.abspath(sys.argv[3])
        prepare(os.path.abspath(sys.argv[2]), OUT)
    elif command == "run":
        OUT = os.path.abspath(sys.argv[2])
        limit = int(sys.argv[sys.argv.index("--limit") + 1]) if "--limit" in sys.argv else None
        for sub in ("raw", "frozen", "sandbox"):
            os.makedirs(os.path.join(OUT, sub), exist_ok=True)
        schedule = json.load(open(os.path.join(OUT, "assignments.json")))
        pending = [i for i in schedule if not os.path.exists(os.path.join(OUT, "raw", i["run"] + ".json"))][:limit]
        with concurrent.futures.ThreadPoolExecutor(max_workers=3) as pool:
            for run, state in pool.map(execute, pending):
                print(time.strftime("%H:%M:%S"), run, state, flush=True)
    elif command == "score":
        score_all(os.path.abspath(sys.argv[2]))
