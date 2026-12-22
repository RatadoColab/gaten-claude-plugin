# Fase 02 — Base de provas: fixtures, check-evals e FFmpeg falso

## Objetivo

Entregar tudo o que as fases de skill usam para provar resultado sem ver nem ouvir: `make-fixtures.sh` (F1–F15, RF-26), `check-evals.sh` (RF-30) com os tipos de RF-25 e os tipos extras de D18, um FFmpeg falso que simula versão e filtros ausentes de verdade (D17) e as ferramentas do pipeline `check-e2e.sh` e `check-skill-evidence.sh` (D4).

## Por que agora

Os CTs de ponta a ponta (fases 04 a 15) dependem dos fixtures e do `check-evals.sh`. Um check frouxo aprova trabalho errado em todas as fases seguintes.

## Pré-requisito

Fase 01 concluída. Na nuvem não se instala nada (D27): F11 fica "pulado: sem espeak-ng" e só é gerado na fase 20, no computador do André.

## Escopo

- `video-production/scripts/make-fixtures.sh`: F1–F15 em `video-production/evals/fixtures/` com as tolerâncias e sementes da seção "Fixtures"; idempotente; escrita em arquivo temporário e renomeação
- `video-production/scripts/check-evals.sh <evals.json> <id> <pasta-saída> [--origem <arquivo>]` com o esquema da seção "Esquema dos checks"; contagens de texto em `python3` (caracteres, não bytes)
- `video-production/tests/fakes/make-fake-ffmpeg.sh <dir> <versão> <filtros-ocultos> <encoders-ocultos>`: `ffmpeg`/`ffprobe` falsos que reportam a versão pedida, escondem os itens em `-filters`, `-encoders` e `-h filter=X` em qualquer ordem de argumentos, **saem 1 com `No such filter: 'X'`** (ou `Unknown encoder 'X'`) quando os argumentos usam um item oculto, gravam cada chamada em `$FAKE_FFMPEG_LOG` e repassam o resto ao FFmpeg real
- `.pipelines/video-production/tools/check-e2e.sh <skill> <id> | --all [--iteration <nome>]`: roda `check-evals.sh` em cada `run-K/` da iteração de maior número (ou a pedida), grava `run-K/checks.txt` e, se as mídias já foram apagadas (D12), lê o `checks.txt`; sai 0 com 2 ou mais aprovadas em 3, 1 caso contrário ou com caso pulado, 2 com iteração ausente
- `.pipelines/video-production/tools/check-skill-evidence.sh <skill>`: 2 a 5 casos, todo caso com `checks`, todo caso com vídeo de entrada com `source_unchanged`, `iteration-log.md` com 2 ou mais iterações e as duas taxas
- Testes: `tests/test-fixtures.sh`, `tests/test-check-evals.sh`, `tests/test-fake-ffmpeg.sh` e `.pipelines/video-production/tools/tests/test-tools.sh`

## Fora de escopo

- Qualquer skill
- Instalar `espeak-ng` sem aprovação

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| Fixtures exigidos: F1–F15 com as propriedades de RF-26 | `.claude/specs/video-production.md:213-226` | 2026-12-22 |
| Interface e códigos de saída do `check-evals.sh`: 0 tudo passou, 1 alguma falha, 2 uso inválido ou dependência ausente; linha `PASS|FAIL <tipo> <detalhe>` | `.claude/specs/video-production.md:230` | 2026-12-22 |
| Tipos mínimos de `checks` | `.claude/specs/video-production.md:212` | 2026-12-22 |
| Caso de ponta a ponta passa com `check-evals.sh` 0 em 2 de 3 execuções | `.claude/specs/video-production.md:273` | 2026-12-22 |
| Regras da legenda tradicional: 42 caracteres, 2 linhas, 17 CPS, 0,83–7 s, 2 quadros; CPS conta espaços e pontuação, sem a quebra | `.claude/specs/video-production.md:178` | 2026-12-22 |
| CT-6 mede as pausas na saída com `silencedetect=noise=-35dB:d=0.1`; CA-15 mede pico nas junções com `astats` em janelas de 20 ms | `.claude/specs/video-production.md:376`, `:365` | 2026-12-22 |
| `espeak-ng` ausente na estação; Pillow presente | `which espeak-ng`; `python3 -c 'import PIL'` (estação) | 2026-12-22 |
| Em locale C, `wc -m` e `${#v}` contam bytes: uma linha acentuada de 42 caracteres passaria de 42 | teste com `LANG` vazio (estação) | 2026-12-22 |

Conferir no pré-voo da fase, anexando o resultado (comando e data) à tabela acima:

- `espeak-ng` gera fala pt-BR inteligível para o Whisper (P15): conferido na fase 20, no computador do André (D27)

Resultado do pré-voo (2026-12-22, nuvem): `which espeak-ng` sem resultado (F11 pulado); `python3 -c 'import PIL'` → 13.0.0; `ffmpeg -hide_banner -filters | awk '$2=="silencedetect"||$2=="astats"||$2=="ebur128"||$2=="anoisesrc"||$2=="aevalsrc"'` lista os cinco; `ffmpeg -display_rotation:v:0 90 -i x.mp4 -c copy y.mp4` grava o displaymatrix de 90° (F10).

