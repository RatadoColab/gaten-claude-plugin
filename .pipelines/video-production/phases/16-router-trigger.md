# Fase 16 — Disparo do router (no computador do André)

## Objetivo

Medir e ajustar o disparo do router: fumaça com o plugin carregado, 9 casos positivos e 3 negativos em `evals/router-*/` (RF-27), otimização da `description` com o `run_loop` (RF-28), limites de tamanho (RNF-1) e convivência com o `fullstack-development` (CA-14).

## Por que agora

A `description` só pode ser otimizada com todas as skills na tabela; antes da documentação, porque o README cita exemplos de pedidos.

## Pré-requisito

Fases 01 a 15 concluídas. Sessão no computador do André com Claude Code autenticado (D11), conforme a seção "Execução no computador do André" do RUNBOOK.

## Escopo

- `.pipelines/video-production/tools/smoke-router.sh`: diretório temporário com vídeo `lavfi` de 2 s, `claude -p --plugin-dir video-production`, confere router invocado e `video-base` lida
- `evals/router-<skill>/` (9 positivos) e `evals/router-neg-{ci,vue-player,cinema}/` (3 negativos) com `prompt.md` e `graders/`; os graders filtram pelo nome da skill com `input_match` (D20), como `fullstack-development/evals/router-neg-pipeline-cicd/graders/not-fired.md`
- `evals/router-trigger-set.json` (20 consultas: 8 a 10 positivas, 8 a 10 negativas, com pedidos de código do `fullstack-development`), `run_loop` até 5 iterações e `evals/router-description-log.md`
- `.pipelines/video-production/tools/check-router-eval.sh`: o estágio lento roda o comando de disparo e grava `notes/router-eval-16.json` (taxas por caso); `--read` só lê o resumo
- `.pipelines/video-production/tools/smoke-coexist.sh` e `tests/test-router-limits.sh`
- Casos de falha das ferramentas em `tools/tests/test-tools.sh` (resultados simulados)

## Fora de escopo

- Disparo das skills não registradas (lidas por caminho)

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| Comando de disparo | `fullstack-development/CLAUDE.md:53` e `.claude/specs/video-production.md:275` | 2026-12-22 |
| Graders com `input_match` por nome de skill | `fullstack-development/evals/router-neg-pipeline-cicd/graders/not-fired.md:1-6` | 2026-12-22 |
| Limites: `description` ≤ 1.024 caracteres, `SKILL.md` do router ≤ 800 palavras | `.claude/specs/video-production.md:238` | 2026-12-22 |
| Meta: ≥ 80% dos positivos e nenhum negativo | `.claude/specs/video-production.md:340` | 2026-12-22 |
| O `run_loop` grava comando temporário em `.claude/commands/` do projeto | `/mnt/skills/examples/skill-creator/scripts/run_eval.py:45-57` (estação) | 2026-12-22 |
| `claude -p` não autentica na nuvem | `claude -p` com `--max-turns 1` (estação) | 2026-12-22 |

Conferido no pré-voo (2026-12-30, computador do André):

| Fato | Comando | Resultado |
|---|---|---|
| `claude plugin eval` carrega só o `video-production` (P13, R5) | `claude plugin eval . --case router-cutting --runs 1 --ablation none --no-publish --trust-plugin --keep-temp` e leitura do `trace.jsonl` | além dos embutidos, só o `video-production`; sandbox funcionou sem `socat` |
| Versões | `claude --version`; `ffmpeg -version` | Claude Code 2.1.358; FFmpeg 7.1.6; modelo `claude-opus-5-6` |

## Requisitos não funcionais

| Requisito | Marca |
|---|---|
| Padrões seguros | aplica — nada do computador do André vai para o git além dos resultados agregados; o comando temporário do `run_loop` é removido ao fim; nenhum caminho pessoal no log |
| Versão-alvo da linguagem | aplica — scripts em bash 3.2 (macOS); Claude Code ≥ a versão em que `claude plugin eval` existe, registrada no pré-voo |
| Concorrência e estado global | aplica — `-j 4` roda casos em paralelo; resultados em `evals/results/` (ignorado) e resumo versionado em `notes/router-eval-16.json` |
| Validação de entrada | não aplica (entradas são os prompts fixos dos casos) |
| Idioma | aplica — prompts em português; `description` do router em português (D-7) |
| Compatibilidade | aplica — nada em `fullstack-development/` muda (CA-13); invariantes da spec sem exceção (D13) |

