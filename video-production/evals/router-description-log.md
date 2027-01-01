# Otimização da description do router (RF-28)

- Data: 2026-12-30. Ferramenta: `scripts.run_loop` do `skill-creator`, modelo `claude-opus-5-6`, 3 execuções por consulta, holdout 0,4.
- Consultas: `router-trigger-set.json` (10 positivas, 10 negativas).
- O `run_loop` parou na 3ª iteração pelo limite de uso de 5 horas, na chamada que proporia a 4ª versão. Não foi repetido.

| Iteração | Versão | Treino | Teste | Precisão | Revocação (treino) |
|---|---|---|---|---|---|
| 1 | original | 21/36 | 15/24 | 100% | 25% ou menos |
| 2 | "Use esta skill sempre que o usuário tiver um arquivo de vídeo ou gravação..." | 21/36 | 14/24 | 100% | 17% |
| 3 | "Vídeo do usuário → esta skill primeiro..." | 19/36 | 12/24 | 100% | 6% |

Nenhuma consulta negativa disparou nas 3 iterações.

A baixa revocação não reflete o plugin instalado: o `claude plugin eval`, com o plugin carregado, deu 27/27 positivos e 0/9 negativos (`.pipelines/history/2027-01-01-video-production/notes/router-eval-16.json`). Hipótese não confirmada: o `run_loop` só conta o disparo quando a primeira ferramenta é `Skill` ou `Read`, e roda numa pasta sem os vídeos citados.

## Versão escolhida

A original (maior score de teste). A `description` do router não mudou:

> Índice das skills do plugin video-production para editar arquivos de vídeo com FFmpeg. Consultar ANTES de qualquer pedido de edição de um vídeo existente — cortar, tirar silêncios, juntar, legendar, transcrever, melhorar imagem ou som, normalizar áudio, corrigir cor, aplicar efeitos ou títulos, deixar vertical, exportar para um destino, reduzir tamanho, converter formato. Não usar para escrever código de aplicação que manipule vídeo (player, upload, componente web).
