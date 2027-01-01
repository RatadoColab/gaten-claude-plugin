# PENDING — video-production

Pendências do pipeline. No fechamento, as abertas viram issues do GitHub em `RatadoColab/gaten-claude-plugin` (destino de pendências do projeto, ver `RUNBOOK.md`), criadas só com autorização do André. Ver D2 do `PLAN.md`.

## P-001 — `check-proofs.sh` reprova prova manual em locale C
- Registrada em: 2026-12-22
- Contexto: `fullstack-development/scripts/check-proofs.sh` usa `grep -niE 'n[ãa]o exercitado'`; com `LANG` vazio o colchete casa um byte e a seção "Não exercitado" não é achada. Herdado do ponto A; fora de escopo (não se altera `fullstack-development/`). Contorno: rodar os scripts com `LC_ALL=C.UTF-8` (RUNBOOK).
- Dono: sem dono (sugestão: André, como issue do `fullstack-development`)
- Pronto quando: o script acha a seção em qualquer locale ou documenta a exigência de UTF-8.

## P-002 — Invariante 3 (ordem de queima) sem check por script
- Registrada em: 2026-12-22
- Contexto: a spec não define check que prove a ordem de queima da legenda; hoje depende das `expectations` do grader e das revisões R4 e R6.
- Dono: sem dono
- Pronto quando: o André decide se aceita a cobertura por grader e revisão ou se a fase 08 ganha um check (ex.: comparar quadro com legenda × quadro reenquadrado).

## P-003 — Formato da tag: D-20 × `claude plugin tag` (resolvida)
- Registrada em 2026-12-22. Resolvida em 2026-12-30 (fase 17, D63): o André escolheu `video-production--v0.1.0`; D-20 e CT-29 da spec emendados.

## P-004 — Caso do hook com lista de filtros cortada falhava às vezes (resolvida)
- Registrada em 2026-12-22 (fase 06). Resolvida em 2026-12-31 (fase 18, D65): o hook conta o prazo em segundos inteiros e, se o relógio virava antes de o vigia parar a lista de filtros, saía sem ler os encoders já respondidos. No momento ruim do relógio, 9 de 32 rodadas falhavam; depois do segundo acerto (D68), nenhuma de 40. No bash 3.2 do macOS resta uma janela pequena; `test-session-start.sh detection` tem um caso que reproduz a falha sempre.

## P-005 — Scripts da `effects` paravam em origem RGB e em Opus para MOV (resolvida)
- Registrada em 2026-12-25 (fase 14). Resolvida em 2026-12-31 (fase 18, D65): `hide.py`, `reframe.py`, `speed.py` e `join.py` aceitam origem RGB (convertida e marcada em BT.709), Opus com saída `.mov` vira AAC, e `%` no nome não estraga os quadros de conferência (`test-security.sh sources` e `names`).

## P-006 — Legenda depois de um corte, fora do comando `new-edit` (resolvida)
- Registrada em 2026-12-25 (fase 15). Resolvida em 2026-12-31 (D67, escolha do André): o `retime.py` mora em `references/retime.md` da `transcription`, com uma tabela do que passar em cada caso; `cutting`, `captions`, `effects`, `motion-graphics` e o comando apontam para ele (`test-new-edit-retime.sh pointers`). O caminho por linguagem natural, com o Claude lendo as skills, é exercitado nas fases 19 e 20.

## P-007 — FFmpeg 7.1 ignora `-color_primaries` e `-color_trc` (resolvida)
- Registrada e resolvida em 2026-12-30 (fase 16, D62). Falta só repetir no FFmpeg 6.1, na homologação (fase 19).

## P-008 — Comandos de instalação das skills diferentes dos do README (resolvida)
- Registrada em 2026-12-30 (fase 17). Resolvida em 2026-12-31 (D67): `ffmpeg-full` e a linha do `PATH` no macOS, Pillow pelo pacote do sistema e `python` no lugar de `python3` no Windows; `test-docs.sh installs` compara com o README. Os comandos do macOS e do Windows continuam por conferir numa máquina real (fase 19).

