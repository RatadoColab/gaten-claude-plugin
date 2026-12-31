# Pillow: título como PNG e overlay

Usar quando o FFmpeg não tem `drawtext` (compilado sem libfreetype) ou quando o texto tem cor. O script de `drawtext.md`, nesta pasta, já faz isso sozinho (`--motor auto`) ou a pedido (`--motor pillow`); esta página explica o que ele faz, para os casos fora dele.

## Conferir e instalar

`python3 -I -c 'import os, site, sys; sys.path += [p for p in [site.getusersitepackages()] + os.environ.get("PYTHONPATH", "").split(os.pathsep) if os.path.isabs(p)]; import PIL; print(PIL.__version__)'`. Sem Pillow, mostrar o comando do sistema e esperar a aprovação: Ubuntu e Debian, `sudo apt install python3-pil`; macOS com o Python do Homebrew, `brew install pillow`; Windows, `cd ~ && python -m pip install Pillow` (fora da pasta do projeto, de onde o Python carregaria um `pip.py`). O `pip` do sistema é recusado no Ubuntu 24.04, no Debian 12 ou mais novo e no Homebrew. Sem Pillow e sem `drawtext`, não há como desenhar texto: dizer isso e parar.

## O que a imagem precisa ter

- RGBA com fundo transparente, do tamanho do bloco de texto (não do quadro inteiro): o `geq` da animação calcula cada pixel, e um PNG de quadro inteiro deixa o render lento.
- Contorno (tamanho ÷ 18; preto em texto claro, branco em texto escuro) e sombra leve sobre vídeo; no cartão de cor lisa, nenhum dos dois.
- Texto desenhado pela linha de base (`anchor='ms'`), com `ImageFont.truetype(<arquivo da fonte>, <px>)`; a largura vem de `font.getlength(texto)`, então dá para saber antes se cabe.

## Cor

O PNG é RGB. Converter para YUV com a matriz do vídeo antes do `overlay`, senão o FFmpeg usa BT.601 e a cor do texto muda num vídeo HD: `scale=out_color_matrix=bt709:out_range=tv,format=yuva420p`. Vídeo SD com marca `smpte170m` ou `bt470bg`: `bt601`.

O `drawtext` do FFmpeg 6.1 também desenha em BT.601 e não tem opção de matriz (conferido em 2026-12-25: `#C08060` sai Y=139, U=104, V=158; em BT.709 seria 135, 107, 157). Em branco, preto e cinza não há diferença; por isso texto colorido vai para o Pillow.

## Animar o PNG

O filtro `fade` com `alpha=1` é linear. Para o easing cúbico, multiplicar a transparência no `geq` e mover no `overlay` (`T` no `geq`, `t` no `overlay`; aqui a entrada começa em 0,5 s):

```bash
ffmpeg -n -i "videos/aula.mp4" -loop 1 -framerate 30 -t 4 -i "videos/edit/titulo.png" -filter_complex \
  "[1:v]scale=out_color_matrix=bt709:out_range=tv,format=yuva420p,setpts=PTS-STARTPTS+0.5/TB,geq=lum='lum(X,Y)':cb='cb(X,Y)':cr='cr(X,Y)':a='alpha(X,Y)*(1-pow(1-clip((T-0.5)/0.6,0,1),3))'[p];[0:v][p]overlay=x=(W-w)/2:y='(H-h)/2+40*pow(1-clip((t-0.5)/0.6,0,1),3)':eof_action=pass,format=yuv420p[v]" \
  -map "[v]" -map 0:a? -c:v libx264 -crf 18 -c:a copy ".video-production-tmp/motion-graphics/aula-titulo.mp4"
```

`-framerate` igual ao fps do vídeo; `-t` é o tempo do texto na tela, e o `eof_action=pass` o tira depois.
