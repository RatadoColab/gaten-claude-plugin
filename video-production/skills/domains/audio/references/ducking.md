# Ducking: música baixa sob a fala

A música é **sempre um arquivo do usuário** (nunca baixar música). A fala controla o volume da música com `sidechaincompress`: quando há fala, a música cai cerca de 12 a 15 dB; nas pausas, volta.

```bash
mkdir -p .video-production-tmp
ffmpeg -nostdin -y -i "./aula.mp4" -stream_loop -1 -i "./musica.mp3" -filter_complex \
  "[0:a]aresample=48000:async=1:first_pts=0,apad,asplit[voz][chave];[1:a]volume=-12dB,afade=t=in:d=1[mus];[mus][chave]sidechaincompress=threshold=0.03:ratio=8:attack=20:release=400[duck];[voz][duck]amix=inputs=2:normalize=0:duration=first[a]" \
  -map 0:v -map "[a]" -c:v copy -ar 48000 -c:a pcm_s24le -t <duração do vídeo> .video-production-tmp/mistura.mov
python3 -I .video-production-tmp/loudnorm_2pass.py .video-production-tmp/mistura.mov "edit/aula-com-musica.mp4" --alvo -14
```

- `volume=-12dB` deixa a música abaixo da voz mesmo nas pausas; `threshold` e `ratio` dão a queda extra durante a fala.
- `-stream_loop -1` repete a música curta; `apad` completa com silêncio a voz que acaba antes da imagem, e `-t` com a duração do vídeo (`ffprobe`, em segundos) corta tudo no fim dele (com `-shortest`, uma voz mais curta cortaria a imagem); fade de saída com `afade=t=out:st=<duração-2>:d=2` antes do `sidechaincompress`.
- Sincronia: música e vídeo começam juntos; para começar depois, `adelay=<ms>|<ms>` na música.
- A mistura fica em PCM (sem perda) em `.video-production-tmp/`, e a normalização (`loudness.md`, nesta pasta) faz a única codificação AAC, como pede a regra de uma cadeia só. Apagar `.video-production-tmp/mistura.mov` depois de conferir o final.
- `./` antes de cada arquivo: um nome com `:` ou começado por `-` não vira protocolo nem opção do FFmpeg.

## Conferir a queda

Medir o loudness momentâneo da música sozinha e da mistura num trecho com fala e num trecho de pausa (`ebur128` com `-ss`/`-t`, ou `astats` por trecho). A queda durante a fala deve ficar entre 12 e 15 dB; dizer o valor medido.
