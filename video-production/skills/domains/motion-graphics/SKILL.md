---
name: motion-graphics
description: Domain skill of the video-production plugin for motion graphics, read after video-base. Covers animated titles over a video, opening cards (intro) before it, lower thirds, engine choice (drawtext, or a Pillow PNG with overlay when drawtext is missing or the text is colored; Remotion only with a Remotion project or an explicit request, pointing to remotion-dev/skills with the license warning; Manim for diagrams), cubic easing, at least 1 s of still text, entrance synced to a spoken word, font and glyph checks, and rendered frame checks.
---

# motion-graphics

Skill dos títulos e das aberturas animadas. Ler depois da `video-base`: inventário, plano, aprovação, prévia, autoverificação e a pasta `edit/` ao lado do vídeo continuam valendo.

Regras que nunca mudam:

- **O arquivo de origem nunca muda.** O script grava em `.video-production-tmp/motion-graphics/` e só move para `edit/` depois de conferir dimensões, duração e se o texto aparece. Nome que já existe: `-2`, `-3`.
- **Nada é instalado nem baixado sem aprovação**: nem Pillow, nem fonte, nem Remotion, nem skills de terceiros. A aprovação do plano não cobre instalação.
- **Legenda queimada é sempre a última coisa desenhada.** Título e abertura vêm antes; a skill `captions` recebe o vídeo já com eles. A abertura atrasa a fala: com ela, os tempos da legenda e da transcrição somam a duração do cartão.
- **O texto é o que o usuário deu.** Sem título no pedido, perguntar qual é, ou propor o do nome do arquivo no plano; nunca inventar nome, data ou marca.

## 1. Escolher o motor

| Situação | Motor |
|---|---|
| `package.json` com `remotion` ou `@remotion/...`, ou o usuário pediu Remotion | seção 5: skills oficiais, com o aviso de licença |
| título, abertura ou nome na tela, com o filtro `drawtext` | `drawtext` |
| sem `drawtext`, ou texto colorido | PNG do Pillow com `overlay` |
| diagrama, gráfico ou fórmula que se constrói na tela | Manim, só se já estiver instalado ou o usuário aprovar; sem ele, uma sequência de imagens com `overlay` |

Conferir o projeto antes do plano (a linha do hook diz `remotion=sim`; sem ela, o comando abaixo) e o filtro só pela listagem: `ffmpeg -hide_banner -filters | awk '$2=="drawtext"'`. Sem projeto e sem pedido de Remotion, seguir com `drawtext` ou Pillow e não citar Remotion nem Manim na resposta.

```bash
grep -sE '"(remotion|@remotion/[A-Za-z0-9._-]+)"[[:space:]]*:' package.json
```

## 2. Título ou abertura

- **"Coloque o título X"** → modo `titulo`: o texto entra **sobre** o vídeo; a duração não muda e o áudio é copiado.
- **"Crie uma abertura"** → modo `abertura`: um cartão de 4 s **antes** do vídeo, com fundo escuro, título grande e um traço de destaque que cresce do centro; ele se dissolve no primeiro quadro. O vídeo começa inteiro depois do cartão, nada da fala é coberto, e o arquivo fica 4 s mais longo: dizer isso no plano. Se o usuário quiser a duração original, usar `titulo`. Legenda num vídeo com abertura: refazer antes os tempos da transcrição (`${CLAUDE_PLUGIN_ROOT}/skills/domains/transcription/references/retime.md`, com `--atraso`).

O script de `references/drawtext.md` faz os dois, com os dois motores. Gravar em `.video-production-tmp/titulo.py` e rodar primeiro com `--previa` (menor lado em 720), depois sem:

```bash
python3 -I .video-production-tmp/titulo.py "videos/aula.mp4" "videos/edit/aula-abertura.mp4" \
  --modo abertura --texto "Aula 1" --subtitulo "Introdução"
python3 -I .video-production-tmp/titulo.py "videos/aula.mp4" "videos/edit/aula-titulo.mp4" \
  --modo titulo --texto "Aula 1" --inicio 0.3 --duracao 4 --posicao centro
```

