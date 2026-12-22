# Fase 07 — Skill transcription

## Objetivo

Criar a skill de transcrição (RF-8): motor escolhido pela presença do filtro `whisper` ou do pacote Python, modelos baixados só com aprovação (D-12), idioma explícito, VAD, JSON de palavras e cache (D-15).

## Por que agora

Legendas (fase 08) e edição por transcrição (cortes por palavra) dependem do JSON de palavras e do cache.

## Pré-requisito

Fases 01, 02 e 03 concluídas (scripts, fixtures, ferramentas de prova e hook) e fase 04 (`video-base`) concluída; fase imediatamente anterior com *Pronto quando* cumprido. `make-fixtures.sh` rodado na estação.

## Escopo

- `skills/domains/transcription/SKILL.md` com todos os itens de RF-8
- `references/`: `engines.md`, `models.md`, `json-format.md`, `cache.md`
- `evals/skills/transcription/evals.json` com os casos `ct-18-whisper`, `ct-26`
- Linha da skill na tabela do router

## Fora de escopo

- Instalar `faster-whisper` ou baixar modelo sem aprovação explícita do André (ação fora da tabela)

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| Itens obrigatórios de `transcription` | `.claude/specs/video-production.md:175` | 2026-12-22 |
| Padrões de modelo e destinos | `.claude/specs/video-production.md:67` (D-12) | 2026-12-22 |
| Cache em `edit/transcripts/<sha256 12>-<motor>-<modelo>-<idioma>.json` | `.claude/specs/video-production.md:73` | 2026-12-22 |
| Estação sem filtro `whisper` e sem `faster_whisper`/`whisperx` | `ffmpeg -filters`; `importlib.util.find_spec` (estação) | 2026-12-22 |
| Corpo do `SKILL.md` com até 2.000 palavras (alvo 1.500), medido com `wc -w`; blocos de código de até 7 linhas | `.claude/specs/video-production.md:51` (D-4) | 2026-12-22 |
| Workspaces do `skill-creator` em `video-production/evals/workspaces/`; evidência versionada em `evals/skills/<skill>/` | `.claude/specs/video-production.md:78` (D-18) | 2026-12-22 |
| Layout do workspace do `skill-creator`: `iteration-N/<caso>/with_skill/run-K/outputs/` | `/mnt/skills/examples/skill-creator/SKILL.md:166-183` (estação) | 2026-12-22 |

Conferir no pré-voo da fase (premissas "não conferido" da spec, `.claude/specs/video-production.md:111-126`), anexando o resultado à tabela acima:

- Opções do filtro `whisper` no 9.0.x e ausência de tempo por palavra (P1): `ffmpeg -h filter=whisper` — só no ambiente com FFmpeg ≥ 8.0 (fase 19, se a estação não tiver)

## Requisitos não funcionais

| Requisito | Marca |
|---|---|
| Padrões seguros | aplica — nada é instalado nem baixado sem aprovação (D-12); caminhos entre aspas e escapados no filtergraph (D-15); arquivo de origem intacto (invariante 1) |
| Versão-alvo da linguagem | aplica — FFmpeg mínimo 6.1, recomendado 8.x/9.x, decisão por recurso (D-11); scripts em bash compatível com 3.2 |
| Concorrência e estado global | aplica — cache em disco: escrita atômica do JSON; chave com hash, motor, modelo e idioma; arquivo de cache corrompido é ignorado e refeito |
| Validação de entrada | aplica — arquivo ausente, nome com espaço, acento, apóstrofo e dois-pontos (F15), entrada sem áudio ou sem vídeo |
| Idioma | aplica — corpo, exemplos e mensagens em português; `description` em inglês (D-7) |
| Compatibilidade | aplica — nada em `fullstack-development/` muda (CA-13); invariantes da spec sem exceção |

## Método

- Seguir o procedimento "Fase de skill" do `RUNBOOK.md` (pré-voo, rascunho, `evals.json`, iteração 1 com 3 execuções com e sem a skill, `check-e2e.sh`, revisão no `generate_review.py --static`, iteração 2, `iteration-log.md`, linha no router).
- Os valores esperados dos `checks` vêm da spec do plugin (CA e CT), não do conteúdo da skill.
- O caso passa quando `check-e2e.sh` acha 2 ou mais execuções `with_skill` aprovadas em 3 na iteração mais recente.

## Entregáveis

- **`skills/domains/transcription/SKILL.md` e `references/`** — casos de falha: FFmpeg falso 9.0 sem `whisper`: oferece o caminho Python, sem baixar nada sem aprovação (metade de CT-18, D8) (caminho feliz coberto por `ct-26`)
- **`evals/skills/transcription/evals.json` e `iteration-log.md`** — casos de falha: caso sem `checks`; iteração sem taxa com e sem a skill

## Critério de pronto

- [ ] FFmpeg falso 9.0 sem `whisper`: oferece o caminho Python, sem baixar nada sem aprovação (metade de CT-18, D8)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh transcription ct-18-whisper` → exit 0, limite: 300 s

- [ ] Segunda transcrição do mesmo arquivo reaproveita o JSON do cache sem rodar o motor (CT-26)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh transcription ct-26` → exit 0, limite: 300 s

- [ ] Evidência do `skill-creator` de `transcription`: `evals.json` com 2 a 5 casos e `checks`, `iteration-log.md` com 2 ou mais iterações e taxas com e sem a skill (RF-24, RF-25, CA-12, D6)
      Prova: `bash .pipelines/video-production/tools/check-skill-evidence.sh transcription` → exit 0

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

## Modo

`assistido` — o caso `ct-26` precisa de um motor instalado (instalação e download pedidos ao André, D-12).

## Decisões

D8 do `PLAN.md`.

## Emendas

Nenhuma.
