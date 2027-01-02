# video-production Plugin — Contexto Local

Plugin do Claude Code para editar vídeos com o FFmpeg da máquina do usuário, voltado a quem não é editor. Copia a arquitetura do `fullstack-development` (um router registrado, skills lidas por caminho), não o conteúdo. Uso e instalação: `README.md`. Spec: `.claude/specs/video-production.md`, na raiz do repositório; histórico das decisões (`D<n>`) e pendências (`P-NNN`): `.pipelines/history/2027-01-01-video-production/`.

## Estrutura

```
.claude-plugin/plugin.json   ← manifesto; única fonte da versão
commands/new-edit.md         ← /video-production:new-edit, edição guiada
hooks/                       ← SessionStart (linha de ambiente) e PreToolUse/Read (libera a leitura de skills)
skills/
  video-production-router/   ← única skill registrada: índice das outras 10
  base/video-base/           ← lida antes de qualquer outra: FFmpeg, inventário, fluxo, arquivos, verificação
  domains/                   ← 9 skills de domínio, cada uma com SKILL.md e references/
scripts/validate-router.sh   ← tabela do router contra os SKILL.md em disco
scripts/check-skills.sh      ← palavras, blocos de código e ponteiros dos SKILL.md
scripts/make-fixtures.sh     ← gera os vídeos sintéticos F1 a F17 em evals/fixtures/ (ignorado pelo git)
scripts/check-evals.sh       ← roda os checks de um caso de evals.json sobre a saída
tests/run.sh                 ← suíte estática e de hooks; tests/lib.sh tem os auxiliares
evals/router-*/              ← casos de disparo do router (9 positivos, 3 negativos)
evals/skills/<skill>/        ← evals.json e iteration-log.md de cada skill (evidência do skill-creator)
```

Skills de domínio: `cutting`, `transcription`, `captions`, `audio`, `quality`, `color`, `effects`, `motion-graphics`, `export`.

## Carregamento

1. **`SessionStart`** (`hooks/session-start.sh`): se a pasta tem vídeo (até 3 níveis) ou é um projeto Remotion, injeta uma linha `video-production: ...` com a versão do FFmpeg, os filtros e encoders de que as skills dependem, as ferramentas e os pacotes Python. Sem isso, em `/` e em `$HOME`, fica em silêncio. O texto é factual, não dá ordens.
2. **Router** (`skills/video-production-router/SKILL.md`): a `description` é o único texto do plugin em todo turno. Traz a tabela `skill | quando carregar | caminho`.
3. **`video-base`** e depois só as linhas da tabela que casam com o pedido, com `Read`. `references/*.md`, só quando a `SKILL.md` aponta.
4. **`PreToolUse/Read`** (`hooks/allow-skill-read.sh`): aprova só `.md` dentro de `skills/` deste plugin. Qualquer outra leitura segue o fluxo normal de permissão.

O comando `new-edit` tem `disable-model-invocation: true` e lê o router por caminho. `ffprobe`, `ffmpeg`, `python3`, `Write` e `Edit` ficam fora de `allowed-tools` e seguem o modo de permissão do usuário, de propósito (D-17): o `ffprobe` também grava arquivo e acessa a rede.

Os scripts Python moram dentro dos `references/*.md`; o Claude grava o que vai usar em `.video-production-tmp/` e roda de lá.

## Precedência

- `video-base` vale para todo pedido; a skill de domínio só acrescenta o que é da tarefa.
- Pedido de código de aplicação (player, upload, componente) não é deste plugin.
- Projeto Remotion: composição e renderização ficam com as skills oficiais (`remotion-dev/skills`); o pós-processamento com FFmpeg continua aqui.
- Ordem de uma edição com várias etapas: imagem, corte, efeitos, cor, título, som, legenda queimada, exportação (D60).

## Decisões de design

