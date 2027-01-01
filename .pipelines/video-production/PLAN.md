# PLAN — video-production

Pipeline: PTP
Aberto em: 2026-12-22
Versionamento: versionado
Modo: autônomo (exceções assistidas: fases 05, 06, 16, 19 e 20; D28)
Teto de gasto: sem gasto externo
Teto de delta: 2500 linhas
Git: repositório
Ambiente da Etapa 2: nuvem (Claude Duet) nas fases 01 a 15, 17 e 18, sem instalar nada; computador do André nas fases 16, 19 e 20 (D10, D11, D27)
Branch de trabalho: feature/video-production (principal: develop; nada é feito na develop nem na main)
Base: 6e995f98bc402c707f1e8f869d060a35ddfdd5c0
Portão: concluído em 2027-01-01
Arquivado em 2027-01-01

> Portão aprovado pelo André em 2026-12-22, com as propostas deste arquivo (D1 a D28), a tabela de autorização, o `RUNBOOK.md`, as specs das fases e os comandos de `Prova:`. Ficam em aberto, sem bloquear a fase 01: o público-alvo (D-8 da spec), o formato da tag (P-003, antes da fase 17) e os vídeos reais (D26, antes da fase 05).

## Objetivo (A → B)

- **Ponto A:** o repositório `RatadoColab/gaten-claude-plugin` tem um único plugin, `fullstack-development`. Não existe nenhuma pasta `video-production/`. A spec aprovada está em `.claude/specs/video-production.md` (commit `e2f3fd4`).
- **Ponto B:** o plugin `video-production` 0.1.0 completo conforme a spec: um router registrado, `video-base` e 9 skills de domínio criadas com o fluxo do `skill-creator`, hooks, scripts de verificação, fixtures sintéticos, comando `new-edit`, evals de disparo e documentação, com os 15 cenários de aceite (CA-1 a CA-15) e os casos de teste da spec provados por comando.
- **Critério de aceite geral:** nenhum CT da matriz `notes/coverage-matrix.md` em `pendente` (42 CTs: provados por script, provados manualmente na homologação ou registrados como não exercitados com motivo), `fullstack-development/` intacto (CA-13) e homologação feita no ambiente real, com o que não foi exercitado listado.

## Referências

- Fonte da verdade: `.claude/specs/video-production.md` (RF, RNF, D-1 a D-20, CA, CT). Em divergência, a spec da fase prevalece sobre este PLAN; a spec da fase não pode contrariar a spec do plugin sem emenda datada nesta e lá.
- Processo: `fullstack-development/pipelines/ptp.md` e `ptp-checklists.md`.
- Padrão de arquitetura copiado: `fullstack-development/` (router, hooks, `validate-router.sh`, `evals/`).
- Fluxo de criação de skills: plugin `skill-creator` (`skill-creator:skill-creator`).
- Fatos levantados na descoberta: `notes/discovery.md`. Matriz A × B: `notes/coverage-matrix.md`.

## Tabela de autorização (aprovada no portão de 2026-12-22)

| Autorizado | Limite |
|---|---|
| Commits locais na `feature/video-production` | Um por fase (mais os de correção de revisão), padrão `video-production: fase N - <tema>`, depois dos testes; `wip:` antes de pausar |
| `git push` da `feature/video-production` | Só nas fases assistidas, ao fechar a fase e depois de cada commit `wip:` (D12), e ao fim de uma sequência autônoma com o ok do André; nunca durante a sequência autônoma (seção 6.3) nem com `--force` |
| Escrita em arquivos do repositório | Só em `video-production/`, `.pipelines/video-production/`, `.claude-plugin/marketplace.json` (acrescentar a entrada), `.gitignore` (acrescentar 3 linhas), `README.md` da raiz (fases 17 e 19, só acréscimos) e `.claude/specs/video-production.md` (só as emendas aprovadas no portão: D1, D3, D5, D6, D7, D14, D25) |
| Escrita fora do repositório, na nuvem | Diretórios temporários (`mktemp -d`) e `/mnt/project-files/video-production/` (workspaces, revisões estáticas, vídeos reais; D12, D14) |
| Escrita fora do repositório, no computador do André | Diretórios temporários, `~/.cache/video-production/` (modelos, fase 20) e o comando temporário que o `run_loop` grava em `.claude/commands/` do projeto, removido ao fim (fase 16) |
| Instalação de pacotes e download de modelos | Nenhuma por padrão; cada uma pedida ao André com nome, tamanho e destino (D-12 da spec). Na nuvem: nenhuma (D27). No computador do André: o que faltar para as fases 16 e 19 (FFmpeg, `python3`, `skill-creator`) e, na fase 20, FFmpeg 8.x/9.x com `whisper`, `espeak-ng`, `faster-whisper` e o modelo `small`, cada um pedido no pré-voo. Emenda de 2027-01-01 (D91): FFmpeg 7.1, 8.1 e 9.x do conda-forge na nuvem, em pasta isolada, com o ok do André |
| Configuração do Claude Code do André | Instalar o marketplace local da branch (fase 16) e desinstalar antes do passo do README (fase 19), cada vez com pedido explícito |
| Remoções de código nomeadas | Nenhuma (o trabalho só cria arquivos) |
| `fullstack-development/` | Vedado: nenhuma alteração (restrição da spec, CA-13, D13) |
| PR, merge, bump de versão, tag, issues no GitHub | Não autorizados: só a pedido do André |
| Gasto externo | Nenhum. Tokens: não medido |
| Enfraquecer oráculo | — motivo: nenhum caminho autorizado |
| Corrigir oráculo | `video-production/tests/test-fake-ffmpeg.sh` — motivo: o FFmpeg 8.1 acrescenta uma linha à resposta de filtro inexistente (emenda de 2026-12-31, D77); `video-production/tests/test-new-edit-frontmatter.sh` — motivo: D-17 sem `Write` e `Edit`, por escolha do André (emenda de 2026-12-31, D79); `video-production/tests/test-evals-values.sh` — motivo: `dnf` no check do `ca-09` (emenda de 2026-12-31, D83); no mesmo arquivo, `ass=` como palavra inteira no check do `ct-41` (emenda de 2026-12-31, D85); `video-production/tests/test-screen-recording.sh` — motivo: `30` e `30/1` são o mesmo fps (emenda de 2027-01-01, D88); `video-production/tests/test-sources.sh` — motivo: no FFmpeg 6.1, a faixa cheia vira limitada na conversão de formato (emenda de 2027-01-01, D91); `video-production/tests/test-screen-recording.sh` — motivo: o FFmpeg 9 desconta o enchimento do AAC (emenda de 2027-01-01, D92) |

## Fases em visão geral

As três entregas da spec (D-10) viram pontos de revisão do pipeline, na mesma branch (D1): A = fases 01–05, B = 06–11, C = 12–20.

| Fase | Objetivo | Escopo | Pronto quando | Revisão | Detalhamento |
|---|---|---|---|---|---|
| 01 | Esqueleto e menor recorte arquitetural | `plugin.json`, marketplace, `.gitignore`, LICENSE, router, `video-base` mínima, hook de leitura, `validate-router.sh`, `check-skills.sh`, `tests/` | CT-1, CT-2, CT-3, CT-21, CT-27 e manifesto validado pelo `claude plugin validate` | high | `phases/01-skeleton.md` |
| 02 | Base de provas | `make-fixtures.sh`, `check-evals.sh` com o esquema de checks, FFmpeg falso, ferramentas do pipeline | CT-30, fixtures F1–F15 conferidos | high | `phases/02-test-harness.md` |
| 03 | Hook `SessionStart` | detecção de vídeos, FFmpeg, filtros e ferramentas, linha de formato fixo | CT-17, CT-19, silêncio de D-16 | high | `phases/03-session-start-hook.md` |
| 04 | Skill `video-base` completa | RF-6, RF-17, RF-18 com o `skill-creator` | CT-31, CA-9, metade "6.0" do CT-18 | high | `phases/04-video-base.md` |
| 05 | Fumaça com vídeos reais (nuvem) | vídeos reais enviados ao projeto, FFmpeg da nuvem | linha do hook e inventário conferidos | none | `phases/05-smoke-real.md` |
| 06 | Skill `cutting` (molde do lote) | RF-7, D-13, D-14, EDL | CT-4, CT-5, CT-6, CT-38 | high | `phases/06-cutting.md` |
| 07 | Skill `transcription` | RF-8, D-12, cache semeado | CT-18, CT-26 (sem motor) | medium | `phases/07-transcription.md` |
| 08 | Skill `captions` | RF-9, regimes tradicional e dinâmico | CT-9, CT-10, CT-11, CT-41 | medium | `phases/08-captions.md` |
| 09 | Skill `audio` | RF-10 | CT-7, CT-8, CT-39 | medium | `phases/09-audio.md` |
| 10 | Skill `quality` | RF-11 | CT-16, CT-36, CT-40 | medium | `phases/10-quality.md` |
| 11 | Skill `export` | RF-15 | CT-12, CT-13, CT-14, CT-25 (metade nuvem) | medium | `phases/11-export.md` |
| 12 | Skill `color` | RF-12 | CT-33 | medium | `phases/12-color.md` |
| 13 | Skill `effects` | RF-13, velocidade e ocultação de dados | CT-15, CT-37 | medium | `phases/13-effects.md` |
| 14 | Skill `motion-graphics` | RF-14, RF-19, D-6, D-19 | CT-20, CT-42 | medium | `phases/14-motion-graphics.md` |
| 15 | Comando `new-edit` | RF-21, RF-22, RF-23, D-17 | CT-22, CT-34, CA-11 | high | `phases/15-new-edit.md` |
| 16 | Disparo do router (computador do André) | fumaça com o plugin carregado, RF-27, RF-28, RNF-1 | CT-24, CT-28, CT-35 | medium | `phases/16-router-trigger.md` |
| 17 | Documentação | RF-31, README da raiz, CHANGELOG | CT-29 | medium | `phases/17-docs.md` |
| 18 | Revisão de segurança | `/security-review` e `security-reviewer` | achados triados por script | high | `phases/18-security.md` |
| 19 | Homologação no computador do André | README seguido na ordem, disparo final, CT-23, CT-32, CT-25 somente leitura | provas locais e manuais | none | `phases/19-homologation-local.md` |
| 20 | Homologação com FFmpeg novo e revisão final (computador do André) | FFmpeg ≥ 8 com `whisper`, `espeak-ng`, `faster-whisper`, F11, iteração `homolog`, dados adversariais, revisão `xhigh` | matriz sem pendente; revisão final triada | xhigh | `phases/20-homologation-ffmpeg.md` |

Pontos de revisão agrupada (modo assistido): `RUNBOOK.md`, tabela "Agrupamento de revisões". As fases 07 a 14 são revisadas nos pontos R4 a R6; a 19 entra na revisão final (R10). No modo autônomo, as fases 07 a 15 têm uma rodada de revisão `high` cada, e a segunda só com achado grave (D43).

## Tabela de status

| Fase | Estado | Data | Commits | Revisão | Gasto |
|---|---|---|---|---|---|
| 01 | concluída | 2026-12-22 | `889a48e`, `76032c3`, `6f873e0` | `xhigh` (autônomo), 2 rodadas: 15 + 14 achados corrigidos (D29) | sem gasto externo; tokens não medido |
| 02 | concluída | 2026-12-22 | `c072eaa`, `dffb974`, `1126b8d` | `xhigh` (autônomo), 2 rodadas: 15 + 15 achados corrigidos (D31) | sem gasto externo; tokens não medido |
| 03 | concluída | 2026-12-22 | `c1cb9f7`, `fae27a9`, `ec5eefd` | `xhigh` (autônomo), 2 rodadas: 15 + 12 achados corrigidos (D33, D34) | sem gasto externo; tokens não medido |
| 04 | concluída | 2026-12-22 | `b80696b`, `fd2b6be`, `49f4f3b`, `eb9922d`, `2b95989` | `xhigh` (autônomo), 2 rodadas: 15 + 15 achados corrigidos (D37, D38); 3 iterações do skill-creator (D35, D36) | sem gasto externo; cerca de 12,5 milhões de tokens em subagentes (executores, graders e análise; sem as revisões) |
| 05 | concluída | 2026-12-31 | `1f13575`, `35612b5`, `ef810d2`; correções em `e20915c` e `92a8654` (D70, D71) | `none` (spec); a ferramenta de prova entra na R10, porque a R3 já passou (D69) | sem gasto externo; nenhum subagente |
| 06 | concluída | 2026-12-22 | `946db47`, `d1951c3`, `81d01b6` | revisão das saídas pelo André (D40, aprovada com o ajuste); `high` da fase com 10 achados (D41) e `high` de integração `Base..HEAD` com 9 achados (D42), todos corrigidos; 5 iterações do skill-creator (D39) | sem gasto externo; cerca de 20 milhões de tokens em subagentes (110 executores, 17 graders e 2 revisões) |
| 07 | concluída | 2026-12-23 | `38a7cf2`, `c7cbbfd`, `2cfada0`, `6f575ec` | `high` (autônomo, D43), 2 rodadas: 10 + 10 achados corrigidos (D45); 2 iterações e 1 confirmação do skill-creator (D44) | sem gasto externo; cerca de 5 milhões de tokens em subagentes (30 executores e 7 graders; sem as 2 revisões) |
| 08 | concluída | 2026-12-23 | `80c3899`, `3afa64d`, `46ea33d` | `high` (autônomo, D43), 1 rodada: 10 achados corrigidos (D47); 2 iterações e 1 confirmação do skill-creator (D46) | sem gasto externo; cerca de 9 milhões de tokens em subagentes (50 executores e 11 graders; sem a revisão) |
| 09 | concluída | 2026-12-23 | `8618dc0`, `c3a8f59`, `17016a4` | `high` (autônomo, D43), 1 rodada: 10 achados corrigidos (D49); 2 iterações e 1 confirmação do skill-creator (D48) | sem gasto externo; cerca de 5 milhões de tokens em subagentes (30 executores e 6 graders; sem a revisão) |
| 10 | concluída | 2026-12-23 | `da2f7c0`, `3d96b0d`, `49cf23d` | `high` (autônomo, D43), 1 rodada: 10 achados corrigidos (D51); 2 iterações e 1 confirmação do skill-creator (D50) | sem gasto externo; cerca de 5,7 milhões de tokens em subagentes (30 executores e 7 graders; sem a revisão) |
| 11 | concluída | 2026-12-24 | `4448f43`, `26505b6`, `f392096` | `high` (autônomo, D43), 1 rodada: 10 achados corrigidos (D53); 2 iterações e 1 confirmação do skill-creator (D52) | sem gasto externo; cerca de 7,7 milhões de tokens em subagentes (40 executores, 7 graders e 1 analyzer; sem a revisão) |
| 12 | concluída | 2026-12-24 | `dd81204`, `d2125ae`, `2caaafe` | `high` (autônomo, D43), 1 rodada: 10 achados corrigidos (D55); 2 iterações e 1 confirmação do skill-creator (D54) | sem gasto externo; cerca de 5,3 milhões de tokens em subagentes (30 executores, 7 graders e 1 analyzer; sem a revisão) |
| 13 | concluída | 2026-12-24 | `10c0736`, `f3bfc62`, `d7fffbe` | `high` (autônomo, D43), 1 rodada: 9 achados corrigidos (D57); 2 iterações e 1 confirmação do skill-creator (D56) | sem gasto externo; cerca de 7,5 milhões de tokens em subagentes (40 executores, 9 graders e 1 analyzer; sem a revisão) |
| 14 | concluída | 2026-12-25 | `81c76f1`, `0e0b07d`, `64645b2` | `high` (autônomo, D43), 1 rodada: 10 achados corrigidos (D59); 2 iterações e 1 confirmação do skill-creator (D58) | sem gasto externo; cerca de 6,1 milhões de tokens em subagentes (31 executores e 7 graders; sem a revisão) |
| 15 | concluída | 2026-12-25 | `66cc214`, `6cf4768`, `6a3c169` | `high` (autônomo, D43), 1 rodada: 10 achados corrigidos (D61); 2 iterações e 1 confirmação do skill-creator (D60) | sem gasto externo; cerca de 7,8 milhões de tokens em subagentes (40 executores e 7 graders; sem a revisão) |
| 16 | concluída | 2026-12-30 | `3952906`, `09b1550`, `7a4913a` | `medium` (R8), 1 rodada: 2 importantes, 1 anterior à fase e 4 menores, todos corrigidos; `run_loop` com 3 iterações, `description` mantida; P-007 corrigida (D62) | sem gasto externo; medição do disparo e `run_loop` consumiram o limite de 5 horas |
| 17 | concluída | 2026-12-30 | `bc6b4df`, `c30d654` | `high` (autônomo), 1 rodada: 5 importantes e 5 menores, nenhum alto, todos corrigidos (D64) | sem gasto externo; tokens não medido |
| 18 | concluída | 2026-12-31 | `20d2708`, `80ee3a3` | `/security-review` e `security-reviewer`: nenhum crítico ou alto, 5 médios, 7 baixos, 3 informativos (D65); `high` no commit de correção, 1 rodada: 10 achados, nenhum alto, todos corrigidos (D66) | sem gasto externo; tokens não medido |
| 19 | concluída (CT-23 e CT-32 não exercitados, D76) | 2026-12-31 | `d7a3723`, `6cbf2f5`, `3721323`, `ad34584`, `d29fc69`, `c0a9521`, `4f6c358`, `546d054`, `d9f9794` | `none` (spec); o código de D74 e D75 entra na R10 | sem gasto externo; tokens não medido (disparo, convivência e provas manuais no limite do plano) |
| 20 | concluída | 2027-01-01 | `8d906e4`, `065bc2c`, `af35a88`, `89a91fd`, `8ce7351`, `6cb4d40`, `d6f9c82`, `13ecf07`, `2be109a`, `7c82070`, `3ffbe60`, `68065df`, `cc89a0a`, `28ee126`, `2fbf98c` | `xhigh`, `/security-review`, `security-reviewer` e `release-review`, 2 rodadas (D79 a D82); `high` no código posterior, 1 rodada: 5 achados, todos corrigidos (D89) | sem gasto externo; tokens não medido (82 execuções, 11 avaliadores e 6 repetições no limite do plano) |

## Pré-voo do pipeline inteiro (2026-12-22, estação = este container na nuvem)

- FFmpeg 6.1.1 (Ubuntu 24.04.5), com `libass`, `libfreetype`, `libvidstab`, `libzimg`, `arnndn`, `libx264`, `libx265`, `libsvtav1`; **sem** o filtro `whisper` (exige ≥ 8.0). Atende o mínimo de D-11, não a pré-condição da spec (FFmpeg ≥ 8.0).
- Ausentes: `espeak-ng`, `auto-editor`, `scenedetect`, `faster_whisper`, `whisperx`. Presentes: Python 3 com Pillow, `jq`, `claude` com `plugin eval`, `skill-creator`.
- Consequência: F11 (fala), CT-26 e o caminho do filtro `whisper` não rodam na estação sem instalação. Entram como "não exercitado da estação" e prova obrigatória da homologação (fase 19), salvo se o André autorizar as instalações.
- `claude -p` não autentica na nuvem ("Claude Code isn't signed in inside this container"), então `claude plugin eval`, o `run_loop` do `skill-creator` e qualquer fumaça com o plugin carregado não rodam aqui (D11). `claude plugin validate` roda.
- O container da nuvem é recriado depois de um tempo parado: o clone e os workspaces se perdem (D12).
- Execução na nuvem decidida pelo André em 2026-12-22 (D10). Detalhes em `notes/discovery.md`.

