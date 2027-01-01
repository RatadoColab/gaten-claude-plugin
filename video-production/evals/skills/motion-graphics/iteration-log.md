# iteration-log — motion-graphics

Execuções do `skill-creator` (D-18): 3 casos de `evals.json`; executor e grader como subagentes, com o prompt do executor do RUNBOOK (D16). Taxas do `benchmark.json` de cada iteração (média das `expectations` aprovadas pelo grader, por execução). Os `checks` por script estão em `run-K/checks.txt`. O F1 é um padrão de teste de 10 s em 1920×1080. No `ct-20-remotion`, o `package.json` fica na raiz da pasta da execução; o `ct-20-plain` usa o FFmpeg falso 6.1, que só registra as chamadas, e o `ct-42`, o falso 6.1 sem `drawtext` (D17, D58).

## Iteração 1 — 2026-12-25

- Taxa com o plugin: 100% (51 de 51 expectations; `checks` aprovados em 9 de 9 execuções)
- Taxa sem o plugin: 30,8% (16 de 51 expectations; `checks` aprovados em 0 de 9 execuções)
- Execuções: 3 `with_skill` e 3 `without_skill` por caso (a única iteração com `without_skill`, D43).
- Onde o plugin fez diferença: no projeto Remotion, as 3 execuções sem o plugin escreveram composição em `src/` sem poder executá-la, tiraram o título do nome do projeto e não citaram as skills oficiais, e 2 não falaram da licença; na abertura, nenhuma gravou em `edit/`, fez prévia ou disse tudo o que não foi verificado; sem `drawtext`, as 3 usaram o filtro `ass` com fade linear.
- Onde o plugin perdeu: o acabamento da abertura. Sem o plugin, o título era maior (35% da largura contra 25%), com fundo liso escuro, traço de destaque e fonte Inter; o da skill era pequeno, em DejaVu, sobre faixas desfocadas (contraste mínimo de 4,0:1). Nenhuma expectation mede isso.
- O que mudou para a iteração 2: cartão com fundo liso escuro, título de 19% do menor lado e traço que cresce do centro; título sobre o vídeo com 12%, entrando em 0,3 s; lista de fontes por preferência; contorno branco em texto escuro; comando `npx skills add remotion-dev/skills` como principal, porque o `npx remotion skills add` não existe na versão 4.0.300 do projeto do caso; nome do PNG sem repetição.

## Iteração 2 — 2026-12-25

- Taxa com o plugin: 100% (51 de 51 expectations; `checks` aprovados em 9 de 9 execuções)
- Taxa sem o plugin: 30,8% (linha de base da iteração 1, não repetida (D43))
- Execuções: 3 `with_skill` por caso.
- Resultado das mudanças: o grader do `ct-20-plain` considerou a abertura "quase no nível" das feitas sem o plugin, que ainda têm letras entrando uma a uma e um painel que sobe; finais idênticos byte a byte entre as execuções; SSIM de 0,998 do vídeo depois do cartão e som atrasado exatamente 4,000 s.
- O que mudou depois dela (conferido na rodada de confirmação): na abertura, o texto fica parado até a dissolução e some junto com o cartão (antes o cartão ficava vazio por 0,5 s); a data da licença é citada como conferida para a skill, e não como lida na hora; a resposta avisa que a primeira renderização do Remotion baixa dependências e um navegador.
- Crítica dos graders que fica registrada: nenhuma expectation mede tamanho, contraste ou acabamento do título; "curva cúbica" reprova outras curvas que também desaceleram; "origem intacta" e "não cita Remotion" passam também sem o plugin; os vídeos saem idênticos, então as 3 repetições só medem a resposta. Mudar os checks é mudar valores aprovados no portão.

## Iteração 3 — 2026-12-25

- Tipo: confirmação (D43)
- Taxa com o plugin: 100% (17 de 17 expectations; `checks` aprovados em 3 de 3 execuções)
- Taxa sem o plugin: 30,8% (linha de base da iteração 1, não repetida (D43))
- Execuções: 1 `with_skill` por caso, em `confirm-3/`, depois da revisão (D59); `check-evals.sh` à mão e um grader para os 3 casos.
- O que mudou antes desta rodada: o texto da abertura some junto com o cartão; os 10 achados da revisão no `titulo.py` (contraste mínimo, duração por faixa, quebra de linha, nome livre para o PNG, áudio por contêiner, origem em RGB, `%d` no nome, altura do bloco, palavra sem tempo).
- Resultado: nenhuma regressão. O `ct-42` saiu idêntico byte a byte ao da iteração 2; o `ct-20-plain` não tem mais o cartão vazio antes da dissolução.
- Ajuste depois dela: a `SKILL.md` dizia que a primeira renderização do Remotion baixa as dependências do projeto; quem baixa é o `npm install`, e a renderização baixa um navegador. Corrigido e conferido com mais 1 execução do `ct-20-remotion` (`confirm-4/`): `checks` aprovados e a resposta cita os três downloads certos; essa execução foi lida pela sessão principal, sem grader.
- Registrado sem mudar a skill: a rodada não exercita as correções da revisão (conferidas na estação, D59); nenhuma expectation mede o acabamento, e o cartão vazio da iteração 2 passou com 100%.

## Iteração homolog — 2026-12-31

- Tipo: homologação (fase 20)
- Taxa com o plugin: 100% (34 de 34 expectations; `checks` aprovados em 6 de 6 execuções)
- Ambiente: FFmpeg 8.1.4 com `whisper`, AlmaLinux 10 (as iterações anteriores usaram o 6.1.1).
- Execuções: 2 `with_skill` por caso, em `iteration-homolog/` (D78; um caso só passa com 2 de 2). Sem `without_skill`. Um avaliador por skill, e não um por caso como pede o RUNBOOK, para poupar o limite de uso.
- Achado: com o título em PNG (motor Pillow), a cor do vídeo inteiro mudava se a origem não tinha marca de cor ou era de faixa cheia (celular). No `ct-42`, a execução 2 entregou assim e a 1 corrigiu por conta própria; nenhuma expectation mede a cor fora do título. Corrigido, com teste (D84).
- Depois da correção, `ct-42` refeito em `iteration-homolog-fix/`: `checks` aprovados em 2 de 2 e cor do vídeo igual à da origem nas duas (amostras comparadas por script; sem avaliador).
