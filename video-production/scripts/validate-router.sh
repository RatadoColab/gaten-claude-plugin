#!/usr/bin/env bash
# Validates that the router table matches the SKILL.md files on disk.
# Usage: bash scripts/validate-router.sh   (run from any directory)

set -u

# Byte-order sorting keeps sort and comm consistent across locales
export LC_ALL=C

plugin_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
skills_dir="$plugin_root/skills"
router="$skills_dir/video-production-router/SKILL.md"

[ -f "$router" ] || { echo "ERRO: router não encontrado em $router"; exit 1; }

# Paths listed in the router table (last column of each row)
# (padding spaces and a CRLF line end are tolerated; nested folders are allowed)
listed=$(tr -d '\r' < "$router" \
  | grep -oE '\|[[:space:]]+[a-z]+/[a-zA-Z0-9_/-]+/SKILL\.md[[:space:]]*\|?[[:space:]]*$' \
  | grep -oE '[a-z]+/[a-zA-Z0-9_/-]+/SKILL\.md' | sort -u)

# SKILL.md files on disk, excluding the router itself and skill-creator workspaces
actual=$(cd "$skills_dir" && find . -name SKILL.md -not -path './video-production-router/*' -not -path '*-workspace/*' \
  | sed 's|^\./||' | sort -u)

missing_on_disk=$(comm -23 <(echo "$listed") <(echo "$actual") | sed '/^$/d')
missing_in_table=$(comm -13 <(echo "$listed") <(echo "$actual") | sed '/^$/d')

status=0
if [ -n "$missing_on_disk" ]; then
  echo "Na tabela, mas sem arquivo:"; echo "$missing_on_disk"; status=1
fi
if [ -n "$missing_in_table" ]; then
  echo "Em disco, mas fora da tabela:"; echo "$missing_in_table"; status=1
fi

if [ "$status" -eq 0 ]; then
  count=0
  [ -n "$actual" ] && count=$(echo "$actual" | wc -l | tr -d ' ')
  echo "OK: $count skills em disco = tabela do router"
fi
exit "$status"
