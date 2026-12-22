# PROGRESS — video-production

## Retomada

- Etapa: 2 — Execução; sequência autônoma 01 a 04 (D28) concluída na nuvem. Parada da sequência: commits locais na branch, push à espera do ok do André.
- Fase em andamento: nenhuma. Próxima: 05 (fumaça com vídeos reais), adiada pelo André.
- Próximo passo exato: com o ok do André, `git push origin feature/video-production`; depois, a fase 05 quando ele enviar os vídeos reais.
- Arquivos não commitados: nenhum.
- Pendências abertas: P-001, P-002, P-003.
- Bloqueios: nenhum.
- Testes de referência: inicial 0 testes, 0 assertivas; atual 14 arquivos de teste, 635 assertivas executadas (587 do plugin + 48 das ferramentas).
- Cobertura provada: 9 / 42 (mais a metade 6.0 do CT-18).
- Gasto acumulado: sem gasto externo; cerca de 12,5 milhões de tokens em subagentes na fase 04; demais fases não medidas.

## Registro

| Data | Fase | Feito | Resultado | Próximo passo |
|---|---|---|---|---|
| 2026-12-22 | 04 | Skill `video-base` com 4 referências, `evals.json` com 4 casos, 3 testes novos e 3 iterações do skill-creator (com o plugin 100% nas 3; sem o plugin 61,9%, 58,5% e 58,5%); revisão `xhigh` em 2 rodadas (15 e 15 achados, D37 e D38); workspaces fora da pasta do projeto (D35) | suíte verde (587 assertivas), `check-proofs --run` 14/14, `check-e2e` 3/3 nos 4 casos, `check-skill-evidence` OK; não exercitado: `shellcheck` (ausente), versões do `apt` por distribuição (do conhecimento do modelo) | Parada da sequência: push com o ok do André |
| 2026-12-22 | 03 | Fechamento: revisão `xhigh` em 2 rodadas (15 e 12 achados, todos introduzidos pela fase e corrigidos com teste, D33 e D34); checagem de impacto com emenda na fase 19 (CT-32: `ffmpeg.exe` travado no Git Bash) | suíte verde (548 assertivas), `check-proofs --run` 14/14, `check-assertions` OK; hook em 0,1 s normal e 3,0 s com FFmpeg e Python travados; não exercitado: `shellcheck` (ausente), Git Bash e macOS reais (CT-32, fase 19) | Fase 04 |
| 2026-12-22 | 03 | `hooks/session-start.sh`, entrada `SessionStart` no `hooks.json` e `test-session-start.sh` (10 casos); D32 | suíte verde (10 arquivos, 546 assertivas), `check-proofs --run` 14/14, `check-assertions` OK; hook em 0,3 s com 5.003 arquivos e ~2,2 s com `python3` travado | Commit e revisão `xhigh` |
| 2026-12-22 | 02 | Fechamento: revisão `xhigh` em 2 rodadas (15 e 15 achados, todos introduzidos pela fase e corrigidos com teste, D31); `x.trf` gerado por teste removido do git; checagem de impacto com emenda no RUNBOOK (FFmpeg falso por execução) | suíte verde (491 assertivas), `test-tools.sh` 48, `check-proofs --run` 11/11, `check-assertions` OK; não exercitado: `shellcheck` (ausente) e F11 (sem `espeak-ng`, fase 20) | Fase 03 |
| 2026-12-22 | 02 | `make-fixtures.sh` (F1–F15, F11 pulado), `check-evals.sh` com os 26 tipos, FFmpeg falso, `check-e2e.sh`, `check-skill-evidence.sh` e os testes; D30 | suíte verde (9 arquivos, 454 assertivas), `test-tools.sh` 37, `check-proofs --run` 11/11, `check-assertions` OK; fixtures em 28 s | Commit e revisão `xhigh` |
| 2026-12-22 | 01 | Fechamento: revisão `xhigh` em 2 rodadas (15 e 14 achados, todos introduzidos pela fase e corrigidos com teste, D29); checagem de impacto com emendas nas fases 04, 06 e 19; matriz atualizada | suíte verde (211 assertivas), `check-proofs --run` 14/14, `check-assertions` OK; não exercitado: `shellcheck` (ausente; `bash -n` em todos os scripts) e o hook no Windows real (CT-32, fase 19) | Fase 02 |
| 2026-12-22 | 01 | Esqueleto: manifesto, marketplace, `.gitignore`, LICENSE, router, `video-base` mínima, hook de leitura, `validate-router.sh`, `check-skills.sh`, `tests/` | suíte verde (6 arquivos); `check-proofs --run` 14/14; `check-assertions` OK | Commit e revisão `xhigh` |
| 2026-12-22 | 01 | Início de sessão na nuvem (clone `--depth 50`, `origin/develop`), `check-assertions --snapshot` (0 arquivos de teste) | Estado confere com a Retomada | Fase 01 |
| 2026-12-22 | Etapa 1 | Portão aprovado pelo André; emendas aplicadas na spec | `check-proofs.sh` e `check-premises.sh` sem falha | Fase 01 em modo autônomo |
| 2026-12-22 | Etapa 1 | Revisão das specs (4.5) e execução na nuvem; homologação dividida em 19 e 20 | D10 a D26; checagens sem falha | Portão com o André |
| 2026-12-22 | Etapa 1 | Abertura, descoberta, PLAN, RUNBOOK, 19 specs de fase, matriz A × B | Checagens de prova e premissa sem falha | Validação da divisão em fases pelo André |

