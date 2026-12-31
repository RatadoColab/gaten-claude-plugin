# FFmpeg: versões, recursos e instalação

Lida pela `video-base` na checagem do FFmpeg e por toda skill de domínio antes de usar um recurso opcional.

## Política de versão

- Mínima suportada: **6.1** (a do `apt` no Ubuntu 24.04). Serve para cortes, áudio, efeitos e exportação.
- Recomendada: **8.x ou 9.x**. Conferido em 2026-12-22: a mais nova é a 9.1 (2026-11-20); o ramo 9.0 está na 9.0.3 (`ffmpeg.org/download.html`).
- Anterior a 6.1: avisar que não é suportada, recomendar a atualização e não editar sem o usuário pedir de novo depois do aviso.
- Como ler: primeira linha de `ffmpeg -version`, terceiro campo. Tirar o prefixo `n` e o sufixo da distribuição depois do primeiro `-` (`n7.1.2-12-gabc` → 7.1.2; `6.1.1-3ubuntu5` → 6.1.1). `N-12345-g...` ou `git-...` é compilação de desenvolvimento: tratar como recente.

## Matriz de recursos (D-11)

Cada recurso que depende de biblioteca opcional é decidido pela presença do filtro ou do encoder, nunca pela versão. Conferir com `ffmpeg -hide_banner -filters | awk '$2=="<filtro>"'` ou `ffmpeg -hide_banner -encoders | awk '$2=="<encoder>"'` (linha vazia = ausente).

| Recurso | Depende de | Como detectar | Alternativa |
|---|---|---|---|
| Transcrição no FFmpeg | filtro `whisper` (≥ 8.0, compilado com whisper.cpp) + modelo ggml | `-filters` contém `whisper` | `faster-whisper`/`whisperx`; sem nenhum, pedir SRT ao usuário |
| Legenda queimada | `subtitles`/`ass` (libass) | `-filters` contém `subtitles` ou `ass` | legenda como faixa embutida (`mov_text`) e aviso |
| Títulos e textos | `drawtext` (libfreetype) | `-filters` contém `drawtext` | Pillow gera PNG + `overlay` |
| Estabilização | `vidstabdetect`/`vidstabtransform` (libvidstab) | `-filters` contém `vidstabdetect` | `deshake`, com aviso de qualidade menor |
| Conversão de cor e HDR→SDR | `zscale` (libzimg) | `-filters` contém `zscale` | `colorspace`/`scale` sem tonemap e aviso |
| Ruído de fala por rede neural | `arnndn` + arquivo de modelo | `-filters` contém `arnndn` e o arquivo de modelo existe | `afftdn` |
| AV1 / H.265 | `libsvtav1` / `libx265` | `-encoders` contém `libsvtav1` / `libx265` | H.264 (`libx264`) |
| Encoder de hardware | `h264_nvenc`, `h264_qsv`, `h264_videotoolbox`, `h264_vaapi` | `-encoders` contém o encoder **e** teste de 1 quadro codificado | `libx264` |

Encoder de hardware listado não garante placa ou driver. Teste de 1 quadro para `h264_nvenc`, `h264_qsv` e `h264_videotoolbox` (troque o encoder):

```bash
ffmpeg -hide_banner -v error -f lavfi -i color=c=black:s=256x256:d=0.1 \
  -frames:v 1 -c:v h264_nvenc -f null - && echo ok
```

O `h264_vaapi` só aceita quadros na GPU: no teste, use `-vaapi_device /dev/dri/renderD128` antes da entrada e `-vf format=nv12,hwupload` antes do encoder; sem isso o teste falha mesmo com VAAPI funcionando.

Quando um recurso cai na alternativa, dizer ao usuário qual recurso ficou de fora e por quê (por exemplo: "este FFmpeg não tem `drawtext`; o título será desenhado como imagem e sobreposto").

## Instalação por sistema (mostrar, nunca rodar sem aprovação)

| Sistema | Como reconhecer | Comando |
|---|---|---|
| Ubuntu, Debian, Mint | `/etc/os-release` com `ID` ou `ID_LIKE` contendo `ubuntu` ou `debian` | `sudo apt install ffmpeg` (6.1 ou mais novo só no Ubuntu 24.04+ e no Debian 13+; Ubuntu 22.04 traz 4.4 e Debian 12 traz 5.1: oferecer a compilação estática) |
| Fedora | `ID=fedora` | `sudo dnf install ffmpeg` (pede o repositório RPM Fusion) |
| AlmaLinux, Rocky, RHEL, CentOS Stream | `ID_LIKE` contendo `rhel`, ou `ID=rhel` | `sudo dnf install ffmpeg` (pede os repositórios EPEL e RPM Fusion; no AlmaLinux 10 traz 7.1; nas versões 8 e 9, conferir antes com `dnf info ffmpeg` se é 6.1 ou mais novo, senão oferecer a compilação estática) |
| Arch | `ID=arch` | `sudo pacman -S ffmpeg` |
| macOS | `uname -s` = `Darwin` | `brew install ffmpeg-full` (Homebrew), mais a linha do `PATH` abaixo |
| Windows | Git Bash: `uname -s` começa com `MINGW` ou `MSYS` (`$OSTYPE` = `msys`); Cygwin: `CYGWIN_NT`; PowerShell: `$env:OS` = `Windows_NT` | `winget install -e --id Gyan.FFmpeg` (9.1 em 2026-12-22) |

**macOS:** a fórmula `ffmpeg` do Homebrew não traz libass, freetype, libvidstab nem zimg (página da fórmula, 2026-12-30); a `ffmpeg-full` traz, mas fica fora do `PATH`. Comando para o usuário rodar uma vez, antes de abrir um terminal novo:

```bash
echo "export PATH=\"$(brew --prefix ffmpeg-full)/bin:\$PATH\"" >> ~/.zprofile
```

Num Mac que já tem o `ffmpeg` comum e onde falta `subtitles`, `drawtext`, `vidstabdetect` ou `zscale`: oferecer a `ffmpeg-full`, além da alternativa da matriz.

O FFmpeg do `apt` no Ubuntu 24.04 é o 6.1 (suportado, sem o filtro `whisper`). Antes de oferecer o `apt`, conferir `VERSION_ID` em `/etc/os-release`: se o pacote da distribuição for anterior a 6.1, oferecer a compilação estática. Para 8.x ou 9.x no Linux, há as compilações estáticas indicadas em `ffmpeg.org/download.html`; oferecer, não baixar.

## Falhas de segurança conhecidas

Abrir um vídeo já é rodar o decodificador dele. A CVE-2026-8461 (codec MagicYUV) permite que um arquivo preparado grave fora da memória reservada. Está corrigida nas versões 8.1.2 e 7.1.5; não achei confirmação para o ramo 6.1 (conferido em 2026-12-31). Pacote de distribuição pode trazer a correção com um número antigo: vale o aviso de segurança dela.

- Vídeo do próprio usuário: seguir, sem aviso.
- Vídeo que veio de terceiros e FFmpeg anterior a essas versões: avisar numa frase e recomendar atualizar antes, sem bloquear.
- Nesse caso, antes do inventário, ler só o codec, sem decodificar (o `ffprobe` comum já decodifica um quadro): `ffprobe -v error -nofind_stream_info -show_entries stream=codec_name -of csv=p=0 "./entrada.mp4"`. Com `magicyuv`, parar e perguntar. Celular e gravador de tela não gravam nesse codec.
