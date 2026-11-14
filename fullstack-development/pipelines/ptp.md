# Pipeline PTP (Point-To-Point)

Conduz um projeto de um **ponto A** (estado atual) a um **ponto B** (estado desejado) em duas etapas: **Etapa 1 — Definição** (sempre assistida) e **Etapa 2 — Execução** (assistida ou autônoma), com o estado gravado em disco e revisões por fase ou agrupadas.

As regras gerais do `~/.claude/CLAUDE.md` continuam valendo. Este arquivo prevalece sobre fluxos genéricos (`/new-feature`, `/new-bugfix`) enquanto o pipeline estiver ativo. Justificativas das regras e lições incorporadas: `pipelines/ptp-rationale.md` (mesma pasta deste arquivo; não precisa ser lido para executar). Checklists das specs e da homologação: `ptp-checklists.md` (mesma pasta; lido nas seções 4.2, 4.4 e 6.6).

Vocabulário: **etapa** = Definição ou Execução; **fase** = unidade de execução (`phases/NN-*.md`).

## 1. Quando usar

- Usar: migrações, refatorações amplas, features grandes que levam várias sessões, trabalho repetitivo em dezenas de arquivos.
- Não usar: bug pontual ou feature que cabe em uma sessão (usar o fluxo normal).
- Demanda intermediária (feature ou ajuste de 1–2 sessões, sem migração, lotes nem refatoração ampla): usar o pipeline Simple (`simple.md`, na mesma pasta deste arquivo; comando `/fullstack-development:pipeline-simple`).

## 2. Visão geral

```
Etapa 1 — Definição (assistida)                    Etapa 2 — Execução
abertura → descoberta → PLAN → specs das fases  →  portão  →  fases (assistido | autônomo)  →  fechamento
        → revisão das specs → modo e autorizações   (usuário aprova)
```

- A Etapa 1 nunca é autônoma: toda decisão de objetivo, escopo, spec e autorização é do usuário.
- O **portão** (seção 4.7) separa as etapas. Sem portão aprovado, a Etapa 2 não começa.
- Depois do portão, mudanças nas specs só entram por **emenda** (seção 6.4).

## 3. Estrutura de arquivos (no projeto)

```
.pipelines/<slug>/
├── PLAN.md         arquivo principal: objetivo, fases, modo, autorizações, status, decisões, riscos
├── RUNBOOK.md      regras de execução, revisões, delegação, ponteiros externos, prompts
├── PROGRESS.md     retomada + registro + checklist (atualizado a cada passo)
├── PENDING.md      pendências do pipeline (P-001, P-002...)
├── REPORT.md       relatório final (escrito no fechamento)
├── phases/
│   └── NN-<nome>.md  uma especificação por fase, autocontida
├── notes/          fatos levantados, matrizes, diferenças entre A e B
├── tools/          scripts idempotentes de geração/verificação
└── baseline/       capturas de referência do ponto A

.pipelines/history/
└── AAAA-MM-DD-<slug>/   pipelines concluídos (seção 9)
```

`history` é nome reservado: não usar como slug.

Nomes de arquivos em inglês e sem acento.

### Conteúdo mínimo de cada arquivo

**`PLAN.md`**
- Cabeçalho: `Pipeline: PTP`, data de abertura, `Versionamento: versionado | local`, `Modo: assistido | autônomo`, `Teto de gasto:` (ou "sem gasto externo"), `Teto de delta:` (`<N linhas> | sem teto`; obrigatório, valor decidido no portão), `Git: repositório | degradado`, branch de trabalho, `Base: <hash>` (commit de partida, gravado no portão), `Portão: pendente | aprovado em AAAA-MM-DD`.
- Objetivo (A → B), referências (código, documentação, fonte da verdade em caso de divergência).
- **Tabela de autorização** (seção 4.6): `Autorizado | Limite`, com as linhas dedicadas `Enfraquecer oráculo` e `Corrigir oráculo` (seção 6.7).
- Fases em visão geral: *Objetivo, Escopo, Pronto quando, Revisão, Detalhamento* (aponta para `phases/`).
- **Tabela de status única** (fonte única; nada de status duplicado, nem em outro arquivo): `Fase | Estado | Data | Commits | Revisão | Gasto`. O **hash do commit é obrigatório** ao concluir a fase (nunca "ver git log"). Fase concluída sem alteração versionável registra `sem commit (motivo)` na coluna Commits, e o intervalo de revisão seguinte parte do último hash registrado.
- Decisões tomadas (data e quem decidiu), riscos e pontos a validar. Trocas de modo, com data.
- **Hierarquia:** em divergência, a spec da fase prevalece sobre o `PLAN.md`, e a divergência é corrigida no `PLAN.md` no mesmo passo.

**`RUNBOOK.md`**
- Regras de execução (seção 6), pontos de revisão (seção 7), tabela de delegação fase → subagente (se houver), emendas ao roteiro. É gerado na seção 4.6 e aprovado junto com o portão.
- **Ponteiro único** para arquivos externos ao pipeline (destino de pendências do projeto, `CLAUDE.md`, ADRs): os demais arquivos não os repetem.
- Os prompts de início/retomada (seção 8), com `<fase>` como variável.

**`PROGRESS.md`**
- Seção **Retomada**: fase em andamento, *próximo passo exato*, arquivos não commitados, pendências abertas, bloqueios, **testes de referência** (contagem inicial e atual, de testes **e de assertivas**), **cobertura provada** da matriz A × B (`provados / total`) e **gasto acumulado**, estes três em **uma linha cada**, sem duplicar em outro lugar.
- **Registro** (mais recente no topo): `Data | Fase | Feito | Resultado | Próximo passo`.
- **Checklist por fase**, copiado das tarefas da fase ao iniciá-la.
- Resultado da checagem de impacto de cada fase (seção 6.4).

