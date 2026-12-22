#!/usr/bin/env bash
# Tests the plugin packaging: plugin.json, the marketplace entry and the .gitignore lines (CT-27).
# Needs jq, git and the claude CLI. Usage: bash tests/test-packaging.sh [case...]

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

market="$REPO_ROOT/.claude-plugin/marketplace.json"
manifest="$VP_DIR/.claude-plugin/plugin.json"
fs_manifest="$REPO_ROOT/fullstack-development/.claude-plugin/plugin.json"

case_marketplace() {
  assert "marketplace.json é JSON válido" python3 -m json.tool "$market"
  assert "marketplace lista 2 plugins" jq -e '.plugins|length==2' "$market"
  assert "entrada do video-production com source ./video-production" \
    jq -e '[.plugins[]|select(.name=="video-production" and .source=="./video-production")]|length==1' "$market"
  assert "descrição de uma linha na entrada do video-production" \
    jq -e '.plugins[]|select(.name=="video-production")|.description|(length>0 and (contains("\n")|not))' "$market"
  local s
  while IFS= read -r s; do
    assert "source é diretório: $s" test -d "$REPO_ROOT/$s"
  done < <(jq -r '.plugins[].source' "$market")
  local before after
  before=$(git -C "$REPO_ROOT" show origin/develop:.claude-plugin/marketplace.json 2>/dev/null \
    | jq -c '.plugins[]|select(.name=="fullstack-development")')
  after=$(jq -c '.plugins[]|select(.name=="fullstack-development")' "$market")
  assert "origin/develop disponível para comparar" test -n "$before"
  assert "entrada do fullstack-development igual à da origin/develop" equals "$after" "$before"
}

case_manifest() {
  assert "plugin.json é JSON válido" python3 -m json.tool "$manifest"
  assert "name = video-production" jq -e '.name=="video-production"' "$manifest"
  assert "version = 0.1.0" jq -e '.version=="0.1.0"' "$manifest"
  assert "description presente" jq -e '.description|type=="string" and length>0' "$manifest"
  assert "author igual ao do fullstack-development" equals "$(jq -c .author "$manifest")" "$(jq -c .author "$fs_manifest")"
}

case_gitignore() {
  local line
  for line in video-production/evals/results video-production/evals/workspaces video-production/evals/fixtures; do
    assert "linha no .gitignore sem barra final: $line" grep -qx "$line" "$REPO_ROOT/.gitignore"
  done
  # The workspaces folder is a symlink in the cloud sessions (D12): it must be ignored too
  local link="$VP_DIR/evals/workspaces" made=0
  if [ ! -e "$link" ] && [ ! -L "$link" ]; then
    mkdir -p "$VP_DIR/evals" "$T_TMP/ws"
    ln -s "$T_TMP/ws" "$link"
    made=1
  fi
  assert "git ignora o link simbólico dos workspaces" git -C "$REPO_ROOT" check-ignore -q video-production/evals/workspaces
  if [ "$made" -eq 1 ]; then
    rm -f -- "$link"
    rmdir "$VP_DIR/evals" 2>/dev/null
  fi
  assert "git ignora os fixtures" git -C "$REPO_ROOT" check-ignore -q video-production/evals/fixtures/F1.mp4
  assert "git ignora os resultados de eval" git -C "$REPO_ROOT" check-ignore -q video-production/evals/results/x.json
  assert "git não ignora a evidência versionada das skills" must_fail git -C "$REPO_ROOT" check-ignore -q video-production/evals/skills/video-base/evals.json
}

case_validate() {
  assert "claude plugin validate aceita o plugin" claude plugin validate "$VP_DIR"
  cp -R "$VP_DIR" "$T_TMP/no-name"
  jq 'del(.name)' "$manifest" > "$T_TMP/no-name/.claude-plugin/plugin.json"
  assert "claude plugin validate reprova manifesto sem name" must_fail claude plugin validate "$T_TMP/no-name"
  cp -R "$VP_DIR" "$T_TMP/bad-json"
  printf '{"name": "video-production",\n' > "$T_TMP/bad-json/.claude-plugin/plugin.json"
  assert "claude plugin validate reprova JSON inválido" must_fail claude plugin validate "$T_TMP/bad-json"
}

run_cases "marketplace manifest gitignore validate" "$@"
