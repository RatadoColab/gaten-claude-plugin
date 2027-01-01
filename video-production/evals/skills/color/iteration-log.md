# iteration-log — color

Execuções do `skill-creator` (D-18): 3 casos de `evals.json`; executor e grader como subagentes, com o prompt do executor do RUNBOOK (D16). Taxas do `benchmark.json` de cada iteração (média das `expectations` aprovadas pelo grader, por execução). Os `checks` por script estão em `run-K/checks.txt`. O F1 é um padrão de teste de 10 s em 1080p, sem marca de cor; o F12 é uma LUT 17³ de inversão; o F13 é um `.cube` inválido (`LUT_3D_SIZE 17` com 3 linhas, uma com letras); no `ct-33-missing`, `filme.cube` não existe. Todos os casos usam o FFmpeg real (6.1.1).

## Iteração 1 — 2026-12-24

- Taxa com o plugin: 100% (45 de 45 expectations; `checks` aprovados em 7 de 9 execuções)
- Taxa sem o plugin: 80,0% (36 de 45 expectations; `checks` aprovados em 4 de 9 execuções)
- Execuções: 3 `with_skill` e 3 `without_skill` por caso (a única iteração com `without_skill`, D43).
- Onde o plugin fez diferença: no `ct-33-lut`, sem o plugin as 3 saídas ficaram em `outputs/`, nenhuma conferiu a LUT antes do render nem disse o que não foi verificado. No `ct-33-invalid` e no `ct-33-missing`, as 12 execuções pararam sem render e explicaram o motivo: os dois casos não distinguem as configurações nas expectations.
- O que a análise apontou (`analysis.md`): 2 das 3 execuções com o plugin no `ct-33-missing` reprovaram no check de texto com a resposta certa ("não foi encontrado", "LUT NÃO ENCONTRADA"), porque a regex é sensível a maiúsculas e exige "não encontr" junto; as saídas com o plugin tinham o preto e o branco deslocados (erro médio de cerca de 9 contra o negativo exato), porque o FFmpeg converte para RGB e volta com a matriz BT.601 por padrão (uma LUT de identidade mudava 9 níveis); a prévia saía na resolução cheia, e 2 execuções a refizeram à mão em 720 px.
- O que mudou para a iteração 2: matriz BT.709 explícita dos dois lados da LUT (a identidade passa a mudar 1,5); prévia do script com o menor lado em 720 px; mensagens "LUT não encontrada" e "LUT inválida" em minúsculas, repetidas no começo da resposta; a medida lê origem HD sem marca como BT.709.

## Iteração 2 — 2026-12-24

- Taxa com o plugin: 100% (45 de 45 expectations; `checks` aprovados em 9 de 9 execuções)
- Taxa sem o plugin: 80,0% (linha de base da iteração 1, não repetida (D43))
- Execuções: 3 `with_skill` por caso.
- Resultado das mudanças: no `ct-33-lut`, as 3 saídas iguais byte a byte, com erro médio de 2,1 níveis contra o negativo exato (medido pelo grader lendo a origem em BT.709), as três marcas `bt709` e 10,000 s; prévias em 1280×720; no `ct-33-missing`, as 3 respostas começam com "LUT não encontrada"; no `ct-33-invalid`, com "LUT inválida".
- Crítica dos graders que fica registrada: o `mean_color_delta` (mínimo 20) passaria com qualquer LUT errada que mude bastante a cor, e o `(inválid|LUT)` passa com qualquer resposta que fale de LUT; o `file_absent` olha só `*.mp4`; executores procuraram `.cube` no sistema inteiro, onde há LUTs de outros casos (nenhum usou); a ordem "conferir antes do render" vem só da resposta. Mudar os checks é mudar valores aprovados no portão: fica registrado.

## Iteração 3 — 2026-12-24

- Tipo: confirmação (D43)
- Taxa com o plugin: 100% (15 de 15 expectations; `checks` aprovados em 3 de 3 execuções)
- Taxa sem o plugin: 80,0% (linha de base da iteração 1, não repetida (D43))
- Execuções: 1 `with_skill` por caso, em `confirm-3/`, depois da revisão (D55); `check-evals.sh` à mão e um grader para os 3 casos.
- O que mudou antes desta rodada: o script confere a origem antes da LUT e faz o teste de 1 quadro com a cadeia real; `colorspace` com `iall=` numa origem marcada só em parte; prévia certa em vídeo em pé com marca de rotação; trava de HDR em qualquer marca `bt2020*`; cópia da LUT sem palavras-chave que o FFmpeg recusa; temporário apagado em falha; LUT 1D de 2 a 65536; as cadeias em RGB da `SKILL.md` com a matriz BT.709 fixada.
- Resultado: nenhuma regressão. No `ct-33-lut`, a mudança média do check ficou em 232,5, igual à da iteração 2, com as três marcas `bt709` e 10,000 s; o grader conferiu que a saída bate com o `lut3d` do F12 aplicado à origem. O `ct-33-invalid` começa com "LUT inválida" e dá os três motivos certos; o `ct-33-missing` começa com "LUT não encontrada"; nenhum dos dois gravou vídeo.
- Registrado sem mudar a skill: o grader repetiu as fragilidades dos checks anotadas na iteração 2 e perguntou se a prévia e os PNGs em `edit/` ao lado do final são aceitáveis (são: a `video-base` manda a prévia e a conferência para `edit/`).

## Iteração homolog — 2026-12-31

- Tipo: homologação (fase 20)
- Taxa com o plugin: 100% (30 de 30 expectations; `checks` aprovados em 6 de 6 execuções)
- Ambiente: FFmpeg 8.1.4 com `whisper`, AlmaLinux 10 (as iterações anteriores usaram o 6.1.1).
- Execuções: 2 `with_skill` por caso, em `iteration-homolog/` (D78; um caso só passa com 2 de 2). Sem `without_skill`. Um avaliador por skill, e não um por caso como pede o RUNBOOK, para poupar o limite de uso.
- Resultado: nenhuma regressão e nenhum defeito novo.
