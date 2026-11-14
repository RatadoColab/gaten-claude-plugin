# PTP — justificativas e lições incorporadas

Documento de consulta. **Não precisa ser lido para executar** o pipeline (`ptp.md`, na mesma pasta). Serve para decidir casos de borda e para evitar "simplificar" uma regra cujo motivo não é óbvio.

Origens do pipeline: migração do GlpiTools para a API REST v3 e migração 0.3.1 → 1.0 do claude-lizard (esta última em execução autônoma). Refinamentos posteriores vieram de duas execuções reais: a refatoração `glpi10-refactor` (biblioteca Python cliente da API REST do GLPI, 12 fases, 2026-11) e o `eglpi-deploy-v1` (adaptação autônoma de um repositório de deploy em três zonas de VMs, 11 fases, 2026-11).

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

### glpi10-refactor (refatoração de biblioteca cliente)

Classificação dos achados de revisão pela causa-raiz, feita pelo próprio agente que implementou (viés possível; achado repetido conta uma vez): cerca de 34 de *coding* (23 introduzidos na execução, 11 herdados do ponto A), 7 de *spec* e 2 imprevisíveis. Quase nenhum era sofisticado: fatos do sistema externo escritos de memória, só o caminho feliz tratado, oráculo que gravava o comportamento antigo sem validá-lo e correções que não varriam os casos análogos.

| Atrito observado | Como o PTP trata |
|---|---|
| Ids de busca, sub-tipo e opções do sistema real afirmados sem fonte; 4 erros herdados só apareceram ao conferir contra a instância real, com 3 fases de testes verdes | Seção `Premissas verificadas` com fonte e data em cada spec, conferida por `check-premises.sh`; pré-voo da fase (6.1) |
| Defeitos herdados do ponto A surgiram em fases sem relação com eles, cada um virando pendência avulsa | Auditoria do ponto A na descoberta (4.2), `known_bug` alocado a fase na matriz A × B |
| Simulador aceitava qualquer campo; o teste de caracterização garantia "não mudou", nunca "está certo", e bugs ficaram congelados por design | Simulador estrito e baseline rotulado `confirmado no real` / `apenas gravado` (6.6) |
| Requisitos que ninguém escreveu (permissão de arquivo, validação no transporte, versão-alvo da linguagem, idioma) | Tabela de requisitos não funcionais por spec (`ptp-checklists.md`, seção 1) |
| 13 achados na 2ª rodada da fase 02, quase todos defeitos de borda introduzidos pelas correções da 1ª (download que truncava no meio da falha, erro original mascarado) | Casos de falha por entregável com `Prova:` de caminho de falha; correção exige varredura de análogos e teste que falhe sem ela (7) |
| Limite de 2 rodadas com bloqueio por "erro real na segunda" parou a fase 02; depois, defeitos herdados e alheios à fase consumiram rodadas | Triagem em classes: herdado e fora de escopo vão para pendência e **não contam** rodada, porque a rodada existe para validar a fase, não para esvaziar a dívida do ponto A. Desde a adoção (fases 05 a 11) nenhuma revisão bloqueou nem exigiu 2ª rodada (7 a 14 achados por revisão) |
| 2ª rodada completa em nível máximo reencontrava o já decidido, a custo alto | 2ª rodada só sobre o diff do commit de correção (7) |
| 8 de 15 achados da fase 04.2 já estavam registrados em pendências; o revisor não os conhecia | Anexar `D<n>`, `P-NNN` e "Fora de escopo" ao pedido de revisão (7) |
| Skills listadas pelo hook de início não foram carregadas; uma skill de linguagem assumia versão diferente do alvo do projeto | Tabela de skills por tipo de fase no RUNBOOK; "o alvo do projeto prevalece" (4.6) |
| Correção legítima da requisição esperada ficou numa zona cinzenta de "Enfraquecer oráculo" | Linha `Corrigir oráculo` (com `D<n>` e conferência no fonte) e override `requests_change` sem reescrever o fixture do ponto A (6.6 e 6.7) |
| Teste calculava o esperado com as mesmas constantes do código | Valor esperado de fonte independente (6.7) |
| Homologação passou com valores comportados; a revisão final achou defeitos reais do transporte (entidades HTML, apóstrofo em busca, `equals` em campo de link, página além do total, leitor sem `range`) | Dados adversariais na homologação e "armadilhas do sistema real" levantadas na descoberta (`ptp-checklists.md`, seções 3 e 4); a lição de fundo: fato do transporte inteiro é premissa verificada da fase de transporte, não só id de campo |
| 10 dos 15 achados da revisão final eram corrigíveis por testes simples e vinham de fases antigas | Revisão de integração no meio do caminho sobre `Base..HEAD` (6.6) |
| Revisão final reverteu uma decisão da fase 02 sem que as specs registrassem | Checagem de impacto procura decisões contraditas e registra a reversão nas duas specs (6.4) |
| `release-review` pede confirmação de escopo e o autônomo proíbe `AskUserQuestion`; `/security-review` falhou sem `origin/HEAD` | Escopo vem do RUNBOOK no autônomo (6.3); conferência das ferramentas de revisão na descoberta (4.2) |
| Revisão parada por limite de uso (HTTP 429) continuou com `SendMessage` ao mesmo agente | Limite de uso não é bloqueio (6.3 e 7) |

