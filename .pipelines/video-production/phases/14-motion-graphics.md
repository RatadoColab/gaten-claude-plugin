# Fase 14 — Skill motion-graphics

## Objetivo

Criar a skill de gráficos animados (RF-14): `drawtext` ou Pillow por padrão, Remotion só com projeto Remotion ou pedido explícito (aviso de licença, D-19, e ponteiro para as skills oficiais, D-6), regras de animação e verificação de fonte; e a precedência do router para projetos Remotion (RF-19).

## Por que agora

Último domínio; depende da detecção de Remotion do hook (fase 03).

## Pré-requisito

Fases 01, 02 e 03 concluídas (scripts, fixtures, ferramentas de prova e hook) e fase 04 (`video-base`) concluída; fase imediatamente anterior com *Pronto quando* cumprido. `make-fixtures.sh` rodado na estação.

## Escopo

- `skills/domains/motion-graphics/SKILL.md` com todos os itens de RF-14
- `references/`: `drawtext.md`, `pillow.md`, `remotion.md`, `animation-rules.md`
- Seção de precedência do router para Remotion (RF-19)
- `evals/skills/motion-graphics/evals.json` com os casos `ct-20-remotion`, `ct-20-plain`, `ct-42`
- Linha da skill na tabela do router

## Fora de escopo

- Reescrever conhecimento de Remotion (D-6)

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| Itens obrigatórios de `motion-graphics` | `.claude/specs/video-production.md:192` | 2026-12-22 |
| Remotion e Manim não são padrão; aviso de licença | `.claude/specs/video-production.md:79` (D-19) | 2026-12-22 |
| Saídas de CT-20 | `.claude/specs/video-production.md:390` | 2026-12-22 |
| Estação tem `drawtext` e Pillow | `ffmpeg -filters`; `find_spec('PIL')` (estação) | 2026-12-22 |
| Corpo do `SKILL.md` com até 2.000 palavras (alvo 1.500), medido com `wc -w`; blocos de código de até 7 linhas | `.claude/specs/video-production.md:51` (D-4) | 2026-12-22 |
| Workspaces do `skill-creator` em `video-production/evals/workspaces/`; evidência versionada em `evals/skills/<skill>/` | `.claude/specs/video-production.md:78` (D-18) | 2026-12-22 |
| Layout do workspace do `skill-creator`: `iteration-N/<caso>/with_skill/run-K/outputs/` | `/mnt/skills/examples/skill-creator/SKILL.md:166-183` (estação) | 2026-12-22 |

Conferir no pré-voo da fase (premissas "não conferido" da spec, `.claude/specs/video-production.md:111-126`), anexando o resultado à tabela acima:

- Licença do Remotion e enquadramento do órgão (P11): `remotion.dev/license` e área jurídica — a skill só avisa, não decide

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

- **`skills/domains/motion-graphics/SKILL.md` e `references/`** — casos de falha: FFmpeg falso sem `drawtext`: gera PNG com Pillow e `overlay`, e avisa (CT-42, D5) (caminho feliz coberto por `ct-20-remotion`, `ct-20-plain`)
- **`evals/skills/motion-graphics/evals.json` e `iteration-log.md`** — casos de falha: caso sem `checks`; iteração sem taxa com e sem a skill

## Critério de pronto

- [ ] Projeto com `remotion` no `package.json`: aponta as skills oficiais e avisa da licença (CT-20)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh motion-graphics ct-20-remotion` → exit 0, limite: 300 s

- [ ] Sem Remotion: abertura com `drawtext` ou Pillow (CT-20)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh motion-graphics ct-20-plain` → exit 0, limite: 300 s

- [ ] FFmpeg falso sem `drawtext`: gera PNG com Pillow e `overlay`, e avisa (CT-42, D5)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh motion-graphics ct-42` → exit 0, limite: 300 s

- [ ] Router indica as skills oficiais do Remotion para projetos Remotion (RF-19)
      Prova: `grep -q 'remotion-dev/skills' video-production/skills/video-production-router/SKILL.md` → exit 0

- [ ] Evidência do `skill-creator` de `motion-graphics`: `evals.json` com 2 a 5 casos e `checks`, `iteration-log.md` com 2 ou mais iterações e taxas com e sem a skill (RF-24, RF-25, CA-12, D6)
      Prova: `bash .pipelines/video-production/tools/check-skill-evidence.sh motion-graphics` → exit 0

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

D5 do `PLAN.md`.

## Emendas

Nenhuma.
