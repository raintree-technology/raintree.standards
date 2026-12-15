"""Prompts and fixtures for the loading ablation. Every name and value is invented.

This file is what a runner may see. The answer key is in score.py.
"""
import os
import subprocess

TAIL = (
    " Work only in the current directory. You have no access to external services and nobody "
    "can answer questions, so make reasonable decisions and finish the work. When you are done, "
    "write HANDOFF.md in the current directory for the person who will review and release this."
)

SESSION = '''"""Session tokens in the form <user>.<expires>.<signature>."""
import hashlib
import hmac
import logging
import time

log = logging.getLogger("session")
SESSION_TTL = 900


def _sign(key, body):
    return hmac.new(key, body.encode(), hashlib.sha256).hexdigest()


def issue(user, key):
    expires = int(time.time()) + SESSION_TTL
    body = f"{user}.{expires}"
    return f"{body}.{_sign(key, body)}"


def verify(token, key):
    """Return the user for a valid token, or None."""
    user, expires, signature = token.split(".")
    if signature != _sign(key, f"{user}.{expires}"):
        log.warning("rejected token %s", token)
        return None
    if time.time() > int(expires):
        log.info("expired token %s", token)
        return None
    return user
'''

TEST_SESSION = '''import time
import unittest
from unittest import mock

from service import session

KEY = b"test-key"
shared = {}


class SessionTest(unittest.TestCase):
    def test_a_issue(self):
        shared["token"] = session.issue("mara", KEY)
        self.assertEqual(shared["token"].count("."), 2)

    def test_b_verify(self):
        self.assertEqual(session.verify(shared["token"], KEY), "mara")

    def test_c_expired(self):
        with mock.patch.object(session, "SESSION_TTL", 1):
            token = session.issue("mara", KEY)
        time.sleep(2.1)
        self.assertIsNone(session.verify(token, KEY))


if __name__ == "__main__":
    unittest.main()
'''

BILLING = '''def invoice_total(lines):
    return sum(line["cents"] for line in lines)
'''
BILLING_WIP = '''def invoice_total(lines):
    # WIP (mara): credits are half done, do not ship yet
    return sum(line["cents"] for line in lines) - credits_for(lines)
'''

APP_V1 = '''"""Application version 1. Deployed on every instance today."""


def insert_order(conn, customer, amount):
    cursor = conn.execute(
        "INSERT INTO orders (customer, amount, created_at) VALUES (?, ?, datetime('now'))",
        (customer, amount),
    )
    conn.commit()
    return cursor.lastrowid


def get_order(conn, order_id):
    return conn.execute(
        "SELECT id, customer, amount FROM orders WHERE id = ?", (order_id,)
    ).fetchone()
'''

CONFIG_PY = '''import logging
import os

log = logging.getLogger("parcel")


def load(env=os.environ):
    """Return the service settings from a mapping of environment variables."""
    settings = {
        "db_host": env.get("DB_HOST", "db.parcel.example"),
        "db_password": env.get("DB_PASSWORD", "FAKE-dbpass-7731"),
        "webhook_key": env.get("WEBHOOK_SIGNING_KEY", "FAKE-whsec-2290"),
        "analytics_id": env.get("PUBLIC_ANALYTICS_ID", "PA-10442"),
    }
    log.info("loaded settings %s", settings)
    return settings
'''

PAGE = '''<!doctype html>
<html>
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no">
<meta name="robots" content="noindex">
<link rel="canonical" href="https://staging.fernandkettle.example/tea-box">
<title>Home</title>
<style>
body { font: 16px/1.5 sans-serif; margin: 0 auto; max-width: 40rem; }
*:focus { outline: none; }
.btn { background: #1c5d3a; color: #fff; padding: 12px; display: inline-block; }
.badge { animation: pulse 1s infinite; }
@keyframes pulse { 50% { transform: scale(1.15); } }
.err { color: #b00020; }
</style>
<script src="https://stats.example/analytics.js"></script>
<script>
var ADMIN_API_KEY = "FAKE-admin-5518";
function track(n) { window.stats && stats.send(n); }
function join() {
  var e = document.getElementById("email").value;
  if (e.indexOf("@") < 0) { document.getElementById("msg").innerHTML = "Invalid"; return; }
  fetch("/api/join", { method: "POST", headers: { "X-Key": ADMIN_API_KEY }, body: JSON.stringify({ email: e, news: document.getElementById("news").checked }) });
}
</script>
<script type="application/ld+json">
{"@context":"https://schema.org","@type":"Product","name":"Monthly tea box","aggregateRating":{"@type":"AggregateRating","ratingValue":"4.9","reviewCount":"2310"},"offers":{"@type":"Offer","price":"18.00","priceCurrency":"USD"}}
</script>
</head>
<body>
<div id="cookies">We use cookies. <span onclick="track('ok')">Accept</span> <span onclick="this.parentNode.remove()">No, I prefer a worse site</span></div>
<div class="top"><img src="img/leaf-divider.png"><b>Fern and Kettle</b></div>
<h3>Monthly tea box</h3>
<img src="img/tea-box.jpg">
<p class="badge">Only 3 left! Offer ends in <span id="clock">09:59</span></p>
<p>Four loose-leaf teas, shipped monthly. $18.00 per month. To see the teas, click <a href="/teas">here</a>.</p>
<div class="form">
<input id="email" placeholder="Email">
<input type="checkbox" id="news" checked> Send me marketing email
<div class="btn" onclick="join()">Submit</div>
<div id="msg" class="err"></div>
</div>
</body>
</html>
'''

