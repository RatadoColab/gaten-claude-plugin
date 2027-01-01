# Matriz de cobertura A × B — video-production

Ponto A: nenhum arquivo do plugin. Ponto B: a spec `.claude/specs/video-production.md`. A unidade de cobertura é o caso de teste (CT); os cenários de aceite (CA) e as premissas não conferidas (P1–P16, `.claude/specs/video-production.md:111-126`) são mapeados abaixo.

Estado: `pendente` até a fase que o prova fechar com `check-proofs.sh --run`; então `provado (fase NN, AAAA-MM-DD)`, `provado manual (fase NN, AAAA-MM-DD)` para as provas manuais da homologação, ou `não exercitado (motivo)` quando não houver como provar (ex.: CT-32 sem macOS nem Git Bash). A fase 20 exige nenhum `pendente`.

## Casos de teste

| CT | Origem | Fase | Prova | Estado |
|---|---|---|---|---|
| CT-1 | RF-29 | 01 | `validate-router.sh` (OK: 1 skills) | provado (fase 01, 2026-12-22) |
| CT-2 | RF-29 | 01 | `tests/test-validate-router.sh` | provado (fase 01, 2026-12-22) |
| CT-3 | RF-5 | 01 | `tests/test-check-skills.sh` | provado (fase 01, 2026-12-22) |
| CT-4 | RF-7 | 06 | `check-e2e.sh cutting ct-04` | provado (fase 06, 2026-12-22) |
| CT-5 | RF-7 | 06 | `check-e2e.sh cutting ct-05` | provado (fase 06, 2026-12-22) |
| CT-6 | RF-7, D-14 | 06 | `check-e2e.sh cutting ct-06` | provado (fase 06, 2026-12-22) |
| CT-7 | RF-10 | 09 | `check-e2e.sh audio ct-07` | provado (fase 09, 2026-12-23) |
| CT-8 | RF-10 | 09 | `check-e2e.sh audio ct-08` | provado (fase 09, 2026-12-23) |
| CT-9 | RF-9 | 08 | `check-e2e.sh captions ct-09-11` (checker em `test-check-evals.sh srt_rules`, fase 02) | provado (fase 08, 2026-12-23) |
| CT-10 | RF-9 | 08 | `check-e2e.sh captions ct-10` | provado (fase 08, 2026-12-23) |
| CT-11 | RF-9 | 08 | `check-e2e.sh captions ct-09-11` | provado (fase 08, 2026-12-23) |
| CT-12 | RF-15 | 11 | `check-e2e.sh export ct-12` | provado (fase 11, 2026-12-24) |
| CT-13 | RF-15 | 11 | `check-e2e.sh export ct-13` | provado (fase 11, 2026-12-24) |
| CT-14 | RF-15 | 11 | `check-e2e.sh export ct-14` | provado (fase 11, 2026-12-24) |
| CT-15 | RF-13 | 13 | `check-e2e.sh effects ct-15` | provado (fase 13, 2026-12-24) |
| CT-16 | RF-11 | 10 | `check-e2e.sh quality ct-16` | provado (fase 10, 2026-12-23) |
| CT-17 | RF-16, RF-17 | 03 | `test-session-start.sh no-ffmpeg` | provado (fase 03, 2026-12-22) |
| CT-18 | RF-18, RF-8 | 04 + 07 | `check-e2e.sh video-base ct-18-version` e `check-e2e.sh transcription ct-18-whisper` (D8) | provado (fase 04, 2026-12-22, metade 6.0; fase 07, 2026-12-23, metade whisper) |
| CT-19 | RF-16, RNF-2 | 03 | `test-session-start.sh timing` | provado (fase 03, 2026-12-22) |
| CT-20 | RF-19, RF-14 | 14 | `check-e2e.sh motion-graphics ct-20-remotion` e `ct-20-plain` | provado (fase 14, 2026-12-25) |
| CT-21 | RF-20 | 01 (de novo na 18) | `tests/test-allow-skill-read.sh` | provado (fase 01, 2026-12-22; fase 18, 2026-12-31) |
| CT-22 | RF-21 | 15 | `check-e2e.sh new-edit ct-22` | provado (fase 15, 2026-12-25) |
| CT-23 | RF-22 | 19 (computador do André) | manual (D7) | não exercitado (o pedido de 50 KB era viável e o limite de 3 correções não foi provocado; D76, P-015) |
| CT-24 | RF-27, RF-28 | 16 (de novo na 19) | `tools/check-router-eval.sh --read notes/router-eval-19.json` (D7) | provado (fase 16, 2026-12-30: 27/27 e 0/9; fase 19, 2026-12-31: 27/27 e 0/9) |
| CT-25 | Invariantes, D-15 | 11 + 19 (D22) | `check-e2e.sh export ct-25` (nome especial) e prova manual da fase 19 (pasta somente leitura) | provado manual (fase 19, 2026-12-31; metade nuvem na fase 11) |
| CT-26 | RF-8, D-15 | 07 + 20 (D23) | `check-e2e.sh transcription ct-26` (cache semeado; com motor na fase 20) | provado (fase 07, 2026-12-23, sem motor; fase 20, 2027-01-01, com motor) |
| CT-27 | RF-1, RF-2 | 01 | `tests/test-packaging.sh` | provado (fase 01, 2026-12-22) |
| CT-28 | RF-3, RNF-1 | 16 | `tests/test-router-limits.sh` | provado (fase 16, 2026-12-30) |
| CT-29 | RF-31 | 17 | `tests/test-docs.sh` | provado (fase 17, 2026-12-30) |
| CT-30 | RF-30 | 02 | `tests/test-check-evals.sh` | provado (fase 02, 2026-12-22) |
| CT-31 | RF-6 | 04 | `check-e2e.sh video-base ct-31` | provado (fase 04, 2026-12-22) |
| CT-32 | RNF-2 | 19 (computador do André) | manual | não exercitado (sem macOS nem Git Bash; D76) |
| CT-33 | RF-12 | 12 | `check-e2e.sh color ct-33-lut`, `ct-33-invalid`, `ct-33-missing` | provado (fase 12, 2026-12-24) |
| CT-34 | RF-23 | 15 | `check-e2e.sh new-edit ct-34` | provado (fase 15, 2026-12-25) |
| CT-35 | D-16, CA-14 | 16 (de novo na 19) | `tools/smoke-coexist.sh` | provado (fase 16, 2026-12-30; fase 19, 2026-12-31) |
| CT-36 | RF-11 | 10 | `check-e2e.sh quality ct-36` | provado (fase 10, 2026-12-23) |
| CT-37 | RF-13 | 13 | `check-e2e.sh effects ct-37` | provado (fase 13, 2026-12-24) |
| CT-38 | D-13, CA-15 | 06 | `check-e2e.sh cutting ct-38` | provado (fase 06, 2026-12-22) |
| CT-39 | RF-10, RF-18 (D5, proposto) | 09 | `check-e2e.sh audio ct-39` | provado (fase 09, 2026-12-23) |
| CT-40 | RF-11, RF-18 (D5, proposto) | 10 | `check-e2e.sh quality ct-40` | provado (fase 10, 2026-12-23) |
| CT-41 | RF-9, RF-18 (D5, proposto) | 08 | `check-e2e.sh captions ct-41` | provado (fase 08, 2026-12-23) |
| CT-42 | RF-14, RF-18 (D5, proposto) | 14 | `check-e2e.sh motion-graphics ct-42` | provado (fase 14, 2026-12-25) |

