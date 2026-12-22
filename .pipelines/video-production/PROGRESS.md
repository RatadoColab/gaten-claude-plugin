# PROGRESS — video-production

## Retomada

- Etapa: 2 — Execução, sequência autônoma 01 a 04 (D28), na nuvem.
- Fase em andamento: 04 — a iniciar (snapshot, link dos workspaces, pré-voo).
- Próximo passo exato: início da fase 04 pelo RUNBOOK ("Fase de skill").
- Arquivos não commitados: nenhum.
- Pendências abertas: P-001, P-002, P-003.
- Bloqueios: nenhum.
- Testes de referência: inicial 0 testes, 0 assertivas; atual 11 arquivos de teste, 596 assertivas executadas (548 do plugin + 48 das ferramentas).
- Cobertura provada: 8 / 42.
- Gasto acumulado: sem gasto externo; tokens não medido.

## Registro

| Data | Fase | Feito | Resultado | Próximo passo |
|---|---|---|---|---|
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

## Checagem de impacto

- Fase 01 (2026-12-22): D29 afeta fases futuras — ponteiros entre skills na forma `${CLAUDE_PLUGIN_ROOT}/skills/...` (emendas nas fases 04 e 06, só *Método*) e conferência do hook com raiz `C:\...` no Git Bash (emenda na fase 19, só *Método*). Nenhuma decisão anterior contrariada; nenhuma fase fechada reaberta.
- Fase 02 (2026-12-22): D30 e D31 afetam as fases de skill — o FFmpeg falso é criado por execução com o log como 5º argumento e o modo `ausente` serve ao caso sem FFmpeg (emenda no RUNBOOK, passo 4 da "Fase de skill"); `junction_peaks` mantém os valores da fase 06 (20 ms, 6 dB) com a medição por agudos. Nenhuma fase fechada reaberta; D29 não é contrariada.
- Fase 03 (2026-12-22): D32, D33 e D34 afetam só a fase 19 — no CT-32 em Git Bash, conferir que um `ffmpeg.exe` travado é parado (emenda só no *Método*); a linha injetada mantém o formato da spec, com `?` também para lista cortada. O limite de 256 KiB do `.mts` (D33) fica para o André confirmar no fim da sequência. Nenhuma decisão anterior contrariada; nenhuma fase fechada reaberta.
