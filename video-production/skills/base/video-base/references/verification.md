# Verificação sem ver nem ouvir

O Claude não assiste nem ouve o resultado. Toda afirmação sobre o arquivo final vem de uma medida. O que não puder ser medido é dito ao usuário.

## O que medir no arquivo final

| O quê | Comando | Esperado |
|---|---|---|
| Duração, resolução, fps, codecs | `ffprobe -v error -of json -show_format -show_streams "edit/saida.mp4"` | o que o plano prometeu |
| Formato de pixel e dimensões pares | mesmo `ffprobe` | `yuv420p`, largura e altura pares |
| Início rápido (MP4) | `-movflags +faststart` no comando; o átomo `moov` antes de `mdat` | presente para web e redes |
| Marcação de cor | `stream=color_space,color_primaries,color_transfer` | `bt709` |
| Loudness e pico verdadeiro | `ebur128=peak=true` (abaixo) | alvo do destino (skill `audio`) |
| Imagem em pontos-chave | quadros PNG (abaixo), lidos como imagem | corte, texto e enquadramento no lugar |

```bash
ffmpeg -nostats -i "edit/saida.mp4" -map 0:a:0 -af ebur128=peak=true -f null - 2>&1 \
  | sed -n -e '/Summary:/,$p' -e '/Error\|matches no streams\|Invalid/p'
ffmpeg -n -ss 2.5 -i "edit/saida.mp4" -frames:v 1 "edit/verificacao/saida-2.5.png"
```

Saída vazia ou com erro: conferir com `ffprobe` se há faixa de áudio e dizer "sem áudio" em vez de um número. O resumo do `ebur128` (a partir da linha `Summary:`; no FFmpeg 7 e mais novo, outras linhas vêm depois dele) traz `I:` (loudness integrado, LUFS) e `Peak:` (pico verdadeiro, dBFS).

## Onde tirar quadros

- Logo depois de cada corte ou junção, e no primeiro e no último segundo.
- No meio de um texto ou legenda queimada (conferir se apareceu e se cabe).
- Em vídeo reenquadrado, um quadro com o assunto principal.

Quadros de verificação ficam em `edit/verificacao/` (criar a pasta antes), com o nome `<base do arquivo conferido>-<tempo>.png`, separados do arquivo entregue, e são citados na resposta. Prévia e final nunca dividem nome de quadro. Com `-n`, o FFmpeg não regrava um arquivo que já existe e sai com 0 (mensagem `already exists. Exiting.`): conferir a mensagem e dar nome novo, senão o quadro lido é o antigo. Um novo render, depois de uma correção, também ganha nome novo (`-2`, `-3`).

Quadros do inventário e de um pedido só de análise, antes de qualquer aprovação, vão para `.video-production-tmp/` na pasta de trabalho, não para `edit/`, e a pasta é apagada depois.

## O que dizer ao usuário

- As medidas, com o alvo ao lado ("−14,2 LUFS, alvo −14").
- O que não foi verificado: "não consigo ouvir o áudio; os números estão dentro do alvo", "não vi o vídeo tocando; conferi 6 quadros".
- Se uma medida saiu fora do alvo, dizer qual, corrigir e medir de novo.