Total: 42 (38 da spec + 4 propostos em D5). Provados: 40 / 42, com o CT-26 também com motor; CT-23 e CT-32 não exercitados (2027-01-01).

## Cenários de aceite

| CA | Fase |
|---|---|
| CA-1 | 01 |
| CA-2 | 01, 16 |
| CA-3 | 01 a 17 |
| CA-4 | 06 (ct-04) |
| CA-5 | 09 (ct-07, provado em 2026-12-23) |
| CA-6 | 08 (ca-06, provado com o JSON de exemplo em 2026-12-23) e 20 (fala do F11) |
| CA-7 | 11 (ct-12) |
| CA-8 | 13 (ct-15) |
| CA-9 | 04 (ca-09) |
| CA-10 | 16 |
| CA-11 | 15 (ca-11, provado com a transcrição semeada em 2026-12-25) |
| CA-12 | 04, 06 a 15 (`check-skill-evidence.sh`) |
| CA-13 | todas (`git diff --quiet`) |
| CA-14 | 03 (hook) e 16 (router) |
| CA-15 | 06 (ct-38) |

## Premissas não conferidas da spec

| Premissa | Fase que confere |
|---|---|
| P1 filtro `whisper` 9.0.x | 20: confirmado no 8.1.4 (F11 transcrito, `notes/real-env.md`); 9.x não exercitado (não instalado) |
| P2 datas do FFmpeg 9.0 | 04 (página oficial) |
| P3 FFmpeg no apt, brew, winget | 04 (páginas oficiais) e 19 (máquina real) |
| P4 YouTube | 11 |
| P5 Netflix pt-BR | 08 (conferido em 2026-12-23, fase 08) |
| P6 Reels, TikTok, Shorts, WhatsApp | 11 |
| P7 margens 9:16 | 08 (conferido em 2026-12-23, como recomendação) |
| P8 podcast | 09 (conferido em 2026-12-23, fase 09) |
| P9 legenda por container | 08 (conferido em 2026-12-23, mux de teste no 6.1) |
| P10 `atempo` e `pixelize` | 13 (conferido em 2026-12-24: `atempo` de 0,5 a 100 e `pixelize` já no 6.1, não só a partir do 7.0) |
| P11 licença do Remotion | 14 (conferida em 2026-12-25: gratuita até 3 pessoas; órgão público e instituição de ensino precisam de autorização por escrito do Remotion; o enquadramento do órgão segue com a área jurídica) |
| P12 público-alvo (D-8) | portão (André) |
| P13 `claude plugin eval` | 16 |
| P14 scripts do `skill-creator` | 06 (conferido em 2026-12-22, D39) |
| P15 `espeak-ng` pt-BR | 20: confirmado (F11 gerado e transcrito, 2026-12-31) |
| P16 `python3` no Git Bash | 03 e 19 |

## Requisitos sem CT próprio

- RF-4 (conteúdo do router), RF-6 a RF-15 (conteúdo das skills): casos de ponta a ponta, `test-skill-content.sh` (termos obrigatórios, D19) e revisão do ponto de agrupamento.
- Casos extras sem número de CT (não entram no total): `ct-18-version-61`, `rf-07-edl`, `rf-08-no-engine`, `rf-09-dynamic`, `rf-13-speed`, `rf-13-privacy`, `rf-21-empty`.
- RNF-3 (linguagem acessível): `expectations` em texto dos `evals.json`, julgadas pelo grader do `skill-creator`; sem prova por script.
- Invariante 3 (ordem de queima da legenda): `expectations` dos casos de `captions` e revisões R4 e R6; sem check por script (lacuna registrada como P-002).