**`PENDING.md` do pipeline** — entradas `P-NNN — título (RESOLVIDA em AAAA-MM-DD: como)` com *Registrada em, Contexto, Dono (ou "sem dono"), Pronto quando*. No fechamento, as abertas migram para o destino de pendências do projeto (issue tracker, `PENDING.md` ou `PENDING.local.md`, conforme o `CLAUDE.md` global). Nas demais seções, "`PENDING.md` do pipeline" é este arquivo e "destino de pendências do projeto" é o do projeto.

**`phases/NN-<nome>.md`** — *Objetivo; Por que agora; Pré-requisito; Escopo; Fora de escopo; Premissas verificadas; Requisitos não funcionais; Método (como provar que funcionou); Entregáveis (cada um com seus casos de falha); Critério de pronto; Revisão; Modo (só se exceção); Decisões; Emendas*. O *Critério de pronto* é uma lista de caixas de seleção, cada uma com linha `Prova:` executável (seção 6.7). Deve ser executável em sessão nova sem contexto da conversa.
- **`Premissas verificadas`:** tabela `Fato | Fonte | Data`. A fonte é `arquivo:linha` ou o comando rodado no ambiente real. Fato sobre sistema externo sem fonte não entra como premissa: vira risco registrado no `PLAN.md`. Fase sem premissa externa declara a linha `Nenhuma premissa externa — motivo: <texto>`. O `check-premises.sh` confere a presença e o preenchimento (seção 4.5); a qualidade da fonte é conferida no `review-spec`.
- **`Requisitos não funcionais`:** tabela fixa de `ptp-checklists.md` (seção 1), cada linha marcada `aplica` ou `não aplica (motivo)`.
- **Casos de falha:** cada entregável lista os seus (checklists por tipo em `ptp-checklists.md`, seção 2) e traz ao menos uma `Prova:` de caminho de falha.
- **`Revisão:`** `none | medium | high | xhigh`, com justificativa de uma linha pela complexidade e risco da fase (guia: seção 7).
- **`Modo:`** presente apenas quando a fase é exceção ao modo global (ex.: `Modo: assistido` para gasto real ou ação destrutiva em ambiente externo).

**`REPORT.md`** (no fechamento) — no topo, os itens **"exige decisão do usuário"** (seção 7); resumo executivo (o que foi feito e o que não, custo total); status por fase: remete à tabela de status do `PLAN.md`, sem copiá-la (aqui só o resumo e os desvios); **achados de revisão por fase**, classificados (`spec | coding introduzido | herdado | fora de escopo | imprevisível`), com uma linha de lição por fase (os itens "spec" alimentam `ptp-checklists.md`); decisões relevantes; **emendas feitas no modo autônomo**; achados de segurança e tratamento; resultado em ambiente real, com evidências, custo e "não exercitado" (inclusive o que a estação de trabalho não prova); pendências abertas (apontando para o destino de pendências do projeto); bloqueios; próximos passos **não executados** (bump, `README.md`, release).

### Formato de decisão (`D<n>`)

Usado na seção "Decisões" da fase (ou do `PLAN.md`, se valer para as demais):

```markdown
## D<n> — <título curto>
- Data: AAAA-MM-DD
- Origem: review-spec | implementação | code-review | security-review | security-reviewer | testes | emenda
- Descrição: <problema ou achado>
- Opções: <A, B, C, com prós e contras em uma linha cada>
- Decisão: <qual e por quê; quem decidiu>
- Arquivos afetados: <lista>
```

Segredos (tokens, senhas, client secrets) nunca entram nesses arquivos: ficam no `CLAUDE.local.md`.

## 4. Etapa 1 — Definição (sempre assistida)

Não altera código do projeto, pode levar várias sessões e termina no portão. Cada decisão é do usuário; dúvidas vão por `AskUserQuestion`.

### 4.1 Abertura

Antes de criar qualquer arquivo, perguntar (o que já estiver claro no pedido não se pergunta). As perguntas abertas (objetivo, slug) vão em texto; as fechadas (versionar, branch, ambiente) vão por `AskUserQuestion`, no menor número de rodadas possível (até 4 perguntas por chamada):

1. **Objetivo e ponto B**, com critério de aceite geral.
2. **Slug** do pipeline (ex.: `api-v3`), usado em `.pipelines/<slug>/`.
3. **Versionar os arquivos do pipeline no git? (sim/não)** Pergunta obrigatória; ver seção 5.
4. **Branch de trabalho** (única, para todo o pipeline) e a branch principal, em que nada é feito.
5. **Ambiente de teste** e como rodar a suíte (credenciais ficam no `CLAUDE.local.md`, nunca nos arquivos do pipeline).

**Pré-condição de git:** os pipelines pressupõem git (hash na tabela de status, intervalo `Base..HEAD`, `git status`/`git log` contra a *Retomada*, branch de trabalho). Sem repositório, o pipeline **não abre**, ou abre em modo degradado declarado no cabeçalho (`Git: degradado`): `sem commit` em todas as fases e sem revisão por intervalo. Verificar com `git rev-parse --is-inside-work-tree`; só se não houver repositório, perguntar ao usuário se abre em modo degradado (sem `Base:`, sem pergunta de versionar).

Modo e autorizações **não** se perguntam aqui: são definidos na seção 4.6, quando já se conhece o trabalho.

Logo após as respostas, gravar o estado em disco: criar `.pipelines/<slug>/PLAN.md` só com o cabeçalho (`Pipeline`, abertura, `Versionamento`, branch, `Portão: pendente`) e o `PROGRESS.md` com a Retomada da Etapa 1. Se `Versionamento: local`, aplicar a seção 5 já neste momento. Assim a resposta sobre versionar sobrevive a uma sessão interrompida e o `git status` da Etapa 1 não fica sujo.

### 4.2 Descoberta

