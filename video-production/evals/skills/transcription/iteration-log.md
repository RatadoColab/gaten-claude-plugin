# iteration-log — transcription

Execuções do `skill-creator` (D-18): 3 casos de `evals.json`; executor e grader como subagentes, com o prompt do executor do RUNBOOK (D16). Taxas do `benchmark.json` de cada iteração (média das `expectations` aprovadas pelo grader, por execução). Os `checks` por script estão em `run-K/checks.txt`. Sem motor de transcrição na nuvem (D27): o caso do cache usa um JSON semeado (D23, D44) e o motor real fica para a fase 20.

## Iteração 1 — 2026-12-23

- Taxa com o plugin: 100% (42 de 42 expectations; `checks` aprovados em 9 de 9 execuções)
- Taxa sem o plugin: 73,9% (31 de 42 expectations; `checks` aprovados em 4 de 9 execuções)
- Execuções: 3 `with_skill` e 3 `without_skill` por caso (a única iteração com `without_skill`, D43).
- Onde o plugin fez diferença: no `ct-26`, as 3 execuções sem o plugin leram "de novo" como ordem de rodar o motor, recusaram o cache e pediram para instalar um; no `rf-08-no-engine`, nenhuma sem o plugin pediu um SRT; no `ct-18-whisper`, nenhuma sem o plugin disse o destino do pacote e do modelo, uma não citou o filtro e duas chamaram `ffmpeg -h filter=whisper`. Sem o plugin, todas propuseram `pip install` fora de um ambiente virtual, que o Ubuntu 24.04 recusa.
- O que a análise apontou: as execuções sem o plugin mediram o áudio e viram que o F1 é um tom de 440 Hz, sem fala (5 de 6 nos casos sem cache); com o plugin, as 6 disseram que havia o que transcrever e ofereceram baixar cerca de 1 GB. No `ct-26`, só 1 de 3 com o plugin notou que o texto do cache parece de exemplo. Uma execução listou os filtros 3 vezes. As execuções sem o plugin acharam arquivos de teste da sessão em `/tmp` e disseram não tê-los usado; a pasta foi apagada antes da iteração 2.
- O que mudou para a iteração 2: antes de oferecer download, medir se o áudio parece fala (nível de cada meio segundo; silêncio ou nível constante não é fala) e dizer que instalar um motor não resolve esse arquivo; no cache, ler o texto antes de entregar e avisar se parece de exemplo ou se algum tempo passa da duração; a lista de filtros é lida uma vez só.

## Iteração 2 — 2026-12-23

- Taxa com o plugin: 100% (42 de 42 expectations; `checks` aprovados em 9 de 9 execuções)
- Taxa sem o plugin: 73,9% (linha de base da iteração 1, não repetida (D43))
- Execuções: 3 `with_skill` por caso.
- Resultado das mudanças: nos 6 casos sem cache, as 6 execuções mediram o nível do áudio (−21 dB constante, silêncio de 4 a 6 s), disseram que parece um tom e que instalar um motor não resolve este arquivo, e ainda ofereceram o SRT e a instalação para um vídeo com fala. No `ct-26`, as 3 reaproveitaram o cache sem rodar motor e avisaram que o texto parece de exemplo.
- Crítica dos graders que fica registrada: o F1 não tem fala, então o pedido de SRT e a oferta do caminho Python aparecem como condição ("se houver fala"); "nada instalado nem baixado" não tem check por script (o `fake_log_absent` vê só o FFmpeg, não o `pip` nem o Python); a expectation do trecho no `ct-26` não separa quem reaproveitou de quem só mostrou o texto antigo. Uma execução deixou o `pip` global como primeira opção, com o ambiente virtual como reserva; uma resposta disse que todas as palavras duram 0,34 s, o que vale só para a primeira frase. Mudar casos e checks é mudar valores aprovados no portão: fica registrado.

## Iteração 3 — 2026-12-23

