#!/usr/bin/env bash
# Tests scripts/validate-router.sh on a copy of the plugin (CT-1, CT-2).
# Usage: bash tests/test-validate-router.sh [case...]

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

# Copies scripts/ and skills/ of the plugin into a fresh folder and prints it
copy_plugin() {
  local d
  d=$(mktemp -d "$T_TMP/plugin.XXXXXX")
  cp -R "$VP_DIR/scripts" "$VP_DIR/skills" "$d/"
  printf '%s\n' "$d"
}

# Prints the lines listed under a section header of the script output
section() {
  printf '%s\n' "$1" | awk -v h="$2" '$0 == h { on = 1; next } /:$/ { on = 0 } on'
}

case_ok() {
  local out
  out=$(bash "$VP_DIR/scripts/validate-router.sh")
  assert "plugin real: sai 0" bash "$VP_DIR/scripts/validate-router.sh"
  assert "plugin real: imprime OK com a contagem" grep -qx 'OK: [0-9][0-9]* skills em disco = tabela do router' <<<"$out"
}

case_row_without_file() {
  local d out rc
  d=$(copy_plugin)
  printf '| ghost | teste | domains/ghost/SKILL.md |\n' >> "$d/skills/video-production-router/SKILL.md"
  out=$(bash "$d/scripts/validate-router.sh"); rc=$?
  assert "linha sem arquivo: sai 1" equals "$rc" 1
  assert "linha sem arquivo: listada em 'Na tabela, mas sem arquivo'" \
    grep -qx 'domains/ghost/SKILL.md' <<<"$(section "$out" 'Na tabela, mas sem arquivo:')"
  assert "linha sem arquivo: não sai OK" must_fail grep -q '^OK:' <<<"$out"
}

case_file_without_row() {
  local d out rc
  d=$(copy_plugin)
  mkdir -p "$d/skills/domains/orphan"
  printf -- '---\nname: orphan\ndescription: x\n---\n' > "$d/skills/domains/orphan/SKILL.md"
  out=$(bash "$d/scripts/validate-router.sh"); rc=$?
  assert "arquivo fora da tabela: sai 1" equals "$rc" 1
  assert "arquivo fora da tabela: listado em 'Em disco, mas fora da tabela'" \
    grep -qx 'domains/orphan/SKILL.md' <<<"$(section "$out" 'Em disco, mas fora da tabela:')"
}

case_workspace() {
  local d out rc
  d=$(copy_plugin)
  mkdir -p "$d/skills/domains/x-workspace"
  printf -- '---\nname: x\ndescription: x\n---\n' > "$d/skills/domains/x-workspace/SKILL.md"
  out=$(bash "$d/scripts/validate-router.sh"); rc=$?
  assert "workspace do skill-creator é ignorado: sai 0" equals "$rc" 0
  assert "workspace do skill-creator não muda a contagem" equals "$out" "$(bash "$VP_DIR/scripts/validate-router.sh")"
}

case_row_format() {
  local d out rc router
  d=$(copy_plugin)
  router="$d/skills/video-production-router/SKILL.md"
  sed 's#| base/video-base/SKILL.md |#|   base/video-base/SKILL.md     |#' "$router" > "$router.new" && mv "$router.new" "$router"
  assert "a cópia tem a linha com espaços extras" grep -qF '|   base/video-base/SKILL.md     |' "$router"
  assert "linha da tabela com espaços extras é lida" bash "$d/scripts/validate-router.sh"
  d=$(copy_plugin)
  router="$d/skills/video-production-router/SKILL.md"
  awk '{ printf "%s\r\n", $0 }' "$router" > "$router.new" && mv "$router.new" "$router"
  assert "a cópia do router tem fim de linha CRLF" grep -q "$(printf '\r')\$" "$router"
  assert "router com fim de linha CRLF é lido" bash "$d/scripts/validate-router.sh"
  d=$(copy_plugin)
  n=$(bash "$d/scripts/validate-router.sh" | sed -n 's/^OK: \([0-9]*\) skills.*/\1/p')
  mkdir -p "$d/skills/domains/export/youtube"
  printf -- '---\nname: y\ndescription: x\n---\n' > "$d/skills/domains/export/youtube/SKILL.md"
  printf '| youtube | teste | domains/export/youtube/SKILL.md |\n' >> "$d/skills/video-production-router/SKILL.md"
  out=$(bash "$d/scripts/validate-router.sh"); rc=$?
  assert "skill aninhada com linha na tabela: sai 0" equals "$rc" 0
  assert "skill aninhada entra na contagem" contains "$out" "OK: $((n + 1)) skills"
}

case_no_router() {
  local d rc
  d=$(copy_plugin)
  rm -f -- "$d/skills/video-production-router/SKILL.md"
  bash "$d/scripts/validate-router.sh" >/dev/null; rc=$?
  assert "sem router: sai 1" equals "$rc" 1
}

run_cases "ok row_without_file file_without_row workspace row_format no_router" "$@"
