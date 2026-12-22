# Inventário com ffprobe

O inventário vem antes de todo plano. Ele também é a resposta inteira de um pedido "analise este vídeo".

## Medidas de cada arquivo

| Medida | Onde está | Observação |
|---|---|---|
| Duração | `format=duration` | em segundos; arredondar para o usuário (8,0 s) |
| Codec de vídeo e de áudio | `stream=codec_name` | `h264`, `hevc`, `aac`, `opus`… |
| Resolução | `stream=width,height` | **sem** a rotação: ver "Rotação" |
| Formato de pixel | `stream=pix_fmt` | fora de `yuv420p` pode não tocar em todo aparelho |
| fps | `stream=r_frame_rate,avg_frame_rate` | frações (`30000/1001` = 29,97) |
| Faixas de áudio | uma entrada `codec_type=audio` por faixa | `sample_rate`, `channels` |
| Rotação | `stream_side_data=rotation` | side data `Display Matrix` |

## Rotação (displaymatrix)

Celulares gravam o quadro deitado e marcam a rotação no side data `Display Matrix` (displaymatrix). O `ffprobe` mostra `width` e `height` como gravados; o player aplica a rotação.

```bash
ffprobe -v error -select_streams v:0 -of json \
  -show_entries stream=width,height:stream_side_data=rotation "entrada.mp4"
```

- `rotation` 90, −90 ou 270: trocar largura e altura no relatório (gravado 1280×720 → exibido 720×1280, vertical).
- `rotation` 180: mesmas dimensões, de cabeça para baixo na gravação; o player corrige.
- Sem side data: sem rotação.
- O `ffmpeg` aplica a rotação ao recodificar (padrão `autorotate`), e a saída sai sem a marca; com `-c copy`, a marca segue.
- Conferir se a marca está certa: extrair um quadro com a rotação aplicada em `.video-production-tmp/`, num único comando que cria a pasta e imprime o caminho (`mkdir -p .video-production-tmp && ffmpeg -n -ss 1 -i "entrada.mp4" -frames:v 1 ".video-production-tmp/entrada-rotacao.png" && echo "$PWD/.video-production-tmp/entrada-rotacao.png"`), e olhar com `Read`; no Git Bash, passar ao `Read` o caminho de `cygpath -w`. Apagar a pasta depois. Texto, rosto ou horizonte de lado indicam marca errada (conteúdo gravado deitado e marcado como em pé). Avisar e oferecer só trocar a marca, sem recodificar: `ffmpeg -n -display_rotation 0 -i "entrada.mp4" -c copy "edit/entrada-sem-rotacao.mp4"`.

## VFR × CFR

`r_frame_rate` diferente de `avg_frame_rate` indica VFR (taxa de quadros variável). Confirmar pelos tempos dos primeiros quadros:

```bash
ffprobe -v error -select_streams v:0 -read_intervals %+2 \
  -show_entries frame=pts_time -of csv=p=0 "entrada.mp4"
```

Intervalos diferentes entre quadros (por exemplo, 17 ms e 50 ms alternados) = VFR. Intervalos iguais = CFR. Antes de `concat`, `xfade` e `trim`, normalizar VFR para CFR, com um único fps para todas as entradas: a taxa média arredondada para o padrão mais próximo (ou a do destino), nunca a declarada quando ela difere da média; numa passada própria para um intermediário (`-fps_mode cfr -r <fps>`) ou com o filtro `fps=<fps>` no início de cada cadeia do filtergraph.

## Modelo de relatório para o usuário

Uma linha por arquivo, em português simples, com a dúvida no fim:

- `tela.mp4`: 12,4 s, H.264 1920×1080, **VFR** (taxa de quadros variável: declara 60 fps, média de 30), áudio AAC estéreo 48 kHz com fala.
- `celular.mp4`: 31,0 s, HEVC gravado em 3840×2160 com rotação de −90°, exibido em **2160×3840** (vertical), 59,94 fps CFR, áudio AAC estéreo.

Num pedido só de análise, dizer também o que há no conteúdo: 2 ou 3 quadros, extraídos em `.video-production-tmp/` (como acima) e olhados como imagem (cena, texto na tela) e o tipo de áudio pelo nível (`ebur128`, `silencedetect`): fala, música, tom constante ou silêncio. Deixar claro que o áudio foi medido, não ouvido.

Dizer também o que chama a atenção para a edição pedida (VFR antes de juntar arquivos, vertical para redes, sem áudio, marca de rotação suspeita).