## Requisitos não funcionais

| Requisito | Marca |
|---|---|
| Padrões seguros | aplica — nada é escrito fora de `evals/fixtures/` e de diretórios temporários; FFmpeg falso só no `PATH` dos testes e das execuções que o pedem |
| Versão-alvo da linguagem | aplica — bash 3.2 nos scripts; `python3` só para contagem de texto e JSON |
| Concorrência e estado global | aplica — escrita atômica dos fixtures (temporário + `mv`); duas execuções seguidas não corrompem nada; `checks.txt` por execução |
| Validação de entrada | aplica — `check-evals.sh` sem argumentos, `id` inexistente, pasta vazia, tipo desconhecido, campo faltando (sai 2) |
| Idioma | aplica — mensagens em português |
| Compatibilidade | aplica — nada em `fullstack-development/` muda (CA-13); invariantes da spec sem exceção (D13) |

## Método

- Cada tipo de check tem um teste que aprova e um que reprova, com arquivo gerado na hora e valor esperado literal desta spec (não recalculado com as constantes do script).
- Limites de `srt_rules`: 42 × 43 caracteres (inclusive linha com acentos), 17,0 × 17,9 CPS (34 caracteres em 2,0 e 1,9 s), 0,83 s e 7 s.
- `check-e2e.sh` testado com execuções simuladas: 3, 2 e 1 aprovadas; caso pulado; iteração ausente; iteração 10 escolhida antes da 9 (ordem numérica).

### Fixtures

F1 10,00 ± 0,05 s, 1920×1080, 30/1, silêncio de 4,0 a 6,0 s (± 0,02); F2 10 s de silêncio; F3 pausas de 0,49, 0,50 e 0,51 s (± 0,005); F4 −30 ± 1 LUFS, ruído rosa com `seed=1`; F5 1279×719; F6 60 s, 1920×1080; F7 1080×1920; F8 `testsrc2` + `crop` com deslocamento de `seed=1`; F9 VFR (desvio-padrão do intervalo entre quadros > 10% da média); F10 1920×1080 com displaymatrix de 90° (exibido 1080×1920); F11 pulado sem `espeak-ng`; F12 `.cube` 17³ com 4.913 linhas de dados; F13 `.cube` inválido; F14 25 trechos com pausas de 0,8 s; F15 cópia de F1 chamada `aula d'água: teste.mp4`.

### Esquema dos checks

Cada item de `checks` é um objeto com `type` e os campos abaixo. `file` é relativo à pasta de saída (`run-K/inputs/edit/`, D16); sem `file`, vale o vídeo mais novo da pasta. Durações em segundos, tolerâncias explícitas.

| `type` | Campos | Exemplo |
|---|---|---|
| `duration` | `min`, `max`, `stream` (`format`, `v`, `a`) | `{"type":"duration","min":8.05,"max":8.30}` |
| `loudness` | `min`, `max` (LUFS integrado, `ebur128=peak=true`) | `{"type":"loudness","min":-15,"max":-13}` |
| `true_peak` | `max` (dBTP) | `{"type":"true_peak","max":-1.0}` |
| `pix_fmt`, `vcodec`, `acodec`, `scodec`, `color_tags` | `value` | `{"type":"vcodec","value":"h264"}` |
| `sample_rate` | `value` (Hz) | `{"type":"sample_rate","value":48000}` |
| `faststart`, `even_dims`, `source_unchanged` | — (`source_unchanged` compara com `run-K/inputs.sha256`) | `{"type":"faststart"}` |
| `dims` | `any`: lista de `[w,h]` aceitos | `{"type":"dims","any":[[1278,718],[1280,720]]}` |
| `aspect_delta` | `ref`: `[w,h]`, `max_pct` | `{"type":"aspect_delta","ref":[1279,719],"max_pct":0.5}` |
| `srt_rules` | `max_chars` 42, `max_lines` 2, `max_cps` 17, `min_dur` 0.83, `max_dur` 7, `min_gap_frames` 2, `fps`; conta caracteres (não bytes), espaços e pontuação, sem a quebra | `{"type":"srt_rules","file":"aula.srt","fps":30}` |
| `ass_dynamic` | `max_words` 3, `min_dur` 0.25, `tags_any` (`\\k`, `\\t`, `\\fscx`) | `{"type":"ass_dynamic","file":"aula.ass"}` |
| `silence_gaps` | `noise`, `d`, `expect`: lista de `{near, dur, tol}` | `{"type":"silence_gaps","noise":"-35dB","d":0.1,"expect":[{"near":3.0,"dur":0.49,"tol":0.02}]}` |
| `junction_peaks` | `window_ms` 20, `max_db` 6 (pico na junção acima do vizinho, `astats`) | `{"type":"junction_peaks","window_ms":20,"max_db":6}` |
| `av_drift` | `max_ms` | `{"type":"av_drift","max_ms":40}` |
| `mean_color_delta` | `min` (média por pixel de \|Δ\| em 0–255 contra a origem, quadro do meio) | `{"type":"mean_color_delta","min":20}` |
| `filesize_max` | `bytes` | `{"type":"filesize_max","bytes":10485760}` |
| `file_absent`, `file_exists` | `glob` | `{"type":"file_absent","glob":"*.mp4"}` |
| `file_contains` | `file` (pode ser `../../outputs/response.md`), `regex` (ERE) | `{"type":"file_contains","file":"../../outputs/response.md","regex":"afftdn"}` |
| `fake_log_contains`, `fake_log_absent` | `regex` sobre o log do FFmpeg falso (`run-K/fake-ffmpeg.log`) | `{"type":"fake_log_absent","regex":"vidstabdetect"}` |

