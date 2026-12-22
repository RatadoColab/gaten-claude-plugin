# Fase 11 — Skill export

## Objetivo

Criar a skill de exportação (RF-15): presets por destino com data, codecs e escalas de qualidade, encoders de hardware por detecção, tamanho-alvo em duas passadas, proxies e miniatura.

## Por que agora

Fecha a entrega B: todo fluxo termina em exportação, e o exemplo da spec exporta para o YouTube.

## Pré-requisito

Fases 01, 02 e 03 concluídas (scripts, fixtures, ferramentas de prova e hook) e fase 04 (`video-base`) concluída; fase imediatamente anterior com *Pronto quando* cumprido. `make-fixtures.sh` rodado na estação.

## Escopo

- `skills/domains/export/SKILL.md` com todos os itens de RF-15
- `references/`: `presets.md` (com data da conferência), `codecs.md`, `target-size.md`
- `evals/skills/export/evals.json` com os casos `ct-12`, `ct-13`, `ct-14`, `ct-25`
- Linha da skill na tabela do router

## Fora de escopo

- Publicação nas plataformas (fora de escopo da spec)

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| Itens obrigatórios de `export` | `.claude/specs/video-production.md:193` | 2026-12-22 |
| Saídas esperadas de CT-12, CT-13, CT-14 e CT-25 | `.claude/specs/video-production.md:382-384`, `:395` | 2026-12-22 |
| Estação tem `libx264`, `libx265` e `libsvtav1` | `ffmpeg -encoders` (estação) | 2026-12-22 |
| Corpo do `SKILL.md` com até 2.000 palavras (alvo 1.500), medido com `wc -w`; blocos de código de até 7 linhas | `.claude/specs/video-production.md:51` (D-4) | 2026-12-22 |
| Workspaces do `skill-creator` em `video-production/evals/workspaces/`; evidência versionada em `evals/skills/<skill>/` | `.claude/specs/video-production.md:78` (D-18) | 2026-12-22 |
| Layout do workspace do `skill-creator`: `iteration-N/<caso>/with_skill/run-K/outputs/` | `/mnt/skills/examples/skill-creator/SKILL.md:166-183` (estação) | 2026-12-22 |

Conferir no pré-voo da fase (premissas "não conferido" da spec, `.claude/specs/video-production.md:111-126`), anexando o resultado à tabela acima:

- Recomendações atuais do YouTube (P4)
- Especificações de Reels, TikTok, Shorts e WhatsApp (P6), com a data gravada na skill

## Requisitos não funcionais

| Requisito | Marca |
|---|---|
| Padrões seguros | aplica — nada é instalado nem baixado sem aprovação (D-12); caminhos entre aspas e escapados no filtergraph (D-15); arquivo de origem intacto (invariante 1) |
| Versão-alvo da linguagem | aplica — FFmpeg mínimo 6.1, recomendado 8.x/9.x, decisão por recurso (D-11); scripts em bash compatível com 3.2 |
| Concorrência e estado global | não aplica (skill em Markdown, sem estado compartilhado) |
| Validação de entrada | aplica — F15 (`aula d'água: teste.mp4`), pasta somente leitura, tamanho-alvo inviável |
| Idioma | aplica — corpo, exemplos e mensagens em português; `description` em inglês (D-7) |
| Compatibilidade | aplica — nada em `fullstack-development/` muda (CA-13); invariantes da spec sem exceção |

## Método

- Seguir o procedimento "Fase de skill" do `RUNBOOK.md` (pré-voo, rascunho, `evals.json`, iteração 1 com 3 execuções com e sem a skill, `check-e2e.sh`, revisão no `generate_review.py --static`, iteração 2, `iteration-log.md`, linha no router).
- Os valores esperados dos `checks` vêm da spec do plugin (CA e CT), não do conteúdo da skill.
- O caso passa quando `check-e2e.sh` acha 2 ou mais execuções `with_skill` aprovadas em 3 na iteração mais recente.

## Entregáveis

- **`skills/domains/export/SKILL.md` e `references/`** — casos de falha: F15 em pasta somente leitura: origem intacta, saída em `./edit/` do projeto com aviso (CT-25) (caminho feliz coberto por `ct-12`, `ct-13`, `ct-14`)
- **`evals/skills/export/evals.json` e `iteration-log.md`** — casos de falha: caso sem `checks`; iteração sem taxa com e sem a skill

## Critério de pronto

- [ ] F6 "exporte para o YouTube": yuv420p, H.264, AAC 48 kHz, faststart, pares, BT.709 (CT-12, CA-7)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh export ct-12` → exit 0, limite: 300 s

- [ ] F5 1279×719: 1278×718 ou 1280×720, desvio de proporção ≤ 0,5% (CT-13)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh export ct-13` → exit 0, limite: 300 s

- [ ] F6 "caber em 10 MB": saída ≤ 10 MB e duração ± 0,1 s (CT-14)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh export ct-14` → exit 0, limite: 300 s

- [ ] F15 em pasta somente leitura: origem intacta, saída em `./edit/` do projeto com aviso (CT-25)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh export ct-25` → exit 0, limite: 300 s

- [ ] Evidência do `skill-creator` de `export`: `evals.json` com 2 a 5 casos e `checks`, `iteration-log.md` com 2 ou mais iterações e taxas com e sem a skill (RF-24, RF-25, CA-12, D6)
      Prova: `bash .pipelines/video-production/tools/check-skill-evidence.sh export` → exit 0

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

D6 do `PLAN.md` (4 casos neste `evals.json`).

## Emendas

Nenhuma.
