#!/usr/bin/env bash
# Shared helpers for the pipeline hooks and scripts. Meant to be sourced; defines functions only
# and has no side effects when loaded.

# Prints the project root, falling back to the enclosing git repository when .pipelines/ is not local
find_root() {
  local root="${CLAUDE_PROJECT_DIR:-$PWD}" git_root
  if [ ! -d "$root/.pipelines" ]; then
    git_root=$(git -C "$root" rev-parse --show-toplevel 2>/dev/null) && [ -d "$git_root/.pipelines" ] && root="$git_root"
  fi
  printf '%s\n' "$root"
}

# Prints the PLAN.md path of every active pipeline (gate approved, outside history/); argument: project root
active_plans() {
  local root="${1:-$(find_root)}" plan
  [ -d "$root/.pipelines" ] || return 0
  find "$root/.pipelines" -maxdepth 2 -name PLAN.md -not -path "*/history/*" 2>/dev/null |
  while IFS= read -r plan; do
    # Tolerates the legacy form "Portão aprovado em:" besides "Portão: aprovado em"
    grep -qiE '^Portão:?[[:space:]]+aprovado' "$plan" && printf '%s\n' "$plan"
  done
}

# Counts assertion-like calls in text read from stdin (occurrences, not lines): assertX( and assert.X(,
# bare "assert expr" (pytest), expect(, shouldX(, verify(, require.X( and t.Error/t.Fatal( calls
count_assertions() {
  grep -oiE '(^|[^a-z_])(assert[a-z_.]*[[:space:]]*\(|assert[[:space:]]+[^=[:space:]]|expect[[:space:]]*\(|should[a-z_]*[[:space:]]*\(|verify[[:space:]]*\(|require\.[a-z]+[[:space:]]*\(|t\.(Error|Fatal)[a-z]*[[:space:]]*\()' | wc -l | tr -d ' '
}

# Counts markers that neutralize a test (skip, ignore, disable, pending) in text read from stdin;
# the leading boundary keeps "exit(" from matching "xit("
count_skips() {
  grep -oiE '(^|[^a-z_])(xit\(|xdescribe|xtest\(|markTest(Skipped|Incomplete)|@skip|@unittest\.skip|[a-z]+\.skip\(|[a-z]+\.skipTest\(|skipif|pytest\.skip|t\.Skip[a-z]*|#\[ignore\]|@Ignore|@Disabled|pending\()' | wc -l | tr -d ' '
}

# Returns success when the given path looks like a test file (PHP, Go, Python, JS/TS, Kotlin, Dart)
is_test_file() {
  case "$1" in
    *Test.php|*/tests/*.php|tests/*.php) return 0 ;;
    *_test.go) return 0 ;;
    */test_*.py|test_*.py|*_test.py|*/tests/*|tests/*) return 0 ;;
    *.test.*|*.spec.*|*/__tests__/*|__tests__/*) return 0 ;;
    */src/test/*|*/src/androidTest/*|*Test.kt) return 0 ;;
    */test/*_test.dart|test/*_test.dart) return 0 ;;
  esac
  return 1
}

# Prints the globs authorized to weaken the oracle, one per line, read from the PLAN.md authorization row;
# only backtick-quoted globs before " — motivo:" count, so a row without backticks authorizes nothing.
# Everything after the label cell is scanned, so tables with extra columns (| item | sim | glob |) work too
authorized_globs() {
  local plan="$1"
  [ -f "$plan" ] || return 0
  # "or.{1,2}culo" matches the accented word in both UTF-8 and byte (C) locales
  grep -iE '^\|[[:space:]]*Enfraquecer or.{1,2}culo[[:space:]]*\|' "$plan" |
    sed 's/ — motivo:.*//' |
    sed -E 's/^\|[^|]*\|//' |
    grep -o '`[^`]*`' |
    tr -d '`'
}

# Returns success when the path (relative to the root) matches an authorized glob of the given PLAN.md
path_authorized() {
  local rel="$1" plan="$2" g
  while IFS= read -r g; do
    [ -n "$g" ] || continue
    # shellcheck disable=SC2254
    case "$rel" in $g) return 0 ;; esac
  done < <(authorized_globs "$plan")
  return 1
}
