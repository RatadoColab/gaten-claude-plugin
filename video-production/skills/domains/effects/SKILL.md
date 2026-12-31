---
name: effects
description: Domain skill of the video-production plugin for effects, read after video-base. Covers transitions between clips with xfade (same resolution, pixel format, fps and timebase first; offset = sum of the previous durations minus the transitions) and acrossfade, overlay and picture-in-picture with setpts, chroma key (chromakey or colorkey, despill), zoom and Ken Burns with zoompan, speed changes with setpts and chained atempo, reframing 16:9 to 9:16 (centered crop or blurred background), hiding personal data with drawbox fill or pixelize (never delogo or a light blur), vignette and film grain.
---

# effects

Skill dos efeitos. Ler depois da `video-base`: inventário, plano, aprovação, prévia, autoverificação e a pasta `edit/` continuam valendo. A pasta `edit/` fica ao lado do vídeo (`<pasta do vídeo>/edit/`), não na pasta onde o comando roda.

Regras que nunca mudam:

- **O arquivo de origem nunca muda.** Os scripts desta skill gravam primeiro em `.video-production-tmp/effects/` e só movem para o nome final em `edit/` depois de conferir dimensões e duração. Nome que já existe: `-2`, `-3`.
- **Dados pessoais escondidos de verdade**: `drawbox=t=fill` ou pixelização com blocos grandes. **Nunca `delogo`** (ele interpola os pixels vizinhos e deixa o contorno do texto) **nem desfoque leve** (texto e rosto continuam reconhecíveis, e um desfoque fraco pode ser revertido).
- **Legenda queimada é sempre a última coisa desenhada**: efeitos, overlays e reenquadramento vêm antes, e a skill `captions` recebe a largura e a altura do quadro final (num vídeo reenquadrado para o Reels, 1080×1920).
- **Nada é instalado nem baixado sem aprovação**, nem fundo, música ou imagem "de exemplo".

Todos os scripts ficam nas referências: gravar em `.video-production-tmp/<nome>.py` e rodar com `python3 -I`. Os caminhos entram como argumentos, nunca dentro do filtergraph, então espaço, acento, apóstrofo e dois-pontos no nome funcionam. Cada script imprime `saída:`, as medidas, linhas `nota:`, linhas `quadro:` (PNG de conferência que ele mesmo grava em `edit/verificacao/`, com nomes fixos) e `OK`; com problema, `PROBLEMA:` ou `ERRO:` e código diferente de 0, e nada vai para `edit/`.

## 1. Transições entre clipes

`xfade` (vídeo) e `acrossfade` (áudio) exigem entradas iguais: mesma resolução, formato de pixel, fps e timebase. Diferente, o FFmpeg para com `First input link main parameters (size 1920x1080) do not match the corresponding second input link xfade parameters (size 1080x1920)`. Antes do `xfade`, cada entrada passa por `fps=<um fps só>:start_time=0` (sem `setpts`, que apagaria o atraso entre som e imagem), `scale` + `pad` (ou corte, ou fundo desfocado) até a resolução de destino, `setsar=1`, `format=yuv420p` e `settb=AVTB`.

O `offset` de cada transição é o tempo, na saída, em que ela começa: **soma das durações anteriores − transições anteriores − duração desta**. Dois clipes de 10 s com 1 s de transição: `offset=9`, e o resultado tem 10 + 10 − 1 = 19 s. Três clipes de 10 s: 9 e 18, total 28 s. O `acrossfade` sobrepõe o mesmo segundo no áudio, então som e imagem terminam juntos.

```bash
python3 -I .video-production-tmp/join.py "videos/edit/final.mp4" "videos/a.mp4" "videos/b.mp4" \
  --transicao fade --duracao 1 --previa
```

O script de `references/transitions.md` faz tudo isso: resolução de destino é a do primeiro clipe (ou `--formato 1080x1920`); o clipe com outra proporção entra inteiro com barras (`--encaixe barras`, padrão), com fundo desfocado (`desfoque`) ou cortado (`corte`); fps é o mais comum entre as entradas, arredondado para o padrão; áudio em 48 kHz, cortado na duração do vídeo de cada clipe (senão o atraso do AAC se acumula), e clipe sem áudio ganha silêncio. A linha `nota: igualados antes do xfade:` diz tudo o que foi igualado (resolução, fps, `yuv420p`, SAR, timebase, áudio): repassar ao usuário.