## P-009 — `ffprobe` aprovado de antemão no comando `new-edit` (resolvida)
- Registrada e resolvida em 2026-12-31 (fase 18 e D67). O André escolheu a opção A: `Bash(ffprobe:*)` saiu do `allowed-tools`, com D-17 da spec emendada; `test-new-edit-frontmatter.sh` reprova se voltar.

## P-010 — Gravação de tela com taxa variável é lida como 60 fps constantes (resolvida)
- Resolvida em 2026-12-31 (D70, escolha do André): a `video-base` mede o tempo de todos os quadros em todo inventário; fixture F16 e `test-screen-recording.sh fps cut`.
- Registrada em: 2026-12-31 (fase 05, gravação de tela real)
- Contexto: a `video-base` só suspeita de VFR quando `r_frame_rate` difere de `avg_frame_rate`. No MKV do gravador de tela os dois dizem 60, e o vídeo tem 28,4 quadros por segundo, com até 963 ms sem quadro novo. A amostra de 2 s da `inventory.md` também pode enganar: numa origem sintética que imita o caso, os 2 primeiros segundos são regulares e o resto não.
- Efeito, medido na origem sintética (nenhum vídeo real foi editado): sem a passada para CFR, um corte que começa num trecho parado adianta a imagem em relação ao som (0,8 s no teste; com a passada para CFR, certo). A `export` sozinha sai certa, em 60 fps constantes. O fps do inventário sai errado, e a junção escolhe 60 em vez de 30.
- Proposta: medir sempre os tempos de todos os quadros (`packet=pts_time`, sem decodificar), dizer VFR pelos intervalos e usar a média medida, não a declarada; quando quase todos os intervalos são iguais, o destino é o fps desse intervalo (30, e não 29,97, no celular). Muda a seção 2 e a 6 da `video-base`, a `inventory.md` e ganha um fixture novo com teste. Os scripts que leem `avg_frame_rate` ficam como estão se a passada para CFR vier antes.
- Dono: André decide (muda regra de skill aprovada). Sugestão: antes da fase 19.
- Pronto quando: o fixture novo é dado como VFR no inventário e o corte num trecho parado sai com imagem e som juntos.

## P-011 — Zumbido grave esconde as pausas na remoção de silêncio (resolvida)
- Resolvida em 2026-12-31 (D70, escolha do André): sem nenhuma pausa achada, o script mede de novo sem os graves e avisa; fixture F17 e `test-screen-recording.sh hum`. Limite conhecido: se o arquivo tiver uma única pausa sem zumbido (por exemplo, o microfone que abre depois), a segunda medida não acontece. Zumbido de 180 Hz ou mais e chiado forte também continuam escondendo as pausas (D71).
- Registrada em: 2026-12-31 (fase 05, gravação de tela real)
- Contexto: a `cutting` procura pausas com `silencedetect=noise=-35dB:d=0.5`. A gravação de tela tem um zumbido grave constante perto de −25 dB: a detecção acha 0 pausas, e a skill responderia que não há pausa longa. Com os graves abaixo de 120 Hz filtrados só na medida, aparecem 3 pausas, 5,6 s dos 14,4 s.
- Proposta: quando a detecção achar 0 pausas, medir de novo com `highpass=f=120` aplicado duas vezes, só na medida (o som entregue não muda), e contar ao usuário; oferecer a limpeza da `audio`. Muda `silence.md` e o script de pausas.
- Dono: André decide (muda regra de skill aprovada, D-14). Sugestão: antes da fase 19.
- Pronto quando: um fixture com voz simulada e zumbido tem as pausas achadas, e o F1 e o F3 dão o mesmo resultado de hoje.

