# iteration-log — export

Execuções do `skill-creator` (D-18): 4 casos de `evals.json`; executor e grader como subagentes, com o prompt do executor do RUNBOOK (D16). Taxas do `benchmark.json` de cada iteração (média das `expectations` aprovadas pelo grader, por execução). Os `checks` por script estão em `run-K/checks.txt`. O F6 é um padrão de teste de 60 s em 1080p, sem marca de cor, com áudio AAC mono (tom); o F5 tem 1279×719 em `yuv444p`; o F15 é uma cópia de 10 s do F1 com o nome `aula d'água: teste.mp4`. Todos os casos usam o FFmpeg real (6.1.1).

## Iteração 1 — 2026-12-24

- Taxa com o plugin: 100% (54 de 54 expectations; `checks` aprovados em 12 de 12 execuções)
- Taxa sem o plugin: 50,0% (27 de 54 expectations; `checks` aprovados em 0 de 12 execuções)
- Execuções: 3 `with_skill` e 3 `without_skill` por caso (a única iteração com `without_skill`, D43).
- Onde o plugin fez diferença: sem o plugin, as 12 saídas ficaram em `outputs/`; no `ct-13`, as 3 reescalaram o 1279×719 para 1280×720 (a imagem inteira reamostrada) em vez de cortar ou acrescentar 1 px; no `ct-25`, as 3 trocaram o nome do arquivo (sem acento, apóstrofo e dois-pontos) e normalizaram o volume sem pedido; no `ct-14`, nenhuma mostrou a conta do bitrate; no `ct-12`, nenhuma disse a data das recomendações nem os valores medidos.
- O que a análise apontou: com o script, as 3 execuções de cada caso geram o mesmo arquivo (a variação está só na resposta); a prévia sai na resolução do final, contra a regra de 720 px da `video-base`, e só metade das respostas disse isso; com `--tamanho`, a prévia repartia o alvo inteiro pelos 5 s (1080p a 15 Mbps para um final de 720p a 1,2 Mbps); 384 kbps para áudio mono (o AAC limita a cerca de 288 kbps num canal e avisa num nível que o script escondia); o YouTube pede MP4 sem lista de edição e todos os arquivos tinham uma; as respostas erraram de que lado saiu o pixel e quanto mudou a proporção.
- O que mudou para a iteração 2: prévia com o bitrate e a resolução do final no tamanho-alvo; a exceção da prévia declarada na `SKILL.md`; áudio por canais no YouTube (128 mono, 384 estéreo, 512 em 5.1, conferido na página oficial) e mono pela metade nos outros presets; MP4 do YouTube sem lista de edição (`-use_editlist 0` com `negative_cts_offsets`, o vídeo continua começando em 0 s); notas do script com o lado do pixel, o desvio de proporção, o bitrate de áudio medido e o SSIM no tamanho-alvo.

## Iteração 2 — 2026-12-24

- Taxa com o plugin: 100% (54 de 54 expectations; `checks` aprovados em 12 de 12 execuções)
- Taxa sem o plugin: 50,0% (linha de base da iteração 1, não repetida (D43))
- Execuções: 3 `with_skill` por caso.
- Resultado das mudanças: no `ct-12` e no `ct-25`, MP4 sem `elst`, vídeo começando em 0 s, AAC mono pedido a 128 kbps e medido entre 96 e 122 kbps, e as respostas disseram o número medido; no `ct-13`, as 3 disseram "1 coluna à direita e 1 linha embaixo" e 0,061% (o grader conferiu por PSNR que foi corte, não reescala); no `ct-14`, prévia em 720p com o bitrate do final e SSIM 0,991 do final dito na resposta.
- Crítica dos graders que fica registrada: o limite do `ct-14` é 10 MiB (10.485.760 bytes) e o script mira 10.000.000; nenhum check distingue corte de reescala no `ct-13`, nem confere `pix_fmt`, áudio e cor no `ct-13` e no `ct-25`; nenhum check cobre o que é próprio do YouTube (lista de edição, GOP, B-frames); afirmações pequenas e erradas sobre a origem (posição da pausa do áudio, byte do `moov`) não derrubam expectation. Mudar os checks é mudar valores aprovados no portão: fica registrado.

## Iteração 3 — 2026-12-24

- Tipo: confirmação (D43)
- Taxa com o plugin: 100% (18 de 18 expectations; `checks` aprovados em 4 de 4 execuções)
- Taxa sem o plugin: 50,0% (linha de base da iteração 1, não repetida (D43))
- Execuções: 1 `with_skill` por caso, em `confirm-3/`, depois da revisão (D53); `check-evals.sh` à mão e um grader para os 4 casos.
- O que mudou antes desta rodada: nota de áudio só com bitrate pedido (o `mestre` com áudio quebrava); escada de resolução do tamanho-alvo a partir do preset, sem subir e sem quebrar abaixo de 360 px; SSIM contra a origem com a mesma cadeia; BT.601 de 525 ou 625 linhas pela altura; Shorts aceita quadrado; `--crf 0` respeitado; `--inicio` depois do fim recusado; GOP pelo fps de saída.
- Resultado: nenhuma regressão. Os arquivos finais dos 4 casos saíram iguais aos da iteração 2 (mesmo tamanho em bytes); o grader conferiu por PSNR o corte do `ct-13`, o `rc=2pass` e a conta do `ct-14`, e a ausência de `elst` no `ct-12`.
- Registrado sem mudar a skill: o F5 tem pixel não quadrado (SAR 11504:11511), mantido na saída, e nenhuma expectation olha isso; afirmações pequenas e erradas nas respostas (sinal de menos de um LUFS, byte do nome da caixa `moov`).

## Iteração homolog — 2026-12-31

- Tipo: homologação (fase 20)
- Taxa com o plugin: 100% (36 de 36 expectations; `checks` aprovados em 8 de 8 execuções)
- Ambiente: FFmpeg 8.1.4 com `whisper`, AlmaLinux 10 (as iterações anteriores usaram o 6.1.1).
- Execuções: 2 `with_skill` por caso, em `iteration-homolog/` (D78; um caso só passa com 2 de 2). Sem `without_skill`. Um avaliador por skill, e não um por caso como pede o RUNBOOK, para poupar o limite de uso.
- `ct-12` repetido com a saída já existente (`iteration-homolog-repeat/`): 2 de 2 gravaram `F6-youtube-2.mp4` e deixaram o arquivo anterior intacto (hash conferido).
- Achado: o SSIM saía baixo sem perda em origem sem marca de cor (0,971 em vez de 0,995), porque o FFmpeg convertia a cor de um dos lados. Corrigido (D84).
- Depois da correção, `ct-14` refeito em `iteration-homolog-fix/`: `checks` aprovados em 2 de 2, com SSIM 0,991 dito nas duas respostas (sem avaliador).
