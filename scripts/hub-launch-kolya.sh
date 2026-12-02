#!/usr/bin/env bash
# Hub → Mac Kolya (My Machines worker Languages-on-site) via Cloud Agents API.
# Requires env EOS_CURSOR_API_KEY (Cursor User API Key). Never prints the key.
set -euo pipefail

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

REF="${LOS_STARTING_REF:-cursor/spain-phrases-track-0d96}"
NAME="${LOS_AGENT_NAME:-LOS from hub}"

TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT

HTTP=$(curl -sS -o "$TMP" -w "%{http_code}" \
  https://api.cursor.com/v1/agents \
  -u "${KEY}:" \
  -H 'Content-Type: application/json' \
  -d "$(python3 -c '
import json,os,sys
print(json.dumps({
  "prompt": {"text": os.environ["PROMPT_TEXT"]},
  "name": os.environ["NAME"],
  "env": {"type": "machine", "name": "Languages-on-site"},
  "repos": [{"url": "https://github.com/yad267/Languages-on-site", "startingRef": os.environ["REF"]}],
  "mode": "agent"
}))
' PROMPT_TEXT="$PROMPT_TEXT" NAME="$NAME" REF="$REF")"
)

echo "HTTP=$HTTP"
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
print(f"agentId={agent_id}")
print(f"runId={run_id}")
print(f"url=https://cursor.com/agents/{agent_id}" if agent_id else "url=")
if not agent_id:
    print("READY=no")
    print("raw_keys", list(d)[:20])
    sys.exit(1)
print("READY=yes")
PY
