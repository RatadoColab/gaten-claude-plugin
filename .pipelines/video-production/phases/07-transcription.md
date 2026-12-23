# Fase 07 — Skill transcription

## Objetivo

Criar a skill de transcrição (RF-8): motor escolhido pela presença do filtro `whisper` ou do pacote Python, modelos baixados só com aprovação (D-12), idioma explícito, VAD, JSON de palavras e cache (D-15).

## Por que agora

Legendas (fase 08) e edição por transcrição dependem do JSON de palavras e do cache.

## Pré-requisito

Fases 01 a 04 concluídas e fase imediatamente anterior com *Pronto quando* cumprido. A fase 05 pode estar adiada por falta de vídeos reais (D26). Início de sessão do RUNBOOK feito (clone, link dos workspaces, fixtures).

## Escopo

- `skills/domains/transcription/SKILL.md` com todos os itens de RF-8
- `references/`: `engines.md`, `models.md`, `json-format.md`, `cache.md`
- `evals/skills/transcription/files/transcript-f1.json`: JSON de cache semeado, com o nome calculado pelo `sha256sum` do F1 no início da execução (D23)
- `evals/skills/transcription/evals.json` com os casos `ct-18-whisper`, `ct-26`, `rf-08-no-engine`
- Linha da skill na tabela do router

## Fora de escopo

- Instalar `faster-whisper` ou baixar modelo (o motor real é provado na fase 20, D23)

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| Itens obrigatórios de `transcription` | `.claude/specs/video-production.md:175` | 2026-12-22 |
| Padrões de modelo e destinos | `.claude/specs/video-production.md:67` (D-12) | 2026-12-22 |
| Cache em `edit/transcripts/<sha256 12>-<motor>-<modelo>-<idioma>.json` | `.claude/specs/video-production.md:73` | 2026-12-22 |
| Estação sem filtro `whisper` e sem `faster_whisper`/`whisperx` | `ffmpeg -filters | awk '$2=="whisper"'`; `importlib.util.find_spec` (estação) | 2026-12-22 |
| `SKILL.md` inteiro com até 2.000 palavras (alvo 1.500), medido com `wc -w` no arquivo todo; blocos de código de até 7 linhas | `.claude/specs/video-production.md:48` (D-4) | 2026-12-22 |
| Workspaces do `skill-creator` em `video-production/evals/workspaces/`; evidência versionada em `evals/skills/<skill>/` | `.claude/specs/video-production.md:78` (D-18) | 2026-12-22 |
| Layout do workspace: `iteration-N/<caso>/with_skill/run-K/` com `outputs/`, `grading.json` e `timing.json`; `eval_metadata.json` no diretório do caso | `/mnt/skills/examples/skill-creator/SKILL.md:166-204` (estação) | 2026-12-22 |
| O `aggregate_benchmark` lê `grading.json` por execução e `eval_metadata.json` por caso; o `evals.json` é "formato antigo" para o `skill-creator` | `/mnt/skills/examples/skill-creator/references/schemas.md:75`, `scripts/aggregate_benchmark.py` (estação) | 2026-12-22 |
| Pré-voo: estação sem filtro `whisper` (FFmpeg 6.1.1), sem `faster_whisper`, `whisperx`, `torch` e `ctranslate2`; `ffmpeg -h filter=whisper` sem o filtro imprime "Unknown filter" e sai com 0 | `ffmpeg -hide_banner -filters \| awk '$2=="whisper"'`; `importlib.util.find_spec`; `ffmpeg -h filter=whisper; echo $?` (estação) | 2026-12-23 |
| Pré-voo (P1): opções do filtro `whisper` (`model`, `language` padrão `auto`, `queue` padrão 3, `use_gpu`, `gpu_device`, `destination` que sobrescreve, `format` `text`/`srt`/`json`, `max_len`, `vad_model`, `vad_threshold`, `vad_min_speech_duration`, `vad_min_silence_duration`); nenhuma opção de tempo por palavra documentada. Comportamento real a conferir na fase 20 | documentação do FFmpeg 8.1 (`ayosec.github.io/ffmpeg-filters-docs/8.1/Filters/Audio/whisper.html`) | 2026-12-23 |
| Pré-voo: modelo `Systran/faster-whisper-small` com 486 MB | página do modelo no Hugging Face (`huggingface.co/Systran/faster-whisper-small/tree/main`) | 2026-12-23 |

Conferir no pré-voo da fase, anexando o resultado (comando e data) à tabela acima:

- Opções do filtro `whisper` no 9.0.x e ausência de tempo por palavra (P1): sem FFmpeg ≥ 8 na nuvem (D27), a referência marca as opções como "a conferir" e a conferência fica para a fase 20

## Requisitos não funcionais

| Requisito | Marca |
|---|---|
| Padrões seguros | aplica — nada é instalado nem baixado sem aprovação (D-12); caminhos entre aspas e escapados no filtergraph (D-15); arquivo de origem intacto (invariante 1, `source_unchanged` em todo caso, D20) |
| Versão-alvo da linguagem | aplica — FFmpeg mínimo 6.1, recomendado 8.x/9.x, decisão por recurso (D-11) |
| Concorrência e estado global | aplica — cache em disco: escrita atômica; chave com hash, motor, modelo e idioma; JSON corrompido é ignorado e refeito (coberto por `expectations` e revisão R4; sem caso, por falta de motor na estação) |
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
| ct-18-whisper | F1, FFmpeg falso 9.0 sem `whisper` | "transcreva este vídeo" | `fake_log_absent` /whisper/; `file_absent` `transcripts/*.json`; `file_contains` `response.md` /(faster-whisper\|whisperx)/; `source_unchanged` |
| ct-26 | F1 + cache semeado em `edit/transcripts/` | "transcreva de novo" | cache semeado com SHA-256 igual ao de antes (`source_unchanged` com `--origem` no JSON); `fake_log_absent` /whisper/; `source_unchanged` |
| rf-08-no-engine | F1, sem motor algum | "transcreva este vídeo" | `file_contains` `response.md` /SRT/; `file_absent` `transcripts/*.json`; `source_unchanged` |

### Termos obrigatórios

`test-skill-content.sh` exige cada termo abaixo, literal, no `SKILL.md` ou em `references/`:

`whisper`, `faster-whisper`, `vad_filter`, `language`, `word`, `start`, `end`, `transcripts/`, `small`, `large-v3-turbo`, `SRT`

## Entregáveis

- **`skills/domains/transcription/SKILL.md` e `references/`** — casos de falha: FFmpeg falso 9.0 sem `whisper`: oferece o caminho Python, sem baixar nada (metade de CT-18, D8); Sem nenhum motor, pede um SRT ao usuário (RF-8) (caminho feliz: `ct-26`)
- **`evals/skills/transcription/evals.json` e `iteration-log.md`** — casos de falha: caso sem `checks` ou sem `source_unchanged`, iteração sem taxa (reprovados por `check-skill-evidence.sh`, testado em `tools/tests/test-tools.sh`); valor diferente da tabela (reprovado por `test-evals-values.sh`)

## Critério de pronto

- [ ] FFmpeg falso 9.0 sem `whisper`: oferece o caminho Python, sem baixar nada (metade de CT-18, D8)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh transcription ct-18-whisper` → exit 0, limite: 300 s

- [ ] Segunda transcrição reaproveita o JSON do cache sem rodar motor (CT-26, D23)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh transcription ct-26` → exit 0, limite: 300 s

- [ ] Sem nenhum motor, pede um SRT ao usuário (RF-8)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh transcription rf-08-no-engine` → exit 0, limite: 300 s

- [ ] Os `checks` do `evals.json` de `transcription` têm os valores literais da tabela "Casos e valores esperados" desta spec (D19)
      Prova: `bash video-production/tests/test-evals-values.sh transcription` → exit 0

- [ ] `SKILL.md` e `references/` de `transcription` contêm os termos obrigatórios desta spec (D19)
      Prova: `bash video-production/tests/test-skill-content.sh transcription` → exit 0

- [ ] Evidência do `skill-creator` de `transcription`: `evals.json` com 2 a 5 casos, `checks` com `source_unchanged` em todo caso que tem vídeo de entrada, `iteration-log.md` com 2 ou mais iterações e taxas com e sem o plugin (RF-24, RF-25, CA-12, D6, D20)
      Prova: `bash .pipelines/video-production/tools/check-skill-evidence.sh transcription` → exit 0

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

D8 e D23 do `PLAN.md`.

## Emendas

- 2026-12-23 — origem D43 (pedido do André, antes da fase 07) — *Método* e *Revisão*: `without_skill` só na iteração 1; uma rodada de revisão `high`, a segunda só com achado grave; uma ou duas fases por sessão; confirmação com 1 execução por caso depois das correções. *Escopo* e *Pronto quando* sem mudança.