Sem alterar código: ambiente e ferramentas de teste; levantamento do ponto A (fatos do código atual); levantamento do ponto B (fonte da verdade); **matriz de cobertura** A × B; baseline executável do ponto A (capturas em `baseline/`); **teste de caracterização** quando houver refatoração (seção 6.6); contagem de testes de referência; decisões abertas levadas ao usuário. Os fatos ficam em `notes/`. Além disso:

- **Auditoria do ponto A (refatoração e migração):** `/code-review` sobre o código atual e, havendo ambiente, um roteiro somente de leitura contra ele. Cada defeito encontrado vira registro `known_bug` em `notes/`, já alocado a uma fase na matriz A × B; o escopo das fases nasce sabendo deles.
- **Armadilhas do sistema real:** levantar, na documentação do próprio sistema externo, o que afeta todo o transporte (sanitização, paginação, semântica de operadores; lista em `ptp-checklists.md`, seção 4) e transformar em critério de prova das fases de transporte e em premissas verificadas.
- **Estação × ambiente real:** comparar runtime e versões da estação de trabalho com os do ambiente real; o que a estação não prova entra como "não exercitado" da estação e como prova obrigatória da fase de homologação.
- **Pré-voo do pipeline inteiro:** checar agora os pré-requisitos das fases que dependem de outros repositórios ou ambientes (artefatos que precisam existir, serviços acessíveis) e registrar o resultado no `PLAN.md`; pré-requisito ausente que já é visível aqui é decisão do usuário antes do portão, não surpresa da última fase.
- **Ferramentas de revisão:** conferir se `/code-review`, `/security-review` e o agente `security-reviewer` funcionam neste repositório (por exemplo, `/security-review` falha sem `origin/HEAD`; resolver com `git remote set-head` ou alvo explícito) e registrar o plano alternativo no RUNBOOK.

### 4.3 Especificação geral

Completar o `PLAN.md` (objetivo, fases em visão geral, riscos, decisões) e propor as fases, aplicando o "menor recorte primeiro" (seção 6.6). Pedir ao usuário que valide a divisão em fases antes de detalhá-las.

### 4.4 Especificações das fases

Uma `phases/NN-<nome>.md` por fase, autocontida, com os campos da seção 3, inclusive **`Revisão:`** (nível do `/code-review`, decidido agora pela complexidade da fase) e, quando for o caso, **`Modo:`**. Ler `ptp-checklists.md` antes de escrever: os requisitos não funcionais e os casos de falha de cada entregável saem de lá. Cada `Prova:` que leve mais de uns 60 s declara o tempo esperado (`limite: N s`, seção 6.7).

### 4.5 Revisão das specs

Revisar **todas** as specs de uma vez, antes da primeira fase: `/fullstack-development:review-spec` sobre cada `phases/NN-*.md`. Corrigir os gaps **na própria spec**; onde houver mais de um caminho, perguntar ao usuário. Registrar cada decisão como `D<n>` (origem `review-spec`). Conferir também que o campo `Revisão:` de cada fase está coerente com o risco dela. Duas conferências próprias do pipeline, além do checklist do `review-spec`:

- **Invariantes:** listar as restrições do tipo "requisições idênticas às do ponto A" ou "sem mudança de comportamento" e exigir, para cada uma, a via de exceção pré-declarada (`D<n>` com a condição em que a invariante cede). Sem a via, a invariante congela até os bugs do ponto A.
- **Premissas:** `check-premises.sh` sobre cada `phases/NN-*.md` (seção 6.7); o `review-spec` julga a qualidade da fonte de cada premissa.

### 4.6 Modo e autorizações

Só agora, com as specs revisadas, definir com o usuário:

- **Modo global:** `assistido` ou `autônomo` (seção 6), e as **exceções por fase** (`Modo:` na spec).
- **Tabela de autorização durável** (no `PLAN.md`): `Autorizado | Limite`. O que não estiver nela continua exigindo decisão do usuário (assistido) ou **bloqueio** (autônomo). Cobre: commits locais; escrita em ambientes externos; operação do ambiente de teste; **remoções de código nomeadas** (única forma de conciliar o autônomo com a regra global "nunca remover sem confirmação"; cada remoção usada é registrada como `D<n>` da fase). `push`, merge e bump de versão só entram na tabela para o modo assistido; no autônomo são sempre vedados (seção 6.3).
- **Teto de gasto** (ambiente real ou outro custo externo verificável), total e por fase. Tokens só entram se o usuário informar a medição (ex.: saída de `/cost`); sem medição, registrar "não medido".
- **Teto de delta** por fase ou lote (`<N linhas> | sem teto`), gravado no cabeçalho do `PLAN.md`; estourar divide a fase (`N.1`, `N.2`, sem renumerar, seção 6.4) em vez de crescer o diff. Medida no momento de commitar, sobre o trabalho da fase em curso (desde o último commit de fase): `git add -A -- . ':!.pipelines'` seguido de `git diff --cached --shortstat` (a contagem inclui arquivos novos); o valor vale para cada fase ou lote. Em modo `Git: degradado` o teto é `sem teto` e o delta é conferido por leitura.
- **Ações previsíveis fora da tabela:** o pré-voo de cada fase lista as ações que ela provavelmente exigirá e que a tabela não cobre (por exemplo, escrever em arquivo de configuração das VMs). Levá-las ao usuário agora, para entrarem na tabela antes do portão em vez de bloquearem a fase no autônomo.
- **Tabela de delegação** fase → subagente (opcional; `RUNBOOK.md`).
- **Gerar o `RUNBOOK.md`** (regras de execução, tabela de delegação, tabela de agrupamento de revisões `Revisão | Cobre | Nível | Foco`, prompts), para que o usuário o aprove junto com o portão. O RUNBOOK traz ainda: a tabela **"skills a carregar por tipo de fase"** com a regra "o alvo do projeto prevalece sobre a versão que a skill assume"; o plano alternativo das ferramentas de revisão (seção 4.2); e a convenção `<projeto>-review-probe` para qualquer recurso temporário que um revisor precise criar, removido ao fim e citado no relatório dele.

