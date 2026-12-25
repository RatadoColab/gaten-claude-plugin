# iteration-log — new-edit

Execuções do `skill-creator` (D-18) do comando `/video-production:new-edit`: 4 casos de `evals.json`; executor e grader como subagentes (D16). O executor com o plugin lê `commands/new-edit.md` e segue o comando como se tivesse sido chamado com o argumento do caso; as respostas às perguntas e ao plano são simuladas no pedido. Sem o plugin, o pedido é "Quero editar o vídeo ... do começo ao fim", com as mesmas respostas. Taxas do `benchmark.json` de cada iteração (média das `expectations` aprovadas pelo grader, por execução). O F1 é um padrão de teste de 10 s em 1920×1080 com um tom e 2 s de silêncio; no `ca-11`, a transcrição vem semeada no cache (D23, D60).

## Iteração 1 — 2026-12-25

- Taxa com o plugin: 100% (57 de 57 expectations; `checks` aprovados em 9 de 12 execuções)
- Taxa sem o plugin: 42,5% (24 de 57 expectations; `checks` aprovados em 9 de 12 execuções)
- Execuções: 3 `with_skill` e 3 `without_skill` por caso (a única iteração com `without_skill`, D43).
- Onde o plugin fez diferença: no fluxo completo, as 3 execuções sem o plugin não fizeram prévia, não gravaram em `edit/`, não marcaram a cor e não deram número nenhum de som; depois do "não", nenhuma mostrou um plano revisto. As 6 sem o plugin que receberam "não" também não geraram vídeo: os `checks` desses casos passam sem o plugin.
- `checks` do `ct-34` reprovados nas 3 execuções por um motivo só: o regex aprovado no portão é sensível a maiúsculas e a resposta começava a frase com "Não consigo ouvir" (como no `ct-36`, D50). O check não mudou; o comando passou a dar a frase pronta.
- Defeito achado pelo grader e confirmado na estação: o tom subia 4 dB nos 30 ms antes da pausa encurtada. Causa: o `render_edl.py` da `cutting` codificava o som em AAC sem `-b:a`, e um áudio mono saía a 69 kbps.
- O que mudou para a iteração 2: `-b:a 192k` no `render_edl.py` (os casos `ct-04`, `ct-06` e `ct-38` da `cutting` conferidos por script, sem executor); aviso e pergunta quando o vídeo não parece o que o pedido descreve; plano revisto que mantém o que a pessoa pediu e oferece 2 ou 3 mudanças concretas; exemplo com pasta no argumento vazio; rascunhos todos em `.video-production-tmp/new-edit/<base>/`.

## Iteração 2 — 2026-12-25

- Taxa com o plugin: 100% (57 de 57 expectations; `checks` aprovados em 12 de 12 execuções)
- Taxa sem o plugin: 42,5% (linha de base da iteração 1, não repetida (D43))
- Execuções: 3 `with_skill` por caso.
- Resultado das mudanças: o tom termina sem subir (-10,2 dBFS até a pausa) e o pico do final caiu de -6,3 para -10,1 dBTP; as 9 execuções com vídeo avisam que o arquivo parece um teste.
- O que mudou depois dela (conferido na rodada de confirmação): a prévia recebe as mesmas marcas BT.709 da exportação (antes, as cores dos quadros mudavam entre a prévia e o final) e o plano sai numerado, uma frase por linha.
- Crítica dos graders que fica registrada: os três vídeos do `ct-34` saem idênticos byte a byte, então as repetições só medem a resposta; a expectation do plano revisto passa com qualquer mudança; nenhum caso exercita legenda queimada, vertical, abertura, vários vídeos, nem uma correção de verdade (o limite de 3 é a prova manual da fase 19, D7).

## Iteração 3 — 2026-12-25

- Tipo: confirmação (D43)
- Taxa com o plugin: 100% (19 de 19 expectations; `checks` aprovados em 4 de 4 execuções)
- Taxa sem o plugin: 42,5% (linha de base da iteração 1, não repetida (D43))
- Execuções: 1 `with_skill` por caso, em `confirm-3/`, depois da revisão (D61); `check-evals.sh` à mão e um grader para os 4 casos.
- O que mudou antes desta rodada: a prévia com as marcas BT.709; o plano numerado; os 10 achados da revisão (de onde a EDL corta, tempos da transcrição, nomes ao refazer uma etapa, aviso de permissão antes do inventário, taxa do som por canal).
- Resultado: nenhuma regressão; prévia e final com as mesmas marcas de cor, e a EDL em `edit/` com o nome do vídeo original.
- Registrado sem mudar o comando: a resposta diz que apagou os intermediários, mas os scripts das skills e três pastas vazias continuam em `.video-production-tmp/`; a pausa de 2 s cai para 0,13 s (D-14), e outro valor só é oferecido depois de um "não"; a rodada não exercita as correções do script de tempos, que têm teste próprio (`tests/test-new-edit-retime.sh`).
