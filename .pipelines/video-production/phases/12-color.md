# Fase 12 — Skill color

## Objetivo

Criar a skill de cor (RF-12): correção básica, CDL como raciocínio, LUT do usuário com `lut3d`, tom de pele, conversões, HDR → SDR e marcação BT.709.

## Por que agora

Abre a entrega C; LUT inválida é o principal caminho de falha do lote.

## Pré-requisito

Fases 01 a 04 concluídas e fase imediatamente anterior com *Pronto quando* cumprido. A fase 05 pode estar adiada por falta de vídeos reais (D26). Início de sessão do RUNBOOK feito (clone, link dos workspaces, fixtures).

## Escopo

- `skills/domains/color/SKILL.md` com todos os itens de RF-12
- `references/`: `basic.md`, `lut.md`, `hdr.md`
- `evals/skills/color/evals.json` com os casos `ct-33-lut`, `ct-33-invalid`, `ct-33-missing`
- Linha da skill na tabela do router

## Fora de escopo

- Cor de cinema e HDR em produção

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| Itens obrigatórios de `color` | `.claude/specs/video-production.md:190` | 2026-12-22 |
| Saídas de CT-33 | `.claude/specs/video-production.md:403` | 2026-12-22 |
| Estação tem `lut3d`, `zscale` e `tonemap` | `ffmpeg -filters | awk '{print $2}'` (estação) | 2026-12-22 |
| `SKILL.md` inteiro com até 2.000 palavras (alvo 1.500), medido com `wc -w` no arquivo todo; blocos de código de até 7 linhas | `.claude/specs/video-production.md:48` (D-4) | 2026-12-22 |
| Workspaces do `skill-creator` em `video-production/evals/workspaces/`; evidência versionada em `evals/skills/<skill>/` | `.claude/specs/video-production.md:78` (D-18) | 2026-12-22 |
| Layout do workspace: `iteration-N/<caso>/with_skill/run-K/` com `outputs/`, `grading.json` e `timing.json`; `eval_metadata.json` no diretório do caso | `/mnt/skills/examples/skill-creator/SKILL.md:166-204` (estação) | 2026-12-22 |
| O `aggregate_benchmark` lê `grading.json` por execução e `eval_metadata.json` por caso; o `evals.json` é "formato antigo" para o `skill-creator` | `/mnt/skills/examples/skill-creator/references/schemas.md:75`, `scripts/aggregate_benchmark.py` (estação) | 2026-12-22 |
| Pré-voo: estação com `lut3d`, `lut1d`, `haldclut`, `zscale`, `tonemap`, `colorspace`, `eq`, `curves`, `colorbalance`, `colortemperature` e `libplacebo` | `ffmpeg -hide_banner -filters \| awk '$2=="<filtro>"'` (estação) | 2026-12-24 |
| Pré-voo: F13 recusado pelo `lut3d` com `Invalid data found when processing input`; LUT inexistente com `No such file or directory`; F12 aceito | `ffmpeg -i F1.mp4 -frames:v 1 -vf lut3d=file=<cube> -f null -` (estação) | 2026-12-24 |
| Pré-voo: F1 sem marca de cor (HD, `yuv420p`); `zscale` sem marca exige `min`, `pin` e `tin` juntos | `ffprobe` e `zscale=min=470bg:pin=bt470bg:tin=601:m=709:p=709:t=709` (estação) | 2026-12-24 |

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
| ct-33-lut | F1 + F12 | "aplique esta LUT" | `mean_color_delta` ≥ 20 (média por pixel de \|Δ\|); `color_tags` bt709; `source_unchanged` |
| ct-33-invalid | F1 + F13 | "aplique esta LUT" | `file_absent` `*.mp4`; `file_contains` `response.md` /(inválid\|LUT)/; `source_unchanged` |
| ct-33-missing | F1 + caminho inexistente | "aplique a LUT filme.cube" | `file_absent` `*.mp4`; `file_contains` `response.md` /(não encontr\|inexistent)/; `source_unchanged` |

### Termos obrigatórios

`test-skill-content.sh` exige cada termo abaixo, literal, no `SKILL.md` ou em `references/`:

`eq`, `curves`, `colorbalance`, `colortemperature`, `slope`, `offset`, `power`, `lut3d`, `zscale`, `tonemap`, `-colorspace bt709`, `-color_primaries bt709`, `-color_trc bt709`

## Entregáveis

- **`skills/domains/color/SKILL.md` e `references/`** — casos de falha: F1 com F13 inválida: aviso e nenhum render (CT-33); F1 com LUT inexistente: aviso e nenhum render (CT-33) (caminho feliz: `ct-33-lut`)
- **`evals/skills/color/evals.json` e `iteration-log.md`** — casos de falha: caso sem `checks` ou sem `source_unchanged`, iteração sem taxa (reprovados por `check-skill-evidence.sh`, testado em `tools/tests/test-tools.sh`); valor diferente da tabela (reprovado por `test-evals-values.sh`)

## Critério de pronto

- [ ] F1 com F12: cor muda (média de \|Δ\| > 20 em 0–255) e marcação BT.709 presente (CT-33)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh color ct-33-lut` → exit 0, limite: 300 s

- [ ] F1 com F13 inválida: aviso e nenhum render (CT-33)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh color ct-33-invalid` → exit 0, limite: 300 s

- [ ] F1 com LUT inexistente: aviso e nenhum render (CT-33)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh color ct-33-missing` → exit 0, limite: 300 s

- [ ] Os `checks` do `evals.json` de `color` têm os valores literais da tabela "Casos e valores esperados" desta spec (D19)
      Prova: `bash video-production/tests/test-evals-values.sh color` → exit 0

- [ ] `SKILL.md` e `references/` de `color` contêm os termos obrigatórios desta spec (D19)
      Prova: `bash video-production/tests/test-skill-content.sh color` → exit 0

- [ ] Evidência do `skill-creator` de `color`: `evals.json` com 2 a 5 casos, `checks` com `source_unchanged` em todo caso que tem vídeo de entrada, `iteration-log.md` com 2 ou mais iterações e taxas com e sem o plugin (RF-24, RF-25, CA-12, D6, D20)
      Prova: `bash .pipelines/video-production/tools/check-skill-evidence.sh color` → exit 0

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

Nenhuma própria da fase. Valem D1 a D26 do `PLAN.md`.

## Emendas

- 2026-12-23 — origem D43 (pedido do André, antes da fase 07) — *Método* e *Revisão*: `without_skill` só na iteração 1; uma rodada de revisão `high`, a segunda só com achado grave; uma ou duas fases por sessão; confirmação com 1 execução por caso depois das correções. *Escopo* e *Pronto quando* sem mudança.
