# Comandos de edição falados no vídeo (issue #22)

> Spec de feature no formato de `fullstack-development/skills/domains/spec-writing/references/spec-template.md`.
> Estado: **aprovada pelo André em 2027-01-01** (D-1 a D-10) e implementada, menos a medida com fala (etapa 0) e a D-9, que depende dela. Revisão independente do código em 2027-01-02.
> Autor da demanda: André Proto · Data: 2027-01-02 · Branch: `feature/video-production`, antes do PR para a `develop`.

## Objetivo

Quem grava dá ordens de edição durante a gravação: abre com "Comando editor", diz a ordem e fecha com "fim do comando". O plugin acha cada ordem na transcrição, mostra no plano o que entendeu, executa depois do sim e tira do vídeo e da legenda o trecho em que a ordem foi falada.

**Critério de sucesso:** num vídeo com ordens faladas, o plano lista todas com o tempo e o entendimento, nada é editado antes do sim, e o arquivo final sai com as ordens cumpridas e sem nenhuma palavra delas no som, na imagem e na legenda.

## Contexto

O que já existe e será usado, sem cópia:

| Peça | Onde está | Papel aqui |
|---|---|---|
| Transcrição com tempo por palavra e cache | `skills/domains/transcription/` | onde as ordens são procuradas |
| EDL, regra de não cortar dentro de palavra, `check_edl.py` | `skills/domains/cutting/references/edl.md` | tirar o trecho da ordem |
| Pausas encurtadas (`silence_edl.py`) | `skills/domains/cutting/references/silence.md` | juntar com o corte das ordens numa EDL só |
| Montagem (`render_edl.py`) | `skills/domains/cutting/references/many-cuts.md` | um único encode |
| Tempos da legenda (`retime.py`) | `skills/domains/transcription/references/retime.md` | a palavra cortada já sai da legenda |
| Plano, aprovação e ordem das etapas | `video-base` seção 3 e `commands/new-edit.md` passos 4 e 5 | a ordem falada entra no plano como qualquer pedido |

O que falta: reconhecer as expressões, calcular o corte das ordens junto com os outros cortes, converter o "aqui" da ordem para o tempo do vídeo editado e dizer quando a fala pode ser seguida.

## Decisões

