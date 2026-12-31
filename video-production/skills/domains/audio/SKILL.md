---
name: audio
description: Domain skill of the video-production plugin for the sound of a video, read after video-base. Covers two-pass loudnorm with -ar 48000 after the filter, loudness targets per destination (social and YouTube -14 LUFS, podcast -16 stereo and -19 mono, TV -23 EBU R128, true peak aimed at -1.5 dBTP and accepted up to -1.0), speech noise reduction (afftdn, arnndn only with a model file), high-pass and compression, music ducking with sidechaincompress, fades and sync, and measuring the final file with ebur128.
---

# audio

Skill do som do vídeo. Ler depois da `video-base`: inventário, plano, aprovação, prévia, autoverificação e a pasta `edit/` continuam valendo. A pasta `edit/` fica ao lado do vídeo (`<pasta do vídeo>/edit/`), não na pasta onde o comando roda.

Três regras que nunca mudam:

- **Medir no arquivo final**, com `ebur128=peak=true`, e dizer os números ao usuário. Medição da prévia ou do intermediário não vale.
- **`-ar 48000` depois do `loudnorm`**, sempre: o filtro entrega 192 kHz.
- **Nada é baixado sem aprovação**, nem modelo de redução de ruído nem música. A música é sempre um arquivo do usuário.

## 1. Inventário do áudio

Antes de mexer, com o `ffprobe` da `video-base`: quantas faixas de áudio, codec, taxa (Hz), canais (mono ou estéreo). Sem faixa de áudio, dizer isso e parar (não há o que normalizar). Mais de uma faixa: perguntar qual, ou tratar a primeira (`0:a:0`) dizendo isso.

Medir o ponto de partida:

```bash
ffmpeg -nostdin -hide_banner -nostats -i "./aula.mp4" -map 0:a:0 -af ebur128=peak=true -f null - 2>&1 | sed -n '/Summary:/,$p'
```

O `./` antes do nome vale para todo arquivo passado ao FFmpeg (um nome com `:`, como `aula: parte 1.mp4`, viraria protocolo). `I:` é o loudness integrado (LUFS); `Peak:` em `True peak` é o pico verdadeiro (dBTP); `LRA:` é a variação. Abaixo de -70 LUFS o áudio está praticamente mudo: avisar em vez de normalizar.

## 2. Alvo por destino

| Destino | Alvo |
|---|---|
| Instagram, TikTok, Reels, Shorts, YouTube | -14 LUFS |
| Podcast estéreo | -16 LUFS |
| Podcast mono | -19 LUFS |
| TV (EBU R128) | -23 LUFS |

Em todos, o pico verdadeiro é **mirado em -1,5 dBTP** (o AAC sobe o pico alguns décimos) e **aceito até -1,0 dBTP** medido no arquivo final; o loudness final fica a até 1 LU do alvo. Destino não dito: perguntar, ou usar -14 LUFS e dizer isso. Detalhes e fontes: `references/loudness.md`.

## 3. Normalizar: `loudnorm` em duas passadas

Uma passada só é o modo dinâmico, que erra o começo e mexe na dinâmica. Duas passadas: medir, depois aplicar o ganho com os valores medidos (`linear=true`). Usar o script de `references/loudness.md` (gravar em `.video-production-tmp/`):

```bash
python3 -I .video-production-tmp/loudnorm_2pass.py "./aula.mp4" "edit/aula-instagram.mp4" --alvo -14
```

O script copia o vídeo, codifica o áudio em AAC 48 kHz, refaz os tempos do áudio depois do `loudnorm` (`asetpts`: no FFmpeg 6.1 o `loudnorm` deixou um salto de 0,1 s que tira o áudio de sincronia), mede o arquivo final com `ebur128=peak=true`, confere taxa e sincronia e diz `OK` ou `PROBLEMA` (reprovado, o arquivo fica em `.video-production-tmp/`). Se avisar que o `loudnorm` usou o modo dinâmico, a dinâmica foi comprimida: dizer isso. Se avisar que há outras faixas de áudio, dizer que só uma entrou na saída. Nome da saída: `<base>-<destino>.mp4` em `edit/` (D-15). Se der `PROBLEMA`, não entregar sem dizer o número medido e o motivo provável (por exemplo, dinâmica grande demais para o ganho linear: oferecer um compressor antes).

## 4. Limpeza da fala

Só quando o usuário pede ou o diagnóstico mostra ruído (`references/denoise.md`). Pedido só de ruído não muda o volume: sem pedido, não normalizar, e comparar antes e depois no mesmo nível. Se o áudio não parece ter fala (nível constante, como um tom), dizer isso, porque o redutor trabalha diferente sem voz.

1. `highpass=f=80` contra ronco e vento;
2. redução de ruído: **`arnndn`** só se existe um arquivo de modelo (`.rnnn`) na máquina; o filtro na lista não basta. Sem modelo, **`afftdn`** (`afftdn=nr=12:nf=-30`) e dizer ao usuário que o `arnndn` ficou de fora por falta do modelo, oferecendo o download para ele aprovar;
3. compressor (`acompressor`) se o volume da fala varia muito;
4. normalização só se foi pedida, passando a cadeia em `--filtros` do script; sem pedido, o comando sem normalização de `references/denoise.md`.

Procurar o modelo sem chamar o FFmpeg:

```bash
find ~/.cache/video-production/models -name '*.rnnn' 2>/dev/null | head -n 1
```

Não chamar `ffmpeg -h filter=arnndn` nem o filtro sem o modelo. Medir o chão de ruído antes e depois (`astats`, `references/denoise.md`) e dizer os dois números.

## 5. Música e ducking

Música do usuário sob a fala, com `sidechaincompress`: a fala abaixa a música cerca de 12 a 15 dB enquanto fala e solta nas pausas. Fades de entrada e saída na música, sincronia pelo começo (ou `adelay`), corte no fim do vídeo. Comando completo e como medir a queda: `references/ducking.md`. A mistura sai em PCM em `.video-production-tmp/` e a normalização (seção 3) faz a única codificação AAC.

## 6. Cadeia e ordem

- Uma cadeia de áudio só, nesta ordem: passa-alta, redução de ruído, compressor, mistura com música (ducking), `loudnorm`, `-ar 48000` e o encoder.
- O vídeo é copiado (`-c:v copy`) quando só o som muda. Se outra skill também recodifica o vídeo (legenda, cor, reenquadramento), o áudio desta skill entra no mesmo comando final, sem uma segunda codificação AAC.
- Muitos cortes com fades de áudio são da `cutting` (D-13); esta skill não junta pedaços em AAC.

## 7. Autoverificação e resposta

- Medir o arquivo final com `ebur128=peak=true`: loudness integrado, pico verdadeiro e LRA, e conferir 48000 Hz no `ffprobe`.
- Conferir a sincronia: som e imagem começam e terminam com a mesma diferença da origem (até 0,05 s) e nenhum salto entre pacotes de áudio (`ffprobe -select_streams a:0 -show_entries packet=pts_time`). Todo comando que usa `loudnorm` fora do script leva `aresample=48000,asetpts=N/SR/TB+STARTPTS` depois dele.
- Dizer na resposta: destino e alvo, número antes e depois, pico, taxa, e cada recurso que ficou de fora (por exemplo, `arnndn` sem modelo).
- Dizer o que não foi verificado: a avaliação de ouvido (voz natural, sem artefato do redutor de ruído, música no volume certo) fica com o usuário.
- O arquivo de origem nunca muda; tudo vai para `edit/`.
