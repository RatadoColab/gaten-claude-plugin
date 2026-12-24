# Fase 13 — Skill effects

## Objetivo

Criar a skill de efeitos (RF-13): transições, overlay, chroma key, zoom, velocidade, reenquadramento vertical, ocultação de dados pessoais, vinheta e granulação.

## Por que agora

Reenquadramento vertical (CA-8) é pedido frequente para redes.

## Pré-requisito

Fases 01 a 04 concluídas e fase imediatamente anterior com *Pronto quando* cumprido. A fase 05 pode estar adiada por falta de vídeos reais (D26). Início de sessão do RUNBOOK feito (clone, link dos workspaces, fixtures).

## Escopo

- `skills/domains/effects/SKILL.md` com todos os itens de RF-13
- `references/`: `transitions.md`, `overlay-key.md`, `reframe.md`, `speed.md`, `privacy.md`
- `evals/skills/effects/evals.json` com os casos `ct-15`, `ct-37`, `rf-13-speed`, `rf-13-privacy`
- Linha da skill na tabela do router

## Fora de escopo

- Gráficos animados (fase 14)

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| Itens obrigatórios de `effects` | `.claude/specs/video-production.md:191` | 2026-12-22 |
| Saídas de CT-15 e CT-37 | `.claude/specs/video-production.md:385`, `:407` | 2026-12-22 |
| Estação tem `xfade` e `pixelize` | `ffmpeg -filters | awk '{print $2}'` (estação) | 2026-12-22 |
| `SKILL.md` inteiro com até 2.000 palavras (alvo 1.500), medido com `wc -w` no arquivo todo; blocos de código de até 7 linhas | `.claude/specs/video-production.md:48` (D-4) | 2026-12-22 |
| Workspaces do `skill-creator` em `video-production/evals/workspaces/`; evidência versionada em `evals/skills/<skill>/` | `.claude/specs/video-production.md:78` (D-18) | 2026-12-22 |
| Layout do workspace: `iteration-N/<caso>/with_skill/run-K/` com `outputs/`, `grading.json` e `timing.json`; `eval_metadata.json` no diretório do caso | `/mnt/skills/examples/skill-creator/SKILL.md:166-204` (estação) | 2026-12-22 |
| O `aggregate_benchmark` lê `grading.json` por execução e `eval_metadata.json` por caso; o `evals.json` é "formato antigo" para o `skill-creator` | `/mnt/skills/examples/skill-creator/references/schemas.md:75`, `scripts/aggregate_benchmark.py` (estação) | 2026-12-22 |
| Pré-voo: estação com `xfade`, `acrossfade`, `pixelize`, `atempo`, `chromakey`, `colorkey`, `despill`, `zoompan`, `drawbox`, `delogo`, `vignette`, `noise`, `gblur`, `boxblur` e `overlay` | `ffmpeg -hide_banner -filters \| awk '$2=="<filtro>"'` (estação, FFmpeg 6.1.1) | 2026-12-24 |
| Pré-voo: `atempo` de 0,5 a 100; `pixelize` já existe no 6.1 (a premissa P10 dizia 7.0), com blocos `w`/`h` de 1 a 1024 | `ffmpeg -hide_banner -h filter=atempo`, `-h filter=pixelize` (estação) | 2026-12-24 |
| Pré-voo: `xfade` recusa entradas com tamanho, timebase ou fps diferentes (`First input link main parameters (size 1920x1080) do not match ...`, `... timebase (1/15360) do not match ... (1/30000)`, `... frame rate (30/1) do not match ... (25/1)`) | `ffmpeg -i F1.mp4 -i F7.mp4 -filter_complex xfade=duration=1:offset=9` e cópias com outra timebase e outro fps (estação) | 2026-12-24 |
| Pré-voo: F1 1920×1080 e F7 1080×1920, 30 fps, `yuv420p`, timebase 1/15360, sem marca de cor, AAC 48 kHz mono, 10 s; o F1 tem um relógio em texto no canto superior esquerdo (cerca de 100×36 px) | `ffprobe` e quadro extraído (estação) | 2026-12-24 |
| Pré-voo: `despill` recebe `argb` (conversão automática BT.601); `overlay` de PNG sem matriz explícita converte em BT.601 (`#C08060` → Y 138, U 104, V 158; com `out_color_matrix=bt709`, 135, 107, 157) | `-v verbose` e quadro `rawvideo` medido (estação) | 2026-12-24 |

Conferir no pré-voo da fase, anexando o resultado (comando e data) à tabela acima:

- Faixa do `atempo` (0,5–100) e `pixelize` a partir do 7.0 (P10): `ffmpeg -h filter=atempo`

## Requisitos não funcionais

