# Fase 19 — Homologação e revisão final

Tipo: homologação

## Objetivo

Provar o plugin no ambiente real: suíte, todos os casos de ponta a ponta numa iteração de homologação, disparo do router, procedimento do README seguido na ordem, dados adversariais, CT-23 e CT-32; depois, revisão final `xhigh` e `release-review`.

## Por que agora

Última fase: o que a estação não prova (FFmpeg ≥ 8 com `whisper`, `espeak-ng`, macOS ou Git Bash) só é provado aqui.

## Pré-requisito

Fases 01 a 18 concluídas. Sessão aberta no ambiente real definido pelo André, com FFmpeg ≥ 8.0 e as dependências opcionais autorizadas.

## Escopo

- Iteração `homolog` (3 execuções `with_skill` por caso) de todas as skills e do comando
- Roteiro com dados adversariais (ver Método)
- CT-23 e CT-32 (manuais)
- `/code-review xhigh` da branch contra a `develop`, `/security-review`, `security-reviewer` e `/fullstack-development:release-review`; triagem em `notes/release-review-19.md`

## Fora de escopo

- Merge, tag e release (só a pedido)
- Escrita em ambiente externo

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| Prova manual só na homologação e listada em "Não exercitado" | `fullstack-development/pipelines/ptp.md:261` | 2026-12-22 |
| Dados adversariais da homologação | `fullstack-development/pipelines/ptp-checklists.md:30-38` | 2026-12-22 |
| CT-23 e CT-32 manuais | `.claude/specs/video-production.md:393`, `:402` | 2026-12-22 |

## Requisitos não funcionais

| Requisito | Marca |
|---|---|
| Padrões seguros | aplica — vídeos reais fora do git; nenhum caminho pessoal nos registros |
| Versão-alvo da linguagem | aplica — FFmpeg mínimo 6.1, recomendado 8.x/9.x, decisão por recurso (D-11); scripts em bash compatível com 3.2 |
| Concorrência e estado global | aplica — casos de ponta a ponta em paralelo não compartilham pasta de saída |
| Validação de entrada | aplica — dados adversariais (Método) |
| Idioma | aplica — corpo, exemplos e mensagens em português; `description` em inglês (D-7) |
| Compatibilidade | aplica — nada em `fullstack-development/` muda (CA-13); invariantes da spec sem exceção |

## Método

- Dados adversariais: F15 e pasta somente leitura; legenda e título com `& < > ' "`, `{ } \ : %` e acentos; vídeo de celular com rotação; gravação de tela VFR; caminho do Windows com `C\:/` no Git Bash; pausas no limite de 0,49/0,50/0,51 s.
- `check-e2e.sh --all --iteration homolog` lê o estado gravado pela iteração (estágio lento grava, prova lê).

## Entregáveis

- **Iteração de homologação** — casos de falha: caso que passa na estação e falha no real (registrar e corrigir por emenda)
- **Revisão final** — casos de falha: achado crítico ou alto introduzido sem tratamento

## Critério de pronto

- [ ] Suíte verde no ambiente real
      Prova: `bash video-production/tests/run.sh` → exit 0, limite: 600 s

- [ ] Todos os casos de ponta a ponta aprovados na iteração de homologação
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh --all --iteration homolog` → exit 0, limite: 1800 s

- [ ] Disparo do router no ambiente real: 80% ou mais dos positivos e nenhum negativo
      Prova: `bash .pipelines/video-production/tools/check-router-eval.sh` → exit 0, limite: 1800 s

- [ ] Pedido inviável "caber em 50 KB" com F6 no `new-edit`: para após 3 correções e lista os problemas (CT-23)
      Prova: manual — rodar `/video-production:new-edit` com o pedido e contar as tentativas de correção

- [ ] Hook em macOS (`/bin/bash` 3.2) ou Git Bash produz a mesma linha que no Linux (CT-32)
      Prova: manual — rodar o hook nas duas plataformas disponíveis e comparar a linha

- [ ] Procedimento de instalação do README seguido na ordem escrita, sem passo faltando
      Prova: manual — seguir o README do plugin numa máquina sem o plugin e anotar desvios

- [ ] Matriz A × B sem item pendente
      Prova: `test "$(grep -c '| pendente |' .pipelines/video-production/notes/coverage-matrix.md)" -eq 0` → exit 0

- [ ] Revisão final e `release-review` triadas, sem crítico ou alto em aberto
      Prova: `grep -q '^Críticos ou altos sem tratamento: 0$' .pipelines/video-production/notes/release-review-19.md` → exit 0

- [ ] Nenhum arquivo de teste perdeu assertivas nem ganhou skips
      Prova: `bash fullstack-development/scripts/check-assertions.sh .pipelines/video-production` → exit 0

- [ ] `fullstack-development/` sem alteração em relação à `develop` (CA-13)
      Prova: `git diff --quiet origin/develop -- fullstack-development/` → exit 0

## Não exercitado

Itens com prova manual (texto repetido do critério) e o que esta fase não prova:

- Pedido inviável "caber em 50 KB" com F6 no `new-edit`: para após 3 correções (prova manual, CT-23)
- Hook em macOS (`/bin/bash` 3.2) ou Git Bash produz a mesma linha que no Linux (prova manual, CT-32)
- Procedimento de instalação do README seguido na ordem escrita (prova manual)
- Plataformas sem máquina disponível (registrar qual ficou de fora)
- Audição e visão humanas: as métricas são medidas, o resultado não é ouvido nem visto pelo Claude

## Revisão

`xhigh` — revisão final antes do release (o André pode optar por `ultra`). Ponto R10.

## Modo

`assistido` — ambiente real, provas manuais e decisões de release.

## Decisões

D7 do `PLAN.md`.

## Emendas

Nenhuma.
