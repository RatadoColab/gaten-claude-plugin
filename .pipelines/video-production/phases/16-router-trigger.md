# Fase 16 — Disparo do router

## Objetivo

Medir e ajustar o disparo do router: 9 casos positivos e 3 negativos em `evals/router-*/` (RF-27), otimização da `description` com o `run_loop` (RF-28) e limites de tamanho (RNF-1), além da convivência com o `fullstack-development` (CA-14).

## Por que agora

A `description` só pode ser otimizada com todas as skills na tabela; antes da documentação, porque o README cita exemplos de pedidos.

## Pré-requisito

Fases 01 a 15 concluídas.

## Escopo

- `evals/router-<skill>/` (9 positivos) e `evals/router-neg-*/` (3 negativos) com `prompt.md` e `graders/`
- `run_loop` com 20 consultas e `evals/router-description-log.md`
- `tests/test-router-limits.sh`
- `.pipelines/video-production/tools/check-router-eval.sh` e `tools/smoke-coexist.sh` (D4)

## Fora de escopo

- Disparo das skills não registradas (lidas por caminho)

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| Comando de disparo | `fullstack-development/CLAUDE.md:53` e `.claude/specs/video-production.md:275` | 2026-12-22 |
| Graders: `tool_used: Skill` nos positivos, `tool: Skill, min: 0, max: 0` nos negativos, `loaded.md` com `tool_used: Read` | `fullstack-development/evals/router-dockerfile/graders/criteria.md:1-4`, `loaded.md:1-4` | 2026-12-22 |
| Limites: `description` ≤ 1.024 caracteres, `SKILL.md` do router ≤ 800 palavras | `.claude/specs/video-production.md:238` | 2026-12-22 |
| Meta: ≥ 80% dos positivos e nenhum negativo | `.claude/specs/video-production.md:340` | 2026-12-22 |

Conferir no pré-voo da fase (premissas "não conferido" da spec, `.claude/specs/video-production.md:111-126`), anexando o resultado à tabela acima:

- `claude plugin eval` dentro de `video-production/` carrega só esse plugin e o grader `tool_used` aceita filtrar pela skill (P13, risco R5): `--runs 1 --keep-temp` e leitura do `trace.jsonl`

## Requisitos não funcionais

| Requisito | Marca |
|---|---|
| Padrões seguros | aplica — nada é instalado nem baixado sem aprovação (D-12); caminhos entre aspas e escapados no filtergraph (D-15); arquivo de origem intacto (invariante 1) |
| Versão-alvo da linguagem | aplica — FFmpeg mínimo 6.1, recomendado 8.x/9.x, decisão por recurso (D-11); scripts em bash compatível com 3.2 |
| Concorrência e estado global | aplica — `-j 4` roda casos em paralelo; resultados em `evals/results/` (ignorado) |
| Validação de entrada | não aplica (entradas são os prompts fixos dos casos) |
| Idioma | aplica — prompts em português; `description` do router em português (D-7) |
| Compatibilidade | aplica — nada em `fullstack-development/` muda (CA-13); invariantes da spec sem exceção |

## Método

- `check-router-eval.sh` roda o comando de disparo e calcula as taxas a partir dos resultados gravados; o valor esperado (80%, 0) vem de CA-10.
- `run_loop` até 5 iterações; a versão escolhida e o score vão para o log.

## Entregáveis

- **Casos de disparo** — casos de falha: negativo próximo que dispara (CT-24); `fullstack-development` carregado junto (CT-35)
- **`description` otimizada** — casos de falha: acima de 1.024 caracteres; `SKILL.md` acima de 800 palavras (CT-28)

## Critério de pronto

- [ ] Router invocado em 80% ou mais dos positivos e em nenhum negativo (CT-24, CA-10, D7)
      Prova: `bash .pipelines/video-production/tools/check-router-eval.sh` → exit 0, limite: 1800 s

- [ ] `description` com até 1.024 caracteres e `SKILL.md` do router com até 800 palavras (CT-28, RNF-1)
      Prova: `bash video-production/tests/test-router-limits.sh` → exit 0

- [ ] Com os dois plugins numa pasta Go sem vídeos, nenhuma linha do hook e router do `video-production` não lido (CT-35, CA-14)
      Prova: `bash .pipelines/video-production/tools/smoke-coexist.sh` → exit 0, limite: 600 s

- [ ] Log do `run_loop` com a versão escolhida e o score de teste (RF-28)
      Prova: `grep -q 'Versão escolhida' video-production/evals/router-description-log.md` → exit 0

- [ ] Todo `SKILL.md` dentro dos limites e com ponteiros válidos (RF-5)
      Prova: `bash video-production/scripts/check-skills.sh` → exit 0

- [ ] Tabela do router confere com o disco (RF-29)
      Prova: `bash video-production/scripts/validate-router.sh` → exit 0

- [ ] Suíte estática e de hooks verde
      Prova: `bash video-production/tests/run.sh` → exit 0, limite: 600 s

- [ ] Nenhum arquivo de teste perdeu assertivas nem ganhou skips
      Prova: `bash fullstack-development/scripts/check-assertions.sh .pipelines/video-production` → exit 0

- [ ] `fullstack-development/` sem alteração em relação à `develop` (CA-13)
      Prova: `git diff --quiet origin/develop -- fullstack-development/` → exit 0

## Revisão

`medium` — texto de `description` e casos de eval. Revisado no ponto R8.

## Decisões

D4 e D7 do `PLAN.md`.

## Emendas

Nenhuma.
