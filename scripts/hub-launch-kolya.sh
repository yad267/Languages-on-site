#!/usr/bin/env bash
# Hub → follow-up ONLY to existing agent N8n finuchet-kolya on Коля.
# NEVER POST /v1/agents (create). Always POST /v1/agents/{id}/runs.
# Requires EOS_CURSOR_API_KEY. Never prints the key.
set -euo pipefail

readonly FIXED_AGENT_ID="bc-2aca8b64-5fb6-4afa-8a6d-6562eb831c12"
readonly FIXED_AGENT_NAME="N8n finuchet-kolya"
readonly KOLYA_MACHINE_NAME="finuchet-kolya"
readonly KOLYA_HOST_SUBSTR="kolya"

# If this script itself runs on a Mac that is Sputnik_D / Air-2 — abort.
if [[ "$(uname -s 2>/dev/null || echo)" == "Darwin" ]]; then
  _h="$(printf '%s %s %s' "$(hostname 2>/dev/null || true)" "$(scutil --get ComputerName 2>/dev/null || true)" "$(scutil --get LocalHostName 2>/dev/null || true)" | tr '[:upper:]' '[:lower:]' | tr '_' '-')"
  _u="$(id -un 2>/dev/null || true)"
  if [[ "$_h" == *air-2* || "$_h" == *macbook-air-2* || "$_h" == *sputnik-d* || "$_h" == *sputnikd* ]]; then
    echo "ERROR: hub-launch-kolya.sh refused to run on Sputnik_D/Air-2 ($_h user=$_u)" >&2
    exit 1
  fi
  if [[ "$_u" == "Sputnik" || "$_u" == "sputnik" ]]; then
    echo "ERROR: hub-launch-kolya.sh refused user Sputnik" >&2
    exit 1
  fi
  # Kolya Mac OK; cloud Linux OK (no Darwin check failure above for Linux).
  if [[ "$_h" == *"${KOLYA_HOST_SUBSTR}"* ]]; then
    echo "hub-launch local host OK (Kolya)"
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

GATE=$'HARD GATE — exit 1 if not Kolya:\n1) hostname; scutil --get ComputerName; scutil --get LocalHostName; id -un\n2) bash scripts/require-kolya-host.sh  (must exit 0)\n3) If Air-2 / Sputnik_D / sputnik-d / no Kolya in hostname: STOP. No xcodebuild.\nFollow-up only: N8n finuchet-kolya (bc-2aca8b64-5fb6-4afa-8a6d-6562eb831c12). Do NOT create a new agent/chat.\nCursor worker: finuchet-kolya\n'

FULL_PROMPT="${GATE}

---
${PROMPT_TEXT}"

TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT

HTTP=$(curl -sS -o "$TMP" -w "%{http_code}" \
  "https://api.cursor.com/v1/agents/${FIXED_AGENT_ID}/runs" \
  -u "${KEY}:" \
  -H 'Content-Type: application/json' \
  -d "$(PROMPT_TEXT="$FULL_PROMPT" python3 -c '
import json,os
print(json.dumps({
  "prompt": {"text": os.environ["PROMPT_TEXT"]}
}))
')"
)

echo "HTTP=$HTTP"
echo "mode=follow-up"
echo "fixedAgentId=$FIXED_AGENT_ID"
echo "fixedAgentName=$FIXED_AGENT_NAME"
echo "machineName=$KOLYA_MACHINE_NAME"
python3 - <<'PY' "$TMP" "$FIXED_AGENT_ID"
import json,sys
path=sys.argv[1]
fixed=sys.argv[2]
d=json.load(open(path))
run=(d.get("run") or {})
agent_id=run.get("agentId") or d.get("agentId") or d.get("id") or fixed
run_id=run.get("id") or d.get("runId") or d.get("latestRunId")
print(f"agentId={agent_id}")
print(f"runId={run_id}")
print(f"url=https://cursor.com/agents/{agent_id}" if agent_id else "url=")
if agent_id and agent_id != fixed:
    print("WARN=unexpected agentId (expected fixed N8n finuchet-kolya)")
if not run_id:
    print("READY=no")
    print(open(path).read()[:800])
    sys.exit(1)
print("READY=yes")
print("createdNewAgent=no")
PY
