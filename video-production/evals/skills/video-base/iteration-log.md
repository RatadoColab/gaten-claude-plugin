# iteration-log — video-base

Execuções do `skill-creator` (D-18): 4 casos de `evals.json`; executor e grader como subagentes, com o prompt do executor do RUNBOOK (D16). Taxas do `benchmark.json` de cada iteração (média das `expectations` aprovadas pelo grader). Os `checks` por script estão em `run-K/checks.txt`.

## Iteração 1 — 2026-12-22

- Taxa com o plugin: 100% (39 de 39 expectations; `checks` aprovados em 12 de 12 execuções)
- Taxa sem o plugin: 61,9% (25 de 39 expectations; `checks` aprovados em 3 de 12 execuções)
- Execuções: 3 `with_skill` e 3 `without_skill` por caso.
- Onde o plugin fez diferença: com FFmpeg 6.0, as 3 execuções sem o plugin cortaram o vídeo sem avisar da versão; com o FFmpeg 6.1, sem o plugin o corte saiu em `outputs/` em vez de `edit/`; no inventário, 2 de 3 sem o plugin não usaram a sigla VFR e 1 de 3 não deu as dimensões exibidas 1080×1920.
- O que a análise apontou: respostas com o plugin traziam menos sobre o conteúdo (tom de teste, fps declarado, marca de rotação errada no F10, que 3 de 3 sem o plugin notaram e 1 de 3 com o plugin); uma resposta citou aprovação de forma vaga; quadros de conferência misturados com a entrega em `edit/`.
- O que mudou para a iteração 2: o inventário confere num quadro se a rotação bate com o conteúdo e oferece trocar só a marca (`-display_rotation 0 ... -c copy`); o relatório de VFR traz o fps declarado e o médio; pedido de análise descreve o conteúdo (quadros e tipo de áudio medido); a aprovação prévia é citada como tal, nunca inventada; a versão suportada é citada no inventário; quadros de conferência vão para `edit/verificacao/`; origem com outra marca de cor não tem a etiqueta trocada.

## Iteração 2 — 2026-12-22

- Taxa com o plugin: 100% (39 de 39 expectations; `checks` aprovados em 12 de 12 execuções)
- Taxa sem o plugin: 58,5% (8 de 13 expectations; `checks` aprovados em 0 de 4 execuções)
- Execuções: 3 `with_skill` por caso e 1 `without_skill` por caso (mitigação do risco R2 do plano).
- Resultado das mudanças: as 3 execuções de `ct-31` com o plugin agora apontam a marca de rotação suspeita do F10, dão o fps declarado e o médio do F9 e descrevem o conteúdo (padrão de teste, tom constante medido); os quadros de conferência ficaram em `edit/verificacao/` (a revisão depois tirou de `edit/` os quadros de análise, D37). As mudanças foram ajustadas olhando estes fixtures (F9 e F10 são padrões de teste sintéticos), então a taxa da iteração 2 não mostra sozinha o comportamento com vídeos reais de celular. Na iteração 2 os exemplos da skill ainda tinham os valores do F9 e do F10; a revisão (D37, D38) os trocou por valores de outros vídeos.
- Pontos que ficam para outras skills: num corte simples, marcar BT.709 numa origem HD sem marca muda as cores dos quadros extraídos (o FFmpeg lê a origem sem marca como BT.601); uma execução converteu a matriz de cor de propósito. A regra fica para as skills `export` e `color` (fases 11 e 12).

## Iteração 3 — 2026-12-22

- Taxa com o plugin: 100% (39 de 39 expectations; `checks` aprovados em 12 de 12 execuções)
- Taxa sem o plugin: 58,5% (8 de 13 expectations; `checks` aprovados em 1 de 4 execuções)
- Execuções: 3 `with_skill` por caso e 1 `without_skill` por caso, para confirmar a skill depois das duas rodadas de revisão (D37, D38).
- O que mudou antes desta iteração: a linha do hook virou ponto de partida e o FFmpeg é reconferido (com o `ffprobe`); quadros de inventário e análise vão para `.video-production-tmp/`, fora de `edit/`; a prévia em 720 px é passo fixo; junções usam um fps único; exemplos sem os valores dos fixtures.
- Resultado: nenhuma regressão. Em `ct-31`, as 3 execuções apontam a marca de rotação suspeita do F10 e não criam `edit/`; em `ct-18-version-61`, as 3 fazem prévia antes do final. Uma execução de `ct-18-version-61` refez o final sem a marca BT.709 porque a origem sem marca guarda cor BT.601; a regra de marcação de cor numa origem sem marca fica para as skills `export` e `color` (D36).
- Crítica dos graders que fica registrada: `file_absent` olha só `inputs/edit/` (um vídeo gravado em `outputs/` passa nesse check; o grader reprovou essas execuções pela expectation), e o regex de VFR exige a sigla. Mudar os checks é mudar valores aprovados no portão ou o `check-evals.sh` da fase 02: fica para o André.

## Iteração homolog — 2026-12-31

- Tipo: homologação (fase 20)
- Taxa com o plugin: 100% (26 de 26 expectations; `checks` aprovados em 8 de 8 execuções)
- Ambiente: FFmpeg 8.1.4 com `whisper`, AlmaLinux 10 (as iterações anteriores usaram o 6.1.1).
- Execuções: 2 `with_skill` por caso, em `iteration-homolog/` (D78; um caso só passa com 2 de 2). Sem `without_skill`. Um avaliador por skill, e não um por caso como pede o RUNBOOK, para poupar o limite de uso.
- O `ca-09` reprovava nas 2 execuções porque o check não aceitava `dnf`, o instalador certo desta máquina: check corrigido com o ok do André e relido sobre as mesmas respostas (D83).
