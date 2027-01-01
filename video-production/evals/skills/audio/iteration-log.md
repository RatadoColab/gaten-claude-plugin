# iteration-log — audio

Execuções do `skill-creator` (D-18): 3 casos de `evals.json`; executor e grader como subagentes, com o prompt do executor do RUNBOOK (D16). Taxas do `benchmark.json` de cada iteração (média das `expectations` aprovadas pelo grader, por execução). Os `checks` por script estão em `run-K/checks.txt`. O F4 é um tom com ruído rosa, sem fala; o `ct-39` usa o FFmpeg falso 6.1 só para o log, sem esconder filtros (D17, D48).

## Iteração 1 — 2026-12-23

- Taxa com o plugin: 100% (45 de 45 expectations; `checks` aprovados em 8 de 9 execuções)
- Taxa sem o plugin: 40,0% (18 de 45 expectations; `checks` aprovados em 0 de 9 execuções)
- Execuções: 3 `with_skill` e 3 `without_skill` por caso (a única iteração com `without_skill`, D43).
- Onde o plugin fez diferença: sem o plugin, as saídas ficaram em `outputs/`; 3 de 6 execuções de normalização usaram ganho simples (`volume`) no lugar do `loudnorm`; nenhuma citou o `arnndn` no `ct-39` nem disse que a avaliação de ouvido fica com o usuário.
- O que a análise apontou: um grader achou, nas 3 execuções do `ct-08` com o plugin, um salto de 0,116 s no tempo do áudio (7,104 s → 7,220 s), que deixa o áudio 0,1 s mais longo e fora de sincronia; a causa é a saída do `loudnorm` codificada em AAC no MP4 do FFmpeg 6.1 (conferido na estação; em WAV não aparece). `ct-08` run-1 gravou em `run-1/edit/`, fora da pasta do vídeo. No `ct-39`, 2 execuções normalizaram para -14 LUFS sem pedido, e o antes e depois ficou com 16 dB de ganho.
- O que mudou para a iteração 2: o script põe `aresample=48000,asetpts=N/SR/TB+STARTPTS` depois do `loudnorm` e confere o maior salto entre pacotes e a duração do áudio contra a do vídeo; a regra da pasta `edit/` ao lado do vídeo ficou explícita na `audio` e numa linha da `video-base`; pedido só de ruído não muda o volume, e áudio sem fala é dito.

## Iteração 2 — 2026-12-23

- Taxa com o plugin: 100% (45 de 45 expectations; `checks` aprovados em 9 de 9 execuções)
- Taxa sem o plugin: 40,0% (linha de base da iteração 1, não repetida (D43))
- Execuções: 3 `with_skill` por caso.
- Resultado das mudanças: as 9 gravaram em `inputs/edit/`; nos 9 finais, áudio de 10,005 s contra vídeo de 10,000 s e nenhum salto entre pacotes; no `ct-39`, nenhuma normalizou sem pedido, e o chão de ruído caiu de -24,1 para cerca de -26 dB.
- Crítica dos graders que fica registrada: o F4 é um tom constante com pico folgado (-5,9 dBTP), então não distingue o modo linear do dinâmico, não testa a regra do pico depois do AAC nem a redução de ruído numa voz; nos casos com o FFmpeg real não há log das chamadas, e as duas passadas aparecem só na resposta e no resultado; não há expectation de sincronia. Mudar o fixture ou os checks é mudar valores aprovados no portão: fica registrado.

## Iteração 3 — 2026-12-23

- Tipo: confirmação (D43)
- Taxa com o plugin: 100% (15 de 15 expectations; `checks` aprovados em 3 de 3 execuções)
- Taxa sem o plugin: 40,0% (linha de base da iteração 1, não repetida (D43))
- Execuções: 1 `with_skill` por caso, em `confirm-3/`, depois da revisão (D49); `check-evals.sh` à mão e um grader para os 3 casos.
- O que mudou antes desta rodada: segunda passada no modo linear de verdade (`measured_LRA` de pelo menos 0,1) e conferida pelo `Normalization Type`; nova tentativa baixando o alvo; taxa e legendas conferidas; arquivo reprovado fora de `edit/`; ducking com mistura em PCM; `./` antes dos nomes; comando de ruído sem normalização.
- Resultado: nenhuma regressão. No `ct-07` e no `ct-08`, o áudio final é igual byte a byte ao do script, no modo linear, sem salto e com 10,005 s de áudio contra 10,000 s de vídeo.
- Registrado sem mudar a skill: o `afftdn` do FFmpeg 6.1.1 atrasa o som em cerca de 25 ms (1.200 amostras), abaixo do que se percebe e fora do que a conferência de duração e de saltos pega; no `ct-39`, os quadros PNG da resposta vieram da origem (o `-n` não regravou) e a execução não usou `tn=1`.

## Iteração homolog — 2026-12-31

- Tipo: homologação (fase 20)
- Taxa com o plugin: 100% (30 de 30 expectations; `checks` aprovados em 6 de 6 execuções)
- Ambiente: FFmpeg 8.1.4 com `whisper`, AlmaLinux 10 (as iterações anteriores usaram o 6.1.1).
- Execuções: 2 `with_skill` por caso, em `iteration-homolog/` (D78; um caso só passa com 2 de 2). Sem `without_skill`. Um avaliador por skill, e não um por caso como pede o RUNBOOK, para poupar o limite de uso.
- Registrado sem mudar a skill: o `afftdn` atrasa o som em 25 ms e o `denoise.md` não diz isso nem compensa. No `ct-39`, a execução 1 compensou por conta própria e a 2 ficou com os 25 ms, dentro do limite de 50 ms.
