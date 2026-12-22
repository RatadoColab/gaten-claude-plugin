# Fase 08 — Skill captions

## Objetivo

Criar a skill de legendas (RF-9): formatos e faixas por container, regimes tradicional e dinâmico, escapes, margens 9:16, ordem de queima (invariante 3) e verificação de fonte.

## Por que agora

Legenda é pedida em quase todo vídeo para redes; depende da transcrição (fase 07).

## Pré-requisito

Fases 01, 02 e 03 concluídas (scripts, fixtures, ferramentas de prova e hook) e fase 04 (`video-base`) concluída; fase imediatamente anterior com *Pronto quando* cumprido. `make-fixtures.sh` rodado na estação.

## Escopo

- `skills/domains/captions/SKILL.md` com todos os itens de RF-9
- `references/`: `formats.md`, `traditional.md`, `dynamic-ass.md`, `escaping.md`, `safe-margins.md`
- `evals/skills/captions/evals.json` com os casos `ct-09-11`, `ct-10`, `ct-41`, `ca-06`
- Linha da skill na tabela do router

## Fora de escopo

- Títulos e lower thirds (fase 14)

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| Itens obrigatórios de `captions` | `.claude/specs/video-production.md:176-182` | 2026-12-22 |
| Limites de CT-9, CT-10 e CT-11 | `.claude/specs/video-production.md:379-381` | 2026-12-22 |
| Legenda queimada depois de todo redimensionamento, cor, efeitos e overlays | `.claude/specs/video-production.md:150` | 2026-12-22 |
| Corpo do `SKILL.md` com até 2.000 palavras (alvo 1.500), medido com `wc -w`; blocos de código de até 7 linhas | `.claude/specs/video-production.md:51` (D-4) | 2026-12-22 |
| Workspaces do `skill-creator` em `video-production/evals/workspaces/`; evidência versionada em `evals/skills/<skill>/` | `.claude/specs/video-production.md:78` (D-18) | 2026-12-22 |
| Layout do workspace do `skill-creator`: `iteration-N/<caso>/with_skill/run-K/outputs/` | `/mnt/skills/examples/skill-creator/SKILL.md:166-183` (estação) | 2026-12-22 |

Conferir no pré-voo da fase (premissas "não conferido" da spec, `.claude/specs/video-production.md:111-126`), anexando o resultado à tabela acima:

- Regras pt-BR da Netflix (P5)
- Margens seguras 9:16 (P7), registradas como recomendação com data
- `webvtt` não aceito no MP4; `mov_text`, `webvtt`, `srt`/`ass` por container (P9): `ffmpeg -h muxer=mp4` e teste de mux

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

- **`skills/domains/captions/SKILL.md` e `references/`** — casos de falha: FFmpeg falso sem `subtitles`/`ass`: faixa `mov_text` embutida e aviso de recurso ausente (CT-41, D5) (caminho feliz coberto por `ct-09-11`, `ct-10`, `ca-06`)
- **`evals/skills/captions/evals.json` e `iteration-log.md`** — casos de falha: caso sem `checks`; iteração sem taxa com e sem a skill

## Critério de pronto

- [ ] Transcrição de exemplo com frases de 42 e 43 caracteres e evento de 34 caracteres em 2,0 e 1,9 s: SRT passa em `srt_rules` (CT-9, CT-11, CA-6)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh captions ct-09-11` → exit 0, limite: 300 s

- [ ] Texto com `{ } \ & < > ' : %` e acentos: ASS, VTT e `drawtext` escapados e renderizados sem erro (CT-10)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh captions ct-10` → exit 0, limite: 300 s

- [ ] FFmpeg falso sem `subtitles`/`ass`: faixa `mov_text` embutida e aviso de recurso ausente (CT-41, D5)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh captions ct-41` → exit 0, limite: 300 s

- [ ] F11 (ou JSON de exemplo se F11 for pulado): nenhuma linha acima de 42 caracteres, 2 linhas, 17 CPS, duração 0,83–7 s (CA-6)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh captions ca-06` → exit 0, limite: 300 s

- [ ] Evidência do `skill-creator` de `captions`: `evals.json` com 2 a 5 casos e `checks`, `iteration-log.md` com 2 ou mais iterações e taxas com e sem a skill (RF-24, RF-25, CA-12, D6)
      Prova: `bash .pipelines/video-production/tools/check-skill-evidence.sh captions` → exit 0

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

D5 e D6 do `PLAN.md`.

## Emendas

Nenhuma.
