# Fase 13 — Skill effects

## Objetivo

Criar a skill de efeitos (RF-13): transições, overlay, chroma key, zoom, velocidade, reenquadramento vertical, ocultação de dados pessoais, vinheta e granulação.

## Por que agora

Reenquadramento vertical (CA-8) é pedido frequente para redes.

## Pré-requisito

Fases 01, 02 e 03 concluídas (scripts, fixtures, ferramentas de prova e hook) e fase 04 (`video-base`) concluída; fase imediatamente anterior com *Pronto quando* cumprido. `make-fixtures.sh` rodado na estação.

## Escopo

- `skills/domains/effects/SKILL.md` com todos os itens de RF-13
- `references/`: `transitions.md`, `overlay-key.md`, `reframe.md`, `speed.md`, `privacy.md`
- `evals/skills/effects/evals.json` com os casos `ct-15`, `ct-37`
- Linha da skill na tabela do router

## Fora de escopo

- Gráficos animados (fase 14)

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| Itens obrigatórios de `effects` | `.claude/specs/video-production.md:191` | 2026-12-22 |
| Saídas de CT-15 e CT-37 | `.claude/specs/video-production.md:385`, `:407` | 2026-12-22 |
| Estação tem `xfade` e `pixelize` | `ffmpeg -filters` (estação) | 2026-12-22 |
| Corpo do `SKILL.md` com até 2.000 palavras (alvo 1.500), medido com `wc -w`; blocos de código de até 7 linhas | `.claude/specs/video-production.md:51` (D-4) | 2026-12-22 |
| Workspaces do `skill-creator` em `video-production/evals/workspaces/`; evidência versionada em `evals/skills/<skill>/` | `.claude/specs/video-production.md:78` (D-18) | 2026-12-22 |
| Layout do workspace do `skill-creator`: `iteration-N/<caso>/with_skill/run-K/outputs/` | `/mnt/skills/examples/skill-creator/SKILL.md:166-183` (estação) | 2026-12-22 |

Conferir no pré-voo da fase (premissas "não conferido" da spec, `.claude/specs/video-production.md:111-126`), anexando o resultado à tabela acima:

- Faixa do `atempo` (0,5–100) e `pixelize` a partir do 7.0 (P10): `ffmpeg -h filter=atempo`

## Requisitos não funcionais

| Requisito | Marca |
|---|---|
| Padrões seguros | aplica — nada é instalado nem baixado sem aprovação (D-12); caminhos entre aspas e escapados no filtergraph (D-15); arquivo de origem intacto (invariante 1) |
| Versão-alvo da linguagem | aplica — FFmpeg mínimo 6.1, recomendado 8.x/9.x, decisão por recurso (D-11); scripts em bash compatível com 3.2 |
| Concorrência e estado global | não aplica (skill em Markdown, sem estado compartilhado) |
| Validação de entrada | aplica — arquivo ausente, nome com espaço, acento, apóstrofo e dois-pontos (F15), entrada sem áudio ou sem vídeo |
| Idioma | aplica — corpo, exemplos e mensagens em português; `description` em inglês (D-7) |
| Compatibilidade | aplica — nada em `fullstack-development/` muda (CA-13); invariantes da spec sem exceção |

## Método

- Seguir o procedimento "Fase de skill" do `RUNBOOK.md` (pré-voo, rascunho, `evals.json`, iteração 1 com 3 execuções com e sem a skill, `check-e2e.sh`, revisão no `generate_review.py --static`, iteração 2, `iteration-log.md`, linha no router).
- Os valores esperados dos `checks` vêm da spec do plugin (CA e CT), não do conteúdo da skill.
- O caso passa quando `check-e2e.sh` acha 2 ou mais execuções `with_skill` aprovadas em 3 na iteração mais recente.

## Entregáveis

- **`skills/domains/effects/SKILL.md` e `references/`** — casos de falha: F1 + F7 "junte com transição": iguala resolução, fps e formato antes do `xfade`, sem erro (CT-37) (caminho feliz coberto por `ct-15`)
- **`evals/skills/effects/evals.json` e `iteration-log.md`** — casos de falha: caso sem `checks`; iteração sem taxa com e sem a skill

## Critério de pronto

- [ ] F1 "deixe vertical para o Reels": 1080×1920 e duração ± 0,1 s (CT-15, CA-8)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh effects ct-15` → exit 0, limite: 300 s

- [ ] F1 + F7 "junte com transição": iguala resolução, fps e formato antes do `xfade`, sem erro (CT-37)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh effects ct-37` → exit 0, limite: 300 s

- [ ] Evidência do `skill-creator` de `effects`: `evals.json` com 2 a 5 casos e `checks`, `iteration-log.md` com 2 ou mais iterações e taxas com e sem a skill (RF-24, RF-25, CA-12, D6)
      Prova: `bash .pipelines/video-production/tools/check-skill-evidence.sh effects` → exit 0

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

`medium` — segue o molde da fase 06.

## Decisões

Nenhuma própria da fase. Valem D1 a D9 do `PLAN.md`.

## Emendas

Nenhuma.
