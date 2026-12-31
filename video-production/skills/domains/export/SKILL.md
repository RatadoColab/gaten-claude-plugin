---
name: export
description: Domain skill of the video-production plugin for the final export, read after video-base. Covers presets per destination with the date they were checked (YouTube 16:9, Shorts, Reels and TikTok 9:16, WhatsApp, presentation, master file, GIF and WebM), codecs and quality scales (libx264 CRF, libx265, libsvtav1) and hardware encoders only when a test encode works, AAC 48 kHz audio, BT.709 color tags, even dimensions and faststart, a target file size in two passes, editing proxies and a PNG thumbnail.
---

# export

Skill da exportação final. Ler depois da `video-base`: inventário, plano, aprovação, prévia, autoverificação e a pasta `edit/` continuam valendo. A pasta `edit/` fica ao lado do vídeo (`<pasta do vídeo>/edit/`), não na pasta onde o comando roda; se a pasta do vídeo não aceitar escrita, usar `./edit/` na pasta do projeto e avisar o usuário.

Regras que nunca mudam:

- **O arquivo de origem nunca muda.** A saída tem nome novo em `edit/`, nunca o da origem, e nunca sobrescreve uma saída anterior (`-2`, `-3`...).
- **O nome da origem fica no começo do nome da saída:** `edit/<base>-<destino>.mp4` (`aula-youtube.mp4`, `aula d'água: teste-youtube.mp4`). Não trocar acento, espaço, apóstrofo ou dois-pontos por outra coisa; só passar o nome do jeito certo (próxima regra).
- **Nome com caractere especial**: aspas no shell pela regra da `video-base` (seção 4: aspas simples quando o nome tem `$`, crase, `\`, `!` ou `"`), ou argumento de lista no Python, nunca colado dentro de uma string de comando. O script de `references/presets.md` recebe os caminhos como argumentos e não põe nenhum caminho dentro do filtergraph, então espaço, acento, `'` e `:` não precisam de escape. Se um filtro precisar de um caminho, seguir a regra de escape da `video-base` (seção 4).
- **Nada é instalado nem baixado sem aprovação**, nem encoder, nem biblioteca.

## 1. Escolher o preset

Pelo destino que o usuário disse. Sem destino ("exporte em MP4"), usar o preset `mp4`: H.264, mesma resolução (só corrigindo dimensões ímpares), sem mudar mais nada. Resumo (valores, fontes e a linha `Conferido em:` com a data da conferência em `references/presets.md`):

| Destino | Preset | Vídeo | Áudio |
|---|---|---|---|
| YouTube 16:9 | `youtube` | H.264 High, CRF 18, até 3840 px, GOP fechado de meio segundo, sem lista de edição | AAC 128 kbps mono, 384 estéreo |
| Shorts, Reels, TikTok 9:16 | `shorts`, `reels`, `tiktok` | 1080×1920, CRF 20 | AAC 192 kbps |
| WhatsApp | `whatsapp` | lado maior 1280 px, CRF 23 | AAC 128 kbps |
| Apresentação | `apresentacao` | até 1920 px, CRF 20 | AAC 192 kbps |
| MP4 genérico | `mp4` | mesma resolução, CRF 20 | AAC 192 kbps |
| Arquivo mestre | `mestre` | ProRes 422 HQ em `.mov` | PCM 24 bits |
| Web | `webm` | VP9 CRF 32 | Opus 128 kbps |
| Animação curta | `gif` | 12 fps, até 640 px, paleta própria | sem áudio |

Em todo MP4 e MOV: `yuv420p` (ProRes: `yuv422p10le`), dimensões pares, áudio a **48000** Hz e `-movflags +faststart` (o índice vai para o começo e o vídeo toca antes de baixar inteiro). O fps é o da origem; VFR vira CFR no destino medido pelo inventário da `video-base`, passado com `--fps` (`--fps 30`): sem essa opção, o script só tem o cabeçalho, que pode errar.

Origem quadrada no Shorts sai em 1080×1080 (o Shorts aceita quadrado). Origem horizontal, ou quadrada no Reels e no TikTok, para um destino 9:16: reenquadrar (corte centrado ou fundo desfocado) é da skill `effects`, quando estiver no router. A exportação só põe faixas pretas (`--encaixar`) se o usuário quiser assim; perguntar antes.

## 2. Exportar com o script

Gravar o script de `references/presets.md` em `.video-production-tmp/export.py`. Primeiro a prévia de 5 s, depois o final:

```bash
python3 -I .video-production-tmp/export.py "videos/aula.mp4" "videos/edit/aula-youtube-previa.mp4" --destino youtube --previa
python3 -I .video-production-tmp/export.py "videos/aula.mp4" "videos/edit/aula-youtube.mp4" --destino youtube
```

A prévia da exportação fica na resolução do final, e não com o menor lado em 720 px como na `video-base`: o que se confere é o resultado do preset. Dizer isso na resposta. Com tamanho-alvo, a prévia usa o bitrate e a resolução do final.

O script decide a cor, as dimensões, o codec e o áudio pelo `ffprobe`, e o fps pelo `--fps` ou, sem ele, pelo cabeçalho; escreve em `.video-production-tmp/export/`, confere a saída (codec, `pix_fmt`, dimensões pares, 48 kHz, marcas de cor, `moov` antes do `mdat`, duração até 0,1 s da origem, tamanho) e só então põe o arquivo no nome final. Reprovado, sai com código 1, lista cada `PROBLEMA` e deixa a cópia como `.rejeitado`. As linhas `nota:` dizem o que mudou (cor, de que lado saiu o pixel e quanto a proporção mudou, resolução reduzida, lista de edição, bitrate de áudio medido, SSIM, faixas que ficaram de fora): repetir cada uma na resposta com os números do script, sem arredondar nem inventar outra causa.

O arquivo final é sempre o último vídeo gravado em `edit/`: prévia, proxy e qualquer teste vêm antes dele.

## 3. Dimensões

Dimensões ímpares não codificam em `yuv420p`. Corrigir sem esticar:

- **cortar 1 px** (`crop`) da largura ou da altura ímpar: 1279×719 vira 1278×718. É o padrão do script, porque não reamostra a imagem;
- **ou acrescentar 1 px** (`pad`): 1279×719 vira 1280×720, quando o destino pede exatamente 720p.

Em qualquer um dos dois, a proporção muda menos de 0,5%. Dizer na resposta quanto foi cortado ou acrescentado. Nunca `scale` para "arredondar" 1 px: reamostra a imagem inteira e amacia.

Origem em `yuv444p` ou `yuv422p` vira `yuv420p`: muitos aparelhos e navegadores não tocam H.264 4:4:4. Dizer isso.

## 4. Cor

Marcar BT.709 nas três etiquetas (`-colorspace bt709 -color_primaries bt709 -color_trc bt709`, mais `setparams=colorspace=bt709:color_primaries=bt709:color_trc=bt709` no fim do filtro, porque o FFmpeg 7.1 ignora as duas últimas opções), como o YouTube recomenda para SDR. Antes de marcar:

- origem já em BT.709: só manter;
- origem **sem marca** e HD (largura ≥ 1280 ou altura > 576): marcar BT.709 sem converter os pixels, porque o player já lê HD sem marca como BT.709. É a exceção da regra de "não acrescentar marca" da `video-base`, que vale para corte e junção, não para a entrega;
- origem sem marca em SD, ou marcada BT.601 (`smpte170m`, `bt470bg`): converter com o filtro `colorspace` para BT.709 e marcar;
- HDR ou BT.2020 (`smpte2084`, `arib-std-b67`, `bt2020`): o script para; converter para SDR (`tonemap`) é da skill `color`, quando estiver no router.

Os quadros PNG de conferência podem sair com cor um pouco diferente dos da origem sem marca, porque o FFmpeg lê a origem sem marca como BT.601 e a saída como BT.709: isso é a etiqueta, não uma mudança na imagem.

## 5. Codec e qualidade

H.264 (`libx264`) é o padrão: toca em tudo. CRF menor = mais qualidade e arquivo maior; 6 pontos a mais ≈ metade do tamanho.

- `libx264`: CRF 18–23 (18 quase sem perda visível, 23 para mensagens); `-preset medium`.
- `libx265` (HEVC): CRF padrão 28, cerca de 30–50% menor que o H.264 na mesma qualidade, com `-tag:v hvc1` para tocar no Apple; nem todo navegador toca.
- `libsvtav1` (AV1): CRF ~25–35, o menor arquivo e a codificação mais lenta; o YouTube aceita, aparelhos antigos não tocam.

Encoders de hardware (`h264_nvenc`, `h264_videotoolbox`, `h264_qsv`, `h264_vaapi`) são bem mais rápidos e fazem arquivo maior na mesma qualidade. Usar só se o usuário pedir rapidez, e só depois de um teste de 1 quadro: aparecer em `ffmpeg -encoders` não quer dizer que funciona (sem placa, o `h264_nvenc` aparece e falha). `--hw` vale só para H.264 em MP4. O script testa e volta para o `libx264` quando nenhum funciona, avisando. Detalhes e parâmetros: `references/codecs.md`.

## 6. Tamanho-alvo

Pedido de tamanho máximo ("caber em 10 MB"): duas passadas com `libx264` e bitrate calculado:

> bitrate de vídeo = tamanho × 8 ÷ duração − áudio, menos 3% de margem para o contêiner

```bash
python3 -I .video-production-tmp/export.py "videos/aula.mp4" "videos/edit/aula-10mb.mp4" --destino mp4 --tamanho 10MB
```

O script conta 1 MB como 1.000.000 bytes (o arquivo cabe no limite contado em MB e em MiB), baixa o áudio para 128 kbps (64 kbps se sobrar pouco), reduz a resolução quando o bitrate não sustenta a do preset, refaz a segunda passada com 5% a menos se o arquivo passar do alvo e mede o SSIM do final contra a origem na mesma resolução (abaixo de 0,95, dizer que a perda aparece). Se o bitrate de vídeo ficar abaixo de 80 kbps, ele recusa (código 3): dizer que o tamanho é inviável com qualidade legível e oferecer um tamanho maior, um trecho menor ou menos resolução. A conta com os números do vídeo, as escolhas e os limites: `references/target-size.md`.

## 7. Proxies e miniatura

- **Proxy** (cópia leve para editar em outro programa, só se o usuário pedir): `edit/proxies/<base>-proxy.mp4`, 540 px de altura, `libx264 -preset veryfast -crf 28`, um quadro-chave a cada 15 quadros, AAC 96 kbps. Para Premiere, DaVinci ou Final Cut, ProRes Proxy em `.mov`. Comandos em `references/codecs.md`.
- **Miniatura PNG** (capa): um quadro em `edit/<base>-miniatura.png`, na resolução do vídeo (o YouTube pede pelo menos 640 px de largura, 16:9, e recomenda 3840×2160), escolhido pelo filtro `thumbnail` num trecho ou no tempo que o usuário disser. Ler o PNG como imagem antes de entregar (quadro preto ou de transição não serve).

## 8. Autoverificação e resposta

- O script já confere a saída; conferir de novo com `ffprobe` o que o destino exige e mostrar os valores na resposta: codec, perfil, `pix_fmt`, dimensões, fps, taxa de amostragem, marcas de cor, duração e tamanho em MB.
- Quadros PNG do final em `edit/verificacao/` (seção 7 da `video-base`), lidos como imagem.
- Dizer na resposta: o preset usado e a data da conferência das plataformas (`Conferido em:` de `references/presets.md`), o que mudou e por quê (as linhas `nota:`), cada recurso que ficou de fora e o que não foi verificado: como o vídeo fica depois que a plataforma recomprime, e a reprodução no aparelho do usuário.
- As especificações das plataformas mudam: se a data da conferência tiver mais de seis meses, dizer isso e sugerir conferir na página oficial.
