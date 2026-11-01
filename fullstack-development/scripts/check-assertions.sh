#!/usr/bin/env bash
# Phase-closing sweep: compares the assertion and skip counts of every test file with the phase baseline.
# Usage: bash scripts/check-assertions.sh [--snapshot] <.pipelines/<slug> directory>
#   --snapshot  writes <dir>/baseline/assertions.txt ("<path> <assertions> <skips>" per line) and exits 0
#   (default)   compares against it; exit 1 when a file lost assertions, gained skips or disappeared,
#               unless its path is authorized in the PLAN.md row "Enfraquecer oráculo"

set -u

# Loads the shared helpers (counters, test file patterns, authorization)
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/hooks/pipeline-common.sh"

mode=compare
if [ "${1:-}" = "--snapshot" ]; then mode=snapshot; shift; fi
dir="${1:-}"
[ -d "$dir" ] || { echo "ERRO: informe o diretório .pipelines/<slug>"; exit 2; }
dir=$(cd "$dir" && pwd)
plan="$dir/PLAN.md"
root=$(cd "$dir/../.." && pwd)
base="$dir/baseline/assertions.txt"

# Lists the test files of the project, relative to the root (git-aware, falling back to find)
list_tests() {
  local f
  if git -C "$root" rev-parse --show-toplevel >/dev/null 2>&1; then
    git -C "$root" ls-files -co --exclude-standard
  else
    (cd "$root" && find . -type f -not -path './.git/*' -not -path './node_modules/*' -not -path './vendor/*' -not -path './.pipelines/*' | sed 's|^\./||')
  fi | while IFS= read -r f; do
    is_test_file "$f" && [ -f "$root/$f" ] && printf '%s\n' "$f"
  done
}

if [ "$mode" = snapshot ]; then
  mkdir -p "$dir/baseline"
  : > "$base"
  list_tests | while IFS= read -r f; do
    printf '%s %s %s\n' "$f" "$(count_assertions < "$root/$f")" "$(count_skips < "$root/$f")" >> "$base"
  done
  echo "Linha de base gravada: $(wc -l < "$base" | tr -d ' ') arquivos de teste em $base"
  exit 0
fi

[ -f "$base" ] || { echo "ERRO: linha de base ausente ($base); rode com --snapshot no início da fase"; exit 2; }

status=0
while IFS= read -r line; do
  [ -n "$line" ] || continue
  # Path may contain spaces: the last two fields are the counts
  f="${line% * *}"; counts="${line#"$f" }"; b_assert="${counts%% *}"; b_skip="${counts##* }"
  path_authorized "$f" "$plan" && continue
  if [ ! -f "$root/$f" ]; then
    echo "FALHA: $f removido (linha de base: $b_assert assertivas)"; status=1; continue
  fi
  c_assert=$(count_assertions < "$root/$f"); c_skip=$(count_skips < "$root/$f")
  if [ "$c_assert" -lt "$b_assert" ]; then
    echo "FALHA: $f perdeu assertivas ($b_assert → $c_assert)"; status=1
  fi
  if [ "$c_skip" -gt "$b_skip" ]; then
    echo "FALHA: $f ganhou skips ($b_skip → $c_skip)"; status=1
  fi
done < "$base"

[ "$status" -eq 0 ] && echo "OK: nenhum arquivo de teste perdeu assertivas ou ganhou skips"
exit "$status"
