---
name: video-base
description: Base skill read before any other skill of the video-production plugin, for every request that edits or analyzes an existing video file with FFmpeg. Covers the FFmpeg check (version, filters, encoders), the ffprobe inventory (VFR, rotation), the inventory-plan-approval-preview-check-final flow, the edit/ folder rules, stream copy versus re-encoding, output compatibility and verification without seeing or hearing.
---

# video-base

Skill base do plugin `video-production`. Vale para todo pedido que mexe num arquivo de vídeo, antes de qualquer skill de domínio. Termos técnicos para explicar ao usuário: `references/glossary.md`.

Duas regras que nunca mudam:

- O arquivo de origem nunca é alterado. Nada de `-y` com saída igual à entrada; toda saída vai para `edit/` (seção 4).
- Nada é instalado nem baixado sem aprovação do usuário: detectar, dizer o que falta, oferecer a alternativa ou o comando para ele aprovar.

## 1. Checagem do FFmpeg no primeiro pedido

Se o contexto da sessão trouxer a linha `video-production: ...` do hook, partir dela. Senão, conferir antes de qualquer outra coisa a versão (`ffmpeg -version`), os filtros (`-filters`) e os encoders (`-encoders`):

```bash
ffmpeg -hide_banner -version | head -n 1
ffmpeg -hide_banner -filters | awk '$2=="drawtext"'
ffmpeg -hide_banner -encoders | awk '$2=="libx265"'
```

**FFmpeg não encontrado** (`command not found`, ou `ffmpeg` fora do `PATH`): parar antes de qualquer edição. Não criar `edit/`, não gerar arquivo. Descobrir o sistema (`uname -s`; no Linux, `/etc/os-release`) e mostrar o comando de instalação dele, sem rodar:

- Ubuntu ou Debian: `sudo apt install ffmpeg`
- macOS: `brew install ffmpeg`
- Windows: `winget install -e --id Gyan.FFmpeg`

Outros sistemas: `references/ffmpeg-capabilities.md`. Explicar que, depois de instalar, é só repetir o pedido.

**Versão.** Ler o número em `ffmpeg version X` (`n7.1` vale 7.1; `6.1.1-3ubuntu5` vale 6.1.1):

- Anterior a **6.1**: a versão não é suportada pelo plugin. Avisar isso ao usuário, recomendar atualizar para 8.x ou 9.x (com o comando do sistema dele) e **não editar**, mesmo que o plano já tenha sido aprovado: a aprovação do plano não cobre uma versão sem suporte. Só seguir se o usuário, depois do aviso, pedir explicitamente para tentar assim mesmo.
- 6.1 ou mais nova: seguir sem aviso de versão; basta citar a versão no inventário ("FFmpeg 6.1, suportado"). 8.x e 9.x são as recomendadas.
- Compilação de desenvolvimento (`N-12345-g...`, `git-2026-...`): tratar como recente e seguir.

**Recursos.** Recurso que depende de biblioteca opcional é decidido pela presença do filtro ou do encoder, nunca pela versão. A matriz (transcrição, legenda queimada, textos, estabilização, cor, ruído, AV1/H.265, hardware) está em `references/ffmpeg-capabilities.md`. Faltou o filtro: usar a alternativa da matriz e dizer ao usuário qual recurso ficou de fora.

## 2. Inventário com ffprobe

Antes de planejar, inventariar cada vídeo de entrada:

```bash
ffprobe -v error -of json -show_entries \
  format=duration:stream=index,codec_type,codec_name,width,height,pix_fmt,r_frame_rate,avg_frame_rate,sample_rate,channels:stream_side_data=rotation \
  "entrada.mp4"
```

Informar ao usuário, em linguagem simples: codec, resolução, fps, CFR ou VFR, duração, faixas de áudio e rotação.

- **Rotação:** o `ffprobe` informa largura e altura **sem** aplicar a rotação. A rotação vem do side data `Display Matrix` (o displaymatrix), campo `rotation`. Com 90, 270 ou −90, o vídeo aparece de pé: informar as dimensões exibidas já rotacionadas (gravado 1920×1080 com rotação de 90° → exibido **1080×1920**, vertical). Conferir num quadro extraído se a imagem fica de pé com a rotação aplicada; se texto ou horizonte ficarem de lado, a marca provavelmente está errada: avisar e oferecer corrigir só a marca.
- **VFR:** `r_frame_rate` diferente de `avg_frame_rate` é indício de taxa variável; confirmar pelos intervalos entre quadros. Celular e gravação de tela costumam ser VFR. Escrever "VFR (taxa de quadros variável)" no inventário, com o fps declarado e o médio ("declara 45 fps, média de 30").
- Sem faixa de áudio, ou sem vídeo: dizer isso antes de planejar.