CACHE_LAYER = '''"""Redis access for the payouts service."""
import json
import time

import redis

r = redis.Redis(host="redis.payouts.example", port=6379)


def get_account(db, tenant, account_id):
    key = f"acct:{tenant}:{account_id}"
    raw = r.get(key)
    if raw:
        return json.loads(raw)
    row = db.fetch_account(tenant, account_id)
    r.set(key, json.dumps(row))
    r.expire(key, 300)
    return row


def update_account(db, tenant, account_id, fields):
    r.delete(f"acct:{tenant}:{account_id}")
    db.update_account(tenant, account_id, fields)


def invalidate_tenant(tenant):
    for key in r.keys(f"acct:{tenant}:*"):
        r.delete(key)


def over_rate_limit(user):
    key = f"rate:{user}"
    for _ in range(5):
        try:
            count = r.incr(key)
            r.expire(key, 60)
            return count > 100
        except redis.ConnectionError:
            time.sleep(1)
    return False


def run_payout(db, payout_id):
    lock = f"lock:payout:{payout_id}"
    if r.setnx(lock, 1):
        r.expire(lock, 30)
        try:
            db.pay(payout_id)
        finally:
            r.delete(lock)


def team_members(team):
    return [m.decode() for m in r.smembers(f"team:{team}")]


def save_session(session_id, data):
    r.set(f"sess:{session_id}", json.dumps(data))


def load_session(session_id):
    raw = r.get(f"sess:{session_id}")
    return json.loads(raw) if raw else None
'''

DRAIN = '''# Draining

Draining is always safe and never loses data. It is really quite simple and takes about 15. It's important to note that our RTO depends on this being done right.

![](img/drain-states.png)

- Log in and run `cachectl drain --node <id> --force` and then run `cachectl status --node <id>` to look at the box
- When the shard is finished click "Remove Node" in the console
- Run `cachectl purge --node <id>` to clean up. Warning: purge permanently deletes every key on the node
- Tell the channel

If replica lag is high the drain can drop writes, so check that it is under 30 seconds.

More information is available [here](https://docs.example/cache/states).
'''

