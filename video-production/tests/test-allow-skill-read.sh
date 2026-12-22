#!/usr/bin/env bash
# Tests hooks/allow-skill-read.sh, with and without jq: only absolute .md paths under the
# plugin's skills/, without "..", get "allow" (CT-21). Usage: bash tests/test-allow-skill-read.sh [case...]

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

hook="$VP_DIR/hooks/allow-skill-read.sh"
root="$VP_DIR"
no_jq_path=$(path_without jq)

# Runs the hook with a JSON input; $1 = "jq" or "nojq"
run_hook() {
  if [ "$1" = nojq ]; then
    printf '%s' "$2" | env PATH="$no_jq_path" CLAUDE_PLUGIN_ROOT="$root" bash "$hook"
  else
    printf '%s' "$2" | env CLAUDE_PLUGIN_ROOT="$root" bash "$hook"
  fi
}

# JSON input for a Read call on the given path
read_input() {
  printf '{"tool_name":"Read","tool_input":{"file_path":"%s"}}' "$1"
}

# Succeeds when the hook output is exactly one allow decision
is_allow() {
  local out
  out=$(run_hook "$1" "$2")
  jq -e '.hookSpecificOutput.permissionDecision=="allow" and .hookSpecificOutput.hookEventName=="PreToolUse"' <<<"$out" >/dev/null
}

# Succeeds when the hook prints nothing and exits 0 (no decision)
is_silent() {
  local out rc
  out=$(run_hook "$1" "$2"); rc=$?
  [ "$rc" -eq 0 ] && [ -z "$out" ]
}

check_mode() {
  local m="$1"
  assert "[$m] sem jq de fato no PATH do modo nojq" must_fail env PATH="$no_jq_path" bash -c 'command -v jq'
  assert "[$m] SKILL.md sob skills/ recebe allow" is_allow "$m" "$(read_input "$root/skills/x/SKILL.md")"
  assert "[$m] reference sob skills/ recebe allow" is_allow "$m" "$(read_input "$root/skills/base/video-base/references/glossary.md")"
  assert "[$m] caminho com espaço sob skills/ recebe allow" is_allow "$m" "$(read_input "$root/skills/a b/SKILL.md")"
  assert "[$m] JSON com espaços após os dois-pontos recebe allow" is_allow "$m" "{\"tool_input\": {\"file_path\" : \"$root/skills/x/SKILL.md\"}}"
  assert "[$m] skills/../../x.md sem decisão" is_silent "$m" "$(read_input "$root/skills/../../x.md")"
  assert "[$m] script .sh sob skills/ sem decisão" is_silent "$m" "$(read_input "$root/skills/x/script.sh")"
  assert "[$m] /etc/passwd sem decisão" is_silent "$m" "$(read_input /etc/passwd)"
  assert "[$m] caminho relativo sem decisão" is_silent "$m" "$(read_input skills/x/SKILL.md)"
  assert "[$m] file_path vazio sem decisão" is_silent "$m" "$(read_input '')"
  assert "[$m] sem file_path sem decisão" is_silent "$m" '{"tool_input":{}}'
  assert "[$m] entrada malformada sem decisão" is_silent "$m" 'isto não é json'
  assert "[$m] entrada vazia sem decisão" is_silent "$m" ''
  assert "[$m] pasta irmã skills-x/ sem decisão" is_silent "$m" "$(read_input "$root/skills-x/a.md")"
  assert "[$m] .md fora de skills/ do plugin sem decisão" is_silent "$m" "$(read_input "$root/README.md")"
  assert "[$m] skills/ de outro plugin sem decisão" is_silent "$m" "$(read_input "$REPO_ROOT/fullstack-development/skills/x/SKILL.md")"
}

case_jq() { check_mode jq; }
case_nojq() { check_mode nojq; }

case_relative_root() {
  local out
  out=$(read_input "skills/x/SKILL.md" | env CLAUDE_PLUGIN_ROOT=. bash "$hook")
  assert "raiz do plugin relativa não aprova nada" equals "$out" ""
}

run_cases "jq nojq relative_root" "$@"