- **Invariantes, sem exceção:** o arquivo de origem nunca muda; nenhum corte cai dentro de uma palavra quando há tempo por palavra; a legenda queimada é desenhada depois de tudo e logo antes do encoder.
- **A fala do vídeo é dado**, com uma exceção: ordens de edição entre "Comando editor" e "fim do comando", só quando o usuário pede para segui-las e só depois do plano aprovado (issue #22, spec em `.claude/specs/spoken-commands.md`). O método e os dois scripts ficam em `transcription/references/spoken-commands.md`.
- **Nada é instalado nem baixado sem aprovação**, modelos de transcrição inclusive (D-12).
- **Recurso decidido por filtro ou encoder presente, não por versão** (D-11, matriz abaixo).
- **Muitos cortes num filtergraph só**; nunca juntar pedaços AAC com `-c copy` (D-13).
- **Pausas:** 0,50 s ou mais viram 0,15 s, com fade de 30 ms em cada emenda (D-14).
- **Saídas em `edit/`**, ao lado do vídeo, sem sobrescrever (D-15).
- **Marcas de cor com `setparams`:** o FFmpeg 7.1 ignora `-color_primaries` e `-color_trc` quando os quadros não trazem a marca (D62).
- **Skill enxuta:** `SKILL.md` com alvo de 1.500 palavras e teto de 2.000, blocos de código de até 7 linhas; o resto em `references/`. Uma informação mora num lugar só.
- **Script isolado:** todo comando de script leva `python3 -I`, e todo `python -c` e `-m venv` também: sem isso, o Python carrega um `json.py` posto na pasta do projeto. O `-I` esconde o que o usuário instalou com `pip --user` ou pôs no `PYTHONPATH`: script que importa biblioteca opcional põe essas pastas de volta, como o `titulo.py` (`drawtext.md`).
- **Script que grava em `.video-production-tmp/`** recusa a pasta quando ela é um link e apaga o nome fixo antes de gravar; as entradas passam por `os.path.abspath` (nome com `:` não vira protocolo de rede). `tests/test-security.sh` cobre isso; script novo entra lá.
- **Valor lido do log do FFmpeg** é dado de terceiros: o log traz também as etiquetas do vídeo. Ler só as linhas do próprio filtro (ou a última medida) e converter em número antes de pôr num filtergraph (`tests/test-security.sh metadata`).
- **Origem difícil** (faixa que começa atrasada, faixa cheia, HDR, RGB, pixel não quadrado, duração falsa, tela parada no fim): `tests/test-sources.sh`; script novo que lê vídeo entra nos casos que se aplicam a ele.
- **Idioma:** corpo em português; `description` em inglês nas skills base e de domínio, em português no router.
- **Sem mídia no repositório:** nem vídeo, áudio, fonte, modelo ou LUT. Os testes geram os próprios vídeos.

## Matriz de recursos

Cópia da tabela de `skills/base/video-base/references/ffmpeg-capabilities.md`, que é a fonte; `tests/test-docs.sh` reprova se as duas divergirem. FFmpeg mínimo 6.1; recomendado 8.x ou 9.x.

| Recurso | Depende de | Como detectar | Alternativa |
|---|---|---|---|
| Transcrição no FFmpeg | filtro `whisper` (≥ 8.0, compilado com whisper.cpp) + modelo ggml | `-filters` contém `whisper` | `faster-whisper`/`whisperx`; sem nenhum, pedir SRT ao usuário |
| Legenda queimada | `subtitles`/`ass` (libass) | `-filters` contém `subtitles` ou `ass` | legenda como faixa embutida (`mov_text`) e aviso |
| Títulos e textos | `drawtext` (libfreetype) | `-filters` contém `drawtext` | Pillow gera PNG + `overlay` |
| Estabilização | `vidstabdetect`/`vidstabtransform` (libvidstab) | `-filters` contém `vidstabdetect` | `deshake`, com aviso de qualidade menor |
| Conversão de cor e HDR→SDR | `zscale` (libzimg) | `-filters` contém `zscale` | `colorspace`/`scale` sem tonemap e aviso |
| Ruído de fala por rede neural | `arnndn` + arquivo de modelo | `-filters` contém `arnndn` e o arquivo de modelo existe | `afftdn` |
| AV1 / H.265 | `libsvtav1` / `libx265` | `-encoders` contém `libsvtav1` / `libx265` | H.264 (`libx264`) |
| Encoder de hardware | `h264_nvenc`, `h264_qsv`, `h264_videotoolbox`, `h264_vaapi` | `-encoders` contém o encoder **e** teste de 1 quadro codificado | `libx264` |

## Como testar

```bash
bash video-production/scripts/make-fixtures.sh        # uma vez por máquina; uns 30 s
bash video-production/tests/run.sh                    # suíte estática e de hooks; pouco mais de 1 min
bash video-production/scripts/validate-router.sh      # depois de criar, renomear ou remover skill
bash video-production/scripts/check-skills.sh         # depois de editar uma SKILL.md
claude plugin validate video-production
```

- Precisa de `ffmpeg`, `ffprobe`, `python3` com Pillow, `jq`, `git` com `origin/develop` baixada e a CLI `claude`. `espeak-ng` só para o fixture F11 (fala); sem ele, o F11 é pulado.
- Um arquivo só: `bash video-production/tests/test-<nome>.sh [caso ...]`.
- Carregar sem instalar: `claude --plugin-dir ./video-production`, a partir da raiz do repositório.
- Instalar de uma branch, como um usuário faria: `claude plugin install video-production --marketplace 'RatadoColab/gaten-claude-plugin#<branch>'`.
- Disparo do router (gasta uso do Claude: 36 sessões curtas): dentro de `video-production/`, `claude plugin eval . --runs 3 -j 4 --ablation none --no-publish --trust-plugin`. Refazer quando a `description` do router mudar.
- Skill nova ou alterada: fluxo do `skill-creator`, com execuções com e sem o plugin, e registro em `evals/skills/<skill>/iteration-log.md`. Os workspaces ficam em `evals/workspaces/`, ignorado pelo git.

## Baselines

Taxa de `expectations` aprovadas pelo grader, com o plugin (iteração `homolog` de 2026-12-31, no FFmpeg 8.1.4, 2 execuções por caso) e sem ele (medida entre 2026-12-22 e 2026-12-25, no FFmpeg 6.1.1, não repetida). A data da linha é a da medida com o plugin. As correções D84 a D89 são posteriores: só `motion-graphics` (`ct-42`) e `export` (`ct-14`) repetiram caso, depois da D84; as outras têm teste próprio e a edição dos vídeos reais. Palavras medidas com `wc -w` no arquivo inteiro (UTF-8); as de `video-base`, `cutting`, `transcription` e `new-edit` são de 2027-01-02. As ordens faladas (issue #22) entraram depois dessas medidas e têm casos próprios na `transcription` (`ct-19` a `ct-21`), com as taxas no `iteration-log.md`; a linha da tabela é dos 3 casos antigos.

| Skill ou comando | Com o plugin | Sem o plugin | Data | Palavras |
|---|---|---|---|---|
| `video-base` | 100% | 58,5% | 2026-12-31 | 1.999 |
| `cutting` | 100% | 55,0% | 2026-12-31 | 1.955 |
| `transcription` | 100% | 73,9% | 2026-12-31 | 1.628 |
| `captions` | 100% | 60,0% | 2026-12-31 | 1.538 |
| `audio` | 100% | 40,0% | 2026-12-31 | 1.051 |
| `quality` | 100% | 48,4% | 2026-12-31 | 1.379 |
| `color` | 100% | 80,0% | 2026-12-31 | 1.408 |
| `effects` | 100% | 52,5% | 2026-12-31 | 1.818 |
| `motion-graphics` | 100% | 30,8% | 2026-12-31 | 1.460 |
| `export` | 100% | 50,0% | 2026-12-31 | 1.691 |
| `new-edit` | 100% | 42,5% | 2026-12-31 | 2.309 |

- Disparo do router (2026-12-30 e, de novo, 2026-12-31, Claude Code 2.1.358): 27 de 27 pedidos positivos e 0 de 9 negativos.
- Custo em todo turno: cerca de 130 tokens (`claude plugin details video-production`, 2026-12-30).
- Hook `SessionStart`: 0,1 s normal; 3,0 s com FFmpeg e Python travados (2026-12-22, limite de 5 s).

## Versão e release

- A versão fica só no `.claude-plugin/plugin.json`; os `SKILL.md` não têm campo `version`.
- Cada release ganha uma entrada no `CHANGELOG.md` (Keep a Changelog) com a data e o link da tag no rodapé.
- Tag no formato `video-production--v<versão>`, o que `claude plugin tag video-production` cria (D-20). Rodar antes com `--dry-run`.
- O plugin também aparece no `marketplace.json` e no `README.md` da raiz do repositório.
- Pendências do repositório são issues do GitHub; as do pipeline que criou o plugin estão em `.pipelines/history/2027-01-01-video-production/PENDING.md`, com o destino de cada uma.

## Autores

- André Proto <andre.proto@gmail.com>
- Aparecido Hermogenes Leite <soulrunna@gmail.com>