- Transições: `fade` (padrão, a mais segura), `dissolve`, `fadeblack`, `wipeleft`, `slideleft`, `circleopen` e as outras de `ffmpeg -h filter=xfade`. Duração de 0,5 a 1 s; o clipe precisa ser mais longo que a transição (o do meio, mais que duas).
- Proporções diferentes (horizontal + vertical): dizer no plano qual formato fica e como o outro entra. Sem pedido, o do primeiro clipe, com barras: na junção, barras são o padrão de propósito, porque não perdem nada da imagem nem inventam fundo; o fundo desfocado e o corte ficam como opção na resposta.
- Juntar **sem** transição é da skill `cutting`.

## 2. Overlay, picture-in-picture e logo

`overlay` põe uma imagem ou vídeo sobre outro. Para um vídeo pequeno entrar no segundo T: `setpts=PTS-STARTPTS+T/TB` na entrada de cima, e `eof_action=pass` para ele sumir quando acabar.

```bash
ffmpeg -n -i "videos/base.mp4" -i "videos/camera.mp4" -filter_complex \
  "[1:v]scale=iw*0.3:-2,setpts=PTS-STARTPTS+2/TB[p];[0:v][p]overlay=W-w-40:H-h-40:eof_action=pass,format=yuv420p[v]" \
  -map "[v]" -map 0:a? -c:v libx264 -crf 18 -c:a copy ".video-production-tmp/effects/base-pip.mp4"
```

O comando grava em `.video-production-tmp/effects/`; conferido com `ffprobe`, mover para `<pasta do vídeo>/edit/` (`videos/edit/base-pip.mp4`). Logo PNG: converter para YUV com a matriz BT.709 antes do `overlay` (`scale=out_color_matrix=bt709:out_range=tv,format=yuva420p`), senão a cor do logo muda. Áudio do vídeo de cima: mixar só se o usuário pedir. Detalhes, posição em cantos e margens: `references/overlay-key.md`.

## 3. Chroma key (fundo verde)

- `chromakey=color=0x00FF00:similarity=0.15:blend=0.05` trabalha em YUV; `colorkey` faz o mesmo em RGB. Começar com `similarity` baixo e subir até o fundo sumir sem comer o objeto.
- `despill=type=green` (ou `blue`) tira o reflexo verde das bordas e da pele. Ele trabalha em RGB: a cadeia vai entre `scale=in_color_matrix=bt709:in_range=tv,format=gbrap,` e `,scale=out_color_matrix=bt709:out_range=tv,format=yuva420p`, senão o FFmpeg converte em BT.601 e a pele muda de cor.
- Conferir num quadro com cabelo e bordas, ampliado. Cadeia completa e o que fazer com fundo irregular: `references/overlay-key.md`.

## 4. Zoom e Ken Burns

`zoompan` sempre com `s` (tamanho de saída), `fps` e `d` (quadros por entrada) explícitos; sem eles, a saída sai em 1280×720 e 25 fps. Antes, cortar na proporção de `s` (o `zoompan` estica sem guardar a proporção) e ampliar (`scale=3840:2160` para sair em 1920×1080), para o recorte andar em passos menores que um pixel e não tremer. Num vídeo, `d=1`, a expressão pelo número do quadro (`z='min(1+0.001*in,1.3)'`) e `fps` igual ao da origem, senão imagem e som saem de sincronia; numa foto, `d` = segundos × fps. `scale` com `eval=frame` e `crop` não centra o zoom no FFmpeg 6.1. Exemplos: `references/reframe.md`.

## 5. Velocidade

`setpts=PTS/4` acelera a imagem 4 vezes e `atempo` acelera o som sem mudar o tom. O `atempo` vai de 0,5 a 100, mas acima de 2 ele pula amostras: **encadear elos entre 0,5 e 2** (4× = `atempo=2,atempo=2`; 0,25× = `atempo=0.5,atempo=0.5`). Depois do `setpts`, `fps=<fps da origem>` para a saída ficar com o fps de antes.

```bash
python3 -I .video-production-tmp/speed.py "videos/aula.mp4" "videos/edit/aula-4x.mp4" 4
```

O script de `references/speed.md` monta a cadeia, aceita um trecho (`--inicio 2 --fim 6`, o resto fica igual) e confere a duração: 10 s a 4× dá 2,5 s. Dizer na resposta a cadeia de `atempo` usada. Câmera lenta repete quadros; para suavizar, `minterpolate` (skill `quality`). Legenda depois de mudar a velocidade do vídeo inteiro ou juntar vídeos: refazer os tempos da transcrição (`${CLAUDE_PLUGIN_ROOT}/skills/domains/transcription/references/retime.md`); só um trecho acelerado: transcrever o resultado.

## 6. Reenquadrar para vertical (9:16)