### eglpi-deploy-v1 (deploy em VMs, autônomo)

Fases 01 a 10 concluídas e a 11 bloqueada no pré-voo. Revisões de fase com subagente: 5, 2, 6, 8, 6 e 13 achados nas fases 04, 05, 06, 07, 09 e 10; nenhuma exigiu 2ª rodada nem bloqueou. A auditoria de segurança (fase 08) trouxe 2 médias e 8 baixas. Lição única: verificar fatos do ambiente real na descoberta e conferir o procedimento documentado contra a homologação evitaria a maior parte das correções tardias.

| Atrito observado | Como o PTP trata |
|---|---|
| Teste de integração na estação usava `runc`; as VMs usavam `crun`, e um `podman secret` sobre rootfs somente leitura só funciona no `crun` | Comparar runtime e versões da estação com o ambiente real; o que a estação não prova vira "não exercitado" e prova obrigatória da homologação (4.2 e 6.6) |
| Provas de integração (55 a 85 s) e de homologação (3 min) estouravam o limite de 120 s, que só aparecia no fechamento da fase | `limite: N s` declarado na `Prova:` (teto de 1800 s) e o padrão "estágio lento grava o estado, a prova lê o estado" como emenda de *Método* permitida (6.3 e 6.7) |
| Fase 11 dependia de artefato de outros repositórios; a causa do bloqueio já era visível na Etapa 1 e só foi verificada no fim | Pré-voo do pipeline inteiro na descoberta (4.2) |
| Achado de segurança cuja correção muda o procedimento do operador (bootstrap root executando código da árvore do usuário de serviço) não era corrigível nem verificável no autônomo | Classe "exige decisão do usuário": mitigação aplicada + `D<n>`, no topo do `REPORT.md`; não é bloqueio nem descarte (6.3 e 7) |
| `! comando` sob `set -e` não aborta: verificações negativas passaram em falso | `must_fail` e checklist de scripts de shell (`ptp-checklists.md`; `shell-pitfalls.md` na skill `devops-base`) |
| Armadilhas práticas do autônomo com shell (`kill 0`, `pkill -f`, `git stash` alterando CR/LF, sandbox negando socket Unix) | Registradas em `shell-pitfalls.md`; ficam fora do pipeline por serem de shell, não de processo |
| Fase 04 bloqueou por falta de escrita no `/etc/hosts` das VMs, previsível no pré-voo | Ações previsíveis fora da tabela são levadas ao usuário antes do portão (4.6 e 6.1) |
| Revisor "somente leitura" criou e removeu um secret e um contêiner temporários | Convenção `<projeto>-review-probe`, limpeza ao fim e menção no relatório (4.6) |
| Revisão de exatidão do README e do CLAUDE.md achou 4 erros de ordem de instalação e de pré-requisito que a prova por `grep` não pega | Fase de documentação: procedimento conferido passo a passo contra o código e a homologação (6.6) |
| Entrada com espaços em volta do `=` e comentário no fim da linha fez o leitor do `.env` ignorar a chave em silêncio | Dados adversariais na homologação (`ptp-checklists.md`, seção 3) |
| O que funcionou e foi mantido: provas executáveis (cliente real do Redis validou a ACL; teste de borda pegou `%2e%2e` passando pela normalização do HAProxy); subagente de revisão com escopo explícito e "somente leitura", cada achado conferido no código antes de agir | Mantidos; a conferência antes de agir virou regra (7) |

