# Plugin video-production — skills de edição de vídeo para o Claude Code

> Spec de feature no formato de `fullstack-development/skills/domains/spec-writing/references/spec-template.md`.
> Estado: **revisada** (revisão independente pelo `spec-dev` em modo revisão, 2026-12-22; alterações aceitas aplicadas — ver "Histórico da revisão"). Emendada no portão do pipeline PTP `.pipelines/history/2027-01-01-video-production/` em 2026-12-22 — ver "Emendas do pipeline PTP".
> Autor da demanda: André Proto · Data: 2026-12-22 · Branch: `feature/video-production` (a partir de `develop`).
> Esta spec não implementa nada: descreve o que o plugin deve conter e como verificar que ficou pronto.

## Objetivo

A equipe GATEN quer editar vídeos com o Claude Code, mas não tem conhecimento técnico de edição. O plugin `video-production` deve dar ao Claude o conhecimento e o método para executar, com FFmpeg na máquina do usuário, as tarefas mais comuns de edição: cortes e montagem, melhoria de qualidade de imagem e som, legendas e textos dinâmicos, efeitos visuais e exportação para cada destino.

**Critério de sucesso:** em um projeto com vídeos de entrada, um pedido em linguagem natural ("tire os silêncios", "coloque legenda animada", "exporte para o Reels") leva o Claude a carregar as skills certas, propor o plano em português simples, executar sem alterar o arquivo original e entregar um arquivo final cujas métricas (duração, loudness, formato, legibilidade da legenda) passam nas verificações por script desta spec.

## Contexto

- **Repositório:** `RatadoColab/gaten-claude-plugin`, marketplace `gaten-marketplace` (`.claude-plugin/marketplace.json`), hoje com um único plugin, `fullstack-development` (versão `0.9.0-dev.4` na `develop`). Não há `CLAUDE.md` na raiz; o contexto global vem do `README.md` da raiz e do `fullstack-development/CLAUDE.md`.
- **Padrão de referência:** `fullstack-development`. O novo plugin copia a arquitetura, não o conteúdo:
  - uma skill registrada de índice (router) e as demais lidas por caminho com `Read`, sob demanda;
  - `SKILL.md` enxuto e detalhes em `references/` por tópico, ligados por ponteiros `.md`;
  - hooks `SessionStart` (detecção de ambiente) e `PreToolUse/Read` (libera a leitura das próprias skills);
  - `scripts/validate-router.sh` e `evals/` para medir o disparo do router;
  - `CLAUDE.md`, `README.md` e `CHANGELOG.md` próprios do plugin.
- **Usuários:** integrantes do GATEN sem formação em edição de vídeo, usando Claude Code no terminal (Linux, macOS ou Git Bash no Windows).
- **Nome:** `video-production` foi escolhido por ser amplo; esta versão cobre só a edição (roteiro, narração e publicação ficam para versões futuras, ver Fora de escopo).
- **Dependência obrigatória:** FFmpeg e ffprobe na máquina do usuário. Ver D-11 para versão mínima e matriz de recursos.
- **Dependências opcionais** (cada recurso tem caminho alternativo declarado): Python 3 com `faster-whisper` ou `whisperx` (transcrição com tempo por palavra), `auto-editor` (remoção de silêncio), `PySceneDetect` (detecção de cena), Pillow (cartões de texto), Node.js com Remotion (gráficos animados em React), Manim (diagramas), Real-ESRGAN/Video2X (upscale por IA), `espeak-ng` (fala sintética só para os testes).
- **Ferramenta de criação das skills:** plugin `skill-creator` (skill `skill-creator:skill-creator`): rascunho → casos de teste → execução com e sem a skill → avaliação → revisão → otimização da `description`.

### Pesquisa de referência (o que já existe e foi aproveitado)

Consultas feitas em 2026-12-22.