Da horizontal 16:9 para o Reels, Shorts ou TikTok (1080×1920), duas formas:

- **corte centrado** (padrão): escala até a altura de 1920 e corta 1080 de largura; fica cerca de 32% da imagem. `--centro 0.3` desloca o corte para quem está à esquerda.
- **fundo desfocado**: a imagem inteira no meio, sobre uma cópia ampliada e desfocada dela. Melhor quando há texto ou gente nas bordas.

```bash
python3 -I .video-production-tmp/reframe.py "videos/aula.mp4" "videos/edit/aula-vertical.mp4" --modo corte
```

Olhar 3 quadros da origem antes de escolher: rosto ou texto fora do terço central pede `--centro` ou o fundo desfocado. A duração não muda; o áudio é copiado quando o contêiner aceita. Outros formatos: `--formato 1:1`, `4:5`, `16:9`. Script e escolhas: `references/reframe.md`. As faixas pretas são da skill `export` (`--encaixar`), só se o usuário quiser.

## 7. Ocultar dados pessoais

Placa, documento, tela com e-mail, crachá, rosto de quem não autorizou: olhar quadros do trecho (início, meio e fim) para achar a área, em pixels da imagem exibida. Sem a posição dita pelo usuário ("o canto superior esquerdo"), cobrir o que se vê nesse canto com margem e dizer qual área foi.

```bash
python3 -I .video-production-tmp/hide.py "videos/aula.mp4" "videos/edit/aula-oculto.mp4" --area 0,0,140,60 --modo caixa
```

- `--modo caixa` (padrão): `drawbox=t=fill`, tarja opaca. A melhor para texto e números.
- `--modo pixel`: `pixelize` só na área, com blocos do lado menor ÷ 5, nunca menos de 16 px (o script recusa menor). Sem o filtro `pixelize`, o script faz o mesmo com `scale` e `flags=neighbor`.
- `--inicio`/`--fim` limita ao trecho; `--area` pode se repetir. A área tem margem de 12 px.
- Conferir quadros do final no começo, no meio e no fim do trecho, ampliados: nada legível. Se o dado se move, a área fixa não acompanha: dizer isso e oferecer uma área maior ou cortar o trecho. O áudio (nome falado) não é escondido por isso; os metadados da origem (GPS, autor) não passam para a saída.

Detalhes: `references/privacy.md`.

## 8. Vinheta e granulação

- Vinheta: `vignette=angle=PI/5` (ângulo maior escurece mais as bordas; `PI/4` é forte).
- Granulação de filme: `noise=c0s=8:c0f=t` (só na luma, variando no tempo; ruído nas cores parece defeito digital). De 4 a 12.
- Os dois no fim da cadeia de imagem, antes da legenda e do encoder. Num vídeo que será comprimido forte (WhatsApp), a granulação vira blocos: avisar.

## 9. Saída, autoverificação e resposta

- Uma recodificação só: efeitos na mesma cadeia, `libx264 -crf 18`, `yuv420p`, `-fps_mode passthrough` quando o fps não muda, áudio copiado quando o contêiner aceita (PCM de câmera vira AAC 48 kHz em MP4), faixas de legenda ou dados que ficam de fora avisadas. Marcas de cor: as da origem; origem sem marca continua sem marca (regra da `video-base`).
- Prévia antes do final, com `--previa` (lado menor em 720): no `reframe.py` e no `hide.py`, 5 s a partir de `--inicio`; no `join.py` e no `speed.py`, o resultado inteiro. Prévia e final ficam em `edit/` com nomes diferentes (`-previa`); dizer qual é qual. O final é o último vídeo gravado em `edit/`.
- Conferir com `ffprobe` (dimensões, duração, fps) e ler como imagem os PNG das linhas `quadro:` (o script já grava nos pontos do efeito: em volta de cada transição, dentro da área escondida, a 10%, 50% e 90%). Sem script (overlay, chroma key, zoom), extrair os quadros à mão para `edit/verificacao/`.
- Dizer na resposta: o que foi feito e com que filtro (`xfade` e `acrossfade`, cadeia de `atempo`, área escondida), as medidas de antes e depois, cada recurso que ficou de fora e o que não foi verificado. Ressalvas que vão sempre, conforme o efeito:
  - transição: o que foi igualado; o som da mistura não foi ouvido, só medido;
  - vertical: quanto da imagem ficou (corte) ou como entrou (fundo desfocado); a interface do app não foi testada;
  - velocidade: a cadeia de `atempo`; o som acelerado não foi ouvido;
  - ocultação: a área (posição e tamanho, com a margem); o áudio, os metadados e um dado que se mova para fora da área não são escondidos.