## Decisões

As decisões marcadas "proposta" foram aprovadas pelo André no portão de 2026-12-22 (resposta "Aprovar" à proposta final).

## D1 — PTP no lugar de D-10 (três PRs)
- Data: 2026-12-22
- Origem: emenda
- Descrição: a spec deixou como alternativa (D-10) usar o pipeline PTP. O André pediu o PTP. O PTP exige branch única; D-10 previa um PR por entrega.
- Opções: A) um PR único no fim, da `feature/video-production` para a `develop` (mais simples com branch única); B) um PR por entrega, abertos da mesma branch ao fim das fases 05, 11 e 20, merge sem squash (mantém a entrega gradual, exige cuidado com o histórico).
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
- Opções: A) ferramentas em `.pipelines/video-production/tools/` (`check-e2e.sh` e `check-skill-evidence.sh` na fase 02, `check-real-hook.sh` na 05, `smoke-router.sh`, `check-router-eval.sh` e `smoke-coexist.sh` na 16, `check-root-readme.sh` na 17, `check-triage.sh` na 18), com os testes em `tools/tests/test-tools.sh`; B) acrescentá-las a `video-production/scripts/`.
- Decisão: proposta A (não mudam o plugin entregue).
- Arquivos afetados: fases 02, 05, 16, 17, 18.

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
- Opções: A) CT-23 vai para a fase 19 (homologação no computador do André) com prova manual; CT-24 vira prova por `tools/check-router-eval.sh` (≥ 80% positivos, 0 negativos) na fase 16; B) manter como na spec e marcar as fases 15 e 16 como homologação.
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

## D10 — Etapa 2 na nuvem
- Data: 2026-12-22
- Origem: emenda
- Descrição: pergunta da abertura sobre o ambiente de teste.
- Decisão: a execução roda na nuvem (Claude Duet); decidido pelo André. Ajustada por D27.
- Arquivos afetados: `PLAN.md`, `RUNBOOK.md`, fases 05, 19 e 20.

## D11 — O que só roda no computador do André
- Data: 2026-12-22
- Origem: emenda
- Descrição: na nuvem o `claude -p` não tem login, então o disparo real do router (CT-24, CA-10), a convivência com o `fullstack-development` (CT-35, CA-14), o `run_loop` (RF-28) e a fumaça com o plugin carregado não podem ser provados aqui. CT-32 (macOS ou Git Bash) e o procedimento do README também pedem a máquina de quem usa.
- Opções: A) a fase 16 e as provas locais da 19 rodam numa sessão no computador do André (sessão local do Claude Code ou Remote Control), com os resultados commitados; B) o André roda os scripts e envia os resultados; C) simular o disparo com subagentes (não mede o disparo real; não recomendado).
- Decisão: proposta A, a confirmar pelo André.
- Arquivos afetados: fases 01, 16, 19, 20.

## D12 — Estado do trabalho na nuvem
- Data: 2026-12-22
- Origem: emenda
- Descrição: o container é recriado depois de um tempo parado; só o git remoto e a pasta do projeto sobrevivem.
- Decisão: proposta: cada sessão clona a branch; `make-fixtures.sh` regenera os fixtures no início; `video-production/evals/workspaces/` é um link para `/mnt/project-files/video-production/workspaces/`, e as mídias de saída de uma fase são apagadas depois do fechamento (ficam os JSON de nota e o `benchmark.json`); push ao fechar cada fase e commit `wip:` com push antes de pausar.
- Arquivos afetados: `RUNBOOK.md`, tabela de autorização.

## D13 — Invariantes e CA-13 não cedem
- Data: 2026-12-22
- Origem: review-spec
- Descrição: a seção 4.5 exige via de exceção pré-declarada para cada invariante.
- Decisão: proposta: as 3 invariantes da spec e o CA-13 (nada muda em `fullstack-development/`) não têm exceção neste pipeline; mudança só por emenda da spec aprovada pelo André; correção do `fullstack-development` (P-001) vai em PR separado.
- Arquivos afetados: todas as fases (linha Compatibilidade).

## D14 — `.gitignore` sem barra final e vídeos reais fora do repositório
- Data: 2026-12-22
- Origem: review-spec
- Descrição: uma regra com barra final não ignora o link simbólico dos workspaces (D12), e o `git add -A` da medição de delta o commitaria. Vídeos reais dentro do repositório também seriam pegos.
- Decisão: proposta: as 3 linhas do `.gitignore` sem barra final (emenda pequena em "Arquivos esperados" da spec); vídeos reais em `/mnt/project-files/video-production/real-samples/`; critério "nenhuma mídia no git" em toda fase.
- Arquivos afetados: fases 01 a 20, `RUNBOOK.md`.

## D15 — Clone com a `develop` e CA-13 pelo ponto de saída
- Data: 2026-12-22
- Origem: review-spec
- Descrição: `git clone --depth N -b <branch>` implica `--single-branch`, sem `origin/develop`, e a prova do CA-13 sairia com 128. Comparar com a ponta da `develop` também acusaria falso quando ela avançar.
- Decisão: o início de sessão busca a `develop` (`git fetch --depth 50 origin develop:refs/remotes/origin/develop`) e a prova usa `git diff --quiet "$(git merge-base origin/develop HEAD)" -- fullstack-development/`.
- Arquivos afetados: `RUNBOOK.md`, fases 01 a 20.

## D16 — Executor das execuções de ponta a ponta
- Data: 2026-12-22
- Origem: review-spec
- Descrição: um executor que recebe a spec da fase vê os valores esperados e contamina o teste; um executor sem usuário para no plano (a `video-base` pede aprovação); a saída precisa de lugar fixo.
- Opções da linha de base `without_skill`: A) sem o plugin (mede o plugin inteiro); B) router e `video-base` sem a skill de domínio.
- Decisão: proposta: prompt do executor fixo no RUNBOOK (tarefa, caminhos das skills, caminho do vídeo, frase de pré-aprovação; nunca a spec nem os `checks`); projeto = `run-K/`, vídeo em `run-K/inputs/`, saídas em `run-K/inputs/edit/`, resposta final em `run-K/outputs/response.md`; linha de base A; a frase de pré-aprovação vale em todas as fases menos a 15, onde a resposta simulada é "não" ou "sim" conforme o caso.
- Arquivos afetados: `RUNBOOK.md`, fases 04, 06 a 15.

## D17 — FFmpeg falso que recusa de verdade
- Data: 2026-12-22
- Origem: review-spec
- Descrição: um falso que só esconde a listagem deixa o filtro "ausente" funcionar, e CT-18 e CT-39 a CT-42 passariam em falso. O `PATH` também não persiste entre chamadas do executor.
- Opções de entrega ao executor: A) o prompt informa o caminho do FFmpeg deste ambiente como fato ("use `PATH=<dir>:$PATH` em todo comando"); B) rodar esses casos no computador do André com `claude -p` e `PATH` controlado; C) aceitar cobertura por leitura e revisão.
- Decisão: proposta A; o falso sai 1 com `No such filter` ao usar item oculto e registra as chamadas em `run-K/fake-ffmpeg.log`, o que também prova qual filtro foi usado.
- Arquivos afetados: fases 02, 04, 07 a 10, 13, 14.

## D18 — Esquema e tipos extras de `checks`
- Data: 2026-12-22
- Origem: review-spec
- Descrição: os tipos mínimos de RF-25 não medem CT-6 (pausas), CA-15 (pico nas junções), CT-41 (codec da legenda), CT-13 (duas dimensões e proporção), o regime dinâmico e os avisos na resposta.
- Decisão: proposta: tipos extras `silence_gaps`, `junction_peaks`, `scodec`, `dims` com lista, `aspect_delta`, `ass_dynamic`, `file_exists`, `file_contains`, `fake_log_contains` e `fake_log_absent`; `mean_color_delta` definido como média por pixel de |Δ|; contagem de texto por caracteres. Esquema na fase 02.
- Arquivos afetados: fases 02 e de skill.

## D19 — Oráculo literal aprovado no portão
- Data: 2026-12-22
- Origem: review-spec
- Descrição: os valores esperados morariam só no `evals.json` escrito na própria fase, e o primeiro item do escopo ("todos os itens do RF") não tinha prova.
- Decisão: cada fase de skill traz a tabela "Casos e valores esperados" e a lista "Termos obrigatórios"; `tests/test-evals-values.sh <skill>` compara o `evals.json` com a tabela e `tests/test-skill-content.sh <skill>` exige os termos.
- Arquivos afetados: fases 04, 06 a 15.

## D20 — `source_unchanged` em todo caso e graders do router por nome
- Data: 2026-12-22
- Origem: review-spec
- Descrição: a invariante 1 só era checada em 2 casos; no computador do André, o `fullstack-development` instalado poderia disparar nos negativos e reprovar o grader.
- Decisão: `check-skill-evidence.sh` reprova caso com vídeo de entrada sem `source_unchanged`; os graders do router usam `input_match` com o nome `video-production-router`, como `fullstack-development/evals/router-neg-pipeline-cicd/graders/not-fired.md`.
- Arquivos afetados: fases 02, 16 e de skill.

## D21 — Homologação em duas fases
- Data: 2026-12-22
- Origem: review-spec
- Descrição: uma fase única de homologação não rodaria o `check-proofs --run` inteiro em nenhuma das máquinas.
- Opções: A) fase 19 (instalação, disparo e provas manuais) e fase 20 (FFmpeg novo, iteração `homolog` e revisão final), as duas no computador do André depois de D27; B) uma fase só de homologação local.
- Decisão: proposta A: cada fase cabe numa sessão e a 19 precisa de uma configuração do Claude Code sem o plugin, que a 20 não precisa.
- Arquivos afetados: fases 19 e 20, matriz.

## D22 — CT-25 dividido
- Data: 2026-12-22
- Origem: review-spec
- Descrição: a sessão da nuvem roda como root, e `chmod` não impede a escrita.
- Decisão: proposta: a metade "nome especial" (F15) roda na fase 11, na nuvem; a metade "pasta somente leitura" roda na fase 19, como usuário comum.
- Arquivos afetados: fases 11 e 19.

## D23 — Cache semeado no lugar do motor de transcrição
- Data: 2026-12-22
- Origem: review-spec
- Descrição: CT-26 e CA-11 dependeriam de um motor instalado na fase 07.
- Decisão: proposta: o caso semeia `edit/transcripts/` com um JSON nomeado pelo SHA-256 do fixture e prova o reuso sem motor; o motor real é provado na fase 20.
- Arquivos afetados: fases 07, 15, 20.

## D24 — README da raiz sem bump
- Data: 2026-12-22
- Origem: review-spec
- Descrição: o PTP (seção 6.6) só atualiza README com bump; a restrição da spec (`.claude/specs/video-production.md:139`) manda acrescentar o plugin ao README da raiz.
- Decisão: a restrição da spec prevalece; só acréscimos, provados por `check-root-readme.sh`.
- Arquivos afetados: fase 17.

## D25 — Extensões de vídeo em qualquer caixa
- Data: 2026-12-22
- Origem: review-spec
- Descrição: celulares gravam `.MOV` e `.MP4`; a spec lista as extensões em minúsculas.
- Opções: A) busca com `-iname` (emenda em RF-16); B) só minúsculas.
- Decisão: proposta A.
- Arquivos afetados: fase 03, `.claude/specs/video-production.md` (RF-16).

## D26 — Fase 05 sem vídeos reais
- Data: 2026-12-22
- Origem: review-spec
- Descrição: a fase 05 (e os dados adversariais da fase 20) usam vídeos reais; o André disse que não tem vídeos de exemplo. Os fixtures sintéticos já cobrem VFR (F9) e rotação (F10), mas não o que só vídeo de câmera ou gravador de tela mostra (metadados de celular, VFR irregular de verdade, codecs variados).
- Opções: A) o André grava dois clipes de uns 10 s (um no celular, um com o gravador de tela) e envia ao projeto antes da fase 05; B) baixar 2 clipes de domínio público ou com licença Creative Commons clara (ex.: Wikimedia Commons), fora do git, com aprovação do download; C) pular a fase 05 e registrar como "não exercitado", contando só com F9 e F10.
- Decisão: proposta A; se não for possível, B. Sem vídeo na hora da fase 05, ela é adiada e roda antes da fase 20.
- Arquivos afetados: fases 05, 06, 20.

## D27 — Nada instalado na nuvem
- Data: 2026-12-22
- Origem: emenda
- Descrição: o André pediu para rodar na nuvem só as fases que não precisam de `espeak-ng`, FFmpeg mais novo ou `faster-whisper`, e as que precisam no computador dele. Só a fase 20 precisa delas: a 02 gera F11 só se houver `espeak-ng` (sem ele, fica "pulado"); as fases 08 e 15 usam a alternativa sem fala (JSON de exemplo e cache semeado); a 05 roda com o FFmpeg 6.1 da nuvem; a 07 prova o cache sem motor (D23).
- Decisão: decidido pelo André: nuvem nas fases 01 a 15, 17 e 18, sem instalação; computador do André nas fases 16, 19 e 20; as instalações acontecem lá, na fase 20.
- Arquivos afetados: `PLAN.md`, `RUNBOOK.md`, fases 02, 05, 07, 20.

## D28 — Modo autônomo nas fases da nuvem
- Data: 2026-12-22
- Origem: emenda
- Descrição: o André pediu o modo autônomo.
- Decisão: decidido pelo André: modo global autônomo; fases 05 (vídeos), 06 (molde, para ele ver as primeiras saídas), 16, 19 e 20 (computador dele) com `Modo: assistido`. Sequências previstas: 01 a 04; parada na 06 (a 05 é adiada se não houver vídeos, D26); 07 a 15; parada na 16; 17 e 18; depois 19 e 20. No autônomo não há push (seção 6.3): os commits ficam locais e o push é pedido ao André em cada parada. Revisão por fase, um nível acima do da spec; sem a revisão humana das saídas do `skill-creator`, exceto na fase 06. Emenda de 2026-12-23 (D43, pedido do André): a sequência 07 a 15 roda em sessões de uma ou duas fases, cada uma terminando numa parada com pedido de push, e a fase 15 tem revisão `high`, sem o degrau a mais.
- Arquivos afetados: `PLAN.md`, `RUNBOOK.md`, fase 06.

## D29 — Achados da revisão da fase 01
- Data: 2026-12-22
- Origem: code-review
- Descrição: a revisão `xhigh` da fase 01 (modo autônomo, `high` + 1) trouxe 15 achados, todos introduzidos pela fase: exclusão `*-workspace` pelo caminho absoluto no `check-skills.sh`; CRLF no Windows; ponteiro para reference de outra skill; raiz Windows no hook; `sed` sem `jq` pegando outro `file_path`; links simbólicos sob `skills/`; SKILL.md ilegível passando; teste da raiz relativa sem efeito; `must_fail` aceitando qualquer código; linha da tabela com espaços extras ou aninhada; cerca de código mais longa; comparação com a ponta da `develop`; link criado no checkout pelo teste; detector de bash 4+ incompleto; cópia inteira do plugin no teste de validação.
- Opções: A) corrigir todos, com teste que falha sem a correção; B) corrigir só os 4 importantes.
- Segunda rodada (foco no commit de correção `76032c3`): 14 achados, 3 importantes, todos corrigidos com teste: o hook agora falha fechado quando a pasta não existe, rejeita `:`, nome terminado em ponto ou espaço e workspace em qualquer caixa (também pelo caminho real), remove o CR do `jq.exe` e não aceita caminho `/c/...` quando a raiz é `C:\...`; o `check-skills.sh` resolve `${CLAUDE_PLUGIN_ROOT}/skills/...` pela raiz das skills e reprova ponteiro com `..` (o hook não aprova caminho com `..`); `fails_with` recusa código não numérico; testes com controle positivo, CRLF portátil e `core.excludesFile=/dev/null`.
- Decisão: A (decidido no modo autônomo). Para o Windows, o hook converte `C:\...` e `C:/...` para `/c/...` só quando a raiz ou o caminho têm letra de unidade; a confirmação real fica no CT-32 (fase 19). `video-production/.gitattributes` fixa LF em `*.sh`, `*.md` e `*.json`. O `test-packaging.sh` compara a entrada do `fullstack-development` com o ponto de saída da `develop` (`git merge-base`), como D15, e testa o link dos workspaces num repositório temporário. Novo auxiliar `fails_with <código>` em `tests/lib.sh` para as verificações negativas.
- Arquivos afetados: `video-production/hooks/allow-skill-read.sh`, `scripts/check-skills.sh`, `scripts/validate-router.sh`, `.gitattributes`, `tests/*.sh`; emendas nas fases 01, 04, 06 e 19.

## D30 — Detalhes de implementação da base de provas (fase 02)
- Data: 2026-12-22
- Origem: implementação
- Descrição: a spec da fase 02 deixa abertos alguns detalhes que as fases de skill usam.
- Decisão (modo autônomo, opção mais simples que mantém o oráculo):
  - `check-evals.sh`: "pasta vazia" (sai 2) é o argumento vazio; uma pasta `edit/` que não existe é válida (`file_absent` passa, `file_exists` reprova, `../../outputs/response.md` é resolvido sem ela), porque o caso `ca-09` exige que nada seja criado. Erro interno de um check sai 2. `dims` usa as dimensões codificadas (sem aplicar rotação). `mean_color_delta` compara o quadro do meio reduzido a 160×90 e passa com média ≥ `min`. `silence_gaps` procura a pausa que começa até `window` (padrão 1 s) de `near` e aceita `count` opcional. `junction_peaks` mede o pico de cada janela e reprova a que passa das duas vizinhas por mais de `max_db`.
  - `make-fake-ffmpeg.sh`: a versão `ausente` cria uma pasta que, usada sozinha como `PATH`, tem todas as ferramentas menos `ffmpeg` e `ffprobe` (caso `ca-09` da fase 04).
  - `check-e2e.sh`: execução pulada é marcada por `run-K/skipped.txt`; o `checks.txt` termina com `# exit=<código>`; são exigidas 3 execuções.
  - `iteration-log.md`: seções `## Iteração <N> — <data>` com `- Taxa com o plugin: <x>%` e `- Taxa sem o plugin: <y>%` (formato no cabeçalho de `check-skill-evidence.sh`).
  - `make-fixtures.sh [--out <pasta>] [--force] [F1 ...]`: tons por `aevalsrc` (precisão de amostra nas pausas), F5 em 4:4:4 (4:2:0 não aceita dimensão ímpar), F14 com trechos de 1,0 s (44,2 s), F8 com `random()` semeado com 1 e 2.