## P-012 — Com zumbido, a `transcription` pode dizer que não há fala (resolvida)
- Resolvida em 2026-12-31 (D72, escolha do André): o comando de "Há fala?" mede sem os graves; `test-screen-recording.sh speech`.
- Registrada em: 2026-12-31 (correção da P-011, gravação de tela real)
- Contexto: sem motor de transcrição, a skill mede o nível de cada meio segundo e trata "menos de 1 dB de variação por vários segundos" como sinal constante, sem fala. Na gravação de tela, o zumbido segura o nível entre −25,3 e −24,4 dB em quase todo o vídeo, inclusive onde há voz; sem os graves, a variação vai de −28 a −46 dB. A skill pode dizer que instalar um motor não resolve, com fala no vídeo.
- Proposta: medir sempre sem os graves nesse comando de `engines.md` ("Há fala?"), com teste no F17. Mesma causa da P-011, em outra skill, por isso não entrou na D70.
- Dono: André decide. Sugestão: antes da fase 19.
- Pronto quando: o F17 deixa de parecer sinal constante e o F1 continua parecendo tom.

## P-013 — A exportação e a abertura escolhem o fps pelo cabeçalho (resolvida)
- Resolvida em 2026-12-31 (D72, escolha do André): `--fps` no `export.py` e na abertura do `titulo.py`, com o destino medido no inventário; `test-screen-recording.sh export opening`.
- Registrada em: 2026-12-31 (revisão da D70; anterior a ela)
- Contexto: `export.py` (`presets.md`) e `titulo.py` (`drawtext.md`) decidem VFR e fps pelo cabeçalho. Uma gravação de tela que declara 60 e tem 28 sai em 60 fps constantes, sem a nota de VFR; um celular de 30 fps com quadros perdidos sai em 29,97, e o inventário diz 30. Imagem e som continuam juntos: o efeito é um fps diferente do informado e quadros repetidos.
- Proposta: `export.py` e `titulo.py` ganham `--fps`, e as skills passam o destino medido no inventário.
- Dono: André decide. Sugestão: junto com a P-012.
- Pronto quando: o F16 exportado sai no fps de destino do inventário, com a nota de VFR.

## P-014 — Efeitos e estabilização param numa gravação de tela que termina parada (resolvida)
- Resolvida em 2026-12-31 (D80, escolha do André): a `video-base` pede a passada CFR antes de velocidade, transição, zoom e estabilização; a abertura guarda o fim do som sem `--fps`. Os cinco scripts passam com uma tela que termina parada (`test-sources.sh header`).
- Registrada em: 2026-12-31 (varredura da mesma família, D72; anterior a ela)
- Contexto: com o F16 direto, `speed.py`, `join.py` e a estabilização reprovam a própria saída (`PROBLEMA`: imagem e som com durações diferentes), porque a imagem acaba antes do som. O zoom num vídeo (`zoompan`, em `reframe.md`) manda usar a taxa do cabeçalho, e num VFR isso muda a duração da imagem. O zoom só é pego pela conferência final. A abertura sem `--fps` corta o som que passa do último quadro, sem avisar (com `--fps`, corrigido na D73). Um GIF do vídeo inteiro também é reprovado pela duração. Com a passada para CFR que repete o último quadro (`inventory.md`), `speed.py` a 2×, `join.py`, `stabilize.py`, `hide.py` e `reframe.py` passam.
- Proposta: a `video-base` manda fazer essa passada antes de velocidade, transição, zoom e estabilização, e não só antes de cortar e juntar; uma linha em `reframe.md`; e a abertura guarda o fim do som também sem `--fps`.
- Dono: André decide. Não atrapalha a fase 19, que não exercita esses efeitos em gravação de tela.
- Pronto quando: os cinco scripts passam com o F16 seguindo a `video-base`.

## P-015 — `new-edit`: limite de 3 correções não alcança a busca de ajustes, e final a 8 kHz passou
- Registrada em: 2026-12-31 (fase 19, CT-23)
- Contexto: com "no máximo 50 KB, minuto inteiro e com som" no F6, o comando fez várias codificações em `.video-production-tmp/` por cerca de 5 minutos, sem contá-las como correção, e entregou 47.466 bytes (256×144, 3 fps, áudio a 8 kHz) com `correções: 0 de 3`. O passo 7 do `new-edit` exige 48 kHz na autoverificação; o desvio foi informado, mas não tratado como problema. O pedido era viável, então o CT-23 não provou o limite.
- Dono: André decide
- Pronto quando: o comando limita as tentativas de ajuste e trata os requisitos do passo 7 que o pedido obriga a quebrar, ou a decisão de deixar como está fica registrada.

