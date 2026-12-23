# Formatos de legenda e faixas por container

Conferido no FFmpeg 6.1 em 2026-12-23 (mux de teste com uma legenda SRT de duas linhas).

## Formatos de arquivo

| Formato | Uso | Observações |
|---|---|---|
| SRT (`.srt`) | o mais aceito: YouTube, players, editores | só texto e tempo (`00:00:01,500 --> 00:00:03,000`); sem estilo confiável |
| VTT (`.vtt`) | web (HTML5), WebM | começa com `WEBVTT`; tempo com ponto (`00:00:01.500`); `&`, `<` e `>` viram entidades (`escaping.md`, nesta pasta) |
| ASS (`.ass`) | queima com estilo, legenda dinâmica | estilos, posição, animação (`\k`, `\t`); `PlayResX`/`PlayResY` iguais ao vídeo |

Os três são gravados em UTF-8, sem marca no começo, com quebra de linha `\n`.

## Faixa embutida × legenda queimada

**Faixa embutida** (o player liga e desliga): não recodifica o vídeo (`-c copy`), é rápida e não perde qualidade. Codec por container:

| Container | Codec da faixa | Comando (trecho) |
|---|---|---|
| MP4 / MOV | `mov_text` | `-c:s mov_text` |
| WebM | `webvtt` | `-c:s webvtt` (o WebM só aceita vídeo VP8/VP9/AV1) |
| MKV | `srt` (`subrip`) ou `ass` | `-c:s srt` ou `-c:s ass` |

O MP4 recusa `webvtt` e `srt` ("codec not currently supported in container"): no MP4 é sempre `mov_text`. O `mov_text` perde o estilo do ASS (fica texto simples).

Embutir um SRT num MP4, sem tocar no vídeo nem no áudio:

```bash
ffmpeg -nostdin -n -i "aula.mp4" -i "edit/aula.srt" -map 0:v -map "0:a?" -map 1:0 \
  -c copy -c:s mov_text -metadata:s:s:0 language=por "edit/aula-com-legenda.mp4"
```

**Legenda queimada** (desenhada nos quadros): aparece em qualquer lugar, mas recodifica o vídeo e não pode ser desligada. Usa o filtro `subtitles` ou o filtro `ass`, os dois da biblioteca libass, sempre com um ASS gerado pelos scripts (um SRT queimado direto sai com o estilo padrão de 384×288, Arial e margem de 10 px). Comando e ordem: `SKILL.md`, seção 6.

## Redes sociais

Instagram, TikTok e WhatsApp **ignoram faixa embutida**: o vídeo sobe sem legenda. Para esses destinos, queimar. O YouTube aceita a faixa embutida e também o envio do SRT à parte, que é melhor (o espectador escolhe e a busca indexa o texto).

## Sem `subtitles` e sem `ass` neste FFmpeg

Conferir com `ffmpeg -hide_banner -filters | awk '$2=="subtitles"||$2=="ass"'` (nunca com `-h filter=`, que sai com 0 mesmo sem o filtro). Sem os dois, a compilação não tem libass e não dá para queimar:

1. gerar o SRT e embutir como faixa (`mov_text` no MP4);
2. avisar: "este FFmpeg não tem libass (filtros `subtitles` e `ass`); a legenda foi embutida como faixa, que o player liga e desliga, mas Instagram, TikTok e WhatsApp ignoram faixa: para queimar, é preciso um FFmpeg com libass";
3. oferecer a instalação de um FFmpeg com libass (comandos da `video-base`), para o usuário aprovar.

Não desenhar a legenda com um `drawtext` por evento sem o sim do usuário: fica sem estilo, sem animação e sem a conferência de fonte da libass. Com o sim, usar um `drawtext` por evento com `enable=between(t,início,fim)`, o texto escapado como em `escaping.md` (nesta pasta) e a quebra feita antes (uma linha por `drawtext`).
