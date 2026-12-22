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
# A block is closed by a fence of the same kind (``` or ~~~); the fence lines are not counted.
check_blocks() {
  awk -v max="$max_block" '
    {
      line = $0
      sub(/^[ \t]*/, "", line)
      kind = ""
      if (substr(line, 1, 3) == "```") kind = "`"
      else if (substr(line, 1, 3) == "~~~") kind = "~"
      if (open == "") {
        if (kind != "") { open = kind; start = NR; count = 0 }
      } else if (kind == open) {
        if (count > max) printf "bloco de código com %d linhas na linha %d (máximo %d)\n", count, start, max
        open = ""
      } else {
        count++
      }
    }
    END { if (open != "") printf "bloco de código sem fechamento na linha %d\n", start }
  ' "$1"
}

status=0
total=0
while IFS= read -r f; do
  total=$((total + 1))
  rel="${f#"$skills_dir"/}"
  dir=$(dirname "$f")

  words=$(wc -w < "$f" | tr -d ' ')
  if [ "$words" -gt "$max_words" ]; then
    echo "FALHA: $rel tem $words palavras (máximo $max_words)"; status=1
  fi

  blocks=$(check_blocks "$f")
  if [ -n "$blocks" ]; then
    while IFS= read -r b; do echo "FALHA: $rel: $b"; done <<<"$blocks"
    status=1
  fi

  # Pointers are resolved from the folder of the SKILL.md (a leading ../ is kept)
  pointers=$(grep -oE '(\.\./)*references/[A-Za-z0-9_-]+\.md' "$f" | LC_ALL=C sort -u)
  if [ -n "$pointers" ]; then
    while IFS= read -r p; do
      if [ ! -f "$dir/$p" ]; then
        echo "FALHA: $rel aponta para $p, que não existe"; status=1
      fi
    done <<<"$pointers"
  fi
done < <(find "$skills_dir" -name SKILL.md -not -path '*-workspace/*' | LC_ALL=C sort)

if [ "$total" -eq 0 ]; then
  echo "ERRO: nenhum SKILL.md em $skills_dir"; exit 2
fi
if [ "$status" -eq 0 ]; then
  echo "OK: $total SKILL.md com até $max_words palavras, blocos de até $max_block linhas e ponteiros válidos"
fi
exit "$status"
