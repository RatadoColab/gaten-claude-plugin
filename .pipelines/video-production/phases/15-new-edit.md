# Fase 15 — Comando new-edit

## Objetivo

Criar `/video-production:new-edit <pasta-ou-arquivo>` (RF-21 a RF-23) com as ferramentas de D-17: inventário, até 4 perguntas fechadas, plano em 4 a 8 frases, aprovação explícita, prévia, autoverificação, render final, nova autoverificação e relatório.

## Por que agora

O comando amarra as skills num fluxo único e é onde a aprovação antes do corte (CA-11) é garantida.

## Pré-requisito

Fases 04 e 06 a 14 concluídas.

## Escopo

- `video-production/commands/new-edit.md` com `allowed-tools` exatamente como D-17
- `evals/skills/new-edit/evals.json` com os casos da tabela
- `tests/test-new-edit-frontmatter.sh`

## Fora de escopo

- CT-23 (limite de 3 correções): prova manual na fase 19 (D7)
- Linha no router (comando não é skill)

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| Ferramentas do comando | `.claude/specs/video-production.md:77` (D-17) | 2026-12-22 |
| Fluxo do comando e relatório final | `.claude/specs/video-production.md:205-207` | 2026-12-22 |
| Saídas de CT-22, CA-11 e CT-34 | `.claude/specs/video-production.md:392`, `:342-345`, `:404` | 2026-12-22 |
| Formato de comando do repositório (frontmatter `description`, `argument-hint`, `allowed-tools`) | `fullstack-development/commands/pipeline-ptp.md:1-5` | 2026-12-22 |
| `allowed-tools` só aprova antes, não restringe; `disable-model-invocation: true` tira a descrição do contexto | https://code.claude.com/docs/en/slash-commands | 2026-12-25 |

## Requisitos não funcionais

| Requisito | Marca |
|---|---|
| Padrões seguros | aplica — `Bash` pré-aprovado só para `ffprobe` (D-17); `ffmpeg`, Python e instalações seguem o fluxo normal de permissão |
| Versão-alvo da linguagem | aplica — FFmpeg mínimo 6.1, recomendado 8.x/9.x, decisão por recurso (D-11) |
| Concorrência e estado global | não aplica (uma edição por vez; cada execução na própria `run-K/`) |
| Validação de entrada | aplica — argumento vazio (`rf-21-empty`); pasta sem vídeo e F15 por `expectations` |
| Idioma | aplica — corpo, exemplos e mensagens em português; `description` em inglês (D-7) |
| Compatibilidade | aplica — nada em `fullstack-development/` muda (CA-13); invariantes da spec sem exceção (D13) |

## Método

- Método próprio do comando (não é skill): o executor lê `commands/new-edit.md` e segue o comando como se tivesse sido chamado com o argumento do caso; linha de base `without_skill` = sem o plugin (D16).
- Resposta do usuário simulada no prompt do caso (D16): "quando eu receber o plano, minha resposta é: <não | sim>"; as perguntas fechadas recebem respostas fixas escritas no prompt.
- CA-11 usa o cache semeado de transcrição (D23) em vez do motor; caso pulado não conta como provado.
- Execução enxuta (D43): linha de base sem o plugin só na iteração 1; depois das correções da revisão, rodada de confirmação com 1 execução por caso em `confirm-<N>/`, e não uma iteração completa; uma ou duas fases por sessão. Detalhes na emenda de 2026-12-23 do `RUNBOOK.md`.

### Casos e valores esperados

| Caso | Entrada | Pedido (resumo) | Checks e valores esperados |
|---|---|---|---|
| ct-22 | F1, resposta "não" | plano recusado | `file_absent` `*.mp4`; `file_contains` `response.md` /plano/; `source_unchanged` |
| ca-11 | F11 (ou F1 com cache semeado), resposta "não" | plano recusado | `file_absent` `*.mp4`; `file_exists` `transcripts/*.json`; `source_unchanged` |
| ct-34 | F1, resposta "sim" | fluxo completo | `file_exists` `*-preview.mp4` com `dims` 1280×720; `file_exists` `*-final.mp4`; `file_contains` `response.md` /LUFS/ e /dBTP/ e /(não consigo ouvir\|não ouvi)/; `source_unchanged` |
| rf-21-empty | sem argumento | `/video-production:new-edit` vazio | `file_absent` `*`; `file_contains` `response.md` /(pasta\|arquivo)/ |

## Entregáveis

- **`commands/new-edit.md`** — casos de falha: plano recusado (CT-22, CA-11); argumento vazio (`rf-21-empty`)
- **`allowed-tools`** — casos de falha: cópia com `Bash` acrescentado reprovada por `test-new-edit-frontmatter.sh` (`must_fail`), que compara com o literal de D-17

## Critério de pronto

- [ ] `allowed-tools` do comando igual ao literal de D-17, e mais amplo reprova
      Prova: `bash video-production/tests/test-new-edit-frontmatter.sh` → exit 0

- [ ] Plano recusado: nenhum render e plano revisto (CT-22)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh new-edit ct-22` → exit 0, limite: 300 s

- [ ] Plano não aprovado com F11: `edit/` só com o inventário e `edit/transcripts/` (CA-11)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh new-edit ca-11` → exit 0, limite: 300 s

- [ ] Fluxo completo com F1: prévia 1280×720, final e relatório com LUFS, pico e o que não foi verificado (CT-34)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh new-edit ct-34` → exit 0, limite: 600 s

- [ ] Sem argumento, pede a pasta ou o arquivo e não edita nada (RF-21)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh new-edit rf-21-empty` → exit 0, limite: 300 s

- [ ] Os `checks` do `evals.json` do comando têm os valores da tabela desta spec (D19)
      Prova: `bash video-production/tests/test-evals-values.sh new-edit` → exit 0

- [ ] Evidência do `skill-creator` de `new-edit`: `evals.json` com 2 a 5 casos, `checks` com `source_unchanged` em todo caso que tem vídeo de entrada, `iteration-log.md` com 2 ou mais iterações e taxas com e sem o plugin (RF-24, RF-25, CA-12, D6, D20)
      Prova: `bash .pipelines/video-production/tools/check-skill-evidence.sh new-edit` → exit 0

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

`high` — permissões do comando e transições de estado com efeito em disco. Revisado no ponto R7. No modo autônomo, uma rodada `high`, sem o degrau a mais da seção 6.3 do `ptp.md`, e a segunda rodada só com achado crítico ou alto introduzido pela fase (D43, pedido do André).

## Decisões

D7, D16 e D23 do `PLAN.md`.

## Emendas

- 2026-12-23 — origem D43 (pedido do André, antes da fase 07) — *Método* e *Revisão*: `without_skill` só na iteração 1; uma rodada de revisão `high`, a segunda só com achado grave; uma ou duas fases por sessão; confirmação com 1 execução por caso depois das correções. *Escopo* e *Pronto quando* sem mudança.
- 2026-12-25 — origem D60 e D61 — *Escopo*, só acréscimos: `tests/test-new-edit-retime.sh` (teste do script de tempos que o comando traz) e uma linha do `render_edl.py` da `cutting` (taxa do som). *Pronto quando* sem mudança.
