#!/usr/bin/env bash
# Pipeline tool (D4, D24): the README.md of the repository root only gained lines since the branch
# left develop, and the 3 expected additions are there: the row of the "Plugins disponíveis" table,
# the "Plugin: video-production" section and the folder in the tree.
# Usage: bash .pipelines/video-production/tools/check-root-readme.sh [repository]
# Exit: 0 ok, 1 a line was removed or changed or an addition is missing, 2 nothing to compare with

set -u

repo="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
base=$(git -C "$repo" merge-base origin/develop HEAD 2>/dev/null)
[ -n "$base" ] || { echo "ERRO: sem merge-base com origin/develop (aprofundar o clone, ver RUNBOOK)"; exit 2; }
git -C "$repo" cat-file -e "$base:README.md" 2>/dev/null || { echo "ERRO: README.md não existe em $base"; exit 2; }
[ -f "$repo/README.md" ] || { echo "FALHA: README.md da raiz sumiu"; exit 1; }

rc=0
fail() { echo "FALHA: $1"; rc=1; }

# Counted against the working tree, so it also holds before the commit
removed=$(git -C "$repo" diff --numstat "$base" -- README.md | awk '{ print $2 }')
[ "${removed:-0}" = 0 ] || fail "$removed linha(s) removida(s) ou alterada(s) no README.md da raiz"

# Lines of the section "## $1", up to the next one
section() { awk -v h="## $1" '$0 == h { on = 1; next } /^## / { on = 0 } on' "$repo/README.md"; }

# grep reads the whole input (no -q): with -q it could end first and break the pipe
section "Plugins disponíveis" | grep '^| \[`video-production`\](./video-production/) | [0-9][0-9.]* | ' >/dev/null \
  || fail "sem a linha do video-production na tabela Plugins disponíveis"
section "Plugin: video-production" | grep '(./video-production/README.md)' >/dev/null \
  || fail "sem a seção Plugin: video-production com o link do README do plugin"
section "Estrutura do repositório" | grep '^├── video-production/' >/dev/null \
  || fail "sem a pasta video-production/ na árvore"

[ "$rc" -eq 0 ] && echo "OK: README.md da raiz só com acréscimos (tabela, seção e árvore)"
exit "$rc"
