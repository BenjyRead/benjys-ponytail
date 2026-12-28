#!/usr/bin/env bash
# ponytail — SessionStart: write the level flag, send the rules and the codebase map as context.
. "$(dirname "$0")/lib.sh"

read_input
# Compaction re-runs SessionStart in the same conversation: keep the live level, or stay off.
if [ "$(json_str source)" = compact ]; then
  mode=$(read_mode)
  mode=${mode:-off}
else
  mode=$(default_mode)
fi

if [ "$mode" = off ]; then
  clear_mode
  exit 0
fi
set_mode "$mode" 2>/dev/null

# The map gets 3 s, well inside the 15 s hook limit, so a stalled map never costs the rules.
# shortcut: a map slower than 3 s is dropped; a cached per-repo map would lift that.
map=
if [ "${PONYTAIL_MAP:-}" != 0 ] && tmp=$(mktemp 2>/dev/null); then
  bash "$HOOKS_DIR/map.sh" >"$tmp" 2>/dev/null &
  pid=$!
  (sleep 3; kill "$pid") >/dev/null 2>&1 &
  killer=$!
  wait "$pid" 2>/dev/null && map=$(cat "$tmp")
  kill "$killer" 2>/dev/null
  rm -f "$tmp"
fi

rules "$mode"
[ -z "$map" ] || printf '\n\n%s' "$map"
