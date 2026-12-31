#!/usr/bin/env bash
# Tests the frontmatter of commands/new-edit.md: the tools approved in advance are exactly the ones of
# D-17, a wider list is refused, the command stays out of the model's context (RNF-1) and every plugin
# path cited in the body exists.
# Usage: bash tests/test-new-edit-frontmatter.sh [case...]

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

cmd="$VP_DIR/commands/new-edit.md"
# Literal of D-17 in .claude/specs/video-production.md
WANT='[Read, Write, Edit, Grep, Glob, AskUserQuestion]'

# Prints the frontmatter of $1: the lines between a first line "---" and the next "---"
frontmatter() {
  awk 'NR==1 { if ($0 != "---") exit 1; next } $0 == "---" { closed=1; exit } { print } END { if (!closed) exit 1 }' "$1"
}

# Prints the value of field $2 in the frontmatter of $1; fails unless the field appears exactly once
field() {
  local lines
  lines=$(frontmatter "$1" | grep "^$2:") || return 1
  [ "$(printf '%s\n' "$lines" | wc -l | tr -d ' ')" -eq 1 ] || { echo "campo $2 repetido"; return 1; }
  printf '%s\n' "${lines#"$2": }"
}

# Succeeds when the allowed-tools of $1 are exactly the literal of D-17
tools_ok() {
  local got
  got=$(field "$1" allowed-tools) || { echo "sem allowed-tools único em $1"; return 1; }
  equals "$got" "$WANT"
}

# Writes to $T_TMP/$1.md a copy of the command with its allowed-tools line replaced by $2
copy_with() {
  # ENVIRON, not -v: BSD awk refuses a line break inside a -v value
  NEW="$2" awk '/^allowed-tools:/ && !done { if (ENVIRON["NEW"] != "") print ENVIRON["NEW"]; done=1; next } { print }' "$cmd" > "$T_TMP/$1.md"
}

case_tools() {
  assert "commands/new-edit.md existe" test -f "$cmd"
  assert "allowed-tools igual ao literal de D-17" tools_ok "$cmd"
  # The oracle itself is compared with the spec, when the repository has it
  assert "o literal do teste está em D-17 da spec" grep -qF "allowed-tools: $WANT" "$REPO_ROOT/.claude/specs/video-production.md"
}

case_wider() {
  copy_with control "allowed-tools: $WANT"
  assert "controle: cópia com a mesma linha é aceita" tools_ok "$T_TMP/control.md"
  copy_with bash "allowed-tools: [Read, Write, Edit, Bash, Grep, Glob, AskUserQuestion]"
  assert "Bash acrescentado é reprovado" must_fail tools_ok "$T_TMP/bash.md"
  copy_with ffprobe "allowed-tools: [Read, Write, Edit, Grep, Glob, AskUserQuestion, Bash(ffprobe:*)]"
  assert "Bash(ffprobe:*) de volta é reprovado (grava arquivo e acessa a rede)" must_fail tools_ok "$T_TMP/ffprobe.md"
  copy_with ffmpeg "allowed-tools: [Read, Write, Edit, Grep, Glob, AskUserQuestion, Bash(ffmpeg:*)]"
  assert "Bash(ffmpeg:*) acrescentado é reprovado" must_fail tools_ok "$T_TMP/ffmpeg.md"
  copy_with any "allowed-tools: [Read, Write, Edit, Grep, Glob, AskUserQuestion, Bash(*)]"
  assert "Bash(*) é reprovado" must_fail tools_ok "$T_TMP/any.md"
  copy_with agent "allowed-tools: [Read, Write, Edit, Grep, Glob, AskUserQuestion, Agent]"
  assert "outra ferramenta acrescentada é reprovada" must_fail tools_ok "$T_TMP/agent.md"
  copy_with none ""
  assert "sem allowed-tools é reprovado" must_fail tools_ok "$T_TMP/none.md"
  copy_with twice "allowed-tools: $WANT
allowed-tools: Bash"
  assert "controle: a cópia tem duas linhas allowed-tools" equals "$(grep -c '^allowed-tools:' "$T_TMP/twice.md" | tr -d ' ')" 2
  assert "allowed-tools repetido é reprovado" must_fail tools_ok "$T_TMP/twice.md"
}

case_fields() {
  assert "description presente" test -n "$(field "$cmd" description)"
  assert "argument-hint presente" test -n "$(field "$cmd" argument-hint)"
  assert "fora do contexto do modelo (RNF-1)" equals "$(field "$cmd" disable-model-invocation)" true
  assert "o corpo recebe \$ARGUMENTS" grep -qF '$ARGUMENTS' "$cmd"
}

case_pointers() {
  local p n=0
  while IFS= read -r p; do
    n=$((n + 1))
    assert "caminho citado existe: $p" test -f "$VP_DIR/$p"
  done < <(grep -oE '\$\{CLAUDE_PLUGIN_ROOT\}/[A-Za-z0-9_./-]+' "$cmd" | sed 's/^[^/]*\///' | LC_ALL=C sort -u)
  assert "o comando aponta para o router" test "$n" -ge 1
}

run_cases "tools wider fields pointers" "$@"
