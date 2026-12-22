# RUNBOOK — video-production

Gerado na Etapa 1 (seção 4.6 do `ptp.md`) e aprovado junto com o portão. Até lá, é proposta.

## Ponteiros externos (únicos)

- Spec do plugin (fonte da verdade): `.claude/specs/video-production.md`.
- Processo: `fullstack-development/pipelines/ptp.md`; checklists: `fullstack-development/pipelines/ptp-checklists.md`.
- Scripts de verificação do PTP: `fullstack-development/scripts/check-proofs.sh`, `check-premises.sh`, `check-assertions.sh` (chamar com `bash "<dir do plugin>/scripts/<script>"` a partir da raiz do repositório; aqui o diretório é `fullstack-development`). Rodar sempre com `LC_ALL=C.UTF-8` (P-001: em locale C, o `check-proofs.sh` reprova toda prova manual).
- Destino de pendências do projeto: issues do GitHub em `RatadoColab/gaten-claude-plugin` (`fullstack-development/CLAUDE.md:218-220`), criadas só com autorização do André.
- Regras do repositório: `fullstack-development/CLAUDE.md` (não há `CLAUDE.md` na raiz). O `video-production/CLAUDE.md` nasce na fase 17.
- Fluxo do `skill-creator`: `skill-creator:skill-creator` (SKILL.md do plugin; layout do workspace na seção "Running and evaluating test cases").

## Regras de execução

- Seguir a seção 6 do `ptp.md` (comum, assistido ou autônomo conforme o `Modo:` do `PLAN.md` e as exceções das specs).
- Ordem do fechamento de toda fase: suíte (`bash video-production/tests/run.sh`) verde → `check-assertions.sh .pipelines/video-production` → `check-proofs.sh --run .pipelines/video-production/phases/NN-*.md` → commit → revisão do ponto de agrupamento (se a fase fechar o grupo) → correções → checagem de impacto (6.4) → tabela de status, *Retomada* e matriz.
- Início de toda fase: `bash fullstack-development/scripts/check-assertions.sh --snapshot .pipelines/video-production`.
- Análise estática: `shellcheck` em todo `.sh` alterado, se existir na estação; sem `shellcheck`, `bash -n` em cada script e o fato vai para "não exercitado".
- Nada é escrito em `fullstack-development/`. Toda fase reconfere com `git diff --quiet origin/develop -- fullstack-development/`.
- Mídia: nenhum vídeo, áudio, fonte, modelo ou LUT de terceiros entra no git. Fixtures só em `video-production/evals/fixtures/` (ignorado).

## Fase de skill (procedimento padrão das fases 04 e 06 a 14)

A fase 06 (`cutting`) é o **molde**: o procedimento abaixo é conferido e ajustado nela (emenda datada aqui) antes de as fases 07 a 14 o copiarem.

1. Pré-voo: conferir as premissas "não conferido" que a fase lista, com o comando indicado, e anexar o resultado à tabela de premissas da spec da fase.
2. Rascunho de `skills/<base|domains>/<skill>/SKILL.md` (≤ 1.500 palavras como alvo, 2.000 de teto) e `references/*.md` por tópico.
3. `video-production/evals/skills/<skill>/evals.json` no esquema do `skill-creator` com o campo extra `checks` (RF-25). O `id` de cada caso é o do CT em minúsculas (`ct-04`); o diretório do caso no workspace é `eval-<id>`.
4. Iteração 1: para cada caso, 3 execuções `with_skill` e 3 `without_skill` em `video-production/evals/workspaces/<skill>/iteration-1/eval-<id>/{with_skill,without_skill}/run-K/`. Antes de cada execução, o fixture é copiado para `run-K/inputs/` e o SHA-256 gravado em `run-K/inputs.sha256`; a saída fica em `run-K/outputs/`.
5. `bash .pipelines/video-production/tools/check-e2e.sh <skill> <id>` sobre a iteração mais recente; `aggregate_benchmark` do `skill-creator`; `generate_review.py --static` para o André ver as saídas (modo assistido).
6. Iteração 2 com as melhorias; registro em `evals/skills/<skill>/iteration-log.md` (data, taxa com e sem a skill do `benchmark.json`, o que mudou).
7. Linha da skill na tabela do router; `validate-router.sh` e `check-skills.sh`.
8. A `description` das skills não registradas não passa pelo `run_loop` (D-5 da spec).

## Skills a carregar por tipo de fase

Regra: o alvo do projeto (bash 3.2 compatível, FFmpeg ≥ 6.1 com decisão por recurso, D-11) prevalece sobre a versão que uma skill assume.

