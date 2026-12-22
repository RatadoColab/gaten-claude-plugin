#!/usr/bin/env bash
# Tests hooks/allow-skill-read.sh, with and without jq: only absolute .md paths under the
# plugin's skills/, without "..", get "allow" (CT-21). Usage: bash tests/test-allow-skill-read.sh [case...]

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

hook="$VP_DIR/hooks/allow-skill-read.sh"
no_jq_path=$(path_without jq)

# Fake plugin root with real folders, so the folder checks of the hook really run
root="$T_TMP/plugin root"
mkdir -p "$root/skills/x" "$root/skills/a b" "$root/skills/base/video-base/references" \
  "$root/skills/x-workspace/iteration-1" "$root/skills-x" "$T_TMP/outside"
printf 'segredo\n' > "$T_TMP/outside/private.md"
ln -s "$T_TMP/outside/private.md" "$root/skills/x/notes.md"
ln -s "$T_TMP/outside" "$root/skills/linked"
ln -s "$root/skills/x-workspace" "$root/skills/ws-link"
# Folders that exist here, so these cases are refused by the name rules and not by a missing folder
mkdir -p "$root/skills/x-Workspace/iteration-1" "$root/skills/linked." "$root/skills/linked::\$INDEX_ALLOCATION" "$root/skills/sp /x"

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

# Runs a check with another plugin root (dynamic scope reaches run_hook)
with_root() {
  local HOOK_ROOT="$1"
  shift
  "$@"
}

check_mode() {
  local m="$1"
  assert "[$m] sem jq de fato no PATH do modo nojq" fails_with 1 env PATH="$no_jq_path" bash -c 'command -v jq'
  assert "[$m] SKILL.md sob skills/ recebe allow" is_allow "$m" "$(read_input "$root/skills/x/SKILL.md")"
  assert "[$m] reference sob skills/ recebe allow" is_allow "$m" "$(read_input "$root/skills/base/video-base/references/glossary.md")"
  assert "[$m] pasta com espaço sob skills/ recebe allow" is_allow "$m" "$(read_input "$root/skills/a b/SKILL.md")"
  assert "[$m] JSON com espaços após os dois-pontos recebe allow" is_allow "$m" "{\"tool_input\": {\"file_path\" : \"$root/skills/x/SKILL.md\"}}"
  assert "[$m] JSON em várias linhas recebe allow" is_allow "$m" "$(printf '{\n "tool_input": {\n  "file_path": "%s"\n }\n}' "$root/skills/x/SKILL.md")"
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
  assert "[$m] pasta inexistente sob skills/ sem decisão" is_silent "$m" "$(read_input "$root/skills/nao-existe/sub/x.md")"
  assert "[$m] workspace do skill-creator sob skills/ sem decisão" is_silent "$m" "$(read_input "$root/skills/x-workspace/iteration-1/a.md")"
  assert "[$m] workspace com outra caixa sem decisão" is_silent "$m" "$(read_input "$root/skills/x-Workspace/iteration-1/a.md")"
  assert "[$m] link para workspace sob skills/ sem decisão" is_silent "$m" "$(read_input "$root/skills/ws-link/iteration-1/a.md")"
  assert "[$m] pasta terminada em ponto sem decisão" is_silent "$m" "$(read_input "$root/skills/linked./private.md")"
  assert "[$m] pasta terminada em espaço sem decisão" is_silent "$m" "$(read_input "$root/skills/sp /x/a.md")"
  assert "[$m] fluxo alternativo (:) sem decisão" is_silent "$m" "$(read_input "$root/skills/linked::\$INDEX_ALLOCATION/private.md")"
  assert "[$m] file_path de outro campo não substitui o do tool_input" is_silent "$m" \
    "{\"tool_input\":{\"file_path\":\"/etc/passwd\"},\"other\":{\"file_path\":\"$root/skills/x/SKILL.md\"}}"
  assert "[$m] file_path só fora do tool_input sem decisão" is_silent "$m" \
    "{\"tool_input\":{\"offset\":1},\"x\":{\"file_path\":\"$root/skills/x/SKILL.md\"}}"
  assert "[$m] link para arquivo fora do plugin sem decisão" is_silent "$m" "$(read_input "$root/skills/x/notes.md")"
  assert "[$m] pasta-link para fora do plugin sem decisão" is_silent "$m" "$(read_input "$root/skills/linked/private.md")"
  assert "[$m] raiz com barra final aprova o mesmo caminho" with_root "$root/" is_allow "$m" "$(read_input "$root/skills/x/SKILL.md")"
  assert "[$m] raiz Windows com .. no caminho sem decisão" with_root 'C:\p\vp' is_silent "$m" "$(read_input 'C:/p/vp/skills/../../x.md')"
  assert "[$m] raiz Windows: pasta irmã sem decisão" with_root 'C:\p\vp' is_silent "$m" "$(read_input 'C:/p/vp-x/skills/x.md')"
  assert "[$m] raiz Windows: caminho /c/ (lido na unidade atual) sem decisão" with_root 'C:\p\vp' is_silent "$m" "$(read_input '/c/p/vp/skills/x/SKILL.md')"
}

