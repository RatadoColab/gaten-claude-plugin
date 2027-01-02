---
name: cutting
description: Domain skill of the video-production plugin for cutting and assembling video with FFmpeg, read after video-base. Covers precise trim versus keyframe cut, joining clips (concat demuxer versus concat filter), silence removal with fixed default values, jump cuts, transcript-based editing with a JSON EDL, scene detection, J-cut and L-cut, and the many-cuts assembly rule (one filtergraph, never AAC pieces joined by stream copy).
---

# cutting

Skill de cortes e montagem. Ler depois da `video-base`: o fluxo (inventário, plano, aprovação, prévia, autoverificação, final), a pasta `edit/` e as regras de compatibilidade de lá continuam valendo. Aqui fica só o que é próprio de cortar e juntar.

Regra que nunca muda: **nenhum corte cai dentro de uma palavra** quando houver transcrição com tempo por palavra. Trecho sem fala pode ser cortado em qualquer quadro.

## 1. Corte simples: preciso ou no keyframe

Duas formas, com resultados diferentes:

- **Preciso (recodificando):** o corte cai no quadro pedido. É o padrão.
- **No keyframe (`-c copy`):** rápido e sem perda, mas o início cai no keyframe anterior ao ponto pedido, às vezes segundos antes (num vídeo de celular, o intervalo entre keyframes costuma ser de 1 a 10 s). Só sem fades e sem filtros. Avisar a imprecisão no plano.

```bash
ffmpeg -n -ss 12.5 -to 47 -i "aula.mp4" -c:v libx264 -crf 20 -pix_fmt yuv420p \
  -c:a aac -ar 48000 -movflags +faststart "edit/aula-corte.mp4"
ffmpeg -n -ss 12.5 -to 47 -i "aula.mp4" -c copy "edit/aula-corte.mp4"
```

Com `-ss` antes de `-i` e recodificação, o corte é preciso. Para ver onde estão os keyframes: `references/many-cuts.md`.

## 2. Juntar vídeos

- **concat demuxer** (lista de arquivos + `-c copy`): só quando todos têm os mesmos parâmetros (codec, resolução, fps, `pix_fmt`, taxa e canais de áudio, timebase). Conferir com `ffprobe` antes; parâmetro diferente gera vídeo quebrado ou dessincronizado.
- **filtro `concat`** (recodifica): quando os parâmetros diferem. Antes, igualar resolução, `pix_fmt`, fps (um fps único, regra da `video-base`) e áudio (`aresample=48000`, mesmo layout de canais).

Lista do demuxer, nome com apóstrofo e escape de caminho: `references/many-cuts.md`.

## 3. Remoção de silêncio

Valores padrão (o usuário pode pedir outros):

- detecção com `silencedetect=noise=-35dB:d=0.5`: só pausas de **0,50 s ou mais** contam;
- cada pausa detectada é encurtada para **0,15 s** de respiro: cerca de 0,10 s depois da fala que termina e **pelo menos 0,05 s** antes da fala que volta;
- pausas menores que 0,50 s ficam **intactas** (0,49 s não é tocada);
- nenhum trecho com menos de 0,5 s (a imagem piscaria): o maior corte vizinho encolhe o que falta;
- pausa no começo ou no fim do arquivo: removida, mantendo 0,05 s antes da primeira fala e 0,10 s depois da última;
- fade de áudio de **30 ms** (`afade`) em cada junção.

```bash
ffmpeg -hide_banner -nostdin -i "aula.mp4" -map 0:a:0 \
  -af silencedetect=noise=-35dB:d=0.5 -f null - 2>&1 | grep silence_
```

Passo a passo (scripts prontos em `references/silence.md`):

1. Detectar as pausas e calcular os trechos mantidos. Cada trecho começa e termina num quadro inteiro (múltiplo de 1/fps), para áudio e vídeo terem a mesma duração. Antes da fala que volta ficam **sempre pelo menos 0,05 s** (o arredondamento é para trás); o lado da fala que termina absorve o arredondamento (nunca menos de 0,05 s), e o respiro total fica a até meio quadro de 0,15 s. Abaixo de 20 fps ele pode ficar mais longe: dizer o valor medido.
2. Gravar os trechos como EDL (seção 5) em `.video-production-tmp/<base>.edl.json`, com `total_duration_s`; ela vai para `edit/<base>.edl.json` quando o plano é aprovado.
3. Montar com um único filtergraph (seção 7), primeiro a prévia, depois o final `edit/<base>-sem-silencio.mp4`.
4. Conferir na saída: duração igual a `total_duration_s` (± 1 quadro) e pausas medidas com `silencedetect=noise=-35dB:d=0.1` (as encurtadas com 0,15 s ± 0,02 s a 25 fps ou mais, as menores que 0,50 s com a duração original), com os mesmos `highpass` se a detecção precisou deles.