| Tipo de fase | Skills e arquivos |
|---|---|
| Scripts e hooks (01, 02, 03) | `fullstack-development/skills/base/devops-base/SKILL.md` e `references/shell-pitfalls.md`; `fullstack-development/hooks/session-start.sh` e `allow-skill-read.sh` como modelo |
| Skills (04, 06 a 14) | `skill-creator:skill-creator`; a spec do plugin; `fullstack-development/skills/fullstack-router/SKILL.md` como modelo de router |
| Comando (15) | `fullstack-development/commands/*.md` como modelo; `skill-creator:skill-creator` para os casos |
| Disparo (16) | `skill-creator:skill-creator` (seção de otimização de description); `fullstack-development/evals/` como modelo |
| Documentação (17) | `fullstack-development/CLAUDE.md`, `README.md` e `CHANGELOG.md` como modelo |
| Segurança e homologação (18, 19) | `fullstack-development:security-reviewer`; `/security-review`; `/fullstack-development:release-review` |

## Agrupamento de revisões (modo assistido)

| Revisão | Cobre | Nível | Foco |
|---|---|---|---|
| R1 | fases 01–02 | high | hooks e permissões de leitura, scripts do oráculo (`check-evals.sh`, `check-skills.sh`, `validate-router.sh`), fixtures determinísticos |
| R2 | fases 03–04 | high | portabilidade e tempo do hook, detecção por recurso, `video-base` como molde de conteúdo |
| R3 | fase 06 + integração `Base..HEAD` | high | molde do lote de skills; revisão de integração do meio do caminho (seção 6.6) |
| R4 | fases 07–08 | medium | cache e downloads (D-12, D-15), escapes de legenda |
| R5 | fases 09–11 | medium | alvos de loudness, presets de exportação, nomes de arquivo adversariais |
| R6 | fases 12–14 | medium | LUT inválida, ordem de queima (invariante 3), aviso de licença do Remotion |
| R7 | fase 15 | high | `allowed-tools` do comando, transições de estado, limite de 3 correções |
| R8 | fases 16–17 | medium | `description` do router, documentação conferida passo a passo |
| R9 | fase 18 | high | revisão de segurança (a própria fase) |
| R10 | fase 19 | xhigh | revisão final da branch contra a `develop` e `release-review` |

A fase 05 não tem revisão de código (sem código). Grupo cujo delta acumulado passar do `Teto de delta:` é dividido em dois pontos.

## Ferramentas de revisão (pré-voo de 2026-12-22)

- `/code-review` não aceita intervalo `hash..HEAD`: passar como alvo `git diff --name-only <hash anterior>..HEAD`.
- `/security-review` exige `origin/HEAD`: o clone raso da estação não tem; resolver com `git remote set-head origin develop` antes da fase 18, ou rodar com alvo explícito. Se o comando não estiver disponível, revisão manual do diff registrada como `D<n>`.
- Recurso temporário criado por revisor: prefixo `video-production-review-probe`, removido ao fim e citado no relatório.

## Tabela de delegação

| Fase | Subagente | Trabalho |
|---|---|---|
| 04, 06 a 14 | subagentes do `skill-creator` (execução `with_skill` e `without_skill`, grader) | execuções de ponta a ponta dos casos; a sessão principal confere o diff, roda `check-e2e.sh` e não delega a escrita da skill |
| 18 | `fullstack-development:security-reviewer` | revisão somente leitura |

Prompt de todo subagente: a spec da fase, as decisões relevantes, as restrições da spec do plugin e a instrução "não commitar e não chamar ferramentas `mcp__hearthbot__`".

## Prompts padrão

Etapa 1 — continuação:

```
/fullstack-development:pipeline-ptp video-production
```

Etapa 2 — modo assistido:

```
Use /fullstack-development:pipeline-ptp, slug video-production, fase <N | retomar de onde parou>.
Leia CLAUDE.md, CLAUDE.local.md e, em .pipelines/video-production/, PLAN.md,
RUNBOOK.md, PROGRESS.md e o arquivo da fase. Confira git status e git log contra a seção Retomada
e me pergunte se divergirem. Execute somente o escopo da fase na branch feature/video-production,
atualize PROGRESS.md a cada passo, pergunte qualquer dúvida pertinente a qualquer momento e, ao
fechar, siga o ponto de revisão do RUNBOOK e faça a checagem de impacto. Não faça commit, push nem
merge fora do que a tabela de autorização do PLAN.md cobre; o restante só quando eu pedir.
```

Etapa 2 — modo autônomo:

```
Use /fullstack-development:pipeline-ptp, slug video-production, em modo autônomo, a partir da Retomada.
Leia CLAUDE.md, CLAUDE.local.md e, em .pipelines/video-production/, PLAN.md,
RUNBOOK.md, PROGRESS.md e os arquivos das fases. Confira git status e git log contra a Retomada.
Faça somente o que a tabela de autorização do PLAN.md permite, sem AskUserQuestion: decida pela
opção mais recomendada e registre como D<n>. Siga o ciclo e o protocolo de bloqueio da seção 6.3.
```

## Emendas ao roteiro

Nenhuma.
