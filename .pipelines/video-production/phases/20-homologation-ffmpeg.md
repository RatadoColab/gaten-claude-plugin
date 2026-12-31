# Fase 20 — Homologação com FFmpeg novo e revisão final (computador do André)

Tipo: homologação

## Objetivo

No computador do André (D27), com FFmpeg 8.x/9.x, `espeak-ng` e `faster-whisper` instalados lá: suíte, todos os casos de ponta a ponta numa iteração `homolog`, transcrição real (F11, CT-26 com motor, filtro `whisper`), dados adversariais e a matriz completa; depois, revisão final `xhigh` e `release-review`.

## Por que agora

Última fase: fecha o que a estação não provava e revisa a branch inteira contra a `develop`.

## Pré-requisito

Fases 01 a 19 concluídas (a 05, se tinha sido adiada, também). Sessão no computador do André conforme o RUNBOOK, com FFmpeg ≥ 8.0 (com `whisper`), `espeak-ng` e `faster-whisper` instalados por ele ou com a aprovação dele, e o modelo `small` baixado com aprovação (D-12).

## Escopo

- Iteração `homolog` (2 execuções `with_skill` por caso, D78) de todas as skills e do comando
- Transcrição real: filtro `whisper` (P1) ou `faster-whisper`; F11; CT-26 com motor
- Dados adversariais da seção Método
- `/code-review xhigh` da branch contra a `develop`, `/security-review`, `security-reviewer` e `release-review` (lido por caminho); triagem em `notes/release-review-20.md` com a mesma tabela da fase 18

## Fora de escopo

- Merge, tag e release (só a pedido)

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| Prova manual só na homologação e listada em "Não exercitado" | `fullstack-development/pipelines/ptp.md:261` | 2026-12-22 |
| Dados adversariais da homologação | `fullstack-development/pipelines/ptp-checklists.md:30-38` | 2026-12-22 |
| Revisões do release | `fullstack-development/pipelines/ptp.md:306` | 2026-12-22 |

## Requisitos não funcionais

| Requisito | Marca |
|---|---|
| Padrões seguros | aplica — vídeos reais fora do git; nenhum caminho pessoal nos registros; instalações só com aprovação |
| Versão-alvo da linguagem | aplica — FFmpeg 8.x/9.x (o recomendado de D-11) e o bash do sistema do André |
| Concorrência e estado global | aplica — casos em paralelo não compartilham pasta de saída (D16) |
| Validação de entrada | aplica — dados adversariais (Método) |
| Idioma | aplica — corpo, exemplos e mensagens em português; `description` em inglês (D-7) |
| Compatibilidade | aplica — nada em `fullstack-development/` muda (CA-13); invariantes da spec sem exceção (D13) |

## Método

- Dados adversariais: F15; legenda e título com `& < > ' "`, `{ } \ : %` e acentos (CT-10 de novo); vídeo real de celular com rotação e gravação de tela VFR (vídeos do computador do André, fora do git); pausas no limite de 0,49/0,50/0,51 s (CT-6 de novo); nome repetido em `edit/` (sufixo `-2` de D-15); pasta vazia.
- `check-e2e.sh --all --iteration homolog --runs 2` lê o estado gravado pela iteração (estágio lento grava, prova lê); nenhum caso pode ficar pulado.

## Entregáveis

- **Iteração de homologação** — casos de falha: caso que passa na estação e falha com FFmpeg novo (corrigir por emenda)
- **Revisão final** — casos de falha: crítico ou alto introduzido sem tratamento (reprovado por `check-triage.sh`)

## Critério de pronto

- [ ] FFmpeg 8 ou mais novo com o filtro `whisper` em uso na sessão
      Prova: `ffmpeg -hide_banner -filters | awk '$2=="whisper"' | grep -q whisper` → exit 0

- [ ] Suíte verde com o FFmpeg novo
      Prova: `bash video-production/tests/run.sh` → exit 0, limite: 600 s

