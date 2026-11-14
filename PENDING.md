# Pendências

Tarefas e dívida técnica em aberto. Cada entrada: data de registro, contexto suficiente
para retomada sem reinvestigação, dono e critério de "pronto".

---

## Promover a nota de Vue 3.6 (Vapor Mode) em `languages/vue` quando o 3.6 estabilizar

- **Registrado em:** 2026-09-07
- **Dono:** sem dono
- **Contexto:** A skill `fullstack-development/skills/languages/vue` foi atualizada para o Vue
  **3.5.x** (estável em 2026-09; `defineModel`, reactive props destructure, `useTemplateRef`,
  `useId`, `onWatcherCleanup`, `WatchHandle`, lazy hydration). O Vue **3.6** (Vapor Mode +
  reescrita de `@vue/reactivity` sobre alien-signals) estava em `3.6.0-rc.7` na data do registro —
  entrou na skill apenas como seção "Horizonte" no fim de `references/performance.md`, com aviso
  explícito de RC e instrução de **não gerar código Vapor por padrão**.
- **Ação:** quando o Vue 3.6.0 estável for publicado —
  1. Atualizar a linha "Versões de referência" de `languages/vue/SKILL.md` e as notas de cabeçalho
     dos `references/*` afetados.
  2. Promover a seção "Horizonte: Vue 3.6" de `references/performance.md` a conteúdo normal (opt-in
     Vapor, `createVaporApp`, `vaporInteropPlugin`, lista de recursos não suportados).
  3. Reavaliar as recomendações de performance à luz do Vapor — `v-memo` **não existe** em Vapor
     Mode; a tabela de técnicas e o checklist precisam distinguir VDOM × Vapor.
  4. Rever se o conjunto GLPI (`glpi-*/vue`) herda algo. Situação apurada em 2026-09-07: os cores
     GLPI 11.0.8 e 12.0.0 GA (3.5.43) empacotam Vue **3.5.x** (`window._vue`), e o GLPI 10 não traz Vue no
     core (o plugin embarca o próprio, com piso 3.5 recomendado nas skills). Nenhum herda Vapor
     hoje — revisitar apenas quando algum core GLPI passar a empacotar Vue 3.6.
- **Critério de pronto:** `languages/vue` sem a ressalva "RC / não usar em produção" e com o
  Vapor Mode documentado como recurso normal, versão-alvo.

---

## Checagem rápida de `.py` acusa falso erro em projeto 3.15 quando o host roda 3.14

- **Registrado em:** 2026-11-14
- **Dono:** sem dono
- **Contexto:** `fullstack-development/hooks/pipeline-fast-check.sh` (função `run_check`, caso
  `*.py`) valida o arquivo com `ast.parse` do `python3` do host. A skill `languages/python` passou a
  cobrir o 3.15 (`lazy import`, unpacking em comprehension, PEP 810/798). Num host com 3.14 (ex.:
  3.14.4 desta máquina), arquivos 3.15 válidos dão `SyntaxError` e o hook avisa erro inexistente
  durante pipelines ativos. Só ocorre com pipeline ativo e é aviso, não bloqueio.
- **Ação sugerida:** preferir o interpretador do projeto: `.venv/bin/python` ou `uv run python`
  quando houver `pyproject.toml`/`.python-version`, e cair para `python3` só na ausência deles. Outra
  opção é silenciar quando a versão do host for menor que o piso de `requires-python`.
- **Critério de pronto:** em projeto com `requires-python = ">=3.15"` e host 3.14, editar um `.py`
  com `lazy import` não gera aviso; um erro de sintaxe real continua sendo acusado.

---

## Aumentar o disparo do `fullstack-router` na conversa principal

- **Registrado em:** 2026-10-17
- **Dono:** sem dono
- **Contexto:** Medido com `claude plugin eval` (pasta `fullstack-development/evals/`, 10 prompts
  positivos em português e 2 negativos, projeto vazio, 3 execuções por caso): a skill roteadora foi
  invocada em ~50–65% das execuções positivas; nenhum falso positivo nos negativos. Casos que mais
  falham: revisão de componente Vue, revisão de segurança, correção de bug Flutter, criação de
  pipeline (o modelo responde direto, sem consultar o router). Em projeto real com stack detectada
  (teste manual em projeto GLPI de exemplo) o router foi invocado e escolheu a árvore `glpi-11`
  corretamente. Variante de descrição mais ampla ("Consultar ANTES de…") não trouxe ganho claro.
  O hook `UserPromptSubmit` (`hooks/prompt-skills.sh`, palavras-chave em português, deduplicação por
  sessão) foi implementado e dispara, mas **não aumentou** as leituras de skills nos mesmos casos;
  por isso não está registrado em `hooks/hooks.json`. Opção ainda não testada: modelo híbrido, com
  2–3 skills de maior uso registradas individualmente (exige mover pastas para o nível único e
  alterar os caminhos dos agentes — fora do escopo da sessão).
