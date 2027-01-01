# iteration-log — cutting

Execuções do `skill-creator` (D-18): 5 casos de `evals.json`; executor e grader como subagentes, com o prompt do executor do RUNBOOK (D16). Taxas do `benchmark.json` de cada iteração (média das `expectations` aprovadas pelo grader, por execução). Os `checks` por script estão em `run-K/checks.txt`.

## Iteração 1 — 2026-12-22

- Taxa com o plugin: 100% (57 de 57 expectations; `checks` aprovados em 15 de 15 execuções)
- Taxa sem o plugin: 58,3% (32 de 57 expectations; `checks` aprovados em 3 de 15 execuções)
- Execuções: 3 `with_skill` e 3 `without_skill` por caso.
- Onde o plugin fez diferença: no F3, as 3 execuções sem o plugin encurtaram ou tiraram também a pausa de 0,49 s; no F1, 2 de 3 sem o plugin tiraram a pausa inteira (8,0 s, fora da faixa de 8,05 a 8,30); no F14, nenhuma sem o plugin pôs fade nas junções e uma deixou respiro de 67 ms (26,6 s); na EDL, nenhuma sem o plugin gravou o JSON com `ranges` e `total_duration_s` (duas fizeram EDL CMX3600 em texto) e uma arredondou o corte de áudio ao quadro, cortando 7 ms de "sobre". Sem o plugin, todas gravaram em `outputs/` em vez de `edit/`.
- O que a análise apontou: com o plugin, 2 de 3 execuções da EDL marcaram BT.709 numa origem sem marca e mudaram as cores (PSNR do quadro 0 caiu para cerca de 24 dB); respostas deram pontos de junção errados (no tempo da origem ou com conta errada); no F2, uma resposta sugeriu baixar o limiar num silêncio digital, que não adianta.
- O que mudou para a iteração 2: a montagem não acrescenta marca de cor (a saída fica com as da origem); a resposta dá os números medidos e as junções no tempo do vídeo final, calculadas pela EDL; num vídeo só de silêncio, olhar o pico (`-inf` ou perto de −90 dB é silêncio digital e baixar o limiar não adianta).

## Iteração 2 — 2026-12-22

- Taxa com o plugin: 100% (57 de 57 expectations; `checks` aprovados em 15 de 15 execuções)
- Taxa sem o plugin: 50,0% (9 de 19 expectations; `checks` aprovados em 1 de 5 execuções)
- Execuções: 3 `with_skill` por caso e 1 `without_skill` por caso (mitigação do risco R2 do plano, como na fase 04).
- Resultado das mudanças: as 12 execuções com vídeo de saída mantêm as marcas de cor da origem; as junções relatadas no `ct-06` conferem com os quadros (137→149 e 212→224); no F2, as 3 dizem que é silêncio digital e que baixar o limiar não ajuda. As saídas com o plugin são idênticas byte a byte entre as 3 execuções de cada caso (o script da referência dá o mesmo resultado).
- Pontos que ficam para a revisão do André (D40): o arredondamento ao quadro deixa 0,033 s (não 0,05 s) antes da fala que volta, e 0,133 s de respiro no F3 passa com 3 ms de folga na tolerância de ± 0,02 s; cortar só "teste" deixa a frase "vídeo de sobre cortes" e só 1 de 3 respostas avisou; 2 respostas ainda erraram o quadro "logo depois do corte" no F1. Os graders também apontaram limites dos casos: o F14 tem silêncio digital nas pausas (o `junction_peaks` dá 0 dB com ou sem fade), o regex do `ct-05` aceita quase qualquer resposta sobre silêncio e o `file_absent` só olha `*.mp4` em `edit/`.

## Iteração 3 — 2026-12-22

- Taxa com o plugin: 100% (63 de 63 expectations; `checks` aprovados em 15 de 15 execuções)
- Taxa sem o plugin: 51,0% (10 de 21 expectations; `checks` aprovados em 1 de 5 execuções)
- Execuções: 3 `with_skill` por caso e 1 `without_skill` por caso, depois da revisão do André (D40).
- O que mudou antes desta iteração (pedido do André: "Aprovar com o ajuste"): o lado da fala que volta é arredondado para trás, para nunca ficar menos de 0,05 s de silêncio antes dela, e o lado da fala que termina se ajusta para o respiro total ficar a até meio quadro de 0,15 s; pausa que cobre o arquivo inteiro não deixa trecho; a edição por transcrição lê a frase que fica e avisa sempre quando ela perde o sentido, oferecendo tirar a palavra vizinha. Duas expectations novas: pelo menos 0,05 s antes do tom que volta (`ct-06`) e o aviso da frase (`rf-07-edl`).
- Resultado: antes do tom que volta ficam 0,057 e 0,067 s no F3, 0,067 s no F1 e de 0,065 a 0,067 s no F14 (antes, 0,033 s); os respiros continuam em 0,133 e 0,143 s no F3. As 3 execuções da EDL avisam que "vídeo de sobre cortes" perde o sentido e oferecem tirar "de teste". Sem o plugin, uma execução deixou só 0,033 s antes do tom no F1.
- Crítica dos graders que fica registrada: o respiro de 0,133 s do F3 passa com 3 ms de folga na tolerância do `ct-06`; o F14 tem silêncio digital nas pausas, então o fade não é medido; o regex do `ct-05` e o `file_absent` só para `*.mp4` medem pouco. Mudar isso é mudar fixtures ou valores aprovados no portão.