## P-016 — `cutting` com ruído de fundo alto: pausas acima de 0,15 s e versão extra sem aprovação (resolvida)
- Resolvida em 2026-12-31 (D80, escolha do André): a `cutting` mede o ruído e a fala para escolher o limiar, e cortes diferentes dos aprovados pedem um novo sim.
- Registrada em: 2026-12-31 (fase 19, gravação de tela real)
- Contexto: com ruído de fundo alto, o Claude mediu as pausas pela energia da voz e, depois do plano aprovado, o resultado ficou com pausas de até 0,73 s (D-14 prevê 0,15 s). Ele informou isso e gerou também uma segunda versão, com cortes que não tinham sido aprovados. O André achou as edições boas.
- Dono: André decide
- Pronto quando: a skill diz como medir pausas com ruído alto e manda pedir aprovação antes de cortes diferentes, ou a decisão de deixar como está fica registrada.

## P-017 — Linha do hook diz `faster_whisper=não` com o pacote no ambiente do plugin (resolvida)
- Resolvida em 2026-12-31 (D80, escolha do André): o hook olha também o ambiente virtual do plugin (`test-sources.sh hook`).
- Registrada em: 2026-12-31 (fase 19)
- Contexto: o `faster-whisper` 1.2.1 está em `~/.cache/video-production/venv`, onde o README manda instalar, mas o `session-start.sh` só procura no `python3` do sistema. Em "analise este vídeo" (só `video-base` lida), o Claude disse que nenhum motor de transcrição foi encontrado, o que é falso.
- Dono: André decide
- Pronto quando: a análise não afirma que falta motor quando ele está no ambiente do plugin.

## P-018 — Transcrição com `faster-whisper` falha numa instalação nova (PyAV 19) (RESOLVIDA em 2026-12-31: D75)
- Registrada em: 2026-12-31 (fase 19, teste de legenda)
- Contexto: o comando do README instala `faster-whisper` 1.2.1 com `av` 19.1.0, e `transcribe(<arquivo>)` para com `TypeError: open() got an unexpected keyword argument 'metadata_errors'` (reproduzido fora do teste). O `transcribe_fw.py` de `transcription/references/engines.md` passa o caminho do WAV (linha 98). No teste, o Claude alterou a cópia do script para entregar o áudio decodificado com `wave` e `numpy`.
- Dono: André decide
- Pronto quando: o script transcreve com `av` 19 sem remendo.

## P-019 — Comandos de edição falados no vídeo, entre palavras-chave (feature)
- Registrada em: 2027-01-01 (fase 20, conferência dos vídeos reais)
- Contexto: o André quer dar ordens enquanto grava. Aberta com "Comando editor" e fechada com "fim do comando" (palavras escolhidas por ele), a fala entre as duas é uma ordem de edição: o Claude executa e tira o trecho da ordem do vídeo e da legenda. Hoje a fala "corte este trecho" é só transcrita.
- Desenho proposto na conversa, a detalhar na spec: o plano lista cada ordem com o tempo e o que foi entendido, e nada é executado antes da aprovação; sem o fechamento, ou com ordem ambígua, perguntar; a ordem diz onde age ("corte a última frase", "corte desde ..."); só vale quando o usuário pede para seguir os comandos falados, e só para edição, porque a fala de um vídeo de terceiros é dado, não instrução.
- Risco a medir: o modelo `small` errou palavras curtas ("queijo" por "erro"); testar se ele reconhece "Comando editor" e "fim do comando", com variações de grafia e com a lista de termos do motor.
- Dono: André (fazer depois da fase 20, como feature própria com spec)
- Pronto quando: a feature tem spec aprovada e implementada, ou o André desiste dela.

