# Pipeline Simple

Conduz uma demanda simples (feature média, ajuste que atravessa algumas camadas) em duas etapas: **Etapa 1 — Planejamento** (sempre assistida) e **Etapa 2 — Execução** (assistida ou autônoma), em até quatro fases fixas de ciclo de vida, com estado em disco. É a versão compacta do PTP: mantém o portão, o registro em disco e as revisões; elimina specs por fase, RUNBOOK, emendas e delegação. Este arquivo é autocontido, salvo a escalada para o PTP (seção 1).

As regras gerais do `~/.claude/CLAUDE.md` continuam valendo. Este arquivo prevalece sobre fluxos genéricos (`/new-feature`, `/new-bugfix`) enquanto o pipeline estiver ativo.

## 1. Quando usar

- Usar: feature ou ajuste que cabe em 1–2 sessões, com uma única linha de implementação.
- Não usar (propor o PTP): migração, refatoração ampla, trabalho em lotes, mais de uma fase de implementação, mais de 2 sessões previstas.
- Escalada: se durante a execução o trabalho passar desses limites, parar, registrar `D<n>` (origem `escalada`) e propor ao usuário migrar para o PTP. Com a aprovação: trocar o cabeçalho do `PLAN.md` para `Pipeline: PTP` e `Portão: pendente`, e seguir pela Etapa 1 do PTP a partir da seção 4.3 (`ptp.md`, na mesma pasta deste arquivo), convertendo a spec única em `phases/` e criando o `PENDING.md` do pipeline e o `RUNBOOK.md`. Completar também os campos que o PTP exige no cabeçalho do `PLAN.md` e que o Simple não tem: `Teto de gasto:` (ou "sem gasto externo") e `Teto de delta:` (já existente, mantido); manter o `Base:` já gravado (o ponto de partida real, anterior ao trabalho feito) e a pasta `baseline/` com o snapshot de assertivas; as fases do Simple já concluídas entram na tabela de status do PTP com seus hashes. Pendências que estavam no destino de pendências do projeto continuam lá até o fechamento.

## 2. Estrutura de arquivos

```
.pipelines/<slug>/
├── PLAN.md       objetivo, spec, modo, autorizações, status, decisões, riscos, relatório
├── PROGRESS.md   retomada + registro + checklist da fase
├── baseline/     linha de base de assertivas dos testes (`assertions.txt`), gravada no início da F1
└── notes/        opcional, só se houver fatos que não cabem no PLAN.md

.pipelines/history/<AAAA-MM-DD>-<slug>/   pipelines concluídos (seção 7)
```

`history` é nome reservado. Pendências não têm arquivo próprio: vão direto ao destino definido no `CLAUDE.md` global (issue tracker, se em uso; senão `PENDING.md`, ou `PENDING.local.md` quando o usuário indicar, o que convém sugerir se `Versionamento: local`), chamado aqui de "destino de pendências do projeto". Segredos nunca entram nesses arquivos (ficam no `CLAUDE.local.md`).

**`PLAN.md`**
- Cabeçalho: `Pipeline: Simple`, data de abertura, `Versionamento: versionado | local`, `Modo: assistido | autônomo`, branch de trabalho, comando de testes, `Teto de delta: <N linhas> | sem teto` (obrigatório, valor decidido no portão), `Git: repositório | degradado`, `Base: <hash>` (commit de partida, gravado no portão), `Portão: pendente | aprovado em AAAA-MM-DD`.
- Objetivo e critérios de aceite, cada um com `Prova:` executável (seção 5.5); descoberta resumida (código afetado, testes de referência).
- Spec: escopo, fora de escopo, arquivos afetados, plano de testes, riscos, `Revisão:` (`medium | high | xhigh`, com justificativa de uma linha), `F3 Segurança: sim | não` (com justificativa).
- Tabela de autorização `Autorizado | Limite` (seção 3, item 6), com a linha dedicada `Enfraquecer oráculo` (seção 5.5).
- **Tabela de status única:** `Fase | Estado | Data | Commits | Revisão`. Hash do commit obrigatório ao concluir a fase; fase concluída sem alteração versionável registra `sem commit (motivo)`.
- Decisões `D<n>`, riscos e seção **Relatório** (preenchida no fechamento, seção 7).
- Em divergência entre arquivos, o `PLAN.md` prevalece e é corrigido no mesmo passo.

**`PROGRESS.md`**
- **Retomada:** fase em andamento, *próximo passo exato*, arquivos não commitados, bloqueios, testes de referência (inicial e atual, de testes **e de assertivas**, uma linha).
- **Registro** (mais recente no topo): `Data | Fase | Feito | Resultado | Próximo passo`.
- **Checklist** da fase, copiado do plano de testes e do escopo ao iniciá-la.

