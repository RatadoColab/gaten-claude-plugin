# Overlay, picture-in-picture, logo, chroma key, vinheta e granulação

## Overlay e picture-in-picture

`overlay=X:Y` desenha a segunda entrada sobre a primeira. Na expressão, `W` e `H` são a largura e a altura do vídeo de baixo; `w` e `h`, as do de cima.

| Posição | `overlay=` |
|---|---|
| canto inferior direito, margem de 40 px | `W-w-40:H-h-40` |
| canto superior esquerdo | `40:40` |
| centro | `(W-w)/2:(H-h)/2` |

Tempo: o vídeo de cima começa no seu próprio zero. Para entrar no segundo T da base, `setpts=PTS-STARTPTS+T/TB` nele (o `PTS-STARTPTS` zera o começo, o `+T/TB` atrasa T segundos). `eof_action=pass` faz o vídeo de cima sumir quando acabar (o padrão `repeat` congela o último quadro). Para mostrar só num intervalo, `enable='between(t,2,8)'` no `overlay`.

```bash
ffmpeg -n -i "videos/base.mp4" -i "videos/camera.mp4" -filter_complex \
  "[1:v]scale=iw*0.3:-2,setpts=PTS-STARTPTS+2/TB[p];[0:v][p]overlay=W-w-40:H-h-40:eof_action=pass,format=yuv420p[v]" \
  -map "[v]" -map 0:a? -c:v libx264 -crf 18 -c:a copy ".video-production-tmp/effects/base-pip.mp4"
```

- Tamanho do PiP: 25% a 35% da largura da base. Borda: `pad=iw+8:ih+8:4:4:white` antes do `overlay`.
- Saída em `.video-production-tmp/effects/`; conferida com `ffprobe`, vai para `<pasta do vídeo>/edit/`. `-map 0:a?` não falha numa base sem áudio.
- Áudio do vídeo de cima: por padrão fica de fora (o `-map 0:a?` pega só o da base). Mixar só se o usuário pedir: `[1:a]adelay=2000:all=1[d];[0:a][d]amix=inputs=2:duration=first:normalize=0`, com o volume ajustado pela skill `audio`.
- A saída tem a duração da base (`overlay` usa o primeiro vídeo como relógio). Base mais curta que o vídeo de cima: `shortest=1` ou cortar antes.

## Logo ou imagem PNG

Um PNG é RGB. O `overlay` converte para YUV com a matriz BT.601 se ninguém disser outra coisa, e o logo sai com outra cor num vídeo HD (conferido em 2026-12-24 no FFmpeg 6.1.1: a cor `#C08060` saiu com Y=138, U=104, V=158, que é BT.601; com a conversão explícita, Y=135, U=107, V=157, o BT.709). Converter antes:

```bash
[1:v]scale=out_color_matrix=bt709:out_range=tv,format=yuva420p[logo];[0:v][logo]overlay=W-w-40:40,format=yuv420p[v]
```

O `yuva420p` mantém a transparência. Logo grande demais: `scale=<largura em px>:-1`, com a largura calculada pela da base (10% a 15% dela). Ponteiros para títulos animados e textos: skill `motion-graphics`, quando estiver no router.

## Chroma key (fundo verde ou azul)

- `chromakey=color=0x00FF00:similarity=0.15:blend=0.05`: trabalha em YUV e cria transparência onde a cor é parecida com a dada. `similarity` de 0,01 (só a cor exata) a 1 (tudo); `blend` suaviza a borda.
- `colorkey=0x00FF00:0.3:0.1`: o mesmo em RGB (outra medida de distância; às vezes recorta melhor um fundo bem iluminado).
- `despill=type=green` (ou `type=blue`): tira o reflexo verde que o fundo joga nas bordas, no cabelo e na pele. `mix` e `expand` controlam quanto.

`colorkey` e `despill` trabalham em RGB (no FFmpeg 6.1, o `despill` recebe `argb`, conferido com `-v verbose`). A conversão automática usa BT.601 e muda a cor da pessoa; a cadeia vai entre a conversão explícita, como na skill `color`:

```bash
[1:v]scale=in_color_matrix=bt709:in_range=tv,format=gbrap,colorkey=0x00FF00:0.3:0.1,despill=type=green,scale=out_color_matrix=bt709:out_range=tv,format=yuva420p[k];[0:v][k]overlay=(W-w)/2:(H-h)/2,format=yuv420p[v]
```

Com `chromakey` (YUV), o `despill` vem depois, com a mesma conversão em volta: `chromakey=...,scale=in_color_matrix=bt709:in_range=tv,format=gbrap,despill=type=green,scale=out_color_matrix=bt709:out_range=tv,format=yuva420p`.

Como acertar:

1. Ver a cor do fundo num quadro (`crop` de uma área só de fundo e `signalstats`, ou a cor lida no PNG) e usar essa cor, não `0x00FF00` às cegas.
2. Começar com `similarity` 0,1 e subir de 0,02 em 0,02 até o fundo sumir sem buracos na pessoa (roupa verde some junto: avisar).
3. Conferir quadros ampliados nas bordas, no cabelo e em movimento rápido (borrão de movimento deixa franja verde).
4. Fundo com sombra ou dobra: subir o `blend` ou dizer que a gravação limita o resultado; não há filtro que conserte iluminação ruim.

Vídeo de fundo e vídeo recortado com resoluções diferentes: escalar o recortado antes do `overlay` (`scale=-2:1080`).

## Vinheta

`vignette=angle=PI/5` escurece as bordas. `angle` maior escurece mais (`PI/4` é forte, `PI/8` é leve). `x0`/`y0` movem o centro.

## Granulação de filme

`noise=c0s=8:c0f=t`: ruído só na luma (`c0`), que varia a cada quadro (`f=t`, temporal). `c0s` de 4 (sutil) a 12 (forte); `allf=t+u` deixa o grão uniforme. Ruído nas cores (`alls`) parece defeito de sensor, não filme.

A granulação aumenta muito o tamanho do arquivo e vira blocos quando o vídeo é comprimido forte (WhatsApp, bitrate baixo): avisar, e no tamanho-alvo da skill `export` preferir granulação leve ou nenhuma.

Ordem da cadeia: correção de cor, efeitos de imagem (zoom, overlay, chroma key), vinheta, granulação, legenda queimada por último.
