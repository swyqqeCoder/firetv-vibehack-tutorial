#!/usr/bin/env bash
# Shared ADB connection helper for the tutorial scripts.
# Do NOT put a real TV IP in this file. Export it in your shell instead:
#     export TV_HOST=192.168.1.50      # example only - use your own TV's address
set -euo pipefail

: "${TV_HOST:?Set TV_HOST to the IP address of your Fire TV, e.g. export TV_HOST=192.168.1.50}"

case "$TV_HOST" in
  *:*) SERIAL="$TV_HOST" ;;
  *)   SERIAL="$TV_HOST:5555" ;;
esac

adb connect "$SERIAL" >/dev/null 2>&1 || true

# Run an adb command against this TV, e.g.  tv shell pm list packages -3
tv() { adb -s "$SERIAL" "$@"; }
