#!/usr/bin/env bash
# Tests the helpers of tests/lib.sh: a failing assert, or must_fail of a passing command,
# makes the test file exit 1.
# Usage: bash tests/test-lib.sh [case...]

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

lib="$VP_DIR/tests/lib.sh"

# Runs a tiny test file that sources lib.sh with the given body; prints its exit code
run_body() {
  local f="$T_TMP/body.sh"
  printf 'source "%s"\n%s\nfinish\n' "$lib" "$1" > "$f"
  bash "$f" >/dev/null 2>&1
  echo $?
}

case_must_fail() {
  assert "must_fail de comando que passa reprova o teste" equals "$(run_body 'assert "x" must_fail true')" 1
  assert "must_fail de comando que falha aprova o teste" equals "$(run_body 'assert "x" must_fail false')" 0
}

case_assert() {
  assert "assert de comando que falha reprova o teste" equals "$(run_body 'assert "x" false')" 1
  assert "assert de comando que passa aprova o teste" equals "$(run_body 'assert "x" true')" 0
  assert "arquivo sem nenhum assert reprova" equals "$(run_body ':')" 1
}

case_cases() {
  assert "caso desconhecido reprova" equals "$(run_body 'case_a() { assert "a" true; }; run_cases "a" nada')" 1
  assert "caso pedido roda sozinho" equals "$(run_body 'case_a() { assert "a" true; }; case_b() { assert "b" false; }; run_cases "a b" a')" 0
}

case_fails_with() {
  assert "fails_with aceita o código pedido" fails_with 3 bash -c 'exit 3'
  assert "fails_with recusa outro código" must_fail fails_with 1 bash -c 'exit 2'
  assert "fails_with recusa sucesso" must_fail fails_with 1 true
  assert "fails_with recusa código não numérico" must_fail fails_with bash -c 'exit 1'
}

case_path_without() {
  local p
  p=$(path_without jq)
  assert "path_without esconde a ferramenta pedida" must_fail env PATH="$p" bash -c 'command -v jq'
  assert "path_without mantém as demais ferramentas" env PATH="$p" bash -c 'command -v sed'
}

run_cases "must_fail assert cases fails_with path_without" "$@"
