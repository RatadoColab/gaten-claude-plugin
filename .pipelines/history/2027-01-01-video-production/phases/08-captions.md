# Fase 08 — Skill captions

## Objetivo

Criar a skill de legendas (RF-9): formatos e faixas por container, regimes tradicional e dinâmico, escapes, margens 9:16, ordem de queima (invariante 3) e verificação de fonte.

## Por que agora

Legenda é pedida em quase todo vídeo para redes; depende da transcrição (fase 07).

## Pré-requisito

Fases 01 a 04 concluídas e fase imediatamente anterior com *Pronto quando* cumprido. A fase 05 pode estar adiada por falta de vídeos reais (D26). Início de sessão do RUNBOOK feito (clone, link dos workspaces, fixtures).

## Escopo

- `skills/domains/captions/SKILL.md` com todos os itens de RF-9
- `references/`: `formats.md`, `traditional.md`, `dynamic-ass.md`, `escaping.md`, `safe-margins.md`
- `evals/skills/captions/files/`: `limits.json` (frases de 42 e 43 caracteres e evento de 34 caracteres em 2,0 e 1,9 s), `sample-words.json` (JSON de exemplo para CA-6 sem F11), `special.txt` (texto com caracteres especiais)
- `evals/skills/captions/evals.json` com os casos `ct-09-11`, `ct-10`, `ct-41`, `ca-06`, `rf-09-dynamic`
- Linha da skill na tabela do router

## Fora de escopo

- Títulos e lower thirds (fase 14)

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| Itens obrigatórios de `captions` | `.claude/specs/video-production.md:176-182` | 2026-12-22 |
| Limites de CT-9, CT-10 e CT-11 | `.claude/specs/video-production.md:379-381` | 2026-12-22 |
| Legenda queimada depois de todo redimensionamento, cor, efeitos e overlays | `.claude/specs/video-production.md:150` | 2026-12-22 |
| `SKILL.md` inteiro com até 2.000 palavras (alvo 1.500), medido com `wc -w` no arquivo todo; blocos de código de até 7 linhas | `.claude/specs/video-production.md:48` (D-4) | 2026-12-22 |
| Workspaces do `skill-creator` em `video-production/evals/workspaces/`; evidência versionada em `evals/skills/<skill>/` | `.claude/specs/video-production.md:78` (D-18) | 2026-12-22 |
| Layout do workspace: `iteration-N/<caso>/with_skill/run-K/` com `outputs/`, `grading.json` e `timing.json`; `eval_metadata.json` no diretório do caso | `/mnt/skills/examples/skill-creator/SKILL.md:166-204` (estação) | 2026-12-22 |
| O `aggregate_benchmark` lê `grading.json` por execução e `eval_metadata.json` por caso; o `evals.json` é "formato antigo" para o `skill-creator` | `/mnt/skills/examples/skill-creator/references/schemas.md:75`, `scripts/aggregate_benchmark.py` (estação) | 2026-12-22 |
| Regras pt-BR da Netflix (P5): 42 caracteres por linha, no máximo 2 linhas, 17 CPS adulto e 13 infantil | guia pt-BR da Netflix (partnerhelp.netflixstudios.com, artigo 215600497, seções I.2, I.11 e I.14; registro de mudanças até 2025-07-07), lido com WebFetch | 2026-12-23 |
| Duração de 5/6 s (0,83) a 7 s por evento (P5) | requisitos gerais da Netflix (artigo 215758617); o intervalo de 2 quadros saiu do guia em 2020-07-24 e fica como valor da spec | 2026-12-23 |
| Margens seguras 9:16 (P7), como recomendação: superior cerca de 15%, inferior 25% a 35%, laterais 10% a 15% | guia de áreas seguras de Reels, TikTok e Shorts (reap.video, publicado em 2026-09-07), lido com WebFetch | 2026-12-23 |
| `webvtt` e `srt` recusados no MP4; `mov_text` no MP4, `webvtt` no WebM, `srt` e `ass` no MKV (P9) | mux de teste no FFmpeg 6.1.1 (`-c:s` em cada container, `ffprobe` da faixa); o MP4 responde "codec not currently supported in container" | 2026-12-23 |
| libass escapa `{` e `}` com `\{` e `\}`; `\\` aparece como duas barras; barra seguida de U+2060 não vira comando | quadros renderizados com `subtitles` no FFmpeg 6.1.1 (libass 0.17, `libass.so.9.2.1`) | 2026-12-23 |
| `drawtext` com `text=`: dois níveis de escape (opção `\ ' :`; filtergraph `\ ' , ; [ ]`), `%` com `\%` sem `expansion=none` | quadro igual ao de `textfile=` com `expansion=none` (comparação dos bytes do quadro) | 2026-12-23 |
| Troca silenciosa de fonte aparece na linha `fontselect` do log da libass | `subtitles` com uma família inexistente: `fontselect: (Fonte Inexistente, 400, 0) -> .../Inter-Regular.otf` | 2026-12-23 |