| Requisito | Marca |
|---|---|
| Padrões seguros | aplica — nada é instalado nem baixado sem aprovação (D-12); caminhos entre aspas e escapados no filtergraph (D-15); arquivo de origem intacto (invariante 1, `source_unchanged` em todo caso, D20) |
| Versão-alvo da linguagem | aplica — FFmpeg mínimo 6.1, recomendado 8.x/9.x, decisão por recurso (D-11) |
| Concorrência e estado global | não aplica (skill em Markdown, sem estado compartilhado; cada execução tem a própria pasta `run-K/`, D16) |
| Validação de entrada | aplica — coberto pelos casos listados em "Casos e valores esperados"; o resto (F15 em todas as skills, entrada sem áudio ou sem vídeo) fica para as `expectations` e a revisão do ponto de agrupamento |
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
| ct-15 | F1 | "deixe vertical para o Reels" | `dims` 1080×1920; `duration` 9,9–10,1; `source_unchanged` |
| ct-37 | F1 + F7 | "junte com transição de 1 s" | `even_dims`; `dims` 1920×1080 ou 1080×1920; `duration` 18,9–19,1 (10 + 10 − 1); `source_unchanged` |
| rf-13-speed | F1 | "deixe o vídeo 4 vezes mais rápido" | `duration` 2,4–2,6; `file_contains` `response.md` /atempo/; `source_unchanged` |
| rf-13-privacy | F1 | "esconda o canto superior esquerdo, tem dados pessoais" | `fake_log_contains` /drawbox\|pixelize/; `fake_log_absent` /delogo/; `source_unchanged` |

### Termos obrigatórios

`test-skill-content.sh` exige cada termo abaixo, literal, no `SKILL.md` ou em `references/`:

`xfade`, `acrossfade`, `offset`, `setpts=PTS-STARTPTS`, `chromakey`, `despill`, `zoompan`, `atempo`, `drawbox=t=fill`, `pixelize`, `delogo`

## Entregáveis

- **`skills/domains/effects/SKILL.md` e `references/`** — casos de falha: F1 + F7 com transição: iguala resolução, fps e formato antes do `xfade` (CT-37); Ocultação de dados pessoais com `drawbox` ou pixelização, nunca `delogo` (RF-13) (caminho feliz: `ct-15`, `rf-13-speed`)
- **`evals/skills/effects/evals.json` e `iteration-log.md`** — casos de falha: caso sem `checks` ou sem `source_unchanged`, iteração sem taxa (reprovados por `check-skill-evidence.sh`, testado em `tools/tests/test-tools.sh`); valor diferente da tabela (reprovado por `test-evals-values.sh`)

## Critério de pronto

- [ ] F1 vertical para o Reels: 1080×1920 e duração ± 0,1 s (CT-15, CA-8)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh effects ct-15` → exit 0, limite: 300 s

- [ ] F1 + F7 com transição: iguala resolução, fps e formato antes do `xfade` (CT-37)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh effects ct-37` → exit 0, limite: 300 s

- [ ] Velocidade 4× com `setpts` e `atempo` encadeado: duração 2,5 s (RF-13)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh effects rf-13-speed` → exit 0, limite: 300 s

- [ ] Ocultação de dados pessoais com `drawbox` ou pixelização, nunca `delogo` (RF-13)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh effects rf-13-privacy` → exit 0, limite: 300 s

- [ ] Os `checks` do `evals.json` de `effects` têm os valores literais da tabela "Casos e valores esperados" desta spec (D19)
      Prova: `bash video-production/tests/test-evals-values.sh effects` → exit 0

- [ ] `SKILL.md` e `references/` de `effects` contêm os termos obrigatórios desta spec (D19)
      Prova: `bash video-production/tests/test-skill-content.sh effects` → exit 0

- [ ] Evidência do `skill-creator` de `effects`: `evals.json` com 2 a 5 casos, `checks` com `source_unchanged` em todo caso que tem vídeo de entrada, `iteration-log.md` com 2 ou mais iterações e taxas com e sem o plugin (RF-24, RF-25, CA-12, D6, D20)
      Prova: `bash .pipelines/video-production/tools/check-skill-evidence.sh effects` → exit 0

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

D6 do `PLAN.md`. Os casos com `fake_log_*` rodam com o FFmpeg falso só para registrar o log (D17).

## Emendas

- 2026-12-23 — origem D43 (pedido do André, antes da fase 07) — *Método* e *Revisão*: `without_skill` só na iteração 1; uma rodada de revisão `high`, a segunda só com achado grave; uma ou duas fases por sessão; confirmação com 1 execução por caso depois das correções. *Escopo* e *Pronto quando* sem mudança.