**Formato de decisão (`D<n>`)**, no `PLAN.md`:

```markdown
## D<n> — <título curto>
- Data: AAAA-MM-DD
- Origem: review-spec | implementação | code-review | security-review | testes | escalada
- Descrição / Opções / Decisão (qual, por quê, quem decidiu) / Arquivos afetados
```

## 3. Etapa 1 — Planejamento (sempre assistida)

Não altera código, e dúvidas vão por `AskUserQuestion`. Termina no portão.

1. **Abertura** (sem perguntar o que o pedido já esclarece): objetivo e critérios de aceite; slug; **versionar os arquivos do pipeline no git? (obrigatória)**; branch de trabalho (a principal não é usada); **pré-condição de git**: sem repositório o pipeline não abre, ou abre em modo degradado declarado (`Git: degradado`: sem `Base:`, sem pergunta de versionar, `sem commit` em todas as fases e F2 dispensada, pois depende de `Base..HEAD`; verificar com `git rev-parse --is-inside-work-tree`); como rodar os testes; existe ambiente de homologação? Perguntas abertas (objetivo, slug) em texto; as fechadas por `AskUserQuestion`, até 4 por chamada e no menor número de rodadas possível. Logo após as respostas, criar `.pipelines/<slug>/PLAN.md` só com o cabeçalho (`Pipeline: Simple`, abertura, `Versionamento`, branch, `Portão: pendente`) e o `PROGRESS.md` com a Retomada da Etapa 1; se `Versionamento: local`, aplicar a seção 4 já neste momento.
2. **Descoberta enxuta:** ler o código afetado, contar os testes de referência (e, na F1, as assertivas, pelo snapshot de `check-assertions.sh`) e rodar a suíte para confirmar que parte verde.
3. **Spec única** no `PLAN.md` (campos da seção 2). Havendo refatoração, prever teste de caracterização antes de mexer no código.
4. **Checagem de escalada** (seção 1): se estourar o perfil, propor o PTP antes de seguir.
5. **Revisão da spec (opcional):** `/fullstack-development:review-spec`, se o usuário aceitar. Decisões como `D<n>`.
6. **Modo e autorização.** Modo global `assistido` ou `autônomo` (seção 5). Tabela `Autorizado | Limite` cobrindo: commits locais; remoções de código nomeadas (única forma de conciliar o autônomo com a regra "nunca remover sem confirmação"; cada uso vira `D<n>`); operação do ambiente de teste; escrita em ambiente externo; e a linha `Enfraquecer oráculo` (pode começar vazia). Definir também o `Teto de delta:` (por fase, medido ao commitar e desde o último commit de fase: `git add -A -- . ':!.pipelines'` seguido de `git diff --cached --shortstat`; em `Git: degradado`, `sem teto`). `push`, merge e bump de versão só entram na tabela para o modo assistido (no autônomo são sempre vedados); fora da tabela, só por pedido explícito (mesma regra do PTP). O que não estiver na tabela exige decisão do usuário (assistido) ou é bloqueio (autônomo).
7. **Portão:** o usuário aprova spec, modo, autorizações e **os comandos de `Prova:` de cada critério** (o portão aprova o oráculo, não só o plano); antes, `check-proofs.sh` sobre o `PLAN.md` sem falha. Registrar no `PLAN.md` `Portão: aprovado em AAAA-MM-DD`. Forma exata, em uma linha do cabeçalho que começa literalmente com `Portão:` (sem marcador de lista nem negrito), com dois-pontos logo após `Portão` (ex.: `Portão: aprovado em 2026-10-31`); a variante legada `Portão aprovado em:` é apenas tolerada pelos scripts de verificação; usar sempre a forma exata. Registrar também `Base: <hash>` (HEAD atual da branch de trabalho) e atualizar o `PROGRESS.md` para a Etapa 2.

## 4. Versionamento dos arquivos do pipeline

A resposta da abertura é gravada no cabeçalho do `PLAN.md` e não é reaberta.

- **Versionado:** `.pipelines/<slug>/` é commitada junto com cada fase.
- **Local:** acrescentar `.pipelines/` ao `.git/info/exclude` (**nunca** ao `.gitignore`, que é versionado); o ponteiro para `.pipelines/` vai no `CLAUDE.local.md`; commits só de código, `CHANGELOG.md` e `README.md`; fase sem alteração de código não gera commit (registrar `sem commit (motivo)`). Em revisões, informar que `.pipelines/` é local por decisão do usuário e não propor commitá-la.

