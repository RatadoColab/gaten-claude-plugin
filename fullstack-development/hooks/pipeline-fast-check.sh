#!/usr/bin/env bash
# PostToolUse hook (matcher: Write|Edit|MultiEdit): while a pipeline is active, runs a fast local check on the
# edited code file (syntax or format) and, for test files, compares the assertion count with the phase baseline.
# Reports facts through additionalContext, once per file until it passes again. Requires jq; silent otherwise.

command -v jq >/dev/null 2>&1 || exit 0

# Loads the shared helpers (active pipeline detection, counters)
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/pipeline-common.sh"

input=$(cat)
path=$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty' 2>/dev/null)
[ -n "$path" ] || exit 0
[ -f "$path" ] || exit 0

# Extension filter first: pipeline files and docs exit immediately; only code files get the local check,
# while any test file (including .ts/.tsx/.jsx) still reaches the assertion backstop below
case "$path" in
  */.pipelines/*) exit 0 ;;
esac
code=0
case "$path" in
  *.php|*.py|*.js|*.mjs|*.cjs|*.go|*.dart|*.kt|*.kts) code=1 ;;
esac
if [ "$code" -eq 0 ] && ! is_test_file "$path"; then exit 0; fi

root=$(find_root)
plans=$(active_plans "$root")
[ -n "$plans" ] || exit 0
plan=$(printf '%s\n' "$plans" | head -n 1)
pdir=$(dirname "$plan")
slug=$(basename "$pdir")
rel="${path#"$root"/}"

# Runs a command under a 10 s limit when timeout exists; status 124 (limit hit) is treated by callers as silence
limited() {
  if command -v timeout >/dev/null 2>&1; then timeout 10 "$@"; else "$@"; fi
}

# Runs the checker for the file type; prints the tool output and returns its status (127 when no tool is available)
run_check() {
  case "$1" in
    *.php)  command -v php >/dev/null 2>&1 || return 127; limited php -l "$1" 2>&1 ;;
    *.py)   command -v python3 >/dev/null 2>&1 || return 127
            limited python3 -c 'import ast,sys; ast.parse(open(sys.argv[1], encoding="utf-8").read(), sys.argv[1])' "$1" 2>&1 ;;
    *.js|*.mjs|*.cjs) command -v node >/dev/null 2>&1 || return 127; limited node --check "$1" 2>&1 ;;
    *.go)   command -v gofmt >/dev/null 2>&1 || return 127
            local out; out=$(limited gofmt -l "$1" 2>&1); local st=$?
            [ -n "$out" ] && { printf 'gofmt -l lista: %s\n' "$out"; return 1; }
            return $st ;;
    *.dart) command -v dart >/dev/null 2>&1 || return 127
            limited dart format --output=none --set-exit-if-changed "$1" 2>&1 ;;
    *.kt|*.kts) command -v ktlint >/dev/null 2>&1 || return 127; limited ktlint "$1" 2>&1 ;;
  esac
}

state="$pdir/baseline/fast-check.state"
messages=""

output=$(run_check "$path"); status=$?
case "$status" in
  0|127|124) # passed, tool missing or time limit: clear the warned mark, stay silent
    if [ -f "$state" ]; then
      grep -vxF -- "$rel" "$state" > "$state.tmp" 2>/dev/null; mv "$state.tmp" "$state" 2>/dev/null
    fi ;;
  *) # failed: warn once per file until it passes again
    if ! grep -qxF -- "$rel" "$state" 2>/dev/null; then
      mkdir -p "$pdir/baseline" 2>/dev/null
      printf '%s\n' "$rel" >> "$state"
      messages="pipeline $slug: a verificação rápida falhou em $rel: $(printf '%s' "$output" | tail -n 3 | head -c 500)"
    fi ;;
esac

# Backstop for test files: assertion count against the phase baseline
base="$pdir/baseline/assertions.txt"
if is_test_file "$path" && [ -f "$base" ]; then
  # Exact path match at the start of the line (a path may be a suffix of another one)
  base_assert=$(awk -v p="$rel" 'index($0, p " ") == 1 { n = split($0, a, " "); print a[n-1]; exit }' "$base")
  if [ -n "$base_assert" ]; then
    cur_assert=$(count_assertions < "$path")
    if [ "$cur_assert" -lt "$base_assert" ]; then
      note="pipeline $slug: $rel tem $cur_assert assertivas; a linha de base da fase registra $base_assert."
      messages="${messages:+$messages }$note"
    fi
  fi
fi

[ -n "$messages" ] && jq -n --arg m "$messages" '{hookSpecificOutput:{hookEventName:"PostToolUse",additionalContext:$m}}'
exit 0