case_jq() { check_mode jq; }
case_nojq() { check_mode nojq; }

# A jq that ends its output with CR, like the native jq.exe called from Git Bash
case_crlf_jq() {
  local d="$T_TMP/crjq"
  mkdir -p "$d"
  printf '#!/usr/bin/env bash\nout=$(%s "$@")\nrc=$?\nprintf "%%s\\r\\n" "$out"\nexit $rc\n' "$(command -v jq)" > "$d/jq"
  chmod +x "$d/jq"
  assert "jq que termina a saída com CR ainda aprova" contains \
    "$(read_input "$root/skills/x/SKILL.md" | env PATH="$d:$PATH" CLAUDE_PLUGIN_ROOT="$root" bash "$hook")" '"permissionDecision":"allow"'
}

# The drive-path conversion, tested on its own (the Windows folders do not exist on this machine;
# the end-to-end allow on Git Bash is CT-32, phase 19)
case_windows_canon() {
  local out
  out=$(source "$hook"; canon 'C:\Users\a\.claude\plugins\vp\skills\x\SKILL.md')
  assert "C:\\ vira /c/ com barras" equals "$out" '/c/Users/a/.claude/plugins/vp/skills/x/SKILL.md'
  out=$(source "$hook"; canon 'D:/p//vp/skills')
  assert "D:/ vira /d/ e barras repetidas somem" equals "$out" '/d/p/vp/skills'
  out=$(source "$hook"; canon '/home/u/a\b.md')
  assert "caminho POSIX fica como está (barra invertida não vira separador)" equals "$out" '/home/u/a\b.md'
  out=$(source "$hook"; is_drive_path 'C:\x' && echo sim)
  assert "C:\\x é caminho de unidade" equals "$out" sim
  out=$(source "$hook"; is_drive_path '/c/x' || echo nao)
  assert "/c/x não é caminho de unidade" equals "$out" nao
  assert "sourcing do hook não lê a entrada nem imprime nada" equals "$(source "$hook" </dev/null)" ""
}

case_roots() {
  local out
  assert "raiz POSIX: barra invertida no caminho não vira separador" \
    is_silent jq "{\"tool_input\":{\"file_path\":\"${root}\\\\skills/x/SKILL.md\"}}"
  out=$(read_input "./skills/x/SKILL.md" | env CLAUDE_PLUGIN_ROOT=. bash "$hook")
  assert "raiz do plugin relativa (.) não aprova ./skills/" equals "$out" ""
  out=$(read_input "$VP_DIR/skills/video-production-router/SKILL.md" | env -u CLAUDE_PLUGIN_ROOT bash "$hook")
  assert "sem CLAUDE_PLUGIN_ROOT, a raiz vem da pasta do hook" contains "$out" '"permissionDecision":"allow"'
}

run_cases "jq nojq crlf_jq windows_canon roots" "$@"