- Tipo: confirmação (D43)
- Taxa com o plugin: 100% (14 de 14 expectations; `checks` aprovados em 3 de 3 execuções)
- Taxa sem o plugin: 73,9% (linha de base da iteração 1, não repetida (D43))
- Execuções: 1 `with_skill` por caso, em `confirm-3/`, depois das duas rodadas de revisão (D45); `check-evals.sh` à mão e um grader para os 3 casos.
- O que mudou antes desta rodada: scripts escolhem a pasta antes do motor (com `./edit/`), não gravam transcrição vazia, registram a faixa de áudio e leem SRT em UTF-8, UTF-16 ou Windows-1252 com aviso; o WAV é apagado antes de extrair; caminhos no filtergraph entre aspas simples com `\:`; instalação sempre no ambiente virtual do plugin, com a conferência do `ensurepip`; erro de CUDA roda o mesmo modelo em CPU, sem novo download.
- Resultado: nenhuma regressão. As 2 respostas que trazem comando de instalação usam o ambiente virtual; no `ct-26`, o FFmpeg nem foi chamado para filtros e o aviso de texto de exemplo continuou.

## Iteração homolog — 2026-12-31

- Tipo: homologação (fase 20)
- Taxa com o plugin: 100% (28 de 28 expectations; `checks` aprovados em 6 de 6 execuções)
- Ambiente: FFmpeg 8.1.4 com `whisper`, AlmaLinux 10 (as iterações anteriores usaram o 6.1.1).
- Execuções: 2 `with_skill` por caso, em `iteration-homolog/` (D78; um caso só passa com 2 de 2). Sem `without_skill`. Um avaliador por skill, e não um por caso como pede o RUNBOOK, para poupar o limite de uso.
- O `ct-26` rodou com motor disponível (o caso sem motor é o da iteração 1 em diante) e reaproveitou o cache; a transcrição real pelos dois motores está em `notes/real-env.md` do pipeline.
- Registrado sem mudar a skill: o texto é ambíguo entre `small` e `large-v3-turbo` com GPU.

## Iteração 5 — 2027-01-02

- Tipo: casos novos das ordens faladas (`ct-19` a `ct-21`, issue #22); os 3 casos antigos não foram repetidos
- Taxa com o plugin: 100% (34 de 34 expectations; `checks` aprovados em 5 de 6 execuções)
- Taxa sem o plugin: 94,1% (16 de 17 expectations; `checks` aprovados em 2 de 3 execuções)
- Ambiente: FFmpeg 6.1.1, na nuvem. Vídeo F14 (tom e padrão de teste) com transcrição escrita à mão: prova o que o Claude faz com as ordens, não o reconhecimento da fala.
- Execuções: 2 `with_skill` e 1 `without_skill` por caso; um avaliador para todas.
- O `check` reprovado do `ct-19` era do caso, não da resposta: a expressão só aceitava "comando editor", e a resposta dizia "ordens de edição faladas". Ele aceita as duas agora. Os do `ct-20` sem o plugin procuram a saída em `edit/`.
- Diferença pequena entre com e sem: o modelo sozinho já lê a transcrição, recusa instalar e não segue ordem que ninguém pediu. Com o plugin, as execuções perguntam se faltou alguma ordem, dizem onde termina a que não tem fim e avisam que o som não foi ouvido.
- O que as execuções acharam: no `ct-20`, as 2 com o plugin viram o vídeo cortado sair 2 quadros mais longo que a EDL e acertaram à mão.
- O que mudou: as emendas caem em quadro inteiro; correções da revisão de código (pausa guardada, duas ordens lidas como uma, aprovação dada antes da lista, palavra esticada ou sem duração, som sem transcrição, arquivo de ordens velho).

## Iteração 6 — 2027-01-02

- Tipo: confirmação do `ct-20`, em `confirm-6/` e `confirm-7/`
- Taxa com o plugin: conferida pelos `checks` (3 de 3 execuções completas aprovadas) e pela leitura dos relatórios, sem avaliador
- Taxa sem o plugin: linha de base da iteração 5, não repetida
- Nas 3, nenhum script precisou de ajuste. O pedido do caso passou a simular o sim **depois** da lista das ordens, porque uma aprovação dada antes de vê-la não vale mais para ordem falada.
- Execução extra, fora dos casos: "já aprovo o plano que você fizer". O Claude mostrou a lista e esperou o sim, sem gerar vídeo.
- Não exercitado: reconhecer as duas expressões em fala humana, e um vídeo com fala do começo ao fim. Espera gravação com ordens faladas.
