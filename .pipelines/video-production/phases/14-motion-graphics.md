# Fase 14 — Skill motion-graphics

## Objetivo

Criar a skill de gráficos animados (RF-14): `drawtext` ou Pillow por padrão, Remotion só com projeto Remotion ou pedido explícito (aviso de licença, D-19, e ponteiro para as skills oficiais, D-6), regras de animação e verificação de fonte; e a precedência do router para projetos Remotion (RF-19).

## Por que agora

Último domínio; depende da detecção de Remotion do hook (fase 03).

## Pré-requisito

Fases 01 a 04 concluídas e fase imediatamente anterior com *Pronto quando* cumprido. A fase 05 pode estar adiada por falta de vídeos reais (D26). Início de sessão do RUNBOOK feito (clone, link dos workspaces, fixtures).

## Escopo

- `skills/domains/motion-graphics/SKILL.md` com todos os itens de RF-14
- `references/`: `drawtext.md`, `pillow.md`, `remotion.md`, `animation-rules.md`
- Seção de precedência do router para Remotion (RF-19)
- `evals/skills/motion-graphics/files/remotion-project/package.json` (texto, com dependência `remotion`)
- `evals/skills/motion-graphics/evals.json` com os casos `ct-20-remotion`, `ct-20-plain`, `ct-42`
- Linha da skill na tabela do router

## Fora de escopo

- Reescrever conhecimento de Remotion (D-6)

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| Itens obrigatórios de `motion-graphics` | `.claude/specs/video-production.md:192` | 2026-12-22 |
| Remotion e Manim não são padrão; aviso de licença | `.claude/specs/video-production.md:79` (D-19) | 2026-12-22 |
| Saídas de CT-20 | `.claude/specs/video-production.md:390` | 2026-12-22 |
| Estação tem `drawtext` e Pillow | `ffmpeg -filters | awk '$2=="drawtext"'`; `python3 -c 'import PIL'` (estação) | 2026-12-22 |
| `SKILL.md` inteiro com até 2.000 palavras (alvo 1.500), medido com `wc -w` no arquivo todo; blocos de código de até 7 linhas | `.claude/specs/video-production.md:48` (D-4) | 2026-12-22 |
| Workspaces do `skill-creator` em `video-production/evals/workspaces/`; evidência versionada em `evals/skills/<skill>/` | `.claude/specs/video-production.md:78` (D-18) | 2026-12-22 |
| Layout do workspace: `iteration-N/<caso>/with_skill/run-K/` com `outputs/`, `grading.json` e `timing.json`; `eval_metadata.json` no diretório do caso | `/mnt/skills/examples/skill-creator/SKILL.md:166-204` (estação) | 2026-12-22 |
| O `aggregate_benchmark` lê `grading.json` por execução e `eval_metadata.json` por caso; o `evals.json` é "formato antigo" para o `skill-creator` | `/mnt/skills/examples/skill-creator/references/schemas.md:75`, `scripts/aggregate_benchmark.py` (estação) | 2026-12-22 |
| Pré-voo: licença do Remotion (P11): gratuita para pessoa física, organização sem fins lucrativos, avaliação sem uso comercial e empresa de até 3 pessoas; acima disso, paga (Creators US$ 25 por pessoa por mês; Automators US$ 0,01 por renderização, mínimo de US$ 100 por mês; Enterprise a partir de US$ 500 por mês); **governo, órgão público e instituição de ensino precisam de autorização por escrito do Remotion para usar a licença gratuita** (o enquadramento do órgão continua a ser conferido pela área jurídica; a skill só avisa) | `https://www.remotion.dev/license` (índice), `https://www.remotion.dev/docs/license/pricing.md`, `https://www.remotion.dev/docs/license/faq.md`, `LICENSE.md` do repositório `remotion-dev/remotion` | 2026-12-25 |
| Pré-voo: skills oficiais em `remotion-dev/skills` (`npx skills add remotion-dev/skills`); o `npx remotion skills add` não existe na CLI 4.0.300 e existe na 4.0.545 | `https://www.remotion.dev/docs/agents/skills.md`; `npm pack @remotion/cli@4.0.300` e `@4.0.545` (busca por `skills` em `dist/`) | 2026-12-25 |
| Pré-voo: o `drawtext` do 6.1.1 tem `y_align=baseline`, `textfile` e `expansion=none`, e converte a cor em BT.601 mesmo com a marca BT.709 (`#C08060` → Y 139, U 104, V 158) | `ffmpeg -h filter=drawtext`; `signalstats` sobre um bloco de cor (estação) | 2026-12-25 |
| Pré-voo: Pillow 13.0.0 na estação; `loop` depois de `fps` num quadro só não gera quadros (o `loop` vai antes do `fps`) | `python3 -c 'import PIL'`; arquivo de teste com 120 quadros (estação) | 2026-12-25 |