### 4.7 Portão

O usuário aprova o conjunto: `PLAN.md`, specs revisadas, `RUNBOOK.md`, modo, exceções, autorizações e **os comandos de `Prova:` de cada critério** (o portão aprova o oráculo, não só o plano). Antes, `check-proofs.sh` sobre o `PLAN.md` e cada `phases/NN-*.md` sem falha, e `check-premises.sh` sobre cada `phases/NN-*.md` sem falha. Registrar no `PLAN.md` `Portão: aprovado em AAAA-MM-DD`. Registrar também `Base: <hash>` (HEAD atual da branch de trabalho; é o "hash anterior" da primeira fase). Forma exata, em uma linha do cabeçalho que começa literalmente com `Portão:` (sem marcador de lista nem negrito), com dois-pontos logo após `Portão` (ex.: `Portão: aprovado em 2026-10-31`); a variante legada `Portão aprovado em:` é apenas tolerada pelos scripts de verificação; usar sempre a forma exata. Atualizar o `PROGRESS.md` para a Etapa 2 (Retomada com a primeira fase).

## 5. Versionamento dos arquivos do pipeline

A pergunta da abertura decide, uma única vez, e a resposta é gravada no cabeçalho do `PLAN.md`. Não reabrir o assunto nas fases seguintes nem na revisão final.

- **Versionado:** `.pipelines/<slug>/` é commitada junto com cada fase. O `CLAUDE.md` do projeto pode apontar para a pasta `.pipelines/` (e não para o `PLAN.md`, cujo caminho muda ao arquivar).
- **Local (fora do git):**
  - Acrescentar `.pipelines/` ao **`.git/info/exclude`** (local, não vai para o remoto). **Nunca** usar o `.gitignore`: ele é versionado, expõe nomes internos e foi o que levou a revisões a questionar a decisão.
  - Pipeline em subpasta de projeto sem repositório próprio: usar a raiz do repositório que o contém.
  - O ponteiro para `.pipelines/` vai no **`CLAUDE.local.md`**, não no `CLAUDE.md`.
  - Commits só do código do módulo, `CHANGELOG.md` e `README.md`; fases sem alteração de código não geram commit (registrar `sem commit (motivo)`, seção 3).
  - Em revisões (`/code-review`, `/release-review`), informar que `.pipelines/` é local por decisão do usuário; não propor commitá-la nem "corrigir o ignore".
  - O sufixo `.local.md` fica restrito a `CLAUDE.local.md` e `PENDING.local.md`.

## 6. Etapa 2 — Execução

### 6.1 Comum aos dois modos

1. **Leitura inicial obrigatória:** `CLAUDE.md`, `CLAUDE.local.md`, `PLAN.md`, `RUNBOOK.md`, `PROGRESS.md` e o arquivo da fase. Carregar as skills indicadas na tabela "skills por tipo de fase" do RUNBOOK (a lista injetada no início da sessão não basta) e registrar no `PROGRESS.md` quais foram lidas.
2. **Conferir o estado real** (`git status`, `git log`) com a seção Retomada; se divergirem, perguntar (assistido) ou bloquear (autônomo). Confirmar que as fases anteriores cumpriram o *Pronto quando*.
3. **Pré-condição do ambiente:** se a fase usa ambiente real (VM, banco, serviço externo), checar que está acessível **antes** de começar; inacessível é bloqueio, não motivo para pular de fase. **Pré-voo da fase:** antes de escrever código, conferir contra o fonte ou o ambiente real os fatos que a fase vai usar (ids, nomes, formatos, comportamentos) e anexá-los à tabela de premissas da spec; fato que não se confirma volta à spec como emenda ou `D<n>`. Listar também as ações que a fase provavelmente exigirá e que a tabela de autorização não cobre (no autônomo, bloqueio imediato se ainda não estiverem na tabela).
4. **Escopo fechado:** executar só o escopo da fase; sobras vão para o `PENDING.md` do pipeline.
5. **Autorização:** tudo o que a tabela do `PLAN.md` não cobre (escrita em ambiente externo, commits, push, merge, publicação, bump de versão, remoção de código) exige pedido explícito ao usuário (no autônomo: bloqueio, seção 6.3).
6. **Progresso em disco durante a fase:** após cada passo relevante (tarefa concluída, grupo de arquivos, teste, decisão), atualizar *Retomada* e acrescentar uma linha ao registro **antes** do passo seguinte.
7. **Contexto ou tokens acabando:** parar em ponto consistente (sem arquivo pela metade), atualizar *Retomada* com o próximo passo exato e avisar o usuário. Trabalho útil não commitado: propor (assistido) ou fazer (se autorizado) o commit `wip: <fase> - <o quê>`.
8. **Branch única:** todo o trabalho na branch de trabalho definida na abertura; nada na principal; sem branch por fase. Se o remoto divergir, perguntar antes de `pull`/rebase.
9. **Commits:** um por fase/lote (mais os de correção de revisão), após os testes, no padrão do histórico (`<projeto>: fase N - <tema>`). Registrar o hash na tabela de status.
10. **Fechamento da fase:** testes verdes → `check-assertions.sh` e `check-proofs.sh --run <phases/NN-*.md da fase>` sem falha e análise estática do projeto (seção 6.7) → commit → revisão no nível da spec (seção 7) sobre `<hash anterior>..HEAD` → corrigir achados válidos, repetir testes e fazer commit de correção → **checagem de impacto** (6.4) → reavaliar a matriz A × B, atualizar tabela de status (com hash e gasto) e *Retomada* (contagem de assertivas e `provados / total`) → resumir ao usuário (feito, sobras, decisões que dependem dele). Nos agrupamentos do modo assistido (seção 7), a revisão acontece só no fim do grupo.

