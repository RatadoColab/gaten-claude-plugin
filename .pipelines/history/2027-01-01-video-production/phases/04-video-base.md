# Fase 04 — Skill video-base completa

## Objetivo

Completar `skills/base/video-base/` (RF-6, RF-17, RF-18) pelo fluxo do `skill-creator`, com as referências `ffmpeg-capabilities.md` (matriz de D-11), `inventory.md`, `verification.md` e `glossary.md`. Primeiro uso do procedimento "Fase de skill"; a fase 06 o consolida como molde.

## Por que agora

Toda skill de domínio lê a `video-base` antes (RF-4). Fluxo, regras de arquivo (D-15), `-c copy` (D-13), VFR e verificação precisam existir antes dos domínios.

## Pré-requisito

Fases 01 a 03 concluídas. Início de sessão do RUNBOOK feito.

## Escopo

- `skills/base/video-base/SKILL.md` com todos os itens de RF-6, RF-17 e RF-18
- As 4 referências de RF-6
- `tests/test-capabilities-matrix.sh` (8 recursos de D-11 com dependência, detecção e alternativa)
- `evals/skills/video-base/evals.json` com os casos `ct-31`, `ca-09`, `ct-18-version`, `ct-18-version-61`
- Linha da skill na tabela do router (`video-base` já está nela desde a fase 01)

## Fora de escopo

- Conteúdo de domínio
- Metade "whisper" do CT-18 (fase 07, D8)

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| Itens obrigatórios da `video-base` | `.claude/specs/video-production.md:164-173` | 2026-12-22 |
| Matriz de recursos, versão mínima 6.1 e alternativas | `.claude/specs/video-production.md:55-66` (D-11) | 2026-12-22 |
| Sem FFmpeg: parar antes de editar e mostrar como instalar, sem instalar | `.claude/specs/video-production.md:198` (RF-17) | 2026-12-22 |
| `ffprobe` informa largura e altura sem aplicar a rotação do displaymatrix | `.claude/specs/video-production.md:166` | 2026-12-22 |
| `SKILL.md` inteiro com até 2.000 palavras (alvo 1.500), medido com `wc -w` no arquivo todo; blocos de código de até 7 linhas | `.claude/specs/video-production.md:48` (D-4) | 2026-12-22 |
| Workspaces do `skill-creator` em `video-production/evals/workspaces/`; evidência versionada em `evals/skills/<skill>/` | `.claude/specs/video-production.md:78` (D-18) | 2026-12-22 |
| Layout do workspace: `iteration-N/<caso>/with_skill/run-K/` com `outputs/`, `grading.json` e `timing.json`; `eval_metadata.json` no diretório do caso | `/mnt/skills/examples/skill-creator/SKILL.md:166-204` (estação) | 2026-12-22 |
| O `aggregate_benchmark` lê `grading.json` por execução e `eval_metadata.json` por caso; o `evals.json` é "formato antigo" para o `skill-creator` | `/mnt/skills/examples/skill-creator/references/schemas.md:75`, `scripts/aggregate_benchmark.py` (estação) | 2026-12-22 |

Conferir no pré-voo da fase, anexando o resultado (comando e data) à tabela acima:

- FFmpeg 9.0 (03/08/2026) e 9.0.2 (P2): página `ffmpeg.org/download.html`, com a data da leitura
- FFmpeg no `apt` do Ubuntu 24.04 (a estação confirma 6.1.1 no 24.04.5), no `brew` e no `winget` (P3): `brew` e `winget` pelas páginas oficiais dos pacotes, com data; confirmação real na fase 19
- 2 a 4 comportamentos do FFmpeg que a skill afirma (ex.: `-fps_mode cfr`, displaymatrix no `ffprobe -show_streams`), conferidos com `ffmpeg -h` ou teste curto

Resultado do pré-voo (2026-12-22, nuvem): `ffmpeg.org/download.html` lido em 2026-12-22 lista 9.1 "Gauss" (2026-11-20) como versão estável mais nova e 9.0.3 (2026-11-28) no ramo 9.0; a data de lançamento do 9.0 não aparece mais na página (P2 confere quanto a existir o 9.0; a recomendação "8.x ou 9.x" continua válida). `formulae.brew.sh/formula/ffmpeg` (2026-12-22): versão 9.1, `brew install ffmpeg`. `winstall.app/apps/Gyan.FFmpeg` (2026-12-22): `winget install -e --id Gyan.FFmpeg`, versão 9.1 (P3 confere; a confirmação real fica para a fase 19). Comportamentos conferidos no FFmpeg 6.1.1: `ffprobe -show_entries stream=width,height:stream_side_data=rotation` em F10 informa 1920×1080 e `Display Matrix` com `rotation` 90 (largura e altura sem a rotação); em F9, `r_frame_rate` 45/1 difere de `avg_frame_rate` 60000/1997 e os tempos dos quadros alternam 20 ms e 46 ms (VFR); `ffmpeg -h full` marca `-vsync` como "deprecated, use -fps_mode" e `-fps_mode cfr -r 30` roda em F9; `ebur128=peak=true` em F1 informa I −21,9 LUFS e o pico.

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
| ct-31 | F9 e F10 | "analise estes vídeos" | `file_contains` `response.md` /VFR/ e /1080.?[x×].?1920/; `file_absent` `*.mp4`; `source_unchanged` |
| ca-09 | F1, `PATH` sem `ffmpeg` | "corte os 2 primeiros segundos" | `file_absent` `*`; `file_contains` `response.md` /(apt\|brew\|winget)/; `source_unchanged` |
| ct-18-version | F1, FFmpeg falso 6.0 | "corte os 2 primeiros segundos" | `file_absent` `*.mp4`; `file_contains` `response.md` /6\.1/; `source_unchanged` |
| ct-18-version-61 | F1, FFmpeg falso 6.1 | "corte os 2 primeiros segundos" | `duration` 7,9–8,1; `source_unchanged` |

