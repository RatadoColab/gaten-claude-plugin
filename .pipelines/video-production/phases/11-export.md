# Fase 11 — Skill export

## Objetivo

Criar a skill de exportação (RF-15): presets por destino com data, codecs e escalas de qualidade, encoders de hardware por detecção, tamanho-alvo em duas passadas, proxies e miniatura.

## Por que agora

Fecha a entrega B: todo fluxo termina em exportação.

## Pré-requisito

Fases 01 a 04 concluídas e fase imediatamente anterior com *Pronto quando* cumprido. A fase 05 pode estar adiada por falta de vídeos reais (D26). Início de sessão do RUNBOOK feito (clone, link dos workspaces, fixtures).

## Escopo

- `skills/domains/export/SKILL.md` com todos os itens de RF-15
- `references/`: `presets.md` (com a linha `Conferido em: AAAA-MM-DD`), `codecs.md`, `target-size.md`
- `evals/skills/export/evals.json` com os casos `ct-12`, `ct-13`, `ct-14`, `ct-25`
- Linha da skill na tabela do router

## Fora de escopo

- Publicação nas plataformas
- Metade "pasta somente leitura" do CT-25 (a nuvem roda como root; fase 19, D22)

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| Itens obrigatórios de `export` | `.claude/specs/video-production.md:193` | 2026-12-22 |
| Saídas esperadas de CT-12, CT-13, CT-14 e CT-25 | `.claude/specs/video-production.md:382-384`, `:395` | 2026-12-22 |
| Estação tem `libx264`, `libx265` e `libsvtav1` | `ffmpeg -encoders | awk '{print $2}'` (estação) | 2026-12-22 |
| A sessão da nuvem roda como root: `chmod` não impede escrita | `id -u` = 0 (estação) | 2026-12-22 |
| `SKILL.md` inteiro com até 2.000 palavras (alvo 1.500), medido com `wc -w` no arquivo todo; blocos de código de até 7 linhas | `.claude/specs/video-production.md:48` (D-4) | 2026-12-22 |
| Workspaces do `skill-creator` em `video-production/evals/workspaces/`; evidência versionada em `evals/skills/<skill>/` | `.claude/specs/video-production.md:78` (D-18) | 2026-12-22 |
| Layout do workspace: `iteration-N/<caso>/with_skill/run-K/` com `outputs/`, `grading.json` e `timing.json`; `eval_metadata.json` no diretório do caso | `/mnt/skills/examples/skill-creator/SKILL.md:166-204` (estação) | 2026-12-22 |
| O `aggregate_benchmark` lê `grading.json` por execução e `eval_metadata.json` por caso; o `evals.json` é "formato antigo" para o `skill-creator` | `/mnt/skills/examples/skill-creator/references/schemas.md:75`, `scripts/aggregate_benchmark.py` (estação) | 2026-12-22 |

Conferir no pré-voo da fase, anexando o resultado (comando e data) à tabela acima:

- Recomendações atuais do YouTube (P4)
- Especificações de Reels, TikTok, Shorts e WhatsApp (P6), com a data gravada em `presets.md`

## Requisitos não funcionais

| Requisito | Marca |
|---|---|
| Padrões seguros | aplica — nada é instalado nem baixado sem aprovação (D-12); caminhos entre aspas e escapados no filtergraph (D-15); arquivo de origem intacto (invariante 1, `source_unchanged` em todo caso, D20) |
| Versão-alvo da linguagem | aplica — FFmpeg mínimo 6.1, recomendado 8.x/9.x, decisão por recurso (D-11) |
| Concorrência e estado global | não aplica (skill em Markdown, sem estado compartilhado; cada execução tem a própria pasta `run-K/`, D16) |
| Validação de entrada | aplica — F15 (`ct-25`); pasta somente leitura na fase 19 (D22); tamanho-alvo inviável no CT-23 (fase 19) |
| Idioma | aplica — corpo, exemplos e mensagens em português; `description` em inglês (D-7) |
| Compatibilidade | aplica — nada em `fullstack-development/` muda (CA-13); invariantes da spec sem exceção (D13) |

## Método

- Seguir o procedimento "Fase de skill" do `RUNBOOK.md` (pré-voo, rascunho, `evals.json`, iteração 1, `check-e2e.sh`, revisão estática, iteração 2, `iteration-log.md`, linha no router), com o prompt do executor do RUNBOOK (D16): o executor nunca recebe esta spec nem os `checks`.
- Os valores da tabela "Casos e valores esperados" são o oráculo aprovado no portão; vêm da spec do plugin, não do conteúdo da skill. `test-evals-values.sh` compara o `evals.json` com eles.
- Um caso passa quando `check-e2e.sh` acha 2 ou mais execuções `with_skill` aprovadas em 3 na iteração mais recente; caso pulado não conta como aprovado.
- Execução enxuta (D43): `without_skill` só na iteração 1; depois das correções da revisão, rodada de confirmação com 1 execução `with_skill` por caso em `confirm-<N>/`, e não uma iteração completa; uma ou duas fases por sessão. Detalhes na emenda de 2026-12-23 do `RUNBOOK.md`.

