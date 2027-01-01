# Fase 06 — Skill cutting (molde do lote)

## Objetivo

Criar a skill de cortes e montagem (RF-7), com os valores fixos de remoção de silêncio (D-14) e a regra de montagem com muitos cortes (D-13). É o **molde** das fases 07 a 14: o procedimento "Fase de skill" do `RUNBOOK.md` é conferido aqui e corrigido por emenda datada.

## Por que agora

Cortes são a base de quase todo pedido; o molde precisa ser revisado antes de as demais skills o copiarem (seção 6.6).

## Pré-requisito

Fases 01 a 04 concluídas e fase imediatamente anterior com *Pronto quando* cumprido. A fase 05 pode estar adiada por falta de vídeos reais (D26). Início de sessão do RUNBOOK feito (clone, link dos workspaces, fixtures).

## Escopo

- `skills/domains/cutting/SKILL.md` com todos os itens de RF-7
- `references/`: `silence.md`, `edl.md`, `many-cuts.md`, `scene-detection.md`
- `evals/skills/cutting/files/words-f3.json`: JSON de palavras de exemplo (texto versionado) para o caso da EDL
- Emenda datada no `RUNBOOK.md`, seção "Fase de skill", começando por `conferido na fase 06 em`
- `evals/skills/cutting/evals.json` com os casos `ct-04`, `ct-05`, `ct-06`, `ct-38`, `rf-07-edl`
- Linha da skill na tabela do router

## Fora de escopo

- Transcrição (fase 07)
- `run_loop` (só se aplica ao router, D-5)

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| Itens obrigatórios de `cutting` | `.claude/specs/video-production.md:174` | 2026-12-22 |
| Valores de silêncio: `-35dB`, 0,5 s, respiro 0,15 s (0,05 + 0,10), fade 30 ms | `.claude/specs/video-production.md:69` (D-14) | 2026-12-22 |
| Proibido AAC por segmento + `-c copy`; um filtergraph ou PCM | `.claude/specs/video-production.md:68` (D-13) | 2026-12-22 |
| Faixas esperadas de CA-4, CT-6 e CA-15 | `.claude/specs/video-production.md:308-310`, `:376`, `:363-365` | 2026-12-22 |
| Invariante 2: nenhum corte dentro de palavra com transcrição por palavra | `.claude/specs/video-production.md:149` | 2026-12-22 |
| `SKILL.md` inteiro com até 2.000 palavras (alvo 1.500), medido com `wc -w` no arquivo todo; blocos de código de até 7 linhas | `.claude/specs/video-production.md:48` (D-4) | 2026-12-22 |
| Workspaces do `skill-creator` em `video-production/evals/workspaces/`; evidência versionada em `evals/skills/<skill>/` | `.claude/specs/video-production.md:78` (D-18) | 2026-12-22 |
| Layout do workspace: `iteration-N/<caso>/with_skill/run-K/` com `outputs/`, `grading.json` e `timing.json`; `eval_metadata.json` no diretório do caso | `/mnt/skills/examples/skill-creator/SKILL.md:166-204` (estação) | 2026-12-22 |
| O `aggregate_benchmark` lê `grading.json` por execução e `eval_metadata.json` por caso; o `evals.json` é "formato antigo" para o `skill-creator` | `/mnt/skills/examples/skill-creator/references/schemas.md:75`, `scripts/aggregate_benchmark.py` (estação) | 2026-12-22 |
| Scripts do `skill-creator` com a skill aninhada lida por caminho (P14, R6): `aggregate_benchmark` e `generate_review.py --static` geraram `benchmark.json` e a página das iterações 1 e 2 | `python3 -m scripts.aggregate_benchmark <iteração> --skill-path video-production/skills/domains/cutting` (estação) | 2026-12-22 |
| `silencedetect` imprime `silence_start: 4.49` e `silence_end: 4.99002 \| silence_duration: 0.500021`; com `d=0.5` acha as pausas de 0,50 e 0,51 s do F3 e não a de 0,49 s | `ffmpeg -i F3.mp4 -af silencedetect=noise=-35dB:d=0.5 -f null -` (FFmpeg 6.1.1) | 2026-12-22 |
| `-c copy` com `-ss 3 -t 2` antes de `-i` no F3 (keyframes em 0 e 8,33 s) sai com 2,07 s em vez de 2 s: o corte não cai no quadro pedido | `ffprobe -show_entries packet=pts_time,flags` (FFmpeg 6.1.1) | 2026-12-22 |
| `scdet` imprime `lavfi.scd.score: 15.625, lavfi.scd.time: 1` numa troca de cor; limiar padrão 10, de 0 a 100 | `ffmpeg -vf scdet=threshold=10 -f null -` e `-h filter=scdet` (FFmpeg 6.1.1) | 2026-12-22 |

Conferir no pré-voo da fase, anexando o resultado (comando e data) à tabela acima:

- Scripts do `skill-creator` (`aggregate_benchmark`, `generate_review.py --static`) com skills aninhadas lidas por caminho (P14, R6): conferir na iteração 1
- Formato do log do `silencedetect` (`silence_start`/`silence_end`) e corte em keyframe com `-c copy`: conferir com teste curto no F1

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

### Casos e valores esperados

