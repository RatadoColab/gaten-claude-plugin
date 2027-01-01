#!/usr/bin/env bash
# Checks that the plugin scripts avoid bash 4+ constructs (macOS ships bash 3.2) and parse with bash -n.
# Usage: bash tests/test-bash32.sh [case...]

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

# One ERE per construct missing from bash 3.2; comment lines are ignored
patterns='(^|[^A-Za-z0-9_])(mapfile|readarray|coproc)([^A-Za-z0-9_]|$)
(^|[^A-Za-z0-9_])(declare|local|typeset)[[:space:]]+-[A-Za-z]*[An]
\$\{[A-Za-z_][A-Za-z0-9_]*(\[[^]]*\])?(,|\^)
\$\{[A-Za-z_][A-Za-z0-9_]*@[QEPAaKUuL]\}
\$\{[A-Za-z_][A-Za-z0-9_]*\[-[0-9]
&>>
\|&
\$EPOCH(REAL)?TIME|\$EPOCHSECONDS
wait[[:space:]]+-n
(\[\[?|(^|[^A-Za-z0-9_])test)[[:space:]]+-v[[:space:]]
\$\{[A-Za-z_][A-Za-z0-9_]*:[^:}]*:[[:space:]]*-[0-9]
(^|[^A-Za-z0-9_])(declare|local|typeset)[[:space:]]+-[A-Za-z]*[glu]
;;&|;&[[:space:]]*(#.*)?$
(^|[^$A-Za-z0-9_])\{[A-Za-z_][A-Za-z0-9_]*\}[<>]
shopt[[:space:]]+-s[[:space:]]+([A-Za-z_]+[[:space:]]+)*(globstar|lastpipe|direxpand)
(^|[^A-Za-z0-9_])read[[:space:]].*-t[[:space:]]*[0-9]*\.[0-9]
\$\{?BASHPID
(^|[^A-Za-z0-9_])read[[:space:]]+(-[A-Za-z]+[[:space:]]+)*-[A-Za-z]*[iN]
%\([^)]*\)T'

# Prints the offending lines of a file; fails when there is any
bash32_clean() {
  local hits
  hits=$(grep -nE "$patterns" "$1" | grep -vE '^[0-9]+:[[:space:]]*#')
  if [ -n "$hits" ]; then
    printf '%s\n' "$hits"
    return 1
  fi
  return 0
}

# Every shell script of the plugin and of the pipeline tools, except this file (it lists the patterns)
scripts() {
  find "$VP_DIR" "$REPO_ROOT/.pipelines/history/2027-01-01-video-production/tools" -name '*.sh' -type f 2>/dev/null \
    | grep -v '/tests/test-bash32\.sh$' | LC_ALL=C sort
}

case_scripts() {
  local f
  while IFS= read -r f; do
    assert "sem construção de bash 4+: ${f#"$REPO_ROOT"/}" bash32_clean "$f"
    assert "sintaxe válida (bash -n): ${f#"$REPO_ROOT"/}" bash -n "$f"
  done < <(scripts)
}

case_detector() {
  local s="$T_TMP/sample.sh" line
  while IFS= read -r line; do
    printf '%s\n' "$line" > "$s"
    assert "detecta: $line" must_fail bash32_clean "$s"
  done <<'SAMPLES'
mapfile -t a < f
readarray a < f
declare -A m
local -n ref=x
echo "${v,,}"
echo "${v^^}"
echo "${v@Q}"
echo "${a[-1]}"
cmd &>> log
cmd |& tee log
echo $EPOCHREALTIME
wait -n
[[ -v FOO ]]
declare -g x=1
local -l lower
typeset -u upper
  a) echo x ;;&
  a) echo x ;&
exec {fd}>log
shopt -s globstar
echo $BASHPID
read -r -i default x
read -N 3 x
printf '%(%F)T' -1
[ -v FOO ]
test -v FOO
echo ${v:0:-1}
shopt -s nullglob globstar
  a) x ;& # fall
read -r -t 0.5 x
SAMPLES
  printf '# mapfile only in a comment\necho "${v:-x}" "${#v}" "${v//a/b}"\nread -r line\nlocal name="x"\ncase "$a" in b) echo ;; esac\ncat ${in}>${out}\necho "${v:0:3}" "${v: -1}"\nread -r -t 5 x\n' > "$s"
  assert "aceita comentário e expansões de bash 3.2" bash32_clean "$s"
}

run_cases "scripts detector" "$@"
