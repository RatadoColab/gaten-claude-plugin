---
name: captions
description: Domain skill of the video-production plugin for subtitles and captions, read after video-base (and transcription when no transcript exists). Covers SRT, VTT and ASS files, embedded tracks per container (mov_text in MP4, webvtt in WebM, srt/ass in MKV) versus burned-in captions (subtitles/ass filters, libass), the traditional regime (42 characters, 2 lines, 17 CPS, 0.83 to 7 s, 2-frame gap), the dynamic social regime (1 to 3 words, karaoke and pop ASS tags), escaping for ASS, VTT and drawtext, 9:16 safe margins, burn order and font verification.
---

# captions

Skill de legendas. Ler depois da `video-base`: inventário, plano, aprovação, prévia, autoverificação e a pasta `edit/` continuam valendo. O texto vem da transcrição (`transcription`) ou de uma legenda que o usuário mandou.

Três regras que nunca mudam:

- **A legenda queimada é a última coisa desenhada**: depois de todo redimensionamento, reenquadramento, cor, efeitos e overlays (títulos e lower thirds contam como overlay), imediatamente antes do encoder.
- **Queimar depende da libass**: conferir a presença dos filtros `subtitles` e `ass`, nunca a versão. Sem eles, faixa embutida e aviso (seção 2).
- **Toda legenda passa pela conferência** dos limites do regime antes de ser entregue ou queimada. A fonte usada na queima é conferida: troca silenciosa de fonte é erro conhecido.

## 1. De onde vem o texto

- **Transcrição JSON** (`edit/transcripts/…json` ou um arquivo que o usuário mandou): usar `words` (tempo por palavra) quando houver; senão, `segments`. Conferir que o `source_sha256` é o do vídeo que vai receber a legenda. Se o vídeo é uma versão editada do transcrito (corte, junção, velocidade, abertura), refazer os tempos com o script de `${CLAUDE_PLUGIN_ROOT}/skills/domains/transcription/references/retime.md` e usar o JSON novo; sem isso, a legenda sai fora do tempo. Se a edição não mexeu no tempo (cor, som, estabilização, formato), usar o JSON como está. Se não é nenhum dos dois, avisar que a transcrição parece de outro vídeo antes de seguir.
- **SRT ou VTT do usuário**: conferir com `--conferir` (seção 3) e só então converter ou queimar.
- **Nada disso**: transcrever primeiro, pela `transcription`. Nunca inventar texto.

A pasta `edit/` fica **ao lado do vídeo** (`<pasta do vídeo>/edit/`), não na pasta onde o comando roda: com o vídeo em `inputs/aula.mp4`, as saídas vão para `inputs/edit/`. Nos comandos, escrever o caminho do vídeo e o de `edit/` a partir da mesma pasta. Se a pasta do vídeo não aceita escrita, usar `./edit/` na pasta do projeto e avisar (D-15; os scripts dizem isso quando não conseguem gravar). Nomes fixos em `edit/` (D46, no lugar do `<base>-<operação>` de D-15, porque a legenda acompanha o vídeo pelo nome): `<base>.srt`, `<base>.vtt`, `<base>.ass`; vídeo com faixa `<base>-com-legenda.mp4`; queimado `<base>-legendado.mp4`; título `<base>-titulo.mp4`. Se o nome já existe, `-2`, `-3`… (os scripts recusam sobrescrever).

## 2. Formato e destino

Perguntar (ou deduzir do pedido) para onde vai o vídeo:

| Destino | O que entregar |
|---|---|
| Instagram, TikTok, WhatsApp, Reels, Shorts | **queimar** (essas plataformas ignoram faixa embutida); regime dinâmico se o pedido for "estilo Reels", "animada", "palavra por palavra" |
| YouTube, player, curso | SRT à parte (melhor) ou faixa embutida |
| Web | VTT |
| Arquivo para editar depois | SRT e ASS |
| Nada dito | SRT no regime tradicional (e dizer que dá para queimar ou fazer a versão dinâmica) |

Faixa embutida por container: `mov_text` no MP4 e MOV, `webvtt` no WebM, `srt` ou `ass` no MKV. O MP4 recusa `webvtt` e `srt`. Comandos e detalhes: `references/formats.md`.

Antes de queimar, uma consulta só:

```bash
ffmpeg -hide_banner -filters | awk '$2=="subtitles"||$2=="ass"||$2=="drawtext"'
```

**Sem `subtitles` e sem `ass`**: não dá para queimar neste FFmpeg. Gerar o SRT, embutir como faixa `mov_text` no MP4 e avisar com todas as letras: o FFmpeg não tem libass, a legenda ficou como faixa que o player liga e desliga, e Instagram, TikTok e WhatsApp ignoram faixa. Oferecer, para o usuário escolher: um FFmpeg com libass (comandos da `video-base`), sem instalar; ou, se o `drawtext` existe e o destino é rede social, uma queima simples com um `drawtext` por evento (sem estilo, sem animação e sem a conferência de fonte da libass), feita só depois do sim dele. Não usar `ffmpeg -h filter=...` para conferir: sai com 0 mesmo sem o filtro.

## 3. Regime tradicional

Para leitura confortável (curso, entrevista, YouTube):

- até **42** caracteres por linha e **2** linhas por evento;
- até **17** CPS (13 para público infantil); CPS conta letras, espaços e pontuação, sem a quebra de linha;
- duração entre **0,83** s e **7** s;
- pelo menos **2 quadros** entre um evento e o próximo.

Gerar com o script de `references/traditional.md` (gravar em `.video-production-tmp/`), passando a taxa de quadros e a duração do `ffprobe`:

```bash
python3 -I .video-production-tmp/srt_from_json.py "transcricao.json" "edit/aula.srt" \
  --fps 30 --duracao 62.4 --vtt "edit/aula.vtt" --ass "edit/aula.ass" --largura 1920 --altura 1080
```

O script quebra a linha só acima de 42 caracteres (28 com `--ass` em vídeo vertical ou quadrado), estende o tempo (ou junta eventos) quando a velocidade passa do limite e confere tudo no fim. O `--ass` grava o ASS que se queima. Saída 1 com `PROBLEMA:` quer dizer que algum evento não coube, e o arquivo vai para `.video-production-tmp/<nome>.rejeitado`, nunca para `edit/`: condensar o texto ou dividir de outro jeito, mostrando a troca ao usuário. Nunca entregar sem dizer qual evento falhou.

## 4. Regime dinâmico (redes)

Para Reels, TikTok e Shorts:

- 1 a 3 palavras por evento, 1 linha só, cada evento com pelo menos 0,25 s;
- sem limite de CPS;
- estilos com tags ASS: **pop** (entra crescendo, `\t` com `\fscx`/`\fscy`), **destaque** (palavra dita em outra cor, `\k`) e **karaokê** (a cor enche a palavra, `\kf`).

Exige tempo por palavra. Só com frases, dizer isso e oferecer o regime tradicional ou uma transcrição com palavras. Script, tags e agrupamento: `references/dynamic-ass.md`.

**Largura e altura do quadro final.** Nos scripts que gravam ASS, `--largura` e `--altura` são as do quadro onde a legenda é desenhada, depois de todo `scale`, `crop` e `pad` (num 1920×1080 reenquadrado para o Reels, 1080×1920), nunca as da origem. Delas saem o `PlayResX`/`PlayResY`, o tamanho da letra e as margens.

```bash
python3 -I .video-production-tmp/ass_dynamic.py "transcricao.json" "edit/aula.ass" \
  --largura 1080 --altura 1920 --duracao 31.2 --estilo pop
```

## 5. Escapes e margens

- **ASS**: `{` vira `\{`, `}` vira `\}`, e `\` ganha um separador invisível depois (senão `\N`, `\h` viram comando). `\N` é a quebra de linha de propósito.
- **VTT**: `&` vira `&amp;`, `<` vira `&lt;`, `>` vira `&gt;`.
- **drawtext** (título): `:` `'` `%` `\` escapados em dois níveis, ou `textfile=` com `expansion=none`.
- **Caminhos no filtergraph**: regra da `video-base` (aspas simples, `\:` dentro, `/` no lugar de `\`).

Tabelas, conferência e o script para texto com caracteres especiais (ASS, VTT e título de uma vez): `references/escaping.md`.

Vídeo vertical 9:16: margens recomendadas (com data) em `references/safe-margins.md`; os scripts já aplicam, com `PlayResX`/`PlayResY` iguais ao vídeo.

## 6. Queimar

1. Ordem: a cadeia de filtros termina na legenda. `scale`, `crop`, `pad`, cor, efeitos e `overlay` vêm antes; depois da legenda, só o encoder. Se outra skill pede um filtro depois da legenda, mudar a ordem, não a regra.
2. Queimar **sempre um ASS** gerado pelos scripts (SRT queimado direto sai com o estilo padrão de 384×288, Arial e margem de 10 px, e `{...}` do texto vira tag). Um SRT do usuário passa antes pelo conversor da `transcription` (SRT para JSON) e pelo script do regime tradicional com `--ass`. Copiar o `.ass` para um nome simples em `.video-production-tmp/` e, se a fonte não for do sistema, pôr o arquivo da fonte numa pasta e passá-la em `fontsdir`.
3. Prévia de alguns segundos em `.video-production-tmp/` (pode ser refeita), com o log num arquivo. O `-ss` vai depois do `-i`: antes dele, o tempo do vídeo recomeça em 0 e a legenda sai fora de sincronia.

```bash
cp "edit/aula.ass" .video-production-tmp/legenda.ass
ffmpeg -nostdin -y -i "aula.mp4" -ss 10 -t 5 -vf "scale=1080:1920,subtitles=filename='.video-production-tmp/legenda.ass':fontsdir='.video-production-tmp/fontes'" \
  -c:v libx264 -crf 18 -pix_fmt yuv420p -c:a aac .video-production-tmp/previa.mp4 2> .video-production-tmp/previa.log
echo "saída do ffmpeg: $?"; grep -E "fontselect|rror" .video-production-tmp/previa.log
```

4. **Conferir a fonte**: a linha `fontselect: (Família, ...) -> arquivo` tem de apontar para a família pedida. Outra família no arquivo (por exemplo, pediu "Montserrat" e veio `Inter-Regular.otf`) é troca silenciosa: parar, dizer qual fonte faltou e pedir o arquivo ou trocar a família, nunca entregar assim.
5. Quadro PNG no meio do evento mais longo: o texto inteiro aparece, dentro das margens, sem caixa no lugar de letra.
6. Final com o mesmo filtro, sem `-ss`/`-t`, áudio copiado (`-c:a copy`) quando não houve outra mudança, `-movflags +faststart`.

## 7. Autoverificação e resposta

- Rodar a conferência do regime (`--conferir` no SRT; a linha final do script dinâmico) e citar o resultado: número de eventos, maior linha, maior CPS.
- Faixa embutida: `ffprobe -v error -select_streams s -show_entries stream=codec_name -of csv=p=0` mostra `mov_text` (ou `webvtt`, `subrip`, `ass`).
- Dizer o que não foi verificado: a leitura do texto por uma pessoa, a fala real (com transcrição de exemplo ou de tom de teste, avisar que o texto não é a fala do vídeo) e a aparência no aplicativo de destino.
- O arquivo de origem nunca muda; tudo vai para `edit/`.