- [ ] F11 gerado (fala real) e transcrito com tempo por palavra
      Prova: `test -s video-production/evals/fixtures/F11.mp4 && bash .pipelines/video-production/tools/check-e2e.sh transcription ct-26 --iteration homolog --runs 2` → exit 0, limite: 600 s

- [ ] Todos os casos de ponta a ponta aprovados na iteração de homologação, sem caso pulado
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh --all --iteration homolog --runs 2` → exit 0, limite: 1800 s

- [ ] Nome repetido em `edit/` recebe o sufixo `-2` em vez de sobrescrever (D-15)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh export ct-12 --iteration homolog-repeat --runs 2` → exit 0

- [ ] Inventário de vídeo real de celular e de gravação de tela confere com o `ffprobe`
      Prova: manual — repetir o roteiro da fase 05 com o FFmpeg novo

- [ ] Matriz A × B sem item pendente
      Prova: `test "$(grep -c '| pendente |' .pipelines/video-production/notes/coverage-matrix.md)" -eq 0` → exit 0

- [ ] Revisão final e `release-review` triadas, sem crítico ou alto em aberto
      Prova: `bash .pipelines/video-production/tools/check-triage.sh .pipelines/video-production/notes/release-review-20.md` → exit 0

- [ ] Nenhum arquivo de teste perdeu assertivas nem ganhou skips
      Prova: `bash fullstack-development/scripts/check-assertions.sh .pipelines/video-production` → exit 0

- [ ] Nenhum arquivo de mídia rastreado ou pendente no git (restrição da spec, D14)
      Prova: `test -z "$(git ls-files -co --exclude-standard | grep -iE '\.(mp4|mov|mkv|webm|m4v|avi|mts|mxf|wav|mp3|m4a)$')"` → exit 0

- [ ] `fullstack-development/` sem alteração desde o ponto em que a branch saiu da `develop` (CA-13, D15)
      Prova: `git diff --quiet "$(git merge-base origin/develop HEAD)" -- fullstack-development/` → exit 0

## Não exercitado

Itens com prova manual (texto repetido do critério) e o que esta fase não prova:

- Inventário de vídeo real de celular e de gravação de tela confere com o `ffprobe` (prova manual)
- Audição e visão humanas: as métricas são medidas, o resultado não é ouvido nem visto pelo Claude
- O que a fase 19 deixou como não exercitado

## Revisão

`xhigh` — revisão final antes do release (o André pode optar por `ultra`). Ponto R10.

## Modo

`assistido` — computador do André, instalações, provas manuais e decisões de release.

## Decisões

D21, D23, D26 e D27 do `PLAN.md`. Itens da matriz provados só por prova manual ficam como `provado manual (fase NN)`; os não exercitados, como `não exercitado (motivo)`; nenhum fica `pendente`.

## Emendas

- 2026-12-31 — origem D74 a D76 da fase 19 — *Método*: a revisão final cobre o código de D74 (`join.py`) e D75 (`transcribe_fw.py`). Na workstation já estão `espeak-ng`, `faster-whisper` 1.2.1 (em `~/.cache/video-production/venv`) e o modelo `small`; falta o FFmpeg 8 ou mais novo com `whisper`. P-015, P-016 e P-017 abertas.
- 2026-12-31 — origem D69 da fase 05 — *Método*, vídeos reais: usar o arquivo original da câmera, copiado do celular direto para a workstation (escolha do André em 2026-12-31), e não anexado pelo celular nem baixado de nuvem: o da fase 05 parece recodificado na hora de anexar. Conferir que a resolução é de câmera antes de usar; incluir uma gravação de tela em MKV com trechos parados (P-010) e com ruído de fundo (P-011).
- 2026-12-31 — origem D77 e D78 da fase 20, com o ok do André — *Escopo*, *Método* e provas: revisão final antes da iteração `homolog`; 2 execuções por caso (`--runs 2`), aprovado só com 2 de 2; casos sem motor de transcrição com o `whisper` escondido e `HOME` limpo; F11 transcrito de verdade pelos dois motores (filtro `whisper` e `faster-whisper`).
