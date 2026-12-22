# Fase 15 — Comando new-edit

## Objetivo

Criar `/video-production:new-edit <pasta-ou-arquivo>` (RF-21 a RF-23) com as ferramentas de D-17: inventário, até 4 perguntas fechadas, plano em 4 a 8 frases, aprovação explícita, prévia, autoverificação, render final, nova autoverificação e relatório.

## Por que agora

O comando amarra as skills num fluxo único e é onde a aprovação antes do corte (CA-11) é garantida.

## Pré-requisito

Fases 04 a 14 concluídas.

## Escopo

- `video-production/commands/new-edit.md` com `allowed-tools` exatamente como D-17
- `evals/skills/new-edit/evals.json` com `ct-22`, `ca-11`, `ct-34`
- `tests/test-new-edit-frontmatter.sh`

## Fora de escopo

- CT-23 (limite de 3 correções): prova manual na fase 19 (D7)

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| Ferramentas do comando | `.claude/specs/video-production.md:77` (D-17) | 2026-12-22 |
| Fluxo do comando e relatório final | `.claude/specs/video-production.md:205-207` | 2026-12-22 |
| Saídas de CT-22, CA-11 e CT-34 | `.claude/specs/video-production.md:392`, `:342-345`, `:404` | 2026-12-22 |
| Formato de comando do repositório (frontmatter `description`, `argument-hint`, `allowed-tools`) | `fullstack-development/commands/pipeline-ptp.md:1-5` | 2026-12-22 |

Conferir no pré-voo da fase (premissas "não conferido" da spec, `.claude/specs/video-production.md:111-126`), anexando o resultado à tabela acima:

- Como executar o comando com resposta simulada ("não" ao plano) numa execução do `skill-creator` ou `claude -p`: conferir no pré-voo e registrar a forma escolhida como `D<n>`

## Requisitos não funcionais

| Requisito | Marca |
|---|---|
| Padrões seguros | aplica — `Bash` pré-aprovado só para `ffprobe` (D-17); `ffmpeg`, Python e instalações seguem o fluxo normal de permissão |
| Versão-alvo da linguagem | aplica — FFmpeg mínimo 6.1, recomendado 8.x/9.x, decisão por recurso (D-11); scripts em bash compatível com 3.2 |
| Concorrência e estado global | não aplica (uma edição por vez na conversa) |
| Validação de entrada | aplica — argumento vazio, pasta sem vídeo, arquivo inexistente, F15 |
| Idioma | aplica — corpo, exemplos e mensagens em português; `description` em inglês (D-7) |
| Compatibilidade | aplica — nada em `fullstack-development/` muda (CA-13); invariantes da spec sem exceção |

## Método

- Seguir o procedimento "Fase de skill" do `RUNBOOK.md` (pré-voo, rascunho, `evals.json`, iteração 1 com 3 execuções com e sem a skill, `check-e2e.sh`, revisão no `generate_review.py --static`, iteração 2, `iteration-log.md`, linha no router).
- Os valores esperados dos `checks` vêm da spec do plugin (CA e CT), não do conteúdo da skill.
- O caso passa quando `check-e2e.sh` acha 2 ou mais execuções `with_skill` aprovadas em 3 na iteração mais recente.

## Entregáveis

- **`commands/new-edit.md`** — casos de falha: usuário recusa o plano (CT-22, CA-11); `allowed-tools` mais amplo que D-17
- **`evals.json` e `iteration-log.md` do comando** — casos de falha: caso sem `checks`

## Critério de pronto

- [ ] `allowed-tools` do comando igual ao de D-17
      Prova: `bash video-production/tests/test-new-edit-frontmatter.sh` → exit 0

- [ ] Plano recusado: nenhum render e plano revisto (CT-22)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh new-edit ct-22` → exit 0, limite: 300 s

- [ ] Pasta com F11 e plano não aprovado: `edit/` só com o inventário e `edit/transcripts/` (CA-11)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh new-edit ca-11` → exit 0, limite: 300 s

- [ ] Fluxo completo com F1: relatório com arquivos, duração, resolução, fps, codec, LUFS, pico e o que não foi verificado (CT-34)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh new-edit ct-34` → exit 0, limite: 600 s

- [ ] Evidência do `skill-creator` de `new-edit`: `evals.json` com 2 a 5 casos e `checks`, `iteration-log.md` com 2 ou mais iterações e taxas com e sem a skill (RF-24, RF-25, CA-12, D6)
      Prova: `bash .pipelines/video-production/tools/check-skill-evidence.sh new-edit` → exit 0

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

`high` — permissões do comando e transições de estado com efeito em disco. Revisado no ponto R7.

## Decisões

D7 do `PLAN.md`.

## Emendas

Nenhuma.