**Quando não sobra conteúdo.** Se a detecção cobre o arquivo inteiro (nenhum trecho mantido, ou menos de 0,5 s de som), o vídeo é só silêncio: dizer ao usuário que o vídeo não tem fala nem som acima de −35 dB e que remover os silêncios não deixaria conteúdo. Não gerar prévia nem arquivo de vídeo. Olhar o pico (`volumedetect`): `-inf` ou perto de −90 dB é silêncio digital (amostras zeradas), e baixar o limiar não adianta; com pico entre −60 e −35 dB, oferecer um limiar mais baixo, porque pode haver fala baixa.

**Aviso de ruído de fundo** no script: a EDL não serve; medir o limiar (`references/silence.md`) e refazer.

**Nenhuma pausa achada.** Um zumbido grave (rede elétrica, comum em gravação de tela) pode esconder as pausas. O script de `references/silence.md` mede de novo sem os graves e avisa; o som entregue não muda. Achou: dizer no plano os tempos das pausas e que foram medidas sem o som grave, que pode ser zumbido **ou música** (com música, só cortar se o usuário confirmar), e oferecer a limpeza da skill `audio`. Ainda nenhuma: com ruído de fundo alto, medir com outro limiar (mesma página); senão, dizer que não há o que remover, sem gerar arquivo.

**Cortes diferentes dos aprovados são outro plano:** nenhuma segunda versão sem um novo sim.

Sem faixa de áudio: a remoção de silêncio não se aplica; dizer isso antes de planejar.

**auto-editor**, se estiver instalado (detectar com `command -v auto-editor`, nunca instalar sem aprovação): alternativa aceita, com saída explícita em `edit/` (`-o "edit/<base>-sem-silencio.mp4"`) e os mesmos valores. Conferir as opções com `auto-editor --help` antes, porque mudam entre versões. O caminho padrão é o FFmpeg, que dá os valores exatos.

## 4. Jump cut

Jump cut é o corte dentro da mesma tomada que tira um pedaço e faz a imagem "pular" (o apresentador muda de posição de um quadro para o outro). É o resultado normal da remoção de silêncio em vídeo de uma pessoa falando para a câmera. Explicar ao usuário que o pulo é esperado. Para disfarçar, se ele pedir: alternar um leve zoom (5 a 10%, com `scale` e `crop`) a cada trecho, ou cobrir a junção com outra imagem (B-roll). Detalhes: `references/many-cuts.md`.

## 5. Edição por transcrição (EDL)

Usada para "corte a palavra X", "tire os vícios de linguagem", "deixe só as frases boas". A transcrição com tempo por palavra vem da skill `transcription`, quando ela estiver na tabela do router, ou de um JSON que o usuário já tem (`word`, `start`, `end` em segundos). Sem nenhum dos dois, pedir o JSON ou oferecer cortar por tempo.

A decisão fica numa **EDL em JSON**, calculada em `.video-production-tmp/<base>.edl.json` e movida para `edit/<base>.edl.json` com o plano aprovado, antes de renderizar:

- `sources`: cada vídeo de origem (nome do arquivo, relativo à pasta do vídeo); numa EDL que veio pronta, conferir e mostrar esses arquivos no plano;
- `ranges`: os trechos **mantidos**, em ordem, cada um com `source`, `start`, `end` (segundos) e `reason`;
- `total_duration_s`: a soma das durações dos `ranges`.

Regras dos limites:

- O limite de um corte fica no espaço entre palavras: depois do `end` da palavra anterior e antes do `start` da seguinte. Com espaço entre as palavras, cortar nesse espaço. Palavras encostadas (o `end` de uma igual ao `start` da outra): o corte cai **exatamente** nesse tempo, nunca dentro de uma das duas.
- Os tempos das palavras são copiados como estão (sem arredondar ao quadro).
- Antes de renderizar, conferir por script que nenhum limite de `ranges` cai dentro de uma palavra (verificação em `references/edl.md`) e mostrar ao usuário as palavras que saem.
- Ler a frase que fica (a palavra antes e a depois de cada corte). Se ela perder o sentido ou ficar errada (tirar "teste" de "vídeo de teste sobre" deixa "vídeo de sobre"), **sempre** avisar na resposta, mostrando a frase como fica, e oferecer tirar também a palavra vizinha. Com o plano já aprovado, cortar só o que foi pedido e avisar.
- Hesitações ("é…", "hã") que o Whisper omitiu não aparecem na transcrição: conferir o trecho com `silencedetect` antes de prometer que foram tiradas.

