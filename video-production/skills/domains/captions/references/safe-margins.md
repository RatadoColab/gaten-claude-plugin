# Margens seguras no vídeo vertical (9:16)

**Recomendação, não especificação oficial.** Conferida em 2026-12-23 num guia de áreas seguras de Reels, TikTok e Shorts publicado em 2026-09-07 (reap.video). As plataformas mudam a interface sem aviso: rever esta tabela quando a data passar de seis meses.

| Borda | Margem recomendada | Em 1080×1920 |
|---|---|---|
| Superior | cerca de 15% da altura | cerca de 288 px |
| Inferior | 25% a 35% da altura (nome da conta, descrição, áudio) | 480 a 672 px |
| Esquerda e direita | 10% a 15% da largura (botões de curtir e comentar à direita) | 108 a 162 px |

Onde pôr a legenda: na parte de baixo do meio da tela, acima da margem inferior e longe dos botões da direita. Os scripts desta skill usam, no vertical, `MarginV` = 30% da altura e `MarginL`/`MarginR` = 12% da largura; no horizontal, 8% (dinâmico) ou 6% (tradicional) da altura.

## No ASS

- `PlayResX` e `PlayResY` iguais à largura e à altura do **quadro onde a legenda é desenhada** (a saída, depois de `scale`, `crop` e `pad`), para as margens valerem em pixels desse quadro. Com as medidas da origem, um vídeo reenquadrado para 9:16 recebe a legenda espremida e na margem errada.
- `Alignment: 2` (embaixo, no centro); `MarginV` é a distância da borda inferior.
- `WrapStyle: 2` no dinâmico (nunca quebrar a linha); no tradicional, a quebra vem pronta no texto (`\N`).

## Conferir

Depois da prévia, extrair um quadro PNG no meio da legenda mais longa (`ffmpeg -ss <s> -i ... -frames:v 1`) e conferir que o texto inteiro está dentro das margens. Dizer ao usuário que a margem é uma recomendação com data e que vale olhar a prévia no aplicativo antes de publicar.
