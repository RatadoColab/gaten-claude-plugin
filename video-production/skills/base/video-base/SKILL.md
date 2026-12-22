---
name: video-base
description: Base skill for every video editing request in the video-production plugin. Checks FFmpeg before any edit.
---

# video-base

Skill base do plugin `video-production`, lida antes de qualquer outra.

## Checagem do FFmpeg no primeiro pedido

Antes de qualquer edição, conferir o FFmpeg da máquina:

```bash
ffmpeg -version
ffprobe -version
```

- Se o comando não existir, parar antes de editar e mostrar ao usuário como instalar no sistema dele (`sudo apt install ffmpeg` no Ubuntu, `brew install ffmpeg` no macOS, `winget install ffmpeg` no Windows), sem instalar.
- Nunca alterar o arquivo de origem: toda saída vai para a pasta `edit/` ao lado do vídeo.