### 6.2 Modo assistido

- **Uma fase por sessão** (um lote por sessão nos lotes); o estado fica em arquivos e commits.
- **Dúvidas na hora** (`AskUserQuestion`), sem decidir sozinho nem adiar para o fim, quando houver: comportamento ambíguo da fonte da verdade, escolha que altere compatibilidade, divergência entre spec e realidade, algo que a spec não cobre, ação com efeito fora do repositório. Decisões vão para a seção "Decisões" da fase (ou do `PLAN.md`).
- Commit, push, merge e bump só com autorização explícita (ou cobertos pela tabela).
- Revisão **agrupada** conforme a seção 7.

### 6.3 Modo autônomo

Autoriza só o que a tabela do `PLAN.md` lista. Pode percorrer várias fases na mesma sessão.

- **Sem `AskUserQuestion`.** Diante de dúvida, decidir pela opção mais recomendada e registrar como `D<n>`.
- **Fase com `Modo: assistido`** na spec: parar antes dela e chamar o usuário.
- **Nunca:** `git push`, merge, bump de versão, `--force`, `git reset --hard`, `--no-verify`, ação fora da tabela, pendência dentro do `CLAUDE.md` (vai para o `PENDING.md` do pipeline).
- **Suíte** antes e depois de cada fase; vermelha após 3 tentativas é bloqueio.
- **Delegação** só conforme a tabela do `RUNBOOK.md`, para trabalho volumoso e bem delimitado pela spec. O prompt do agente inclui: a spec, as decisões relevantes, as regras invioláveis do `CLAUDE.md` e a instrução **"não commitar"**. Depois, a sessão principal **confere**: lê o diff, roda a suíte e executa as verificações do *Pronto quando*. Divergência volta ao agente ou é corrigida direto. Decisões de arquitetura e a integração entre partes ficam na sessão principal.
- **Gasto:** somar o custo verificável (seção 4.6) a cada fase, registrar na tabela de status e em *Retomada*; sem medição, registrar "não medido". Estourar o teto é bloqueio.
- **Limite de uso de subagente (HTTP 429)** não é bloqueio: registrar o ponto na *Retomada* e continuar o mesmo agente com `SendMessage` quando o limite liberar, sem recomeçar a tarefa.
- **Escopo do `release-review`** (que normalmente pede confirmação): vem do RUNBOOK (`Base..HEAD`) e é só registrado; nada de `AskUserQuestion`.
- **Exige decisão do usuário:** achado (de segurança, em geral) cuja correção completa muda o procedimento de operação ou não é verificável localmente não é corrigível no autônomo, e também não é descartado. Aplicar a mitigação possível, registrar `D<n>` com a mitigação aplicada e a opção recomendada e listá-lo no topo do `REPORT.md` e no resumo final. Não é bloqueio.
- **Emendas restritas** (6.4): livres, com registro, apenas em *Método* e *Entregáveis*. Vale, por exemplo, para uma prova lenta: o estágio lento grava o estado real e a prova lê o estado, sem mudar o *Pronto quando*. Emenda que altere *Escopo* ou *Pronto quando* de **qualquer** fase, passada ou futura, é **bloqueio**. O usuário revisa as emendas no `REPORT.md`.
- **Barra de verificação mais alta:** o nível de `Revisão:` sobe um degrau em relação ao da spec (`none` → `medium` → `high` → `xhigh`; `xhigh` permanece); `Prova:` **não manual** em todos os critérios (prova manual no autônomo é bloqueio; fase de homologação com prova manual deve ter `Modo: assistido`) e análise estática do projeto no fechamento são obrigatórias; projeto sem lint registra o fato em "não exercitado" e não bloqueia. No assistido são recomendadas.
- **Negação da guarda do oráculo** é bloqueio imediato, sem tentativas e sem autoconcessão (seção 6.7).
- **Protocolo de bloqueio:** suíte vermelha, achado crítico sem correção possível, ambiente inacessível, estouro de teto, ordem impossível de cumprir ou ação fora da tabela. Tentar até **3 vezes**, registrando cada tentativa (ação fora da tabela não tem tentativas: é bloqueio imediato). Persistindo: registrar o bloqueio em *Retomada* e no `REPORT.md`, commitar o que está íntegro se a tabela autorizar commits (senão, listar os arquivos pendentes na *Retomada*), deixar a árvore limpa na branch de trabalho quando possível e **encerrar** sem avançar de fase.
- **Troca de modo:** só entre fases, a pedido do usuário; registrar a data no `PLAN.md`.

### 6.4 Checagem de impacto e emendas

Passo obrigatório do fechamento de **toda** fase. Listar as decisões e desvios da fase N que afetam fases futuras e aplicar **emendas datadas** na seção `Emendas` das specs afetadas:

`AAAA-MM-DD — origem D<n> da fase N — o que mudou`

- A fase afetada só roda `review-spec` de novo se a emenda mudar o *Escopo* ou o *Pronto quando*; caso contrário, segue direto.
- Uma emenda pode alterar o campo `Revisão:` da fase.
- A checagem cobre também fases **já fechadas**: decisão ou desvio que invalide o *Pronto quando* de uma fase anterior reabre aquela fase (linha `N.1` na tabela de status, sem renumerar) e é registrado como `D<n>`. No modo autônomo, reabrir fase fechada é bloqueio.
- A checagem procura também decisões `D<n>` anteriores que a decisão atual contradiz (reversão de escolha de outra fase): registrar a reversão nas duas specs, a da fase que decidiu e a da que reverteu.
- Sem impacto: registrar "sem impacto em fases futuras ou fechadas" no `PROGRESS.md`.
- Fase inserida depois: não renumerar (renumerar quebra as referências cruzadas). Usar `7.1`, `7.2` e registrar no `RUNBOOK.md` uma emenda datada com o motivo.

### 6.5 Retomada

