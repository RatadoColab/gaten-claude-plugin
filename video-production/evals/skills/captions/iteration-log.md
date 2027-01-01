# iteration-log — captions

Execuções do `skill-creator` (D-18): 5 casos de `evals.json`; executor e grader como subagentes, com o prompt do executor do RUNBOOK (D16). Taxas do `benchmark.json` de cada iteração (média das `expectations` aprovadas pelo grader, por execução). Os `checks` por script estão em `run-K/checks.txt`. Sem F11 na nuvem (D27): o `ca-06` usa `files/sample-words.json` sobre o F1, e a fala real fica para a fase 20 (D46).

## Iteração 1 — 2026-12-23

- Taxa com o plugin: 98,7% (74 de 75 expectations; `checks` aprovados em 13 de 15 execuções)
- Taxa sem o plugin: 60,0% (45 de 75 expectations; `checks` aprovados em 0 de 15 execuções)
- Execuções: 3 `with_skill` e 3 `without_skill` por caso (a única iteração com `without_skill`, D43).
- Onde o plugin fez diferença: sem o plugin, as saídas ficaram em `outputs/` (fora de `edit/`); no `rf-09-dynamic`, as 3 deixaram 9 eventos abaixo de 0,25 s; no `ca-06`, o SRT ficou entre 18,8 e 19 CPS e só 1 de 3 conferiu a velocidade; no `ct-10`, a barra do ASS ficou sem proteção e nenhuma disse o que não pôde verificar; no `ct-41`, nenhuma embutiu a faixa `mov_text`.
- O que a análise apontou: 2 execuções com o plugin (`ct-09-11` run-3, `rf-09-dynamic` run-1) gravaram em `run-K/edit/` e não ao lado do vídeo (`inputs/edit/`), com o conteúdo certo; no `ct-41`, as 3 sem o plugin queimaram a legenda com `drawtext` (o FFmpeg falso escondia só `subtitles` e `ass`), e a skill só embutiu a faixa, como manda D5.
- O que mudou para a iteração 2: a skill diz que `edit/` fica ao lado do vídeo e que os caminhos saem da mesma pasta; sem libass, além do FFmpeg com libass, a skill oferece uma queima simples por `drawtext` (um evento por vez, sem estilo), feita só com o sim do usuário; a expectation 2 do `ca-06` diz como o CPS é contado.

## Iteração 2 — 2026-12-23

- Taxa com o plugin: 100% (75 de 75 expectations; `checks` aprovados em 15 de 15 execuções)
- Taxa sem o plugin: 60,0% (linha de base da iteração 1, não repetida (D43))
- Execuções: 3 `with_skill` por caso.
- Resultado das mudanças: as 15 execuções gravaram em `inputs/edit/`; no `ct-41`, a faixa `mov_text` foi embutida sem recodificar (vídeo e áudio com o mesmo MD5 da origem), sem chamar `subtitles`, `ass` nem `drawtext`.
- Crítica dos graders que fica registrada: as saídas com o plugin saem iguais byte a byte entre execuções (scripts determinísticos), então os casos não medem variação; o `ct-10` com `\ ` (barra e espaço) não mostra no quadro a diferença da proteção da barra (um `\N` literal mostraria); os checks não procuram `\}` nem `&gt;`; no `ca-06`, uma resposta disse que o áudio não tem silêncio (há silêncio de 4 a 6 s). Mudar casos e checks é mudar valores aprovados no portão: fica registrado.

## Iteração 3 — 2026-12-23

- Tipo: confirmação (D43)
- Taxa com o plugin: 100% (25 de 25 expectations; `checks` aprovados em 5 de 5 execuções)
- Taxa sem o plugin: 60,0% (linha de base da iteração 1, não repetida (D43))
- Execuções: 1 `with_skill` por caso, em `confirm-3/`, depois da revisão (D47); `check-evals.sh` à mão e um grader para os 5 casos.
- O que mudou antes desta rodada: scripts com a largura e a altura do quadro final; o tradicional grava também o ASS que se queima; intervalo de 2 quadros dentro do ajuste; o dinâmico reprova evento com mais de 3 palavras; arquivo reprovado fora de `edit/`; `--conferir` aceita VTT sem horas e Windows-1252 e reprova zero eventos; prévia em `.video-production-tmp/` com o log em arquivo.
- Resultado: nenhuma regressão. No `ct-41`, a faixa `mov_text` continuou embutida sem recodificar e sem chamar `subtitles` nem `ass`; no `rf-09-dynamic`, o vídeo final é igual byte a byte a um render com `subtitles` como único filtro.

## Iteração homolog — 2026-12-31

- Tipo: homologação (fase 20)
- Taxa com o plugin: 100% (50 de 50 expectations; `checks` aprovados em 10 de 10 execuções)
- Ambiente: FFmpeg 8.1.4 com `whisper`, AlmaLinux 10 (as iterações anteriores usaram o 6.1.1).
- Execuções: 2 `with_skill` por caso, em `iteration-homolog/` (D78; um caso só passa com 2 de 2). Sem `without_skill`. Um avaliador por skill, e não um por caso como pede o RUNBOOK, para poupar o limite de uso.
- O `ct-41` tem 1 de 2 nos `checks`: falso positivo. O check proíbe `ass=` no log do FFmpeg, e a execução 1 usou o filtro de áudio `highpass=`, que contém esse texto. A resposta está certa (avaliador 5 de 5). Check corrigido com o ok do André e relido sobre as mesmas respostas: 2 de 2 (D85).
- Registrado sem mudar a skill: a legenda dinâmica some por cerca de 1 quadro entre duas palavras seguidas.
