#!/usr/bin/env bash
# Checks that every acceptance criterion of a PLAN.md or phase spec has an executable "Prova:" line.
# Usage: bash scripts/check-proofs.sh [--run] [--allow-manual] <PLAN.md or phases/NN-*.md>
#   A criterion is a checkbox line ("- [ ] ..." or "- [x] ...") and its proof must appear in the lines
#   that follow it, before the next criterion or blank line: "Prova: `<command>` → <expectation>".
#   "Prova: manual — <script>" is accepted only in homologation files (name containing "homolog" or a line
#   "Tipo: homologação") or with --allow-manual; in a homologation file the criterion must also be listed
#   under (after) the first "Não exercitado" mention in the same file, on a line other than the criterion.
#   --run  executes each proof command (bash -c, current directory, stdin closed, 120 s limit when timeout
#          exists) and fails on an unexpected exit status: 0 by default, or the number when the text after
#          the command says "exit N". A slow proof declares its own limit after the command with
#          "limite: N s" (capped at 1800 s). Only run specs the user approved.
# Exit: 0 all criteria proven, 1 a criterion lacks proof or a proof failed, 2 usage error.

set -u

# Upper bound for a per-proof "limite: N s" declaration (seconds)
max_limit=1800

run=0; allow_manual=0
while [ $# -gt 0 ]; do
  case "$1" in
    --run) run=1; shift ;;
    --allow-manual) allow_manual=1; shift ;;
    *) break ;;
  esac
done
file="${1:-}"
[ -f "$file" ] || { echo "ERRO: informe o arquivo a verificar"; exit 2; }

# Homologation files may use manual proofs
homolog=0
case "$(basename "$file")" in *homolog*) homolog=1 ;; esac
grep -qiE '^[[:space:]>*-]*Tipo[*:[:space:]]+homologa' "$file" && homolog=1

status=0
total=0
crit=""
crit_line=0
proof=""

# Succeeds when the current criterion text also appears in the file after the first "Não exercitado" mention
listed_as_unexercised() {
  local key marker
  key=$(printf '%s' "$crit" | cut -c1-40)
  marker=$(grep -niE 'n[ãa]o exercitado' "$file" | head -n 1 | cut -d: -f1)
  [ -n "$marker" ] || return 1
  tail -n +"$marker" "$file" | grep -nF -- "$key" |
    awk -F: -v cl="$crit_line" -v m="$marker" '{ if (m + $1 - 1 != cl) found = 1 } END { exit !found }'
}

# Evaluates the criterion collected so far (called when the next one starts and at the end of the file)
finish() {
  [ -n "$crit" ] || return 0
  total=$((total + 1))
  if [ -z "$proof" ]; then
    echo "SEM PROVA (linha $crit_line): $crit"; status=1
  elif printf '%s' "$proof" | grep -qiE '^Prova:[[:space:]]*manual'; then
    if [ "$homolog" -eq 0 ] && [ "$allow_manual" -eq 0 ]; then
      echo "PROVA MANUAL fora de homologação (linha $crit_line): $crit"; status=1
    elif [ "$homolog" -eq 1 ] && ! listed_as_unexercised; then
      echo "PROVA MANUAL fora da lista 'Não exercitado' (linha $crit_line): $crit"; status=1
    fi
  elif [ "$run" -eq 1 ]; then
    cmd=$(printf '%s' "$proof" | sed -n 's/^Prova:[[:space:]]*`\([^`]*\)`.*/\1/p')
    if [ -z "$cmd" ]; then
      echo "SEM COMANDO entre crases (linha $crit_line): $crit"; status=1
    else
      want=0
      # Only the text after the closing backtick states the expectation
      tail_text=$(printf '%s' "$proof" | sed -n 's/^Prova:[[:space:]]*`[^`]*`\(.*\)$/\1/p')
      exp=$(printf '%s' "$tail_text" | grep -oiE 'exit [1-9][0-9]*' | head -n 1 | awk '{print $2}')
      [ -n "$exp" ] && want="$exp"
      # Optional per-proof time limit ("limite: N s"), capped at max_limit; default stays 120 s
      limit=120
      lim=$(printf '%s' "$tail_text" | grep -oiE 'limite:[[:space:]]*[0-9]+[[:space:]]*s' | head -n 1 | grep -oE '[0-9]+')
      [ -n "$lim" ] && limit="$lim"
      [ "$limit" -gt "$max_limit" ] && limit="$max_limit"
      if command -v timeout >/dev/null 2>&1; then
        timeout "$limit" bash -c "$cmd" >/dev/null 2>&1 </dev/null; got=$?
      else
        bash -c "$cmd" >/dev/null 2>&1 </dev/null; got=$?
      fi
      if [ "$got" -ne "$want" ]; then
        echo "PROVA FALHOU (linha $crit_line, exit $got, esperado $want): $crit"; status=1
      fi
    fi
  fi
  crit=""; proof=""
}

n=0
while IFS= read -r line || [ -n "$line" ]; do
  n=$((n + 1))
  if printf '%s' "$line" | grep -qE '^[[:space:]]*-[[:space:]]\[[ xX]\]'; then
    finish
    crit=$(printf '%s' "$line" | sed -E 's/^[[:space:]]*-[[:space:]]\[[ xX]\][[:space:]]*//')
    crit_line=$n
  elif [ -n "$crit" ]; then
    if printf '%s' "$line" | grep -qE '^[[:space:]]+Prova:'; then
      # Keeps the first proof line; trims the indentation
      [ -z "$proof" ] && proof=$(printf '%s' "$line" | sed -E 's/^[[:space:]]+//')
    elif [ -z "$(printf '%s' "$line" | tr -d '[:space:]')" ]; then
      finish
    fi
  fi
done < "$file"
finish

[ "$status" -eq 0 ] && echo "OK: $total critério(s) com prova"
exit "$status"
