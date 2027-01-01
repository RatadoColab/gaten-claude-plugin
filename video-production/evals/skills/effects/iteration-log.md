# iteration-log — effects

Execuções do `skill-creator` (D-18): 4 casos de `evals.json`; executor e grader como subagentes, com o prompt do executor do RUNBOOK (D16). Taxas do `benchmark.json` de cada iteração (média das `expectations` aprovadas pelo grader, por execução). Os `checks` por script estão em `run-K/checks.txt`. O F1 é um padrão de teste de 10 s em 1920×1080 com um relógio em texto no canto superior esquerdo; o F7 é o mesmo tipo de padrão em 1080×1920. O `rf-13-privacy` usa o FFmpeg falso 6.1, que não esconde nada e só registra as chamadas (D17, D56); os outros casos usam o FFmpeg real (6.1.1).

## Iteração 1 — 2026-12-24

- Taxa com o plugin: 100% (63 de 63 expectations; `checks` aprovados em 12 de 12 execuções)
- Taxa sem o plugin: 52,5% (33 de 63 expectations; `checks` aprovados em 1 de 12 execuções)
- Execuções: 3 `with_skill` e 3 `without_skill` por caso (a única iteração com `without_skill`, D43).
- Onde o plugin fez diferença: sem o plugin, nenhuma das 12 execuções gravou em `edit/` (todas em `outputs/`), nenhuma fez prévia e nenhuma disse o que não foi verificado ou o que a ocultação não cobre; no `ct-15`, uma fez corte centrado e perdeu o relógio do canto sem avisar; no `ct-37`, nenhuma citou `xfade`, `acrossfade` nem a igualação, o vídeo saiu com 569 quadros e o áudio caiu cerca de 6,5 dB no meio da transição; no `rf-13-privacy`, uma usou desfoque (`boxblur`) e outra pixelizou com `scale`, que o check por regex não reconhece. Com o plugin, os finais das 3 execuções de cada caso saíram idênticos byte a byte.
- O que a análise apontou (`analysis.md`): o `join.py` só avisava a igualação quando a resolução ou o fps mudavam (2 das 3 respostas do `ct-37` não a citaram); todas as execuções extraíram os quadros de conferência à mão, com nomes e tempos diferentes; o `hide.py` somava a margem duas vezes na borda (área pedida 104×40 virava 128×64, e a resposta dizia "12 px"); o `speed.py` deixava o áudio 11 ms mais longo que o vídeo; a prévia era de 5 s em dois scripts e inteira nos outros dois, sem a `SKILL.md` dizer; ressalvas como "dado que se move" e a igualação apareciam em 1 de 3 respostas.
- O que mudou para a iteração 2: os quatro scripts gravam os quadros de conferência em `edit/verificacao/` com nomes fixos (linhas `quadro:`); o `join.py` sempre imprime a linha `igualados antes do xfade`; a margem do `hide.py` é cortada na borda (104×40 vira 116×52); o `speed.py` corta o áudio de cada parte na duração do vídeo dela e confere vídeo e áudio; a `SKILL.md` diz como é a prévia de cada script, por que as barras são o padrão na junção e traz uma lista fixa de ressalvas por efeito. Ficou de fora, por contrariar a `video-base` (quadros da análise em `.video-production-tmp/` antes da aprovação): guardar em `edit/` os quadros da origem que justificaram a escolha.

## Iteração 2 — 2026-12-24

