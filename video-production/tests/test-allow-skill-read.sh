#!/usr/bin/env bash
# Tests hooks/allow-skill-read.sh, with and without jq: only absolute .md paths under the
# plugin's skills/, without "..", get "allow" (CT-21). Usage: bash tests/test-allow-skill-read.sh [case...]

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

hook="$VP_DIR/hooks/allow-skill-read.sh"
root="$VP_DIR"
no_jq_path=$(path_without jq)

# Runs the hook with a JSON input; $1 = "jq" or "nojq"; HOOK_ROOT overrides the plugin root
run_hook() {
  if [ "$1" = nojq ]; then
    printf '%s' "$2" | env PATH="$no_jq_path" CLAUDE_PLUGIN_ROOT="${HOOK_ROOT:-$root}" bash "$hook"
  else
    printf '%s' "$2" | env CLAUDE_PLUGIN_ROOT="${HOOK_ROOT:-$root}" bash "$hook"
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
  assert "[$m] workspace do skill-creator sob skills/ sem decisão" is_silent "$m" "$(read_input "$root/skills/x-workspace/iteration-1/a.md")"
  assert "[$m] file_path de outro campo não substitui o do tool_input" is_silent "$m" \
    "{\"tool_input\":{\"file_path\":\"/etc/passwd\"},\"other\":{\"file_path\":\"$root/skills/x/SKILL.md\"}}"
}

# Fake plugin with a symlinked file and a symlinked folder under skills/, both pointing outside
make_link_plugin() {
  local p="$T_TMP/linkplugin"
  rm -rf -- "${T_TMP:?}/linkplugin"
  mkdir -p "$p/skills/real" "$T_TMP/outside"
  printf 'segredo\n' > "$T_TMP/outside/private.md"
  printf 'ok\n' > "$p/skills/real/SKILL.md"
  ln -s "$T_TMP/outside/private.md" "$p/skills/real/notes.md"
  ln -s "$T_TMP/outside" "$p/skills/linked"
  printf '%s\n' "$p"
}

case_jq() { check_mode jq; }
case_nojq() { check_mode nojq; }

# Runs a check with another plugin root (dynamic scope reaches run_hook)
with_root() {
  local HOOK_ROOT="$1"
  shift
  "$@"
}

case_symlinks() {
  local p m
  p=$(make_link_plugin)
  for m in jq nojq; do
    assert "[$m] arquivo real sob skills/ recebe allow" with_root "$p" is_allow "$m" "$(read_input "$p/skills/real/SKILL.md")"
    assert "[$m] link para arquivo fora do plugin sem decisão" with_root "$p" is_silent "$m" "$(read_input "$p/skills/real/notes.md")"
    assert "[$m] pasta-link para fora do plugin sem decisão" with_root "$p" is_silent "$m" "$(read_input "$p/skills/linked/private.md")"
  done
}

case_roots() {
  local out m
  local win_json='{"tool_input":{"file_path":"C:\\p\\vp\\skills\\x\\SKILL.md"}}'
  for m in jq nojq; do
    assert "[$m] raiz com barra final aprova o mesmo caminho" with_root "$root/" is_allow "$m" "$(read_input "$root/skills/x/SKILL.md")"
    assert "[$m] raiz Windows C:\\ aprova caminho Windows sob skills" with_root 'C:\p\vp' is_allow "$m" "$win_json"
    assert "[$m] raiz /c/ do Git Bash aprova caminho C:/ sob skills" with_root '/c/p/vp' is_allow "$m" "$(read_input 'C:/p/vp/skills/x/SKILL.md')"
    assert "[$m] raiz Windows com .. no caminho sem decisão" with_root 'C:\p\vp' is_silent "$m" "$(read_input 'C:/p/vp/skills/../../x.md')"
    assert "[$m] raiz Windows: outra pasta irmã sem decisão" with_root 'C:\p\vp' is_silent "$m" "$(read_input 'C:/p/vp-x/skills/x.md')"
  done
  assert "raiz POSIX: barra invertida no caminho não vira separador" \
    is_silent jq "{\"tool_input\":{\"file_path\":\"${root}\\\\skills/x.md\"}}"
  out=$(read_input "./skills/x/SKILL.md" | env CLAUDE_PLUGIN_ROOT=. bash "$hook")
  assert "raiz do plugin relativa (.) não aprova ./skills/" equals "$out" ""
  out=$(read_input "$root/skills/x/SKILL.md" | env -u CLAUDE_PLUGIN_ROOT bash "$hook")
  assert "sem CLAUDE_PLUGIN_ROOT, a raiz vem da pasta do hook" contains "$out" '"permissionDecision":"allow"'
}

run_cases "jq nojq symlinks roots" "$@"
