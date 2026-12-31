#!/usr/bin/env bash
# Pipeline tool (D4): decides the end-to-end cases of a skill from the skill-creator workspaces.
# For each run-K of with_skill in the newest iteration (or the one asked for), runs check-evals.sh
# on run-K/inputs/edit/ and writes run-K/checks.txt while the source files listed in
# run-K/inputs.sha256 are all there, or when no checks.txt exists yet; once the sources were
# deleted after the phase (D12), reads the checks.txt kept from before and never overwrites it. A case needs exactly 3 runs (run-1 to run-3),
# or 2 with --runs 2 (D78), and passes with 2 or more approved.
# Usage: bash check-e2e.sh <skill> <id> [--iteration <name>] [--runs 2|3]
#        bash check-e2e.sh <skill> --all [--iteration <name>] [--runs 2|3]
#        bash check-e2e.sh --all [--iteration <name>] [--runs 2|3]
# Workspace layout: <workspaces>/<skill>/iteration-<N>/eval-<id>/with_skill/run-<K>/
#   (workspaces = $VP_WORKSPACES or video-production/evals/workspaces; evals.json files in
#   $VP_EVALS_DIR or video-production/evals/skills/<skill>/evals.json). A run with skipped.txt
#   is "pulado" and makes the case fail.
# Exit: 0 every case passed, 1 a case failed or was skipped, 2 invalid usage, missing iteration or case.

set -u

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
ws="${VP_WORKSPACES:-$repo/video-production/evals/workspaces}"
evals_dir="${VP_EVALS_DIR:-$repo/video-production/evals/skills}"
check_evals="$repo/video-production/scripts/check-evals.sh"

skill=""; id=""; all=0; iteration=""; npos=0; need=3
while [ $# -gt 0 ]; do
  case "$1" in
    --all) all=1; shift ;;
    --iteration) [ $# -ge 2 ] && [ -n "$2" ] || { echo "ERRO: --iteration exige um nome"; exit 2; }; iteration="$2"; shift 2 ;;
    --runs) case "${2:-}" in 2|3) need="$2"; shift 2 ;; *) echo "ERRO: --runs aceita 2 ou 3"; exit 2 ;; esac ;;
    -*) echo "ERRO: opção inválida: $1"; exit 2 ;;
    *) npos=$((npos + 1))
       case "$npos" in 1) skill="$1" ;; 2) id="$1" ;; *) echo "ERRO: argumento a mais: $1"; exit 2 ;; esac
       shift ;;
  esac
done
if { [ "$all" -eq 1 ] && [ "$npos" -gt 1 ]; } || { [ "$all" -eq 0 ] && [ "$npos" -ne 2 ]; }; then
  echo "uso: check-e2e.sh <skill> <id> | <skill> --all | --all [--iteration <nome>] [--runs 2|3]"; exit 2
fi

# Prints the iteration folder of a skill: the one asked for, or the highest number
iteration_dir() {
  local base="$ws/$1" name d n best=-1 bestdir=""
  if [ -n "$iteration" ]; then
    case "$iteration" in iteration-*) name="$iteration" ;; *) name="iteration-$iteration" ;; esac
    [ -d "$base/$name" ] && { printf '%s\n' "$base/$name"; return 0; }
    return 1
  fi
  for d in "$base"/iteration-*; do
    [ -d "$d" ] || continue
    n="${d##*/iteration-}"
    case "$n" in ''|*[!0-9]*) continue ;; esac
    if [ "$n" -gt "$best" ]; then best="$n"; bestdir="$d"; fi
  done
  [ -n "$bestdir" ] || return 1
  printf '%s\n' "$bestdir"
}

# Prints the case ids of an evals.json, one per line; fails on an unreadable file or no case
case_ids() {
  python3 -I -c 'import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
ids = [str(c.get("id")) for c in d.get("evals", []) if isinstance(c, dict)] if isinstance(d, dict) else []
print("\n".join(ids))
sys.exit(0 if ids else 1)' "$1" 2>/dev/null
}

# Succeeds when every source file listed in run-K/inputs.sha256 is still in run-K/inputs/
sources_present() {
  local r="$1" line name
  [ -d "$r/inputs" ] || return 1
  [ -f "$r/inputs.sha256" ] || return 0
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    name="${line#* }"; name="${name# }"; name="${name#\*}"
    [ -f "$r/inputs/$name" ] || return 1
  done < "$r/inputs.sha256"
  return 0
}

