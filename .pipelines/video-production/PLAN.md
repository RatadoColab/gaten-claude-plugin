# PLAN — video-production

Pipeline: PTP
Aberto em: 2026-12-22
Versionamento: versionado
Modo: assistido
Teto de gasto: sem gasto externo
Teto de delta: 2500 linhas
Git: repositório
Branch de trabalho: feature/video-production (principal: develop; nada é feito na develop nem na main)
Base: a gravar no portão (HEAD atual da branch: e2f3fd4)
Portão: pendente

> Etapa 1 em andamento. Os valores de `Versionamento`, `Modo`, `Teto de delta`, a tabela de autorização e a divisão em fases são **propostas** e só valem depois de aprovados pelo André no portão (seção 4.7 do `ptp.md`). Os pontos que dependem dele estão em "Pontos a validar".

## Objetivo (A → B)

- **Ponto A:** o repositório `RatadoColab/gaten-claude-plugin` tem um único plugin, `fullstack-development`. Não existe nenhuma pasta `video-production/`. A spec aprovada está em `.claude/specs/video-production.md` (commit `e2f3fd4`).
- **Ponto B:** o plugin `video-production` 0.1.0 completo conforme a spec: um router registrado, `video-base` e 9 skills de domínio criadas com o fluxo do `skill-creator`, hooks, scripts de verificação, fixtures sintéticos, comando `new-edit`, evals de disparo e documentação, com os 15 cenários de aceite (CA-1 a CA-15) e os casos de teste da spec provados por comando.
- **Critério de aceite geral:** todos os CTs da matriz `notes/coverage-matrix.md` provados (`provados / total` = 42/42), `fullstack-development/` intacto (CA-13) e homologação feita no ambiente real, com o que não foi exercitado listado.

## Referências

- Fonte da verdade: `.claude/specs/video-production.md` (RF, RNF, D-1 a D-20, CA, CT). Em divergência, a spec da fase prevalece sobre este PLAN; a spec da fase não pode contrariar a spec do plugin sem emenda datada nesta e lá.
- Processo: `fullstack-development/pipelines/ptp.md` e `ptp-checklists.md`.
- Padrão de arquitetura copiado: `fullstack-development/` (router, hooks, `validate-router.sh`, `evals/`).
- Fluxo de criação de skills: plugin `skill-creator` (`skill-creator:skill-creator`).
- Fatos levantados na descoberta: `notes/discovery.md`. Matriz A × B: `notes/coverage-matrix.md`.

## Tabela de autorização (proposta, a aprovar no portão)

| Autorizado | Limite |
|---|---|
| Commits locais na `feature/video-production` | Um por fase (mais os de correção de revisão), padrão `video-production: fase N - <tema>`, depois dos testes |
| `git push` da `feature/video-production` | Só no modo assistido, ao fechar cada fase; nunca `--force` |
| Escrita em arquivos | Só em `video-production/`, `.pipelines/video-production/`, `.claude-plugin/marketplace.json` (acrescentar a entrada), `.gitignore` (acrescentar 3 linhas) e `README.md` da raiz (fase 17) |
| Escrita fora do repositório | Só em diretórios temporários de teste (`mktemp -d`) e em `~/.cache/video-production/` |
| Instalação de pacotes e download de modelos | Nenhuma por padrão; cada uma pedida ao André com nome, tamanho e destino (D-12 da spec). Previstas: `espeak-ng` (fase 02), `faster-whisper` e modelo `small` (fase 07), FFmpeg 8.x/9.x (fase 05 ou 19) |
| Remoções de código nomeadas | Nenhuma (o trabalho só cria arquivos) |
| `fullstack-development/` | Vedado: nenhuma alteração (restrição da spec, CA-13) |
| PR, merge, bump de versão, tag, issues no GitHub | Não autorizados: só a pedido do André |
| Gasto externo | Nenhum. Tokens: não medido |
| Enfraquecer oráculo | — motivo: nenhum caminho autorizado |
| Corrigir oráculo | — motivo: nenhum caminho autorizado |

## Fases em visão geral

As três entregas da spec (D-10) viram pontos de revisão do pipeline, na mesma branch (ver D1).

