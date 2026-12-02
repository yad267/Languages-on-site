#!/usr/bin/env bash
# Hub → Mac Kolya ONLY via Cloud Agents API.
# Cursor machine name MUST be unique to Kolya — never Air-2's ambiguous "Languages-on-site".
# Requires env EOS_CURSOR_API_KEY (Cursor User API Key). Never prints the key.
set -euo pipefail

# Unique My Machines name on MacBook Air Kolya (see cursor private workers).
KOLYA_MACHINE_NAME="${LOS_CURSOR_MACHINE_NAME:-MacBook Air- Kolya}"
KOLYA_HOST_EXPECT="${LOS_KOLYA_HOSTNAME:-MacBook-Air-Kolya}"

KEY="${EOS_CURSOR_API_KEY:-}"
if [[ -z "$KEY" ]]; then
  echo "READY=no"
  echo "blocker=missing EOS_CURSOR_API_KEY"
  echo "hint=Add EOS_CURSOR_API_KEY in Cursor environment secrets (Dashboard → API Keys)."
  exit 2
fi

PROMPT_TEXT="${1:-}"
if [[ -z "$PROMPT_TEXT" ]]; then
  echo "usage: $0 \"<prompt text for Kolya agent>\""
  exit 2
fi

REF="${LOS_STARTING_REF:-cursor/spain-learn-parity-0d96}"
NAME="${LOS_AGENT_NAME:-LOS from hub · Kolya only}"

GATE=$'HARD GATE (mandatory first step):\n1) Run: hostname; id -un; pwd\n2) Allowed ONLY if hostname contains Kolya (e.g. MacBook-Air-Kolya / MacBook-Air-Kolya.local).\n3) FORBIDDEN: MacBook-Air-2, Air-2, user Sputnik, Linux cloud.\n4) If forbidden: STOP immediately — no git fetch, no xcodebuild. Return BUILD: SIM FAILED + GAPS: WRONG_MACHINE + MACHINE=<hostname>.\n5) If allowed: source scripts/require-kolya-host.sh then continue the task.\n'

FULL_PROMPT="${GATE}

---
Target Cursor machine: ${KOLYA_MACHINE_NAME}
Expected hostname: ${KOLYA_HOST_EXPECT}
Working dir: ~/Developer/Languages-on-site

${PROMPT_TEXT}"

TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT

HTTP=$(curl -sS -o "$TMP" -w "%{http_code}" \
  https://api.cursor.com/v1/agents \
  -u "${KEY}:" \
  -H 'Content-Type: application/json' \
  -d "$(PROMPT_TEXT="$FULL_PROMPT" NAME="$NAME" REF="$REF" MACHINE="$KOLYA_MACHINE_NAME" python3 -c '
import json,os
print(json.dumps({
  "prompt": {"text": os.environ["PROMPT_TEXT"]},
  "name": os.environ["NAME"],
  "env": {"type": "machine", "name": os.environ["MACHINE"]},
  "repos": [{"url": "https://github.com/yad267/Languages-on-site", "startingRef": os.environ["REF"]}],
  "mode": "agent"
}))
')"
)

echo "HTTP=$HTTP"
echo "machineName=$KOLYA_MACHINE_NAME"
python3 - <<'PY' "$TMP"
import json,sys
path=sys.argv[1]
try:
    d=json.load(open(path))
except Exception as e:
    print("parse_error", e)
    print(open(path).read()[:500])
    sys.exit(1)
agent_id=d.get("id") or (d.get("agent") or {}).get("id")
run_id=d.get("latestRunId") or d.get("runId") or (d.get("run") or {}).get("id")
env=(d.get("agent") or d).get("env") or {}
print(f"agentId={agent_id}")
print(f"runId={run_id}")
print(f"env={env}")
print(f"url=https://cursor.com/agents/{agent_id}" if agent_id else "url=")
if not agent_id:
    print("READY=no")
    print("raw_keys", list(d)[:20])
    print(open(path).read()[:800])
    sys.exit(1)
print("READY=yes")
PY
