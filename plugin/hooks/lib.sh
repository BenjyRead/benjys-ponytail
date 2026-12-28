# ponytail — shared helpers, sourced by the hook scripts. Plain bash 3.2: macOS, Linux, Git Bash.

HOOKS_DIR=$(dirname "${BASH_SOURCE[0]}")
CLAUDE_DIR=${CLAUDE_CONFIG_DIR:-$HOME/.claude}
DEFAULT_FILE=${XDG_CONFIG_HOME:-$HOME/.config}/ponytail/default
SHARED_FLAG=$CLAUDE_DIR/.ponytail-active

# Only a known level counts: callers echo the value into the model's context.
norm_mode() {
  local m
  m=$(printf '%s' "$1" | tr -d '[:space:]' | tr '[:upper:]' '[:lower:]')
  case $m in off|lite|full|ultra) printf '%s' "$m" ;; esac
}

read_file() { [ -f "$1" ] && cat "$1" 2>/dev/null; }

default_mode() {
  local m
  m=$(norm_mode "${PONYTAIL_DEFAULT_MODE:-}")
  [ -n "$m" ] || m=$(norm_mode "$(read_file "$DEFAULT_FILE")")
  printf '%s' "${m:-full}"
}

# Publish a complete file by name: a reader never sees a half-written flag.
write_flag() {
  local tmp
  mkdir -p "$(dirname "$1")" && tmp=$(umask 077 && mktemp "$1.XXXXXX") || return 1
  printf '%s' "$2" >"$tmp" && mv -f "$tmp" "$1" && return 0
  rm -f "$tmp"
  return 1
}

# The live level is kept per project, so sessions in different repos don't overwrite each other.
# shortcut: sessions in the SAME repo still share one level, and the band reads the shared flag.
PROJECT_FLAG=
project_dir=$(printf '%s' "${CLAUDE_PROJECT_DIR:-}" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//; s|\(.\)/*$|\1|')
if [ -n "$project_dir" ]; then
  if command -v sha256sum >/dev/null 2>&1; then
    hash=$(printf '%s' "$project_dir" | sha256sum)
  else
    hash=$(printf '%s' "$project_dir" | shasum -a 256)
  fi
  PROJECT_FLAG=$CLAUDE_DIR/ponytail-modes/${hash%% *}
fi

# The shared flag is still written, for the band.
set_mode() {
  [ -z "$PROJECT_FLAG" ] || write_flag "$PROJECT_FLAG" "$1"
  write_flag "$SHARED_FLAG" "$1"
}
clear_mode() { rm -f "$PROJECT_FLAG" "$SHARED_FLAG"; }
read_mode() { norm_mode "$(read_file "${PROJECT_FLAG:-$SHARED_FLAG}")"; }

# Hook payload on stdin. Never hang the session: give up after 1 s.
INPUT=
read_input() { IFS= read -r -d '' -t 1 INPUT || true; }

# shortcut: a regex, not a JSON parser; fine for the flat string keys Claude Code sends.
json_str() {
  local re='"'"$1"'"[[:space:]]*:[[:space:]]*"(([^"\\]|\\.)*)"'
  [[ $INPUT =~ $re ]] && printf '%s' "${BASH_REMATCH[1]}"
}

# SKILL.md is the only copy of the rules: drop the frontmatter and the other levels' table rows.
rules() {
  printf 'PONYTAIL MODE ACTIVE — level: %s' "$1"
  [ -f "$HOOKS_DIR/../skills/ponytail/SKILL.md" ] || return 0
  printf '\n\n'
  awk -v mode="$1" '
    { sub(/\r$/, "") }
    NR == 1 && $0 == "---" { fm = 1; next }
    fm == 1 { if ($0 ~ /---/) fm = 2; next }
    fm == 2 { if ($0 ~ /^[ \t]*$/) next; fm = 0 }
    match($0, /^\|[ \t]*\*\*[^*]+\*\*[ \t]*\|/) {
      label = tolower($0); sub(/^\|[ \t]*\*\*[ \t]*/, "", label); sub(/[ \t]*\*\*.*/, "", label)
      if (label ~ /^(off|lite|full|ultra)$/ && label != mode) next
    }
    { print }
  ' "$HOOKS_DIR/../skills/ponytail/SKILL.md"
}