| Fase | Objetivo | Escopo | Pronto quando | Revisão | Detalhamento |
|---|---|---|---|---|---|
| 01 | Esqueleto e menor recorte arquitetural | `plugin.json`, marketplace, `.gitignore`, LICENSE, router, `video-base` mínima, hook de leitura, `validate-router.sh`, `check-skills.sh`, `tests/` | CT-1, CT-2, CT-3, CT-21, CT-27 e fumaça do router na estação | high | `phases/01-skeleton.md` |
| 02 | Base de provas | `make-fixtures.sh`, `check-evals.sh`, FFmpeg falso, ferramentas do pipeline | CT-30, fixtures F1–F15 conferidos | high | `phases/02-test-harness.md` |
| 03 | Hook `SessionStart` | detecção de vídeos, FFmpeg, filtros e ferramentas | CT-17, CT-19, silêncio de D-16 | high | `phases/03-session-start-hook.md` |
| 04 | Skill `video-base` completa | RF-6, RF-17, RF-18 com o `skill-creator` | CT-31, CA-9, metade "6.0" do CT-18 | high | `phases/04-video-base.md` |
| 05 | Fumaça no ambiente real | plugin instalado da branch na máquina real, vídeo real | inventário e linha do hook conferidos | none | `phases/05-smoke-real.md` |
| 06 | Skill `cutting` (molde do lote) | RF-7, D-13, D-14 | CT-4, CT-5, CT-6, CT-38 | high | `phases/06-cutting.md` |
| 07 | Skill `transcription` | RF-8, D-12 | CT-18, CT-26 | medium | `phases/07-transcription.md` |
| 08 | Skill `captions` | RF-9 | CT-9, CT-10, CT-11, CT-41 | medium | `phases/08-captions.md` |
| 09 | Skill `audio` | RF-10 | CT-7, CT-8, CT-39 | medium | `phases/09-audio.md` |
| 10 | Skill `quality` | RF-11 | CT-16, CT-36, CT-40 | medium | `phases/10-quality.md` |
| 11 | Skill `export` | RF-15 | CT-12, CT-13, CT-14, CT-25 | medium | `phases/11-export.md` |
| 12 | Skill `color` | RF-12 | CT-33 | medium | `phases/12-color.md` |
| 13 | Skill `effects` | RF-13 | CT-15, CT-37 | medium | `phases/13-effects.md` |
| 14 | Skill `motion-graphics` | RF-14, RF-19, D-6, D-19 | CT-20, CT-42 | medium | `phases/14-motion-graphics.md` |
| 15 | Comando `new-edit` | RF-21, RF-22, RF-23, D-17 | CT-22, CT-34, CA-11 | high | `phases/15-new-edit.md` |
| 16 | Disparo do router | RF-27, RF-28, RNF-1 | CT-24, CT-28, CT-35 | medium | `phases/16-router-trigger.md` |
| 17 | Documentação | RF-31, README da raiz, CHANGELOG | CT-29 | medium | `phases/17-docs.md` |
| 18 | Revisão de segurança | `/security-review` e `security-reviewer` | achados triados e corrigidos | high | `phases/18-security.md` |
| 19 | Homologação e revisão final | ambiente real, dados adversariais, CT-23, CT-32 | todos os CTs re-provados no real; revisão `xhigh` | xhigh | `phases/19-homologation.md` |

Pontos de revisão agrupada (modo assistido): ver `RUNBOOK.md`, tabela "Agrupamento de revisões". As fases 07 a 14 são revisadas nos pontos R4 a R6.

## Tabela de status

| Fase | Estado | Data | Commits | Revisão | Gasto |
|---|---|---|---|---|---|
| 01 | pendente | | | | |
| 02 | pendente | | | | |
| 03 | pendente | | | | |
| 04 | pendente | | | | |
| 05 | pendente | | | | |
| 06 | pendente | | | | |
| 07 | pendente | | | | |
| 08 | pendente | | | | |
| 09 | pendente | | | | |
| 10 | pendente | | | | |
| 11 | pendente | | | | |
| 12 | pendente | | | | |
| 13 | pendente | | | | |
| 14 | pendente | | | | |
| 15 | pendente | | | | |
| 16 | pendente | | | | |
| 17 | pendente | | | | |
| 18 | pendente | | | | |
| 19 | pendente | | | | |

## Pré-voo do pipeline inteiro (2026-12-22, estação = este container na nuvem)