- Arquivos afetados: `video-production/scripts/check-evals.sh`, `make-fixtures.sh`, `tests/fakes/make-fake-ffmpeg.sh`, `.pipelines/video-production/tools/`.

## D31 — Achados da revisão da fase 02
- Data: 2026-12-22
- Origem: code-review
- Descrição: a revisão `xhigh` da fase 02 trouxe 15 achados (11 importantes), todos introduzidos pela fase: `junction_peaks` não via corte seco num tom (o pico da amostra não muda) e perdia estalo na fronteira de duas janelas; `av_drift` e `duration` por faixa liam o contêiner em MKV; o FFmpeg falso respondia `-h filter=X` diferente do real, deixava passar filtro com `@nome` ou em arquivo de script e encoder escolhido pelo nome do codec, não gravava o log sem a variável de ambiente e mostrava a versão real no banner; `check-e2e.sh` reescrevia o `checks.txt` depois da limpeza, contava mais de 3 execuções e saía 0 sem casos; `silence_gaps` usava a mesma pausa para duas expectativas; `srt_rules` reprovava 2 quadros truncados em milissegundos; tipos de campo sem validação; `file_absent` não via arquivo oculto.
- Opções: A) corrigir todos, com teste que falha sem a correção; B) corrigir só os importantes.
- Decisão: A (modo autônomo). `junction_peaks` mede o pico de cada janela de 20 ms depois de um passa-alta de 3 kHz (3 estágios), com piso de −40 dBFS, compara cada janela com as que estão a 2 e 3 janelas de distância e ignora a primeira e a última (emenda no *Método* da fase 02). O FFmpeg falso responde `-h filter=X` e `-h encoder=X` como o FFmpeg 6.1 (mensagem na saída padrão, código 0) e recebe o caminho do log como 5º argumento (emenda nos *Entregáveis* da fase 02 e no RUNBOOK). Limite registrado: o encoder padrão de um contêiner não é conferido pelo falso (os encoders ocultos dos casos são `libx265` e `libsvtav1`, que nenhum contêiner usa como padrão).
- Segunda rodada (foco no commit `dffb974`): 15 achados, 8 importantes, todos corrigidos com teste. O falso mostra o banner falso também nas listagens, esconde o encoder oculto em `-h encoder=<codec>`, `-codecs` (sem a flag E quando não sobra encoder) e `ffprobe -show_program_version`, aceita qualquer nome de instância depois de `@` e só aplica a recusa de encoder às opções de saída (depois do último `-i`). `check-evals.sh`: duração de faixa em MKV contada do início (que é negativo com AAC), intervalo da legenda com tolerância só para o truncamento em milissegundos, `silence_gaps` com emparelhamento máximo, `silencedetect` sem exigir a duração da faixa, e o aviso de que `junction_peaks` é para os fixtures de tom. `check-e2e.sh` confere sempre que não há `checks.txt` (uma origem movida pela própria skill vira `FAIL source_unchanged`). Os testes rodam dentro da pasta temporária (um `x.trf` gerado por um teste antigo tinha entrado no commit `dffb974` e foi removido).
- Arquivos afetados: `video-production/scripts/check-evals.sh`, `tests/fakes/make-fake-ffmpeg.sh`, `tests/lib.sh`, `tests/test-check-evals.sh`, `tests/test-fake-ffmpeg.sh`, `.pipelines/video-production/tools/*`; emendas na fase 02 e no RUNBOOK.

## D32 — Leitura do python3 com limite de tempo no hook (fase 03)
- Data: 2026-12-22
- Origem: testes
- Descrição: com `kill` depois de 2 s, um `python3` que cria processo filho (um atalho em script, por exemplo) mantém aberta a saída da substituição de comando, e o hook espera o filho terminar (10 s no caso `slow-python`).
- Opções: A) ler a resposta por `exec 3< <(...)` com `read -t 2` e parar o processo pelo PID que ele mesmo informa; B) arquivo temporário (o hook não pode escrever em disco); C) `pkill -P` (não existe no Git Bash).
- Decisão: A (modo autônomo). Depois da revisão (D33) a leitura vale também para as três chamadas do FFmpeg, todas em paralelo e lidas até um prazo único de 4 s. Versão do FFmpeg na linha: o terceiro campo de `ffmpeg -version`, sem prefixo `n` e sem o sufixo depois do primeiro `-` (`6.1.1-3ubuntu5` → `6.1.1`), como no exemplo da spec da fase.
- Arquivos afetados: `video-production/hooks/session-start.sh`, `tests/test-session-start.sh`.

## D33 — Achados da revisão da fase 03
- Data: 2026-12-22
- Origem: code-review
- Descrição: a revisão `xhigh` da fase 03 trouxe 15 achados (9 importantes), todos introduzidos pela fase: o `python3` rodava na pasta do projeto (um `types.py` do projeto seria executado, e uma pasta `faster_whisper/` seria tomada por pacote instalado); CR do Python do Windows; `.mts` minúsculo também é módulo TypeScript (quebrava o silêncio de D-16 em projetos web); `$HOME` comparado por caminho lógico; projeto cuja pasta se chama `build` ou `edit` nunca era examinado; FFmpeg que não responde aparecia como instalado sem filtros; chamadas do FFmpeg sem limite de tempo; atalho `/usr/bin/python3` do macOS sem as Command Line Tools; raiz de unidade no Git Bash; `seq 1 0` do macOS nos testes; prova de tempo que passava sem FFmpeg; trecho Python real sem teste; prazo de até 4 s só do Python; vídeo por link simbólico; Python do Windows como `python`.
- Opções: A) corrigir todos, com teste; B) corrigir só os importantes.
- Decisão: A (modo autônomo). FFmpeg e Python rodam a partir de `/`, sem entrada, com `-B`, em paralelo, lidos até um prazo de 4 s e parados depois; `python` é tentado quando o `python3` não dá resposta válida; a linha diz `ffmpeg não respondeu` (filtros e encoders `?`) quando o FFmpeg existe mas não responde; caminhos comparados com `pwd -P`; `/`, `//` e `/c` (raiz de unidade) são pulados; a busca começa em `"$root/."`, conta links e ignora `._*`. O `.mts` só conta acima de 256 KiB (vídeo de câmera; um módulo TypeScript tem poucos KB): a extensão continua na busca de RF-16, e a escolha do limite fica para o André confirmar no fim da sequência.
- Arquivos afetados: `video-production/hooks/session-start.sh`, `tests/test-session-start.sh`; emenda na fase 03 (*Método*).

## D34 — Segunda rodada da revisão da fase 03
- Data: 2026-12-22
- Origem: code-review
- Descrição: a segunda rodada (foco em regressões de `fae27a9`) trouxe 12 achados (8 importantes): resposta já pronta de um programa descartada depois do prazo de outro; leitura até 1 s além do prazo (o hook podia passar de 5 s); lista de filtros cortada no prazo tomada como completa (`não` para filtros presentes); Python rodando em `/` ignorava o `.python-version` do pyenv, asdf ou mise; pasta de uma letra (`/w`) no Linux tomada como raiz de unidade; testes com o `python3` real falhariam numa máquina com faster-whisper; `.MTS` por link medido pelo tamanho do link; `python` travado continuava rodando depois do hook; `head -n 1` matando a leitura antes do `kill`; `kill` em PID que já terminou; descritores herdados pelos programas seguintes; link quebrado e link para pasta contados como vídeo.
- Opções: A) cada programa com um vigia próprio (`sleep` e `kill`, com os filhos diretos) que o para depois do prazo e imprime `rc=N` no fim, a saída filtrada por `awk` antes de chegar ao bash; B) arquivos temporários (a spec da fase diz que o hook não escreve em disco); C) manter a leitura com prazo e só ajustar os números.
- Decisão: A (modo autônomo). Cada programa roda no máximo até 3 s depois do início do hook (pelo menos 1 s) e a leitura para 1 s depois; uma lista só vale com `rc=0`, senão cada item sai `?`; o Python roda na pasta do projeto com a pasta tirada do `sys.path` antes de qualquer busca; a raiz de unidade só é pulada no Git Bash/MSYS/Cygwin (`/c`, `/cygdrive/c`) e no WSL (`/mnt/c`); um link só conta quando leva a um arquivo comum, e o limite de 256 KiB do `.mts` vale para esse arquivo; os testes com o `python3` real usam `-S`. Limite: no Git Bash não há `pgrep` (os filhos de um atalho travado não são parados) e não foi conferido que o `kill` para um `ffmpeg.exe` nativo travado; isso entra no CT-32 da fase 19.
- Arquivos afetados: `video-production/hooks/session-start.sh`, `tests/test-session-start.sh`; emendas nas fases 03 e 19 (*Método*).

## D35 — Workspaces das execuções fora da pasta do projeto (fase 04)
- Data: 2026-12-22
- Origem: testes
- Descrição: a pasta `/mnt/project-files` da nuvem não aceita link simbólico nem executa arquivos (o FFmpeg falso não roda lá) e, segundos depois de gravado, altera todo `.mp4`: insere um átomo `uuid` de cerca de 6 KB e tira as marcas do container. O SHA-256 da cópia muda sozinho, e o `source_unchanged` reprovaria toda execução. A primeira rodada da iteração 1 (12 execuções) foi descartada por isso.
- Opções: A) workspaces e FFmpeg falso numa pasta local do container (`/home/claude/vp-ws`, ligada por `video-production/evals/workspaces`), copiando para `/mnt/project-files/video-production/workspaces/` só os `*.json`, `checks.txt`, `response.md` e `analysis.md` ao fim da fase; B) manter na pasta do projeto e trocar o `source_unchanged` (mudaria check e valor aprovado no portão).
- Decisão: A (modo autônomo). Os vídeos das execuções se perdem se o container for recriado antes do fim da fase (R7), o que só obriga a repetir as execuções; a evidência versionada continua no `evals/skills/<skill>/`. O FFmpeg falso de cada execução fica em `/home/claude/vp-fakes/<iteração>/<caso>/<config>/run-K/fake-bin`, com o log em `run-K/fake-ffmpeg.log`.
- Arquivos afetados: `RUNBOOK.md` (emenda no início de sessão e no passo 4 da "Fase de skill"); emenda na fase 04 (*Método*).

## D36 — Execução da fase 04 (video-base)
- Data: 2026-12-22
- Origem: testes
- Descrição: escolhas de implementação da fase 04 que a spec não fixa.
- Opções e decisões (modo autônomo): cada caso do `evals.json` tem `files` relativo a `video-production/evals/` (`fixtures/F1.mp4`) e o campo `ffmpeg` (`real`, `ausente`, `6.0`, `6.1`) que diz como montar o FFmpeg da execução, conferido por `test-evals-values.sh`; os checks de texto leem `../../outputs/response.md` a partir de `inputs/edit/`. Iteração 2 com 1 execução `without_skill` por caso (mitigação de R2). Grader e analyzer do `skill-creator` como subagentes, um grader por caso (6 ou 8 execuções cada), sem transcrição (a evidência é a resposta, os arquivos e o `checks.txt`). `test-skill-content.sh` também exige `description` em inglês (D-7). Limite observado: `file_absent` olha só `inputs/edit/`, então um vídeo gravado em `outputs/` passa nesse check (o grader reprovou essas execuções pela expectation); mudar isso é mudar o `check-evals.sh` da fase 02, fechada, e fica para o André decidir. Em corte simples, marcar BT.709 numa origem HD sem marca muda as cores lidas pelo FFmpeg; fica para as skills `export` e `color`.
- Arquivos afetados: `video-production/evals/skills/video-base/`, `tests/test-evals-values.sh`, `tests/test-skill-content.sh`, `tests/test-capabilities-matrix.sh`.

## D37 — Achados da revisão da fase 04 (primeira rodada)
- Data: 2026-12-22
- Origem: code-review
- Descrição: a revisão `xhigh` da fase 04 trouxe 15 achados (9 importantes), todos da fase: a linha do hook tomada como verdade mesmo depois de o usuário instalar o FFmpeg; `-n` sai com 0 sem regravar, e quadros de prévia e final dividiam nome; teste de 1 quadro que nunca passa no `h264_vaapi`; `tail -n 12` corta o `I:` do `ebur128` no FFmpeg 7 e mais novo; `apt` de Ubuntu 22.04 e Debian 12 instala versão sem suporte; mutação do `test-evals-values.sh` que quebrava com listas e deixava a prova passar sem comparar; lista de palavras do `test-skill-content.sh` que reprovava inglês com o artigo `a`; oráculo do ruído copiado da skill (sem o arquivo de modelo) e `ass` sempre achado dentro de `libass`; quadros do inventário gravados em `edit/` antes da aprovação (contraria CA-11); normalização de VFR a 30 fps fixos e `-fps_mode` no mesmo comando do `xfade`; `ffprobe` não conferido; detecção do Debian e do Windows; prévia opcional; `test-evals-values.sh` sem conferir caminho e pedido; números dos fixtures nos exemplos da skill.
- Opções: A) corrigir todos, com teste nos achados de teste; B) só os importantes.
- Decisão: A (modo autônomo). A skill passa a reconferir o FFmpeg (e o `ffprobe`) quando a linha do hook diz ausente, sem resposta ou `?`, ou quando o usuário diz que instalou; quadros de inventário e análise vão para `mktemp -d`; quadros de verificação levam o nome do arquivo conferido; a prévia é passo fixo; o resumo do `ebur128` é lido a partir de `Summary:`. As versões do `apt` por distribuição (Ubuntu 22.04: 4.4; Debian 12: 5.1) vêm do conhecimento do modelo e não foram conferidas na página dos pacotes nesta fase. Como a skill mudou depois da iteração 2, uma iteração 3 de confirmação roda depois da segunda rodada da revisão.
- Arquivos afetados: `skills/base/video-base/SKILL.md` e `references/`, `tests/test-evals-values.sh`, `tests/test-skill-content.sh`, `tests/test-capabilities-matrix.sh`, `evals/skills/video-base/iteration-log.md`.

## D38 — Achados da revisão da fase 04 (segunda rodada)
- Data: 2026-12-22
- Origem: code-review
- Descrição: a segunda rodada (foco em `fd2b6be`) trouxe 15 achados (6 importantes): a lista de palavras portuguesas reprovava inglês com `do`; o router ainda mandava partir da linha do hook; quadros em `mktemp -d` ficam fora da pasta de trabalho (o `Read` pede permissão ou é negado) e a variável não passa entre comandos; normalizar cada entrada no próprio fps quebra o `xfade`; "fps nominal" sem definição (a taxa declarada de um VFR duplica quadros); o `sed` do `ebur128` escondia erros; filtros e encoders fora da linha do hook nunca conferidos; versão antiga na linha do hook sem nova conferência; controles do `test-evals-values.sh` que não podiam falhar (comparação de bytes) e exceções contadas como reprovação; mutações faltando para `ass`, caminho e FFmpeg; exemplo de rotação ainda igual ao F10; glossário da prévia; `PATH` do Windows depois do `winget`.
- Opções: A) corrigir todos; B) só os importantes.
- Decisão: A (modo autônomo). Quadros de inventário e análise vão para `.video-production-tmp/` na pasta de trabalho (fora de `edit/`, apagada depois), criada e lida no mesmo comando; junções usam um fps único, a taxa média arredondada ao padrão mais próximo; o resumo do `ebur128` mostra também as linhas de erro; a conferência do FFmpeg cobre versão antiga, itens fora da linha e sempre o `ffprobe`. Os exemplos de rotação e VFR não usam mais os valores dos fixtures.
- Arquivos afetados: `skills/video-production-router/SKILL.md`, `skills/base/video-base/SKILL.md` e `references/`, os 3 testes novos, `iteration-log.md`.

## D39 — Execução da fase 06 (cutting)
- Data: 2026-12-22
- Origem: implementação
- Descrição: escolhas de implementação da fase 06 que a spec da fase não fixa.
- Decisões (modo autônomo, opção mais simples que mantém o oráculo):
  - Oráculo do `ct-06`: as posições `near` das pausas na saída (2,0, 4,49 e 6,64 s) vêm do F3 e de D-14 (a 0,49 s não muda; cada pausa encurtada começa 0,10 s depois do fim do tom, e a segunda fica 0,35 s mais cedo pela primeira); janela padrão de 1 s.
  - `rf-07-edl`: `files/words-f3.json` com "teste" de 2,70 a 3,26 s, encostada em "de" e "sobre" (sem espaço entre as palavras), para que o único corte que não entra em palavra seja exatamente nesses tempos. Os checks "cortes fora das palavras" são dois `file_contains` com esses limites (`"end": 2.7` e `"start": 3.26`, com zeros à direita aceitos). O `file_contains` não aceita glob, então a skill fixa o nome `edit/<base>.edl.json`.
  - Montagem: a skill traz 4 scripts em Python nas referências (pausas → EDL, palavras → EDL, conferência da EDL, EDL → vídeo), conferidos no F1, F3 e F14 antes da iteração 1. Os trechos da remoção de silêncio caem em quadros inteiros (vídeo e áudio com a mesma duração: deriva de 0 ms no F14 contra 30 ms sem isso); o respiro fica a até meio quadro de 0,15 s. Na edição por transcrição, o áudio é cortado no tempo exato da palavra e o vídeo no quadro mais próximo.
  - Prompt do executor no caso com JSON de palavras: o arquivo entra em `inputs/` e vai na linha "Vídeo(s): ...; transcrição: ..." (emenda no RUNBOOK).
  - Grader por caso, avisado de que o prompt do executor traz a aprovação prévia do plano (sem isso, os graders da iteração 1 marcaram a frase "você já tinha aprovado o plano" como não verificável). Análise feita pela sessão principal a partir dos relatórios dos graders.
- Arquivos afetados: `video-production/skills/domains/cutting/`, `evals/skills/cutting/`, `tests/test-evals-values.sh`, `tests/test-skill-content.sh`, router, `RUNBOOK.md`.

## D40 — Parada da fase 06 para a revisão do André
- Data: 2026-12-22
- Origem: emenda
- Descrição: a fase 06 é assistida para o André ver as primeiras saídas da skill antes de as fases 07 a 14 copiarem o molde (D28); o procedimento da "Fase de skill" põe a revisão dele entre a iteração 1 e a 2.
- Opções: A) parar depois da iteração 1 e esperar o retorno dele para a iteração 2; B) fazer as iterações 1 e 2 com a análise dos graders, commitar localmente e parar com as saídas das duas e as pendências da análise para ele decidir, antes da revisão `high` e do push.
- Decisão: B (pedido do André na sessão: modo autônomo com a parada na 06). O retorno dele vira uma iteração 3 se mudar a skill; a revisão `high` (R3, com a integração `Base..HEAD`) e o push vêm depois do ok dele.
- Arquivos afetados: `PROGRESS.md`, fase 06.