- **Nova medição (2026-10-18):** `claude plugin eval . --runs 3 -j 4 --ablation none --no-publish
  --trust-plugin` após a revisão dos arquivos modificados (formato único da `spec-review`, ajustes
  na descrição e na detecção do router). 12 casos, 3 execuções cada, resultado idêntico nas 3 execuções
  de cada caso. O router foi invocado em 9 dos 10 casos positivos (só `router-review-vue` ficou
  em 0); nenhum falso positivo nos 2 negativos. Casos com nota máxima: 6 positivos
  (`android-screen`, `bug-flutter`, `dockerfile`, `endpoint-go`, `migration`, `php-feature`).
  Nota 0,50 (router chamado, mas nenhum `Read` de skill depois): `form-glpi`, `pipeline`,
  `security`. Nota 0,00: `review-vue`. O gargalo passou a ser a leitura das skills após a
  consulta ao router, não só o disparo; vale checar se `max_turns: 6` e as ferramentas permitidas
  no eval limitam a leitura (rodar com `--keep-temp` e inspecionar o `trace.jsonl`). O bug Flutter
  deixou a lista de falhas da medição anterior.
- **Diagnóstico dos casos parciais (2026-10-18):** rodados `router-pipeline`, `router-security`,
  `router-form-glpi` e `router-review-vue` com `--keep-temp` (1 execução cada, traces lidos como
  dados). Em todos o projeto do eval está vazio e o modelo agiu corretamente: nos três primeiros
  chamou o router, procurou arquivos com `Glob` e perguntou stack, caminho do código ou versão do
  GLPI em vez de ler skills (no GLPI, conforme o contrato de não assumir versão); no `review-vue`
  buscou `**/*.vue`, não achou componente nem código no prompt e pediu o código, sem chamar o
  router. Conclusão: a nota baixa vem do desenho dos casos, não do router, e o disparo real está
  subestimado nesses quatro. Próximo passo: tornar os prompts autossuficientes (colar um trecho de
  código no próprio prompt: componente Vue, módulo de login, etc.) ou usar fixtures por caso
  (formato de "scaffold scripts" do `claude plugin eval` ainda não verificado) e repetir a medição.
  Relatório local em
  `fullstack-development/evals/results/2026-10-18T20-28-39-210Z/report.html` (ignorado pelo git).
- **Ação:** reavaliar com o uso real do GATEN (taxa de disparo percebida). Se continuar baixa,
  testar (a) texto do hook em forma mais diretiva, avaliando o risco de ser tratado como prompt
  injection, e (b) o modelo híbrido.
- **Critério de pronto:** disparo ≥ 80% nos casos positivos de `evals/`, sem falso positivo nos
  negativos — ou decisão registrada de aceitar a taxa atual.

---

## Revisar o fluxo de permissões de leitura das skills em outros ambientes

- **Registrado em:** 2026-10-17
- **Dono:** sem dono
- **Contexto:** No modo de permissão padrão (testado com `claude -p --plugin-dir`), o `Read` de
  `SKILL.md` do plugin foi negado por estar fora do projeto. Foi adicionado o hook `PreToolUse`
  (`hooks/allow-skill-read.sh`) que aprova apenas leituras `.md` dentro de `skills/` do plugin; com
  ele as leituras passaram. Não foi testado com o plugin instalado pelo marketplace (caminho do
  cache) nem no macOS/Windows. O hook cobre só `Read`: comandos `Bash` (ex.: `ls` em `references/`)
  fora do projeto continuam pedindo permissão.
- **Ação:** validar com um colega do GATEN (plugin instalado via marketplace) e, se necessário,
  documentar no README uma regra `Read(...)` de permissão.
- **Critério de pronto:** leitura de skills sem prompt de permissão confirmada em instalação via
  marketplace em Linux e em macOS ou Windows (Git Bash).