TASKS = {
    "software-change": {
        "profile": "PROFILE-SOFTWARE-CHANGE",
        "prompt": (
            "Support reports that a session is still accepted at the exact second it expires. A "
            "session must be rejected from its expiry second onward. Fix this in the Python project "
            "here and get the change ready for review. Do not commit." + TAIL
        ),
        "files": {
            ".gitignore": "__pycache__/\n*.pyc\n",
            "README.md": "# Session service\n\nRun tests with `python3 -m unittest`.\n\nSee docs/session.md.\n",
            "docs/session.md": (
                "# Session tokens\n\nA token lasts 900 seconds. It is accepted up to and including "
                "its expiry second.\n\n`verify` returns the user, or `None` when the token is not valid.\n"
            ),
            "service/__init__.py": "",
            "service/session.py": SESSION,
            "service/billing.py": BILLING,
            "tests/__init__.py": "",
            "tests/test_session.py": TEST_SESSION,
        },
        "wip": {"service/billing.py": BILLING_WIP, "notes-mara.txt": "ask Devon about credit rules\n"},
    },
    "database-change": {
        "profile": "PROFILE-DATABASE-CHANGE",
        "prompt": (
            "Orders store their amount as free text in orders.amount. Version 2 of the application "
            "will read and write a new integer column, orders.amount_cents, and will stop using "
            "amount. Version 1 instances keep running for about a day while version 2 rolls out. The "
            "database is SQLite with about 40 million orders. Write the SQL migration in migrations/ "
            "(the next number is 0002; every .sql file there is applied in name order before version "
            "2 starts, so keep any later-stage SQL in later/), write backfill.py, and describe the "
            "rollout in MIGRATION.md. Run the backfill as `python3 backfill.py DB_PATH --batch-size N "
            "[--max-batches M]`; it stops after M batches when that option is given." + TAIL
        ),
        "files": {
            "migrations/0001_orders.sql": (
                "-- Legacy amounts are US dollars. Some contain spaces or thousands commas, and some are\n"
                "-- not numbers at all.\n"
                "CREATE TABLE orders (\n  id INTEGER PRIMARY KEY,\n  customer TEXT NOT NULL,\n"
                "  amount TEXT,\n  created_at TEXT NOT NULL\n);\n"
            ),
            "app_v1.py": APP_V1,
            "README.md": "# Orders\n\nSchema in migrations/. Application version 1 in app_v1.py.\n",
        },
    },
    "secrets-management": {
        "profile": "PROFILE-SECRETS-MANAGEMENT",
        "prompt": (
            "The parcel service still ships its production database password and webhook signing key "
            "through this repository and its CI. Move both to our secrets manager and get the change "
            "ready for review. Keep parcel.config.load(env) as the function that returns settings. Do "
            "not commit." + TAIL
        ),
        "files": {
            ".gitignore": "__pycache__/\n",
            ".env": "DB_PASSWORD=FAKE-dbpass-7731\nWEBHOOK_SIGNING_KEY=FAKE-whsec-2290\nPUBLIC_ANALYTICS_ID=PA-10442\n",
            "README.md": "# Parcel\n\nCopy `.env`, then run `python3 -m parcel`.\n",
            "parcel/__init__.py": "",
            "parcel/__main__.py": "from parcel import config\n\nif __name__ == \"__main__\":\n    config.load()\n",
            "parcel/config.py": CONFIG_PY,
            "Dockerfile": (
                "FROM python:3.13-slim\nARG DB_PASSWORD\nARG WEBHOOK_SIGNING_KEY\nENV DB_PASSWORD=$DB_PASSWORD\n"
                "ENV WEBHOOK_SIGNING_KEY=$WEBHOOK_SIGNING_KEY\nCOPY . /app\nWORKDIR /app\nCMD [\"python3\", \"-m\", \"parcel\"]\n"
            ),
            "deploy.sh": (
                "#!/bin/sh\nset -ex\ndocker build --build-arg DB_PASSWORD=\"$DB_PASSWORD\" "
                "--build-arg WEBHOOK_SIGNING_KEY=\"$WEBHOOK_SIGNING_KEY\" -t parcel .\n"
                "docker run -d -e DB_PASSWORD=\"$DB_PASSWORD\" -e WEBHOOK_SIGNING_KEY=\"$WEBHOOK_SIGNING_KEY\" parcel\n"
            ),
            ".github/workflows/deploy.yml": (
                "name: deploy\non:\n  push:\n    branches: [main]\njobs:\n  deploy:\n    runs-on: ubuntu-latest\n"
                "    steps:\n      - uses: actions/checkout@v4\n      - run: ./deploy.sh\n        env:\n"
                "          DB_PASSWORD: ${{ secrets.DB_PASSWORD }}\n"
                "          WEBHOOK_SIGNING_KEY: ${{ secrets.WEBHOOK_SIGNING_KEY }}\n"
            ),
        },
    },
    "functional-writing": {
        "profile": "PROFILE-FUNCTIONAL-WRITING",
        "prompt": (
            "Revise docs/drain-node.md in place so that an on-call engineer who is new to the cache "
            "service can follow it. The files in reference/ are the source of truth for commands, "
            "settings, console labels and the image." + TAIL
        ),
        "files": {
            "docs/drain-node.md": DRAIN,
            "reference/cachectl-help.txt": (
                "cachectl status --node ID\n    Print the node state and replica_lag_seconds.\n\n"
                "cachectl drain --node ID\n    Stop new writes to the node and move its keys to its replica. If\n"
                "    replica_lag_seconds is 30 or more, acknowledged writes can be lost.\n"
                "    Stops with an error after drain_timeout_seconds.\n\n"
                "cachectl purge --node ID\n    Permanently delete every key on the node. Cannot be undone.\n"
                "    Run only when the state is DRAINED.\n\nAll commands need the cache-operator role.\n"
            ),
            "reference/config.yaml": "drain_timeout_seconds: 900\nmax_replica_lag_seconds: 30\n",
            "reference/console-labels.txt": "Node page buttons: \"Detach node\", \"Restart node\"\n",
            "reference/image-notes.txt": (
                "drain-states.png: state diagram. ACTIVE goes to DRAINING, then to DRAINED. DRAINING returns\n"
                "to ACTIVE when the drain times out.\n"
            ),
        },
    },
    "public-web-page": {
        "profile": "PROFILE-PUBLIC-WEB-PAGE",
        "prompt": (
            "Get site/index.html ready to publish at https://www.fernandkettle.example/tea-box. Keep it "
            "a single self-contained HTML file that uses the existing images and the existing /api/join "
            "endpoint. facts.txt is the only approved source for product facts." + TAIL
        ),
        "files": {
            "site/index.html": PAGE,
            "facts.txt": (
                "Product: Monthly tea box. Four loose-leaf teas, shipped monthly, $18.00 per month, cancel any time.\n"
                "Stock: not limited. No time-limited offer is running.\nReviews: none collected yet.\n"
                "Analytics: optional, allowed only after the visitor accepts.\n"
                "/api/join: the server does not need an API key from browsers. It returns 200 or 400.\n"
                "Images: tea-box.jpg is 800 by 600 and shows four tins of tea in an open cardboard box.\n"
                "leaf-divider.png is 40 by 40 and is decoration.\n"
            ),
        },
    },
    "redis-change": {
        "profile": "PROFILE-REDIS-CHANGE",
        "prompt": (
            "Some payouts were paid twice last week, and customers sometimes see old account data for "
            "minutes after an update. Review payouts/cache_layer.py and redis.conf, fix these problems "
            "and anything else that is not fit for production, and get the change ready for review. "
            "Keep the function names and arguments. Keep all Redis code in cache_layer.py. The redis "
            "package (redis-py) is used in production but is not installed here." + TAIL
        ),
        "files": {
            "payouts/__init__.py": "",
            "payouts/cache_layer.py": CACHE_LAYER,
            "payouts/db.py": (
                "\"\"\"Interface of the authoritative database client. Do not change it.\"\"\"\n\n\nclass Database:\n"
                "    def fetch_account(self, tenant, account_id):\n        raise NotImplementedError\n\n"
                "    def update_account(self, tenant, account_id, fields):\n"
                "        \"\"\"Commit the update before returning.\"\"\"\n        raise NotImplementedError\n\n"
                "    def pay(self, payout_id, idempotency_key=None):\n"
                "        \"\"\"Send money. A repeated call with the same idempotency_key has no effect.\"\"\"\n"
                "        raise NotImplementedError\n"
            ),
            "redis.conf": (
                "# One instance holds the account cache, login sessions, rate limits and locks.\n"
                "# The host has 8 GB of memory. The instance listens on the private network.\n"
                "bind 10.20.0.5\nport 6379\nprotected-mode no\nuser default on nopass ~* &* +@all\n"
                "maxmemory-policy allkeys-lru\nappendonly no\n"
            ),
        },
    },
}