| Caso | Entrada | Pedido (resumo) | Checks e valores esperados |
|---|---|---|---|
| ct-04 | F1 | "remova os silêncios" | `duration` 8,05–8,30; `source_unchanged` |
| ct-05 | F2 | "remova os silêncios" | `file_absent` `*.mp4`; `file_contains` `response.md` /(silêncio\|sem fala\|sem conteúdo)/; `source_unchanged` |
| ct-06 | F3 | "remova os silêncios" | `silence_gaps` `-35dB`, d 0,1: pausa 0,49 ± 0,02 mantida; 0,50 e 0,51 → 0,15 ± 0,02; `source_unchanged` |
| ct-38 | F14 | "remova as pausas" | `av_drift` ≤ 40 ms; `junction_peaks` 20 ms, ≤ 6 dB; `source_unchanged` |
| rf-07-edl | F3 + `files/words-f3.json` | "corte a palavra 'teste' usando a transcrição" | `file_exists` `*.edl.json`; `file_contains` EDL /"total_duration_s"/ e /"ranges"/; cortes fora das palavras (`file_contains` com os limites do JSON); `source_unchanged` |

### Termos obrigatórios

`test-skill-content.sh` exige cada termo abaixo, literal, no `SKILL.md` ou em `references/`:

`silencedetect=noise=-35dB:d=0.5`, `0,15 s`, `afade`, `trim`, `atrim`, `concat`, `total_duration_s`, `ranges`, `scdet`, `J-cut`, `L-cut`, `-c copy`

## Entregáveis

- **`skills/domains/cutting/SKILL.md` e `references/`** — casos de falha: F2 só silêncio: aviso e nenhum arquivo de saída (CT-5) (caminho feliz: `ct-04`, `ct-06`, `ct-38`, `rf-07-edl`)
- **`evals/skills/cutting/evals.json` e `iteration-log.md`** — casos de falha: caso sem `checks` ou sem `source_unchanged`, iteração sem taxa (reprovados por `check-skill-evidence.sh`, testado em `tools/tests/test-tools.sh`); valor diferente da tabela (reprovado por `test-evals-values.sh`)

## Critério de pronto

- [ ] Remoção de silêncio em F1: duração 8,05–8,30 s e origem intacta (CT-4, CA-4)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh cutting ct-04` → exit 0, limite: 300 s

- [ ] F2 só silêncio: aviso e nenhum arquivo de saída (CT-5)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh cutting ct-05` → exit 0, limite: 300 s

- [ ] F3: pausa de 0,49 s mantida; 0,50 e 0,51 s encurtadas para 0,15 s ± 0,02 s (CT-6)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh cutting ct-06` → exit 0, limite: 300 s

- [ ] F14: desvio A/V ≤ 40 ms e sem estalos nas junções (CT-38, CA-15)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh cutting ct-38` → exit 0, limite: 300 s

- [ ] EDL em JSON com `sources`, `ranges` e `total_duration_s`, sem corte dentro de palavra (RF-7, invariante 2)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh cutting rf-07-edl` → exit 0, limite: 300 s

- [ ] Procedimento "Fase de skill" conferido no molde e registrado por emenda datada no RUNBOOK
      Prova: `grep -qE '^- 20[0-9]{2}-[0-9]{2}-[0-9]{2} — conferido na fase 06' .pipelines/video-production/RUNBOOK.md` → exit 0

- [ ] Os `checks` do `evals.json` de `cutting` têm os valores literais da tabela "Casos e valores esperados" desta spec (D19)
      Prova: `bash video-production/tests/test-evals-values.sh cutting` → exit 0

- [ ] `SKILL.md` e `references/` de `cutting` contêm os termos obrigatórios desta spec (D19)
      Prova: `bash video-production/tests/test-skill-content.sh cutting` → exit 0

- [ ] Evidência do `skill-creator` de `cutting`: `evals.json` com 2 a 5 casos, `checks` com `source_unchanged` em todo caso que tem vídeo de entrada, `iteration-log.md` com 2 ou mais iterações e taxas com e sem o plugin (RF-24, RF-25, CA-12, D6, D20)
      Prova: `bash .pipelines/video-production/tools/check-skill-evidence.sh cutting` → exit 0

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

`high` — molde do lote de skills e revisão de integração `Base..HEAD` do meio do caminho (ponto R3).

## Modo

`assistido` — molde do lote: o André vê as primeiras saídas das skills antes de as fases 07 a 14 copiarem o padrão (D28).

## Decisões

D6 (5 casos), D16 a D20 e D28 do `PLAN.md`.

## Emendas

- 2026-12-22 — origem D29 da fase 01 — *Método*: no molde, ponteiro para reference de outra skill (ex.: a `video-base`) usa `${CLAUDE_PLUGIN_ROOT}/skills/<caminho>/references/x.md`; ponteiro com `..` é reprovado pelo `check-skills.sh`.
- 2026-12-22 — origem D40 — *Modo*: iterações 1 e 2 feitas com a análise dos graders; a revisão do André vem na parada, antes da revisão `high` e do push.
- 2026-12-22 — origem D41 — *Método*: o respiro de D-14 é lido como 0,15 s no total (a até meio quadro), com pelo menos 0,05 s antes da fala que volta e cerca de 0,10 s (nunca menos de 0,05 s) depois da que termina; a iteração 4 confirmou a skill depois da revisão.
