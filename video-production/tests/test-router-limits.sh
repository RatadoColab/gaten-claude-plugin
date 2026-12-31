#!/usr/bin/env bash
# Router trigger artifacts: the 9 + 3 eval cases (RF-27), the size limits of the router (RNF-1,
# CT-28) and the run_loop query set and log (RF-28).
# Usage: bash video-production/tests/test-router-limits.sh [cases|limits|run-loop ...]

source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

router="$VP_DIR/skills/video-production-router/SKILL.md"
evals="$VP_DIR/evals"

# Prints the single-line description of a SKILL.md frontmatter
description_of() { sed -n 's/^description: //p' "$1" | head -n 1; }

# Succeeds when the description has at most 1024 characters and the file at most 800 words
within_limits() {
  python3 -I - "$1" <<'PY'
import sys

text = open(sys.argv[1], encoding='utf-8').read()
lines = [l for l in text.splitlines() if l.startswith('description: ')]
if not lines:
    sys.exit('sem description em uma linha')
chars, words = len(lines[0][len('description: '):]), len(text.split())
if chars > 1024 or words > 800:
    sys.exit('description com %d caracteres, arquivo com %d palavras' % (chars, words))
PY
}

# Writes a router with the given description length and total word count: sized <chars> <words>
sized() {
  python3 -I - "$1" "$2" > "$T_TMP/sized.md" <<'PY'
import sys

chars, words = map(int, sys.argv[1:])
head = '---\ndescription: ' + 'é' * chars + '\n---\n'
print(head + 'p ' * (words - len(head.split())))
PY
}

# The 9 positive and 3 negative cases, their texts and graders
case_cases() {
  local s
  for s in cutting transcription captions audio quality export color effects motion-graphics; do
    assert "caso positivo de $s com prompt" test -s "$evals/router-$s/prompt.md"
    assert "caso positivo de $s filtra o router pelo nome" grep -q 'input_match:.*video-production-router' "$evals/router-$s/graders/criteria.md"
  done
  assert "9 casos positivos" equals "$(find "$evals" -maxdepth 1 -type d -name 'router-*' ! -name 'router-neg-*' | wc -l | tr -d ' ')" 9
  assert "3 casos negativos" equals "$(find "$evals" -maxdepth 1 -type d -name 'router-neg-*' | wc -l | tr -d ' ')" 3
  assert "negativo de CI com o texto de RF-27" grep -qx 'crie o pipeline de CI' "$evals/router-neg-ci/prompt.md"
  assert "negativo de Vue com o texto de RF-27" grep -qx 'escreva um componente Vue de player de vídeo' "$evals/router-neg-vue-player/prompt.md"
  assert "negativo de cinema com o texto de RF-27" grep -qx 'explique a história do cinema' "$evals/router-neg-cinema/prompt.md"
  for s in ci vue-player cinema; do
    assert "negativo $s filtra o router pelo nome" grep -q 'input_match:.*video-production-router' "$evals/router-neg-$s/graders/not-fired.md"
    assert "negativo $s exige zero disparos" grep -qx 'max: 0' "$evals/router-neg-$s/graders/not-fired.md"
  done
}

# Router size limits, with the values just above them failing
case_limits() {
  assert "o router está dentro dos limites" within_limits "$router"
  sized 1024 800
  assert "1.024 caracteres e 800 palavras passam" within_limits "$T_TMP/sized.md"
  sized 1025 100
  assert "1.025 caracteres reprovam" must_fail within_limits "$T_TMP/sized.md"
  sized 100 801
  assert "801 palavras reprovam" must_fail within_limits "$T_TMP/sized.md"
}

# Query set, iteration log and chosen description
case_run_loop() {
  local log="$evals/router-description-log.md" n
  assert "conjunto com 20 consultas, 8 a 10 de cada lado" python3 -I -c '
import json, sys
items = json.load(open(sys.argv[1], encoding="utf-8"))
pos = sum(1 for i in items if i["should_trigger"] is True)
neg = sum(1 for i in items if i["should_trigger"] is False)
assert len(items) == 20 and len({i["query"] for i in items}) == 20
assert 8 <= pos <= 10 and 8 <= neg <= 10, (pos, neg)
' "$evals/router-trigger-set.json"
  n=$(grep -c '^| [0-9][0-9]* |' "$log" 2>/dev/null)
  assert "log com 1 a 5 iterações" test "${n:-0}" -ge 1 -a "${n:-0}" -le 5
  assert "log registra a versão escolhida" grep -q '^## Versão escolhida' "$log"
  assert "a description do router é a registrada no log" grep -qxF -- "> $(description_of "$router")" "$log"
}

# Alias with the case name used by the phase proof
case_run-loop() { case_run_loop; }

run_cases "cases limits run-loop" "$@"
