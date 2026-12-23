# Ducking: música baixa sob a fala

A música é **sempre um arquivo do usuário** (nunca baixar música). A fala controla o volume da música com `sidechaincompress`: quando há fala, a música cai cerca de 12 a 15 dB; nas pausas, volta.

```bash
ffmpeg -nostdin -n -i "aula.mp4" -stream_loop -1 -i "musica.mp3" -filter_complex \
  "[0:a]asplit[voz][chave];[1:a]volume=-12dB,afade=t=in:d=1[mus];[mus][chave]sidechaincompress=threshold=0.03:ratio=8:attack=20:release=400[duck];[voz][duck]amix=inputs=2:normalize=0:duration=first[a]" \
  -map 0:v -map "[a]" -c:v copy -ar 48000 -c:a aac -b:a 192k -shortest "edit/aula-com-musica.mp4"
```

- `volume=-12dB` deixa a música abaixo da voz mesmo nas pausas; `threshold` e `ratio` dão a queda extra durante a fala.
- `-stream_loop -1` repete a música curta; `duration=first` e `-shortest` cortam no fim do vídeo; fade de saída com `afade=t=out:st=<duração-2>:d=2` antes do `sidechaincompress`.
- Sincronia: música e vídeo começam juntos; para começar depois, `adelay=<ms>|<ms>` na música.
- Depois do ducking, normalizar o resultado (`loudness.md`, nesta pasta).

## Conferir a queda

Medir o loudness momentâneo da música sozinha e da mistura num trecho com fala e num trecho de pausa (`ebur128` com `-ss`/`-t`, ou `astats` por trecho). A queda durante a fala deve ficar entre 12 e 15 dB; dizer o valor medido.
