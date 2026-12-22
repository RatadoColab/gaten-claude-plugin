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