- `--motor auto` (padrão) escolhe pela tabela acima e diz o motivo numa linha `nota:`. Sem `drawtext`, a resposta diz com esse nome: "este FFmpeg não tem o filtro `drawtext`; o título virou uma imagem (PNG) sobreposta ao vídeo". O PNG fica em `edit/` com fundo transparente e pode ser reaproveitado.
- Abertura: `--fundo "#141C2E"` (azul-escuro, padrão) e `--destaque "#F5B84A"` (âmbar) trocam as cores, por exemplo pelas da marca do usuário; `--destaque nao` tira o traço; `--fundo quadro` usa o primeiro quadro desfocado e escurecido, bom para imagem calma e ruim para cores fortes. Fundo claro pede `--cor` escura (o script recusa contraste menor que 3:1).
- Origem VFR: a abertura sai em fps constante; passar `--fps` com o destino medido no inventário da `video-base`. O título mantém os quadros da origem, sem `--fps`.
- `--posicao`: `centro`, `alto` ou `inferior` (nome de quem fala; fica acima da área da legenda).
- O script quebra o texto em até 3 linhas, reduz o corpo até caber em 84% da largura e recusa texto longo demais: aí, encurtar com o usuário.
- O texto e os caminhos entram por argumento e por arquivo, nunca dentro do filtergraph: acento, apóstrofo, `:`, `%`, `\` e colchetes funcionam.

Ele imprime `saída:`, `imagem:`, as medidas, `motor:` com os tempos do texto, linhas `quadro:` (PNG de conferência em `edit/verificacao/`), linhas `nota:` e `OK`; com problema, `PROBLEMA:` ou `ERRO:`, e nada vai para `edit/`.

## 3. Regras de animação

- **Easing cúbico, nunca linear.** Entrada desacelerando (`1-pow(1-p,3)`), 0,6 s; saída acelerando (`1-pow(p,3)`), 0,4 s; `p` vai de 0 a 1. Na abertura, o texto some junto com o cartão, na dissolução.
- **Segurar o quadro final por pelo menos 1 s**: depois da entrada, o texto fica parado no mínimo 1 s (o script recusa menos). Texto longo pede mais: cerca de 1 s a cada 15 caracteres.
- **Entrada junto com a palavra falada**: quando o título repete algo dito, a entrada começa 0,1 s antes da palavra. Com transcrição (skill `transcription`): `--palavra "exemplo" --transcricao "videos/edit/transcripts/<arquivo>.json"`. Sem ela, usar `--inicio` com o tempo que o usuário der.
- Movimento curto (5% do lado menor) e um movimento por elemento; traço, título e subtítulo entram com 0,15 s de diferença. Sem girar, quicar ou piscar, a menos que o usuário peça.

Expressões prontas e tempos: `references/animation-rules.md`.

## 4. Fonte

- Sempre com o arquivo da fonte (`fontfile`), nunca só o nome: com um nome que não existe, o fontconfig troca por outra fonte sem avisar. `--fonte` aceita o arquivo ou a família, e o script para se a família não estiver instalada.
- Com Pillow, o script recusa caractere que a fonte não tem (emoji, por exemplo), que sairia como um quadradinho. Sem Pillow, essa conferência é só pelo quadro.
- Sem `--fonte`, o script usa em negrito a primeira instalada entre Inter, Montserrat, Poppins, Roboto, Open Sans, Noto Sans, Liberation Sans e DejaVu Sans que tenha todos os caracteres. Fonte da marca do usuário: pedir o arquivo `.ttf` ou `.otf`. Dizer na resposta qual foi usada.

## 5. Projeto Remotion ou pedido de Remotion

O plugin não ensina Remotion. Com projeto ou pedido explícito:

1. **Composição e renderização** ficam com as skills oficiais, `remotion-dev/skills`. Se já estiverem instaladas (por exemplo, `/remotion-best-practices`), seguir por elas. Se não, mostrar o comando para o usuário aprovar, dizendo que são instruções de terceiros para o Claude, e não escrever a composição de memória: `npx skills add remotion-dev/skills` (o `npx remotion skills add` só existe nas versões recentes da CLI do Remotion).
2. **Aviso de licença, sempre**: o Remotion é gratuito para pessoa física, organização sem fins lucrativos e empresa de até 3 pessoas; acima disso, a licença é paga; órgão público e instituição de ensino precisam de autorização por escrito do Remotion para usar a licença gratuita (regras conferidas para esta skill em 2026-12-25: citar assim, sem dizer que leu o site agora). A skill só avisa: quem confere o enquadramento é o usuário, em https://www.remotion.dev/license, antes de usar.
3. **Pós-processamento com FFmpeg** continua aqui: juntar a abertura renderizada ao vídeo, som, cor, legenda e exportação.
4. Oferecer a alternativa sem Remotion (seção 2) e **terminar com uma pergunta só**: instalar as skills oficiais ou fazer com `drawtext` (e qual é o título, se o pedido não trouxe). Avisar dos outros downloads do caminho com Remotion: `npm install`, se não há `node_modules`, e um navegador, na primeira renderização. Sem a resposta, nenhum vídeo é gerado.

Detalhes, preços com data e o que pedir na renderização: `references/remotion.md`.

## 6. Autoverificação e resposta

- Ler como imagem os PNG das linhas `quadro:` (entrada, texto parado, saída e depois do texto) na prévia e no final: texto inteiro dentro do quadro, legível sobre o fundo, sem quadradinhos, sem cobrir rosto ou informação importante. Cobriu: mudar `--posicao` ou `--inicio`.
- Conferir com `ffprobe` a duração: `titulo`, igual à da origem; `abertura`, origem + cartão.
- Dizer na resposta: o texto, o motor e por quê, a fonte, quando o texto entra, para e sai, a duração de antes e depois, as linhas `nota:`, e o que não foi verificado (o movimento foi conferido em quadros parados, não assistido; o som não foi ouvido).
- Vídeo que ainda vai receber corte, efeito ou cor: o título vem depois do corte e da cor, e antes da legenda e da exportação.
