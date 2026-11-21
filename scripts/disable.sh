#!/usr/bin/env bash
# Disable (never uninstall) every package in a list, for user 0. Reversible with restore.sh.
#
# Usage:
#   export TV_HOST=192.168.1.50        # example only
#   scripts/disable.sh lists/A-ads-telemetry.txt
set -euo pipefail
source "$(dirname "$0")/common.sh"

LIST="${1:?usage: disable.sh <list.txt>}"
[ -r "$LIST" ] || { echo "cannot read $LIST" >&2; exit 1; }

while IFS= read -r line || [ -n "$line" ]; do
  line="${line%%#*}"                       # strip comments
  line="$(printf '%s' "$line" | tr -d '[:space:]')"
  [ -n "$line" ] || continue
  case "$line" in
    [A-Za-z_]*.*) ;;                       # bare package name
    *) echo "skipping invalid entry: $line" >&2; continue ;;
  esac
  echo "Disabling $line"
  tv shell pm disable-user --user 0 "$line"
done < "$LIST"

echo
echo "Done. Check what is disabled with:  adb -s $SERIAL shell pm list packages -d"