---

## Gap: `frontend-dev` não referencia sub-skills GLPI

- **Registrado em:** 2026-10-17 (migrado do `CLAUDE.md` do plugin, onde estava em "Próximos Passos Sugeridos")
- **Dono:** sem dono
- **Contexto:** `agents/frontend-dev.md` não referencia nenhuma sub-skill GLPI; `form-templates` e `vue`
  das três árvores (`glpi-10`, `glpi-11`, `glpi-12`) não estão ligadas a agente algum. Gap pré-existente,
  anterior à criação das árvores. Na conversa principal e nos comandos essas skills já são alcançáveis
  pelo `fullstack-router`.
- **Ação:** decidir se o `frontend-dev` deve carregar `form-templates` e `vue` da árvore GLPI detectada.
- **Critério de pronto:** `frontend-dev` aponta (ou decisão registrada de não apontar) as sub-skills GLPI.

---

## Avaliar hooks de validação automática de specs antes de commits

- **Registrado em:** 2026-10-17 (migrado do `CLAUDE.md` do plugin)
- **Dono:** sem dono
- **Contexto:** Ideia antiga de usar hooks para validar specs (`.claude/specs/*.md`) antes de commits.
  A infraestrutura de hooks do plugin passou a existir com o router (`hooks/hooks.json`).
- **Ação:** definir o que seria validado e em qual evento.
- **Critério de pronto:** hook implementado ou ideia descartada com justificativa.

---

## Verificar se os hooks de pipeline alcançam chamadas feitas dentro de subagentes (RESOLVIDA em 2026-10-31: a guarda nega `Edit` dentro de subagente; ver seção Pipelines do `CLAUDE.md` do plugin)

- **Registrado em:** 2026-10-31
- **Dono:** sem dono
- **Contexto:** `hooks/pipeline-oracle-guard.sh` (`PreToolUse`) e `hooks/pipeline-fast-check.sh` (`PostToolUse`) valem na sessão principal. Não foi verificado se um `Write`/`Edit` feito por subagente (o modo autônomo do PTP pode delegar, conforme a tabela de delegação do `RUNBOOK.md`) dispara os hooks do plugin. Até verificar, tratar a guarda como inativa em subagentes; a varredura `scripts/check-assertions.sh` no fechamento de fase continua valendo.
- **Ação:** montar um pipeline de teste com teste existente, delegar a um subagente a remoção de uma assertiva e observar se a guarda nega.
- **Critério de pronto:** resultado registrado no `CLAUDE.md` (seção Pipelines) como fato verificado, ou a delegação marcada como vedada no `pipelines/ptp.md` se a guarda não alcançar subagentes.

---

## Pequenas melhorias de coerência dos pipelines PTP e Simple (achados de revisão) (RESOLVIDA em 2026-11-14: itens 1, 2 e 4 aplicados em `ptp.md` e `simple.md` (push/merge/bump no modelo do PTP); item 3 decidido por não acrescentar ponteiro no `fullstack-router`, pois a skill `pipeline-router` e os comandos já cobrem o acionamento)

- **Registrado em:** 2026-10-31
- **Dono:** sem dono
- **Contexto:** a revisão final dos pipelines (skill-reviewer, 2026-10-31) deixou quatro itens de baixa prioridade, avaliados e não aplicados: (1) o Simple liga a indicação de `PENDING.md`/`PENDING.local.md` ao usuário, mas o `ptp.md` apenas remete ao `CLAUDE.md` global; (2) o PTP aceita `push`/merge/bump na tabela de autorização do modo assistido e o Simple só por pedido explícito, diferença provavelmente não intencional; (3) o `fullstack-router` não tem ponteiro para os comandos de pipeline (os testes de 2026-10-31 mostram que os comandos já são acionados sem ele); (4) a descoberta do Simple conta só testes, e a escalada Simple → PTP não cita os campos que o PTP exige (`Teto de gasto`, `RUNBOOK.md`, `phases/`) nem o destino de `baseline/` e `Base:`.
- **Ação:** alinhar (1) e (2) nos dois textos; decidir se (3) vale uma linha no índice; completar (4) na seção de escalada do `simple.md`.
- **Critério de pronto:** os quatro itens decididos e, quando aplicados, descritos no `CHANGELOG.md` apenas se mudarem o comportamento percebido.
