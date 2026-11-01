---
description: Conduz trabalho grande (migração, refatoração ampla, lotes, feature de 3+ sessões) pelo pipeline PTP (Point-To-Point), em duas etapas — Definição assistida e Execução assistida ou autônoma —, com estado em disco em .pipelines/<slug>/, portão de aprovação e revisões por fase. Para demanda de 1–2 sessões, usar pipeline-simple.
argument-hint: <objetivo> | <slug> [fase N] | encerrar <slug>
allowed-tools: [Read, Write, Edit, Bash, Grep, Glob, AskUserQuestion, Skill, Agent]
---

# pipeline-ptp

Argumentos recebidos: `$ARGUMENTS`

Se os argumentos vierem vazios, usar como argumento o pedido do usuário que acionou o comando (objetivo, slug, fase ou pedido de encerramento).

1. Ler **inteiro** o arquivo `${CLAUDE_PLUGIN_ROOT}/pipelines/ptp.md` antes de qualquer outra ação; ele define as duas etapas, estrutura, execução, revisões e arquivamento e prevalece sobre fluxos genéricos (`/new-feature`, `/new-bugfix`) enquanto o pipeline estiver ativo.
2. Decidir o modo pelo argumento e pelo estado do projeto. O argumento pode vir como frase em linguagem natural (ex.: "retome o pipeline api-v3, fase 2"): extrair slug, fase e objetivo antes de aplicar a tabela; é slug o nome que existe em `.pipelines/` (inclusive só em `history/`).

   | Situação | Ação |
   |---|---|
   | Slug informado que existe em `.pipelines/` | ler a linha `Pipeline:` do `PLAN.md` **antes** de decidir. `Pipeline: Simple` → não tratar aqui; seguir `/fullstack-development:pipeline-simple`. `Pipeline: PTP` → aplicar as regras abaixo |
   | Slug que existe só em `.pipelines/history/` | pipeline arquivado, somente consulta (seção 9.7); avisar e propor um slug novo |
   | Argumento que não corresponde a nenhum slug e descreve um objetivo | **Etapa 1 — abertura** (seção 4 do pipeline), com as perguntas obrigatórias, inclusive sobre versionar os arquivos. A Etapa 1 é sempre assistida. Slug já existente não pode ser reaproveitado. Se o objetivo couber no perfil do Simple, propor `/fullstack-development:pipeline-simple` |
   | Argumento que parece um slug, mas não existe | avisar e listar os slugs existentes |
   | `PLAN.md` com `Portão: pendente` | **Etapa 1 — continuação** (descoberta, specs, revisão das specs, modo e autorizações, portão) |
   | `PLAN.md` com `Portão: aprovado em AAAA-MM-DD` (opcionalmente seguido da fase) | **Etapa 2 — execução ou retomada** (seção 6). Ler `Modo:` do `PLAN.md` e as exceções `Modo:` da spec da fase, e seguir a subseção correspondente (assistido: 6.2; autônomo: 6.3) |
   | Execução autônoma pedida sem tabela de autorização gravada no `PLAN.md` | voltar à Etapa 1, seção 4.6, antes de executar. Ampliar a tabela depois do portão só por emenda datada registrada no `PLAN.md` |
   | `PLAN.md` com `Portão: concluído em AAAA-MM-DD` | pipeline concluído e ainda não arquivado: oferecer o arquivamento (seção 9, item de arquivar) em vez de executar fases |
   | Pedido de encerramento | **fechamento e arquivamento** (seção 9), movendo para `.pipelines/history/<AAAA-MM-DD>-<slug>/` |
   | Argumento vazio **e** nenhum pedido na conversa | listar os slugs em `.pipelines/` (ignorando `history/`), com o pipeline (`Pipeline:`) e a etapa de cada um, e perguntar o que fazer |

3. Diretório do plugin, necessário aos scripts de verificação citados no pipeline (`scripts/check-proofs.sh`, `scripts/check-assertions.sh`): `${CLAUDE_PLUGIN_ROOT}`. Chamá-los com `bash "<esse diretório>/scripts/<script>"` a partir da raiz do projeto.
4. Responder em português brasileiro e seguir o `CLAUDE.md` global e o do projeto.