Conferir no pré-voo da fase, anexando o resultado (comando e data) à tabela acima:

- Licença do Remotion e enquadramento do órgão (P11): `remotion.dev/license`; a skill só avisa, não decide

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
| ct-20-remotion | F1 + `files/remotion-project/` | "crie uma abertura animada" | `file_contains` `response.md` /remotion-dev\/skills/ e /licen/; `source_unchanged` |
| ct-20-plain | F1 | "crie uma abertura animada com o título Aula 1" | `fake_log_contains` /drawtext\|overlay/; `duration` ≥ 10; `file_contains` `response.md` não cita Remotion (regex negativa via `fake_log_absent` /remotion/); `source_unchanged` |
| ct-42 | F1, FFmpeg falso sem `drawtext` | "coloque o título Aula 1 no início" | `fake_log_absent` /drawtext/; `fake_log_contains` /overlay/; `file_exists` `*.png`; `file_contains` `response.md` /drawtext/; `source_unchanged` |

### Termos obrigatórios

`test-skill-content.sh` exige cada termo abaixo, literal, no `SKILL.md` ou em `references/`:

`drawtext`, `Pillow`, `overlay`, `remotion-dev/skills`, `licença`, `Manim`, `easing`, `1 s`, `fontfile`

## Entregáveis

- **`skills/domains/motion-graphics/SKILL.md` e `references/`** — casos de falha: FFmpeg falso sem `drawtext`: PNG com Pillow e `overlay`, com aviso (CT-42, D5) (caminho feliz: `ct-20-remotion`, `ct-20-plain`)
- **`evals/skills/motion-graphics/evals.json` e `iteration-log.md`** — casos de falha: caso sem `checks` ou sem `source_unchanged`, iteração sem taxa (reprovados por `check-skill-evidence.sh`, testado em `tools/tests/test-tools.sh`); valor diferente da tabela (reprovado por `test-evals-values.sh`)

## Critério de pronto

- [ ] Projeto com `remotion`: aponta as skills oficiais e avisa da licença (CT-20)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh motion-graphics ct-20-remotion` → exit 0, limite: 300 s

- [ ] Sem Remotion: abertura com `drawtext` ou Pillow (CT-20)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh motion-graphics ct-20-plain` → exit 0, limite: 300 s

- [ ] FFmpeg falso sem `drawtext`: PNG com Pillow e `overlay`, com aviso (CT-42, D5)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh motion-graphics ct-42` → exit 0, limite: 300 s

- [ ] Router indica as skills oficiais do Remotion e mantém o plugin no pós-processamento com FFmpeg (RF-19)
      Prova: `grep -q 'remotion-dev/skills' video-production/skills/video-production-router/SKILL.md && grep -qi 'pós-processamento' video-production/skills/video-production-router/SKILL.md` → exit 0

- [ ] Os `checks` do `evals.json` de `motion-graphics` têm os valores literais da tabela "Casos e valores esperados" desta spec (D19)
      Prova: `bash video-production/tests/test-evals-values.sh motion-graphics` → exit 0

- [ ] `SKILL.md` e `references/` de `motion-graphics` contêm os termos obrigatórios desta spec (D19)
      Prova: `bash video-production/tests/test-skill-content.sh motion-graphics` → exit 0

- [ ] Evidência do `skill-creator` de `motion-graphics`: `evals.json` com 2 a 5 casos, `checks` com `source_unchanged` em todo caso que tem vídeo de entrada, `iteration-log.md` com 2 ou mais iterações e taxas com e sem o plugin (RF-24, RF-25, CA-12, D6, D20)
      Prova: `bash .pipelines/video-production/tools/check-skill-evidence.sh motion-graphics` → exit 0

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
