#!/usr/bin/env bash
# HARD GATE: EnglishOnSite xcodebuild ONLY on MacBook Air Kolya.
# If this is Air-2 / Sputnik / cloud / anything else → exit 1 immediately.
set -euo pipefail

HOST_S="$(hostname -s 2>/dev/null || true)"
HOST_F="$(hostname 2>/dev/null || true)"
USER_NAME="$(id -un 2>/dev/null || whoami || true)"
COMBINED="$(printf '%s %s' "$HOST_S" "$HOST_F" | tr '[:upper:]' '[:lower:]')"

die() {
  echo "ERROR: KOLYA_HOST_GUARD failed: $*" >&2
  echo "BUILD: SIM FAILED" >&2
  echo "PHONE_READY: NO" >&2
  echo "MACHINE: ${HOST_F:-$HOST_S}" >&2
  echo "GAPS: WRONG_MACHINE" >&2
  exit 1
}

# Explicit bans first — never continue (Air-2 renamed to sputnik-d / Sputnik_D)
case "$COMBINED" in
  *air-2*|*macbook-air-2*|*sputnik*) die "forbidden host Sputnik/Air-2 ($HOST_F)" ;;
esac
if [[ "${USER_NAME}" == "Sputnik" || "${USER_NAME}" == "sputnik" ]]; then
  die "forbidden user Sputnik on ${HOST_F:-$HOST_S}"
fi
if [[ "$(uname -s 2>/dev/null || echo unknown)" != "Darwin" ]]; then
  die "not Darwin ($(uname -s 2>/dev/null || echo unknown))"
fi

# Must be Kolya
case "$COMBINED" in
  *kolya*) ;;
  *) die "hostname must contain Kolya, got ${HOST_F:-$HOST_S}" ;;
esac

echo "KOLYA_HOST_OK host=${HOST_F:-$HOST_S} user=${USER_NAME}"
exit 0