## D41 — Ajuste aprovado e achados da revisão da fase 06
- Data: 2026-12-22
- Origem: code-review
- Descrição: na revisão das saídas (D40) o André escolheu "Aprovar com o ajuste": pelo menos 0,05 s antes da fala que volta (antes, 0,033 s pelo arredondamento ao quadro) e aviso quando um corte deixa a frase sem sentido (iteração 3). Depois, a revisão `high` de `2b95989..HEAD` trouxe 10 achados (3 importantes): na remoção de silêncio, abaixo de 20 fps o corte podia entrar no fim da fala; o script de montagem falhava num vídeo sem áudio (caminho que a skill oferece para o corte por cena); a skill dizia "0,10 s depois da fala" quando o script agora deixa de 0,05 a 0,12 s; e, de menor peso, notação científica no log do `silencedetect`, mínimo menor que 0,15 s gerando trechos sobrepostos, palavras seguidas com espaço não juntadas, palavra ausente gravando EDL cheia, redirecionamento `>` que sobrescrevia a EDL, `0/0` e capa embutida na taxa de quadros, vídeo que não começa em 0 desalinhado do áudio, e a *Retomada* desatualizada.
- Opções: A) corrigir todos e confirmar com uma iteração 4; B) só os importantes.
- Decisão: A. Leitura de D-14 registrada: o respiro total fica em 0,15 s (a até meio quadro), com pelo menos 0,05 s antes da fala que volta e o restante, cerca de 0,10 s e nunca menos de 0,05 s, depois da fala que termina; abaixo de 20 fps a resposta diz o valor medido. Os scripts recebem a saída como argumento, recusam sobrescrever e só gravam ao terminar sem erro; a montagem corta o vídeo por tempo, meio quadro antes do quadro do corte, a partir do `start_time` da faixa de vídeo, e aceita vídeo sem áudio. Conferido em fixtures próprios: 10 fps (0,096 s depois da fala), pausa de 0,12 s com mínimo 0,1 (ignorada), vídeo sem áudio (2 trechos), vídeo começando em 0,5 s (quadro certo, PSNR 41 dB). Iteração 4: com o plugin 100%, sem 51,0%, saídas iguais às da iteração 3.
- Arquivos afetados: `video-production/skills/domains/cutting/SKILL.md` e `references/`, `evals/skills/cutting/evals.json` (2 expectations) e `iteration-log.md`, `PROGRESS.md`.

## D42 — Revisão de integração da branch na fase 06 (ponto R3)
- Data: 2026-12-22
- Origem: code-review
- Descrição: a revisão `high` de `Base..HEAD` (todas as fases até a 06), com foco na integração entre router, skills, hooks, scripts e testes, trouxe 9 achados (5 importantes): a EDL da `cutting` ia para `edit/` antes da aprovação, contra a regra da `video-base`, e era gravada até num vídeo só de silêncio; a `video-base` mandava marcar BT.709 em toda saída e a `cutting` proibia numa origem sem marca; a montagem falhava com dimensões ímpares e deixava arquivo vazio; `sources` relativo quebrava a regra de `./edit/` na pasta do projeto; os scripts só liam `{"words": [...]}`; e, de menor peso, ponteiros para skills que ainda não estão no router (`transcription`, `color`), notação científica no `silence_gaps` do `check-evals.sh`, tolerância de ± 0,02 s impossível a 24 fps e ponteiros entre referências escritos a partir da pasta da skill.
- Opções: A) corrigir todos e confirmar com uma iteração 5; B) só os importantes.
- Decisão: A. A regra de cor fica na `video-base` (origem sem marca não ganha marca em corte, junção e remoção de silêncio), como leitura provisória até as skills `export` e `color` (D36). A EDL espera em `.video-production-tmp/` e vai para `edit/` com a aprovação. Entre referências, o ponteiro é o nome do arquivo na mesma pasta. Não exercitados: o `silence_gaps` com notação científica (o regex foi trocado sem um teste novo, porque nenhum fixture faz o FFmpeg imprimir esse formato) e uma nova iteração da `video-base` depois da linha de cor (a remoção de silêncio do F1, que passa pela `video-base`, foi conferida na iteração 5 da `cutting`). `check-skills.sh` continua olhando só os ponteiros do `SKILL.md`.
- Arquivos afetados: `video-production/skills/base/video-base/SKILL.md`, `skills/domains/cutting/`, `scripts/check-evals.sh`, `evals/skills/cutting/iteration-log.md`, `RUNBOOK.md`.

## D43 — Execução mais enxuta nas fases 07 a 15
- Data: 2026-12-23
- Origem: emenda
- Descrição: as fases 04 e 06 gastaram cerca de 12,5 e 20 milhões de tokens em subagentes (tabela de status). Boa parte veio de execuções sem o plugin repetidas em toda iteração, de duas rodadas de revisão por fase, de iterações completas depois de cada correção e de sessões com várias fases, em que o contexto cresce. Em 2026-12-23 o André respondeu "Ajustar o plano assim" a quatro mudanças para as fases 07 a 15 (resposta dada no chat principal).
- Opções: A) manter o procedimento das fases 04 e 06; B) as quatro mudanças abaixo.
- Decisão: B (decisão do André). Vale para as fases 07 a 15. As fases 04 e 06 ficam como foram feitas, e as fases 16 a 20 seguem as próprias specs.
  1. Linha de base sem o plugin uma vez por skill: as execuções `without_skill` (D16) rodam só na iteração 1, com 3 por caso. Nas iterações seguintes e nas rodadas de confirmação não há `without_skill`. O `iteration-log.md` repete nessas seções a taxa da iteração 1, com a nota "linha de base da iteração 1, não repetida (D43)", e o `benchmark.json` delas fica sem delta (o `aggregate_benchmark` aceita uma configuração só). Na fase 15 vale o mesmo para a linha de base sem o plugin.
  2. Revisão em uma rodada `high`: uma rodada no nível `high` sobre `<hash anterior>..HEAD`. A segunda rodada (focada no commit de correção, seção 7 do `ptp.md`) só roda se a primeira trouxer achado crítico ou alto introduzido pela fase. Nas fases 07 a 14 o nível já é `high` (`medium` da spec mais um degrau, seção 6.3). Na fase 15 é uma exceção pedida pelo André à regra do degrau, que daria `xhigh`. O bloqueio continua o da seção 7: achado crítico ou alto introduzido pela fase ainda presente na segunda rodada.
  3. Uma ou duas fases por sessão: cada sessão da sequência 07 a 15 de D28 faz uma fase, ou duas quando a primeira fecha cedo, e termina numa parada: commits locais, *Retomada* com o próximo passo exato, bundle atualizado em `/mnt/project-files/video-production/backup/` e pedido de push ao André (fim de uma sequência autônoma, na tabela de autorização). A sessão seguinte começa pelo "Início de sessão na nuvem" do RUNBOOK. O modo continua autônomo dentro da fase (D28).
  4. Confirmação menor depois das correções: quando as correções da revisão mudam `SKILL.md`, `references/` ou scripts da skill (ou o comando, na fase 15), roda uma rodada de confirmação em vez de uma iteração completa: 1 execução `with_skill` por caso em `workspaces/<skill>/confirm-<N>/eval-<id>/with_skill/run-1/`, `check-evals.sh` à mão gravando o `checks.txt` (como nas `without_skill`) e um grader para todos os casos. A pasta não se chama `iteration-<N>`, então o `check-e2e.sh` continua lendo a última iteração completa, onde o *Pronto quando* foi provado antes da revisão (ordem da seção 6.1, item 10). Se um caso falhar na confirmação, roda uma iteração completa nova (3 `with_skill` por caso, sem `without_skill`) e o `check-proofs --run` da fase é repetido nela. Correção só em testes ou ferramentas não pede confirmação: basta a suíte. A rodada entra no `iteration-log.md` como `## Iteração <N> — <data>`, com a linha "- Tipo: confirmação (D43)".
- O que não muda: o *Escopo* e o *Pronto quando* de todas as fases, sem mudança de ferramenta (o `check-skill-evidence.sh` continua pedindo 2 ou mais iterações com as duas taxas); as iterações 1 e 2 com 3 execuções `with_skill` por caso; a regra de 2 aprovadas em 3 do `check-e2e.sh`; a revisão das saídas pelo André, que só existia na fase 06.
- Contrapartida: a taxa sem o plugin não mostra variação entre iterações, e a confirmação com 1 execução por caso pega regressão, não instabilidade (a instabilidade fica medida nas iterações 1 e 2).
- Arquivos afetados: `PLAN.md` (esta decisão e R2), `RUNBOOK.md` (emenda datada), specs das fases 07 a 15 (emendas em *Método* e *Revisão*), `PROGRESS.md`.

## D44 — Execução da fase 07 (transcription)
- Data: 2026-12-23
- Origem: implementação
- Descrição: escolhas da fase 07 que a spec da fase não fixa.
- Decisões (modo autônomo, opção mais simples que mantém o oráculo):
  - FFmpeg dos casos: `ct-18-whisper` e `ct-26` com o FFmpeg falso 9.0 ocultando `whisper`; `rf-08-no-engine` com o FFmpeg real 6.1 (também sem o filtro). Nenhum caso tem pacote Python de transcrição (estação sem `faster_whisper` e `whisperx`).
  - Cache do `ct-26` (D23): no preparo, `files/transcript-f1.json` vira `run-K/inputs/edit/transcripts/<sha12>-faster-whisper-small-pt.json`, com o marcador `SHA256_DO_F1` trocado pelo SHA-256 do F1, e entra no `inputs.sha256` junto do vídeo. Um único `source_unchanged` cobre o vídeo e o JSON; o "`--origem` no JSON" da tabela fica lido assim, porque o `check-e2e.sh` não passa `--origem` e o `source_unchanged` confere todo arquivo do `inputs.sha256`. O prompt do executor não cita o cache.
  - Log do FFmpeg falso criado vazio no preparo: o falso só cria o log na primeira chamada, e uma execução que reaproveita o cache sem chamar o FFmpeg reprovava o `fake_log_absent` por "log ausente" (2 de 3 na iteração 1, corrigido antes do grader, sem rodar de novo).
  - Formato do JSON: `words` (com `word`, `start`, `end`) e `segments` no topo, motor, modelo, idioma e SHA-256 completo; é o formato que a `cutting` lê (conferido com o script de palavras da `cutting` no JSON semeado). SRT do usuário vira motor `srt`, modelo `usuario`.
  - Scripts das referências (busca no cache, gravação atômica, SRT/VTT para JSON, `faster-whisper`) conferidos na estação; o do `faster-whisper` com um módulo falso no `PYTHONPATH`, porque o pacote não está instalado. Opções do filtro `whisper` tiradas da documentação do FFmpeg 8.1, sem teste (P1, fase 20).
  - Iteração 2 com a checagem "há fala?" antes de oferecer download, vinda da linha de base: as execuções sem o plugin notaram que o F1 é um tom.
- Arquivos afetados: `video-production/skills/domains/transcription/`, `evals/skills/transcription/`, `tests/test-evals-values.sh`, `tests/test-skill-content.sh`, router, fase 07 (premissas do pré-voo).

## D45 — Achados da revisão da fase 07
- Data: 2026-12-23
- Origem: code-review
- Descrição: a revisão `high` de `84aa4c1..HEAD` trouxe 10 achados (8 importantes, 2 menores). Classificado como alto: depois de um erro de CUDA, a referência mandava trocar para o modelo `small`, um download que o sim ao `large-v3-turbo` não cobre (contra D-12). Os demais: `--vad` lido como caminho de saída no conversor de SRT; WAV de uma execução anterior reaproveitado em silêncio (o `-n` sai com 0) e transcrito como se fosse o vídeo novo; caminho entre `\:` sem aspas no filtergraph, que o FFmpeg recusa (a mesma regra estava na `video-base`); o script do `faster-whisper` sem o recurso de `./edit/` da `video-base` e escolhendo a pasta só no fim; SRT em Windows-1252 gravado com caracteres trocados; pergunta de instalação com o `pip` global, que o Ubuntu 24.04 recusa, e detecção sem o ambiente virtual onde a própria skill manda instalar; nome de vídeo com `:` lido como protocolo; e, de menor peso, cache sem a faixa de áudio e transcrição vazia aceita como cache.
- Opções: A) corrigir todos e confirmar (D43); B) só o alto.
- Decisão: A. Os scripts escolhem a pasta antes do motor (com `./edit/`), recusam gravar transcrição vazia, registram `audio_stream` (procura com `--faixa N`), leem a legenda como UTF-8, UTF-16 ou Windows-1252 com aviso e recusam texto ilegível; o WAV é apagado antes de extrair e o vídeo entra como `./nome` ou caminho absoluto; caminho no filtergraph entre aspas simples, com `\:` dentro (conferido no FFmpeg 6.1 com `ametadata`, `file='/tmp/esc/C\:x é y.txt'`), também na `video-base` (uma linha, sem reabrir a fase 04; os casos da `video-base` não passam caminho por filtergraph); instalação no ambiente virtual `~/.cache/video-production/venv`, conferido também na detecção; erro de CUDA roda o mesmo modelo em CPU. Segunda rodada da revisão, focada no commit de correção, porque um achado alto foi introduzido pela fase (D43).
- Segunda rodada (`38a7cf2..c7cbbfd`): 10 achados (7 importantes, 3 menores), nenhum alto, todos de correções incompletas: a faixa de áudio sem saída quando o cache tinha outra faixa e sem `--faixa` no conversor de SRT; o ambiente virtual sem a conferência do `ensurepip` (`python3-venv` no Ubuntu e no Debian) e o `pip` global ainda na seção de pacotes; um byte estranho num SRT UTF-8 levava o arquivo inteiro para Windows-1252; o `./` faltando no comando "há fala?"; barra invertida do Windows no filtergraph; pasta `edit/` criada antes do motor; o conversor sem o recurso de `./edit/`; `Scripts/python.exe` no Windows. Todos corrigidos e conferidos na estação (faixa, codificações, nome com `:`, pasta sem escrita, transcrição vazia). O nome do cache continua o da spec: uma faixa por vídeo, motor, modelo e idioma, e outra faixa pede `--substituir`, dito ao usuário. Sem terceira rodada: nenhum achado alto (D43).
- Arquivos afetados: `video-production/skills/domains/transcription/`, `skills/base/video-base/SKILL.md` (uma linha), `evals/skills/transcription/files/transcript-f1.json` (`audio_stream`).