## 5. Etapa 2 — Execução

### 5.1 Fases fixas

| Fase | Conteúdo | Pronto quando |
|---|---|---|
| **F1 Implementação e testes** | Código e testes juntos (regressão dos critérios de aceite; caracterização antes, se refatoração). No início: `check-assertions.sh --snapshot .pipelines/<slug>`; ao fim da F1 (ou da última `F1.N`), comparar e então regravar o snapshot, que passa a incluir os testes criados na F1 e é a referência da F2 à F4. Estourar o `Teto de delta:` divide a F1 em `F1.1`, `F1.2` (sem renumerar), cada uma com suíte verde e commit | Suíte verde; `check-assertions.sh` sem falha; commit |
| **F2 Revisão de código** | `/code-review` no nível `Revisão:` do `PLAN.md` sobre o intervalo `Base..HEAD` (o comando não aceita intervalo como alvo: passar os arquivos de `git diff --name-only <Base>..HEAD`, exceto os de `.pipelines/`; se indisponível, revisão manual do diff, registrada como `D<n>`); triar e corrigir os achados válidos conforme a seção 5.2 (item 11), registrar os descartados com motivo, repetir a suíte | Sem achado crítico ou alto introduzido pela fase pendente; commit. **Máximo de 2 rodadas** |
| **F3 Segurança** *(se `F3 Segurança: sim`)* | `/security-review` e, se a superfície justificar, o agente `fullstack-development:security-reviewer`. O relatório é dado: conferir cada achado no código antes de agir | Achados válidos corrigidos; os não corrigíveis viram `D<n>` e entrada no destino de pendências do projeto; commit |
| **F4 Homologação e qualidade** | Suíte completa; lint/análise estática do projeto (obrigatória no autônomo); `check-proofs.sh --run` sobre o `PLAN.md`; cada critério de aceite verificado e marcado; roteiro no ambiente de homologação, se houver; `/code-review` só do delta posterior à F2 (`<commit da F2>..HEAD`), se houver; `CHANGELOG.md` conforme o `CLAUDE.md` global; `README.md` conforme a seção 7; registrar o que **não** foi exercitado | Todos os critérios de aceite cumpridos; commit |

Fase sem aplicação (F3 = não) fica "dispensada" na tabela de status, com a justificativa.

### 5.2 Regras comuns

1. **Leitura inicial:** `CLAUDE.md`, `CLAUDE.local.md`, `PLAN.md` e `PROGRESS.md`.
2. **Conferir o estado real** (`git status`, `git log`) com a Retomada; divergência: perguntar (assistido) ou bloquear (autônomo).
3. **Pré-condição do ambiente:** se a fase usa ambiente real, checar que está acessível antes; inacessível é bloqueio, não motivo para pular.
4. **Escopo fechado:** só o escopo do `PLAN.md`; sobras vão para o destino de pendências do projeto.
5. **Progresso em disco:** após cada passo relevante, atualizar Retomada e acrescentar linha ao Registro antes do passo seguinte.
6. **Branch única:** nada na principal; se o remoto divergir, perguntar antes de `pull`/rebase.
7. **Commits:** um por fase (mais os de correção), após os testes, com mensagem no padrão do histórico do projeto, citando a fase (F<N>) e o tema; o slug só entra na mensagem se `Versionamento: versionado`; hash na tabela de status.
8. **Contexto acabando:** parar em ponto consistente, registrar o próximo passo exato na Retomada e avisar. Trabalho útil: commit `wip: <fase> - <o quê>` se autorizado.
9. **Fechamento de fase:** testes verdes → `check-assertions.sh` sem falha (exit 2 também é falha) → revisão (quando a fase tiver) → commit → atualizar status e Retomada (contagem de assertivas) → resumir ao usuário.
10. Apontou problema **estrutural** em revisão: parar e perguntar (no autônomo, é bloqueio).
11. **Triagem dos achados da revisão** (F2 e revisão do delta na F4):
    - classificar cada achado como **introduzido pela fase**, **herdado do código anterior**, **fora de escopo** ou **exige decisão do usuário** (no autônomo: mitigação possível + `D<n>` com a opção recomendada, listado no topo do Relatório; não é bloqueio nem descarte);
    - herdado e fora de escopo vão para o destino de pendências do projeto, com dono (ou "sem dono"), e **não contam** para o limite de rodadas;
    - cada correção exige `grep` do mesmo padrão no código (corrigindo os análogos) e um teste que falhe sem ela; o commit lista `achado → teste`;
    - ao chamar a revisão, anexar os `D<n>` e pendências relevantes e o "Fora de escopo" do `PLAN.md`, pedindo para não reportar de novo o que já está registrado;
    - a 2ª rodada revisa só o diff do commit de correção (completa apenas se houve problema estrutural);
    - limite de uso (HTTP 429) não é bloqueio: registrar na Retomada e retomar de onde parou.