Esquema completo, exemplo e o script que confere os limites: `references/edl.md`. A montagem segue a seção 7.

**Ordens faladas na gravação** ("Comando editor ... fim do comando"): `${CLAUDE_PLUGIN_ROOT}/skills/domains/transcription/references/spoken-commands.md` acha as ordens e junta o corte delas com as pausas numa EDL só.

**Legenda depois do corte:** os tempos da transcrição são do original. Antes de gerar a legenda do vídeo cortado, passar o JSON e a EDL pelo script de `${CLAUDE_PLUGIN_ROOT}/skills/domains/transcription/references/retime.md`, sem transcrever de novo. Sem EDL (`auto-editor`, `-c copy`, J-cut e L-cut), a mesma página diz o que fazer.

## 6. Detecção de cena

Para "separe as cenas", "corte em cada mudança de plano" ou para achar pontos de corte num vídeo longo:

- **`scdet`** (filtro do FFmpeg): imprime `lavfi.scd.time` em cada mudança de cena acima do limiar (padrão 10, de 0 a 100).
- **PySceneDetect** (`scenedetect`), se instalado: alternativa com saída explícita em `edit/` (`-o "edit/cenas"`). Nunca instalar sem aprovação.

```bash
ffmpeg -hide_banner -nostdin -i "aula.mp4" -vf "scdet=threshold=10" -f null - 2>&1 \
  | grep -o 'lavfi.scd.time: [0-9.]*'
```

Mostrar a lista de tempos ao usuário antes de cortar; limiar alto demais perde cortes suaves, baixo demais pega movimento de câmera. Detalhes: `references/scene-detection.md`.

## 7. Montagem com muitos cortes

Vale para remoção de silêncio, edição por transcrição e qualquer montagem com mais de um trecho:

- **Um único filtergraph:** para cada trecho, `trim` no vídeo e `atrim` no áudio, `setpts`/`asetpts` para zerar o tempo, `afade` de entrada e de saída (30 ms), e no fim o filtro `concat` com todos os trechos. Um só encode.
- **Ou intermediários com áudio PCM** (`-c:a pcm_s16le` em `.mkv` ou `.mov`), juntados e recodificados uma vez no fim.
- **Proibido:** renderizar cada pedaço com áudio AAC e juntar com `-c copy`. Cada pedaço AAC ganha um atraso inicial e um quadro de áudio incompleto: o resultado tem estalos nas junções e o áudio escorrega em relação ao vídeo a cada corte.

O script que monta o filtergraph a partir da EDL (prévia em 720 px e final) está em `references/many-cuts.md`. Ele não muda as marcas de cor: a saída fica com as da origem, como manda a `video-base` para origem sem marca. Com dezenas de trechos, rodar o comando pelo script em Python (argumentos em lista, sem problema de aspas) ou gravar o filtergraph num arquivo.

## 8. J-cut e L-cut

Cortes em que áudio e vídeo não mudam juntos:

- **J-cut:** o áudio do trecho seguinte começa antes da imagem dele (ouve-se a próxima cena ainda vendo a atual).
- **L-cut:** o áudio do trecho anterior continua por baixo da imagem seguinte.

Fazem a montagem soar natural em entrevista e diálogo. Montagem: cortar vídeo e áudio em tempos diferentes na junção, mantendo a mesma duração total em cada faixa, e suavizar a troca de áudio com `acrossfade`. Exemplo: `references/many-cuts.md`.

## 9. Verificação dos cortes

Além da verificação da `video-base`:

- duração do final igual a `total_duration_s` da EDL (± 1 quadro);
- diferença entre a duração do áudio e a do vídeo (`ffprobe`, faixa por faixa) de no máximo 40 ms;
- pausas da saída medidas com `silencedetect=noise=-35dB:d=0.1` (sem os graves, se a detecção foi sem eles);
- um quadro PNG logo depois de algumas junções, lido como imagem.

Na resposta, dar os números medidos, não os do plano: o respiro de cada pausa como saiu (por exemplo, "0,133 s, arredondado ao quadro") e as junções no tempo do vídeo final, calculadas pela EDL (a soma dos `ranges` anteriores), nunca no tempo da origem.

Dizer ao usuário o que não pôde ser verificado (por exemplo: "não consigo ouvir as junções; elas têm fade de 30 ms e os picos medidos estão normais").