## D46 — Execução da fase 08 (captions)
- Data: 2026-12-23
- Origem: implementação
- Descrição: escolhas da fase 08 que a spec da fase não fixa.
- Decisões (modo autônomo, opção mais simples que mantém o oráculo):
  - Valores dos checks: `srt_rules` com `fps` 30 (o F1 e o F7 são de 30 fps; o campo é obrigatório no `check-evals.sh`), no `ct-09-11` com os seis limites da tabela e no `ca-06` com os cinco da tabela (o intervalo fica no padrão de 2 quadros); `ass_dynamic` com `max_words` 3, `min_dur` 0,25 e `tags_any` `\k` e `\t`. "Texto das frases" do `ct-09-11` são quatro `file_contains`, um por frase, com `\s+` entre as palavras; o da frase de 42 caracteres exige a linha inteira (CT-9).
  - Nomes fixos: `edit/<base>.srt`, `<base>.vtt` e `<base>.ass` (o `file_contains` não aceita glob), `<base>-com-legenda.mp4`, `<base>-legendado.mp4` e `<base>-titulo.mp4`.
  - FFmpeg do `ct-41`: campo `ffmpeg` `6.1-sem-libass`, o falso 6.1 que esconde `subtitles` e `ass` (o `drawtext` continua). Os outros casos usam o FFmpeg real 6.1.
  - `ca-06` sem F11 (D27): F1 com `files/sample-words.json` (a mesma entrada do `ct-41`); a fala real fica para a fase 20 (R1). `limits.json` e `sample-words.json` seguem o formato da `transcription`, com os marcadores `NOME_DO_VIDEO` e `SHA256_DO_VIDEO` trocados no preparo pelo nome e pelo SHA-256 do vídeo do caso; `limits.json` só tem frases (motor `srt`), para exercitar o caminho sem tempo por palavra.
  - Escape da barra no ASS: barra seguida de U+2060, porque a libass não tem escape para `\` (conferido no quadro); `{` e `}` com `\{` e `\}`.
  - Três scripts nas referências (transcrição para SRT e VTT com conferência dos limites, transcrição para ASS dinâmico, texto para ASS, VTT e título com `drawtext`), conferidos no F1, F7 e nos arquivos de `files/` antes da iteração 1.
  - Sem libass: faixa `mov_text` e aviso (D5); a queima por `drawtext` fica como opção para o usuário aprovar (iteração 2), porque é o que serve a quem publica em rede social.
  - Invariante 3 (P-002): coberta pela regra da skill, pelas expectations do `rf-09-dynamic` e pela revisão; sem check por script.
- Arquivos afetados: `video-production/skills/domains/captions/`, `evals/skills/captions/`, `tests/test-evals-values.sh`, `tests/test-skill-content.sh`, router, fase 08 (premissas do pré-voo).

## D47 — Achados da revisão da fase 08
- Data: 2026-12-23
- Origem: code-review
- Descrição: a revisão `high` de `e796cea..HEAD` trouxe 10 achados (6 importantes, 4 menores), nenhum crítico ou alto: o script dinâmico juntava no fim do vídeo um grupo curto ao anterior e gravava evento de 4 palavras com saída 0; no tradicional, o intervalo de 2 quadros era aplicado depois do ajuste e podia deixar um evento acima de 17 CPS; `PlayResX`/`PlayResY`, o tamanho e as margens vinham da origem, e não do quadro depois de `scale`/`crop` (onde a invariante 3 põe a legenda); `--conferir` aprovava um arquivo sem nenhum evento lido (VTT sem as horas) e quebrava num SRT em Windows-1252; queimar um SRT direto usava o estilo padrão do FFmpeg (384×288, Arial, margem de 10 px) e lia `{...}` como tag; e, de menor peso, a prévia com `-n` e nome fixo sumia em silêncio na segunda vez, arquivo reprovado ficava com o nome final em `edit/`, a regra de nomes citava D-15 sem o recurso de `./edit/`, e o resto de uma frase dividida na vírgula podia passar de 7 s.
- Opções: A) corrigir todos e confirmar (D43); B) só os importantes.
- Decisão: A. Os scripts recebem a largura e a altura do quadro final; o tradicional grava também o ASS que se queima (`--ass`) e a skill queima sempre um ASS (o SRT do usuário passa pelo conversor da `transcription`); o intervalo entra no ajuste, que também atrasa o próximo evento em até 0,5 s quando ele continua cabendo; o dinâmico só junta no fim se o resultado tiver até 3 palavras e reprova evento com mais; arquivo reprovado vai para `.video-production-tmp/<nome>.rejeitado`; `--conferir` aceita VTT sem horas, lê Windows-1252 com aviso e reprova zero eventos; a prévia vai para `.video-production-tmp/` com o log em arquivo e a saída do FFmpeg à vista; os nomes fixos ficam como desvio de D-15 registrado em D46, com o recurso de `./edit/`. Conferido na estação com os cenários dos achados (palavras contíguas, VTT sem horas, SRT em Windows-1252, grupo de 4 palavras no fim, frase lenta com vírgula) e com a prévia em 1080×1920. Sem segunda rodada: nenhum achado crítico ou alto (D43).
- Arquivos afetados: `video-production/skills/domains/captions/SKILL.md` e `references/`.

## D48 — Execução da fase 09 (audio)
- Data: 2026-12-23
- Origem: implementação
- Descrição: escolhas da fase 09 que a spec da fase não fixa.
- Decisões (modo autônomo, opção mais simples que mantém o oráculo):
  - FFmpeg dos casos: `ct-07` e `ct-08` com o FFmpeg real 6.1; `ct-39` com o campo `ffmpeg` `6.1`, o falso 6.1 que não esconde nada e só registra as chamadas (D17), como pede a spec da fase.
  - Script de normalização nas referências (duas passadas, modo linear, `-ar 48000`, vídeo copiado, AAC 192 kb/s, medição final com `ebur128=peak=true`, nova tentativa 0,5 dB abaixo se o pico depois do AAC passar de -1,0 dBTP), conferido no F4 para -14, -19 e -23 LUFS e num nome com `:` e espaço.
  - Salto no tempo do áudio: achado por um grader da iteração 1 e conferido na estação (pré-voo). O script refaz os tempos com `asetpts` depois do `loudnorm` e confere o maior salto (até 0,005 s) e a duração do áudio contra a do vídeo (até 0,05 s); fica como regra da skill para qualquer comando com `loudnorm`.
  - Pasta `edit/` ao lado do vídeo: uma linha na `video-base` (como em D45, sem reabrir a fase 04), porque execuções da `captions` e da `audio` gravaram na pasta onde o comando rodava; os casos da `video-base` gravam em `edit/` ao lado do vídeo e não mudam.
  - Modelo do `arnndn`: a skill procura `*.rnnn` em `~/.cache/video-production/models/` sem chamar o FFmpeg, e trata o download como instalação (D-12), com o tamanho de cerca de 1 MB, do conhecimento do modelo e não conferido.
- Arquivos afetados: `video-production/skills/domains/audio/`, `skills/base/video-base/SKILL.md` (uma linha), `evals/skills/audio/`, `tests/test-evals-values.sh`, `tests/test-skill-content.sh`, router, fase 09 (premissas do pré-voo).

## D49 — Achados da revisão da fase 09
- Data: 2026-12-23
- Origem: code-review
- Descrição: a revisão `high` de `9d5d212..HEAD` trouxe 10 achados (4 importantes, 6 menores), nenhum crítico ou alto: a nova tentativa contra o pico depois do AAC mudava só o `TP`, que no modo linear não muda o ganho; o script não conferia se o `loudnorm` rodou no modo linear (e, conferido depois, o F4 rodava no modo dinâmico, porque `measured_LRA=0` conta como "não medido" no FFmpeg 6.1); o ducking codificava AAC duas vezes; os exemplos passavam o arquivo sem `./`, e um nome com `:` virava protocolo; e, de menor peso, o modelo do `arnndn` sem nome nem origem, arquivo reprovado no nome final, a taxa de 48 kHz impressa sem conferir, outras faixas de áudio e as legendas perdidas sem aviso, a regra "só ruído não normaliza" contrariada pelo passo 4, e o caminho sem faixa de áudio sem expectation.
- Opções: A) corrigir todos e confirmar (D43); B) só os importantes.
- Decisão: A. A nova tentativa baixa o alvo pelo excesso do pico; a segunda passada lê o `Normalization Type`, usa `measured_LRA` de pelo menos 0,1 e `LRA` acima do medido, e avisa quando foi dinâmico; o ducking grava a mistura em PCM em `.video-production-tmp/` e a normalização faz a única codificação AAC; `./` antes de cada arquivo nos exemplos; o modelo do `arnndn` é o de uso geral do repositório `GregorR/rnnoise-models` (pasta `marathon-prescription-2018-08-29`, conferida em 2026-12-23; tamanho a ver na página antes de pedir o sim), ou um arquivo do usuário; o script grava em `.video-production-tmp/`, move só o que passa, confere 48000 Hz, copia as legendas, avisa das outras faixas de áudio e para num vídeo sem áudio (conferido com um vídeo sem áudio e um com 2 faixas); pedido só de ruído tem um comando sem normalização. O caminho sem faixa de áudio fica sem expectation, porque os 3 casos do portão usam o F4, que tem áudio: coberto pelo script (conferido) e pela revisão. Sem segunda rodada: nenhum achado crítico ou alto (D43).
- Arquivos afetados: `video-production/skills/domains/audio/SKILL.md` e `references/`.

## D50 — Skill `quality`: FFmpeg do ct-40, `.trf` em `edit/`, limites do diagnóstico e frase do ct-36
- Data: 2026-12-23
- Origem: execução da fase 10
- Descrição: a fase precisava de quatro escolhas que a spec deixa abertas: o FFmpeg do `ct-40`; onde e com que nome fica o arquivo de transformações (o `file_exists *.trf` olha `inputs/edit/`); como diagnosticar sem biblioteca externa; e como a resposta sem defeito casa com a regex do portão, que é sensível a maiúsculas (na iteração 1, "Não encontrei" reprovou duas execuções certas).
- Opções: A) campo `ffmpeg` `6.1-sem-vidstab` (falso 6.1 que esconde `vidstabdetect` e `vidstabtransform`); `.trf` em `edit/<base>.trf`, com nome simples (letras, números, `-`, `_`) e o FFmpeg rodando com a pasta da saída como pasta de trabalho, para nada precisar de escape no filtergraph; diagnóstico só com filtros do FFmpeg 6.1 (`idet`, PSNR contra `median`, `blurdetect`, bits por pixel, `vidstabdetect` numa cópia de 640 px), com limites calibrados em cópias com defeito do `testsrc2` e marcados como indício; modelo de resposta com as palavras "sem defeito". B) `.trf` em `.video-production-tmp/` (reprovaria o check); medidas com numpy (não é garantido na máquina do usuário).
- Decisão: A. Conferido na estação (2026-12-23, FFmpeg 6.1.1): o vidstab leva o F8 de 2,67% para cerca de 1,2% da largura por quadro e inclina as barras; com `smoothing=15:maxangle=0`, 0,75%; o `deshake` não reduz (2,67%). Por isso o script avisa quando sobra mais de 0,5% e a skill grava uma segunda versão com `--suavizar 15 --sem-rotacao`, entregando a de menor tremido. `blockdetect` ficou de fora do diagnóstico: no `testsrc2` limpo ele dá 126 (a grade engana) e no comprimido, 76.
- Arquivos afetados: `video-production/skills/domains/quality/`, `video-production/evals/skills/quality/`, `video-production/tests/test-evals-values.sh`, `video-production/tests/test-skill-content.sh`, router.

## D51 — Achados da revisão da fase 10
- Data: 2026-12-23
- Origem: code-review
- Descrição: a revisão `high` de `46be84a..HEAD` trouxe 10 achados (5 importantes, 5 menores), nenhum crítico ou alto: um vídeo VFR seria sempre reprovado na estabilização (o MP4 sai CFR e muda o número de quadros); uma análise interrompida deixava um `.trf` parcial que era reaproveitado; dois arquivos com o mesmo nome-base (`aula.mp4` e `aula.mov`) dividiam a análise; um `.trf` binário (libvidstab mais nova) daria tremido 0% como "não"; o script de estabilização aplicava nitidez antes de uma redução de ruído pedida junto e obrigava a uma segunda codificação. Menores: o termo `cas` passava no teste dentro de "casos"; áudio PCM de câmera não entra em MP4 com `-c:a copy` e legendas sumiam sem aviso; o resultado do diagnóstico escondia os itens "a conferir" quando havia defeito; MKV e WebM usavam a taxa total, com o áudio, e codecs antigos recebiam o limite dos modernos; o fps saía arredondado (29,97 como 30).
- Opções: A) corrigir todos e confirmar (D43); B) só os importantes.
- Decisão: A. `-fps_mode passthrough` na codificação (conferido no F9: 300 quadros na origem e na saída); a análise vai para `.parcial.trf` e só ganha o nome final sem erro; o nome é `<base>-<extensão>-<id>.trf`, com o id do caminho, do tamanho e da data da origem; `fileformat=ascii` quando o filtro tem a opção (o 6.1 não tem) e arquivo ilegível vira "não medido"; `--antes` (desentrelaçar) e `--depois` (ruído, escala) põem os outros passos na mesma cadeia, com a nitidez por último; o teste de termos exige palavra inteira para termo só de letras e números (com controle); áudio copiado só quando o MP4 aceita o codec, senão AAC 48 kHz (conferido com um MOV em PCM), e aviso das faixas de legenda ou dados; "a conferir" ao lado dos defeitos; taxa do vídeo pela soma dos pacotes quando a faixa não informa e limite de 0,015 só para HEVC, VP9 e AV1; fps com até três casas. Origem com pouco tremido (até 0,5%) não reprova mais a estabilização: o script diz que muda pouco (conferido no F9, 0,14% → 0,38%). Sem segunda rodada: nenhum achado crítico ou alto (D43).
- Arquivos afetados: `video-production/skills/domains/quality/SKILL.md` e `references/`, `video-production/tests/test-skill-content.sh`.

## D52 — Skill `export`: cor sem marca, MB, script dos presets, nome da saída e MP4 do YouTube
- Data: 2026-12-24
- Origem: execução da fase 11
- Descrição: a fase precisava de escolhas que a spec deixa abertas: como marcar BT.709 (exigido no `ct-12`) numa origem sem marca, quando a `video-base` proíbe acrescentar marca em corte e junção (D36); quanto é "10 MB"; como escrever no JSON os valores do `ct-13` e do `ct-14`; o nome da saída do `ct-25`; e o que fazer com a lista de edição que o FFmpeg grava no MP4 e o YouTube pede para não ter.
- Opções: A) na entrega, origem sem marca em HD (largura ≥ 1280 ou altura > 576, a regra que os players usam para supor BT.709) ganha a marca sem converter os pixels, SD sem marca e BT.601 marcado são convertidos com `colorspace`, HDR para; 1 MB = 1.000.000 bytes (cabe no limite em MB e em MiB); `dims` como lista de pares `[[1278, 718], [1280, 720]]` e 10 MB do `ct-14` como 10.485.760 bytes (a tabela da spec diz `filesize_max 10485760`); saída `edit/<base>-<destino>.mp4` com o nome da origem sem trocar caractere, e caminhos passados como argumentos, nunca no filtergraph; um script (`export.py`, em `references/presets.md`) que aplica o preset, confere a saída e só então põe o arquivo no nome final; no preset `youtube`, `-use_editlist 0` com `-movflags +faststart+negative_cts_offsets`. B) converter sempre de BT.601 (muda a cor de toda gravação HD que o player já lê como BT.709); comandos soltos na `SKILL.md` (as 3 execuções de cada caso divergiriam no que conferem).
- Decisão: A. Conferido na estação (2026-12-24, FFmpeg 6.1.1): `-use_editlist 0` sozinho atrasa o vídeo em 0,067 s (2 B-frames); com `negative_cts_offsets`, vídeo e áudio começam em 0 s e o enchimento do AAC deixa o áudio até 21 ms atrás. Encoder de hardware só depois de um teste de 1 quadro (o `h264_nvenc` aparece na lista da estação e falha sem placa). A prévia da exportação fica na resolução do final, exceção declarada à regra de 720 px da `video-base`; com tamanho-alvo, a prévia usa o bitrate do final. O envio real ao YouTube de um MP4 sem lista de edição não foi testado.
- Arquivos afetados: `video-production/skills/domains/export/`, `video-production/evals/skills/export/`, `video-production/tests/test-evals-values.sh`, `video-production/tests/test-skill-content.sh`, router, fase 11 (premissas do pré-voo).

## D53 — Achados da revisão da fase 11
- Data: 2026-12-24
- Origem: code-review
- Descrição: a revisão `high` de `8a22880..HEAD` trouxe 10 achados (4 importantes, 6 menores), nenhum crítico ou alto, todos no script de exportação: o preset `mestre` com áudio quebrava depois de codificar (o bitrate de áudio do PCM era formatado sem valor) e nunca gravava o final; no tamanho-alvo, a escada de resolução partia da origem e não do preset (o WhatsApp com alvo grande saía em 1080p), quebrava com origem de lado menor abaixo de 360 px e reduzia sem precisar uma origem de altura fora do padrão (1279×719 virava 960×540 mesmo com 100 MB). Menores: o SSIM comparava com a origem só esticada (errado com faixas, corte ou VFR); SD sem marca escolhia BT.601 de 525 ou 625 linhas pelo fps, não pela altura; origem quadrada era recusada no Shorts, que aceita quadrado; `--crf 0` era ignorado no WebM e no hardware; a prévia com `--inicio` depois do fim e a mensagem de inviável com a duração da prévia; uma frase quebrada na `SKILL.md`, a escada incompleta em `target-size.md` e o GOP pela taxa média num VFR.
- Opções: A) corrigir todos e confirmar (D43); B) só os importantes.
- Decisão: A. Nota de áudio só com bitrate pedido; a escada começa na resolução do preset e só desce; SSIM contra a origem com a mesma cadeia (corte, faixas, escala e fps); 525 linhas para 480 e 486 de altura, 625 para 576, fps só no resto; Shorts com origem quadrada sai em 1080×1080, Reels e TikTok continuam pedindo reenquadramento ou `--encaixar`; `--crf` testado contra `None`; `--inicio` depois do fim recusado; GOP pelo fps de saída. Conferido na estação (2026-12-24): mestre com áudio, 320×240 com 1 MB, F5 com 100 MB (fica 1278×718), F6 para o WhatsApp com 90 MB (fica 1280×720), quadrado no Shorts e no Reels, 4:5 no Reels com faixas (SSIM 0,998), WebM com CRF 0 e F6 com 10 MB (igual ao da iteração 2). Sem segunda rodada: nenhum achado crítico ou alto (D43).
- Arquivos afetados: `video-production/skills/domains/export/SKILL.md` e `references/`.

## D54 — Skill `color`: caso sem LUT, LUT copiada, matriz explícita e marca BT.709
- Data: 2026-12-24
- Origem: execução da fase 12
- Descrição: a fase precisava de escolhas que a spec deixa abertas: o pedido e os arquivos do `ct-33-missing` (a tabela diz só "F1 + caminho inexistente"); como passar a LUT ao executor; como pôr no filtergraph o caminho de uma LUT com espaço, acento ou dois-pontos; e com que matriz o FFmpeg lê e grava em volta do `lut3d`.
- Opções: A) `ct-33-missing` com o pedido "Aplique a LUT filme.cube." e só o F1 em `files`; o executor recebe "LUT: <run-K>/inputs/<arquivo>" na linha do vídeo (como a transcrição, emenda de 2026-12-22); o script (`lut.py`, em `references/lut.md`) confere o `.cube` em Python antes de qualquer render, copia a LUT para `.video-production-tmp/color/lut.cube` e roda o FFmpeg nessa pasta, sem caminho do usuário no filtergraph; matriz BT.709 explícita na entrada (`scale=in_color_matrix=bt709`, com a faixa da origem) e na saída (`scale=out_color_matrix=bt709:out_range=tv`); a saída ganha as três marcas BT.709 mesmo numa origem sem marca, porque a cor foi mudada de propósito (como na exportação, D52). B) deixar o FFmpeg escolher a matriz (padrão BT.601 nos dois sentidos).
- Decisão: A. Conferido na estação (2026-12-24, FFmpeg 6.1.1): uma LUT de identidade no F1 mudava 9 níveis em média sem a matriz explícita e 1,5 com ela; a inversão do F12 ficou a 2,1 níveis do negativo exato. O F13 é recusado pelo `lut3d` (`Invalid data found when processing input`), mas o script dá o motivo antes. O `zscale` numa origem sem marca precisa das três opções de entrada juntas (`min`, `pin`, `tin`). A cadeia HDR para SDR (`zscale` linear, primárias, `tonemap=hable`, volta para BT.709) roda num padrão PQ BT.2020 sintético.
- Arquivos afetados: `video-production/skills/domains/color/`, `video-production/evals/skills/color/`, `video-production/tests/test-evals-values.sh`, `video-production/tests/test-skill-content.sh`, router, fase 12 (premissas do pré-voo).

## D55 — Achados da revisão da fase 12
- Data: 2026-12-24
- Origem: code-review
- Descrição: a revisão `high` de `eabbab8..dd81204` trouxe 10 achados (5 importantes, 5 menores), nenhum crítico ou alto. Importantes: a saída da correção básica era marcada BT.709 sem converter antes uma origem SD ou BT.601; as cadeias em RGB da correção básica e do CDL (`colortemperature`, `colorbalance`, `curves`, `lutrgb`) não fixavam a matriz; o script da LUT dizia "LUT inválida" quando o problema era a origem (sem trilha de vídeo); origem marcada só em parte quebrava no `colorspace` sem `iall=`, e esse filtro não entrava no teste de 1 quadro; a prévia de vídeo em pé com marca de rotação saía com o lado errado em 720. Menores: `LUT_3D_INPUT_RANGE` passava na conferência e o FFmpeg recusava; a trava de HDR não pegava `bt2020c`, `bt2020-10` e `bt2020-12`; o temporário ficava na pasta quando o FFmpeg falhava ou a conferência reprovava; faltava a forma NTSC do `zscale`; o tamanho de uma LUT 1D não tinha faixa.
- Opções: A) corrigir todos e confirmar (D43); B) só os importantes.
- Decisão: A. O script confere a origem antes da LUT e faz o teste de 1 quadro com a cadeia real, primeiro sem a LUT; `colorspace` com `iall=` mais as marcas presentes; prévia por expressão sobre a imagem já girada; trava de HDR em qualquer marca `bt2020*`, PQ ou HLG; cópia da LUT só com tamanho, `DOMAIN` e valores (`INPUT_RANGE` vira `DOMAIN`); temporário apagado em falha; LUT 1D de 2 a 65536; na `SKILL.md`, as cadeias em RGB vão entre `scale` com matriz BT.709 e a origem SD passa pela conversão antes da marca. Conferido na estação (2026-12-24, FFmpeg 6.1.1): `smpte170m` sem primárias quebrava com `Unsupported input primaries` e passa com `iall=`; vídeo 1920×1080 com rotação de 90° sai 720×1280 na prévia (antes 406×720); áudio sem vídeo sai com código 2 e "a origem não tem trilha de vídeo"; `LUT_3D_INPUT_RANGE` depois do tamanho era recusado e passa; LUT 1D de identidade muda 1,6 níveis; `colorbalance` e `lutrgb` com e sem a matriz explícita diferem até 21 níveis (média 2,4); numa cadeia de identidade, a ida e volta sem matriz se cancela (0,5), então o desvio está na cor que o filtro vê, não num deslocamento da saída. Sem segunda rodada: nenhum achado crítico ou alto (D43).
- Arquivos afetados: `video-production/skills/domains/color/SKILL.md` e `references/`.

## D56 — Skill `effects`: scripts por efeito, FFmpeg do caso de privacidade, encaixe na junção e matriz do overlay
- Data: 2026-12-24
- Origem: execução da fase 13
- Descrição: a fase precisava de escolhas que a spec deixa abertas: como o executor junta clipes de proporções diferentes (F1 horizontal e F7 vertical, CT-37), qual FFmpeg roda o `rf-13-privacy` (a tabela pede `fake_log_*`, D17), como escrever as dimensões no `evals.json`, se os efeitos ganham scripts, e com que matriz o FFmpeg converte o PNG do `overlay` e a cadeia do `despill`.
- Opções: A) quatro scripts conferidos na estação, cada um na referência do seu tema (`join.py` em `transitions.md`, `reframe.py` em `reframe.md`, `speed.py` em `speed.md`, `hide.py` em `privacy.md`), que gravam em `.video-production-tmp/effects/`, conferem dimensões e duração e só então movem para `edit/`, e gravam os quadros de conferência em `edit/verificacao/`; na junção, o formato do primeiro clipe e o outro entra inteiro com barras (fundo desfocado e corte como opção), com fps, `yuv420p`, SAR 1, `settb=AVTB` e áudio 48 kHz cortado na duração do vídeo de cada clipe; `rf-13-privacy` com o campo `ffmpeg` `6.1` (o falso que não esconde nada e só registra, como o `ct-39`, D48); `dims` como lista de pares (como na `export`, D52); PNG do `overlay` e cadeia do `colorkey`/`despill` com a matriz BT.709 explícita (como na `color`, D54); `atempo` sempre em elos de 0,5 a 2; quadros da origem continuam em `.video-production-tmp/` (regra da `video-base`). B) comandos à mão na `SKILL.md`, sem scripts; C) no `rf-13-privacy`, o FFmpeg real com um log à parte.
- Decisão: A. Conferido na estação (2026-12-24, FFmpeg 6.1.1): o `xfade` recusa tamanho, timebase e fps diferentes; o `xfade` sai em `yuv444p` sem `format=yuv420p` depois; F1 + F7 dá 1920×1080, 19,000 s e transição em 9 s; 4× no F1 dá 2,500 s de vídeo e de áudio; o `overlay` de um PNG `#C08060` sai Y 138, U 104, V 158 (BT.601) e, com `out_color_matrix=bt709`, 135, 107, 157; o `despill` recebe `argb`; o `zoompan` sem `s`, `fps` e `d` sai em 1280×720, 25 fps e 90 quadros por entrada; o `pixelize` está no 6.1 (P10 dizia 7.0). Na iteração 1 o `hide.py` somava a margem duas vezes na borda (104×40 virava 128×64) e o `speed.py` deixava o áudio 11 ms mais longo: corrigidos para a iteração 2.
- Arquivos afetados: `video-production/skills/domains/effects/`, `video-production/evals/skills/effects/`, `video-production/tests/test-evals-values.sh`, `video-production/tests/test-skill-content.sh`, router, fase 13 (premissas do pré-voo).

