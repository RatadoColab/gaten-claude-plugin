#!/usr/bin/env bash
# Tests scripts/check-skills.sh at its limits: 2000 × 2001 words, 7 × 8 code lines,
# valid × broken pointer (CT-3). Usage: bash tests/test-check-skills.sh [case...]

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

check="$VP_DIR/scripts/check-skills.sh"

# Creates <dir>/skills/s/SKILL.md with the frontmatter (6 words) plus the given body; prints the skills dir
make_skill() {
  local d
  d=$(mktemp -d "$T_TMP/skills.XXXXXX")
  mkdir -p "$d/s"
  { printf -- '---\nname: s\ndescription: d\n---\n'; printf '%s' "$1"; } > "$d/s/SKILL.md"
  printf '%s\n' "$d"
}

# Prints N words, ten per line
words() {
  awk -v n="$1" 'BEGIN { for (i = 1; i <= n; i++) printf "palavra%s", (i % 10 == 0 || i == n) ? "\n" : " " }'
}

# Prints a fenced block (fence given as $2) with N lines inside
block() {
  local i
  printf '%s\n' "$2"
  for i in $(seq 1 "$1"); do printf 'echo %s\n' "$i"; done
  printf '%s\n' "${2:0:3}"
}

case_words() {
  local d
  d=$(make_skill "$(words 1994)")
  assert "frontmatter + corpo somam 2000 palavras (wc -w)" equals "$(wc -w < "$d/s/SKILL.md" | tr -d ' ')" 2000
  assert "2000 palavras passa" bash "$check" "$d"
  d=$(make_skill "$(words 1995)")
  assert "frontmatter + corpo somam 2001 palavras (wc -w)" equals "$(wc -w < "$d/s/SKILL.md" | tr -d ' ')" 2001
  assert "2001 palavras reprova" must_fail bash "$check" "$d"
}

case_blocks() {
  local d
  d=$(make_skill "$(block 7 '```bash')")
  assert "bloco de 7 linhas passa" bash "$check" "$d"
  d=$(make_skill "$(block 8 '```bash')")
  assert "bloco de 8 linhas reprova" must_fail bash "$check" "$d"
  d=$(make_skill "$(block 8 '~~~')")
  assert "bloco ~~~ de 8 linhas reprova" must_fail bash "$check" "$d"
  d=$(make_skill "$(printf '%s\n\n%s\n' "$(block 7 '```')" "$(block 7 '```')")")
  assert "dois blocos de 7 linhas passam" bash "$check" "$d"
  d=$(make_skill "$(printf '```\necho 1\n')")
  assert "bloco sem fechamento reprova" must_fail bash "$check" "$d"
}

case_pointers() {
  local d
  d=$(make_skill 'Ver [x](references/existe.md).')
  mkdir -p "$d/s/references"
  : > "$d/s/references/existe.md"
  assert "ponteiro para arquivo existente passa" bash "$check" "$d"
  d=$(make_skill 'Ver [x](references/nao-existe.md).')
  assert "ponteiro para arquivo inexistente reprova" must_fail bash "$check" "$d"
}

case_usage() {
  assert "diretório inexistente reprova" must_fail bash "$check" "$T_TMP/nada"
  mkdir -p "$T_TMP/vazio"
  assert "diretório sem SKILL.md reprova" must_fail bash "$check" "$T_TMP/vazio"
  assert "skills do plugin passam" bash "$check"
}

run_cases "words blocks pointers usage" "$@"
