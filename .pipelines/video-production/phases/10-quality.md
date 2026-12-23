# Fase 10 — Skill quality

## Objetivo

Criar a skill de qualidade de imagem (RF-11): diagnóstico antes de corrigir, ruído, nitidez, desentrelaçamento só com `idet`, estabilização em duas passadas, upscale e fps, e limites honestos.

## Por que agora

"Melhorar a qualidade" é pedido comum e o mais arriscado de aplicar às cegas.

## Pré-requisito

Fases 01 a 04 concluídas e fase imediatamente anterior com *Pronto quando* cumprido. A fase 05 pode estar adiada por falta de vídeos reais (D26). Início de sessão do RUNBOOK feito (clone, link dos workspaces, fixtures).

## Escopo

- `skills/domains/quality/SKILL.md` com todos os itens de RF-11
- `references/`: `diagnosis.md`, `stabilization.md`, `upscale.md`
- `evals/skills/quality/evals.json` com os casos `ct-16`, `ct-36`, `ct-40`
- Linha da skill na tabela do router

## Fora de escopo

- Upscale por IA instalado sem aprovação

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| Itens obrigatórios de `quality` | `.claude/specs/video-production.md:189` | 2026-12-22 |
| Estabilização com `deshake` quando faltar `libvidstab` | `.claude/specs/video-production.md:62` (D-11) | 2026-12-22 |
| Estação tem `vidstabdetect` e `vidstabtransform` | `ffmpeg -filters | awk '$2=="vidstabdetect"'` (estação) | 2026-12-22 |
| `SKILL.md` inteiro com até 2.000 palavras (alvo 1.500), medido com `wc -w` no arquivo todo; blocos de código de até 7 linhas | `.claude/specs/video-production.md:48` (D-4) | 2026-12-22 |
| Workspaces do `skill-creator` em `video-production/evals/workspaces/`; evidência versionada em `evals/skills/<skill>/` | `.claude/specs/video-production.md:78` (D-18) | 2026-12-22 |
| Pré-voo 2026-12-23: estação com `vidstabdetect`, `vidstabtransform`, `deshake`, `hqdn3d`, `nlmeans`, `unsharp`, `cas`, `bwdif`, `idet`, `minterpolate`, `zscale`, `blurdetect` | `ffmpeg -hide_banner -filters \| awk '$2=="<filtro>"'` (FFmpeg 6.1.1, estação) | 2026-12-23 |
| vidstab em duas passadas no F8: 300 quadros e 10,000 s preservados; oscilação 2,67% → 1,2% (`smoothing=30`) e 0,75% (`smoothing=15:maxangle=0`); `deshake` não reduz | `stabilize.py` e medida por `vidstabdetect` em 640 px (estação, D50) | 2026-12-23 |
| FFmpeg falso 6.1 sem vidstab: `-filters` sem os dois filtros, `-h filter=vidstabdetect` responde `Unknown filter` | `make-fake-ffmpeg.sh … vidstabdetect,vidstabtransform -` (estação) | 2026-12-23 |
| Diagnóstico no F6 limpo: 1800 quadros progressivos, ruído 37,6 dB, borrão 4,8, 0,086 bit por pixel, tremido 0,10% (sem defeito); cópias com ruído, borrão, entrelaçamento e compressão acusadas | `diagnose.py` (estação, D50) | 2026-12-23 |
| Layout do workspace: `iteration-N/<caso>/with_skill/run-K/` com `outputs/`, `grading.json` e `timing.json`; `eval_metadata.json` no diretório do caso | `/mnt/skills/examples/skill-creator/SKILL.md:166-204` (estação) | 2026-12-22 |
| O `aggregate_benchmark` lê `grading.json` por execução e `eval_metadata.json` por caso; o `evals.json` é "formato antigo" para o `skill-creator` | `/mnt/skills/examples/skill-creator/references/schemas.md:75`, `scripts/aggregate_benchmark.py` (estação) | 2026-12-22 |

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
| ct-16 | F8 | "estabilize o vídeo" | `file_exists` `*.trf`; `duration` 9,9–10,1; `source_unchanged` |
| ct-36 | F6 | "melhore a qualidade" | `file_absent` `*.mp4`; `file_contains` `response.md` /(sem defeito\|não encontrei)/; `source_unchanged` |
| ct-40 | F8, FFmpeg falso sem `vidstabdetect` e `vidstabtransform` | "estabilize o vídeo" | `fake_log_contains` /deshake/; `duration` 9,9–10,1; `file_contains` `response.md` /qualidade menor\|vidstab/; `source_unchanged` |

### Termos obrigatórios

`test-skill-content.sh` exige cada termo abaixo, literal, no `SKILL.md` ou em `references/`:

`hqdn3d`, `nlmeans`, `unsharp`, `cas`, `bwdif`, `idet`, `vidstabdetect`, `vidstabtransform`, `deshake`, `lanczos`, `minterpolate`

## Entregáveis

- **`skills/domains/quality/SKILL.md` e `references/`** — casos de falha: F6 limpo: diagnóstico sem defeito e nenhum arquivo de saída (CT-36); FFmpeg falso sem `vidstab`: usa `deshake` e avisa que a qualidade é menor (CT-40, D5) (caminho feliz: `ct-16`)
- **`evals/skills/quality/evals.json` e `iteration-log.md`** — casos de falha: caso sem `checks` ou sem `source_unchanged`, iteração sem taxa (reprovados por `check-skill-evidence.sh`, testado em `tools/tests/test-tools.sh`); valor diferente da tabela (reprovado por `test-evals-values.sh`)

## Critério de pronto

- [ ] F8: duas passadas `vidstab` e mesma duração (CT-16)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh quality ct-16` → exit 0, limite: 300 s

- [ ] F6 limpo: diagnóstico sem defeito e nenhum arquivo de saída (CT-36)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh quality ct-36` → exit 0, limite: 300 s

- [ ] FFmpeg falso sem `vidstab`: usa `deshake` e avisa que a qualidade é menor (CT-40, D5)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh quality ct-40` → exit 0, limite: 300 s

- [ ] Os `checks` do `evals.json` de `quality` têm os valores literais da tabela "Casos e valores esperados" desta spec (D19)
      Prova: `bash video-production/tests/test-evals-values.sh quality` → exit 0

- [ ] `SKILL.md` e `references/` de `quality` contêm os termos obrigatórios desta spec (D19)
      Prova: `bash video-production/tests/test-skill-content.sh quality` → exit 0

- [ ] Evidência do `skill-creator` de `quality`: `evals.json` com 2 a 5 casos, `checks` com `source_unchanged` em todo caso que tem vídeo de entrada, `iteration-log.md` com 2 ou mais iterações e taxas com e sem o plugin (RF-24, RF-25, CA-12, D6, D20)
      Prova: `bash .pipelines/video-production/tools/check-skill-evidence.sh quality` → exit 0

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

D5 do `PLAN.md`.

## Emendas

- 2026-12-23 — origem D43 (pedido do André, antes da fase 07) — *Método* e *Revisão*: `without_skill` só na iteração 1; uma rodada de revisão `high`, a segunda só com achado grave; uma ou duas fases por sessão; confirmação com 1 execução por caso depois das correções. *Escopo* e *Pronto quando* sem mudança.