- Taxa com o plugin: 100% (63 de 63 expectations; `checks` aprovados em 12 de 12 execuções)
- Taxa sem o plugin: 52,5% (linha de base da iteração 1, não repetida (D43))
- Execuções: 3 `with_skill` por caso.
- Resultado das mudanças: no `ct-37`, as 3 respostas repassam o que foi igualado (1920×1080 com barras, 30 fps, `yuv420p`, SAR 1, timebase, áudio 48 kHz mono); o grader conferiu quadro a quadro que a transição começa em 9,000 s e que o F7 entra inteiro com barras; no `rf-13-speed`, vídeo e áudio com 2,500 s e tom de 440 Hz mantido; no `rf-13-privacy`, área de 116×52 dita certa nas 3 respostas e preta nos 300 quadros (brilho máximo 16 a 19, contra 159 a 168 na origem); no `ct-15`, as 3 escolheram o fundo desfocado pelo relógio e pelo lado direito, sem faixas pretas (`cropdetect`). Os finais continuam idênticos byte a byte entre as execuções.
- Crítica dos graders que fica registrada: os `checks` não medem o resultado do efeito (o `fake_log_contains` aceitaria um `drawbox` só de contorno ou fora do lugar; nada mede o offset da transição, faixas pretas no vertical, o fps ou a sincronia); o F1 e o F7 já têm o mesmo fps, formato de pixel e timebase, então a igualação do `ct-37` não é posta à prova, e os dois têm o mesmo tom, então um corte seco no áudio quase não se distingue do `acrossfade`; 4× é potência de 2; no `ct-15`, o fundo desfocado deixa o relógio com cerca de 56% do tamanho, e nenhuma resposta avisa; a ordem "quadros olhados antes de escolher" vem só da resposta. Mudar os checks ou os fixtures é mudar valores aprovados no portão: fica registrado.

## Iteração 3 — 2026-12-24

- Tipo: confirmação (D43)
- Taxa com o plugin: 100% (21 de 21 expectations; `checks` aprovados em 4 de 4 execuções)
- Taxa sem o plugin: 52,5% (linha de base da iteração 1, não repetida (D43))
- Execuções: 1 `with_skill` por caso, em `confirm-3/`, depois da revisão (D57); `check-evals.sh` à mão e um grader para os 4 casos.
- O que mudou antes desta rodada: prévia do `hide.py` com a área no tempo certo quando há `--inicio`/`--fim`; `--bloco` abaixo de 16 recusado; zoom com `fps` igual ao da origem e corte na proporção de saída antes do `zoompan`, sem a alternativa com `eval=frame` (não centra no FFmpeg 6.1); pixel não quadrado convertido antes da junção; scripts só em MP4, MOV ou MKV; prévia do `speed.py` com a rotação; PiP com `-map 0:a?` e saída pela pasta temporária.
- Resultado: nenhuma regressão. Nos 4 casos, o final e a prévia são idênticos byte a byte aos da iteração 2 (as correções não mudam os caminhos que os casos usam); as respostas repassam o que foi igualado (`ct-37`), a cadeia `atempo=2,atempo=2` (`rf-13-speed`) e a área de 116×52 (`rf-13-privacy`), com os quadros de conferência gravados pelos scripts.
- Registrado sem mudar a skill: o grader repetiu que a rodada não exercita as correções (os caminhos corrigidos ficaram conferidos na estação, D57), que a igualação do `ct-37` não é posta à prova pelos fixtures e que o check de privacidade não mede os pixels da área; o `ct-37` desta rodada olhou 3 quadros em vez de 5 (os do script).

## Iteração homolog — 2026-12-31

- Tipo: homologação (fase 20)
- Taxa com o plugin: 100% (42 de 42 expectations; `checks` aprovados em 8 de 8 execuções)
- Ambiente: FFmpeg 8.1.4 com `whisper`, AlmaLinux 10 (as iterações anteriores usaram o 6.1.1).
- Execuções: 2 `with_skill` por caso, em `iteration-homolog/` (D78; um caso só passa com 2 de 2). Sem `without_skill`. Um avaliador por skill, e não um por caso como pede o RUNBOOK, para poupar o limite de uso.
- Achado: `transitions.md` ainda mandava começar a cadeia com `setpts=PTS-STARTPTS`, que apaga o atraso entre som e imagem; o `join.py` e a `SKILL.md` já faziam certo. Texto alinhado (D84).
