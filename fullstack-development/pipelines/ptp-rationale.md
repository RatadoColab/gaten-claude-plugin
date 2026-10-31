# PTP — justificativas e lições incorporadas

Documento de consulta. **Não precisa ser lido para executar** o pipeline (`ptp.md`, na mesma pasta). Serve para decidir casos de borda e para evitar "simplificar" uma regra cujo motivo não é óbvio.

Origens do pipeline: migração do GlpiTools para a API REST v3 e migração 0.3.1 → 1.0 do claude-lizard (esta última em execução autônoma).

## Por que uma pasta única (`.pipelines/<slug>/`)

Nos dois projetos de origem os arquivos ficaram espalhados (raiz, `spec/`, `specs/`, `docs/`), o status existia em dois lugares (`specs/README.md` dizia "a fazer" com tudo concluído em `PROGRESSO.md`) e a renomeação de um arquivo tocou 20 outros. Uma pasta única permite uma só regra de versionamento/ignore, deixa a raiz limpa e torna o pipeline portável.

## Por que `.git/info/exclude` e nunca `.gitignore`

O `.gitignore` é versionado: expõe nomes internos e foi o que levou revisões a questionar a decisão de manter o pipeline local. O `.git/info/exclude` é local e não vai para o remoto.

## Por que não usar sufixo `.local.md` em cada arquivo

Alternativa descartada: exige padrão global de exclusão e não cobre `tools/`, `baseline/` e `notes/`. O sufixo `.local.md` fica restrito a `CLAUDE.local.md` e `PENDING.local.md`.

## Lições incorporadas

### GlpiTools

| Atrito observado | Como o PTP trata |
|---|---|
| Arquivos espalhados (raiz + `spec/`) | Pasta única `.pipelines/<slug>/` |
| Status em dois lugares | Tabela única no `PLAN.md` |
| Prompt quase igual por fase + HANDOFF avulso | Prompts no `RUNBOOK.md`; *Retomada* no `PROGRESS.md` |
| Roteiro mandava commitar o que o usuário queria local; revisão voltou a questionar | Pergunta obrigatória na abertura; `.git/info/exclude`; resposta gravada e não reaberta |
| `.gitignore` versionado listando arquivos internos | Nunca usar `.gitignore` para arquivos locais |
| Renumeração de fases ao inserir refatoração | Fases `N.1`, `N.2` + emenda datada |
| Refatoração sem rede de segurança | Teste de caracterização antes |
| Pendências em arquivo obrigatório | `PENDING.md` do pipeline só com entradas reais |

### claude-lizard (migração 1.0)

| Atrito ou acerto observado | Como o PTP trata |
|---|---|
| Execução autônoma funcionou por ter autorização durável, registro `D<n>` e protocolo de bloqueio | Modo autônomo (6.3) com tabela de autorização, formato `D<n>` e bloqueio em 3 tentativas |
| Specs revisadas fase a fase; spec futura podia ficar defasada | Revisão de todas as specs na Etapa 1 (4.5) + checagem de impacto e emendas no fechamento (6.4) |
| Definição misturada à execução; decisões de modo e autorização só no meio | Etapa 1 sempre assistida, com portão antes da Etapa 2 |
| Status "a fazer" em `specs/README.md` com tudo concluído em `PROGRESSO.md`; hashes como "ver git log" | Tabela de status única, hash obrigatório (3) |
| `MIGRATION.md` divergiu das specs em 7 pontos | Hierarquia: a spec da fase prevalece e o `PLAN.md` é corrigido no mesmo passo |
| Renomear `PENDENCIAS` → `PENDING` tocou 20 arquivos | Ponteiro único para arquivos externos no `RUNBOOK.md` |
| Bugs que só o ambiente real revelou (custo cumulativo, `FOR UPDATE` sem privilégio, `entrypoint.sh` ilegível) | Fumaça real cedo + homologação final, com "não exercitado" registrado (6.6) |
| Remoção de feature segura graças ao oráculo capturado antes | Oráculo antes de remover (6.6) |
| Segurança em duas passadas, achados conferidos no código, valeu a pena | Fase de segurança antes da homologação final (6.6) |
| Remover código funcional vs regra global de confirmação | Remoções nomeadas na tabela de autorização, registradas como `D<n>` |
| Bloqueio por VM inacessível no meio da execução | Pré-condição do ambiente checada no início da fase (6.1) |
| Code-review `high` em toda fase, sem distinção de risco | Nível definido na spec de cada fase (`Revisão:`) |