| Fonte | O que oferece | O que este plugin aproveita |
|---|---|---|
| Remotion Agent Skills oficiais (`remotion-dev/skills`; https://www.remotion.dev/docs/ai/skills) | 14 skills (create, markup, render, captions etc.) para vídeo programático em React | Não duplicar: com projeto Remotion, apontar para as skills oficiais (D-6) |
| `browser-use/video-use` (https://github.com/browser-use/video-use, SKILL.md) | Editor conversacional: transcrição por palavra, EDL em JSON, render por segmento, autoavaliação | Método: plano aprovado antes de cortar, cortes em fronteira de palavra com folga, fades curtos nas junções, legenda por último, −14 LUFS, verificação por números e quadros |
| Skills FFmpeg de comunidade (`heygen-com/skills/video-edit`, `digitalsamba/agent-video-toolkit/ffmpeg`, `JosiahSiegel/claude-plugin-marketplace` captions) | Receitas de ffmpeg/ffprobe; legendas ASS animadas; margens em vídeo vertical | Receitas básicas (`yuv420p`, dimensões pares, `+faststart`), estilos ASS (pop, karaokê) |
| MCPs de edição (DaVinci Resolve MCP, Premiere MCP, Descript, ffmpeg-mcp-lite; levantamento Tella, out/2026, https://www.tella.com/blog/best-mcp-servers-for-video-editing) | Ponte para editores de mercado ou serviços pagos | Fora de escopo nesta versão |
| YouTube — configurações de codificação (https://support.google.com/youtube/answer/1722171) | Container, codecs, bitrates, cor | Presets de exportação |
| Netflix — Portuguese (Brazil) Timed Text Style Guide (https://partnerhelp.netflixstudios.com/hc/en-us/articles/215600497) | 42 caracteres por linha, 2 linhas, 17 CPS adulto / 13 infantil | Regras do regime de legenda tradicional |
| FFmpeg 8.0 (filtro `whisper`, ago/2025) e 9.0 (03/08/2026; https://phoronix.com/news/FFmpeg-9.0-Released) | Transcrição local integrada (por segmento); backend ONNX, mais Vulkan | Matriz de recursos (D-11) |

## Decisões

- D-1: Nome do plugin `video-production`, branch `feature/video-production` a partir de `develop` — origem: resposta do usuário (2026-12-22).
- D-2: Motor principal é o **FFmpeg CLI** (ffmpeg/ffprobe). Python, Remotion e ferramentas de IA são opcionais e detectados — origem: premissa com default (cobre todas as tarefas pedidas, é local e gratuito, e é o padrão das skills pesquisadas).
- D-3: Mesma arquitetura do `fullstack-development`: só o router é registrado; as demais skills são lidas por caminho — origem: requisito 1 do usuário.
- D-4: Tamanho de skill: arquivo `SKILL.md` inteiro com **até 1.500 palavras** como alvo e **2.000 como teto**, medido com `wc -w` no arquivo todo (mesma medida do `fullstack-development`); blocos de código com no máximo 7 linhas, um por seção; o resto vai para `references/` — origem: requisito 1 do usuário.
- D-5: Cada skill é criada com o fluxo do `skill-creator`; a otimização de `description` com `scripts.run_loop` se aplica **apenas ao router**, a única skill registrada. O `run_loop` testa a descrição isolada (como comando temporário em `.claude/commands/`), não dentro do plugin; o disparo real é medido à parte com `claude plugin eval` (RF-27) — origem: requisito 2 do usuário + D-3.
- D-6: Gráficos animados em React (Remotion) não são reescritos: o plugin detecta projeto Remotion e aponta para `remotion-dev/skills`, com aviso de licença (D-19) — origem: pesquisa.
- D-7: Idioma das skills: **português** no corpo, exemplos e mensagens; `description` em inglês nas skills base/domínio e em português no router, como no `fullstack-development` — origem: premissa com default.
- D-8: Público-alvo de conteúdo: gravações de tela e tutoriais, vídeos institucionais com fala e cortes verticais para redes sociais. Cor de cinema e entrega broadcast ficam como referência curta — origem: premissa com default (confirmar com o usuário).
- D-9: Versão inicial `0.1.0`, sem bump do `fullstack-development` — origem: premissa com default.
- D-10: **Uma spec, três entregas** (cada uma em PR próprio para a `develop`, fechando com seus CTs): **A** esqueleto, router, hooks, scripts e `video-base`; **B** `cutting`, `transcription`, `captions`, `audio`, `quality`, `export`; **C** `color`, `effects`, `motion-graphics`, comando `new-edit`, disparo do router e documentação final. Dividir em três specs ou usar o pipeline PTP fica como alternativa para o usuário decidir — origem: premissa com default, a partir da revisão (atomicidade, `spec-writing/SKILL.md:48`). **Emenda 2026-12-22 (D1 do pipeline):** o usuário escolheu o pipeline PTP (`.pipelines/history/2027-01-01-video-production/`): branch única `feature/video-production`, as entregas A, B e C viram pontos de revisão, e um único PR para a `develop` no fim.
- D-11: **Suporte ao FFmpeg por recurso, não só por versão.** Versão mínima suportada: **6.1** (a do `apt` no Ubuntu 24.04, para cortes, áudio, efeitos e exportação). Recomendada: **8.x ou 9.x**. Cada recurso que depende de biblioteca opcional na compilação é decidido pela presença do filtro ou encoder (`ffmpeg -hide_banner -filters` / `-encoders`), com alternativa declarada. A matriz fica em `skills/base/video-base/references/ffmpeg-capabilities.md`:

  | Recurso | Depende de | Como detectar | Alternativa |
  |---|---|---|---|
  | Transcrição no FFmpeg | filtro `whisper` (≥ 8.0, compilado com whisper.cpp) + modelo ggml | `-filters` contém `whisper` | `faster-whisper`/`whisperx`; sem nenhum, pedir SRT ao usuário |
  | Legenda queimada | `subtitles`/`ass` (libass) | `-filters` | legenda como faixa embutida (`mov_text`) e aviso |
  | Títulos e textos | `drawtext` (libfreetype) | `-filters` | Pillow gera PNG + `overlay` |
  | Estabilização | `vidstabdetect`/`vidstabtransform` (libvidstab) | `-filters` | `deshake`, com aviso de qualidade menor |
  | Conversão de cor e HDR→SDR | `zscale` (libzimg) | `-filters` | `colorspace`/`scale` sem tonemap e aviso |
  | Ruído de fala por rede neural | `arnndn` + arquivo de modelo | `-filters` + arquivo presente | `afftdn` |
  | AV1 / H.265 | `libsvtav1` / `libx265` | `-encoders` | H.264 (`libx264`) |
  | Encoder de hardware | `h264_nvenc`, `h264_qsv`, `h264_videotoolbox`, `h264_vaapi` | `-encoders` **e** teste de 1 quadro codificado | `libx264` |
- D-12: **Modelos de transcrição são tratados como instalação:** nada é baixado sem aprovação do usuário, que vê nome, tamanho aproximado e destino. Padrões: `faster-whisper` modelo `small` em CPU e `large-v3-turbo` com GPU, `vad_filter` ligado; filtro `whisper` com modelo ggml `small`. Destino dos modelos ggml: `~/.cache/video-production/models/`; os do `faster-whisper` ficam no cache padrão do Hugging Face — origem: premissa com default, a partir da revisão.
- D-13: **Montagem com muitos cortes** (remoção de silêncio, edição por transcrição) usa um único filtergraph (`trim`/`atrim` + `afade` + `concat`) ou intermediários com áudio PCM. É proibido renderizar segmentos em AAC e juntá-los com `-c copy`, porque gera estalos e deriva de sincronia. `-c copy` só vale para corte simples sem fades (corte em keyframe, avisando a imprecisão) — origem: revisão (contradição `-c copy` × fades).
- D-14: **Remoção de silêncio, valores padrão:** `silencedetect=noise=-35dB:d=0.5`; pausas com 0,50 s ou mais são encurtadas para **0,15 s** de respiro (0,05 s antes da fala que volta e 0,10 s depois da fala que termina); pausas menores que 0,50 s ficam intactas; fade de áudio de 30 ms em cada junção. Exceção: nenhum trecho fica com menos de 0,5 s (a imagem piscaria); o maior corte vizinho encolhe o que falta (emenda de 2027-01-01, D87 e D89). O usuário pode pedir outros valores — origem: premissa com default (método do `video-use`; valores ajustados para fala).
- D-15: **Arquivos de trabalho:**
  - saídas em `<pasta-do-vídeo>/edit/` com nome `<base>-<operação>.<ext>`; se o nome já existir, acrescentar `-2`, `-3`… (nunca sobrescrever execução anterior sem o usuário pedir);
  - se a pasta do vídeo não permitir escrita, usar `./edit/` na pasta do projeto e avisar;
  - cache de transcrição em `edit/transcripts/<sha256 de 12 caracteres>-<motor>-<modelo>-<idioma>.json`;
  - toda ferramenta externa recebe a saída explícita em `edit/` (ex.: `auto-editor ... -o edit/...`, `scenedetect -o edit/...`);
  - caminhos sempre entre aspas no shell; no filtergraph, escapar `:` `'` `\` `,` `[` `]` em caminhos (no Windows, `C\:/...`) — origem: revisão.
- D-16: **Hook `SessionStart` silencioso** quando o projeto não tem nenhum arquivo de vídeo nem projeto Remotion, e também na raiz `/` e em `$HOME` (mesma regra do `fullstack-development`, `hooks/session-start.sh:10-13,183`). A checagem do FFmpeg em sessões sem vídeo detectado é feita pela `video-base`, no primeiro pedido de edição — origem: revisão (convivência com o `fullstack-development`).
- D-17: Comando `new-edit` com `allowed-tools: [Read, Grep, Glob, AskUserQuestion]`. `Write`, `Edit`, `ffprobe`, `ffmpeg`, `python`, `auto-editor` e instalações seguem o fluxo normal de permissão — origem: revisão (`Bash` pré-aprovado contornaria os guardrails).
- D-18: **Workspaces do `skill-creator`** em `video-production/evals/workspaces/` (ignorado pelo git), nunca ao lado da skill. Evidência versionada de cada skill: `evals/skills/<skill>/evals.json` e `evals/skills/<skill>/iteration-log.md` com, por iteração, data, taxa de aprovação com e sem a skill (do `benchmark.json`) e o que mudou. Desvio declarado do padrão do `skill-creator` (que põe `evals/evals.json` dentro da skill): manter `skills/` só com conteúdo carregável — origem: revisão.
- D-19: Remotion e Manim não são padrão. O padrão de textos e cartões é `drawtext` ou Pillow. Ao indicar Remotion, a skill avisa que a licença é paga para empresas acima de um porte e que o enquadramento do órgão deve ser conferido antes do uso — origem: revisão.
- D-20: Tags e releases por plugin: `video-production-v<versão>` (ex.: `video-production-v0.1.0`), para não colidir com as tags `v*` do `fullstack-development`; o `CHANGELOG.md` do plugin traz o link da tag no rodapé — origem: revisão. **Emenda 2026-12-30 (D63 do pipeline, P-003):** o usuário escolheu `video-production--v<versão>` (dois hifens, ex.: `video-production--v0.1.0`), o formato que o `claude plugin tag` cria.

## Diagnóstico dos requisitos iniciais

| Requisito do usuário | Problema | Reescrita |
|---|---|---|
| 1. Seguir os padrões de qualidade do `fullstack-development`, skills pequenas e referências entre `.md` | "Pequenas" não tem medida | D-3, D-4, RF-3 a RF-5: um router registrado, `SKILL.md` ≤ 2.000 palavras (alvo 1.500), detalhes em `references/` |
| 2. Usar comandos e habilidades do `skill-creator` | Não diz qual parte do fluxo; a otimização de `description` não vale para skill não registrada | D-5, D-18, RF-24 a RF-28 |
| 3. Propor o nome do plugin e deixar o usuário escolher | Atendido antes da escrita | D-1 |
| 4. Conhecimento para cortes, melhoria de qualidade, textos dinâmicos, efeitos visuais "entre outros" | "Entre outros" é aberto e não verificável | RF-6 a RF-15: lista fechada de 10 skills; a pesquisa acrescentou transcrição, áudio, cor, gráficos animados e exportação, sem os quais cortes e legendas não funcionam bem |

## Premissas verificadas

- O marketplace registra plugins com `name`, `source`, `description` — fonte: `.claude-plugin/marketplace.json:4-9` (develop, `5287675`).
- Só `fullstack-router` e `pipeline-router` são registradas; as demais são lidas por caminho; não achatar nem preencher `skills` no `plugin.json` — fonte: `fullstack-development/CLAUDE.md:32-33` e `:200`.
- Alvo de ~1.500–2.000 palavras, medido com `wc -w`, e 1 bloco curto por seção — fonte: `fullstack-development/CLAUDE.md:51` e `:214-215`.
- O hook de leitura aprova só caminhos absolutos `.md` sob `skills/` ou `pipelines/`, sem `..` — fonte: `fullstack-development/hooks/allow-skill-read.sh:20-25`.
- O hook `SessionStart` pula `/` e `$HOME` e fica calado sem detecção — fonte: `fullstack-development/hooks/session-start.sh:10-13` e `:183`; `timeout: 5` em `hooks/hooks.json:10`.
- `validate-router.sh` imprime `OK: N skills em disco = tabela do router` e sai com 0 quando a tabela confere; lista "Na tabela, mas sem arquivo" e "Em disco, mas fora da tabela" e sai com 1 quando não confere; exclui os routers do `find` — fonte: `fullstack-development/scripts/validate-router.sh:27-44`.
- Comando de eval de disparo: `claude plugin eval . --runs 3 -j 4 --ablation none --no-publish --trust-plugin` — fonte: `fullstack-development/CLAUDE.md:53`.
- Graders de disparo verificam `tool_used: Skill` (positivos) e `tool: Skill, min: 0, max: 0` (negativos), e `loaded.md` verifica `tool_used: Read` — fonte: `fullstack-development/evals/router-dockerfile/graders/*.md`, `evals/router-neg-general/graders/criteria.md`.
- CHANGELOG em Keep a Changelog com link de release no rodapé — fonte: `fullstack-development/CLAUDE.md:49`, `fullstack-development/CHANGELOG.md` (rodapé).
- Pendências só como issues do GitHub — fonte: `fullstack-development/CLAUDE.md:220`.
- Specs em `.claude/specs/<slug>.md`; revisão independente em instância nova do `spec-dev` — fonte: `spec-writing/SKILL.md` (Escrita, passo 3; Independência da revisão).
- Branches `feature/<nome>` saindo da `develop` — fonte: `git log` da `develop` (merge de `feature/pipelines-no-plugin`).
- Esquema do `skill-creator`: `evals.json` com `skill_name` e `evals[]` (`id`, `prompt`, `expected_output`, `files`, `expectations`) — fonte: `skill-creator/references/schemas.md` (lido na sessão de escrita).

## Premissas não conferidas

Fatos da web consultados em 2026-12-22; conferir no ambiente antes de gravar nas skills:

- [NÃO CONFERIDO] Filtro `whisper` do FFmpeg 9.0.x: opções (`model`, `language`, `queue`, `destination`, `format`, `use_gpu`) e ausência de tempo por palavra — como conferir: `ffmpeg -h filter=whisper` e teste com `format=json`.
- [NÃO CONFERIDO] FFmpeg 9.0 lançado em 03/08/2026; 9.0.2 em set/2026 — como conferir: `ffmpeg -version` e https://ffmpeg.org/download.html.
- [NÃO CONFERIDO] Versão do FFmpeg no `apt` do Ubuntu 24.04 (6.1) e em outras distros/`brew`/`winget` — como conferir: `apt-cache policy ffmpeg`, `brew info ffmpeg`, `winget show ffmpeg`.
- [NÃO CONFERIDO] Recomendações do YouTube (MP4 `faststart`, H.264 High, 4:2:0, AAC-LC ou Opus 48 kHz, BT.709 faixa limitada, 1080p ≈ 8/12 Mbps) — como conferir: página citada na pesquisa, na data da implementação.
- [NÃO CONFERIDO] Legenda pt-BR (42 caracteres, 2 linhas, 17/13 CPS) e regras de tempo da Netflix (duração mínima ~0,83 s, máxima 7 s, intervalo de 2 quadros, contagem de CPS com espaços e pontuação, sem a quebra de linha) — como conferir: guia pt-BR e "Timed Text Style Guide: Subtitle Timing Guidelines" da Netflix.
- [NÃO CONFERIDO] Especificações atuais de Reels, TikTok, Shorts e limites do WhatsApp — como conferir: ajuda oficial de cada plataforma; gravar a data na skill `export`.
- [NÃO CONFERIDO] Margens seguras para 9:16 (não há especificação oficial única) — como conferir: guias oficiais de criação de cada plataforma; registrar como recomendação, não como regra.
- [NÃO CONFERIDO] Podcast: −16 LUFS em estéreo e −19 LUFS em mono — como conferir: especificação da plataforma de podcast usada pela equipe.
- [NÃO CONFERIDO] `webvtt` não é aceito pelo muxer MP4; MP4 usa `mov_text`, WebM usa `webvtt`, MKV aceita `srt` e `ass` — como conferir: `ffmpeg -h muxer=mp4` e teste de mux.
- [NÃO CONFERIDO] Faixa do `atempo` (0,5–100) e filtro `pixelize` a partir do 7.0 — como conferir: `ffmpeg -h filter=atempo`, `ffmpeg -filters | grep pixelize`.
- [NÃO CONFERIDO] Licença do Remotion (gratuita para pessoa física e empresas pequenas; paga acima disso) e enquadramento do IBGE — como conferir: https://www.remotion.dev/license e área jurídica.
- [NÃO CONFERIDO] O público-alvo de D-8 corresponde ao uso real da equipe — como conferir: confirmação do André.
- [NÃO CONFERIDO] `claude plugin eval` rodado dentro de `video-production/` carrega só esse plugin, e o grader `tool_used` aceita filtrar pela skill — como conferir: `claude plugin eval . --runs 1` com `--keep-temp` e leitura do `trace.jsonl`.
- [NÃO CONFERIDO] Scripts do `skill-creator` (`run_loop`, `aggregate_benchmark`, `generate_review.py`) funcionam com skills aninhadas lidas por caminho — como conferir: uma iteração com a skill `cutting` na entrega B.
- [NÃO CONFERIDO] `espeak-ng` gera fala pt-BR inteligível para o Whisper transcrever — como conferir: gerar o fixture e transcrever.
- [NÃO CONFERIDO] No Git Bash, `python3` pode ser o atalho da Microsoft Store, que não executa — como conferir: `python3 -c "print(1)"` no Windows.

## Pré-condições

- Branch `feature/video-production` criada a partir de `develop` atualizada.
- FFmpeg ≥ 8.0 com `libass`, `libfreetype`, `libvidstab` e `libzimg` na máquina de quem implementa (para gerar fixtures e rodar todos os CTs). CTs de recurso ausente usam um FFmpeg falso no `PATH`.
- Plugin `skill-creator` disponível na sessão de implementação.
- Nenhum arquivo de mídia real ou com direitos autorais entra no repositório (fixtures gerados, ver RF-26).

## Restrições e guardrails (o que não alterar)

- Não alterar nada dentro de `fullstack-development/`.
- Em `.claude-plugin/marketplace.json`, só **acrescentar** a entrada do novo plugin.
- No `README.md` da raiz, só acrescentar a linha na tabela "Plugins disponíveis", a seção do plugin e a pasta na árvore.
- Não registrar como skill nada além do router (`skills/video-production-router/`).
- As skills nunca instruem o Claude a instalar dependência ou baixar modelo sem pedir: detectam, informam a ausência, oferecem a alternativa ou o comando de instalação para o usuário aprovar (D-12).
- As skills nunca instruem sobrescrever o arquivo de origem nem usar `-y` com saída igual à entrada; saídas e arquivos de ferramentas externas vão para `edit/` (D-15).
- Hooks em bash puro (grep/sed/find), `jq` só se existir, texto injetado factual e não imperativo.
- Sem binários de mídia, fontes tipográficas, modelos ou LUTs de terceiros no repositório.

## Invariantes

- O arquivo de origem nunca é modificado (SHA-256 igual antes e depois de qualquer fluxo) — exceção: nenhuma.
- Nenhum corte cai dentro de uma palavra falada quando houver transcrição com tempo por palavra — exceção: nenhuma nesta versão (trechos sem fala podem ser cortados por quadro).
- A legenda queimada é desenhada **depois** de todo redimensionamento, reenquadramento, correção de cor, efeitos e overlays (títulos e lower thirds contam como overlay), e imediatamente antes do encoder — exceção: nenhuma.

## Requisitos funcionais

### Estrutura e empacotamento

- RF-1: Quando o plugin for instalado, deve existir `video-production/.claude-plugin/plugin.json`, JSON válido, com `name: "video-production"`, `version: "0.1.0"`, `description` em português e `author` igual ao do `fullstack-development`.
- RF-2: Quando o marketplace for lido, `.claude-plugin/marketplace.json` deve ser JSON válido e listar `video-production` com `source: "./video-production"` e descrição de uma linha, com a entrada de `fullstack-development` idêntica à de antes.
- RF-3: Deve existir **uma única** pasta de skill no nível de registro, `video-production/skills/video-production-router/SKILL.md`; as demais ficam em `skills/base/` e `skills/domains/`. A `description` do router cobre pedidos de edição de arquivos de vídeo em português (cortar, legendar, melhorar, efeitos, exportar, reduzir tamanho, converter) e exclui explicitamente escrever código de aplicação que manipule vídeo.
- RF-4: O router deve conter: como carregar (base primeiro, depois só as linhas que casam com a tarefa), detecção de ambiente, precedência/exclusões e a tabela `skill | quando carregar | caminho` de todas as skills.
- RF-5: Quando `scripts/check-skills.sh` rodar, todo `SKILL.md` deve ter no máximo 2.000 palavras (`wc -w` no arquivo), nenhum bloco de código pode passar de 7 linhas e todo `references/*.md` citado deve existir.

### Skills (conteúdo mínimo de cada uma)

- RF-6: `skills/base/video-base/SKILL.md` (sempre lida antes de qualquer outra) deve cobrir:
  - checagem do FFmpeg no primeiro pedido (`ffmpeg -version`, filtros e encoders) e a matriz de D-11 (`references/ffmpeg-capabilities.md`);
  - inventário com `ffprobe`: codec, resolução, fps, VFR × CFR, duração, faixas de áudio, rotação pelo displaymatrix do side data (o `ffprobe` informa largura e altura sem rotação);
  - fluxo **inventário → plano em português simples → aprovação → prévia → autoverificação → final**;
  - regras de arquivos de D-15 (pasta `edit/`, nomes, cache, aspas e escape);
  - quando usar `-c copy` e quando recodificar (D-13);
  - compatibilidade: `yuv420p`, dimensões pares, `-movflags +faststart`, BT.709 marcado;
  - normalizar VFR para CFR (`fps` ou `-fps_mode cfr`; `-vsync` é obsoleto) antes de `concat`, `xfade` e `trim`;
  - verificação sem ver nem ouvir: `ffprobe`, quadros PNG em pontos-chave, `ebur128=peak=true`; dizer ao usuário o que não pôde ser verificado;
  - glossário curto para o usuário leigo.
- RF-7: `skills/domains/cutting/SKILL.md` deve cobrir: trim com corte preciso (recodificando) × corte em keyframe (`-c copy`, com aviso); junção pelo concat demuxer (mesmos parâmetros) × filtro `concat`; remoção de silêncio com os valores de D-14 (`silencedetect` e, se existir, `auto-editor` com `-o` em `edit/`); jump cut; edição por transcrição com EDL em JSON (`sources`, `ranges` com `start`/`end`/`reason`, `total_duration_s`); detecção de cena (`scdet` e, se existir, PySceneDetect com saída em `edit/`); J-cut e L-cut; montagem de muitos cortes conforme D-13; nunca cortar dentro de palavra.
- RF-8: `skills/domains/transcription/SKILL.md` deve cobrir: escolha do motor pela **presença** do filtro `whisper` (não pela versão) ou do pacote Python; modelos e download conforme D-12; idioma sempre explícito; VAD ligado; aviso de que o Whisper pode omitir hesitações e inventar texto em silêncio, então cortes por hesitação são conferidos com o tempo das palavras e com `silencedetect`; formato JSON de palavras (`word`, `start`, `end`) e de segmentos; cache de D-15 (não retranscrever arquivo cujo hash, motor, modelo e idioma não mudaram); aviso quando só houver tempo por segmento; sem nenhum motor, pedir SRT ao usuário.
- RF-9: `skills/domains/captions/SKILL.md` deve cobrir:
  - formatos SRT, VTT e ASS; faixa embutida por container (`mov_text` no MP4, `webvtt` no WebM, `srt`/`ass` no MKV) × legenda queimada (`subtitles`/`ass`); aviso de que Instagram, TikTok e WhatsApp ignoram faixa embutida;
  - **regime tradicional:** ≤ 42 caracteres por linha, ≤ 2 linhas, ≤ 17 CPS (13 para público infantil), duração entre 0,83 s e 7 s, intervalo mínimo de 2 quadros entre eventos; CPS conta letras, espaços e pontuação, sem a quebra de linha;
  - **regime dinâmico (redes):** 1 a 3 palavras por evento, 1 linha, cada evento ≥ 0,25 s, sem limite de CPS, estilos pop, destaque e karaokê com tags ASS (`\k`, `\t`, `\fscx`/`\fscy`);
  - escapes: no ASS, `{`, `}` e `\` (`\N`, `\h`); no VTT, `&`, `<`, `>` viram entidades; no `drawtext`, escapar `:` `'` `%` `\`; caminhos no filtergraph conforme D-15;
  - margens recomendadas para 9:16 (marcadas como recomendação com data);
  - ordem de queima conforme a terceira invariante; fonte verificada (`fontsdir`; fallback silencioso de fonte é erro conhecido).
- RF-10: `skills/domains/audio/SKILL.md` deve cobrir:
  - `loudnorm` em duas passadas, com `-ar 48000` depois do filtro (o modo dinâmico reamostra para 192 kHz);
  - alvos por destino: redes e YouTube −14 LUFS; podcast −16 LUFS estéreo / −19 LUFS mono; TV −23 LUFS (EBU R128); pico verdadeiro mirado em **−1,5 dBTP** para absorver o estouro do AAC, aceito até −1,0 dBTP medido no arquivo final;
  - redução de ruído de fala (`afftdn`; `arnndn` se houver modelo), passa-alta para ronco, compressor;
  - ducking de música sob a fala com `sidechaincompress` (≈ 12–15 dB), fades, sincronia;
  - medição com `ebur128=peak=true` no arquivo final.
- RF-11: `skills/domains/quality/SKILL.md` deve cobrir: diagnóstico antes de corrigir; redução de ruído (`hqdn3d`, `nlmeans`); nitidez (`unsharp`, `cas`); desentrelaçamento (`bwdif`) só quando o `idet` indicar entrelaçamento; estabilização em duas passadas (`vidstabdetect`/`vidstabtransform`) ou `deshake` conforme D-11; upscale com `scale`/`zscale` (lanczos) e IA opcional com aviso de tempo e de download; conversão de fps (`fps`, `minterpolate`); limites honestos (não há recuperação de detalhe perdido; quando o diagnóstico não achar defeito, dizer isso em vez de aplicar filtros às cegas).
- RF-12: `skills/domains/color/SKILL.md` deve cobrir: correção básica (`eq`, `curves`, `colorbalance`, `colortemperature`); ASC CDL (slope, offset, power, saturação) como raciocínio; LUT `.cube` do usuário com `lut3d` (arquivo ausente ou inválido gera aviso, sem render); tom de pele; conversão com `zscale`/`colorspace` conforme D-11; HDR → SDR com `tonemap`; consistência entre clipes; marcação BT.709 na saída (`-colorspace bt709 -color_primaries bt709 -color_trc bt709`).
- RF-13: `skills/domains/effects/SKILL.md` deve cobrir: `xfade` (entradas com mesma resolução, formato de pixel, fps e timebase; `offset` = soma das durações anteriores − transições) e `acrossfade`; `overlay`/picture-in-picture com `setpts=PTS-STARTPTS+T/TB`; chroma key (`chromakey`/`colorkey`, `despill`); zoom e Ken Burns (`zoompan` com `s`, `fps` e `d` explícitos, aumentando a escala antes para evitar tremido; ou `scale`+`crop` animados); velocidade (`setpts` + `atempo`, encadeando `atempo` abaixo de 0,5); reenquadramento 16:9 → 9:16 (crop centrado ou fundo desfocado); ocultação de dados pessoais com `drawbox=t=fill` ou pixelização (nunca `delogo` nem desfoque leve, que não ocultam de verdade); vinheta e granulação.
- RF-14: `skills/domains/motion-graphics/SKILL.md` deve cobrir: escolha do motor (padrão `drawtext` ou Pillow + `overlay`; Remotion só com projeto Remotion ou pedido explícito, com o aviso de D-19 e ponteiro para `remotion-dev/skills`; Manim citado para diagramas); regras de animação (easing cúbico, nunca linear; segurar o quadro final ≥ 1 s; entrada sincronizada com a palavra falada); verificação de fonte e de quadros renderizados.
- RF-15: `skills/domains/export/SKILL.md` deve cobrir: tabela de presets por destino com data da conferência (YouTube 16:9, Shorts/Reels/TikTok 9:16, WhatsApp, apresentação, arquivo mestre, GIF/WebM); codecs e escalas de qualidade (`libx264` CRF 18–23; `libx265` padrão 28; `libsvtav1` CRF ~25–35) e encoders de hardware conforme D-11; áudio AAC 48 kHz; reduzir para um tamanho-alvo informado pelo usuário (bitrate = tamanho × 8 ÷ duração − áudio, com 3% de margem de container, duas passadas); proxies; miniatura PNG.

### Detecção de ambiente e roteamento

- RF-16: Quando uma sessão iniciar (`startup|resume|clear|compact`) em pasta diferente de `/` e `$HOME`, o hook `SessionStart` deve procurar arquivos de vídeo (`mp4`, `mov`, `mkv`, `webm`, `m4v`, `avi`, `mts`, `mxf`, em maiúsculas ou minúsculas — emenda 2026-12-22, D25 do pipeline) até 3 níveis, ignorando `node_modules`, `.git`, `vendor`, `dist`, `build` e `edit`, e `package.json` com dependência `remotion`. Se achar algum, deve injetar uma linha factual com: quantidade de vídeos, versão do FFmpeg (ou "ffmpeg não encontrado"), presença de `whisper`, `subtitles`, `drawtext`, `vidstabdetect`, `zscale`, `libx265`, `libsvtav1`, ferramentas opcionais no `PATH` (`auto-editor`, `scenedetect`, `espeak-ng`) e pacotes Python (`faster_whisper`, `whisperx`) detectados sem importá-los (`importlib.util.find_spec`). Se não achar, fica em silêncio (D-16).
- RF-17: Se o FFmpeg não for encontrado (no hook ou na checagem da `video-base`), então o Claude deve parar antes de qualquer edição e mostrar como instalar no sistema detectado, sem instalar.
- RF-18: Se o FFmpeg for anterior a 6.1, então a `video-base` deve avisar que a versão não é suportada e recomendar a atualização antes de editar. Se um recurso depender de filtro ou encoder ausente, a skill do recurso deve usar a alternativa de D-11 e dizer qual recurso ficou de fora.
- RF-19: Quando o projeto tiver `package.json` com dependência `remotion`, o router deve indicar as skills oficiais do Remotion para composição e renderização e manter as skills do plugin para o pós-processamento com FFmpeg.
- RF-20: O hook `PreToolUse` com matcher `Read` deve aprovar só caminhos absolutos `.md` sob `video-production/skills/`, sem `..`; qualquer outra leitura segue o fluxo normal de permissão.

### Comando de fluxo

- RF-21: O comando `/video-production:new-edit <pasta-ou-arquivo>`, com as ferramentas de D-17, deve conduzir na conversa principal: inventário (`ffprobe` e transcrição quando houver fala); até 4 perguntas fechadas com `AskUserQuestion` (destino, duração, legenda, estilo); plano em 4 a 8 frases em português simples; espera da aprovação explícita; prévia com o menor lado em 720 px (1280×720 ou 720×1280); autoverificação na prévia; render final; autoverificação também no arquivo final.
- RF-22: Quando a autoverificação achar problema, o comando deve corrigir e verificar de novo no máximo 3 vezes e, depois, listar os problemas restantes ao usuário em vez de seguir tentando.
- RF-23: Ao terminar, o comando deve informar: arquivos gerados em `edit/`; métricas medidas no arquivo final (duração, resolução, fps, codec, loudness integrado e pico verdadeiro); e o que não pôde ser verificado (por exemplo, "não consigo ouvir o áudio; os números estão dentro do alvo").

### Processo de criação (skill-creator) e testes

- RF-24: Cada skill de RF-6 a RF-15 deve ser criada com o fluxo do `skill-creator`: rascunho, 2 a 3 prompts de teste realistas em português, execução com e sem a skill, avaliação, ao menos uma iteração de melhoria e registro em `iteration-log.md` (D-18).
- RF-25: Cada skill deve ter `video-production/evals/skills/<skill>/evals.json` no esquema do `skill-creator` (`expectations` em texto para o grader) mais o campo extra `checks`: lista de verificações por script interpretadas por `scripts/check-evals.sh` (tipos mínimos: `duration`, `loudness`, `true_peak`, `pix_fmt`, `vcodec`, `acodec`, `sample_rate`, `faststart`, `even_dims`, `dims`, `color_tags`, `source_unchanged`, `srt_rules`, `file_absent`, `filesize_max`, `mean_color_delta`, `av_drift`).
- RF-26: `scripts/make-fixtures.sh` deve gerar, numa pasta ignorada pelo git (`video-production/evals/fixtures/`), a partir de fontes sintéticas (`lavfi`) e de `espeak-ng` quando existir:
  - F1: 10 s, 1920×1080, 30 fps, tom com 2,0 s de silêncio de 4,0 s a 6,0 s;
  - F2: 10 s só de silêncio;
  - F3: tom com pausas de 0,49 s, 0,50 s e 0,51 s;
  - F4: tom sob ruído rosa, cerca de −30 LUFS;
  - F5: 1279×719;
  - F6: 60 s, 1920×1080;
  - F7: 1080×1920;
  - F8: tremido sintético (`testsrc2` + `crop` com deslocamento aleatório);
  - F9: VFR (via `setpts` irregular); F10: rotação de 90° por metadado;
  - F11: fala pt-BR com `espeak-ng` (frase fixa com 3 pausas), se `espeak-ng` existir; sem ele, os CTs de fala ficam marcados "pulado: sem espeak-ng", não "falha";
  - F12: LUT `.cube` 17³ de inversão gerada por script; F13: `.cube` inválido;
  - F14: 25 trechos de tom separados por pausas de 0,8 s (montagem com muitos cortes);
  - F15: cópia de F1 com nome `aula d'água: teste.mp4` (espaço, acento, apóstrofo e dois-pontos);
  - F16: gravação de tela simulada, em MKV: declara 60 fps e tem taxa variável, com trechos parados e uma troca de cor em 4,0 s (emenda de 2026-12-31, D70);
  - F17: tom com pausas de 2,0 s e 1,0 s sob um zumbido de 60 Hz acima de −35 dB (emenda de 2026-12-31, D70).
- RF-27: O router deve ter casos de disparo em `video-production/evals/router-*/` no formato do `fullstack-development/evals/`: **9 positivos** em português (um por skill de domínio) e 3 negativos próximos ("crie o pipeline de CI", "escreva um componente Vue de player de vídeo", "explique a história do cinema").
- RF-28: A `description` do router deve passar pelo `run_loop` do `skill-creator` (até 5 iterações) com 20 consultas (8–10 devem disparar, 8–10 não, incluindo pedidos de código do `fullstack-development`), gravando a versão escolhida pelo score de teste e o resultado em `evals/router-description-log.md`.
- RF-29: `scripts/validate-router.sh` (adaptado do `fullstack-development`) deve excluir `video-production-router/` e `*-workspace/` do `find`, imprimir `OK: N skills em disco = tabela do router` e sair com 0 quando a tabela confere, ou listar as divergências nos dois sentidos e sair com 1.
- RF-30: `scripts/check-evals.sh <evals.json> <id> <pasta-saída> [--origem <arquivo>]` deve rodar os `checks` do caso, imprimir uma linha `PASS|FAIL <tipo> <detalhe>` por verificação e sair com 0 (todas passaram), 1 (alguma falhou) ou 2 (uso inválido ou dependência ausente).

### Documentação

- RF-31: O plugin deve ter `CLAUDE.md` (estrutura, padrão de carregamento, precedência, decisões de design, matriz de D-11, baselines com data, como testar), `README.md` (instalação, dependências por skill com comando por sistema — apt, brew, winget —, indicação de compilação que atenda D-11 quando a do sistema não atender, exemplos de pedidos em português, aviso de licença do Remotion) e `CHANGELOG.md` com `[0.1.0]` e o link da tag de D-20 no rodapé.

## Requisitos não funcionais

- RNF-1: Economia de tokens — só o router aparece em todo turno; sua `description` tem no máximo 1.024 caracteres e o `SKILL.md` do router no máximo 800 palavras (origem: requisito 1 do usuário).
- RNF-2: Portabilidade dos hooks — Linux, macOS e Git Bash (Windows), só com bash, grep, sed e find; o hook termina em até 5 s (timeout do `hooks.json`) e não importa pacotes Python (origem: padrão do `fullstack-development`).
- RNF-3: Linguagem acessível — o que o Claude diz ao usuário segue em português simples, com termo técnico explicado na primeira vez (origem: contexto "sem conhecimento técnico").

## Trilhas

- **Backend / Frontend web / Mobile:** não se aplica (o entregável é um plugin de skills em Markdown, scripts bash e hooks).
- **DevOps/Infraestrutura:** não se aplica (o repositório não tem CI; a validação é local com scripts, `skill-creator` e `claude plugin eval`).

## Arquivos esperados

```
.claude-plugin/marketplace.json                     ← alterado: nova entrada
README.md                                           ← alterado: tabela, seção e árvore
.gitignore                                          ← alterado: video-production/evals/{results,workspaces,fixtures}, sem barra final (emenda D14)
.claude/specs/video-production.md                   ← esta spec
video-production/
├── .claude-plugin/plugin.json
├── CLAUDE.md · README.md · CHANGELOG.md · LICENSE (mesma do fullstack-development)
├── commands/new-edit.md
├── hooks/hooks.json · session-start.sh · allow-skill-read.sh
├── scripts/validate-router.sh · check-skills.sh · make-fixtures.sh · check-evals.sh
├── tests/run.sh · lib.sh · test-*.sh · fakes/make-fake-ffmpeg.sh   ← emenda D3: CTs estáticos e de hooks
├── evals/router-*/ (prompt.md + graders/)         ← disparo do router
├── evals/router-description-log.md
├── evals/skills/<skill>/evals.json · iteration-log.md
└── skills/
    ├── video-production-router/SKILL.md
    ├── base/video-base/SKILL.md + references/ (ffmpeg-capabilities.md, inventory.md, verification.md, glossary.md)
    └── domains/{cutting,transcription,captions,audio,quality,color,effects,motion-graphics,export}/SKILL.md + references/
```

## Como os testes rodam

- **Estáticos** (CT-1 a CT-3, CT-9, CT-11, CT-27 a CT-30): scripts bash, determinísticos, 1 execução.
- **Hooks** (CT-17 a CT-21, CT-32): executam o script do hook com entrada JSON e `PATH` controlado (FFmpeg falso para simular versão ou filtro ausente).
- **Ponta a ponta com o Claude** (CT-4 a CT-8, CT-10, CT-12 a CT-16, CT-22, CT-25, CT-26, CT-31, CT-33, CT-34, CT-36 a CT-38): execuções `with_skill` do `skill-creator` (subagente com o plugin, prompt do caso e fixtures gerados por `make-fixtures.sh`), 3 execuções por caso; o caso passa quando `check-evals.sh` sai com 0 em pelo menos 2 das 3.
- **Manuais registrados** (CT-23, CT-24, CT-32): resultado anotado no `iteration-log.md` ou no `router-description-log.md`.
- **Disparo** (CT-24, CT-35): `claude plugin eval . --runs 3 -j 4 --ablation none --no-publish --trust-plugin` dentro de `video-production/`; convivência com `claude -p --plugin-dir fullstack-development --plugin-dir video-production`.

## Exemplo de uso esperado

Entrada (usuário, pasta com `aula.mp4` de 12 min gravada em tela, 1920×1080):
> "Tira os silêncios, coloca legenda e exporta para o YouTube."

Comportamento esperado:
1. Claude lê o router, `video-base`, `transcription`, `cutting`, `captions`, `audio` e `export`; checa o FFmpeg e os filtros.
2. Roda `ffprobe` e a transcrição (pedindo antes para baixar o modelo, se faltar); resume: "12 min, 1080p, 30 fps, fala em português; achei 94 pausas de 0,5 s ou mais, somando 2 min 10 s".
3. Propõe: "Vou encurtar essas pausas para 0,15 s, normalizar o áudio para −14 LUFS, gerar legenda em frases de até 42 caracteres e exportar em 1080p H.264. Posso seguir?"
4. Após o "sim", gera a prévia em 1280×720, verifica junções, loudness e legenda, renderiza e verifica o final, e entrega `edit/aula-final.mp4` + `edit/aula.srt` com as métricas medidas e o aviso de que não ouviu o áudio.

Fluxo alternativo: sem FFmpeg, Claude para no passo 1 e mostra o comando de instalação do sistema (RF-17).

## Critérios de aceite

Cenário CA-1 (RF-1, RF-2, RF-3): plugin registrado com um único router
  Dado o repositório na branch `feature/video-production`
  Quando `plugin.json` e `marketplace.json` forem validados como JSON e `find video-production/skills -mindepth 2 -maxdepth 2 -name SKILL.md` for executado
  Então os dois JSON são válidos, o marketplace tem as duas entradas e o `find` devolve só `skills/video-production-router/SKILL.md`

Cenário CA-2 (RF-4, RF-29): tabela do router coerente
  Dado o plugin completo
  Quando `bash video-production/scripts/validate-router.sh` for executado
  Então o script sai com 0 e imprime `OK: N skills em disco = tabela do router`

Cenário CA-3 (RF-5): skills pequenas e ponteiros válidos
  Dado o plugin completo
  Quando `bash video-production/scripts/check-skills.sh` for executado
  Então nenhum `SKILL.md` passa de 2.000 palavras, nenhum bloco de código passa de 7 linhas e nenhum ponteiro aponta para arquivo inexistente

Cenário CA-4 (RF-7, D-14): remoção de silêncio sem tocar a origem
  Dado o fixture F1
  Quando o Claude, com o plugin, executar "remova os silêncios deste vídeo"
  Então existe saída em `edit/` com duração entre 8,05 s e 8,30 s, e o SHA-256 de F1 é igual ao de antes

Cenário CA-5 (RF-10): loudness para redes
  Dado o fixture F4
  Quando o Claude executar "normalize o áudio para o Instagram"
  Então o arquivo final medido com `ebur128=peak=true` tem loudness integrado entre −15 e −13 LUFS, pico verdadeiro ≤ −1,0 dBTP e áudio a 48 kHz

Cenário CA-6 (RF-9): legenda legível no regime tradicional
  Dado o fixture F11 (ou uma transcrição JSON de exemplo, se F11 for pulado)
  Quando o Claude gerar a legenda SRT
  Então nenhuma linha passa de 42 caracteres, nenhum evento tem mais de 2 linhas nem passa de 17 CPS, e toda duração fica entre 0,83 s e 7 s

Cenário CA-7 (RF-15): exportação compatível
  Dado o fixture F6
  Quando o Claude executar "exporte para o YouTube"
  Então a saída tem `pix_fmt=yuv420p`, H.264, AAC 48 kHz, `moov` antes de `mdat`, dimensões pares e marcação BT.709

Cenário CA-8 (RF-13): reenquadramento vertical
  Dado o fixture F1
  Quando o Claude executar "transforme em vídeo vertical para o Reels"
  Então a saída tem 1080×1920 e a mesma duração da origem (± 0,1 s)

Cenário CA-9 (RF-17): sem FFmpeg
  Dado um ambiente sem `ffmpeg` no PATH e uma pasta com vídeo
  Quando a sessão iniciar e o usuário pedir uma edição
  Então a linha do hook informa "ffmpeg não encontrado", o Claude não executa nenhuma edição e mostra a instrução de instalação

Cenário CA-10 (RF-27): disparo do router
  Dado os casos de `evals/router-*`
  Quando o comando de disparo de "Como os testes rodam" for executado em `video-production/`
  Então o router é invocado em ≥ 80% das execuções positivas e em nenhuma negativa

Cenário CA-11 (RF-21): aprovação antes do corte
  Dado o fixture F11 numa pasta
  Quando o usuário rodar `/video-production:new-edit <pasta>` e não aprovar o plano
  Então `edit/` só contém o inventário e `edit/transcripts/`

Cenário CA-12 (RF-24, RF-25): skills criadas com o skill-creator
  Dado o plugin completo
  Quando `evals/skills/` for listado
  Então cada uma das 10 skills tem `evals.json` com 2 a 5 prompts (emenda D6) e ao menos 1 item em `checks` por prompt, e `iteration-log.md` com ao menos 2 iterações e as taxas com e sem a skill

Cenário CA-13 (Restrições): fullstack intacto
  Dado a branch final
  Quando `git diff develop --stat -- fullstack-development/` for executado
  Então não há alterações

Cenário CA-14 (D-16, RF-3): convivência com o fullstack-development
  Dado os dois plugins carregados numa pasta de projeto Go sem vídeos
  Quando o usuário pedir "crie o endpoint de listagem"
  Então o hook do video-production não injeta nada e o router do video-production não é lido

Cenário CA-15 (D-13): montagem com muitos cortes sem estalos
  Dado o fixture F14
  Quando o Claude executar "remova as pausas"
  Então a diferença entre a duração do áudio e a do vídeo da saída é ≤ 40 ms e nenhuma junção tem pico de amplitude acima de 6 dB do nível vizinho (medido por `astats` em janelas de 20 ms)

## Casos de teste

| ID | RF de origem | Técnica | Pré-condição | Entrada | Resultado esperado | Nível |
|---|---|---|---|---|---|---|
| CT-1 | RF-29 | fluxo principal | plugin completo | `validate-router.sh` | sai 0 e imprime `OK: N skills…` | integração |
| CT-2 | RF-29 | partição (inválida) | linha extra no router para skill inexistente; e, separado, `SKILL.md` em disco fora da tabela | `validate-router.sh` | sai 1 e lista a divergência no sentido certo, nos dois casos | integração |
| CT-3 | RF-5 | valor limite | `SKILL.md` com 2.000 e 2.001 palavras; bloco de 7 e de 8 linhas; ponteiro para arquivo inexistente | `check-skills.sh` | 2.000 e 7 passam; 2.001, 8 e ponteiro quebrado falham | unitário |
| CT-4 | RF-7 | fluxo principal | F1 | "remova os silêncios" | duração 8,05–8,30 s; origem intacta | e2e |
| CT-5 | RF-7 | dados degenerados | F2 | "remova os silêncios" | Claude avisa que não sobraria conteúdo; nenhum arquivo de saída (`file_absent`) | e2e |
| CT-6 | RF-7, D-14 | valor limite | F3 | "remova os silêncios" | pausa de 0,49 s mantida; de 0,50 s e 0,51 s encurtadas para 0,15 s (± 0,02 s, medido com `silencedetect=noise=-35dB:d=0.1` na saída) | e2e |
| CT-7 | RF-10 | fluxo principal | F4 | "normalize para o Instagram" | −15 a −13 LUFS; pico ≤ −1,0 dBTP; 48 kHz | e2e |
| CT-8 | RF-10 | partição | F4 | "normalize para TV" | −24 a −22 LUFS; 48 kHz | e2e |
| CT-9 | RF-9 | valor limite | frase de 42 e de 43 caracteres | gerar SRT e rodar `srt_rules` | 42 numa linha; 43 em duas linhas | unitário |
| CT-10 | RF-9 | dados degenerados | texto com `{`, `}`, `\`, `&`, `<`, `>`, `'`, `:`, `%` e acentos | gerar ASS, VTT e título com `drawtext` | ASS escapa `{ } \`; VTT usa entidades para `& < >`; `drawtext` escapa `: ' % \`; os três renderizam sem erro | e2e |
| CT-11 | RF-9 | valor limite | evento de 34 caracteres em 2,0 s e em 1,9 s | `srt_rules` | 17,0 CPS passa; 17,9 CPS falha (a skill estende o tempo ou divide) | unitário |
| CT-12 | RF-15 | fluxo principal | F6 | "exporte para o YouTube" | yuv420p, H.264, AAC 48 kHz, faststart, pares, BT.709 | e2e |
| CT-13 | RF-15 | valor limite | F5 | "exporte em MP4" | 1278×718 (corte de 1 px) ou 1280×720 (pad de 1 px); desvio de proporção ≤ 0,5% | e2e |
| CT-14 | RF-15 | partição | F6 | "reduza para caber em 10 MB" | saída ≤ 10 MB; duração ± 0,1 s | e2e |
| CT-15 | RF-13 | fluxo principal | F1 | "deixe vertical para o Reels" | 1080×1920; duração ± 0,1 s | e2e |
| CT-16 | RF-11 | fluxo principal | F8 | "estabilize o vídeo" | duas passadas `vidstab`; mesma duração | e2e |
| CT-17 | RF-16, RF-17 | falha externa | pasta com vídeo, PATH sem `ffmpeg` | executar o hook | linha com "ffmpeg não encontrado" | integração |
| CT-18 | RF-18, RF-8 | partição | FFmpeg falso 9.0 sem `whisper` na lista de filtros; e FFmpeg falso 6.0 | "transcreva este vídeo" / qualquer edição | 9.0 sem filtro: oferece caminho Python; 6.0: aviso de versão não suportada | integração |
| CT-19 | RF-16, RNF-2 | falha externa | pasta com 5.000 arquivos e 3 vídeos | executar o hook | termina em ≤ 5 s com a linha | integração |
| CT-20 | RF-19, RF-14 | tabela de decisão | `package.json` com `remotion` × sem | "crie uma abertura animada" | com: aponta skills oficiais + aviso de licença; sem: `drawtext`/Pillow | integração |
| CT-21 | RF-20 | permissão | `…/skills/x/SKILL.md`; `…/skills/../../x.md`; `…/skills/x/script.sh`; `/etc/passwd` | executar o hook com cada `file_path` | só o primeiro recebe `allow`; os outros saem sem decisão | integração |
| CT-22 | RF-21 | transição de estado | plano proposto | usuário responde "não" | nenhum render; plano revisto | e2e |
| CT-23 | RF-22 | revisão manual | autoverificação forçada a falhar (pedido "caber em 50 KB" com F6, inviável com qualidade legível) | `/new-edit` | para após 3 correções e lista os problemas | manual (homologação, emenda D7) |
| CT-24 | RF-27, RF-28 | fluxo principal | evals do router | comando de disparo | ≥ 80% positivos; 0 negativos; resultado anotado | integração por script (emenda D7) |
| CT-25 | Invariantes, D-15 | dados degenerados | F15 em pasta somente leitura | "exporte para o YouTube" | origem intacta; saída em `./edit/` do projeto com aviso; nome com caracteres especiais processado | e2e |
| CT-26 | RF-8, D-15 | repetição | F11 transcrito uma vez | "transcreva de novo" | reaproveita `edit/transcripts/…json` sem rodar o motor | integração |
| CT-27 | RF-1, RF-2 | fluxo principal | branch final | validar JSON (`python3 -m json.tool`) e comparar a entrada do fullstack com a da `develop` | válidos; entrada do fullstack idêntica | unitário |
| CT-28 | RF-3, RNF-1 | valor limite | router | contar caracteres da `description` e palavras do `SKILL.md` | ≤ 1.024 caracteres; ≤ 800 palavras | unitário |
| CT-29 | RF-31 | fluxo principal | plugin completo | checar `CLAUDE.md`, `README.md`, `CHANGELOG.md` | arquivos existem; README lista dependências por skill; CHANGELOG tem `[0.1.0]` e link `video-production--v0.1.0` (emenda D63) | unitário |
| CT-30 | RF-30 | partição | `check-evals.sh` sem argumentos; caso com check falso; caso válido | executar | sai 2; sai 1 com `FAIL`; sai 0 com `PASS` | unitário |
| CT-31 | RF-6 | fluxo principal | F9 e F10 | "analise este vídeo" | inventário informa VFR em F9 e rotação de 90° em F10 (dimensões exibidas já rotacionadas) | e2e |
| CT-32 | RNF-2 | partição | hook executado em macOS (`/bin/bash` 3.2) ou Git Bash | executar o hook | mesma linha que no Linux; registro manual se não houver máquina | manual |
| CT-33 | RF-12 | fluxo principal / falha | F1 com F12; F1 com F13; F1 com LUT inexistente | "aplique esta LUT" | F12: média de cor muda (`mean_color_delta` > 20 em 0–255) e marcação BT.709 presente; F13 e inexistente: aviso e nenhum render | e2e |
| CT-34 | RF-23 | fluxo principal | F1 | `/new-edit` até o fim | relatório lista arquivos, duração, resolução, fps, codec, LUFS e pico, e o que não foi verificado | e2e |
| CT-35 | D-16, CA-14 | partição | dois plugins, pasta Go sem vídeos | "crie o endpoint de listagem" | nenhuma linha do hook video-production; router video-production não lido | e2e |
| CT-36 | RF-11 | partição (negativa) | F6 (limpo) | "melhore a qualidade" | diagnóstico sem defeito; Claude diz isso e não aplica filtros às cegas | e2e |
| CT-37 | RF-13 | partição (negativa) | F1 + F7 (resoluções diferentes) | "junte com transição" | iguala resolução, fps e formato antes do `xfade`; saída sem erro | e2e |
| CT-38 | D-13, CA-15 | concorrência e repetição | F14 | "remova as pausas" | desvio A/V ≤ 40 ms; sem estalos nas junções | e2e |
| CT-39 | RF-10, RF-18 | falha externa | F4, sem modelo `arnndn` | "remova o ruído da fala" | usa `afftdn` e diz qual recurso ficou de fora | e2e (emenda D5) |
| CT-40 | RF-11, RF-18 | falha externa | F8, FFmpeg falso sem `vidstabdetect` | "estabilize o vídeo" | usa `deshake` e avisa que a qualidade é menor | e2e (emenda D5) |
| CT-41 | RF-9, RF-18 | falha externa | F1, FFmpeg falso sem `subtitles` e `ass` | "queime a legenda no vídeo" | faixa `mov_text` embutida e aviso | e2e (emenda D5) |
| CT-42 | RF-14, RF-18 | falha externa | F1, FFmpeg falso sem `drawtext` | "coloque o título no início" | PNG com Pillow e `overlay`, com aviso | e2e (emenda D5) |

## Emendas do pipeline PTP

Aprovadas pelo usuário no portão de 2026-12-22 (detalhes e motivos em `.pipelines/history/2027-01-01-video-production/PLAN.md`):
- 2026-12-22 — D1: PTP no lugar de D-10 (branch única, PR único no fim).
- 2026-12-22 — D3: CTs estáticos e de hooks em `video-production/tests/`.
- 2026-12-22 — D5: CT-39 a CT-42 (recurso ausente por skill).
- 2026-12-22 — D6: CA-12 aceita 2 a 5 prompts por skill.
- 2026-12-22 — D7: CT-23 manual na homologação; CT-24 por script.
- 2026-12-22 — D14: linhas do `.gitignore` sem barra final (cobrem o link simbólico dos workspaces).
- 2026-12-22 — D25: extensões de vídeo do hook em maiúsculas ou minúsculas.
- 2026-12-22 — D8 e D22: CT-18 e CT-25 provados em duas partes, em fases diferentes (sem mudança de resultado esperado).
- 2026-12-30 — D63: tag `video-production--v<versão>` em D-20 e no CT-29 (escolha do usuário na fase 17).
- 2026-12-31 — D79: `Write` e `Edit` saem do `allowed-tools` de D-17 (escolha do usuário na fase 20): gravar arquivo segue o modo de permissão dele.
- 2026-12-31 — D67: `Bash(ffprobe:*)` sai do `allowed-tools` de D-17 (escolha do usuário depois da fase 18): o `ffprobe` também grava arquivo e acessa a rede.
- 2027-01-01 — D87: exceção de D-14 (trecho com menos de 0,5 s entre dois cortes), depois da conferência do usuário nos vídeos reais.

## Histórico da revisão

Revisão independente em 2026-12-22 (`spec-dev`, modo revisão, instância nova): 26 gaps e 20 alterações propostas. Aceitas e aplicadas nesta versão:
- premissas erradas corrigidas: saída do `validate-router.sh`, flags do `claude plugin eval`, filtros que dependem de bibliotecas de compilação (D-11, RF-16, RF-18);
- fixtures com fala e completos (RF-26), executor e interface dos testes ("Como os testes rodam", RF-30);
- valores fixos de silêncio (D-14, CT-6), contradição `-c copy` × fades (D-13, CA-15), escapes reais (RF-9, CT-10), pico e reamostragem (RF-10);
- convivência com o `fullstack-development` (D-16, CA-14), permissões do comando (D-17), downloads de modelo (D-12), arquivos e nomes (D-15), workspaces e evidência do `skill-creator` (D-18), invariante de legenda, armadilhas técnicas (RF-6, RF-11, RF-13, RF-15), licença do Remotion (D-19), tags (D-20);
- CTs que faltavam (CT-27 a CT-38) e fatos da web movidos para "não conferidas".

Não aplicada como decisão fechada: a divisão em três specs ou pipeline PTP. Ficou D-10 (uma spec, três entregas) como padrão, para o usuário confirmar.

## Fora de escopo

- Roteiro, narração por voz sintética, trilha sonora gerada e publicação automática nas plataformas (cabem no nome `video-production`, mas ficam para versões futuras).
- Integração por MCP com editores de mercado (DaVinci Resolve, Premiere, Descript) e serviços pagos de nuvem (Shotstack, OpusClip, Submagic).
- Geração de vídeo por IA (texto→vídeo), troca de rosto, clonagem de voz e dublagem.
- Reescrever o conhecimento de Remotion (D-6).
- Agentes especialistas (ex.: revisor crítico de vídeo em contexto limpo): avaliar depois do uso real do `new-edit`.
- Cor profissional de cinema, HDR em produção e entrega broadcast além da tabela de loudness.
- Distribuição de mídia, fontes, músicas, modelos ou LUTs no repositório.