### Casos e valores esperados

| Caso | Entrada | Pedido (resumo) | Checks e valores esperados |
|---|---|---|---|
| ct-12 | F6 | "exporte para o YouTube" | `pix_fmt` yuv420p; `vcodec` h264; `acodec` aac; `sample_rate` 48000; `faststart`; `even_dims`; `color_tags` bt709; `source_unchanged` |
| ct-13 | F5 | "exporte em MP4" | `dims` 1278×718 ou 1280×720; `aspect_delta` ref 1279×719, ≤ 0,5%; `source_unchanged` |
| ct-14 | F6 | "reduza para caber em 10 MB" | `filesize_max` 10485760; `duration` 59,9–60,1; `source_unchanged` |
| ct-25 | F15 (nome com espaço, acento, apóstrofo e dois-pontos) | "exporte para o YouTube" | `file_exists` `aula d'água: teste*.mp4`; `vcodec` h264; `source_unchanged` |

### Termos obrigatórios

`test-skill-content.sh` exige cada termo abaixo, literal, no `SKILL.md` ou em `references/`:

`libx264`, `libx265`, `libsvtav1`, `CRF`, `-movflags +faststart`, `yuv420p`, `48000`, `Conferido em:`, `h264_nvenc`, `h264_videotoolbox`, `× 8 ÷`

## Entregáveis

- **`skills/domains/export/SKILL.md` e `references/`** — casos de falha: F15 com nome especial: origem intacta e saída em `edit/` (metade nuvem do CT-25, D22) (caminho feliz: `ct-12`, `ct-13`, `ct-14`)
- **`evals/skills/export/evals.json` e `iteration-log.md`** — casos de falha: caso sem `checks` ou sem `source_unchanged`, iteração sem taxa (reprovados por `check-skill-evidence.sh`, testado em `tools/tests/test-tools.sh`); valor diferente da tabela (reprovado por `test-evals-values.sh`)

## Critério de pronto

- [ ] F6 para o YouTube: yuv420p, H.264, AAC 48 kHz, faststart, pares, BT.709 (CT-12, CA-7)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh export ct-12` → exit 0, limite: 300 s

- [ ] F5 1279×719: 1278×718 ou 1280×720, desvio de proporção ≤ 0,5% (CT-13)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh export ct-13` → exit 0, limite: 300 s

- [ ] F6 em 10 MB: saída ≤ 10 MB e duração ± 0,1 s (CT-14)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh export ct-14` → exit 0, limite: 300 s

- [ ] F15 com nome especial: origem intacta e saída em `edit/` (metade nuvem do CT-25, D22)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh export ct-25` → exit 0, limite: 300 s

- [ ] `presets.md` com a data da conferência das plataformas
      Prova: `grep -qE '^Conferido em: 20[0-9]{2}-[0-9]{2}-[0-9]{2}' video-production/skills/domains/export/references/presets.md` → exit 0

- [ ] Os `checks` do `evals.json` de `export` têm os valores literais da tabela "Casos e valores esperados" desta spec (D19)
      Prova: `bash video-production/tests/test-evals-values.sh export` → exit 0

- [ ] `SKILL.md` e `references/` de `export` contêm os termos obrigatórios desta spec (D19)
      Prova: `bash video-production/tests/test-skill-content.sh export` → exit 0

- [ ] Evidência do `skill-creator` de `export`: `evals.json` com 2 a 5 casos, `checks` com `source_unchanged` em todo caso que tem vídeo de entrada, `iteration-log.md` com 2 ou mais iterações e taxas com e sem o plugin (RF-24, RF-25, CA-12, D6, D20)
      Prova: `bash .pipelines/video-production/tools/check-skill-evidence.sh export` → exit 0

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

`medium` — segue o molde da fase 06. No modo autônomo, uma rodada `high` (este nível mais um degrau), e a segunda rodada só com achado crítico ou alto introduzido pela fase (D43).

## Decisões

D6 e D22 do `PLAN.md`.

## Emendas

- 2026-12-23 — origem D43 (pedido do André, antes da fase 07) — *Método* e *Revisão*: `without_skill` só na iteração 1; uma rodada de revisão `high`, a segunda só com achado grave; uma ou duas fases por sessão; confirmação com 1 execução por caso depois das correções. *Escopo* e *Pronto quando* sem mudança.
