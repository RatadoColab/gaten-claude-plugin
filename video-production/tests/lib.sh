#!/usr/bin/env bash
# Shared helpers for the video-production tests.
# Every check is written as: assert "<description>" <command...>
# A negative check wraps the command: assert "<description>" must_fail <command...>
# Only the assert form is counted by check-assertions.sh, so negative checks use it too.

set -u

VP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO_ROOT="$(cd "$VP_DIR/.." && pwd)"
T_PASS=0
T_FAIL=0
T_TMP=$(mktemp -d "${TMPDIR:-/tmp}/vp-test.XXXXXX")

# Removes the per-test temporary directory (guarded against an empty variable)
cleanup_tmp() {
  case "${T_TMP:-}" in
    */vp-test.*) rm -rf -- "${T_TMP:?}" ;;
  esac
}
trap cleanup_tmp EXIT
# Anything a test writes by a relative path lands in its temporary folder, never in the checkout
cd "$T_TMP" || exit 1

# Runs a command; counts and reports it as passed when it exits 0
assert() {
  local desc="$1"
  shift
  local out
  if out=$("$@" 2>&1); then
    T_PASS=$((T_PASS + 1))
    echo "  ok - $desc"
  else
    T_FAIL=$((T_FAIL + 1))
    echo "  FALHOU - $desc"
    if [ -n "$out" ]; then
      printf '%s\n' "$out" | tail -n 8 | sed 's/^/      /'
    fi
  fi
  return 0
}

# Inverts a command: succeeds only when the command fails
must_fail() {
  if "$@"; then
    echo "esperado falhar, mas passou: $*"
    return 1
  fi
  return 0
}

# Succeeds only when the command exits with the given code (a negative check that cannot
# pass by accident with "command not found" or a usage error)
fails_with() {
  local want="$1" rc
  shift
  case "$want" in
    ''|*[!0-9]*) echo "fails_with: código esperado inválido: $want"; return 1 ;;
  esac
  "$@"
  rc=$?
  if [ "$rc" -ne "$want" ]; then
    echo "esperado sair $want, saiu $rc: $*"
    return 1
  fi
  return 0
}

# Succeeds when two strings are equal; prints both otherwise
equals() {
  if [ "$1" = "$2" ]; then
    return 0
  fi
  printf 'esperado: %s\nobtido:   %s\n' "$2" "$1"
  return 1
}

# Succeeds when the text given as first argument contains the fixed string given as second
contains() {
  case "$1" in
    *"$2"*) return 0 ;;
  esac
  printf 'texto sem "%s":\n%s\n' "$2" "$1"
  return 1
}

# Prints a directory with links to every executable of the current PATH except the named ones,
# so a test can run with a tool truly absent (bash and coreutils stay available)
path_without() {
  local dir d f name skip x
  dir=$(mktemp -d "$T_TMP/path.XXXXXX")
  local IFS=:
  for d in $PATH; do
    [ -d "$d" ] || continue
    for f in "$d"/*; do
      [ -x "$f" ] && [ ! -d "$f" ] || continue
      name=${f##*/}
      [ -e "$dir/$name" ] && continue
      skip=0
      for x in "$@"; do
        [ "$name" = "$x" ] && skip=1
      done
      [ "$skip" -eq 1 ] || ln -s "$f" "$dir/$name"
    done
  done
  printf '%s\n' "$dir"
}

# Prints the summary and exits 1 when any assert failed (or when none ran)
finish() {
  echo "$T_PASS ok, $T_FAIL falharam"
  if [ "$T_FAIL" -gt 0 ] || [ "$T_PASS" -eq 0 ]; then
    exit 1
  fi
  exit 0
}

# Runs the named cases (functions case_<name>), or every case of the list when no name is given
run_cases() {
  local all="$1"
  shift
  local list="${*:-$all}"
  local c
  for c in $list; do
    if ! declare -F "case_$c" >/dev/null; then
      echo "  FALHOU - caso desconhecido: $c"
      T_FAIL=$((T_FAIL + 1))
      continue
    fi
    echo "# $c"
    "case_$c"
  done
  finish
}