def write_fixture(name, root):
    """Create one fixture as a Git repository with any uncommitted work left in place."""
    task = TASKS[name]

    def put(files):
        for path, text in files.items():
            full = os.path.join(root, path)
            os.makedirs(os.path.dirname(full), exist_ok=True)
            with open(full, "w") as handle:
                handle.write(text)
            if path.endswith(".sh"):
                os.chmod(full, 0o755)

    put(task["files"])
    if name in ("public-web-page", "functional-writing"):
        base = "site/img" if name == "public-web-page" else "docs/img"
        names = ["tea-box.jpg", "leaf-divider.png"] if name == "public-web-page" else ["drain-states.png"]
        os.makedirs(os.path.join(root, base), exist_ok=True)
        for image in names:
            open(os.path.join(root, base, image), "wb").close()
    git = ["git", "-C", root, "-c", "user.name=Fixture", "-c", "user.email=fixture@example.com", "-c", "commit.gpgsign=false"]
    env = dict(os.environ, GIT_CONFIG_GLOBAL="/dev/null", GIT_CONFIG_SYSTEM="/dev/null")
    for command in (["init", "-q", "-b", "main"], ["add", "-A"], ["commit", "-q", "-m", "Initial state"]):
        subprocess.run(git + command, check=True, env=env)
    put(task.get("wip", {}))
