# Codecs, qualidade e encoders

## Escolha pela lista de encoders (D-11)

Decidir pelo que o FFmpeg tem, nunca pela versão:

```bash
ffmpeg -hide_banner -encoders | awk '{print $2}' | grep -E '^(libx264|libx265|libsvtav1|h264_nvenc|h264_videotoolbox|h264_qsv|h264_vaapi)$'
```

Sem `libx265` ou `libsvtav1`, o pedido de HEVC ou AV1 cai para `libx264`, e a resposta diz qual recurso ficou de fora e por quê (compilação do FFmpeg sem a biblioteca). Sem `libx264` (raro; algumas compilações "livres"), usar `libopenh264` se existir, com o aviso de qualidade menor, ou mostrar como instalar um FFmpeg completo (a `video-base` mostra; nada é instalado sem aprovação).

## Escalas de qualidade (software)

| Encoder | Escala | Faixa útil | Padrão | Observação |
|---|---|---|---|---|
| `libx264` (H.264) | CRF 0–51 | 18–23 | 18 (YouTube), 20 (geral), 23 (mensagem) | toca em tudo; `-preset medium`, `-profile:v high` |
| `libx265` (HEVC) | CRF 0–51 | 24–30 | 28 | cerca de 30–50% menor que o H.264 na mesma qualidade; `-tag:v hvc1` para o Apple tocar; navegador nem sempre toca |
| `libsvtav1` (AV1) | CRF 0–63 | 25–35 | 30 | o menor arquivo; `-preset 8` (0 lento, 13 rápido); aparelho antigo não decodifica |
| `libvpx-vp9` (VP9, WebM) | CRF 0–63 com `-b:v 0` | 28–36 | 32 | web; `-row-mt 1` usa mais núcleos |

Regra prática: no `libx264`, 6 pontos de CRF ≈ dobro ou metade do tamanho. CRF é qualidade constante, não tamanho constante: um vídeo com muito movimento sai maior no mesmo CRF. Para tamanho previsível, usar o tamanho-alvo (`target-size.md`, nesta pasta).

`-preset` troca tempo por tamanho, não por qualidade visível: `slow` faz arquivo uns 5–10% menor que `medium` no mesmo CRF e leva cerca do dobro do tempo. `veryfast` só para proxy.

## Encoders de hardware

| Encoder | Onde | Qualidade |
|---|---|---|
| `h264_nvenc` / `hevc_nvenc` | placa NVIDIA | `-preset p5 -rc vbr -cq 21 -b:v 0` |
| `h264_videotoolbox` / `hevc_videotoolbox` | Mac | `-q:v 60` (Apple Silicon; 1–100, maior é melhor) ou `-b:v` |
| `h264_qsv` | Intel Quick Sync | `-global_quality 21` |
| `h264_vaapi` | Linux com VA-API (Intel, AMD) | precisa de `-vaapi_device /dev/dri/renderD128` e `-vf format=nv12,hwupload`; o script não usa, fazer à mão |
| `h264_amf` | placa AMD no Windows | conferir as opções com `ffmpeg -h encoder=h264_amf` |

São de 3 a 10 vezes mais rápidos e fazem arquivo maior na mesma qualidade visual; não servem para tamanho-alvo exato. Usar só quando o usuário pedir rapidez ou o vídeo for longo, e sempre testar antes, porque aparecer na lista não quer dizer que funciona (sem placa ou sem driver, o encoder aparece e falha):

```bash
ffmpeg -v error -f lavfi -i color=s=256x256:d=0.1 -frames:v 1 -c:v h264_nvenc -f null - && echo funciona
```

## Áudio

- AAC-LC a **48000** Hz em todo MP4 (`-c:a aac -b:a 192k -ar 48000`): é o que as plataformas pedem e evita reamostragem na plataforma. Estéreo 192 kbps nas redes, 128 kbps no WhatsApp, 96 kbps em proxy; no YouTube, 128 kbps em mono, 384 em estéreo e 512 em 5.1. Mono nos outros destinos: metade do bitrate de estéreo, e nunca `192k`: a essa taxa, o AAC do FFmpeg 9.1 trava quando o som mono vem depois de silêncio (conferido em 2027-01-01). O AAC do FFmpeg não passa de cerca de 288 kbps num canal só e gasta menos que o pedido num som simples (tom, silêncio): dizer o bitrate medido, não o pedido.
- Opus no WebM, PCM 24 bits (`pcm_s24le`) no mestre.
- Áudio já em AAC 48 kHz e nenhum filtro de áudio: copiar (`-c:a copy`) também serve e evita uma geração de perda; o script recodifica sempre, para o bitrate ficar o do preset.
- Volume: a exportação não normaliza. Pedido de "volume certo para o YouTube" é da skill `audio` (−14 LUFS), antes da exportação.

## Proxies

Cópias leves para editar sem travar, na mesma duração e fps da origem, em `edit/proxies/`:

```bash
mkdir -p "videos/edit/proxies"
ffmpeg -n -i "videos/aula.mp4" -vf "scale=-2:540" -c:v libx264 -preset veryfast -crf 28 -g 15 -pix_fmt yuv420p -c:a aac -b:a 96k -ar 48000 "videos/edit/proxies/aula-proxy.mp4"
```

Para Premiere, DaVinci Resolve ou Final Cut, ProRes Proxy, que corta sem esforço: `-c:v prores_ks -profile:v 0 -vf "scale=-2:540" -c:a pcm_s16le` em `.mov`. O programa de edição liga o proxy à origem pelo nome e pela duração: manter o nome da origem e não cortar nada.

## Miniatura

```bash
mkdir -p "videos/edit"
ffmpeg -n -ss 12 -i "videos/aula.mp4" -vf "thumbnail=n=90" -frames:v 1 "videos/edit/aula-miniatura.png"
```

`thumbnail=n=90` escolhe, entre os 90 quadros a partir de `-ss`, o mais representativo (menos parecido com quadro de transição). Sem tempo dito pelo usuário, tentar perto de 10% e de 50% da duração e ler os PNG como imagem antes de escolher. Para o YouTube: 16:9 (9:16 nos Shorts), pelo menos 640 px de largura; o PNG na resolução do vídeo já serve.

## GIF e WebM

- GIF em duas etapas numa só cadeia, com paleta própria do trecho: `fps=12,scale=480:-2:flags=lanczos,split[a][b];[a]palettegen=stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=3`. Sem a paleta própria, as cores ficam com faixas. Só trechos curtos.
- WebM com VP9 e Opus: `-c:v libvpx-vp9 -crf 32 -b:v 0 -c:a libopus -b:a 128k`.
