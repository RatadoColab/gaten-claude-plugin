#!/usr/bin/env bash
# Checks that a phase spec has a filled "Premissas verificadas" section.
# Usage: bash scripts/check-premises.sh <phases/NN-*.md>
#   The section starts at a heading whose text contains "Premissas verificadas" and ends at the next heading.
#   It passes when it holds at least one table data row with three non-empty cells (fact | source | date),
#   or the literal line "Nenhuma premissa externa — motivo: <text>" with a non-empty reason.
#   The quality of each source is judged in review-spec, not here.
# Exit: 0 section filled, 1 section missing or empty, 2 usage error.

set -u

file="${1:-}"
[ -f "$file" ] || { echo "ERRO: informe o arquivo a verificar"; exit 2; }

# Extracts the body of the section (lines after the heading, up to the next heading)
section=$(awk '
  /^#+[[:space:]]/ {
    if (inside) exit
    if (tolower($0) ~ /premissas verificadas/) { inside = 1; next }
  }
  inside { print }
' "$file")

if [ -z "$section" ]; then
  echo "SEM SEÇÃO 'Premissas verificadas' (ou vazia): $file"
  exit 1
fi

# Accepted escape hatch: no external premise, with a stated reason
if printf '%s\n' "$section" | grep -qE '^[[:space:]]*Nenhuma premissa externa[[:space:]]*(—|-)[[:space:]]*motivo:[[:space:]]*[^[:space:]]'; then
  echo "OK: sem premissa externa declarada"
  exit 0
fi

# Counts table data rows (skips header and separator) whose three first cells are non-empty
rows=$(printf '%s\n' "$section" | awk -F'|' '
  /^[[:space:]]*\|/ {
    if ($0 ~ /^[[:space:]]*\|[[:space:]:-]+\|/) { sep = 1; next }
    if (!sep) next
    ok = 1
    for (i = 2; i <= 4; i++) { c = $i; gsub(/[[:space:]]/, "", c); if (c == "") ok = 0 }
    if (ok) n++
  }
  END { print n + 0 }
')

if [ "$rows" -lt 1 ]; then
  echo "SEM PREMISSA com fato, fonte e data preenchidos: $file"
  exit 1
fi

echo "OK: $rows premissa(s) com fonte"
exit 0