Nova sessão: usar o prompt da seção 8. O estado vem dos arquivos, não da conversa.

### 6.6 Tipos de fase

- **Menor recorte primeiro:** a primeira fase é o menor recorte que valide a arquitetura (vale já na divisão em fases da seção 4.3).
- **Lotes:** trabalho repetitivo é dividido em lotes (um por sessão no assistido). O **lote 1 é o molde**: é revisado antes de os demais o copiarem.
- **Refatoração:** sempre precedida de **teste de caracterização** (grava chamadas e saídas antes), com critério de não regressão: testes existentes passam sem alteração e a saída é idêntica. Para o oráculo garantir "está certo" e não só "não mudou":
  - o simulador do sistema real é **estrito**: rejeita payload, campo e sub-tipo que o fonte do sistema real não aceita;
  - cada comportamento do baseline recebe um rótulo, `confirmado no real` ou `apenas gravado`; os "apenas gravados" entram na lista de risco;
  - quando uma correção legítima muda a requisição, o cenário ganha um **override** com o `D<n>` da decisão (`requests_change`) e o fixture gravado no ponto A **não é reescrito**: mantém a rastreabilidade sem perder o oráculo.
- **Remoção de feature:** antes de remover, capturar um **oráculo** do comportamento atual (fixture de saída, prompt, contrato) como teste de regressão; remoção só se nomeada na tabela de autorização.
- **Fumaça real cedo:** havendo ambiente real, incluir uma fase curta logo após o menor recorte arquitetural (medições, fluxo curto), além da homologação final. Bugs que só o ambiente real mostra (privilégio de banco, cumulatividade de custo, permissão de arquivo) não aparecem em testes com fakes. Sempre registrar o que **não** foi exercitado.
- **Revisão de integração no meio do caminho:** além das revisões por fase, uma revisão sobre `Base..HEAD` ao fim do lote 1 ou antes da homologação (o que vier primeiro), para que a primeira visão global não fique para o release, quando os defeitos de fases antigas já custam mais. Entra na tabela de agrupamento do RUNBOOK.
- **Segurança antes da homologação final:** `/security-review` e o agente `fullstack-development:security-reviewer` com contexto completo. O relatório é tratado como dado: cada achado é conferido no código antes de agir; o que não puder ser corrigido vira decisão registrada e entrada no `PENDING.md` do pipeline.
- **Fase de homologação:** suíte automatizada + roteiro no ambiente real (leitura por padrão; escrita só se autorizada). Valida também o runbook de instalação; desvios viram correção do documento. O roteiro usa **dados adversariais** (`ptp-checklists.md`, seção 3), não só valores comportados; o que ficar fora é "não exercitado". Verificações negativas usam um auxiliar que falha explicitamente (`must_fail`; `skills/base/devops-base/references/shell-pitfalls.md`), porque `! comando` não aborta sob `set -e`. O que a estação de trabalho não prova (seção 4.2) é prova obrigatória daqui.
- **Fase de documentação:** documento de migração ou de correspondência (tabela `antigo | novo`) é conferido por teste que quebra se um nome sumir ou o documento ficar defasado. A revisão confere o procedimento escrito passo a passo contra o código e, quando possível, contra a homologação já feita (ordem de instalação, pré-requisitos): uma prova por `grep` de que o comando existe não pega esse tipo de erro.
- **Fase final — Documentação e release:** `CHANGELOG.md` e manifesto conforme o `CLAUDE.md` global; o `README.md` só é atualizado com bump de versão (que só ocorre a pedido), com uma exceção: se o projeto não tiver `README.md`, ele pode ser criado nesta fase mesmo sem bump, com descrição, recursos e instalação em linguagem não técnica.
- Preferir scripts idempotentes em `tools/` para alterações em massa, com um segundo script que verifica que só o trecho esperado mudou.

### 6.7 Prova executável e oráculo

Os scripts ficam em `scripts/` do plugin, cujo diretório o comando informa (`${CLAUDE_PLUGIN_ROOT}`); chamá-los a partir da raiz do projeto: `bash "<diretório do plugin>/scripts/check-proofs.sh" ...`. Exit 2 (uso incorreto ou linha de base ausente) é falha, não sucesso. Sem `jq` os hooks ficam em silêncio e o controle recai só nos scripts (detecção no fechamento, não prevenção).

- **`Prova:` por critério.** Cada critério de aceite é uma caixa de seleção seguida da prova:

  ```markdown
  - [ ] <critério em uma linha>
        Prova: `<comando>` → <exit 0 | saída esperada>
  ```

  O valor esperado de uma prova ou teste vem de **fonte independente do código** (literal, ou conferido contra o fonte do sistema real); calculá-lo com as mesmas constantes que o código usa faz o teste passar mesmo com a constante errada, e a contagem de assertivas não mede isso.

  Critério sem `Prova:` não é critério: vira risco registrado ou pendência. `Prova: manual — <roteiro>` só na fase de homologação, e o item entra obrigatoriamente na lista do que **não** foi exercitado. A spec da fase de homologação declara `Tipo: homologação` e traz a seção "Não exercitado" já no portão, com cada item manual previsto; a lista é atualizada no fechamento.

  **Tempo:** o limite padrão de uma prova é 120 s. Prova mais lenta declara o seu depois do comando, na mesma linha, após o comando (ex.: `→ exit 0, limite: 300 s`; teto de 1800 s). Sem a declaração, a prova lenta só estoura no fechamento da fase. Para provas de integração ou de homologação muito longas, usar o padrão "estágio lento grava o estado real e a prova lê o estado".

  Nos arquivos verificados, caixa de seleção é reservada a critério de aceite (demais listas usam marcadores simples). A linha `Prova:` vem logo abaixo do critério, indentada, sem linha em branco entre eles, com um único comando entre crases (sem crases dentro) e uma única menção a `exit N`. A linha `Tipo: homologação` começa literalmente com `Tipo:` (sem marcador de lista nem negrito) e, na seção "Não exercitado", o texto de cada critério manual é repetido (ao menos os 40 primeiros caracteres).