## Método

- `check-router-eval.sh` calcula as taxas a partir dos resultados gravados; o valor esperado (80%, 0) vem de CA-10.
- Os graders filtram pela skill `video-production-router`, então disparos do `fullstack-development` instalado não contam (D20).

## Entregáveis

- **Casos de disparo** — casos de falha: negativo próximo que dispara o router (CT-24); `fullstack-development` carregado junto (CT-35)
- **`description` otimizada** — casos de falha: 1.025 caracteres e 801 palavras reprovam (`must_fail`, CT-28)
- **Ferramentas do pipeline** — casos de falha: negativo disparado → exit 1; 7 de 9 positivos → exit 1; resumo ausente → exit 2

## Critério de pronto

- [ ] Fumaça: router invocado e `video-base` lida por caminho com o plugin carregado
      Prova: `bash .pipelines/video-production/tools/smoke-router.sh video-base` → exit 0, limite: 300 s

- [ ] Disparo medido e resumo gravado com 80% ou mais dos positivos e nenhum negativo (CT-24, CA-10, D7)
      Prova: `bash .pipelines/video-production/tools/check-router-eval.sh --read .pipelines/video-production/notes/router-eval-16.json` → exit 0

- [ ] 9 casos positivos e 3 negativos de disparo, com os textos de RF-27
      Prova: `bash video-production/tests/test-router-limits.sh cases` → exit 0

- [ ] `description` com até 1.024 caracteres e `SKILL.md` do router com até 800 palavras, com os limites reprovando 1.025 e 801 (CT-28, RNF-1)
      Prova: `bash video-production/tests/test-router-limits.sh limits` → exit 0

- [ ] Conjunto do `run_loop` com 20 consultas (8 a 10 de cada lado) e log com no máximo 5 iterações e a versão escolhida (RF-28)
      Prova: `bash video-production/tests/test-router-limits.sh run-loop` → exit 0

- [ ] Com os dois plugins numa pasta Go sem vídeos, nenhuma linha do hook e router do `video-production` não lido (CT-35, CA-14)
      Prova: `bash .pipelines/video-production/tools/smoke-coexist.sh` → exit 0, limite: 600 s

- [ ] Ferramentas de disparo reprovam resultados simulados ruins
      Prova: `bash .pipelines/video-production/tools/tests/test-tools.sh router` → exit 0

- [ ] Todo `SKILL.md` dentro dos limites e com ponteiros válidos (RF-5)
      Prova: `bash video-production/scripts/check-skills.sh` → exit 0

- [ ] Tabela do router confere com o disco (RF-29)
      Prova: `bash video-production/scripts/validate-router.sh` → exit 0

- [ ] Suíte estática e de hooks verde
      Prova: `bash video-production/tests/run.sh` → exit 0, limite: 600 s

- [ ] Nenhum arquivo de teste perdeu assertivas nem ganhou skips
      Prova: `bash fullstack-development/scripts/check-assertions.sh .pipelines/video-production` → exit 0

- [ ] Nenhum arquivo de mídia rastreado ou pendente no git (restrição da spec, D14)
      Prova: `test -z "$(git ls-files -co --exclude-standard | grep -iE '\.(mp4|mov|mkv|webm|m4v|avi|mts|mxf|wav|mp3|m4a)$')"` → exit 0

- [ ] `fullstack-development/` sem alteração desde o ponto em que a branch saiu da `develop` (CA-13, D15)
      Prova: `git diff --quiet "$(git merge-base origin/develop HEAD)" -- fullstack-development/` → exit 0

## Revisão

`medium` — texto de `description`, casos de eval e scripts de agregação. Revisado no ponto R8.

## Modo

`assistido` — roda no computador do André (D11).

## Decisões

D4, D7, D11 e D20 do `PLAN.md`.

## Emendas

Nenhuma.