Comandos de cada medida, confirmação de VFR e modelo de relatório: `references/inventory.md`.

Pedido só de análise ("analise", "o que tem neste vídeo"): entregar o inventário e o conteúdo (2 ou 3 quadros olhados como imagem; no áudio, fala, música, tom ou silêncio, pelo nível medido) e parar. Não gerar arquivo de vídeo.

## 3. Fluxo de todo pedido de edição

**inventário → plano em português simples → aprovação → prévia → autoverificação → final**

1. Inventário (seção 2).
2. Plano em 4 a 8 frases sem jargão: o que será feito, o arquivo que vai sair e o que pode ficar diferente do pedido.
3. Aprovação explícita do usuário. Se ele já disse de antemão que aprova o plano, seguir e escrever "segui porque você já tinha aprovado o plano"; nunca citar uma aprovação que não aconteceu. Isso não dispensa as paradas da seção 1.
4. Prévia curta (menor lado em 720 px) quando o render final for demorado.
5. Autoverificação (seção 7) na prévia e depois no arquivo final.
6. Final: dizer os arquivos gerados, as medidas e o que não pôde ser verificado.

## 4. Arquivos de trabalho

- Saídas em `<pasta-do-vídeo>/edit/`, com nome `<base>-<operação>.<ext>` (`aula-corte.mp4`). Nome já existe: `-2`, `-3`… Nunca sobrescrever execução anterior sem pedido; usar `-n` no `ffmpeg`.
- Pasta do vídeo sem permissão de escrita: usar `./edit/` na pasta do projeto e avisar.
- Cache de transcrição: `edit/transcripts/<sha256 de 12 caracteres>-<motor>-<modelo>-<idioma>.json`.
- Ferramenta externa recebe a saída explícita em `edit/` (`auto-editor ... -o edit/...`, `scenedetect -o edit/...`).
- Caminhos sempre entre aspas no shell. Dentro do filtergraph, escapar `:` `'` `\` `,` `[` `]` no caminho (no Windows, `C\:/...`).

## 5. Copiar ou recodificar

- `-c copy` só em corte simples sem fades: é rápido e sem perda, mas o corte cai no keyframe mais próximo. Avisar a imprecisão.
- Corte preciso, fades, filtros, mudança de resolução ou de codec: recodificar.
- Muitos cortes (silêncio, transcrição): um único filtergraph (`trim`/`atrim` + `afade` + `concat`) ou intermediários com áudio PCM. Nunca juntar pedaços em AAC com `-c copy` (estalos e deriva de sincronia).

## 6. Saída compatível

```bash
ffmpeg -n -i "entrada.mp4" -c:v libx264 -crf 20 -pix_fmt yuv420p \
  -vf "scale=trunc(iw/2)*2:trunc(ih/2)*2" -c:a aac -ar 48000 \
  -colorspace bt709 -color_primaries bt709 -color_trc bt709 \
  -movflags +faststart "edit/entrada-final.mp4"
```

- `yuv420p` e dimensões pares: tocam em qualquer aparelho.
- `-movflags +faststart`: começa a tocar antes de baixar inteiro.
- BT.709 marcado na saída (`bt709` nas três marcas), para a cor não mudar no player. Origem com outra marca (`bt2020`, `smpte170m`): manter a da origem ou converter de propósito (skill `color`), nunca só trocar a etiqueta.

**VFR para CFR antes de `concat`, `xfade` e `trim`:** normalizar com `-fps_mode cfr -r 30` (ou o filtro `fps=30`). `-vsync` é obsoleto; não usar.

## 7. Verificação sem ver nem ouvir

Não há como assistir nem ouvir o resultado. Verificar por medida:

- `ffprobe` no arquivo final: duração, resolução, fps, codecs, `pix_fmt`.
- Quadros PNG em pontos-chave (`-ss T -frames:v 1 edit/verificacao/quadro-T.png`), lidos como imagem; ficam em `edit/verificacao/`, separados da entrega.
- Loudness e pico com `ebur128=peak=true`.

Dizer sempre ao usuário o que não pôde ser verificado (por exemplo: "não consigo ouvir o áudio; os números estão dentro do alvo"). Comandos e limites: `references/verification.md`.
