#!/usr/bin/env bash
# Checks every SKILL.md: at most 2000 words (wc -w over the whole file, frontmatter included),
# no code block longer than 7 lines and every cited references/*.md file present.
# Usage: bash scripts/check-skills.sh [skills directory]   (default: this plugin's skills/)

set -u

max_words=2000
max_block=7

skills_dir="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/skills}"
skills_dir="${skills_dir%/}"
[ -d "$skills_dir" ] || { echo "ERRO: diretório de skills não encontrado: $skills_dir"; exit 2; }

# Prints one line per code block longer than the limit, and one for a fence left open.
# A fence is 3 or more backticks or tildes; it is closed by a line with the same character,
# at least as many of them and nothing else but spaces. The fence lines are not counted.
check_blocks() {
  tr -d '\r' < "$1" | awk -v max="$max_block" '
    function fence(s,   c, n) {
      sub(/^[ \t]*/, "", s)
      c = substr(s, 1, 1)
      if (c != "`" && c != "~") return ""
      n = 0
      while (substr(s, n + 1, 1) == c) n++
      if (n < 3) return ""
      rest = substr(s, n + 1)
      return c n
    }
    {
      f = fence($0)
      if (open == "") {
        if (f != "") { open = f; start = NR; count = 0 }
      } else if (f != "" && substr(f, 1, 1) == substr(open, 1, 1) && substr(f, 2) + 0 >= substr(open, 2) + 0 && rest ~ /^[ \t]*$/) {
        if (count > max) printf "bloco de código com %d linhas na linha %d (máximo %d)\n", count, start, max
        open = ""
      } else {
        count++
      }
    }
    END { if (open != "") printf "bloco de código sem fechamento na linha %d\n", start }
  '
}

status=0
total=0
while IFS= read -r rel; do
  total=$((total + 1))
  f="$skills_dir/$rel"
  dir=$(dirname "$f")

  if [ ! -f "$f" ] || [ ! -r "$f" ]; then
    echo "FALHA: $rel não pode ser lido"; status=1; continue
  fi

  words=$(wc -w < "$f" | tr -d ' ')
  case "$words" in
    ''|*[!0-9]*) echo "FALHA: $rel: contagem de palavras inválida"; status=1; continue ;;
  esac
  if [ "$words" -gt "$max_words" ]; then
    echo "FALHA: $rel tem $words palavras (máximo $max_words)"; status=1
  fi

  blocks=$(check_blocks "$f")
  if [ -n "$blocks" ]; then
    while IFS= read -r b; do echo "FALHA: $rel: $b"; done <<<"$blocks"
    status=1
  fi

  # Pointers: references/x.md (or ./references/x.md) from the SKILL.md folder, and
  # ${CLAUDE_PLUGIN_ROOT}/skills/<path>/references/x.md from the skills root. A ../ pointer is
  # refused: the read hook gives no automatic approval to a path with "..".
  pointers=$(grep -oE '(\$\{CLAUDE_PLUGIN_ROOT\}/skills/([A-Za-z0-9_-]+/)*|(\.\.?/)+([A-Za-z0-9_.-]+/)*)?references/[A-Za-z0-9_-]+\.md' "$f" | LC_ALL=C sort -u)
  if [ -n "$pointers" ]; then
    while IFS= read -r p; do
      case "$p" in
        '${CLAUDE_PLUGIN_ROOT}/skills/'*) target="$skills_dir/${p#'${CLAUDE_PLUGIN_ROOT}/skills/'}" ;;
        *../*) echo "FALHA: $rel aponta para $p com '..': use \${CLAUDE_PLUGIN_ROOT}/skills/<caminho>"; status=1; continue ;;
        *) target="$dir/$p" ;;
      esac
      if [ ! -f "$target" ]; then
        echo "FALHA: $rel aponta para $p, que não existe"; status=1
      fi
    done <<<"$pointers"
  fi
done < <(cd "$skills_dir" && find . -name SKILL.md -not -path '*-workspace/*' | sed 's|^\./||' | LC_ALL=C sort)

if [ "$total" -eq 0 ]; then
  echo "ERRO: nenhum SKILL.md em $skills_dir"; exit 2
fi
if [ "$status" -eq 0 ]; then
  echo "OK: $total SKILL.md com até $max_words palavras, blocos de até $max_block linhas e ponteiros válidos"
fi
exit "$status"