## P-020 — `test-sources.sh` reprovava no FFmpeg 6.1, sem defeito de skill (RESOLVIDA em 2027-01-01: D91)
- Registrada em: 2027-01-01 (encerramento, suíte rodada na nuvem)
- Contexto: no FFmpeg 6.1.1, a versão mínima, 8 verificações do caso `tags` falhavam. No 6.1, `format=yuv420p` converte a faixa cheia do celular para limitada e grava a marca certa; no 7.1 ou mais novo, mantém a faixa cheia. O teste comparava a saída com a origem e contava essa conversão como defeito. Conferido nos pixels: a cor vista é a mesma.
- Como: a saída é comparada com a origem passada só pelo `format=yuv420p` do mesmo FFmpeg, com o limite antigo de 0,5 de 255. O primeiro ajuste, que só subia o limite para 2, foi descartado: no 8.1.2 ele deixava passar 4 dos 5 defeitos de cor da D86.

## P-021 — FFmpeg 9.1 trava ao gravar som mono a 192 kbps depois de silêncio
- Registrada em: 2027-01-01 (suíte no FFmpeg 9.1, na nuvem)
- Contexto: o codificador AAC do FFmpeg 9.1.0 entra em repetição sem fim quando o som é mono, a 192 kbps, e começa depois de um trecho de silêncio digital. O processo gasta um núcleo inteiro, não termina sozinho e ignora o sinal comum de parada. O defeito é do FFmpeg, mas as skills usam 192 kbps também em mono e não têm limite de tempo.
- Medido (compilação do conda-forge): com a voz dos dois vídeos reais em mono, depois de 0,5 a 5 s de silêncio, 62 de 80 tentativas travam; com tom puro, 9 de 12. Não trava: mono a 96, 128, 160, 224 ou 256 kbps, estéreo a 192 ou 384 kbps, voz mono sem silêncio antes (24 de 24), nem o FFmpeg 9.0.2 ou 8.1.2 (24 de 24 cada).
- Onde aparece: abertura animada antes de um vídeo com som mono (o cartão é mudo); corte e junção de um vídeo mono em que o som começa atrasado. Na suíte do 9.1, são 5 falhas: 4 no `test-sources.sh` (`join`, `render_edl` e a abertura, duas vezes) e 1 no `test-security.sh` (abertura). As outras skills que gravam AAC a 192 kbps têm o mesmo risco se o som mono começar com silêncio: `quality`, `effects`, `audio` e `color`. A `export` não: em mono ela usa até 128 kbps, e três destinos terminaram no 9.1.
- Quem é afetado: quem tem o FFmpeg 9.1. É a versão do `ffmpeg-full` do Homebrew, que o README manda instalar no macOS (página da fórmula, conferida em 2027-01-01). O Mac não foi testado. Não achei registro público do defeito numa busca rápida.
- Proposta: som mono a 160 kbps, estéreo como está, nos 9 arquivos de `references/` com esse valor em script, mais os exemplos de `denoise.md` e `codecs.md`; e um caso de teste com som mono depois de silêncio. Ensaiado numa cópia com 160 kbps em tudo: as 5 falhas somem no 9.1. A 160 kbps, o pico de um tom mono que para de repente fica igual ao de 192 (D60).
- Dono: André decide. Muda o som de saída de 6 skills (`quality`, `cutting`, `effects`, `color`, `audio` e `motion-graphics`).
- Pronto quando: no FFmpeg 9.1, a abertura, o corte e a junção de um vídeo mono terminam, com teste.

## P-022 — `test-screen-recording.sh` espera 50 ms a mais de som no FFmpeg 9
- Registrada em: 2027-01-01 (suíte no FFmpeg 9.0.2 e 9.1, na nuvem)
- Contexto: o caso `opening` espera 16,05 ± 0,05 s de som. O fixture F16 tem 12 s de som, e a abertura, 4. Até o 8.1, o arquivo sai com 10 a 31 ms de enchimento do AAC; o 9.x desconta o enchimento e entrega 16,000 s, que cai fora por arredondamento. Nenhum som se perde.
- Proposta: esperar 16 ± 0,05 s, que aceita os valores medidos nas cinco versões (16,000 a 16,031). Ensaiado no 9.1. Um corte no fim do som, que o teste procura, tira mais de 1 s e continua reprovando.
- Dono: André decide. Muda valor esperado (`Corrigir oráculo`).
- Pronto quando: o caso passa do 6.1.1 ao 9.1.