## Checklist por fase

Skills e arquivos lidos na sessão de 2026-12-22 (seção 6.1, item 1): `fullstack-development/CLAUDE.md`, `PLAN.md`, `RUNBOOK.md`, `PROGRESS.md`, `ptp.md` (seções 3, 6 e 7), `commands/pipeline-ptp.md`, `skills/base/devops-base/references/shell-pitfalls.md`, `hooks/session-start.sh`, `allow-skill-read.sh`, `pipeline-common.sh`, `scripts/validate-router.sh`, `check-assertions.sh`, `skills/fullstack-router/SKILL.md`, a spec do plugin e as specs das fases 01 a 04.

### Fase 01
- [x] `plugin.json`, entrada no marketplace, 3 linhas do `.gitignore`, LICENSE
- [x] Router com uma linha e `video-base` mínima (D9)
- [x] `hooks.json` com `PreToolUse/Read` e `allow-skill-read.sh`
- [x] `validate-router.sh` e `check-skills.sh`
- [x] `tests/lib.sh`, `run.sh`, `test-bash32.sh`, `test-lib.sh`, `test-packaging.sh`, `test-validate-router.sh`, `test-check-skills.sh`, `test-allow-skill-read.sh`
- [x] Provas do *Critério de pronto* (`check-proofs --run`)
- [x] Revisão `xhigh` (autônomo: `high` + 1), 2 rodadas, e checagem de impacto

### Fase 02
- [x] Pré-voo: `espeak-ng` ausente (F11 pulado), Pillow 13.0.0, filtros `silencedetect`, `astats`, `ebur128`, `anoisesrc`, `aevalsrc` presentes (2026-12-22)
- [x] `make-fixtures.sh` e `test-fixtures.sh`
- [x] `check-evals.sh` e `test-check-evals.sh`
- [x] `tests/fakes/make-fake-ffmpeg.sh` e `test-fake-ffmpeg.sh`
- [x] `tools/check-e2e.sh`, `tools/check-skill-evidence.sh` e `tools/tests/test-tools.sh`
- [x] Provas do *Critério de pronto* (`check-proofs --run`)
- [x] Revisão `xhigh` (2 rodadas) e checagem de impacto

### Fase 03
- [x] Pré-voo (filtros, encoders, versão; P16 pelo caso `slow-python`)
- [x] `hooks/session-start.sh` e entrada no `hooks.json`
- [x] `tests/test-session-start.sh` com os 10 casos da spec
- [x] Provas do *Critério de pronto* (`check-proofs --run`)
- [x] Revisão `xhigh` e checagem de impacto

### Fase 04
- [x] Pré-voo (FFmpeg 9.1 e 9.0.3 na página oficial; brew e winget; 4 comportamentos no 6.1.1)
- [x] `SKILL.md` e as 4 referências, com os termos obrigatórios
- [x] `evals.json`, 3 iterações e `iteration-log.md`
- [x] `test-capabilities-matrix.sh`, `test-evals-values.sh`, `test-skill-content.sh`
- [x] Provas do *Critério de pronto* (`check-proofs --run`)
- [x] Revisão `xhigh` e checagem de impacto

## Checagem de impacto

- Fase 01 (2026-12-22): D29 afeta fases futuras — ponteiros entre skills na forma `${CLAUDE_PLUGIN_ROOT}/skills/...` (emendas nas fases 04 e 06, só *Método*) e conferência do hook com raiz `C:\...` no Git Bash (emenda na fase 19, só *Método*). Nenhuma decisão anterior contrariada; nenhuma fase fechada reaberta.
- Fase 02 (2026-12-22): D30 e D31 afetam as fases de skill — o FFmpeg falso é criado por execução com o log como 5º argumento e o modo `ausente` serve ao caso sem FFmpeg (emenda no RUNBOOK, passo 4 da "Fase de skill"); `junction_peaks` mantém os valores da fase 06 (20 ms, 6 dB) com a medição por agudos. Nenhuma fase fechada reaberta; D29 não é contrariada.
- Fase 03 (2026-12-22): D32, D33 e D34 afetam só a fase 19 — no CT-32 em Git Bash, conferir que um `ffmpeg.exe` travado é parado (emenda só no *Método*); a linha injetada mantém o formato da spec, com `?` também para lista cortada. O limite de 256 KiB do `.mts` (D33) fica para o André confirmar no fim da sequência. Nenhuma decisão anterior contrariada; nenhuma fase fechada reaberta.
- Fase 04 (2026-12-22): D35 muda o RUNBOOK (workspaces e FFmpeg falso numa pasta local do container; emenda já aplicada) e vale para as fases 06 a 15. D36 e D38 afetam as fases 11 e 12 (regra de marcação BT.709 numa origem sem marca de cor) e as fases de skill (oráculo com `fixtures/`, campo `ffmpeg` e frase do pedido em `test-evals-values.sh`). O limite do `file_absent` (só `inputs/edit/`) e o regex de VFR com a sigla ficam para o André decidir, porque mudar exige reabrir a fase 02 ou os valores do portão. Nenhuma fase fechada reaberta.