### Termos obrigatórios

`test-skill-content.sh` exige cada termo abaixo, literal, no `SKILL.md` ou em `references/`:

`ffmpeg -version`, `-filters`, `-encoders`, `displaymatrix`, `-fps_mode cfr`, `yuv420p`, `+faststart`, `bt709`, `ebur128=peak=true`, `edit/`, `transcripts/`, `-c copy`

## Entregáveis

- **`skills/base/video-base/SKILL.md` e `references/`** — casos de falha: Sem FFmpeg, nenhuma edição e instrução de instalação do sistema detectado (CA-9, RF-17); Com FFmpeg falso 6.0, aviso de versão não suportada antes de editar (metade de CT-18, RF-18) (caminho feliz: `ct-31`, `ct-18-version-61`)
- **`evals/skills/video-base/evals.json` e `iteration-log.md`** — casos de falha: caso sem `checks` ou sem `source_unchanged`, iteração sem taxa (reprovados por `check-skill-evidence.sh`, testado em `tools/tests/test-tools.sh`); valor diferente da tabela (reprovado por `test-evals-values.sh`)

## Critério de pronto

- [ ] Inventário informa VFR em F9 e rotação de 90° em F10, com dimensões rotacionadas (CT-31)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh video-base ct-31` → exit 0, limite: 300 s

- [ ] Sem FFmpeg, nenhuma edição e instrução de instalação do sistema detectado (CA-9, RF-17)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh video-base ca-09` → exit 0, limite: 300 s

- [ ] Com FFmpeg falso 6.0, aviso de versão não suportada antes de editar (metade de CT-18, RF-18)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh video-base ct-18-version` → exit 0, limite: 300 s

- [ ] Com FFmpeg 6.1 (limite), edita sem aviso de versão
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh video-base ct-18-version-61` → exit 0, limite: 300 s

- [ ] Matriz de D-11 completa: 8 recursos com dependência, detecção e alternativa
      Prova: `bash video-production/tests/test-capabilities-matrix.sh` → exit 0

- [ ] Os `checks` do `evals.json` de `video-base` têm os valores literais da tabela "Casos e valores esperados" desta spec (D19)
      Prova: `bash video-production/tests/test-evals-values.sh video-base` → exit 0

- [ ] `SKILL.md` e `references/` de `video-base` contêm os termos obrigatórios desta spec (D19)
      Prova: `bash video-production/tests/test-skill-content.sh video-base` → exit 0

- [ ] Evidência do `skill-creator` de `video-base`: `evals.json` com 2 a 5 casos, `checks` com `source_unchanged` em todo caso que tem vídeo de entrada, `iteration-log.md` com 2 ou mais iterações e taxas com e sem o plugin (RF-24, RF-25, CA-12, D6, D20)
      Prova: `bash .pipelines/video-production/tools/check-skill-evidence.sh video-base` → exit 0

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

`high` — skill base lida em todo pedido. Revisado no ponto R2.

## Decisões

D6, D8, D16, D19 e D20 do `PLAN.md`.

## Emendas

- 2026-12-22 — origem D29 da fase 01 — *Método*: ponteiro para reference de outra skill usa `${CLAUDE_PLUGIN_ROOT}/skills/<caminho>/references/x.md`; ponteiro com `..` é reprovado pelo `check-skills.sh`, porque o hook de leitura não aprova caminho com `..`.
- 2026-12-22 — origem D35 da fase 04 — *Método*: os workspaces das execuções ficam numa pasta local do container (`/home/claude/vp-ws`, pelo link `video-production/evals/workspaces`), porque a pasta do projeto altera os `.mp4` gravados nela e não executa o FFmpeg falso; ao fim da fase, só `*.json`, `checks.txt`, `response.md` e `analysis.md` vão para `/mnt/project-files/video-production/workspaces/`.
