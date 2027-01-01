# Inventário com ffprobe

O inventário vem antes de todo plano. Ele também é a resposta inteira de um pedido "analise este vídeo".

## Medidas de cada arquivo

| Medida | Onde está | Observação |
|---|---|---|
| Duração | `format=duration` | em segundos; arredondar para o usuário (8,0 s) |
| Codec de vídeo e de áudio | `stream=codec_name` | `h264`, `hevc`, `aac`, `opus`… |
| Transferência de cor | `stream=color_transfer` | `smpte2084` ou `arib-std-b67` é HDR: converter para SDR (skill `color`) antes de qualquer outra etapa |
| Resolução | `stream=width,height` | **sem** a rotação: ver "Rotação" |
| Formato de pixel | `stream=pix_fmt` | fora de `yuv420p` pode não tocar em todo aparelho |
| fps declarado | `stream=r_frame_rate,avg_frame_rate` | frações (`30000/1001` = 29,97); o cabeçalho pode errar: ver "VFR × CFR" |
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

Medir em todo vídeo, mesmo com `r_frame_rate` igual a `avg_frame_rate`: os dois vêm do cabeçalho, e um gravador de tela pode declarar 60 fps em ambos e entregar 28, com até 1 s sem quadro novo. Os primeiros segundos também não bastam: podem ser regulares e o resto não. O comando lê o tempo de todos os quadros, sem decodificar (num arquivo de vários GB, leva o tempo de ler o arquivo):

```bash
ffprobe -v error -select_streams v:0 -show_entries packet=pts_time -of csv=p=0 "entrada.mp4" | tr -d ',\r' \
  | LC_ALL=C sort -n | LC_ALL=C awk '
  /^-?[0-9]/ { if (n++) { d = $1 - p; ms = int(d * 1000 + 0.5); c[ms]++; s[ms] += d
                 if (n == 2 || d < lo) lo = d; if (d > hi) hi = d } else a = $1
               p = $1; next }
  NF { sem++ }
  END {
    if (sem * 50 > n) { print "quadros sem tempo: " sem " (medir com frame=best_effort_timestamp_time)"; exit }
    if (n < 3 || p <= a) { print "quadros: " n + 0 " (poucos para medir)"; exit }
    for (k in c) if (c[k] > c[m] || (c[k] == c[m] && k + 0 < m + 0)) m = k
    for (k in c) if (k - m <= 2 && m - k <= 2) { r += c[k]; t += s[k] }
    med = (n - 1) / (p - a); regular = (r >= 0.9 * (n - 1)); alvo = regular ? r / t : (med < 30 ? 30 : med)
    q = split("24000/1001 24 25 30000/1001 30 50 60000/1001 60", std, " ")
    for (i = 1; i <= q; i++) { split(std[i], f, "/"); e = f[1] / (f[2] ? f[2] : 1) - alvo; if (e < 0) e = -e
                               if (i == 1 || e < best) { best = e; dest = std[i] } }
    printf "quadros: %d; último em %.2f s; medida: %.2f fps; intervalos de %.0f a %.0f ms, %.1f%% deles em %d ms; ", n, p, med, lo * 1000, hi * 1000, 100 * r / (n - 1), m
    print (r == n - 1 ? "CFR" : "VFR, destino " dest " fps")
  }'
```

- **CFR**: todos os intervalos iguais (até 2 ms de diferença, porque MKV e WebM guardam o tempo em milissegundos).
- **VFR**: algum intervalo diferente. Poucos saltos (99% em 33 ms) são quadros perdidos, comuns em celular; intervalos espalhados são de gravação de tela, que só grava quando a tela muda. Nos dois casos, normalizar.
- **Destino**: com 90% ou mais dos intervalos iguais, é o fps desse intervalo (30 para 33,3 ms, mesmo com média de 29,6); senão, a média medida, com mínimo de 30 (a média conta os trechos parados; a rolagem e o cursor ficariam aos saltos em 24). Nos dois casos, arredondado para o padrão mais próximo.
- "quadros sem tempo": comum em AVI, que não guarda o tempo de todos os pacotes. Repetir com `frame=best_effort_timestamp_time` no lugar de `packet=pts_time` (decodifica, é mais lento); sem isso, a conta sairia errada. Se o aviso continuar, vale o cabeçalho, e o inventário diz que a taxa não foi medida.
- **Tela parada no fim**: se a duração do arquivo passa do último quadro em mais de 0,1 s, a imagem acaba antes do som. Na passada para CFR, repetir o último quadro pelo tempo que falta: `-vf "fps=<fps>,tpad=stop_mode=clone:stop_duration=<duração menos o último quadro>"` no lugar de `-fps_mode cfr -r <fps>`.
- **Largura ou altura ímpar** (comum em gravação de tela, como 1412×683): a passada em H.264 `yuv420p` para com `height not divisible by 2`. Acrescentar o corte de 1 px: `-vf "crop=trunc(iw/2)*2:trunc(ih/2)*2"`, ou o mesmo `crop` no fim da cadeia do item anterior.

Antes de `concat`, `xfade`, `trim`, velocidade, transição, zoom, estabilização e de qualquer script que corte, normalizar VFR para CFR, com um único fps para todas as entradas (o destino medido ou o que a entrega pede), numa passada própria para um intermediário (`-fps_mode cfr -r <fps>`) ou com o filtro `fps=<fps>` no início de cada cadeia do filtergraph. Depois da passada, os scripts das skills leem do intermediário o fps certo; no original, leriam o declarado.

## Modelo de relatório para o usuário

Uma linha por arquivo, em português simples, com a dúvida no fim:

- `tela.mkv`: 12,4 s, H.264 1920×1080, **VFR** (taxa de quadros variável: declara 60 fps, medida de 28,4), áudio AAC estéreo 48 kHz com fala.
- `celular.mp4`: 31,0 s, HEVC gravado em 3840×2160 com rotação de −90°, exibido em **2160×3840** (vertical), 59,94 fps CFR, áudio AAC estéreo.

Num pedido só de análise, dizer também o que há no conteúdo: 2 ou 3 quadros, extraídos em `.video-production-tmp/` (como acima) e olhados como imagem (cena, texto na tela) e o tipo de áudio pelo nível (`ebur128`, `silencedetect`): fala, música, tom constante ou silêncio. Deixar claro que o áudio foi medido, não ouvido.

Dizer também o que chama a atenção para a edição pedida (VFR antes de juntar arquivos, vertical para redes, sem áudio, marca de rotação suspeita).