12. **Casos de falha:** ao escrever a spec, cada entregável lista seus casos de falha e traz ao menos um teste de caminho de falha; checklists por tipo, se úteis, em `ptp-checklists.md` (seção 2, mesma pasta deste arquivo).

### 5.3 Modo assistido

Pode percorrer várias fases na mesma sessão. Dúvidas na hora via `AskUserQuestion` (comportamento ambíguo, escolha que altere compatibilidade, divergência spec × realidade, efeito fora do repositório); decisões viram `D<n>`. A cada fechamento de fase, resumir e pedir autorização de commit, se a tabela não cobrir.

### 5.4 Modo autônomo

Autoriza só o que a tabela lista, e pode percorrer as quatro fases na mesma sessão.
- **Barra de verificação mais alta:** o nível de `Revisão:` sobe um degrau em relação ao do `PLAN.md` (`medium` → `high` → `xhigh`; `xhigh` permanece); `Prova:` **não manual** em todos os critérios (prova manual no autônomo é bloqueio) e análise estática na F4 são obrigatórias; projeto sem lint registra o fato em "não exercitado" e não bloqueia. No assistido são recomendadas.
- **Escopo congelado:** alterar o escopo ou os critérios de aceite do `PLAN.md` depois do portão é bloqueio, não ajuste livre; decisão `D<n>` que invalide um critério de fase já fechada reabre essa fase.
- **Negação da guarda do oráculo** é bloqueio imediato, sem tentativas e sem autoconcessão (seção 5.5).
- Sem `AskUserQuestion`: decidir pela opção mais recomendada e registrar `D<n>`.
- **Nunca:** `git push`, merge, bump de versão, `--force`, `git reset --hard`, `--no-verify`, ação fora da tabela, pendência dentro do `CLAUDE.md`.
- Suíte antes e depois de cada fase; vermelha após 3 tentativas é bloqueio.
- **Bloqueio:** suíte vermelha, achado crítico sem correção, ambiente inacessível, ação fora da tabela, escalada para PTP, achado crítico ou alto introduzido pela fase ainda presente na segunda rodada de revisão. Tentar até 3 vezes registrando cada tentativa (ação fora da tabela não tem tentativas: é bloqueio imediato); persistindo, registrar na Retomada e no Relatório, commitar o que está íntegro se a tabela autorizar commits (senão, listar os arquivos pendentes na Retomada), deixar a árvore limpa quando possível e **encerrar**.
- Troca de modo só entre fases, a pedido do usuário, com data no `PLAN.md`.

### 5.5 Prova executável e oráculo

Os scripts ficam em `scripts/` do plugin, cujo diretório o comando informa (`${CLAUDE_PLUGIN_ROOT}`); chamá-los a partir da raiz do projeto: `bash "<diretório do plugin>/scripts/check-proofs.sh" ...`. Exit 2 (uso incorreto ou linha de base ausente) é falha, não sucesso. Sem `jq` os hooks ficam em silêncio e o controle recai só nos scripts (detecção no fechamento, não prevenção).

- **`Prova:` por critério** de aceite, no `PLAN.md`:

  ```markdown
  - [ ] <critério em uma linha>
        Prova: `<comando>` → <exit 0 | saída esperada>
  ```

  Critério sem `Prova:` não é critério: vira risco registrado ou pendência. Caixa de seleção é reservada a critério de aceite; a linha `Prova:` vem logo abaixo, indentada, sem linha em branco, com um único comando entre crases (sem crases dentro) e uma única menção a `exit N`. O script só confere o código de saída: escrever a prova de modo que o próprio comando falhe, com `grep -q`, `test` ou `diff`. `Prova: manual — <roteiro>` só na F4 e, no autônomo, é bloqueio; o item entra na lista do que **não** foi exercitado (Relatório). Rodar `check-proofs.sh --allow-manual <PLAN.md>` no portão e `check-proofs.sh --allow-manual --run <PLAN.md>` na F4 (sucesso é exit 0 ou o `exit N` indicado após o comando).