Conferir no pré-voo da fase, anexando o resultado (comando e data) à tabela acima:

- Regras pt-BR da Netflix (P5)
- Margens seguras 9:16 (P7), registradas como recomendação com data
- `webvtt` não aceito no MP4; `mov_text`, `webvtt`, `srt`/`ass` por container (P9): `ffmpeg -h muxer=mp4` e teste de mux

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
| ct-09-11 | F1 + `files/limits.json` | "gere a legenda SRT" | `srt_rules` (42, 2, 17, 0,83–7, 2 quadros, fps 30); `file_contains` SRT com o texto das frases; `source_unchanged` |
| ct-10 | F1 + `files/special.txt` | "gere ASS, VTT e um título com este texto" | `file_contains` ASS /\\\{/; VTT /&amp;/ e /&lt;/; `file_exists` `*.mp4`; `source_unchanged` |
| ct-41 | F1 + `files/sample-words.json`, FFmpeg falso sem `subtitles` e `ass` | "queime a legenda no vídeo" | `scodec` `mov_text`; `fake_log_absent` /subtitles\|ass=/; `file_contains` `response.md` /libass\|queimad/; `source_unchanged` |
| ca-06 | F11 (ou `files/sample-words.json` se F11 for pulado) | "gere a legenda" | `srt_rules` (42, 2, 17, 0,83–7); `source_unchanged` |
| rf-09-dynamic | F7 + `files/sample-words.json` | "coloque legenda animada estilo Reels" | `ass_dynamic` (≤ 3 palavras, ≥ 0,25 s, `\k` ou `\t`); `source_unchanged` |

### Termos obrigatórios

`test-skill-content.sh` exige cada termo abaixo, literal, no `SKILL.md` ou em `references/`:

`mov_text`, `webvtt`, `42`, `17`, `0,83`, `\k`, `\t`, `\N`, `&amp;`, `fontsdir`, `subtitles`, `ass`

## Entregáveis

- **`skills/domains/captions/SKILL.md` e `references/`** — casos de falha: FFmpeg falso sem `subtitles`/`ass`: faixa `mov_text` embutida e aviso de recurso ausente (CT-41, D5) (caminho feliz: `ct-09-11`, `ct-10`, `ca-06`, `rf-09-dynamic`)
- **`evals/skills/captions/evals.json` e `iteration-log.md`** — casos de falha: caso sem `checks` ou sem `source_unchanged`, iteração sem taxa (reprovados por `check-skill-evidence.sh`, testado em `tools/tests/test-tools.sh`); valor diferente da tabela (reprovado por `test-evals-values.sh`)

## Critério de pronto

- [ ] Frases de 42 e 43 caracteres e evento de 34 caracteres em 2,0 e 1,9 s: SRT passa em `srt_rules` (CT-9, CT-11)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh captions ct-09-11` → exit 0, limite: 300 s

- [ ] Texto com `{ } \ & < > ' : %` e acentos: ASS, VTT e `drawtext` escapados e renderizados sem erro (CT-10)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh captions ct-10` → exit 0, limite: 300 s

- [ ] FFmpeg falso sem `subtitles`/`ass`: faixa `mov_text` embutida e aviso de recurso ausente (CT-41, D5)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh captions ct-41` → exit 0, limite: 300 s

- [ ] Legenda tradicional dentro de 42 caracteres, 2 linhas, 17 CPS e 0,83–7 s (CA-6)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh captions ca-06` → exit 0, limite: 300 s

- [ ] Regime dinâmico: 1 a 3 palavras por evento, ≥ 0,25 s, com tags de animação (RF-9)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh captions rf-09-dynamic` → exit 0, limite: 300 s

- [ ] Os `checks` do `evals.json` de `captions` têm os valores literais da tabela "Casos e valores esperados" desta spec (D19)
      Prova: `bash video-production/tests/test-evals-values.sh captions` → exit 0

- [ ] `SKILL.md` e `references/` de `captions` contêm os termos obrigatórios desta spec (D19)
      Prova: `bash video-production/tests/test-skill-content.sh captions` → exit 0

- [ ] Evidência do `skill-creator` de `captions`: `evals.json` com 2 a 5 casos, `checks` com `source_unchanged` em todo caso que tem vídeo de entrada, `iteration-log.md` com 2 ou mais iterações e taxas com e sem o plugin (RF-24, RF-25, CA-12, D6, D20)
      Prova: `bash .pipelines/video-production/tools/check-skill-evidence.sh captions` → exit 0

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

D5, D6 e D19 do `PLAN.md`. A invariante 3 é coberta pelas `expectations` e pela revisão R4 (P-002).

## Emendas

- 2026-12-23 — origem D43 (pedido do André, antes da fase 07) — *Método* e *Revisão*: `without_skill` só na iteração 1; uma rodada de revisão `high`, a segunda só com achado grave; uma ou duas fases por sessão; confirmação com 1 execução por caso depois das correções. *Escopo* e *Pronto quando* sem mudança.
