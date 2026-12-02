#!/usr/bin/env bash
# HARD GATE: EnglishOnSite xcodebuild ONLY on MacBook Air Kolya.
# Allow Kolya. Block only Sputnik_D / sputnik-d / Air-2 (and non-Darwin).
set -euo pipefail

HOST_S="$(hostname -s 2>/dev/null || true)"
HOST_F="$(hostname 2>/dev/null || true)"
COMPUTER_NAME="$(scutil --get ComputerName 2>/dev/null || true)"
LOCAL_HOST_NAME="$(scutil --get LocalHostName 2>/dev/null || true)"
USER_NAME="$(id -un 2>/dev/null || whoami || true)"
COMBINED="$(printf '%s %s %s %s' "$HOST_S" "$HOST_F" "$COMPUTER_NAME" "$LOCAL_HOST_NAME" | tr '[:upper:]' '[:lower:]' | tr '_' '-')"

die() {
  echo "ERROR: KOLYA_HOST_GUARD failed: $*" >&2
  echo "BUILD: SIM FAILED" >&2
  echo "PHONE_READY: NO" >&2
  echo "MACHINE: ${HOST_F:-$HOST_S}" >&2
  echo "COMPUTER_NAME: ${COMPUTER_NAME}" >&2
  echo "LOCAL_HOST_NAME: ${LOCAL_HOST_NAME}" >&2
  echo "GAPS: WRONG_MACHINE" >&2
  exit 1
}

# Explicit bans — Sputnik_D / Air-2 only (normalized: sputnik_d → sputnik-d)
case "$COMBINED" in
  *air-2*|*macbook-air-2*) die "forbidden host Air-2 ($HOST_F / $COMPUTER_NAME)" ;;
  *sputnik-d*|*sputnikd*) die "forbidden host Sputnik_D ($HOST_F / $COMPUTER_NAME)" ;;
esac
if [[ "${USER_NAME}" == "Sputnik" || "${USER_NAME}" == "sputnik" ]]; then
  die "forbidden user Sputnik on ${HOST_F:-$HOST_S}"
fi
if [[ "$(uname -s 2>/dev/null || echo unknown)" != "Darwin" ]]; then
  die "not Darwin ($(uname -s 2>/dev/null || echo unknown))"
fi

# Must be Kolya (ComputerName / hostname / LocalHostName)
case "$COMBINED" in
  *kolya*) ;;
  *) die "hostname must contain Kolya, got host=${HOST_F:-$HOST_S} computer=${COMPUTER_NAME} local=${LOCAL_HOST_NAME}" ;;
esac

echo "KOLYA_HOST_OK host=${HOST_F:-$HOST_S} computer=${COMPUTER_NAME} local=${LOCAL_HOST_NAME} user=${USER_NAME}"
exit 0
