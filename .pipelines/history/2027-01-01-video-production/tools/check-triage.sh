#!/usr/bin/env bash
# Pipeline tool: checks the triage table of a review (phases 18 and 20). The table has the columns
# "Achado | Severidade | Classe | Tratamento | Teste"; every finding "crítico" or "alto" needs a
# treatment and a test. An unknown severity fails too, so that a typo cannot hide a finding.
# A review without findings has the line "Nenhum achado." instead of rows.
# Usage: bash .pipelines/video-production/tools/check-triage.sh <file.md>
# Exit: 0 ok, 1 a finding is open or a row is malformed, 2 no file or no triage in it

set -u

file="${1:-}"
[ -n "$file" ] && [ -f "$file" ] || { echo "ERRO: arquivo de triagem não encontrado: $file"; exit 2; }

awk '
  function trim(s) { gsub(/^[ \t]+|[ \t\r]+$/, "", s); return s }
  function open_cell(s) { s = tolower(s); gsub(/[`*.]/, "", s); return s == "" || s ~ /^(-|—|\?)/ || s ~ /^(nenhum|nenhuma|não|nao|n\/a|pendente|aberto|em aberto|a definir|todo)([ :;,(\/-].*)?$/ }
  /^Nenhum achado\.\r?$/ { none = 1 }
  /^[ \t]*\|/ {
    line = $0
    gsub(/\\\|/, "\001", line)          # "\|" inside a cell is not a separator
    n = split(line, c, "|")
    for (i = 1; i <= n; i++) c[i] = trim(c[i])
    if (c[2] == "Achado" && c[3] == "Severidade" && c[4] == "Classe" && c[5] == "Tratamento" && c[6] == "Teste") { on = 1; sep = 0; tables++; next }
    if (!on) next
    if (!sep) { sep = 1; if (line ~ /^[ \t|:-]+\r?$/) next }   # only the line right after the header
    rows++
    if (n != 7) { print "FALHA: linha com número errado de colunas: " c[2]; bad = 1; next }
    sev = tolower(c[3])
    if (sev !~ /^(crítico|alto|médio|baixo|informativo)$/) { print "FALHA: severidade desconhecida em \"" c[2] "\": " c[3]; bad = 1; next }
    count[sev]++
    if (sev != "crítico" && sev != "alto") next
    if (open_cell(c[5])) { print "FALHA: " sev " sem tratamento: " c[2]; bad = 1 }
    if (open_cell(c[6])) { print "FALHA: " sev " sem teste: " c[2]; bad = 1 }
    next
  }
  { on = 0 }
  END {
    if (bad) exit 1
    if (!tables && !none) { print "ERRO: sem a tabela Achado | Severidade | Classe | Tratamento | Teste"; exit 2 }
    if (!rows && !none) { print "ERRO: tabela de triagem vazia (sem achados, escrever: Nenhum achado.)"; exit 2 }
    printf "OK: %d achado(s): %d crítico(s), %d alto(s), %d médio(s), %d baixo(s), %d informativo(s); nenhum crítico ou alto em aberto\n",
      rows, count["crítico"], count["alto"], count["médio"], count["baixo"], count["informativo"]
  }' "$file"