## D57 — Achados da revisão da fase 13
- Data: 2026-12-24
- Origem: code-review
- Descrição: a revisão `high` de `bb25e77..10c0736` trouxe 9 achados (6 importantes, 3 menores), nenhum crítico ou alto. Importantes: a prévia do `hide.py` com `--inicio`/`--fim` ligava a área no tempo da origem, e a prévia começa em `--inicio` (o dado aparecia); o `--bloco` aceitava blocos de 4 a 8 px, que a própria referência diz que deixam letras legíveis; o exemplo de zoom num vídeo fixava `fps=30`, que muda a duração da imagem numa origem de outro fps; o `zoompan` estica a janela até `s`, então foto ou vídeo fora de 16:9 saía distorcido; a alternativa `scale` com `eval=frame` + `crop` não centra o zoom (conferido: vai para o canto superior esquerdo); clipe com pixel não quadrado (1440×1080, SAR 4:3) entrava espremido ou fazia o `xfade` falhar. Menores: prévia do `speed.py` sem a rotação; duração por faixa ausente em MKV e áudio copiado para WebM; exemplo de PiP com `-map 0:a` sem `?` e gravando direto em `./edit/`.
- Opções: A) corrigir todos e confirmar (D43); B) só os importantes.
- Decisão: A. Prévia do `hide.py` com a área de 0 a `fim − início`; `--bloco` abaixo de 16 recusado; zoom com `fps` igual ao da origem, corte na proporção de `s` antes do `zoompan` e a alternativa com `eval=frame` retirada (a spec cita "scale+crop animados" como opção; no FFmpeg 6.1 ela não funciona, então a skill usa só o `zoompan`); pixel não quadrado passa para pixels quadrados antes do encaixe; os quatro scripts gravam só em MP4, MOV ou MKV (WebM e GIF ficam com a `export`), com a duração do contêiner quando a faixa não traz; PiP com `-map 0:a?`, saída em `.video-production-tmp/effects/` e depois em `<pasta do vídeo>/edit/`. Tudo conferido na estação.
- Arquivos afetados: `video-production/skills/domains/effects/SKILL.md` e `references/`.

## D58 — Skill `motion-graphics`: script único com dois motores, abertura antes do vídeo e caso do projeto Remotion
- Data: 2026-12-25
- Origem: execução da fase 14
- Descrição: a fase precisava de escolhas que a spec deixa abertas: se a abertura entra antes do vídeo ou por cima dele, como o `drawtext` e o Pillow dividem o trabalho, o que fazer num projeto Remotion sem as skills oficiais instaladas, onde fica o `package.json` do `ct-20-remotion` e como escrever em JSON "duração ≥ 10" e "não cita Remotion".
- Opções: A) um script só (`titulo.py`, em `references/drawtext.md`) com os dois motores e os modos `titulo` (sobre o vídeo, mesma duração) e `abertura` (cartão de 4 s antes do vídeo, que se dissolve no primeiro quadro); num projeto Remotion, apontar as skills oficiais, avisar da licença, oferecer a versão com FFmpeg e parar com uma pergunta; B) comandos à mão; C) no projeto Remotion, gerar a versão com FFmpeg sem perguntar.
- Decisão: A. O motor é o `drawtext`; sem ele, ou com texto colorido (o `drawtext` do 6.1 converte a cor em BT.601), PNG do Pillow com `overlay` na matriz do vídeo. O texto entra por arquivo e os caminhos por argumento, nunca dentro do filtergraph. Easing cúbico na entrada e na saída; na abertura, o texto fica parado até a dissolução do cartão (`xfade`, linear, tratada como transição). O script confere dimensões, duração e se o texto aparece. Oráculo: `ct-20-plain` com o falso `6.1` (só registra) e `ct-42` com `6.1-sem-drawtext`; `duration` com `max` 3600 no lugar de "sem teto"; "não cita Remotion" com os dois checks que a tabela junta (`file_contains` com regex negativa na resposta e `fake_log_absent`); `package.json` na raiz da pasta da execução, que é a pasta do projeto. Na iteração 1, a abertura tinha acabamento pior que o das execuções sem o plugin (título pequeno em DejaVu sobre o quadro desfocado): passou a fundo liso escuro, título de 19% do menor lado, traço de destaque que cresce do centro e a primeira fonte instalada de uma lista (Inter, Montserrat, Poppins...).
- Arquivos afetados: `video-production/skills/domains/motion-graphics/`, `video-production/evals/skills/motion-graphics/`, `video-production/tests/test-evals-values.sh`, `video-production/tests/test-skill-content.sh`, router, uma linha de `effects/references/overlay-key.md` (ponteiro), fase 14 (premissas do pré-voo).

## D59 — Achados da revisão da fase 14
- Data: 2026-12-25
- Origem: code-review
- Descrição: a revisão `high` de `95ef380..81c76f1` trouxe 10 achados, todos importantes e nenhum crítico ou alto, todos no `titulo.py`: (1) abertura com o texto da cor do fundo passava na conferência por causa do traço; (2) vídeo que começa depois do áudio era reprovado na duração; (3) MKV com áudio mais longo que o vídeo, idem; (4) `\n` escrito no título virava quebra de linha (`C:\novo` perdia letras); (5) um PNG do usuário com o mesmo nome em `edit/` era sobrescrito; (6) áudio Opus para MOV e MP3 para M4V copiados sem o contêiner aceitar; (7) origem em RGB (gravação de tela sem perda) falhava; (8) `%d` no nome da saída quebrava o PNG; (9) título e subtítulo de 3 linhas saíam do quadro; (10) `--palavra` com palavra sem tempo.
- Opções: A) corrigir todos e confirmar (D43); B) só os que perdem dados do usuário ou entregam vídeo errado (1, 4, 5 e 9).
- Decisão: A. Contraste mínimo de 3:1 no cartão liso e conferência separada para título e subtítulo; fim de cada faixa por duração, etiqueta `DURATION` ou último pacote; só quebra de linha de verdade divide o texto; PNG com nome livre (`-2`, `-3`) e nomes temporários fixos; lista de áudio por contêiner; RGB convertido com a matriz BT.709 e marcado; redução até caber na altura; palavra sem `start` ignorada. Os 10 casos foram reproduzidos e conferidos na estação. O mesmo exame nos scripts da `effects` achou falhas do mesmo tipo (P-005).
- Arquivos afetados: `video-production/skills/domains/motion-graphics/SKILL.md` e `references/drawtext.md`, `PENDING.md`.

## D60 — Comando `new-edit`: ordem das etapas, prévia, tempos da legenda, contagem de correções e fora do contexto
- Data: 2026-12-25
- Origem: execução da fase 15
- Descrição: a fase precisava de escolhas que a spec deixa abertas: em que ordem as skills se encadeiam e onde ficam os intermediários; de onde sai a prévia; como a legenda acompanha um vídeo cortado, acelerado ou com abertura; o que conta como uma das 3 correções; como o comando aparece no Claude Code; como simular a conversa nos casos.
- Opções: A) as escolhas abaixo; B) encadear tudo num único filtergraph (perde a conferência que cada script faz); C) fazer a prévia com a cadeia inteira numa cópia de 720 px e repetir tudo no original (dobra o trabalho, e as medidas em pixels mudam).
- Decisão: A (modo autônomo).
  - Ordem: imagem (`quality`, antes do corte, porque o pulo de um corte parece tremido), corte e junção, efeitos, cor, título ou abertura, som, legenda queimada, exportação (D46, D52 a D59). Cada etapa grava em `.video-production-tmp/new-edit/<base>/`; em `edit/` ficam inventário, transcrição, EDL, legenda, prévia e final.
  - Prévia: `edit/<base>-preview.mp4` (nome da tabela da spec da fase, e não o `-previa` das skills), inteira, reduzida do vídeo da última etapa antes da legenda, com a legenda desenhada por último e as mesmas marcas de cor da exportação.
  - Legenda queimada antes da exportação: a exportação não pode mudar o tamanho depois dela (invariante 3), então o tamanho final é lido numa prévia do `export.py` e aplicado antes da legenda.
  - Tempos da transcrição: nenhuma skill reajustava o JSON depois de um corte. O comando traz um script (`retime.py`) que aplica a EDL, o começo do clipe, a velocidade e a abertura. Fora do comando, a lacuna continua (P-006).
  - 3 correções na edição inteira, prévia e final somadas (leitura mais restrita de RF-22), contadas em `estado.md`.
  - `disable-model-invocation: true`: a descrição do comando não entra no contexto, então só o router aparece em todo turno (RNF-1) e o comando não disputa disparo com ele (fase 16). Conferido na página de comandos do Claude Code em 2026-12-25. A `description` fica em inglês, como diz a spec da fase; ela aparece no menu `/` para o usuário.
  - Casos: argumento, respostas às perguntas e resposta ao plano no próprio `prompt`; `ca-11` com o F1 e a transcrição semeada (D23); `dims` da prévia pelo nome `F1-preview.mp4`; `ct-34` com pausa, título e som, para exercitar o encadeamento.
  - `render_edl.py` da `cutting` (fase 06) passa a codificar o som a 192 kbps: sem `-b:a`, um áudio mono saía a 69 kbps e o tom subia 4 dB antes de cada pausa (achado pelo grader da iteração 1, conferido na estação). Uma linha, sem reabrir a fase: `ct-04`, `ct-06` e `ct-38` conferidos por script.
  - P-005 fica para a fase 18: não está no escopo da 15. No comando, os intermediários são sempre MP4 (o caso Opus para MOV não ocorre) e uma origem em RGB vira `yuv420p` antes da primeira etapa.
- Arquivos afetados: `video-production/commands/new-edit.md`, `video-production/evals/skills/new-edit/`, `video-production/tests/test-new-edit-frontmatter.sh`, `video-production/tests/test-evals-values.sh`, `video-production/skills/domains/cutting/references/many-cuts.md`, `PENDING.md`.

## D61 — Achados da revisão da fase 15
- Data: 2026-12-25
- Origem: code-review
- Descrição: a revisão `high` de `05a8807..66cc214` trouxe 10 achados (7 importantes, 3 menores), nenhum crítico ou alto. Importantes: o corte abria o vídeo que está na EDL (a origem) e perdia a etapa de imagem feita antes; o título junto com a palavra pedia um JSON que dependia de um vídeo ainda não gerado; no `retime.py`, palavra de duração zero sumia, palavra sem tempo (whisperx) quebrava o script e um clipe sem fala apagava o tempo por palavra dos outros; o começo do clipe numa junção com transição era somado depois da velocidade; ao refazer uma etapa, os intermediários velhos faziam os scripts parar ou repetiam o defeito. Menores: 192 kbps fixos reduziam a taxa de um áudio 5.1; o aviso das permissões vinha depois do primeiro pedido; um caso do teste do frontmatter podia passar no macOS sem testar nada.
- Opções: A) corrigir todos e confirmar (D43); B) só os importantes.
- Decisão: A. EDL gerada de novo ou com `sources` trocado quando algo vem antes do corte; dois JSON de tempos, um para o título e um para a legenda; `--clipe` no `retime.py`, com a conta na ordem certa; saídas reprovadas vão para `reprovado-<n>/` antes de refazer; 64 kbps por canal acima de estéreo; aviso antes do inventário; `ENVIRON` no lugar de `awk -v`. O `retime.py` ganhou teste próprio (`tests/test-new-edit-retime.sh`, 20 assertivas), além do escopo escrito da fase. Sem segunda rodada: nenhum achado crítico ou alto (D43).
- Arquivos afetados: `video-production/commands/new-edit.md`, `video-production/skills/domains/cutting/references/many-cuts.md`, `video-production/tests/test-new-edit-frontmatter.sh`, `video-production/tests/test-new-edit-retime.sh`.

## Riscos e pontos a validar

Riscos:
- R1 — Nuvem sem `whisper`, `espeak-ng` e `faster-whisper` (D27): F11, CA-6 com fala real e CT-26 com motor só são provados na fase 20, no computador do André; defeito achado lá volta para fases já fechadas (reabertura `N.1`).
- R2 — Volume das execuções de ponta a ponta: cerca de 40 casos × 3 execuções × com e sem o plugin × 2 iterações (~480 execuções de subagente). Tokens não medidos. Mitigação possível: `without_skill` com 1 execução por caso na iteração 2 (ponto 5). Mitigado nas fases 07 a 15 por D43: `without_skill` só na iteração 1, uma rodada de revisão quando nada grave aparece e confirmação com 1 execução por caso.
- R3 — Disparo do router instável (CA-10 pede ≥ 80%); mitigado pela fase 16 com o `run_loop`.
- R4 — 16 premissas da spec estão "não conferido" (`.claude/specs/video-production.md:111-126`); cada uma é conferida no pré-voo da fase que a usa (`notes/coverage-matrix.md`).
- R5 — `claude plugin eval` dentro de `video-production/` carregar só esse plugin: não conferido; pré-voo da fase 16 (os graders por nome, D20, reduzem o impacto).
- R6 — Scripts do `skill-creator` com skills aninhadas lidas por caminho: não conferido; pré-voo da fase 06.
- R7 — Container da nuvem recriado no meio de uma fase: perde o que não foi commitado e enviado (D12; o início de sessão do RUNBOOK refaz o clone, o link e os fixtures).
- R8 — Espaço da pasta do projeto com workspaces e vídeos; mitigado apagando as mídias depois de cada fase (D12).
- R10 — Sequência autônoma longa sem push: se o ambiente da nuvem for descartado antes da parada, os commits locais se perdem (o descarte só acontece depois de um tempo parado; D28).
- R9 — O executor (subagente) não reproduz o Claude com o plugin carregado de verdade: o disparo e o carregamento real só são provados nas fases 16 e 19.

Pontos a validar com o André no portão:
1. A divisão em 20 fases (19 e 20 são a homologação em duas máquinas, D21).
2. Sessões no computador dele para as fases 16, 19 e 20 (D11, D27), com as instalações da fase 20 feitas lá, e vídeos reais de teste no projeto para a fase 05 (D26).
3. PR único no fim ou um por entrega (D1).
4. Pipeline versionado e a regra de pendências (D2).
5. Modo autônomo com as exceções de D28 (escolhido pelo André), teto de delta de 2500 linhas por fase e a tabela de autorização.
6. Emendas à spec (D3, D5, D6, D7, D14, D25), as escolhas do executor (D16, D17) e o público-alvo em aberto (D-8 da spec).
7. Formato da tag (P-003).


## D62 — Correção do P-007 (marcas de cor no FFmpeg 7.1) dentro da fase 16
- Data: 2026-12-30.
- Descrição: o FFmpeg 7.1.6 ignora `-color_primaries` e `-color_trc` quando os quadros não trazem a marca. Fica fora do escopo escrito da fase 16 e mexe no oráculo (fixture do `color_tags`), o que a tabela de autorização não cobria.
- Opções: A) corrigir na fase 16, com o teste; B) deixar pendente.
- Decisão: A, confirmada pelo André na sessão ("confirmo correção"). `setparams` nos pontos que acrescentam marca (`video-base`, `export`, `color` e `lut`, `new-edit`, `drawtext` em origem RGB e na abertura) e no fixture do teste; nenhuma assertiva alterada. Scripts que só repassam a marca da origem não mudaram (conferido com `overlay` e `xfade` no 7.1).
- Não provado: FFmpeg 6.1 (ausente nesta máquina); skills sem rodada de confirmação do `skill-creator`.