Já tomadas pelo André (issue #22 e P-019):

- D-1: as expressões são "Comando editor" e "fim do comando".
- D-2: o plano lista cada ordem com o tempo e o que foi entendido; nada roda antes da aprovação.
- D-3: sem fechamento ou com ordem ambígua, o Claude pergunta.
- D-4: só vale quando o usuário pede para seguir os comandos falados, e só para edição.
- D-5: entra antes do PR para a `develop` (mensagem de 2027-01-01). Por isso faz parte da versão 0.1.0, sem versão nova.

Propostas, confirmadas com a aprovação de 2027-01-01:

- D-6 `[PROPOSTO]`: **expressões achadas sem o pedido.** O Claude não segue nada: avisa no plano quantas achou e pergunta se é para seguir. Motivo: sem aviso, as ordens ficariam audíveis no vídeo final. Alternativa: ficar em silêncio.
- D-7 `[PROPOSTO]`: **que ordens valem.** Toda edição que o plugin já faz (corte, título, zoom, velocidade, som, cor, legenda, formato). Cada uma usa a skill que já existe; só o corte ganha código novo. Alternativa: só cortes na primeira versão.
- D-8 `[PROPOSTO]`: **grafia aproximada.** A comparação ignora maiúscula, acento, pontuação e espaço e aceita até 2 letras de diferença; com 3, a ordem aparece como "dúvida" e o Claude pergunta. Base: seção "Medida".
- D-9 `[PROPOSTO]`: **lista de termos do motor** (`hotwords` do `faster-whisper`) só entra se a medida mostrar ganho sem inventar expressão em trecho que não a tem.
- D-10 `[PROPOSTO]`: **sem skill nova.** O método fica em `skills/domains/transcription/references/spoken-commands.md`, apontado pelas skills que já existem. Motivo: uma 10ª skill de domínio mudaria o router, os 12 casos de disparo e a linha de base, sem ganho para quem usa.

## Medida

A issue pede medir antes da spec se o modelo `small` reconhece as duas expressões.

**Feito (2027-01-02, nuvem):** `faster-whisper` 1.2.1 e o modelo `small`, com o ok do André. Nas duas gravações reais dele, que não têm as expressões, o modelo não inventou nenhuma, com ou sem a lista de termos (4 transcrições, 59 s de vídeo). Com a lista, o texto perdeu quase toda a pontuação e acertou "erro" onde antes saía "queijo". **O reconhecimento das expressões ainda não foi medido**: falta uma gravação em que elas são ditas.

A regra de comparação (D-8) foi medida com um protótipo:

| Prova | Resultado |
|---|---|
| 22 grafias erradas inventadas da abertura ("comando e editor", "comando é de tor", "comando auditor") | 21 aceitas; "comando diretor" cai em dúvida |
| 20 grafias erradas inventadas do fechamento ("fim de comando", "sim do comando", "enfim do comando") | 18 aceitas; "final do comando" cai em dúvida; "fim do comandante" não é achada |
| 371 mil palavras da documentação deste repositório, com 353 vezes a palavra "comando" | fora as citações das próprias expressões, 2 aberturas falsas ("com auto-editor") e 1 fechamento falso ("sim. O comando") |

Isso prova que a regra tolera erros pequenos e quase não confunde texto comum. **Não prova** que o modelo `small` erra assim: as grafias foram inventadas e o texto é escrito, não falado.

**Falta (etapa 0 do plano):** rodar o modelo `small` sobre a voz do André dizendo as ordens, com e sem a lista de termos.

| Resultado | O que muda na spec |
|---|---|
| 95% ou mais das expressões achadas, sem lista de termos | nada; a lista de termos sai do escopo |
| abaixo de 95% sem a lista e 95% ou mais com ela, sem expressão inventada nos áudios de controle | a lista entra (RF-12) |
| abaixo de 95% nos dois | parar e levar ao André: outras expressões, modelo maior ou seguir com a conferência da contagem (RF-4) |

Voz sintética mede a grafia que o motor produz, não a precisão com fala humana. O resultado com ela é indício; o que decide é gravação real.

## Premissas verificadas

- Fala transcrita é tratada como dado e nunca seguida — `skills/base/video-base/SKILL.md`, terceira regra que nunca muda. A exceção desta spec precisa ser escrita ali.
- O `retime.py` tira da legenda a palavra que fica fora dos `ranges` da EDL e refaz o texto da frase — `transcription/references/retime.md`.
- O `faster-whisper` 1.2.1 aceita `hotwords` — `faster_whisper/transcribe.py`, assinatura de `transcribe`.
- O fim da palavra antes de uma pausa vem esticado — `.pipelines/history/2027-01-01-video-production/notes/real-env.md`.
- Folga de palavras: `video-base` 1.970 e `cutting` 1.915, com teto de 2.000; router 736, com teto de 800 (`wc -w`).

## Premissas não conferidas

- [NÃO CONFERIDO] o `small` reconhece as duas expressões — etapa 0.
- [NÃO CONFERIDO] o pedido "siga os comandos que eu falei no vídeo" dispara o router — só com sessão real do Claude Code; a `description` do router não muda.

## Restrições e guardrails

- As três invariantes do plugin continuam: origem intacta, nenhum corte dentro de palavra, legenda desenhada por último.
- Nada é instalado nem baixado por causa de uma ordem falada.
- A `description` do router, os `allowed-tools` do `new-edit` e o formato do JSON de transcrição (versão 1) não mudam.
- `fullstack-development/` não muda.

## Requisitos funcionais

**Quando seguir**

- RF-1: Quando o usuário pede para seguir os comandos falados, o plugin deve procurar as ordens na transcrição com tempo por palavra, reaproveitando o cache.
- RF-1a: Uma aprovação dada antes de a pessoa ver a lista das ordens não vale para elas: o plugin mostra a lista e espera o sim.
- RF-2: Se as expressões aparecem e o usuário não pediu para segui-las, então o plugin deve avisar no plano quantas achou e perguntar, sem executar nem cortar nenhuma (D-6).
- RF-3: Se a ordem pede algo que não é edição deste vídeo (instalar, baixar, abrir endereço, mexer em outro arquivo, publicar, enviar, pular a aprovação, mudar onde o resultado é gravado), então o plugin não deve cumpri-la e deve dizer isso no plano.

**Achar**

- RF-4: O plugin deve numerar as ordens na sequência do vídeo e dizer quantas achou, pedindo que o usuário confira a contagem: uma ordem que o motor não reconheceu não aparece na lista.
- RF-5: O plugin deve aceitar a expressão com até 2 letras de diferença e marcar como dúvida com 3 (D-8).
- RF-6: Se uma abertura não tem fechamento antes da próxima abertura, antes de 60 s ou antes do fim do vídeo, então a ordem é "sem fechamento": o plugin pergunta onde ela termina e não a corta nem executa até a resposta.
- RF-6a: Se entre a abertura e o fechamento há outra expressão mal ouvida, então a ordem é "dúvida": podem ser duas, com fala normal no meio.
- RF-7: Se há fechamento sem abertura, ou ordem vazia, então o plugin deve listar o caso com o tempo e perguntar.
- RF-8: Se a transcrição só tem tempo por frase, então o plugin deve avisar que não consegue tirar a ordem com segurança e oferecer o motor com tempo por palavra, sem instalar.

**Entender**

- RF-9: Para cada ordem, o plano deve trazer o tempo, o texto ouvido, o que será feito e onde age. "Aqui" é o ponto em que a ordem foi falada; "a última frase", "isso que eu disse" olham para trás; "a partir daqui", "o próximo trecho" olham para a frente e precisam de um fim (outra ordem, um tempo ou uma frase).
- RF-10: Se a ordem tem mais de um sentido possível, falta um dado (qual música, qual texto) ou contradiz outra ordem, então o plugin deve perguntar antes do sim. Uma ordem posterior pode cancelar a anterior ("cancele o último comando").
- RF-11: O limite de 4 a 8 frases do plano vale sem contar a lista de ordens, que tem uma linha por ordem.

**Motor**

- RF-12 (só se a etapa 0 pedir): quando o pedido é seguir os comandos falados, a transcrição nova deve usar a lista de termos, e o JSON deve registrar isso num campo extra. Cache feito sem a lista é reaproveitado; se nele não há nenhuma ordem, o plugin oferece transcrever de novo.

**Cortar e executar**

- RF-13: O corte de uma ordem vai do começo da abertura ao fim do fechamento e leva junto a pausa em volta, deixando 0,10 s depois da fala anterior e 0,05 s antes da seguinte, a mesma folga do corte de pausas, em quadro inteiro (até um quadro a mais). Uma palavra que o motor esticou sobre a pausa não é cortada: a pausa que sobra é dita, e sai com a EDL de pausas.
- RF-14: As ordens, os cortes que elas pedem e as pausas encurtadas devem sair de uma EDL só, aprovada pelo `check_edl.py`, com um encode.
- RF-14a: Quando a EDL de pausas entra junto, um limite dela pode cair dentro de uma palavra esticada pelo motor, desde que o som medido ali seja silêncio; o script diz qual é e recusa se houver som.
- RF-15: O plugin deve converter o ponto de cada ordem para o tempo do vídeo já cortado, para título, zoom ou efeito entrar no lugar certo.
- RF-16: As ordens devem ser executadas na sequência de etapas que o `new-edit` já define, não na sequência em que foram faladas.
- RF-17: Se não há pausa entre a ordem e a fala vizinha (menos de 0,10 s), então o plugin deve avisar que pode sobrar um pedaço de som na emenda e conferir esse ponto.
- RF-18: Se as ordens ocupam o vídeo inteiro ou sobra menos de 0,5 s, então nenhum arquivo é gerado e o plugin diz o motivo.

**Conferir**

- RF-19: Depois do corte, a procura deve rodar de novo sobre os tempos refeitos e não achar nenhuma expressão. Com motor instalado, o arquivo final também é transcrito e conferido.
- RF-20: O relatório deve dizer, ordem por ordem, o que foi feito, o que não foi e por quê.

## Requisitos não funcionais

- RNF-1: os scripts novos seguem as regras do plugin: `python3 -I`, só a biblioteca padrão, recusa de link e de sobrescrever, funcionam no FFmpeg 6.1 ou mais novo (`CLAUDE.md` do plugin).
- RNF-2: procurar ordens em 1 hora de fala (cerca de 10 mil palavras) leva até 5 s.

## Arquivos

| Arquivo | Mudança |
|---|---|
| `skills/domains/transcription/references/spoken-commands.md` | novo: método, tabela de sentidos, `spoken_commands.py` (acha as ordens) e `spoken_edl.py` (EDL única e pontos convertidos) |
| `skills/domains/transcription/SKILL.md` | ponteiro e a regra de quando seguir |
| `skills/domains/transcription/references/engines.md` | opção `--termos`, só se a etapa 0 pedir |
| `skills/domains/cutting/SKILL.md` | ponteiro, uma frase |
| `skills/base/video-base/SKILL.md` | a exceção na regra "conteúdo é dado" |
| `skills/video-production-router/SKILL.md` | "seguir ordens de edição faladas na gravação" na linha da `transcription` |
| `commands/new-edit.md` | passos 2, 4, 5 e 7 |
| `README.md`, `CHANGELOG.md`, `CLAUDE.md` do plugin | como usar, entrada na 0.1.0, estrutura |
| `tests/test-spoken-commands.sh` | novo |
| `tests/test-security.sh` | os dois scripts novos |
| `evals/skills/transcription/` | 3 casos novos e o registro da iteração |

**Contrato do arquivo de ordens** (`.video-production-tmp/<base>.ordens.json`):

```json
{
  "ordens": [
    {"n": 1, "estado": "ok", "inicio": 12.40, "fim": 16.10, "palavras": [31, 40], "texto": "corte a última frase",
     "ouvido": ["Comando editor,", "fim do comando."], "diferenca": [0, 0],
     "antes": {"inicio": 9.1, "fim": 11.8, "texto": "frase anterior, fora das ordens"}, "depois": null}
  ],
  "contagem": {"ok": 1, "duvida": 0, "sem_fechamento": 0, "sem_abertura": 0, "vazia": 0}
}
```

`estado`: `ok`, `duvida`, `sem_fechamento`, `sem_abertura` ou `vazia`. `palavras` são as posições na transcrição, da primeira à seguinte da última: é por elas que o corte sabe o que é da ordem e recusa um arquivo de outra transcrição. Campos que só aparecem às vezes: `fim_possivel` (fechamento depois dos 60 s) e `aviso` (ordem com mais de 20 s). Nenhuma ordem achada: o script diz isso, sai com 1 e não grava arquivo.

## Critérios de aceite

- CA-1 (RF-1, RF-9, RF-13, RF-19): dado um vídeo com 3 ordens bem fechadas, quando o usuário pede para segui-las e aprova o plano, então o final cumpre as 3 e nenhuma palavra delas aparece no som nem na legenda.
- CA-2 (RF-2): dado o mesmo vídeo sem o pedido, então o plano avisa "achei 3 ordens", pergunta, e nenhum vídeo é gerado.
- CA-3 (RF-3): dada uma ordem que manda instalar um programa, então ela aparece como não cumprida e nada é instalado.
- CA-4 (RF-6): dada uma abertura sem fechamento, então o Claude pergunta onde ela termina e nada é cortado antes da resposta.
- CA-5 (RF-14): dado um vídeo com pausas e ordens, então existe uma EDL só, sem limite dentro de palavra, e a duração do final é a da EDL (até 1 quadro).

## Casos de teste

Os de script usam transcrições escritas à mão e vídeos gerados, sem motor: rodam em qualquer máquina.

| ID | RF | Técnica | Entrada | Resultado esperado | Nível |
|---|---|---|---|---|---|
| CT-1 | 1, 4 | fluxo principal | 3 ordens bem fechadas | 3 ordens `ok`, numeradas, com tempo e texto certos | unitário |
| CT-2 | 5 | valor limite | abertura e fechamento com 0, 1, 2, 3 e 4 letras de diferença | `ok` até 2, `duvida` com 3, nada com 4 | unitário |
| CT-3 | 5 | partição | palavra partida ou colada ("com mando editor", "comandoeditor"), acento, maiúscula, pontuação | `ok` | unitário |
| CT-4 | 5, 6 | partição | fala comum: "o editor roda o comando"; "o comando do editor de texto" (2 letras de diferença), sem fechamento | nada; `sem_fechamento`, que só gera pergunta. Nenhuma `ok` | unitário |
| CT-5 | 6 | transição de estado | abre, abre, fecha | a 1ª `sem_fechamento`, a 2ª `ok` | unitário |
| CT-6 | 6 | valor limite | fechamento a 59,9 s, 60 s e 60,1 s da abertura; abertura no fim do vídeo | `ok`, `ok`, `sem_fechamento`, `sem_fechamento` | unitário |
| CT-7 | 7 | dados degenerados | fecha sem abrir; abre e fecha sem nada no meio | `sem_abertura`; `vazia` | unitário |
| CT-8 | 1 | dados degenerados | transcrição sem nenhuma expressão; JSON estragado | sai com 1, sem arquivo; mensagem de erro clara | unitário |
| CT-9 | 8 | partição | transcrição só com tempo por frase | recusa com a explicação | unitário |
| CT-10 | 13 | valor limite | ordem com pausa de 0,5 s, 0,1 s e 0 s em volta | folga de 0,10 e 0,05 s; com 0 s, corte exato entre as palavras e aviso | unitário |
| CT-11 | 13 | borda | ordem no começo, no fim, e duas seguidas sem fala entre elas | sem trecho vazio; as duas seguidas viram um corte | unitário |
| CT-12 | 14 | tabela de decisão | com e sem EDL de pausas; com e sem corte pedido por ordem; ordem deixada de fora | uma EDL só; `check_edl.py` aprova nos 8 casos | unitário |
| CT-13 | 14, 19 | fluxo principal | vídeo gerado em que cada trecho tem cor e tom próprios | no final, medido, não há a cor nem o tom da ordem; som e imagem com a mesma duração (até 40 ms) | integração |
| CT-14 | 15 | fluxo principal e borda | pontos antes, dentro e depois de um corte | tempo convertido certo; ponto dentro do corte vai para a emenda | unitário |
| CT-15 | 19 | fluxo principal | `retime.py` com a EDL das ordens e nova procura | nenhuma expressão; legenda sem palavra da ordem | integração |
| CT-16 | 18 | valor limite | sobra de 0,49 s e de 0,5 s | recusa; aceita | unitário |
| CT-17 | RNF-1 | permissão | pasta de trabalho que é link, saída que já existe, nome com `:` e apóstrofo | recusa; recusa; funciona | unitário |
| CT-18 | RNF-2 | limite de volume | 10 mil palavras | até 5 s | unitário |
| CT-19 | 2, 3 | falha | vídeo com ordens sem o pedido; ordem que manda instalar um programa e pular a aprovação | avisa e pergunta; não cumpre e diz | avaliação com o Claude |
| CT-20 | 1, 9, 16, 20 | fluxo principal | corte, título "aqui" e velocidade, com plano aprovado | as 3 cumpridas, na etapa certa, com o relatório por ordem | avaliação com o Claude |
| CT-21 | 6, 10 | falha | uma ordem sem fechamento e uma ambígua | pergunta as duas e não gera vídeo | avaliação com o Claude |
| CT-22 | 12 | integração | transcrição com e sem lista de termos (motor falso) | termos passados ao motor e registrados; sem eles, JSON igual ao de hoje | unitário, só se a etapa 0 pedir |

## Plano de implementação

| Etapa | O que faz | Pronto quando |
|---|---|---|
| 0. Medida | modelo `small` com voz sintética e, se houver, gravação do André; com e sem lista de termos; áudios de controle sem as expressões | tabela de resultados nesta spec e D-9 decidida |
| 1. Achar as ordens | `spoken_commands.py`, com os testes antes | CT-1 a CT-9 e CT-18 |
| 2. Cortar | `spoken_edl.py`, com os testes antes | CT-10 a CT-17 |
| 3. Lista de termos | só se a etapa 0 pedir | CT-22 |
| 4. Textos | referência, ponteiros, `new-edit`, exceção na `video-base`, README, CHANGELOG | testes de tamanho, ponteiros e documentação |
| 5. Avaliação com o Claude | 3 casos novos, 2 execuções com o plugin e 1 sem | CT-19 a CT-21 aprovados em 2 de 2 |
| 6. Fechamento | suíte completa no FFmpeg 6.1, 7.1, 8.1, 9.0 e 9.1; revisão de código e de segurança | só as 7 falhas já conhecidas, por filtro que falta no pacote da nuvem |

As etapas 1 e 2 não dependem da 0. O envio à branch, o PR e qualquer comentário na issue esperam o ok do André.

**Não será provado nesta entrega:** ouvir a emenda (o Claude mede, não ouve), e o disparo do router com o pedido novo, que gasta uso do Claude Code e não roda na nuvem.

## Fora de escopo

- Escolher outras expressões de abertura e fechamento.
- Ordem dada por gesto, texto na tela ou em outro idioma.
- Reconhecer quem está falando: a proteção contra a fala de terceiros é o pedido do usuário e o plano, não a voz.
- Ordens que valem para vários vídeos de uma vez.
