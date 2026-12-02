#!/usr/bin/env bash
# Hub → Mac Kolya ONLY. Single hardcoded Cursor machine — never Air-2.
# Requires EOS_CURSOR_API_KEY. Never prints the key.
set -euo pipefail

# Single allowed Cursor My Machines target for LOS / xcodebuild.
readonly KOLYA_MACHINE_NAME="MacBook Air- Kolya"
readonly KOLYA_HOST_SUBSTR="kolya"

# If this script itself runs on a Mac that is not Kolya — abort (no API call).
if [[ "$(uname -s 2>/dev/null || echo)" == "Darwin" ]]; then
  _h="$(hostname 2>/dev/null | tr '[:upper:]' '[:lower:]')"
  _u="$(id -un 2>/dev/null || true)"
  if [[ "$_h" == *air-2* || "$_u" == "Sputnik" || "$_u" == "sputnik" ]]; then
    echo "ERROR: hub-launch-kolya.sh refused to run on Air-2/Sputnik ($_h user=$_u)" >&2
    exit 1
  fi
  if [[ "$_h" != *"${KOLYA_HOST_SUBSTR}"* ]]; then
    # Allow launching FROM cloud Linux / hub; only block wrong Macs.
    :
  fi
fi

KEY="${EOS_CURSOR_API_KEY:-}"
if [[ -z "$KEY" ]]; then
  echo "READY=no"
  echo "blocker=missing EOS_CURSOR_API_KEY"
  exit 2
fi

PROMPT_TEXT="${1:-}"
if [[ -z "$PROMPT_TEXT" ]]; then
  echo "usage: $0 \"<prompt text for Kolya agent>\""
  exit 2
fi

REF="${LOS_STARTING_REF:-cursor/spain-learn-parity-0d96}"
NAME="${LOS_AGENT_NAME:-LOS Kolya-only}"

GATE=$'HARD GATE — exit 1 if not Kolya:\n1) hostname; id -un\n2) bash scripts/require-kolya-host.sh  (must exit 0)\n3) If Air-2 / Sputnik / no Kolya in hostname: STOP. No xcodebuild.\nCursor machine (hardcoded): MacBook Air- Kolya\n'

FULL_PROMPT="${GATE}

---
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
d=json.load(open(path))
agent_id=d.get("id") or (d.get("agent") or {}).get("id")
run_id=d.get("latestRunId") or d.get("runId") or (d.get("run") or {}).get("id")
env=(d.get("agent") or d).get("env") or {}
print(f"agentId={agent_id}")
print(f"runId={run_id}")
print(f"env={env}")
print(f"url=https://cursor.com/agents/{agent_id}" if agent_id else "url=")
if not agent_id:
    print("READY=no")
    print(open(path).read()[:800])
    sys.exit(1)
print("READY=yes")
PY