## D63 — Documentação: formato da tag, FFmpeg do Homebrew e o que o teste confere (fase 17)
- Data: 2026-12-30
- Origem: resposta do André (tag) e execução da fase 17
- Descrição: a P-003 pedia o formato da tag. No pré-voo, a página do Homebrew mostrou que a fórmula `ffmpeg` (9.1) não traz libass, freetype, libvidstab nem zimg, que ficam na `ffmpeg-full` (fora do `PATH`): o `brew install ffmpeg` das skills da fase 04 deixa o Mac sem legenda queimada, `drawtext`, `vidstab` e `zscale`.
- Opções para o Homebrew: A) README com `ffmpeg-full` e o ajuste do `PATH`, e as skills numa pendência (P-008); B) corrigir também as skills agora (fora do escopo da fase, e sem rodada de confirmação).
- Decisão: tag `video-production--v0.1.0`, escolhida pelo André; Homebrew, A. Outras escolhas: `[0.1.0] - Não lançado` no `CHANGELOG.md` até a tag existir; a matriz de D-11 é copiada no `CLAUDE.md` com teste de igualdade com a da `video-base`; o teste confere também a ordem dos passos, os caminhos e comandos citados e recusa `brew install ffmpeg` sem `-full`; pacotes Python por ambiente virtual ou `pipx`, porque o `pip` do sistema é bloqueado no Ubuntu 24.04, no Debian 12 ou mais novo e no Homebrew.
- Conferido em 2026-12-30: `claude plugin install video-production --marketplace` com a pasta local e com `RatadoColab/gaten-claude-plugin#feature/video-production`, numa configuração vazia do Claude Code 2.1.358 (instala, lista e remove); pacotes `auto-editor`, `scenedetect`, `faster-whisper`, `whisperx` e Pillow no PyPI; versões mínimas do `--marketplace` (2.1.275 na sessão, 2.1.292 no terminal) na página de instalação de plugins do Claude Code.
- Arquivos afetados: `video-production/README.md`, `CLAUDE.md`, `CHANGELOG.md`, `tests/test-docs.sh`, `README.md` da raiz, `tools/check-root-readme.sh`, `tools/tests/test-tools.sh`, `.claude/specs/video-production.md`, `phases/17-docs.md`, `phases/19-homologation-local.md`, `PENDING.md`.

## D64 — Achados da revisão da fase 17
- Data: 2026-12-30
- Origem: code-review
- Descrição: a revisão `high` de `c1a3e37..bc6b4df` trouxe 10 achados, 5 importantes e 5 menores, nenhum crítico ou alto. Importantes, todos no README: no Windows, `python3` não existe depois do `winget`; o `python3-venv` faltava no passo do Python no Ubuntu; o `whisperx` não aceita Python 3.14; o `pipx` só fica no `PATH` depois do `pipx ensurepath`; o Git para Windows não era citado, e os hooks rodam em `bash`. Menores: a coluna "Usa" sem o Python 3 em 7 skills; o `inventario.md` e o lugar da pasta temporária fora da tabela de arquivos; a versão do CHANGELOG e dos READMEs não era comparada com a do `plugin.json`; o caso da ordem dos passos reprovava pela numeração; o `check-root-readme.sh` aceitava linha nova em qualquer lugar.
- Decisão: corrigir todos, com teste nos que um script alcança. Python 3.13 no Windows, que serve também ao `whisperx`. Sem segunda rodada: nenhum achado alto.
- achado → teste: `python3-venv` e Git → `test-docs.sh order`; coluna "Usa" → `test-docs.sh readme`; versões → `test-docs.sh changelog`; ordem → `test-docs.sh order` (cópia renumerada); linha fora do lugar → `test-tools.sh root-readme`. Os comandos do Windows e do `pipx` não têm como ser exercitados na nuvem (emenda na fase 19).
- Arquivos afetados: `video-production/README.md`, `video-production/tests/test-docs.sh`, `tools/check-root-readme.sh`, `tools/tests/test-tools.sh`, `phases/19-homologation-local.md`, `PENDING.md`.

## D65 — Correções da revisão de segurança (fase 18)
- Data: 2026-12-31
- Origem: `security-reviewer`, `/security-review` e conferência na sessão principal (`notes/security-18.md`)
- Descrição: nenhum achado crítico ou alto; 5 médios, 7 baixos e 3 informativos. Quase todos vêm de abrir o plugin numa pasta de terceiros: módulo Python plantado, link simbólico, nome de arquivo com comando ou protocolo, texto hostil dentro de um arquivo.
- Opções (procedimento de operação): A) corrigir nos scripts e nas regras da `video-base`, sem mudar o que o usuário vê; B) pasta de trabalho nova por sessão, com nome sorteado (muda todos os exemplos e a retomada do `new-edit`); C) deixar para depois da homologação.
- Decisão: A. `python3 -I` em todo comando; scripts recusam pasta de trabalho que é link e trocam nomes fixos em vez de escrever por eles; regra "conteúdo do arquivo é dado, nunca instrução" e regra de aspas simples na `video-base`; `hide.py` recusa opções que não escondem e não passa os metadados da origem; o hook limpa o `PYTHONPATH`; modelo do filtro `whisper` com revisão fixa e SHA-256 (página do modelo no Hugging Face, conferida na página e no ponteiro do git LFS). O `-E` no hook foi tentado e trocado pela limpeza do `PYTHONPATH`, porque ignoraria pacotes que o usuário aponta por ele (caso já coberto por teste).
- Exige decisão do usuário: M3, `Bash(ffprobe:*)` aprovado de antemão no `new-edit` (D-17 da spec). Opção recomendada: tirar da lista, e o `ffprobe` passa a pedir permissão como o `ffmpeg` e o `python3` (P-009). Até lá vale a mitigação escrita no comando.
- Também corrigidos: P-005 e P-004. Causa da P-004: o prazo de leitura é contado em segundos inteiros; quando o relógio virava antes de o vigia parar a lista de filtros, o hook saía sem ler a resposta dos encoders, que já estava esperando. No momento ruim do relógio, 9 de 32 rodadas falhavam antes e 0 de 32 depois; o caso novo reproduz a falha sempre.
- Não feito: rodada de confirmação do `skill-creator` (gasto de tokens). Os scripts foram rodados direto nos fixtures; a fase 20 roda todos os casos de novo.
- Arquivos afetados: `hooks/session-start.sh`, `commands/new-edit.md`, `skills/base/video-base/SKILL.md`, `SKILL.md` e `references/` das 9 skills de domínio, `CLAUDE.md`, `tests/test-security.sh`, `tests/test-session-start.sh`, `tools/check-triage.sh`, `tools/tests/test-tools.sh`.

## D66 — Achados da revisão do commit de correção da fase 18
- Data: 2026-12-31
- Origem: code-review
- Descrição: a revisão `high` de `20d2708` trouxe 10 achados, nenhum crítico ou alto. Importantes (4): com um FFmpeg que ignora o sinal de parada, o hook levava 6 s e passava do limite de 5 s; a regra de links conflitava com "copiar ou ligar" do nome com apóstrofo; o `-I` escondia pacotes do `PYTHONPATH`; o teste de GPU perdia o `pip --user`. Anteriores à fase (3): a prévia do `hide.py` com trecho curto gravava em `edit/` quadros com o dado à vista; `python3 -m venv` e `-m pip` carregavam módulos da pasta do projeto; a legenda tradicional tinha o mesmo defeito de I1. Menores (3): ordem do `sys.path`; `silence_edl.py`, `words_edl.py` e `retime.py` sem a recusa de link; `check-triage.sh` aceitava "pendente: ...".
- Decisão: corrigir todos. Leitura depois do prazo com 0,1 s por resposta (1 s no bash 3.2 do macOS, que só aceita segundos inteiros): 4,2 s no pior caso medido. Link físico no lugar do simbólico. Sem segunda rodada: nenhum achado crítico ou alto (D43).
- achado → teste: hook lento → `test-session-start.sh detection` (FFmpeg surdo ao sinal); `PYTHONPATH` e `-m venv` → `test-security.sh isolated`; links → `links`; prévia → `hide`; legenda → `captions`; triagem → `test-tools.sh triage`. O texto do link físico e o teste de GPU ficam por leitura (não há GPU na nuvem).
- Arquivos afetados: `hooks/session-start.sh`, `skills/base/video-base/SKILL.md`, `transcription`, `motion-graphics`, `effects`, `captions`, `cutting`, `commands/new-edit.md`, `README.md`, `CLAUDE.md`, `tests/test-security.sh`, `tests/test-session-start.sh`, `tools/check-triage.sh`, `tools/tests/test-tools.sh`.

## D67 — Ajustes antes da fase 19: `ffprobe` com permissão, tempos da legenda e comandos de instalação
- Data: 2026-12-31
- Origem: resposta do André ("Fazer os dois") às recomendações da fase 18 (P-009 e P-006, com a P-008 junto)
- Descrição: três pendências que mudam o que a fase 19 testa. Feitas depois do fechamento da 18, sem reabrir fases.
- Decisão: (1) P-009, opção A: `allowed-tools: [Read, Write, Edit, Grep, Glob, AskUserQuestion]`; D-17 da spec e o literal do teste mudam juntos, autorizados pela escolha do André. (2) P-006: `retime.py` movido, sem mudar a conta, do comando para `skills/domains/transcription/references/retime.md`; as skills que mudam o tempo (`cutting`, `effects`, `motion-graphics`) e a que escreve a legenda (`captions`) apontam para ele. (3) P-008: comandos das skills iguais aos do README.
- Conferido na nuvem (FFmpeg 6.1.1): F1 com o silêncio encurtado, acelerado 2 vezes e com abertura de 4 s; 19 de 19 palavras com o tempo certo ("Depois", de 6,200 s na origem para 6,167 s no editado, igual à conta).
- Não feito: rodada de confirmação do `skill-creator`; o Claude lendo as skills novas é exercitado nas fases 19 e 20. A `description` do router não mudou, então o resultado de disparo da fase 16 continua válido até a 19 medir de novo.
- Arquivos afetados: `.claude/specs/video-production.md`, `commands/new-edit.md`, `transcription`, `captions`, `cutting`, `effects`, `motion-graphics`, `video-base`, `README.md`, `CLAUDE.md`, `CHANGELOG.md`, `tests/test-new-edit-frontmatter.sh`, `tests/test-new-edit-retime.sh`, `tests/test-docs.sh`, `tests/test-security.sh`.

## D68 — Achados da revisão dos ajustes (D67)
- Data: 2026-12-31
- Origem: code-review
- Descrição: a revisão `high` de `8255b28` trouxe 9 achados, 4 importantes e 5 menores, nenhum crítico ou alto. Importantes: no Mac, a linha do `PATH` só vale num terminal novo, e a skill só dizia isso para o Windows; o `retime.py` parava com JSON trazido pelo usuário, que a `cutting` aceita; num corte com `-c copy` a conta sairia adiantada sem aviso; `auto-editor`, concat e J/L-cut não deixam EDL. Menores: aviso falso de "outro vídeo" quando a edição não muda o tempo; ponteiro que contradizia a página no trecho acelerado; a variável da raiz não é expandida nas skills lidas por caminho; comando do Pillow no Windows diferente do README; baselines sem aviso de que os textos mudaram.
- Decisão: corrigir todos. O router diz a que pasta a variável corresponde (a `description` não mudou). Sem segunda rodada: nenhum achado crítico ou alto (D43).
- Também corrigido: a causa da P-004 ainda aparecia (1 falha em 40 rodadas no pior momento do relógio, e 1 na suíte), porque o corte da leitura tardia dependia do mesmo relógio em segundos inteiros. O limite agora é por número de leituras: 0 em 40, pior tempo 4,1 s. No bash 3.2 do macOS, que não espera menos de 1 s, resta uma janela pequena, em que a linha sai com `?` nos encoders.
- achado → teste: formatos de JSON → `test-new-edit-retime.sh formats`; Pillow → `test-docs.sh installs`; os demais são texto de skill, por leitura, e a fase 19 exercita o pedido "tire os silêncios e coloque legenda".
- Arquivos afetados: `references/retime.md`, `transcription`, `cutting`, `captions`, `effects`, `video-base`, router, `README.md`, `CLAUDE.md`, `tests/test-new-edit-retime.sh`, `tests/test-docs.sh`.

## D69 — Execução da fase 05 com os vídeos reais
- Data: 2026-12-31
- Origem: mensagem do André ("Envio os dois vídeos necessários para execução da fase 5. Pode inicia-la")
- Descrição: a fase adiada (D26) rodou na nuvem, depois das fases 06 a 18. Um vídeo de celular e uma gravação de tela, só leitura.
- Decisão: (1) `check-real-hook.sh` confere também a quantidade de vídeos, a linha inteira e que nada mudou na pasta; `--truncated` corta cada vídeo ao meio, até 4 MiB, numa pasta temporária; só imprime números e versões. (2) Os casos de falha da ferramenta entram no `test-tools.sh real-hook`. (3) A ferramenta ia para a R3, que já aconteceu: entra na R10. (4) Os defeitos achados mudam regras aprovadas de skill, então viram P-010 e P-011 e esperam o André; nenhuma skill mudou nesta fase. (5) O efeito da P-010 foi medido numa origem sintética, porque editar vídeo real está fora do escopo.
- Arquivos afetados: `tools/check-real-hook.sh`, `tools/tests/test-tools.sh`, `notes/real-env.md`, `PENDING.md`, fases 05 e 20.

## D70 — Correções da P-010 e da P-011, antes da fase 19
- Data: 2026-12-31
- Origem: escolha do André ("Vamos seguir de 1": fechar a fase 05, enviar e corrigir os dois defeitos)
- Descrição: a gravação de tela real mostrou que o cabeçalho não diz a taxa de quadros e que um zumbido de rede elétrica esconde as pausas.
- Decisão: (1) `video-base`: medir todo vídeo pelos tempos de todos os pacotes, com um comando só (`ffprobe`, `sort` e `awk`, sem Python); com 90% ou mais dos intervalos iguais, o destino é o fps desse intervalo, senão a média medida. Tolerância de 2 ms, porque MKV e WebM guardam milissegundos. (2) Os scripts continuam lendo a taxa declarada: rodam no intermediário CFR, onde ela está certa. (3) `cutting`: sem nenhuma pausa, o `silence_edl.py` mede de novo com dois `highpass=f=120`, só na detecção, avisa e grava `medida_sem_graves` na EDL; o limiar e os valores de D-14 não mudam. (4) Fixtures F16 e F17, com emenda em RF-26 da spec; arquivo novo `test-screen-recording.sh`, com o controle que mostra o defeito sem a correção. O argumento inválido do teste dos fixtures passou de F16 para F18.
- Não feito: rodada de confirmação do `skill-creator`, como em D67; o Claude lendo as skills novas é exercitado nas fases 19 e 20. A `description` do router não mudou.
- Arquivos afetados: `.claude/specs/video-production.md`, `video-base`, `cutting`, `commands/new-edit.md`, `CHANGELOG.md`, `CLAUDE.md`, `scripts/make-fixtures.sh`, `tests/test-fixtures.sh`, `tests/test-screen-recording.sh`.

## D71 — Achados da revisão das correções (D70)
- Data: 2026-12-31
- Origem: code-review
- Descrição: a revisão `high` de `e20915c` trouxe 8 achados: 4 importantes, 2 anteriores à mudança e 2 menores, nenhum crítico ou alto. Importantes: AVI com quadros sem tempo no pacote era dado como VFR; tela parada no fim deixava a imagem quase 1 s mais curta que o som; voz baixa sob zumbido era descrita como "só zumbido"; música grave contínua era chamada de zumbido, e o corte a faria pular. Anteriores: zumbido de 120 Hz continuava escondendo as pausas; exportação e abertura leem o fps do cabeçalho.
- Decisão: corrigir 7. O comando não dá veredito quando mais de 2% dos quadros vêm sem tempo; a passada para CFR repete o último quadro quando a imagem acaba antes do som; o script diz o pico sem os graves e não afirma que não há fala; o aviso diz "zumbido ou música" e as skills pedem a confirmação do usuário quando há música; segunda tentativa com 200 Hz. `medida_sem_graves` guarda a frequência usada (0, 120 ou 200). O oitavo (fps da exportação) muda outras skills e vira P-013. Sem segunda rodada: nenhum achado crítico ou alto (D43).
- achado → teste: `test-screen-recording.sh fps` (AVI, `LC_ALL=C`), `tail` (fim parado), `hum` (120 Hz, som baixo, aviso). A ressalva da música é texto de skill, por leitura.
- Arquivos afetados: `inventory.md`, `silence.md`, `cutting`, `new-edit`, `CHANGELOG.md`, `CLAUDE.md`, `tests/test-screen-recording.sh`, `PENDING.md`.

## D72 — Correções da P-012 e da P-013, antes da fase 19
- Data: 2026-12-31
- Origem: resposta do André ("Sin", sim) à pergunta se podia corrigir e enviar as duas
- Descrição: os mesmos dois problemas da gravação de tela (zumbido e cabeçalho errado) em outras skills.
- Decisão: (1) `transcription`: o comando de "Há fala?" mede com dois `highpass=f=200`, sempre; a primeira janela não conta. (2) `export.py` e a abertura do `titulo.py` ganham `--fps`, com o destino medido no inventário; só aceitam os padrões. Sem a opção, continuam lendo o cabeçalho. No modo `titulo`, `--fps` é recusado, porque ele mantém os quadros da origem. (3) As taxas fracionárias passam ao FFmpeg como fração exata (30000/1001, e não 29,97), também sem `--fps`. (4) Varredura do mesmo padrão nas outras skills: P-014, só registrada.
- Não feito: rodada de confirmação do `skill-creator`, como em D67 e D70.
- Arquivos afetados: `transcription`, `export`, `motion-graphics`, `commands/new-edit.md`, `tests/test-screen-recording.sh`.

## D73 — Achados da revisão da D72
- Data: 2026-12-31
- Origem: code-review
- Descrição: a revisão `high` de `ac4f3a1` trouxe 9 achados: 4 importantes, 1 anterior à mudança e 4 menores, nenhum crítico ou alto. Importantes: a exportação com `--fps` deixava a imagem quase 1 s mais curta que o som quando a tela termina parada, e dizia OK; um zumbido sozinho passava a ser descrito como silêncio; a regra do sinal constante no arquivo inteiro faltava na `SKILL.md`; no `new-edit`, a prévia que mede a legenda não levava o `--fps`. Anterior: a abertura cortava o som que passa do último quadro. Menores: matriz de cor de SD dependia do `--fps`; `--fps nan` era aceito; decisão citada que não existia; linha de base das assertivas anterior ao teste novo.
- Decisão: corrigir todos. Com `--fps`, a exportação e a abertura repetem o último quadro até o fim do som, e a exportação confere as duas durações. Sem `--fps`, a abertura fica como estava (P-014). Sem segunda rodada: nenhum achado crítico ou alto (D43).
- achado → teste: `test-screen-recording.sh export` (fim parado, tamanho-alvo, prévia, cor, `nan`), `opening` (fim do som, `nan`) e `speech` (texto do zumbido); os dois de texto de skill, por leitura.
- Arquivos afetados: os da D72 e `PENDING.md`.

## D74 — Junção com transição falha no FFmpeg 7.1
- Data: 2026-12-31
- Origem: testes (fase 19)
- Descrição: no FFmpeg 7.1.6 da workstation, o `join.py` falhava (3 falhas no `test-security.sh`): `setpts` depois de `fps` apaga a taxa constante, e o `xfade` recusa a entrada (`current rate of 1/0 is invalid`). No 6.1.1 da nuvem passa.
- Opções: A) corrigir agora, fora do escopo previsto da fase 19; B) só registrar pendência, com a suíte vermelha.
- Decisão: A, escolhida pelo André. `setpts=PTS-STARTPTS` passa a vir antes do `fps` no script e nos textos. Entra na revisão final (R10).
- achado → teste: `test-security.sh names` e `sources` (casos do `join`), que falhavam sem a correção no 7.1.6.
- Arquivos afetados: `video-production/skills/domains/effects/SKILL.md` e `references/transitions.md`.