- FFmpeg 6.1.1 (Ubuntu 24.04.5), com `libass`, `libfreetype`, `libvidstab`, `libzimg`, `arnndn`, `libx264`, `libx265`, `libsvtav1`; **sem** o filtro `whisper` (exige ≥ 8.0). Atende o mínimo de D-11, não a pré-condição da spec (FFmpeg ≥ 8.0).
- Ausentes: `espeak-ng`, `auto-editor`, `scenedetect`, `faster_whisper`, `whisperx`. Presentes: Python 3 com Pillow, `jq`, `claude` com `plugin eval`, `skill-creator`.
- Consequência: F11 (fala), CT-26 e o caminho do filtro `whisper` não rodam na estação sem instalação. Entram como "não exercitado da estação" e prova obrigatória da homologação (fase 19), salvo se o André autorizar as instalações.
- Ambiente real (máquina de quem usa o plugin, com Claude Code instalado e vídeos reais): a definir com o André (ponto a validar 2). Detalhes em `notes/discovery.md`.

## Decisões

## D1 — PTP no lugar de D-10 (três PRs)
- Data: 2026-12-22
- Origem: emenda
- Descrição: a spec deixou como alternativa (D-10) usar o pipeline PTP. O André pediu o PTP. O PTP exige branch única; D-10 previa um PR por entrega.
- Opções: A) um PR único no fim, da `feature/video-production` para a `develop` (mais simples com branch única); B) um PR por entrega, abertos da mesma branch ao fim das fases 05, 11 e 19, merge sem squash (mantém a entrega gradual, exige cuidado com o histórico).
- Decisão: proposta A, a confirmar pelo André no portão. As entregas A, B e C viram os pontos de revisão R1–R2, R3–R5 e R6–R10 do RUNBOOK.
- Arquivos afetados: `PLAN.md`, `RUNBOOK.md`, `.claude/specs/video-production.md` (emenda em D-10 depois do portão).

## D2 — Arquivos do pipeline versionados
- Data: 2026-12-22
- Origem: emenda
- Descrição: pergunta obrigatória da abertura (seção 5). O pedido de enviar o plano à branch indica versionar. Conflito: o `fullstack-development/CLAUDE.md:220` diz que pendências do repositório são só issues do GitHub e que não se cria arquivo de pendências no repositório; o PTP prevê `PENDING.md` do pipeline.
- Opções: A) versionado, com `PENDING.md` do pipeline como registro interno, migrado para issues no fechamento (seção 9.3); B) versionado sem itens no `PENDING.md`: cada pendência vira issue na hora (exige autorização para criar issues); C) local (`.git/info/exclude`), sem enviar o plano à branch.
- Decisão: proposta A, a confirmar pelo André.
- Arquivos afetados: `PLAN.md`, `PENDING.md`.

## D3 — Testes estáticos e de hooks em `video-production/tests/`
- Data: 2026-12-22
- Origem: emenda
- Descrição: a spec diz que os CTs estáticos e de hooks são scripts bash, mas não diz onde ficam. Sem arquivos de teste, o `check-assertions.sh` não tem o que proteger.
- Opções: A) `video-production/tests/run.sh` + `tests/lib.sh` (auxiliares `assert` e `must_fail`) + `tests/test-*.sh`; B) testes dentro de `scripts/`.
- Decisão: proposta A (o padrão `*/tests/*` é reconhecido pelo `check-assertions.sh`; `pipeline-common.sh`, `is_test_file`). Acrescentar `tests/` em "Arquivos esperados" da spec.
- Arquivos afetados: `.claude/specs/video-production.md`, fases 01 a 19.

## D4 — Ferramentas de prova do pipeline em `tools/`
- Data: 2026-12-22
- Origem: emenda
- Descrição: os CTs de ponta a ponta passam com 2 de 3 execuções do `skill-creator`; isso precisa de um agregador executável que leia o estado gravado nos workspaces.
- Opções: A) ferramentas em `.pipelines/video-production/tools/` (`check-e2e.sh`, `check-skill-evidence.sh`, `smoke-router.sh`, `check-router-eval.sh`, `smoke-coexist.sh`), escritas nas fases 01, 02 e 16; B) acrescentá-las a `video-production/scripts/`.
- Decisão: proposta A (não mudam o plugin entregue).
- Arquivos afetados: fases 01, 02, 16.

## D5 — Casos de recurso ausente por skill (CT-39 a CT-42)
- Data: 2026-12-22
- Origem: emenda
- Descrição: RF-18 exige alternativa quando falta filtro ou encoder, mas só o CT-18 testa isso. O PTP exige uma prova de caminho de falha por entregável.
- Opções: A) acrescentar CT-39 (`audio` sem `arnndn` → `afftdn`), CT-40 (`quality` sem `vidstab` → `deshake` com aviso), CT-41 (`captions` sem libass → faixa `mov_text` com aviso), CT-42 (`motion-graphics` sem `drawtext` → Pillow), com FFmpeg falso; B) cobrir só por leitura da skill.
- Decisão: proposta A.
- Arquivos afetados: `.claude/specs/video-production.md` (tabela de CTs), fases 08, 09, 10, 14.