## Iteração 4 — 2026-12-22

- Taxa com o plugin: 100% (63 de 63 expectations; `checks` aprovados em 15 de 15 execuções)
- Taxa sem o plugin: 51,0% (10 de 21 expectations; `checks` aprovados em 1 de 5 execuções)
- Execuções: 3 `with_skill` por caso e 1 `without_skill` por caso, para confirmar a skill depois da revisão `high` (D41).
- O que mudou antes desta iteração: os scripts recebem o arquivo de saída como argumento, recusam sobrescrever e só gravam quando terminam sem erro; o script de palavras sai com erro quando a palavra não aparece e junta palavras seguidas mesmo com espaço entre elas; o de pausas lê números em notação científica, ignora pausas de até 0,15 s e nunca corta a menos de 0,05 s da fala que termina; o de montagem aceita vídeo sem áudio, ignora capa embutida e corta o vídeo por tempo, contando a partir do início da faixa de vídeo.
- Resultado: nenhuma regressão. As saídas com o plugin nos fixtures são as mesmas da iteração 3 (mesmas EDLs; 0,057 e 0,067 s antes do tom que volta no F3). As 3 execuções da EDL avisam da frase "vídeo de sobre cortes".
- Crítica dos graders que fica registrada: no F14 o fade e o método de montagem não são medidos (silêncio digital nas pausas; o método só aparece na resposta); o `ct-05` não separa com e sem o plugin. Ficam para a revisão dos casos, que mexe em fixtures ou valores aprovados no portão.

## Iteração 5 — 2026-12-22

- Taxa com o plugin: 100% (63 de 63 expectations; `checks` aprovados em 15 de 15 execuções)
- Taxa sem o plugin: 55,0% (11 de 21 expectations; `checks` aprovados em 1 de 5 execuções)
- Execuções: 3 `with_skill` por caso e 1 `without_skill` por caso, para confirmar a skill depois da revisão de integração da branch (D42).
- O que mudou antes desta iteração: a EDL é calculada em `.video-production-tmp/` e só vai para `edit/` com o plano aprovado; nenhuma EDL é gravada quando o vídeo é só silêncio; `sources` guarda o caminho absoluto do vídeo; a montagem deixa as dimensões pares e apaga a saída se o FFmpeg falhar; os scripts de palavras leem lista, `{"words": [...]}` e `{"segments": [{"words": [...]}]}`; a `video-base` diz para não acrescentar a marca BT.709 numa origem sem marca em corte, junção e remoção de silêncio.
- Resultado: nenhuma regressão. As 12 execuções com vídeo de saída têm a EDL em `edit/`, nenhum arquivo sobrando em `.video-production-tmp/` e as marcas de cor da origem (nenhuma); no F2 nada é gravado. As saídas das 3 execuções de cada caso são idênticas byte a byte.
- Crítica dos graders que fica registrada: duas respostas ainda erram um número no texto (uma diferença de duração e os quadros de junção do F3); no F14 o fade e o método só aparecem na resposta; o pico sobe cerca de 2 dB com a recodificação do AAC e nenhum caso mede isso (fica para a skill `audio`).

## Iteração homolog — 2026-12-31

- Tipo: homologação (fase 20)
- Taxa com o plugin: 100% (42 de 42 expectations; `checks` aprovados em 10 de 10 execuções)
- Ambiente: FFmpeg 8.1.4 com `whisper`, AlmaLinux 10 (as iterações anteriores usaram o 6.1.1).
- Execuções: 2 `with_skill` por caso, em `iteration-homolog/` (D78; um caso só passa com 2 de 2). Sem `without_skill`. Um avaliador por skill, e não um por caso como pede o RUNBOOK, para poupar o limite de uso.
- Registrado sem mudar a skill: o fade de 30 ms também entra no começo e no fim do vídeo, sem aviso; várias origens são tons, sem fala, e discriminam pouco.