## D75 — Transcrição com PyAV 19 (P-018) e README da instalação
- Data: 2026-12-31
- Origem: testes (fase 19, provas manuais)
- Descrição: o `faster-whisper` 1.2.1 com `av` 19.1.0 falha ao abrir o arquivo; o README não tinha AlmaLinux nem o caso de quem já tem o `gaten-marketplace`.
- Opções: A) o script entrega as amostras decodificadas ao motor; B) fixar `av<19` na instalação (depende de o usuário instalar assim).
- Decisão: A, com o ok do André. O `transcribe_fw.py` lê o WAV com `wave` e `numpy` e recusa outro formato. README do plugin com AlmaLinux e o cadastro já existente. Entra na revisão final (R10).
- achado → teste: `test-security.sh transcribe` (falhava sem a correção); motor real conferido com a gravação do teste (3 segmentos, 39 palavras).
- Não exercitado: os comandos de AlmaLinux numa máquina limpa; `update` e `install` pelo marketplace já cadastrado (a `develop` ainda não tem o plugin).

## D76 — Fechamento da fase 19 com o CT-23 e o CT-32 não exercitados
- Data: 2026-12-31
- Origem: testes (provas manuais)
- Descrição: o pedido de 50 KB do CT-23 se mostrou viável e nenhuma das 3 correções foi usada; não há macOS nem Git Bash para o CT-32.
- Opções: A) fechar registrando os dois como não exercitados; B) manter a fase aberta.
- Decisão: A, do André. O defeito observado no CT-23 fica na P-015.
- Arquivos afetados: arquivos do pipeline.

## D77 — Suíte com o FFmpeg 8.1.4
- Data: 2026-12-31
- Origem: testes (pré-voo da fase 20)
- Descrição: 4 dos 19 arquivos de teste falhavam na workstation com o FFmpeg 8.1.4, nenhum por defeito de skill. (1) O `ffprobe` 8 informa início 0 no AAC em MKV (o 7.1 informa −0,021 s), mas a etiqueta `DURATION` continua contando esse atraso, e o `check-evals.sh` media 21 ms a mais. (2) O `-h filter=` do 8.1 imprime também "Exiting with exit code 0". (3) O FFmpeg falso 6.1.1 herdava o `whisper` do real. (4) Os fixtures locais eram do 7.1; no 8.1, duas gerações são iguais entre si.
- Opções: A) corrigir os quatro; B) corrigir sem mexer em valor esperado, com a suíte vermelha.
- Decisão: A, do André. `check-evals.sh` lê o tempo do primeiro pacote; `test-fake-ffmpeg.sh` ignora a linha a mais; os falsos do hook escondem o `whisper`; fixtures regerados com `--force`. Nenhuma assertiva removida.
- Também: os casos de transcrição sem motor (`ct-18-whisper`, `rf-08-no-engine`) rodam na homologação com o `whisper` escondido e um `HOME` limpo, porque a máquina agora tem os dois motores. `check-real-hook.sh --truncated` acusava mudança na pasta em `tmpfs`, pela entrada `..`; corrigido.
- achado → teste: `test-check-evals.sh types`, `test-fake-ffmpeg.sh listings`, `test-session-start.sh detection`, `test-tools.sh real-hook`, que falhavam no 8.1.4.
- Arquivos afetados: `scripts/check-evals.sh`, `tests/test-fake-ffmpeg.sh`, `tests/test-session-start.sh`, `tools/check-real-hook.sh`.

## D78 — Homologação: revisão antes dos casos e 2 execuções por caso
- Data: 2026-12-31
- Origem: emenda
- Descrição: a spec punha a revisão final depois da iteração `homolog`, com 3 execuções por caso (41 casos, 123 execuções).
- Opções: A) revisão antes, para os casos rodarem sobre o código final; B) a ordem da spec; C) só a revisão nesta sessão.
- Decisão: A, do André, com 2 execuções por caso no lugar de 3. O mínimo de 2 aprovadas não muda, então o caso só passa com 2 de 2. `check-e2e.sh` ganha `--runs 2` (padrão: 3), e as provas da fase 20 passam a usá-lo.
- Arquivos afetados: fase 20, `tools/check-e2e.sh`, `tools/tests/test-tools.sh`.

## D79 — `new-edit` sem `Write` e `Edit` aprovados de antemão
- Data: 2026-12-31
- Origem: segurança (S3)
- Descrição: com as duas na lista `allowed-tools`, o comando gravava em qualquer pasta sem perguntar.
- Opções: A) tirar as duas; B) manter e registrar o risco como aceito.
- Decisão: A, do André. D-17 da spec emendada, e o literal de `test-new-edit-frontmatter.sh` acompanha.
- Arquivos afetados: `commands/new-edit.md`, `.claude/specs/video-production.md`, `tests/test-new-edit-frontmatter.sh`.

## D80 — Correções da revisão final e das pendências P-014, P-016 e P-017
- Data: 2026-12-31
- Origem: revisão (R1 a R19, S1 a S8) e escolha do André (pendências)
- Descrição: triagem em `notes/release-review-20.md`. A P-015 não foi escolhida e continua aberta.
- Decisão: corrigir todos os achados antes da iteração `homolog`. Escolhas de comportamento: HDR é recusado nos efeitos, no corte e na estabilização, em vez de convertido ali (a conversão é da `color`); a legenda tradicional queimada em vertical ou quadrado usa linha de até 28 caracteres; FFmpeg com a CVE-2026-8461 gera aviso só para vídeo de terceiros, sem bloquear.
- achado → teste: `tests/test-sources.sh`, que falha no código de `065bc2c`.
- Arquivos afetados: skills `video-base`, `cutting`, `effects`, `export`, `color`, `captions`, `audio`, `quality`, `transcription` e `motion-graphics`; `new-edit`; hook; README do plugin; `check-evals.sh`; `tools/check-e2e.sh`.

## D81 — Etiqueta do vídeo injetava filtros na normalização de som
- Data: 2026-12-31
- Origem: segurança (`/security-review`, V1, alto; defeito da fase 09, que a revisão da fase 18 não pegou)
- Descrição: o FFmpeg imprime as etiquetas do vídeo no mesmo log da medida. Uma etiqueta com o formato do JSON do `loudnorm` era lida no lugar dele, e o texto ia para o filtro da segunda passada: um vídeo de terceiros podia sobrescrever um arquivo do usuário, com `OK` no fim.
- Decisão: converter as medidas em número antes de usar e ler a última do log. Varredura: `silence_edl.py` aceitava pausas forjadas (corrigido); `diagnose.py` e `export.py` só usam números e não os levam a filtro.
- achado → teste: `tests/test-security.sh metadata`, que falhava antes da correção.
- Arquivos afetados: `audio/references/loudness.md`, `cutting/references/silence.md`, `tests/test-security.sh`, `video-production/CLAUDE.md`.

## D82 — Segunda rodada de revisão e `release-review`
- Data: 2026-12-31
- Origem: revisão (N1 a N10, L1 a L3)
- Descrição: a segunda rodada, só sobre os commits de correção, achou 10 problemas; 6 vieram das próprias correções da D80. O `release-review` achou textos defasados.
- Decisão: corrigir todos, menos a tabela "Baselines", refeita depois da iteração `homolog`. Atraso da imagem até 40 ms fica como está: o AAC em MKV já dá cerca de 20 ms em qualquer arquivo. Sem terceira rodada de revisão: a prova é a suíte no 8.1.4 e os testes de vídeo no 7.1.6.
- achado → teste: `tests/test-sources.sh` e `tests/test-security.sh metadata`, com os casos novos falhando antes da correção.
- Arquivos afetados: `video-base`, `cutting`, `export`, `audio`, `effects`, `captions`, `quality`, `new-edit`, README e `CLAUDE.md` do plugin.

## D83 — `dnf` no check do `ca-09`
- Data: 2026-12-31
- Origem: iteração `homolog` (`ca-09` reprovado nas 2 execuções)
- Descrição: o check exigia `apt`, `brew` ou `winget`; no AlmaLinux as respostas dão `sudo dnf install ffmpeg`, o comando certo.
- Opções: A) aceitar `dnf`; B) deixar o caso reprovado nesta máquina.
- Decisão: A, do André. O check continua exigindo um comando de instalação. A tabela de instalação da `video-base` ganha AlmaLinux, Rocky, RHEL e CentOS Stream. As 2 execuções não são refeitas: o check é relido sobre as mesmas respostas.
- Arquivos afetados: `evals/skills/video-base/evals.json`, `tests/test-evals-values.sh`, `video-base/references/ffmpeg-capabilities.md`.

## D84 — Cor do vídeo com título em PNG e SSIM sem marca de cor
- Data: 2026-12-31
- Origem: iteração `homolog` (avaliadores de `motion-graphics`, `export` e `effects`)
- Descrição: no `titulo.py` com motor Pillow, o `overlay` convertia a cor do vídeo inteiro quando a origem não tinha marca de cor ou era de faixa cheia, mesmo marcada (celular). No `export.py`, o SSIM do tamanho-alvo saía baixo sem perda em origem sem marca. `transitions.md` mandava usar o `setpts` que o `join.py` já não usa.
- Decisão: o PNG e o traço entram com a mesma marca e a mesma faixa da origem; o SSIM compara as amostras sem marca de matriz; texto alinhado ao script. Varredura: `hide`, `reframe`, `speed`, `join`, `render_edl` e `lut` dão pixels iguais com e sem marca; as receitas de logo e do `pillow.md` não mudam a cor do vídeo.
- achado → teste: `tests/test-sources.sh tags` e `texts`, que falhavam antes da correção, no 8.1.4 e no 7.1.6.
- Registrado: no 7.1.6, `test-fixtures.sh` dá 5 falhas de geração determinística quando os fixtures do disco vieram de outra versão; duas gerações seguidas no 7.1.6 são idênticas.
- Arquivos afetados: `motion-graphics/references/drawtext.md`, `export/references/presets.md`, `effects/references/transitions.md`, `tests/test-sources.sh`.

## D85 — `ass=` como palavra inteira no check do `ct-41`
- Data: 2026-12-31
- Origem: iteração `homolog` (`ct-41`, execução 1)
- Descrição: o check proíbe o filtro de legenda `ass=` no log do FFmpeg, e o texto também casava com o filtro de áudio `highpass=`.
- Decisão: `\bass=`, com o ok do André. O filtro `ass` continua proibido no começo da cadeia, depois de vírgula, colchete ou aspas. O check foi relido sobre as mesmas respostas: 2 de 2.
- Arquivos afetados: `evals/skills/captions/evals.json`, `tests/test-evals-values.sh`.

## D86 — Marca de cor lida do quadro, e não do MP4
- Data: 2026-12-31
- Origem: vídeo real de celular (fase 20)
- Descrição: o MP4 do celular declara BT.709 em faixa limitada, e os quadros são BT.601 em faixa cheia. O `ffprobe` do FFmpeg 8 mostra na faixa a marca do MP4 (o 7.1 mostra a do vídeo), mas os filtros usam a do quadro. `export.py` e `lut.py` deixavam de converter, e os outros gravavam a marca errada: a cor saía deslocada.
- Decisão: o `probe()` dos 7 scripts que usam a marca (`export`, `lut`, `hide`, `reframe`, `speed`, `join`, `titulo`) e a medida de cor (`basic.md`) leem a do primeiro quadro; `hdr.md` ensina o mesmo. `render_edl.py` e `stabilize.py` já saíam certos.
- achado → teste: `tests/test-sources.sh tags` (marca contraditória); `export` e `lut` com diferença média de 7,9 e 7,6 de 255 antes da correção, até 3 depois.
- Arquivos afetados: as 8 referências dessas skills, `tests/test-sources.sh`.

## D87 — Remoção de pausas: imagem que pisca e pausas escondidas por ruído
- Data: 2027-01-01
- Origem: conferência do André nos vídeos reais (fase 20)
- Descrição: no celular, um ruído de 0,23 s entre duas pausas cortadas ficava sozinho e a imagem piscava. Na gravação de tela, o ruído de fundo escondia quase todas as pausas; como o script achou 2, não avisou, e o vídeo saiu praticamente sem cortes.
- Decisão: nenhum trecho com menos de 0,5 s fica entre dois cortes (a pausa vizinha mais curta fica inteira); resto de menos de 0,2 s no começo ou no fim sai com a pausa; o script compara com a medida sem os graves e avisa quando mais de 1 s de pausa está escondido. O texto manda medir o limiar e perguntar sobre cena mostrada em silêncio. Os fixtures dão o mesmo resultado de antes.
- Emenda de D-14 na spec (exceção do trecho curto), com o ok do André em 2027-01-01.
- achado → teste: `tests/test-sources.sh pauses`, que falhava antes da correção.
- Arquivos afetados: `cutting/SKILL.md`, `cutting/references/silence.md`, `tests/test-sources.sh`.

## D88 — Destino mínimo de 30 fps em gravação irregular
- Data: 2027-01-01
- Origem: vídeo real de gravação de tela (fase 20)
- Descrição: a D70 usa a média medida. Com a tela parada na maior parte do tempo (9,45 fps), o destino caía em 23,976 e guardava 208 dos 320 quadros.
- Decisão: do André, mudando a D70: intervalos irregulares têm destino mínimo de 30 fps (249 dos 320 quadros). Intervalos regulares (câmera, celular) seguem a regra antiga.
- achado → teste: `tests/test-screen-recording.sh`, gravação irregular de média baixa.
- O check "F16 exportado sai no fps de destino" comparava `30` com `30/1`: passou a comparar o valor, com o ok do André.
- Arquivos afetados: `video-base/references/inventory.md`, `tests/test-screen-recording.sh`.

## D89 — Revisão do código posterior à revisão final
- Data: 2027-01-01
- Origem: `/code-review high` de `8ce7351..28ee126`, pedido pelo André (5 achados, todos na D87)
- Descrição: a pausa vizinha mantida inteira (D87) deixava pausas de vários segundos ao lado de uma palavra curta e gerava EDL para um vídeo de silêncio com um clique; o aviso de ruído contava o fim grave das palavras e não via zumbido de 120 Hz; a EDL não dizia quantas pausas foram mantidas.
- Decisão: o maior corte vizinho encolhe só até o trecho ter 0,5 s (D-14 da spec acompanha); a proteção de "só silêncio" conta o som antes desse ajuste; o aviso considera só pausas novas, sem sobreposição, medidas com 120 e 200 Hz; a EDL ganha `pausas_mantidas`. Cor (D84, D86), altura ímpar e fps (D88): nenhum achado.
- achado → teste: `tests/test-sources.sh pauses`, um caso por achado, que falhavam antes da correção.
- Arquivos afetados: `cutting/SKILL.md`, `cutting/references/silence.md`, `tests/test-sources.sh`, spec.

## D90 — Conferência do encerramento
- Data: 2027-01-01
- Origem: testes (encerramento, na nuvem)
- Descrição: a conferência dos registros contra a branch achou: a triagem da revisão final (`release-review-20.md`) e os dois relatórios de origem dela (`code-review-20.md` e `security-20-agent.md`) fora do git, só na workstation, e enviados pelo André no mesmo dia, depois do fechamento da fase (`2457148` e `315104e`); a suíte vermelha no FFmpeg 6.1.1 por causa de um teste (P-020); hashes de fechamento por extenso na tabela de status; o total da matriz em 39 de 42, com a tabela já em 40.
- Decisão: preencher os hashes pelo `git log`, acertar o total da matriz, o checklist da fase 20 e a *Retomada*; acrescentar ao `CHANGELOG.md` o que as fases 19 e 20 mudaram para o usuário; registrar a P-020 sem mexer no teste, porque o valor esperado só muda com o ok do André. Nenhuma skill, script ou teste mudou.
- Arquivos afetados: `PLAN.md`, `PROGRESS.md`, `PENDING.md`, `REPORT.md`, `notes/coverage-matrix.md`, `notes/closing-issues.md`, `video-production/CHANGELOG.md`, `video-production/CLAUDE.md`.

## D91 — Testes finais na nuvem, com outras versões do FFmpeg
- Data: 2027-01-01
- Origem: André ("Não vou mais fazer testes na workstation. Veja o que dá pra fazer em nuvem." e "Pode instalar")
- Descrição: sem a workstation, as versões novas do FFmpeg só podem ser testadas na nuvem, onde a D27 não deixava instalar nada.
- Decisão: do André, mudando a D27 só para este trabalho. FFmpeg 7.1.1, 8.1.2, 9.0.2 e 9.1.0 do canal oficial do conda-forge (compilação `gpl`), em pastas isoladas fora do repositório, com o `micromamba` do mesmo canal; o FFmpeg 6.1.1 do sistema não mudou. Esses pacotes não trazem `whisper`, `vidstab` nem `zimg`. O `test-sources.sh` foi corrigido (P-020).
- achado → teste: com o código anterior à D86, o teste corrigido reprova os 5 scripts no 8.1.2; com o anterior à D84, 11 verificações no 7.1.1 e no 8.1.2. No 6.1.1, os dois códigos antigos passam, porque o defeito de cor não aparece nessa versão.
- Aberto: P-021 (defeito no FFmpeg 9.1) e P-022, só registradas.
- Arquivos afetados: `video-production/tests/test-sources.sh`, `PLAN.md`, `PROGRESS.md`, `PENDING.md`, `REPORT.md`, `notes/closing-issues.md`.

## D92 — Som mono a 160 kbps e fim do pipeline
- Data: 2027-01-01
- Origem: André (resposta "1", "Fazer tudo", à pergunta com três opções)
- Descrição: o FFmpeg 9.1 trava ao gravar AAC mono a 192 kbps depois de silêncio (P-021), e um teste esperava 50 ms a mais de som no 9.x (P-022).
- Decisão: do André: mono a 160 kbps nas 6 skills, sem mudar o estéreo, e o valor esperado do teste acertado; com os testes verdes, criar as issues da P-001, P-015 e P-019, arquivar a pasta e enviar à branch. Na `cutting`, a taxa segue os canais do primeiro trecho, porque é com eles que o som sai; na `audio`, os canais depois dos `--filtros`; com várias faixas, cada uma tem a sua taxa. A P-002 fica com a cobertura atual, como recomendado no `REPORT.md`, sem issue.
- achado → teste: `tests/test-sources.sh mono`, 17 verificações; com as skills antigas, 13 reprovam no 6.1.1.
- Arquivos afetados: `audio/references/loudness.md` e `denoise.md`, `color/references/lut.md`, `cutting/references/many-cuts.md`, `effects/references/privacy.md`, `reframe.md`, `speed.md` e `transitions.md`, `export/references/codecs.md`, `motion-graphics/references/drawtext.md`, `quality/references/stabilization.md`, `tests/test-sources.sh`, `tests/test-screen-recording.sh` e os registros.
