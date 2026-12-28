#!/usr/bin/env bash
# ponytail — codebase map: what already exists, so "reuse first" costs no search.
#
# Lists the top-level functions, classes and exports of the project's source files, one line per
# folder, inside a character budget: `git ls-files` (or a short walk) plus a regex per language.
# Tests, generated and vendored files are skipped; shared code is listed first when the budget is tight.
#
# shortcut: regex, not a parser, and line-based: misses nested, dynamic and multi-line
# `export { … }` definitions; a tree-sitter index is the upgrade if the map ever needs to be exact.

SRC='\.(py|js|jsx|mjs|cjs|ts|tsx|go|rs|rb|java|kt|php|swift|cs)$'
SKIP_DIR='(^|/)(node_modules|\.git|dist|build|out|vendor|venv|\.venv|__pycache__|coverage|\.next|target|migrations|versions|fixtures|tests?|__tests__|spec)(/|$)'
SKIP_FILE='(^|/)(test_[^/]*|[^/]*(_test|\.test|\.spec|\.gen|\.min|\.d)\.[a-z]+)$'
# shellcheck disable=SC2016 # $ is a literal path character here
SAFE_PATH='^[][A-Za-z0-9_.@+$()/-]+$'

list_files() {
  local tracked
  tracked=$(git ls-files 2>/dev/null | head -n 20000)
  if [ -n "$tracked" ]; then
    printf '%s\n' "$tracked"
  else
    # No git, or an untracked folder inside a parent repo (git ls-files is then empty).
    find . -mindepth 1 -maxdepth 7 \( -name '.*' -o -name node_modules \) -prune -o -type f -print |
      sed 's|^\./||' | head -n 20000
  fi
}

files=()
while IFS= read -r f; do
  [ -f "$f" ] && [ ! -L "$f" ] && files+=("$f")
done < <(
  list_files | grep -E "$SAFE_PATH" | grep -E "$SRC" | grep -Ev "$SKIP_DIR" | grep -Ev "$SKIP_FILE" |
    head -n 4000 |
    awk '{ print (tolower($0) ~ /util|helper|lib|common|shared|service|component|hook|core|model|schema|api/ ? 0 : 1) "\t" $0 }' |
    sort -t "$(printf '\t')" -k1,1 -k2 | cut -f2-
)
[ ${#files[@]} -gt 0 ] || exit 0

LC_ALL=C awk -v budget="${PONYTAIL_MAP_CHARS:-2000}" '
  function name_of(s) {
    gsub(/^[ \t]+|[ \t]+$/, "", s)
    sub(/^type[ \t]+/, "", s)
    sub(/^[A-Za-z0-9_$]+[ \t]+as[ \t]+/, "", s)
    return s ~ /^[A-Za-z_$][A-Za-z0-9_$]*(\.[A-Za-z_$][A-Za-z0-9_$]*)?$/ ? s : ""
  }
  function add(k, raw,    parts, i, n, nm) {
    n = split(raw, parts, ",")
    for (i = 1; i <= n; i++) {
      nm = name_of(parts[i])
      if (nm == "" || substr(nm, 1, 1) == "_" || ((FILENAME, nm) in seen)) continue
      seen[FILENAME, nm] = 1
      found[k] = found[k] nm "\n"
    }
  }
  # Call right after a match(): every pattern ends with the name, so keep the trailing identifier.
  function took(k,    m) {
    m = substr($0, RSTART, RLENGTH); match(m, /[A-Za-z0-9_$.]+$/); add(k, substr(m, RSTART))
  }
  function finish(    dir, all) {
    all = found[1] found[2]
    split("", found)
    if (cur == "" || all == "") return
    dir = cur
    if (!sub(/\/[^\/]*$/, "", dir)) dir = "."
    if (!(dir in nfiles)) order[++ndirs] = dir
    perfile[dir, ++nfiles[dir]] = all
  }
  FNR == 1 {
    finish(); cur = FILENAME; used_chars = 0
    ext = FILENAME; sub(/.*\./, "", ext)
    lang = ext ~ /^(js|jsx|mjs|cjs|ts|tsx)$/ ? "js" : ext ~ /^(java|kt|swift|cs|php)$/ ? "jvm" : ext
  }
  { used_chars += length($0) + 1; if (used_chars > 65536) nextfile; sub(/\r$/, "") }
  # Cheap first test (a leading [ \t]* here costs 2.5x): outside rb/jvm a pattern starts with one of these words.
  lang != "rb" && lang != "jvm" && !/^(async|def|class|export|func|type|pub)/ { next }
  lang == "py" {
    if (match($0, /^(async[ \t]+)?def[ \t]+[A-Za-z][A-Za-z0-9_]*/)) took(1)
    if (match($0, /^class[ \t]+[A-Za-z][A-Za-z0-9_]*/)) took(2)
  }
  lang == "js" {
    if (match($0, /^export[ \t]+(default[ \t]+)?(async[ \t]+)?(function\*?|class|const|let|var|interface|type|enum)[ \t]+[A-Za-z_$][A-Za-z0-9_$]*/)) took(1)
    if ($0 ~ /^export[ \t]*\{[^}]*\}/) { m = $0; sub(/^export[ \t]*\{/, "", m); sub(/\}.*/, "", m); add(2, m) }
  }
  lang == "go" {
    if (match($0, /^func[ \t]+(\([^)]*\)[ \t]*)?[A-Z][A-Za-z0-9_]*/)) took(1)
    if (match($0, /^type[ \t]+[A-Z][A-Za-z0-9_]*/)) took(2)
  }
  lang == "rs" && match($0, /^pub[ \t]+(async[ \t]+)?(fn|struct|enum|trait|type)[ \t]+[A-Za-z0-9_]+/) { took(1) }
  lang == "rb" && match($0, /^[ \t]*(def|class|module)[ \t]+[A-Za-z][A-Za-z0-9_.]*/) { took(1) }
  lang == "jvm" && match($0, /^[ \t]*(public[ \t]+)?(static[ \t]+)?(final[ \t]+)?(class|interface|enum|record)[ \t]+[A-Za-z0-9_]+/) { took(1) }
  END {
    finish()
    used = 0; skipped = 0; out = ""
    for (d = 1; d <= ndirs; d++) {
      dir = order[d]
      # The first names say what a file is; in a folder of many files (a UI kit) one name each.
      per = nfiles[dir] > 8 ? 1 : 3
      split("", have); count = 0; list = ""
      for (f = 1; f <= nfiles[dir]; f++) {
        n = split(perfile[dir, f], names, "\n")
        for (i = 1; i < n && i <= per; i++) {
          if (names[i] in have) continue
          have[names[i]] = 1
          if (++count <= 30) list = list (count > 1 ? ", " : "") names[i]
        }
      }
      line = dir "/: " list (count > 30 ? ", ..." : "")
      if (used + length(line) > budget) { skipped++; continue }
      out = out "\n" line
      used += length(line) + 1
    }
    if (out == "") exit
    printf "Codebase map (what already exists; reuse it, read a file only when you need its details):%s", out
    if (skipped) printf "\n(%d more folders not listed)", skipped
    print ""
  }
' "${files[@]}"