# Decides one case; prints the runs and the verdict; returns 0, 1 or 2
check_case() {
  local sk="$1" cid="$2" evals="$evals_dir/$1/evals.json" itdir runs r rc total=0 approved=0 skipped=0
  [ -f "$evals" ] || { echo "ERRO: $evals não existe"; return 2; }
  case_ids "$evals" | grep -qxF -- "$cid" || { echo "ERRO: caso $cid não está em $evals (ou o arquivo é inválido)"; return 2; }
  itdir=$(iteration_dir "$sk") || { echo "ERRO: iteração ${iteration:-mais recente} ausente em $ws/$sk"; return 2; }
  runs="$itdir/eval-$cid/with_skill"
  [ -d "$runs" ] || { echo "ERRO: $runs não existe"; return 2; }
  local extra
  extra=$(cd "$runs" && for x in run-*; do [ -d "$x" ] || continue; case "${x#run-}" in 1|2) continue ;; 3) [ "$need" -eq 3 ] && continue ;; esac; printf '%s ' "$x"; done)
  if [ -n "$extra" ]; then
    echo "$sk $cid: execuções além de run-1 a run-$need em ${itdir##*/}: $extra(são exigidas exatamente $need)"; return 1
  fi
  for r in 1 2 3; do
    r="$runs/run-$r"
    [ -d "$r" ] || continue
    total=$((total + 1))
    if [ -f "$r/skipped.txt" ]; then
      skipped=$((skipped + 1))
      echo "$sk $cid ${r##*/}: pulado: $(head -n 1 "$r/skipped.txt")"
      continue
    fi
    rc=""
    if [ -f "$r/checks.txt" ] && ! sources_present "$r"; then
      rc=$(sed -n 's/^# exit=\([0-9]*\)$/\1/p' "$r/checks.txt" | tail -n 1)
    fi
    if [ -z "$rc" ]; then
      bash "$check_evals" "$evals" "$cid" "$r/inputs/edit" > "$r/checks.txt" 2>&1
      rc=$?
      printf '# exit=%s\n' "$rc" >> "$r/checks.txt"
    fi
    if [ "$rc" -eq 0 ]; then
      approved=$((approved + 1)); echo "$sk $cid ${r##*/}: aprovada"
    else
      echo "$sk $cid ${r##*/}: reprovada (check-evals saiu $rc)"
      grep -E '^(FAIL|ERRO)' "$r/checks.txt" | head -n 5 | sed 's/^/    /'
    fi
  done
  if [ "$skipped" -gt 0 ]; then
    echo "$sk $cid: caso pulado em ${itdir##*/} ($skipped execução(ões))"; return 1
  fi
  if [ "$total" -lt "$need" ]; then
    echo "$sk $cid: só $total execução(ões) em ${itdir##*/} (são necessárias $need)"; return 1
  fi
  if [ "$approved" -ge 2 ]; then
    echo "$sk $cid: $approved/$total aprovadas em ${itdir##*/} → OK"; return 0
  fi
  echo "$sk $cid: $approved/$total aprovadas em ${itdir##*/} → FALHA"; return 1
}

status=0
pairs=""
if [ "$all" -eq 1 ]; then
  if [ -n "$skill" ]; then skills="$skill"; else skills=$(cd "$evals_dir" 2>/dev/null && ls -d */ 2>/dev/null | tr -d /); fi
  [ -n "$skills" ] || { echo "ERRO: nenhuma skill em $evals_dir"; exit 2; }
  for sk in $skills; do
    [ -f "$evals_dir/$sk/evals.json" ] || { echo "ERRO: $evals_dir/$sk/evals.json não existe"; exit 2; }
    ids=$(case_ids "$evals_dir/$sk/evals.json") || { echo "ERRO: $evals_dir/$sk/evals.json inválido ou sem casos"; exit 2; }
    for cid in $ids; do pairs="$pairs $sk/$cid"; done
  done
  [ -n "$pairs" ] || { echo "ERRO: nenhum caso encontrado"; exit 2; }
else
  pairs="$skill/$id"
fi

for p in $pairs; do
  check_case "${p%%/*}" "${p#*/}"
  rc=$?
  if [ "$rc" -eq 2 ]; then exit 2; fi
  [ "$rc" -eq 0 ] || status=1
done
exit "$status"