- **Linha de base de assertivas:** `check-assertions.sh --snapshot .pipelines/<slug>` no início da F1; `check-assertions.sh .pipelines/<slug>` no fechamento de cada fase falha se um arquivo de teste perdeu assertivas, ganhou *skips* ou sumiu sem autorização. Suíte verde não basta.
- **Guarda e verificação rápida (hooks):** com pipeline ativo, a guarda nega `Write`/`Edit`/`MultiEdit` que enfraquece teste **existente**; a verificação rápida avisa sobre erro de sintaxe ou formato. Cobrem só o caminho honesto: `Bash` (`sed -i`, `git checkout`) não é coberto, daí a varredura de fechamento.
- **Estado efêmero:** `baseline/fast-check.state` pertence ao hook de verificação rápida; não commitar nem arquivar.
- **Autorização para enfraquecer o oráculo:** linha da tabela com globs entre crases antes de ` — motivo:`, por exemplo `| Enfraquecer oráculo | `tests/legacy/**` — motivo: suíte legada reescrita |`. A linha começa com `|`, o motivo não leva crases e colunas extras antes dos globs são toleradas. Sem a linha, ou sem crases, nada é autorizado. Alterar depois do portão exige registro datado no `PLAN.md` e `D<n>`.
- **Ao ser negado:** *assistido* — apresentar o diff pretendido e a contagem (de → para) e perguntar; autorizado, o agente acrescenta o glob à linha do `PLAN.md` (com a data), registra `D<n>` e repete a operação; a guarda lê o `PLAN.md` a cada chamada. *Autônomo* — bloqueio imediato, registrado na Retomada e no Relatório.

## 6. Prompts padrão

Colar em sessão nova aberta na raiz do projeto.

**Planejamento:** `/fullstack-development:pipeline-simple <objetivo>` / continuação: `/fullstack-development:pipeline-simple <slug>`.

**Execução assistida:**

```
Use /fullstack-development:pipeline-simple, slug <slug>, fase <N | retomar de onde parou>.
Leia CLAUDE.md, CLAUDE.local.md e, em .pipelines/<slug>/, PLAN.md e
PROGRESS.md. Confira git status e git log contra a Retomada e me pergunte se divergirem. Execute a
fase na branch de trabalho, atualize PROGRESS.md a cada passo e pergunte qualquer dúvida pertinente.
Não faça commit, push nem merge fora do que a tabela de autorização do PLAN.md cobre; o restante só
quando eu pedir.
```

**Execução autônoma:**

```
Use /fullstack-development:pipeline-simple, slug <slug>, em modo autônomo, a partir da Retomada.
Leia CLAUDE.md, CLAUDE.local.md e, em .pipelines/<slug>/, PLAN.md e
PROGRESS.md. Faça somente o que a tabela de autorização do PLAN.md permite, sem AskUserQuestion:
decida pela opção mais recomendada e registre como D<n>. Siga a seção 5.4 e o protocolo de bloqueio.
```

## 7. Fechamento e arquivamento

1. Fases concluídas (ou dispensadas com justificativa) e critérios de aceite cumpridos.
2. `CHANGELOG.md` e `README.md` conforme o `CLAUDE.md` global: README só com bump (que só ocorre a pedido), com uma exceção: se o projeto não tiver `README.md`, ele pode ser criado agora mesmo sem bump, com descrição, recursos e instalação em linguagem não técnica.
3. Seção **Relatório** do `PLAN.md`: resumo do que foi feito e do que não foi; status por fase: remete à tabela de status do `PLAN.md`, sem copiá-la; decisões relevantes (inclusive as do modo autônomo); achados de segurança e tratamento; o que **não** foi exercitado; pendências abertas (apontando para o destino de pendências do projeto); bloqueios; próximos passos não executados (bump, release).
4. `PROGRESS.md` marcado como "concluído", com a data, e a linha do cabeçalho do `PLAN.md` trocada para `Portão: concluído em AAAA-MM-DD` (desliga a guarda e a verificação rápida do pipeline).
5. **Arquivar**, somente após o usuário confirmar a conclusão: mover `.pipelines/<slug>/` para `.pipelines/history/<AAAA-MM-DD>-<slug>/` (se o destino existir, perguntar). Versionado: `git mv` e propor o commit `chore: arquiva pipeline <slug>`; local: `mv` simples. Inserir no topo do `PLAN.md` a linha `Arquivado em AAAA-MM-DD`, atualizar ou remover o ponteiro no `CLAUDE[.local].md` e, se houver `notes/`, perguntar se mantém, compacta ou descarta (descartar só com confirmação explícita).
6. Pipeline arquivado é só consulta; continuar o trabalho exige um novo slug citando o arquivado.
7. Merge e tag somente a pedido do usuário.
