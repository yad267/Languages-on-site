#!/usr/bin/env bash
# Hard gate: xcodebuild / iOS SIM only on MacBook Air Kolya — never Air-2 / Sputnik.
# Source or exec before any EnglishOnSite build.
set -euo pipefail

HOST="$(hostname -s 2>/dev/null || hostname || true)"
HOST_FQDN="$(hostname 2>/dev/null || true)"
USER_NAME="$(id -un 2>/dev/null || whoami || true)"
HOST_LC="$(printf '%s' "$HOST $HOST_FQDN" | tr '[:upper:]' '[:lower:]')"

# Allowed: MacBook-Air-Kolya / MacBook-Air-Kolya.local / *kolya*
ALLOWED=0
if printf '%s' "$HOST_LC" | grep -Eq 'kolya'; then
  ALLOWED=1
fi

# Forbidden explicitly
if printf '%s' "$HOST_LC" | grep -Eq 'air-2|macbook-air-2'; then
  ALLOWED=0
fi
if printf '%s' "$USER_NAME" | grep -Eqi '^sputnik$'; then
  ALLOWED=0
fi

if [[ "$ALLOWED" -ne 1 ]]; then
  echo "BUILD: SIM FAILED" >&2
  echo "TUTOR_ES_VERBS: FAIL" >&2
  echo "EN_REGRESSION: FAIL" >&2
  echo "PHONE_READY: NO" >&2
  echo "MACHINE: ${HOST_FQDN:-$HOST}" >&2
  echo "GAPS: WRONG_MACHINE — need MacBook-Air-Kolya; got host=${HOST_FQDN:-$HOST} user=${USER_NAME}" >&2
  exit 42
fi

echo "KOLYA_HOST_OK host=${HOST_FQDN:-$HOST} user=${USER_NAME}"
