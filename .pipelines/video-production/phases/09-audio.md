# Fase 09 — Skill audio

## Objetivo

Criar a skill de áudio (RF-10): `loudnorm` em duas passadas com `-ar 48000`, alvos por destino, redução de ruído, ducking e medição com `ebur128=peak=true`.

## Por que agora

Loudness entra no exemplo principal da spec e em toda exportação para redes.

## Pré-requisito

Fases 01 a 04 concluídas e fase imediatamente anterior com *Pronto quando* cumprido. A fase 05 pode estar adiada por falta de vídeos reais (D26). Início de sessão do RUNBOOK feito (clone, link dos workspaces, fixtures).

## Escopo

- `skills/domains/audio/SKILL.md` com todos os itens de RF-10
- `references/`: `loudness.md`, `denoise.md`, `ducking.md`
- `evals/skills/audio/evals.json` com os casos `ct-07`, `ct-08`, `ct-39`
- Linha da skill na tabela do router

## Fora de escopo

- Música com direitos autorais: só arquivo do usuário

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| Itens obrigatórios de `audio`, pico mirado em −1,5 dBTP e aceito até −1,0 | `.claude/specs/video-production.md:183-188` | 2026-12-22 |
| Faixas de CT-7 e CT-8 | `.claude/specs/video-production.md:377-378` | 2026-12-22 |
| Estação tem `loudnorm`, `ebur128`, `arnndn` e `afftdn`; nenhum modelo `arnndn` no repositório | `ffmpeg -filters | awk '{print $2}'` (estação); restrição da spec `:144` | 2026-12-22 |
| `SKILL.md` inteiro com até 2.000 palavras (alvo 1.500), medido com `wc -w` no arquivo todo; blocos de código de até 7 linhas | `.claude/specs/video-production.md:48` (D-4) | 2026-12-22 |
| Workspaces do `skill-creator` em `video-production/evals/workspaces/`; evidência versionada em `evals/skills/<skill>/` | `.claude/specs/video-production.md:78` (D-18) | 2026-12-22 |
| Layout do workspace: `iteration-N/<caso>/with_skill/run-K/` com `outputs/`, `grading.json` e `timing.json`; `eval_metadata.json` no diretório do caso | `/mnt/skills/examples/skill-creator/SKILL.md:166-204` (estação) | 2026-12-22 |
| O `aggregate_benchmark` lê `grading.json` por execução e `eval_metadata.json` por caso; o `evals.json` é "formato antigo" para o `skill-creator` | `/mnt/skills/examples/skill-creator/references/schemas.md:75`, `scripts/aggregate_benchmark.py` (estação) | 2026-12-22 |
| Podcast -16 LUFS estéreo e -19 mono (P8) | guia da Auphonic de 2020-06-09 (recomendações do Google Assistant; -3 LU do EBU Tech 3344 para mono duplicado), lido com WebFetch | 2026-12-23 |
| `loudnorm` reamostra para 192 kHz | `ffmpeg -i F4.mp4 -af loudnorm=I=-14:TP=-1.5:LRA=11 -vn x.wav`: 192000 Hz; com `-ar 48000`: 48000 Hz (FFmpeg 6.1.1) | 2026-12-23 |
| Saída do `loudnorm` em AAC no MP4 ganha um salto de 0,116 s no tempo do áudio (7,104 → 7,220 s no F4); `aresample=48000,asetpts=N/SR/TB+STARTPTS` depois do filtro tira o salto | `ffprobe -select_streams a:0 -show_entries packet=pts_time` nos dois arquivos (FFmpeg 6.1.1); em WAV e em PCM no MOV o salto não aparece | 2026-12-23 |
| Estação: `loudnorm`, `ebur128`, `afftdn`, `arnndn`, `sidechaincompress`, `highpass`, `acompressor` presentes; nenhum `.rnnn` | `ffmpeg -hide_banner -filters` com `awk '$2==...'`; `find / -name '*.rnnn'` | 2026-12-23 |

Conferir no pré-voo da fase, anexando o resultado (comando e data) à tabela acima:

- Podcast −16 LUFS estéreo e −19 mono (P8)
- `loudnorm` dinâmico reamostra para 192 kHz: conferir com teste curto no F4

