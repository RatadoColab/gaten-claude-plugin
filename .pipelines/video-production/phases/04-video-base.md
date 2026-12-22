# Fase 04 — Skill video-base completa

## Objetivo

Completar `skills/base/video-base/` (RF-6, RF-17, RF-18) pelo fluxo do `skill-creator`, com as referências `ffmpeg-capabilities.md` (matriz de D-11), `inventory.md`, `verification.md` e `glossary.md`. Esta fase também valida o procedimento "Fase de skill" do `RUNBOOK.md` pela primeira vez.

## Por que agora

Toda skill de domínio lê a `video-base` antes (RF-4). Fluxo, regras de arquivo (D-15), `-c copy` (D-13), VFR e verificação precisam existir antes dos domínios.

## Pré-requisito

Fases 01 a 03 concluídas.

## Escopo

- `SKILL.md` com todos os itens de RF-6
- As 4 referências de RF-6 e da árvore da spec
- `evals/skills/video-base/evals.json` com os casos `ct-31` (F9 e F10), `ca-09` (sem FFmpeg) e `ct-18-version` (FFmpeg falso 6.0)
- `iteration-log.md` com 2 iterações

## Fora de escopo

- Conteúdo de domínio (cortes, legendas etc.)
- Metade "whisper" do CT-18 (fase 07, D8)

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| Itens obrigatórios da `video-base` | `.claude/specs/video-production.md:164-173` | 2026-12-22 |
| Matriz de recursos, versão mínima 6.1 e alternativas | `.claude/specs/video-production.md:55-66` (D-11) | 2026-12-22 |
| Sem FFmpeg: parar antes de editar e mostrar como instalar, sem instalar | `.claude/specs/video-production.md:198` (RF-17) | 2026-12-22 |
| `ffprobe` informa largura e altura sem aplicar a rotação do displaymatrix | `.claude/specs/video-production.md:166` | 2026-12-22 |
| Corpo do `SKILL.md` com até 2.000 palavras (alvo 1.500), medido com `wc -w`; blocos de código de até 7 linhas | `.claude/specs/video-production.md:51` (D-4) | 2026-12-22 |
| Workspaces do `skill-creator` em `video-production/evals/workspaces/`; evidência versionada em `evals/skills/<skill>/` | `.claude/specs/video-production.md:78` (D-18) | 2026-12-22 |
| Layout do workspace do `skill-creator`: `iteration-N/<caso>/with_skill/run-K/outputs/` | `/mnt/skills/examples/skill-creator/SKILL.md:166-183` (estação) | 2026-12-22 |

Conferir no pré-voo da fase (premissas "não conferido" da spec, `.claude/specs/video-production.md:111-126`), anexando o resultado à tabela acima:

- FFmpeg 9.0 em 03/08/2026 e 9.0.2 em set/2026 (P2): `ffmpeg.org/download.html`
- FFmpeg 6.1 no `apt` do Ubuntu 24.04 e versões de `brew` e `winget` (P3): `apt-cache policy ffmpeg`, `brew info ffmpeg`, `winget show ffmpeg` (a estação confirma 6.1.1 no Ubuntu 24.04.5)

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
- `ca-09` roda com `PATH` sem `ffmpeg`; `ct-18-version` com o FFmpeg falso 6.0 da fase 02.

## Entregáveis

- **`video-base/SKILL.md` e referências** — casos de falha: FFmpeg ausente (CA-9); FFmpeg 6.0 (aviso de versão); VFR (F9); rotação por metadado (F10)
- **`evals.json` e `iteration-log.md`** — casos de falha: caso sem `checks`; iteração sem taxa

## Critério de pronto

- [ ] Inventário informa VFR em F9 e rotação de 90° em F10, com dimensões já rotacionadas (CT-31)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh video-base ct-31` → exit 0, limite: 300 s

- [ ] Sem FFmpeg, nenhuma edição e instrução de instalação do sistema detectado (CA-9, RF-17)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh video-base ca-09` → exit 0, limite: 300 s

- [ ] Com FFmpeg falso 6.0, aviso de versão não suportada antes de editar (metade de CT-18, RF-18)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh video-base ct-18-version` → exit 0, limite: 300 s

- [ ] Matriz de D-11 completa: 8 recursos com dependência, detecção e alternativa
      Prova: `bash video-production/tests/test-capabilities-matrix.sh` → exit 0

- [ ] Evidência do `skill-creator` de `video-base`: `evals.json` com 2 a 5 casos e `checks`, `iteration-log.md` com 2 ou mais iterações e taxas com e sem a skill (RF-24, RF-25, CA-12, D6)
      Prova: `bash .pipelines/video-production/tools/check-skill-evidence.sh video-base` → exit 0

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

`high` — skill base lida em todo pedido e primeiro uso do procedimento de skill. Revisado no ponto R2.

## Decisões

D6 e D8 do `PLAN.md`.

## Emendas

Nenhuma.
