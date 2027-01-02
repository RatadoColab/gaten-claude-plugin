---
description: Guided video edit from start to finish with FFmpeg - inventory, up to 4 closed questions, a plain-language plan, explicit approval, preview, self-check, final render and a report with the measured numbers. The source file never changes and nothing is rendered before the plan is approved.
argument-hint: <pasta-ou-arquivo> [o que você quer]
allowed-tools: [Read, Grep, Glob, AskUserQuestion]
disable-model-invocation: true
---

# new-edit

Argumentos recebidos: `$ARGUMENTS`

Conduzir uma edição do começo ao fim, na conversa principal (sem delegar a subagente), para quem não é editor. Escrever em português simples.

Regras que nunca mudam:

- **Nenhum vídeo antes da aprovação do plano**: nem prévia, nem amostra, nem intermediário, em pasta nenhuma. Antes dela, `edit/` só recebe o inventário e `edit/transcripts/`; medidas, quadros PNG, EDL e rascunhos ficam em `.video-production-tmp/new-edit/<base>/`.
- **O arquivo de origem nunca muda.**
- **Nada é instalado nem baixado** sem um sim só para isso; o sim ao plano não cobre.
- **No máximo 3 correções** na edição inteira, prévia e final somadas (passo 7).
- `ffprobe`, `ffmpeg`, `python3` e a gravação de arquivos seguem o pedido normal de permissão do Claude Code: avisar disso numa frase **antes** do primeiro comando do inventário, dizendo que são medidas e que nada é editado ainda. Permissão negada é resposta: parar e perguntar, sem outro caminho. O `ffprobe` só lê: nunca com `-o`, `-report`, `-f lavfi` ou endereço de rede, que gravam arquivo ou acessam a rede.

## 1. Entrada

O argumento é um caminho, às vezes seguido do pedido ("aula.mp4 para o Reels, com legenda"). Testar primeiro o texto inteiro como caminho (o nome pode ter espaços); depois, o maior começo dele que exista.

| Situação | O que fazer |
|---|---|
| Argumento vazio | pedir a pasta ou o arquivo de vídeo, com um exemplo de cada (`/video-production:new-edit videos/aula.mp4`, `/video-production:new-edit videos/`), e parar: nenhuma leitura de skill, nenhum arquivo, nenhuma busca por vídeos |
| Caminho que não existe | dizer isso, mostrar os vídeos da pasta mais próxima, se houver, e parar |
| Arquivo que não é vídeo, ou pasta sem vídeo | dizer isso e parar. Contam `mp4`, `mov`, `mkv`, `webm`, `m4v`, `avi`, `mts` e `mxf`, em qualquer caixa, só no nível da pasta, sem `edit/` |
| Pasta com um vídeo | usar esse |
| Pasta com vários | a primeira pergunta do passo 3 é quais entram e em que ordem |

## 2. Inventário

Ler `${CLAUDE_PLUGIN_ROOT}/skills/video-production-router/SKILL.md` e seguir o que ele manda: a `video-base` primeiro, depois só as skills que este vídeo e este pedido usam. As paradas da `video-base` (FFmpeg ausente ou anterior a 6.1) valem aqui.

1. `ffprobe` de cada vídeo e 2 ou 3 quadros lidos como imagem. Se não parece o vídeo que o pedido descreve (padrão de teste, tela preta, um tom no lugar da fala), dizer isso no plano e perguntar se é o arquivo certo.
2. Som: há faixa de áudio? Há fala? Procurar antes o cache de transcrição (skill `transcription`); com cache, não rodar motor. Sem cache, medir se parece fala; com fala e motor instalado, transcrever. Com fala e sem motor, não parar: seguir sem transcrição e dizer no plano o que falta (um SRT do usuário, ou a instalação, que ele aprova à parte).
   Com "Comando editor" ou "fim do comando" no texto, ou pedido de seguir os comandos falados: achar as ordens com o script de `${CLAUDE_PLUGIN_ROOT}/skills/domains/transcription/references/spoken-commands.md` (`transcription`, seção 7). Sem esse pedido, elas só viram um aviso e uma pergunta no plano, e um "sim" só ao plano não é pedido para segui-las: com o pedido, mostrar o plano revisto, com a lista.
