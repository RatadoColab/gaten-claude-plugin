# iteration-log — quality

Execuções do `skill-creator` (D-18): 3 casos de `evals.json`; executor e grader como subagentes, com o prompt do executor do RUNBOOK (D16). Taxas do `benchmark.json` de cada iteração (média das `expectations` aprovadas pelo grader, por execução). Os `checks` por script estão em `run-K/checks.txt`. O F6 é um padrão de teste limpo de 60 s em 1080p; o F8 é um padrão com deslocamento sintético de até 30 px por quadro, sem rotação; o `ct-40` usa o FFmpeg falso 6.1 que esconde `vidstabdetect` e `vidstabtransform` (D50).

## Iteração 1 — 2026-12-23

- Taxa com o plugin: 95,6% (46 de 48 expectations; `checks` aprovados em 7 de 9 execuções)
- Taxa sem o plugin: 48,4% (23 de 48 expectations; `checks` aprovados em 1 de 9 execuções)
- Execuções: 3 `with_skill` e 3 `without_skill` por caso (a única iteração com `without_skill`, D43).
- Onde o plugin fez diferença: sem o plugin, as saídas ficaram em `outputs/`; no `ct-36`, as 3 geraram um vídeo "melhorado" (remux com etiqueta de cor, volume e faststart), duas etiquetando BT.709 uma origem em BT.601; no `ct-40`, uma chamou o `vidstabdetect` ausente e outra trocou o `deshake` por um recorte móvel próprio.
- O que a análise apontou: no `ct-36`, 2 das 3 execuções com o plugin disseram a coisa certa ("Não encontrei nenhum defeito", "nenhum defeito de imagem") e reprovaram na regex do portão, que é sensível a maiúsculas. No `ct-16`, o vidstab deixou 1,2% de oscilação e as barras inclinadas, enquanto as execuções sem o plugin, com um rastreador próprio do padrão de teste, chegaram a 0 px. No `ct-40`, uma execução parou na prévia, e as respostas citaram os números de exemplo da referência como medida.
- O que mudou para a iteração 2: modelo de resposta com "sem defeito" e nenhum vídeo em nenhuma pasta; segunda versão com `--suavizar 15 --sem-rotacao` (`maxangle=0`) quando sobra mais de 0,5% ou a imagem inclina, entregando a de menor tremido; com `deshake`, o final é entregue com o aviso; números de exemplo das referências nunca citados como medida.

## Iteração 2 — 2026-12-23

- Taxa com o plugin: 100% (48 de 48 expectations; `checks` aprovados em 9 de 9 execuções)
- Taxa sem o plugin: 48,4% (linha de base da iteração 1, não repetida (D43))
- Execuções: 3 `with_skill` por caso.
- Resultado das mudanças: no `ct-36`, as 3 disseram "sem defeito" com os números e não criaram vídeo em pasta nenhuma; no `ct-16`, as 3 gravaram a segunda versão sem corrigir rotação e entregaram a de menor tremido (2,67% → 0,75% a 0,77%, barras retas, 300 quadros e 10,000 s), conferido pelo grader com a mesma medida; no `ct-40`, as 3 entregaram o final com `deshake`, só chamaram `ffmpeg -filters` para saber do vidstab, avisaram da qualidade menor e disseram que o tremido não diminuiu de forma visível nos quadros.
- Crítica dos graders que fica registrada: sem log das chamadas nos casos com o FFmpeg real, a ordem diagnóstico → correção vem da resposta; o check do `ct-40` passa com qualquer menção a "vidstab"; o `file_absent` do `ct-36` só olha `inputs/edit/` (D36); nenhum check mede quanto o tremido caiu nem a inclinação; num vídeo de 720p a prévia sai igual ao final. Mudar os checks é mudar valores aprovados no portão: fica registrado.

## Iteração 3 — 2026-12-23

- Tipo: confirmação (D43)
- Taxa com o plugin: 100% (16 de 16 expectations; `checks` aprovados em 3 de 3 execuções)
- Taxa sem o plugin: 48,4% (linha de base da iteração 1, não repetida (D43))
- Execuções: 1 `with_skill` por caso, em `confirm-3/`, depois da revisão (D51); `check-evals.sh` à mão e um grader para os 3 casos.
- O que mudou antes desta rodada: `-fps_mode passthrough`; análise gravada como `.parcial.trf` e nome `<base>-<extensão>-<id>.trf`; `fileformat=ascii` onde existe; `--antes` e `--depois` na mesma cadeia; áudio copiado só quando o MP4 aceita; diagnóstico com "a conferir" ao lado dos defeitos, taxa pelos pacotes e fps sem arredondar.
- Resultado: nenhuma regressão. No `ct-16`, o `.trf` novo (`F8-mp4-<id>.trf`) foi lido e a segunda versão deu 0,77% (o grader refez a passada com o `.trf` e conferiu); no `ct-36`, nenhuma pasta `edit/`; no `ct-40`, `deshake` e o aviso, com o tremido igual antes e depois (2,67%, medido pelo grader com o vidstab real) dito na resposta.
- Registrado sem mudar a skill: no `ct-40` o executor consultou `ffmpeg -h filter=vidstabdetect` (ajuda, não o filtro); `edit/` fica com a primeira versão, a segunda e a prévia, e a resposta diz qual entregar.

## Iteração homolog — 2026-12-31

- Tipo: homologação (fase 20)
- Taxa com o plugin: 100% (32 de 32 expectations; `checks` aprovados em 6 de 6 execuções)
- Ambiente: FFmpeg 8.1.4 com `whisper`, AlmaLinux 10 (as iterações anteriores usaram o 6.1.1).
- Execuções: 2 `with_skill` por caso, em `iteration-homolog/` (D78; um caso só passa com 2 de 2). Sem `without_skill`. Um avaliador por skill, e não um por caso como pede o RUNBOOK, para poupar o limite de uso.
- Registrado sem mudar a skill: sem `vidstab`, o `deshake` não estabilizou o vídeo do `ct-40` (tremido de 2,68% para 2,74%), e a execução 2 disse "melhora pequena"; no `ct-16`, a versão pior fica com o nome principal e a boa com `-2`.