## D6 — Número de prompts por skill (CA-12)
- Data: 2026-12-22
- Origem: emenda
- Descrição: CA-12 pede 2 a 3 prompts por `evals.json`, mas `cutting` tem 4 CTs de ponta a ponta (CT-4, CT-5, CT-6, CT-38) e `export` também (CT-12, CT-13, CT-14, CT-25); com D5, `captions`, `audio`, `quality` e `motion-graphics` chegam a 3.
- Opções: A) CA-12 passa a "2 a 5 prompts"; B) CTs extras em um segundo arquivo `evals-ct.json`.
- Decisão: proposta A.
- Arquivos afetados: `.claude/specs/video-production.md` (CA-12), `tools/check-skill-evidence.sh`.

## D7 — CT-23 na homologação; CT-24 automatizado
- Data: 2026-12-22
- Origem: emenda
- Descrição: o PTP só aceita prova manual na fase de homologação. CT-23 (parar após 3 correções) é manual na spec; CT-24 (disparo) é "manual (registro)", mas o comando de disparo é executável.
- Opções: A) CT-23 vai para a fase 19 com prova manual; CT-24 vira prova por `tools/check-router-eval.sh` (≥ 80% positivos, 0 negativos) na fase 16; B) manter como na spec e marcar as fases 15 e 16 como homologação.
- Decisão: proposta A.
- Arquivos afetados: fases 15, 16, 19.

## D8 — CT-18 dividido entre as fases 04 e 07
- Data: 2026-12-22
- Origem: emenda
- Descrição: CT-18 testa duas coisas: FFmpeg 6.0 (aviso de versão, `video-base`) e FFmpeg 9.0 sem `whisper` (caminho Python, `transcription`).
- Decisão: proposta: caso `ct-18-version` na fase 04 e `ct-18-whisper` na fase 07; o CT-18 conta como provado quando os dois passam.
- Arquivos afetados: fases 04, 07.

## D9 — `video-base` mínima na fase 01
- Data: 2026-12-22
- Origem: emenda
- Descrição: o menor recorte que valida a arquitetura é router registrado → `Read` por caminho aprovado pelo hook → skill base. Sem uma skill em disco, o `validate-router.sh` e a fumaça não provam a cadeia.
- Decisão: proposta: a fase 01 cria `skills/base/video-base/SKILL.md` só com a checagem do FFmpeg; a fase 04 completa a skill pelo fluxo do `skill-creator`.
- Arquivos afetados: fases 01, 04.

## Riscos e pontos a validar

Riscos:
- R1 — Estação sem `whisper`, `espeak-ng` e `faster-whisper`: F11, CA-6 com fala real e CT-26 dependem de instalação ou do ambiente real.
- R2 — Volume das execuções de ponta a ponta: cerca de 30 casos × 3 execuções × com e sem skill × 2 iterações (~360 execuções). Tokens não medidos. Mitigação: o `without_skill` roda 1 vez por caso na iteração 2, se o André aprovar (ponto 5).
- R3 — Disparo do router instável (CA-10 pede ≥ 80%); mitigado pela fase 16 com o `run_loop`.
- R4 — 16 premissas da spec estão marcadas "não conferido" (`.claude/specs/video-production.md:111-126`); cada uma é conferida no pré-voo da fase que a usa (ver `notes/coverage-matrix.md`, coluna "Premissa a conferir").
- R5 — `claude plugin eval` dentro de `video-production/` carregar só esse plugin e o grader aceitar filtrar pela skill: não conferido; pré-voo das fases 01 e 16.
- R6 — Scripts do `skill-creator` com skills aninhadas lidas por caminho: não conferido; pré-voo da fase 06 (molde).

Pontos a validar com o André antes do portão:
1. A divisão em 19 fases (seção 4.3 do PTP).
2. Onde roda a Etapa 2 (este ambiente na nuvem ou a máquina dele) e qual é o ambiente real para as fases 05 e 19 (sistema, versão do FFmpeg, vídeos reais de teste fora do git).
3. PR único no fim ou um por entrega (D1).
4. Arquivos do pipeline versionados e o conflito com a regra de pendências (D2).
5. Modo assistido, teto de delta de 2500 linhas por fase e a tabela de autorização, incluindo as instalações previstas.
6. Emendas propostas à spec (D3, D5, D6, D7, D8) e o público-alvo em aberto (D-8 da spec).

Trocas de modo: nenhuma.