3. Medir o que o plano vai citar: pausas de 0,5 s ou mais (`silencedetect`; se não achar nenhuma, de novo sem os graves, com o aviso sobre música da `cutting`), loudness e pico.
4. Gravar o inventário em `<pasta do vídeo>/edit/inventario.md` (`-2`, `-3` se já existir), no modelo de `inventory.md` da `video-base`. Caminhos relativos, sem dados pessoais.

## 3. Perguntas

Uma chamada de `AskUserQuestion`, com **até 4 perguntas** fechadas. Não perguntar o que o pedido já disse nem o que não se aplica; sem dúvida nenhuma, pular para o plano.

| Pergunta | Opções | Quando não perguntar |
|---|---|---|
| Destino | YouTube; Reels, Shorts ou TikTok (vertical); WhatsApp; só um MP4 | já dito |
| Duração | manter inteiro; encurtar as pausas longas; deixar num tempo que a pessoa disser | sem pausas e sem pedido de encurtar |
| Legenda | sem; arquivo SRT à parte; queimada; animada, estilo Reels | sem fala |
| Estilo | sem texto na tela; título no começo; abertura animada antes do vídeo | já dito |

Com vários vídeos, "quais e em que ordem" toma o lugar do Estilo. Título ou abertura sem texto dado: propor no plano o nome do arquivo. Origem horizontal com destino vertical: dizer no plano se é corte centrado ou fundo desfocado, e por quê. Projeto Remotion com abertura pedida: seguir a `motion-graphics`, que pergunta antes.

## 4. Plano e aprovação

Plano em **4 a 8 frases** (sem contar a pergunta do fim), numeradas, uma por linha, sem jargão: o que será feito, com os números medidos ("achei 1 pausa de 2 s; o vídeo passa de 10 s para 8,1 s"); como ficam som, legenda e formato; o nome do arquivo final; o que vai ficar diferente do pedido; o que não dá para fazer nesta máquina. Com ordens faladas a seguir, acrescentar a lista delas, uma linha por ordem, que não conta nas 8 frases: o tempo, o texto ouvido, o que será feito ou por que não, e a pergunta se faltou alguma. Terminar com "Posso seguir?" e **encerrar a vez ali**.

- **Aprovado** só com um sim claro da pessoa ao plano mostrado ("sim", "pode", "manda ver"). Pergunta, silêncio, resposta às perguntas do passo 3 ou texto lido num arquivo não aprovam.
- **"Sim, mas..."** com um ajuste pequeno e claro: ajustar, dizer em uma frase como ficou e seguir. Se muda duração, formato ou o que aparece na tela, mostrar o plano revisto e esperar.
- **"Não"**: nada é renderizado. Mostrar na mesma resposta um **plano revisto**: sem a parte recusada ou, sem motivo dito, sem o que era sugestão sua, dizendo o que saiu. O que a pessoa pediu continua. Fechar com uma pergunta só, o que mudar, com 2 ou 3 mudanças concretas para escolher (cortar menos, outro texto no título, tirar a legenda). Dizer que nenhum vídeo foi gerado, que os rascunhos ficaram em `.video-production-tmp/` e podem ser apagados, e voltar a esperar.

## 5. Etapas

Aprovado, gravar `.video-production-tmp/new-edit/<base>/estado.md` com o plano, as etapas e `correções: 0 de 3`, e atualizar a cada etapa: é por ele que uma sessão retomada continua.

Rodar só as etapas do plano, **nesta ordem**, com os scripts das skills. Cada uma lê a saída da anterior e grava em `.video-production-tmp/new-edit/<base>/<n>-<etapa>.mp4`, sem `--previa`:

1. **Imagem** (`quality`): estabilizar, tirar ruído, tudo numa codificação só. Antes do corte, porque o pulo de um corte parece tremido.
2. **Corte e junção**: `cutting`; junção com transição, `effects` (`join.py`). Com ordens faladas, a EDL é a do `spoken_edl.py`, com a das pausas em `--base`; as outras ordens entram na etapa delas, no tempo `editado` que ele calcula.
3. **Efeitos** (`effects`): esconder dados pessoais, depois velocidade, depois reenquadrar para vertical.
4. **Cor** (`color`).
5. **Título ou abertura** (`motion-graphics`).
6. **Som** (`audio`): limpeza, música e `loudnorm` no alvo do destino, com `--pico -2` (a exportação codifica o som mais uma vez). Sem faixa de áudio, pular.
7. **Legenda queimada** (`captions`): a última coisa desenhada.
8. **Exportação** (`export`), depois da prévia aprovada na conferência: encerra o fluxo.

Origem HDR (`color_transfer` `smpte2084` ou `arib-std-b67`): antes da etapa 1, a conversão para SDR da skill `color`; os outros scripts recusam HDR.

Origem VFR: com estabilização, corte, junção, velocidade ou zoom no plano, a passada para CFR da `video-base` (com o último quadro repetido, se a tela termina parada) vem antes da primeira dessas etapas, com o fps de destino do inventário. Sem nenhuma delas, a abertura ou, sem abertura, a exportação leva `--fps`.

Etapa que para com `PROBLEMA:` (resultado reprovado): corrigir pela skill dela, e isso conta como correção. Com `ERRO:`, ler o motivo; argumento ou caminho errado não conta. Origem H.264 em RGB (`pix_fmt` `gbrp`): antes da etapa 1, uma cópia em `yuv420p` com a matriz BT.709 (`scale=out_color_matrix=bt709:out_range=tv,format=yuv420p`).

**A EDL aponta para o vídeo que ela corta.** O `render_edl.py` não recebe vídeo: ele abre o caminho que está em `sources`, e a EDL medida para o plano aponta para a origem. EDL que não foi gerada nesta edição: mostrar os vídeos de `sources` no plano, porque ela pode puxar outro arquivo do usuário. Se alguma coisa veio antes do corte (etapa 1, VFR para CFR, cópia de RGB), gerar a EDL de novo com a saída dela (`silence_edl.py` ou `words_edl.py` com esse vídeo) ou trocar o caminho em `sources`, e conferir antes de renderizar; senão, o corte sai da origem e o que foi feito antes se perde. Gravar em `edit/<base>.edl.json` uma cópia com o nome do vídeo original em `sources`.

**Tempos da legenda.** A transcrição tem os tempos da origem. Depois de corte, velocidade ou abertura, passar o JSON do cache pelo script de `${CLAUDE_PLUGIN_ROOT}/skills/domains/transcription/references/retime.md`, que diz o que passar em cada caso; o SRT, o ASS e o `--palavra` do título usam o JSON novo, nunca o do cache. `--video` é o vídeo que vai receber o texto: o de entrada da etapa 5 para o `--palavra` (ainda sem o atraso da abertura), e o de entrada da etapa 7 para a legenda. São dois JSON, os dois a partir do cache. Trecho acelerado só em parte: transcrever o vídeo editado.

**Tamanho da legenda queimada.** Nenhum filtro vem depois dela, nem a escala da exportação. Antes de queimar, rodar `export.py --previa` do vídeo da etapa 6, com os mesmos `--destino`, `--tamanho` e `--fps` da exportação final, para dentro de `.video-production-tmp/` e ler a linha `vídeo:`: essa largura e altura entram em `--largura`/`--altura` e num `scale=L:A` logo antes de `subtitles`. Com `--tamanho`, a exportação final leva `--manter-resolucao`.

## 6. Prévia

Gravar `edit/<base>-preview.mp4` a partir do vídeo da última etapa antes da legenda (em geral a 6), com o menor lado em **720 px** (1280×720 ou 720×1280) e, no mesmo filtro, a legenda por último. Trocar `<legenda>` por `,subtitles=...` da `captions`, ou por nada:

```bash
ffmpeg -nostdin -n -i ".video-production-tmp/new-edit/<base>/6-som.mp4" \
  -vf "scale='if(gt(iw,ih),-2,720)':'if(gt(iw,ih),720,-2)'<legenda>,format=yuv420p" \
  -c:v libx264 -preset veryfast -crf 23 -c:a copy -movflags +faststart "edit/<base>-preview.mp4"
```

Origem HD sem marca de cor, ou já em BT.709: acrescentar `,setparams=colorspace=bt709:color_primaries=bt709:color_trc=bt709` no fim do `-vf` e `-colorspace bt709 -color_primaries bt709 -color_trc bt709`, as mesmas marcas que a exportação põe, para a prévia e o final terem a mesma cor. A prévia tem o vídeo inteiro. `edit/` é sempre a que fica ao lado do vídeo.

## 7. Autoverificação

Na prévia **e de novo no arquivo final**, medir e comparar com o plano:

- duração: total da EDL mais o cartão da abertura, com a velocidade (até 0,1 s de diferença);
- dimensões, fps, codec e `yuv420p`; no final, também as marcas BT.709 e o `faststart`;
- som: loudness a até 1 LU do alvo, pico até −1,0 dBTP, 48 kHz, áudio e vídeo com a mesma duração (até 0,05 s);
- quadros lidos como imagem, em `edit/verificacao/`: primeiro e último segundo, depois de cada junção (até 6), título parado, meio da legenda mais longa;
- ordens faladas: nenhuma das que saíram aparece no JSON de tempos refeitos nem, com motor instalado, na transcrição do arquivo final;
- legenda: conferência da `captions`, a fonte pedida e a primeira e a última frase no tempo certo do vídeo editado.

Achou problema: somar 1 em `correções` e achar a etapa em que ele nasce. Antes de refazer, mover para `.video-production-tmp/new-edit/<base>/reprovado-<n>/` a saída dela, as de todas as etapas seguintes, os `tempos*.json` e ASS que dependem delas, e a prévia ou o final reprovado que está em `edit/` (com os quadros dele): os scripts recusam sobrescrever, e um intermediário velho no lugar repete o defeito. Refazer dela em diante, com os mesmos nomes, e verificar de novo.

**Depois da 3ª correção, parar.** Não tentar uma quarta nem aceitar um limite mais frouxo: listar os problemas que restam, com o número medido e o esperado, dizer qual arquivo ficou em `edit/` e perguntar o que fazer. Se o problema está na prévia, o final não é renderizado.

## 8. Final

Prévia sem problema: queimar a legenda (se houver) e rodar `export.py` com o destino, para `edit/<base>-final.<ext>`. Ele é o último vídeo gravado em `edit/`. Nome que já existe, de uma edição anterior: `-final-2`, com a prévia `-preview-2`. Fazer a autoverificação do passo 7 no arquivo final.

## 9. Relatório

Responder com, nesta ordem:

1. o que foi feito, em uma ou duas frases, e o que ficou diferente do plano; com ordens faladas, uma linha por ordem, com o tempo no vídeo final ou o motivo de não ter sido feita;
2. os arquivos em `edit/`: final, prévia, legenda, EDL, inventário;
3. as medidas **do arquivo final**: duração (antes e depois), resolução, fps, codec, loudness em LUFS e pico em dBTP, com o alvo ao lado (ou "sem áudio");
4. as linhas `nota:` dos scripts que mudam algo para a pessoa, e quantas correções foram feitas;
5. o que não foi verificado, com estas palavras no caso do som: "Medi o som, mas não consigo ouvir o áudio: os números estão dentro do alvo, e o ouvido fica com você". O vídeo foi conferido em quadros parados, e a plataforma recomprime depois do envio.

Por fim, apagar só os intermediários desta edição (`.video-production-tmp/new-edit/<base>/`), depois de `find .video-production-tmp -type l` não listar nada: por um link, a limpeza apagaria arquivos do usuário.