- **Comandos aprovados no portão.** `check-proofs.sh <arquivo>` roda no portão (todo critério tem prova) e `check-proofs.sh --run <arquivo>` no fechamento da fase (executa os comandos; sucesso é exit 0 ou o `exit N` indicado após o comando; o script não compara saída: escrever a prova de modo que o próprio comando falhe, com `grep -q`, `test` ou `diff`). Prova que não roda bloqueia a fase.
- **Linha de base de assertivas.** No início de **toda** fase (sobrescreve o snapshot anterior): `check-assertions.sh --snapshot .pipelines/<slug>` grava `baseline/assertions.txt`. No fechamento: `check-assertions.sh .pipelines/<slug>` falha se algum arquivo de teste perdeu assertivas, ganhou *skips* ou sumiu sem autorização. Suíte verde não basta: a contagem de assertivas não pode cair.
- **Guarda e verificação rápida (hooks).** Com pipeline ativo, a guarda nega `Write`/`Edit`/`MultiEdit` que enfraquece teste **existente** (menos assertivas ou mais *skips*), e a verificação rápida avisa sobre erro de sintaxe ou formato e queda de assertivas. Cobrem só o caminho honesto: `Bash` (`sed -i`, redirecionamento, `git checkout`) não é coberto, e por isso a varredura de fechamento existe.
- **Autorização para enfraquecer o oráculo.** Linha dedicada da tabela de autorização, com globs entre crases separados por vírgula antes de ` — motivo:`:

  ```markdown
  | Enfraquecer oráculo | `tests/legacy/**`, `tests/FooTest.php` — motivo: suíte legada reescrita na fase 3 |
  ```

  A linha começa com `|`, o motivo não leva crases e colunas extras antes dos globs são toleradas. Sem a linha, ou sem globs entre crases, nenhum caminho é autorizado. Pode começar vazia. Alterar depois do portão exige emenda datada e `D<n>`.
- **Autorização para corrigir o oráculo.** Linha distinta, `Corrigir oráculo`, para alterar a **requisição ou o valor esperado** de um teste quando a correção é legítima (o ponto A estava errado): exige `D<n>` e conferência no fonte do sistema real ou no ambiente real. Não reduz assertivas nem prova (isso é `Enfraquecer oráculo`) e não é lida pela guarda: o controle é a revisão e o `D<n>`. Na refatoração, preferir o override `requests_change` (seção 6.6) a reescrever o fixture.
- **Premissas.** `check-premises.sh <phases/NN-*.md>` roda no portão (seção 4.7) e confere a seção `Premissas verificadas` de cada spec; exit 2 é falha.
- **Ao ser negado:** *assistido* — apresentar o diff pretendido e a contagem (de → para) e perguntar; autorizado, o agente acrescenta o glob à linha do `PLAN.md` (com a data), registra `D<n>` e repete a operação; a guarda lê o `PLAN.md` a cada chamada. *Autônomo* — bloqueio imediato, sem tentativas, registrado na *Retomada* e no `REPORT.md`; não há autoconcessão.
- **Análise estática** (lint do projeto) no fechamento de toda fase que altere código.
- **Estado efêmero:** `baseline/fast-check.state` pertence ao hook de verificação rápida; não commitar nem arquivar.

## 7. Revisões

O nível do `/code-review` de cada fase é o campo `Revisão:` da spec, decidido na Etapa 1. O `/code-review` não aceita um intervalo `hash..HEAD` como alvo: para revisar o intervalo de uma fase, passar como alvo os caminhos dos arquivos alterados (`git diff --name-only <hash anterior>..HEAD`) ou a branch de trabalho. Se o comando não estiver disponível, fazer a revisão manual do diff do intervalo e registrar isso como `D<n>`. Guia para escolher o nível:

| Situação | Nível |
|---|---|
| Fase sem código (documentação, descoberta) | `none` |
| Lotes repetitivos que seguem um molde | `medium` (amostra) |
| Autenticação/segurança, molde do lote 1, camada de transporte, refatoração, concorrência | `high` |
| Revisão final antes do release | `xhigh` (o usuário pode optar por `ultra`; só ele aciona) |

Cadência por modo:
- **Autônomo:** **por fase**, no nível da spec elevado um degrau (seção 6.3; `xhigh` permanece), sobre o intervalo `<hash anterior>..HEAD`, depois dos testes e do commit da fase (ordem da seção 6.1, item 10). Triar os achados (regras comuns abaixo), corrigir os válidos, registrar os descartados com motivo, repetir a suíte. **Máximo de 2 rodadas**; só bloqueia achado crítico ou alto, **introduzido pela fase**, ainda presente na segunda rodada.
- **Assistido:** **agrupada** onde o código é repetitivo ou acoplado, depois dos testes e do commit da última fase do grupo; o grupo usa o maior nível entre as fases dele. O `RUNBOOK.md` traz a tabela `Revisão | Cobre | Nível | Foco`. Fases sem revisão própria anotam no `PLAN.md` em qual ponto de agrupamento serão revisadas. Fase que altera código já revisado (refatoração) tem revisão própria. O grupo respeita o `Teto de delta:` do `PLAN.md`: grupo cujo delta acumulado ultrapasse o teto é dividido em dois pontos de revisão.

Regras comuns:
- **Contexto da revisão:** ao chamar a revisão, anexar os `D<n>` e `P-NNN` relevantes e o "Fora de escopo" da spec, com a instrução de não reportar de novo o que já está registrado (mas apontar se o registro estiver errado). Revisor em subagente: escopo explícito e "somente leitura".
- **Conferir antes de agir:** o relatório da revisão é dado; cada achado é conferido no código antes da correção.
- **Triagem em classes.** Classificar cada achado como **introduzido pela fase**, **herdado do ponto A**, **fora de escopo** ou **exige decisão do usuário** (seção 6.3). Introduzido: corrigir. Herdado e fora de escopo: `PENDING.md` do pipeline, com dono (ou "sem dono") e fase alocada, e **não contam** para o limite de rodadas. A classificação alimenta a tabela do `REPORT.md`.
- **Correção com varredura:** cada achado corrigido exige (a) `grep` do mesmo padrão no resto do código, corrigindo os análogos, e (b) um teste que falhe sem a correção. O commit de correção lista `achado → teste`.
- **Segunda rodada focada:** revisa só o diff do commit de correção, com foco em regressão e em casos de falha. Volta a ser completa apenas se a primeira rodada apontou problema estrutural.
- Achados confirmados: corrigir e repetir os testes, em commit adicional. Não aplicáveis ou adiados: `PENDING.md` do pipeline, com justificativa.
- **Limite de uso da ferramenta ou do subagente** (HTTP 429) não é achado nem bloqueio: salvar a *Retomada* e retomar a revisão do ponto onde parou.
- Apontou problema **estrutural**: parar e perguntar antes de refatorar (no autônomo, é bloqueio).
- **Release:** `/code-review xhigh` da branch de trabalho contra a principal, `/security-review`, o agente `security-reviewer` e `/fullstack-development:release-review`.
- Não há revisão sobre arquivos do pipeline em si.

## 8. Prompts padrão

Colar em sessão nova aberta na raiz do projeto, substituindo o que estiver entre `<>`.

**Etapa 1 — abertura:** `/fullstack-development:pipeline-ptp <objetivo>` (a primeira ação é ler este arquivo e conduzir a seção 4). **Etapa 1 — continuação:** `/fullstack-development:pipeline-ptp <slug>`.

**Etapa 2 — modo assistido:**

```
Use /fullstack-development:pipeline-ptp, slug <slug>, fase <N | retomar de onde parou>.
Leia CLAUDE.md, CLAUDE.local.md e, em .pipelines/<slug>/, PLAN.md,
RUNBOOK.md, PROGRESS.md e o arquivo da fase. Confira git status e git log contra a seção Retomada
e me pergunte se divergirem. Execute somente o escopo da fase na branch de trabalho, atualize
PROGRESS.md a cada passo, pergunte qualquer dúvida pertinente a qualquer momento e, ao fechar,
siga o ponto de revisão do RUNBOOK e faça a checagem de impacto. Não faça commit, push nem merge
fora do que a tabela de autorização do PLAN.md cobre; o restante só quando eu pedir.
```

**Etapa 2 — modo autônomo:**

```
Use /fullstack-development:pipeline-ptp, slug <slug>, em modo autônomo, a partir da Retomada.
Leia CLAUDE.md, CLAUDE.local.md e, em .pipelines/<slug>/, PLAN.md,
RUNBOOK.md, PROGRESS.md e os arquivos das fases. Confira git status e git log contra a Retomada.
Faça somente o que a tabela de autorização do PLAN.md permite, sem AskUserQuestion: decida pela
opção mais recomendada e registre como D<n>. Siga o ciclo e o protocolo de bloqueio da seção 6.3.
```

## 9. Fechamento e arquivamento

1. Todas as fases com *Pronto quando* cumprido e revisão final feita.
2. `CHANGELOG.md`/`README.md` atualizados conforme o `CLAUDE.md` global (README só com bump, ou criado se não existir, seção 6.6).
3. Pendências abertas migradas para o destino de pendências do projeto (issue tracker, `PENDING.md` ou `PENDING.local.md`, conforme o `CLAUDE.md` global; `PENDING.local.md` quando o usuário indicar, o que convém sugerir se `Versionamento: local`). O `PENDING.md` do pipeline não pode ficar com itens em aberto ao ser arquivado. Havendo pendência já na revisão final, o destino de pendências do projeto pode ser criado ali, para o registro não se perder se o pipeline for interrompido.
4. **`REPORT.md` escrito** (seção 3) e conferido: sem status duplicado entre arquivos, hashes presentes na tabela do `PLAN.md`.
5. `PLAN.md` com estado final (trocar a linha do cabeçalho para `Portão: concluído em AAAA-MM-DD`, o que desliga a guarda e a verificação rápida do pipeline) e `PROGRESS.md` com "concluído" e a data.
6. **Arquivar** (somente após o usuário confirmar a conclusão):
   - Destino: `.pipelines/history/<AAAA-MM-DD>-<slug>/`, com a data de conclusão. Se o destino já existir, perguntar antes de qualquer ação.
   - Mover a pasta inteira `.pipelines/<slug>/` (PLAN, RUNBOOK, PROGRESS, PENDING, REPORT, `phases/`, `notes/`); nada é apagado sem confirmação, e a única alteração de conteúdo é a linha `Arquivado em` no `PLAN.md`.
   - `tools/` e `baseline/`: perguntar ao usuário se ficam como estão, se são compactados em `.tar.gz` ou se são descartados (descartar só com confirmação explícita).
   - Git, conforme o versionamento do cabeçalho do `PLAN.md`: versionado → `git mv` e propor o commit `chore: arquiva pipeline <slug>` (sem commitar sem autorização); local → `mv` simples, já coberto pelo `.git/info/exclude` de `.pipelines/`.
   - Atualizar o ponteiro no `CLAUDE.md`/`CLAUDE.local.md` para o novo caminho (ou removê-lo, se o usuário preferir), sem deixar link quebrado.
   - Inserir no topo do `PLAN.md` arquivado a linha `Arquivado em AAAA-MM-DD`.
7. Um pipeline arquivado é somente consulta. Para continuar o trabalho, abrir um pipeline novo (novo slug) citando o arquivado como referência.
8. Merge na branch principal e tag somente a pedido do usuário.
