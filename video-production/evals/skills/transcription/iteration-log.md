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
