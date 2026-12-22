#!/usr/bin/env bash
# Tests scripts/check-skills.sh at its limits: 2000 × 2001 words, 7 × 8 code lines,
# valid × broken pointer (CT-3). Usage: bash tests/test-check-skills.sh [case...]

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

check="$VP_DIR/scripts/check-skills.sh"

# Creates <dir>/s/SKILL.md with the frontmatter (6 words) plus the given body; prints <dir>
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

# Prints a fenced block (opening fence given as $2, closing as $3 or the same fence) with N lines inside
block() {
  local i
  printf '%s\n' "$2"
  for i in $(seq 1 "$1"); do printf 'echo %s\n' "$i"; done
  printf '%s\n' "${3:-$2}"
}

# Succeeds when check-skills exits 1 and prints a FALHA line containing the given text
fails_saying() {
  local out rc
  out=$(bash "$check" "$1" 2>&1); rc=$?
  [ "$rc" -eq 1 ] || { echo "saiu $rc: $out"; return 1; }
  grep -q "^FALHA: .*$2" <<<"$out" || { echo "sem FALHA com '$2': $out"; return 1; }
}

case_words() {
  local d
  d=$(make_skill "$(words 1994)")
  assert "frontmatter + corpo somam 2000 palavras (wc -w)" equals "$(wc -w < "$d/s/SKILL.md" | tr -d ' ')" 2000
  assert "2000 palavras passa" bash "$check" "$d"
  d=$(make_skill "$(words 1995)")
  assert "frontmatter + corpo somam 2001 palavras (wc -w)" equals "$(wc -w < "$d/s/SKILL.md" | tr -d ' ')" 2001
  assert "2001 palavras reprova com a contagem" fails_saying "$d" '2001 palavras'
}

case_blocks() {
  local d
  d=$(make_skill "$(block 7 '```bash' '```')")
  assert "bloco de 7 linhas passa" bash "$check" "$d"
  d=$(make_skill "$(block 8 '```bash' '```')")
  assert "bloco de 8 linhas reprova" fails_saying "$d" 'bloco de código com 8 linhas'
  d=$(make_skill "$(block 8 '~~~')")
  assert "bloco ~~~ de 8 linhas reprova" fails_saying "$d" 'bloco de código com 8 linhas'
  d=$(make_skill "$(printf '%s\n\n%s\n' "$(block 7 '```')" "$(block 7 '```')")")
  assert "dois blocos de 7 linhas passam" bash "$check" "$d"
  d=$(make_skill "$(printf '```\necho 1\n')")
  assert "bloco sem fechamento reprova" fails_saying "$d" 'sem fechamento'
  # A 4-backtick block holding a 3-backtick example is closed only by 4 backticks (4 words + 3 lines + 4 words = 11 lines inside)
  d=$(make_skill "$(printf '````markdown\n%s\n```bash\necho x\n```\n%s\n````\n' "$(words 4 | tr ' ' '\n')" "$(words 4 | tr ' ' '\n')")")
  assert "cerca de 4 crases com cerca de 3 dentro conta as linhas até a de 4" fails_saying "$d" 'bloco de código com 11 linhas'
  d=$(make_skill "$(printf '````\na\n```\nb\n````\n')")
  assert "cerca de 4 crases curta com cerca de 3 dentro passa" bash "$check" "$d"
  d=$(make_skill "$(printf '```\r\necho 1\r\n```\r\n')")
  assert "bloco com fim de linha CRLF fecha" bash "$check" "$d"
}

case_pointers() {
  local d
  d=$(make_skill 'Ver [x](references/existe.md).')
  mkdir -p "$d/s/references"
  : > "$d/s/references/existe.md"
  assert "ponteiro para arquivo existente passa" bash "$check" "$d"
  d=$(make_skill 'Ver [x](references/nao-existe.md).')
  assert "ponteiro para arquivo inexistente reprova" fails_saying "$d" 'references/nao-existe.md'
  d=$(make_skill 'Ler `${CLAUDE_PLUGIN_ROOT}/skills/base/b/references/g.md`.')
  mkdir -p "$d/base/b/references"
  printf -- '---\nname: b\ndescription: d\n---\n' > "$d/base/b/SKILL.md"
  : > "$d/base/b/references/g.md"
  assert "ponteiro \${CLAUDE_PLUGIN_ROOT}/skills/ para reference de outra skill passa" bash "$check" "$d"
  rm -f -- "$d/base/b/references/g.md"
  mkdir -p "$d/s/references"
  : > "$d/s/references/g.md"
  assert "ponteiro quebrado para outra skill reprova mesmo com homônimo local" fails_saying "$d" 'skills/base/b/references/g.md, que não existe'
  d=$(make_skill 'Ler `${CLAUDE_PLUGIN_ROOT}/skills/s/references/own.md` e ./references/own.md')
  mkdir -p "$d/s/references"
  : > "$d/s/references/own.md"
  assert "ponteiro para a própria reference pela raiz do plugin e por ./ passa" bash "$check" "$d"
  d=$(make_skill 'Ver ../b/references/g.md')
  mkdir -p "$d/b/references"
  : > "$d/b/references/g.md"
  assert "ponteiro com .. reprova (o hook não aprova caminho com ..)" fails_saying "$d" "com '..'"
  d=$(make_skill 'Ver /abs/x/references/own.md')
  mkdir -p "$d/s/references"
  : > "$d/s/references/own.md"
  assert "ponteiro absoluto é lido como references/ da própria skill" bash "$check" "$d"
}

case_unreadable() {
  local d
  d=$(make_skill 'x')
  mkdir -p "$d/b"
  ln -s "$d/nao-existe.md" "$d/b/SKILL.md"
  assert "SKILL.md que não pode ser lido reprova" fails_saying "$d" 'não pode ser lido'
}

case_workspace() {
  local d
  d=$(mktemp -d "$T_TMP/ws.XXXXXX")/my-workspace
  mkdir -p "$d/skills/s"
  printf -- '---\nname: s\ndescription: d\n---\nVer references/falta.md\n' > "$d/skills/s/SKILL.md"
  assert "plugin dentro de pasta *-workspace é conferido normalmente" fails_saying "$d/skills" 'references/falta.md'
  d=$(make_skill 'x')
  mkdir -p "$d/s-workspace/iteration-1"
  printf '%s\n' "$(words 2500)" > "$d/s-workspace/iteration-1/SKILL.md"
  assert "workspace do skill-creator dentro de skills/ é ignorado" bash "$check" "$d"
}

case_usage() {
  assert "diretório inexistente sai 2" fails_with 2 bash "$check" "$T_TMP/nada"
  mkdir -p "$T_TMP/vazio"
  assert "diretório sem SKILL.md sai 2" fails_with 2 bash "$check" "$T_TMP/vazio"
  assert "skills do plugin passam" bash "$check"
}

run_cases "words blocks pointers unreadable workspace usage" "$@"
