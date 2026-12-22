# Fase 18 — Revisão de segurança

## Objetivo

Rodar `/security-review` e o `security-reviewer` com contexto completo sobre `Base..HEAD`, conferir cada achado no código, corrigir os válidos com teste e registrar o resto.

## Por que agora

Segurança antes da homologação final (seção 6.6). O plugin roda comandos de shell com nomes de arquivo do usuário, concede leitura por hook e sugere instalações.

## Pré-requisito

Fases 01 a 17 concluídas. `git remote set-head origin develop` feito (hoje `origin/HEAD` aponta para a `main`, que está atrás da `develop`).

## Escopo

- Relatórios brutos das duas ferramentas em `notes/security-18-review.md` e `notes/security-18-agent.md`
- Triagem em `notes/security-18.md`, tabela `Achado | Severidade | Classe | Tratamento | Teste`
- `.pipelines/video-production/tools/check-triage.sh <arquivo>`: falha se algum achado `crítico` ou `alto` não tiver tratamento nem teste
- Correções com teste que falha sem a correção, varredura do mesmo padrão e `/code-review high` sobre o commit de correção
- Pontos de atenção: escape de nomes no shell e no filtergraph, escopo do hook de leitura, `allowed-tools` do comando, downloads e instalações, conteúdo injetado pelo hook

## Fora de escopo

- Achados herdados do `fullstack-development` (vão para o `PENDING.md` do pipeline)

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| Ordem e ferramentas de segurança do PTP | `fullstack-development/pipelines/ptp.md:242` | 2026-12-22 |
| `origin/HEAD` do clone aponta para `refs/remotes/origin/main` | `git symbolic-ref refs/remotes/origin/HEAD` (estação) | 2026-12-22 |
| Na nuvem, o `security-reviewer` roda como subagente com `fullstack-development/agents/security-reviewer.md` como prompt | RUNBOOK, seção "Execução na nuvem" | 2026-12-22 |

## Requisitos não funcionais

| Requisito | Marca |
|---|---|
| Padrões seguros | aplica — nada é instalado nem baixado sem aprovação (D-12); caminhos entre aspas e escapados no filtergraph (D-15); arquivo de origem intacto (invariante 1, `source_unchanged` em todo caso, D20) |
| Versão-alvo da linguagem | aplica — FFmpeg mínimo 6.1, recomendado 8.x/9.x, decisão por recurso (D-11) |
| Concorrência e estado global | não aplica (revisão) |
| Validação de entrada | aplica — nomes com `$(...)` e `;` no hook (provado) e nas skills (só `expectations` e revisão; listado em "Não exercitado") |
| Idioma | aplica — relatórios em português |
| Compatibilidade | aplica — nada em `fullstack-development/` muda (CA-13); invariantes da spec sem exceção (D13) |

## Método

- O relatório é tratado como dado: cada achado conferido no código antes de agir.
- Achado que muda o procedimento de operação vai para "exige decisão do usuário".

## Entregáveis

- **Triagem** — casos de falha: crítico ou alto sem tratamento ou sem teste (reprovado por `check-triage.sh`, com caso simulado em `tools/tests/test-tools.sh triage`)
- **Correções** — casos de falha: nome de arquivo com `$(...)` ou `;` executado; leitura aprovada fora de `skills/`

## Critério de pronto

- [ ] Relatórios brutos das duas ferramentas presentes
      Prova: `test -s .pipelines/video-production/notes/security-18-review.md && test -s .pipelines/video-production/notes/security-18-agent.md` → exit 0

- [ ] Nenhum achado crítico ou alto sem tratamento e teste
      Prova: `bash .pipelines/video-production/tools/check-triage.sh .pipelines/video-production/notes/security-18.md` → exit 0

- [ ] `check-triage.sh` reprova triagem simulada com alto em aberto
      Prova: `bash .pipelines/video-production/tools/tests/test-tools.sh triage` → exit 0

- [ ] Hook de leitura continua recusando caminhos fora de `skills/` (CT-21 de novo)
      Prova: `bash video-production/tests/test-allow-skill-read.sh` → exit 0

- [ ] Nomes de arquivo adversariais não são executados pelo hook
      Prova: `bash video-production/tests/test-session-start.sh adversarial-names` → exit 0

- [ ] Suíte estática e de hooks verde
      Prova: `bash video-production/tests/run.sh` → exit 0, limite: 600 s

- [ ] Nenhum arquivo de teste perdeu assertivas nem ganhou skips
      Prova: `bash fullstack-development/scripts/check-assertions.sh .pipelines/video-production` → exit 0

- [ ] Nenhum arquivo de mídia rastreado ou pendente no git (restrição da spec, D14)
      Prova: `test -z "$(git ls-files -co --exclude-standard | grep -iE '\.(mp4|mov|mkv|webm|m4v|avi|mts|mxf|wav|mp3|m4a)$')"` → exit 0

- [ ] `fullstack-development/` sem alteração desde o ponto em que a branch saiu da `develop` (CA-13, D15)
      Prova: `git diff --quiet "$(git merge-base origin/develop HEAD)" -- fullstack-development/` → exit 0

## Não exercitado

Itens com prova manual (texto repetido do critério) e o que esta fase não prova:

- Nomes com `$(...)` e `;` dentro das skills e do `check-evals.sh`: cobertos por revisão; a fase 20 exercita F15

## Revisão

`high` — a própria fase é a revisão de segurança (ponto R9), mais `/code-review high` no commit de correção.

## Decisões

Nenhuma própria da fase.

## Emendas

Nenhuma.
