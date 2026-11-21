#!/usr/bin/env bash
# Re-enable every package in a list. Pass the SAME list you disabled.
#
# Usage:
#   export TV_HOST=192.168.1.50        # example only
#   scripts/restore.sh lists/A-ads-telemetry.txt
set -euo pipefail
source "$(dirname "$0")/common.sh"

LIST="${1:?usage: restore.sh <list.txt>}"
[ -r "$LIST" ] || { echo "cannot read $LIST" >&2; exit 1; }

while IFS= read -r line || [ -n "$line" ]; do
  line="${line%%#*}"
  line="$(printf '%s' "$line" | tr -d '[:space:]')"
  [ -n "$line" ] || continue
  case "$line" in
    [A-Za-z_]*.*) ;;
    *) echo "skipping invalid entry: $line" >&2; continue ;;
  esac
  echo "Enabling $line"
  tv shell pm enable --user 0 "$line"
done < "$LIST"

echo
echo "Done. Check with:  adb -s $SERIAL shell pm list packages -d"