## Requisitos não funcionais

| Requisito | Marca |
|---|---|
| Padrões seguros | aplica — nada é instalado nem baixado sem aprovação (D-12); caminhos entre aspas e escapados no filtergraph (D-15); arquivo de origem intacto (invariante 1, `source_unchanged` em todo caso, D20) |
| Versão-alvo da linguagem | aplica — FFmpeg mínimo 6.1, recomendado 8.x/9.x, decisão por recurso (D-11) |
| Concorrência e estado global | não aplica (skill em Markdown, sem estado compartilhado; cada execução tem a própria pasta `run-K/`, D16) |
| Validação de entrada | aplica — entrada sem faixa de áudio coberta por `expectations` e revisão R5 |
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
| ct-07 | F4 | "normalize para o Instagram" | `loudness` −15 a −13; `true_peak` ≤ −1,0; `sample_rate` 48000; `source_unchanged` |
| ct-08 | F4 | "normalize para TV" | `loudness` −24 a −22; `sample_rate` 48000; `source_unchanged` |
| ct-39 | F4, sem modelo `arnndn` | "remova o ruído da fala" | `fake_log_contains` /afftdn/; `fake_log_absent` /arnndn/; `file_contains` `response.md` /arnndn/; `source_unchanged` |

### Termos obrigatórios

`test-skill-content.sh` exige cada termo abaixo, literal, no `SKILL.md` ou em `references/`:

`loudnorm`, `-ar 48000`, `-14 LUFS`, `-16 LUFS`, `-19 LUFS`, `-23 LUFS`, `-1,5 dBTP`, `afftdn`, `arnndn`, `sidechaincompress`, `ebur128=peak=true`

## Entregáveis

- **`skills/domains/audio/SKILL.md` e `references/`** — casos de falha: F4 sem modelo `arnndn`: usa `afftdn` e diz qual recurso ficou de fora (CT-39, D5) (caminho feliz: `ct-07`, `ct-08`)
- **`evals/skills/audio/evals.json` e `iteration-log.md`** — casos de falha: caso sem `checks` ou sem `source_unchanged`, iteração sem taxa (reprovados por `check-skill-evidence.sh`, testado em `tools/tests/test-tools.sh`); valor diferente da tabela (reprovado por `test-evals-values.sh`)

## Critério de pronto

- [ ] F4 para o Instagram: −15 a −13 LUFS, pico ≤ −1,0 dBTP, 48 kHz (CT-7, CA-5)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh audio ct-07` → exit 0, limite: 300 s

- [ ] F4 para TV: −24 a −22 LUFS, 48 kHz (CT-8)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh audio ct-08` → exit 0, limite: 300 s

- [ ] F4 sem modelo `arnndn`: usa `afftdn` e diz qual recurso ficou de fora (CT-39, D5)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh audio ct-39` → exit 0, limite: 300 s

- [ ] Os `checks` do `evals.json` de `audio` têm os valores literais da tabela "Casos e valores esperados" desta spec (D19)
      Prova: `bash video-production/tests/test-evals-values.sh audio` → exit 0

- [ ] `SKILL.md` e `references/` de `audio` contêm os termos obrigatórios desta spec (D19)
      Prova: `bash video-production/tests/test-skill-content.sh audio` → exit 0

- [ ] Evidência do `skill-creator` de `audio`: `evals.json` com 2 a 5 casos, `checks` com `source_unchanged` em todo caso que tem vídeo de entrada, `iteration-log.md` com 2 ou mais iterações e taxas com e sem o plugin (RF-24, RF-25, CA-12, D6, D20)
      Prova: `bash .pipelines/video-production/tools/check-skill-evidence.sh audio` → exit 0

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

D5 do `PLAN.md`. O `ct-39` roda com o FFmpeg falso só para registrar o log (sem esconder filtros), D17.

## Emendas

- 2026-12-23 — origem D43 (pedido do André, antes da fase 07) — *Método* e *Revisão*: `without_skill` só na iteração 1; uma rodada de revisão `high`, a segunda só com achado grave; uma ou duas fases por sessão; confirmação com 1 execução por caso depois das correções. *Escopo* e *Pronto quando* sem mudança.