## Entregáveis

- **`make-fixtures.sh`** — casos de falha: sem FFmpeg sai 2 (caso `no-ffmpeg`); FFmpeg que falha no meio não deixa arquivo com o nome final (caso `interrupted`); sem `espeak-ng` marca F11 "pulado" e sai 0
- **`check-evals.sh`** — casos de falha: check falso → `FAIL` e sai 1; uso inválido sai 2 (CT-30)
- **FFmpeg falso** — casos de falha: uso de filtro oculto sai 1 com `No such filter`; `-h filter=X` oculto falha
- **`check-e2e.sh` e `check-skill-evidence.sh`** — casos de falha: 1 em 3 sai 1; caso pulado sai 1; iteração ausente sai 2; 1 ou 6 casos reprova; caso sem `source_unchanged` reprova

## Critério de pronto

- [ ] Fixtures F1–F15 gerados com as tolerâncias da seção "Fixtures"
      Prova: `bash video-production/tests/test-fixtures.sh` → exit 0, limite: 600 s

- [ ] Sem `espeak-ng`, F11 fica "pulado: sem espeak-ng" e o script sai 0
      Prova: `bash video-production/tests/test-fixtures.sh no-espeak` → exit 0, limite: 300 s

- [ ] Sem FFmpeg o gerador sai 2, e falha no meio não deixa fixture truncado
      Prova: `bash video-production/tests/test-fixtures.sh failures` → exit 0, limite: 300 s

- [ ] `check-evals.sh` sai 2 sem argumentos, 1 com check falso e 0 com caso válido, em todos os tipos (CT-30)
      Prova: `bash video-production/tests/test-check-evals.sh` → exit 0, limite: 600 s

- [ ] `srt_rules` aprova 42 caracteres (também com acentos) e 17,0 CPS e reprova 43 numa linha e 17,9 CPS
      Prova: `bash video-production/tests/test-check-evals.sh srt_rules` → exit 0

- [ ] FFmpeg falso esconde e recusa os filtros e encoders pedidos e registra as chamadas
      Prova: `bash video-production/tests/test-fake-ffmpeg.sh` → exit 0

- [ ] Ferramentas do pipeline aplicam a regra de 2 em 3, recusam caso pulado e reprovam evidência incompleta
      Prova: `bash .pipelines/video-production/tools/tests/test-tools.sh` → exit 0

- [ ] Suíte estática e de hooks verde
      Prova: `bash video-production/tests/run.sh` → exit 0, limite: 600 s

- [ ] Nenhum arquivo de teste perdeu assertivas nem ganhou skips
      Prova: `bash fullstack-development/scripts/check-assertions.sh .pipelines/video-production` → exit 0

- [ ] Nenhum arquivo de mídia rastreado ou pendente no git (restrição da spec, D14)
      Prova: `test -z "$(git ls-files -co --exclude-standard | grep -iE '\.(mp4|mov|mkv|webm|m4v|avi|mts|mxf|wav|mp3|m4a)$')"` → exit 0

- [ ] `fullstack-development/` sem alteração desde o ponto em que a branch saiu da `develop` (CA-13, D15)
      Prova: `git diff --quiet "$(git merge-base origin/develop HEAD)" -- fullstack-development/` → exit 0

## Revisão

`high` — é o oráculo de todas as fases de skill. Revisado no ponto R1.

## Decisões

D4, D5, D6, D16, D17 e D18 do `PLAN.md`.

## Emendas

- 2026-12-22 — origem D31 da fase 02 — *Método*: `junction_peaks` mede o pico por janela de 20 ms depois de um passa-alta de 3 kHz, com piso de −40 dBFS, contra as janelas a 2 e 3 posições de distância, sem a primeira e a última (o pico da amostra de um tom não muda num corte seco). *Entregáveis*: o FFmpeg falso responde `-h filter=X` e `-h encoder=X` de item oculto como o FFmpeg 6.1 responde a um item que não tem (mensagem na saída padrão, código 0), recusa também `nome@id`, arquivos de script de filtro e o nome do codec cujo primeiro encoder está oculto, e aceita o caminho do log como 5º argumento.
