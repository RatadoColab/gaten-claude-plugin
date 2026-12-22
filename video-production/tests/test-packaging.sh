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
  # Compared with the point where the branch left develop (D15), not with the tip of develop
  local base before after
  base=$(git -C "$REPO_ROOT" merge-base origin/develop HEAD 2>/dev/null)
  assert "origin/develop disponível para comparar (merge-base)" test -n "$base"
  before=$(git -C "$REPO_ROOT" show "$base:.claude-plugin/marketplace.json" 2>/dev/null \
    | jq -c '.plugins[]|select(.name=="fullstack-development")')
  after=$(jq -c '.plugins[]|select(.name=="fullstack-development")' "$market")
  assert "entrada do fullstack-development lida no ponto de saída da develop" test -n "$before"
  assert "entrada do fullstack-development igual à do ponto de saída da develop" equals "$after" "$before"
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
  # The workspaces folder is a symlink in the cloud sessions (D12): checked in a scratch
  # repository with the same .gitignore, so the real checkout is never touched
  local r="$T_TMP/ignore-repo"
  mkdir -p "$r/video-production/evals" "$T_TMP/ws"
  git -C "$r" -c core.excludesFile=/dev/null init -q
  cp "$REPO_ROOT/.gitignore" "$r/.gitignore"
  ln -s "$T_TMP/ws" "$r/video-production/evals/workspaces"
  assert "git ignora o link simbólico dos workspaces" git -C "$r" -c core.excludesFile=/dev/null check-ignore -q video-production/evals/workspaces
  assert "git status não lista o link dos workspaces" equals "$(git -C "$r" -c core.excludesFile=/dev/null status --porcelain -- video-production)" ""
  printf 'video-production/evals/workspaces/\n' > "$r/.gitignore"
  assert "controle: regra com barra final não ignora o link" fails_with 1 git -C "$r" -c core.excludesFile=/dev/null check-ignore -q video-production/evals/workspaces
  if [ -L "$VP_DIR/evals/workspaces" ] || [ -d "$VP_DIR/evals/workspaces" ]; then
    assert "git ignora os workspaces reais do checkout" git -C "$REPO_ROOT" check-ignore -q video-production/evals/workspaces
  fi
  assert "git ignora os fixtures" git -C "$REPO_ROOT" check-ignore -q video-production/evals/fixtures/F1.mp4
  assert "git ignora os resultados de eval" git -C "$REPO_ROOT" check-ignore -q video-production/evals/results/x.json
  assert "git não ignora a evidência versionada das skills" fails_with 1 git -C "$REPO_ROOT" check-ignore -q video-production/evals/skills/video-base/evals.json
}

case_line_endings() {
  local f
  for f in hooks/allow-skill-read.sh scripts/validate-router.sh skills/video-production-router/SKILL.md .claude-plugin/plugin.json; do
    assert "fim de linha LF fixado pelo .gitattributes: $f" equals "$(git -C "$REPO_ROOT" check-attr eol -- "video-production/$f" | sed 's/.*: //')" lf
  done
  assert "arquivos do plugin sem CR" fails_with 1 grep -rlI "$(printf '\r')" "$VP_DIR/.claude-plugin" "$VP_DIR/hooks" "$VP_DIR/scripts" "$VP_DIR/tests" "$VP_DIR/skills"
}

# Copies only what the manifest describes (never the ignored eval media) into a new folder
copy_manifest_parts() {
  mkdir -p "$1"
  cp -R "$VP_DIR/.claude-plugin" "$VP_DIR/hooks" "$VP_DIR/skills" "$1/"
}

case_validate() {
  assert "claude plugin validate aceita o plugin" claude plugin validate "$VP_DIR"
  copy_manifest_parts "$T_TMP/control"
  assert "controle: a cópia parcial sem alteração é aceita" claude plugin validate "$T_TMP/control"
  copy_manifest_parts "$T_TMP/no-name"
  jq 'del(.name)' "$manifest" > "$T_TMP/no-name/.claude-plugin/plugin.json"
  assert "claude plugin validate reprova manifesto sem name" fails_with 1 claude plugin validate "$T_TMP/no-name"
  copy_manifest_parts "$T_TMP/bad-json"
  printf '{"name": "video-production",\n' > "$T_TMP/bad-json/.claude-plugin/plugin.json"
  assert "claude plugin validate reprova JSON inválido" fails_with 1 claude plugin validate "$T_TMP/bad-json"
}

run_cases "marketplace manifest gitignore line_endings validate" "$@"
