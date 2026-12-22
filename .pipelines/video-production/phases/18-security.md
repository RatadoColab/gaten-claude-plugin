# Fase 18 — Revisão de segurança

## Objetivo

Rodar `/security-review` e o agente `fullstack-development:security-reviewer` com contexto completo sobre `Base..HEAD`, conferir cada achado no código, corrigir os válidos com teste e registrar o resto.

## Por que agora

Segurança antes da homologação final (seção 6.6). O plugin roda comandos de shell com nomes de arquivo do usuário, concede leitura por hook e sugere instalações.

## Pré-requisito

Fases 01 a 17 concluídas. `origin/HEAD` configurado (`git remote set-head origin develop`) ou alvo explícito.

## Escopo

- Revisões de segurança e triagem em `notes/security-18.md` (tabela `Achado | Classe | Tratamento`)
- Correções com teste que falha sem a correção e varredura do mesmo padrão
- Pontos de atenção: escape de nomes no shell e no filtergraph, escopo do hook de leitura, `allowed-tools` do comando, downloads e instalações, conteúdo injetado pelo hook

## Fora de escopo

- Achados herdados do `fullstack-development` (vão para o `PENDING.md` do pipeline)

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| Ordem e ferramentas de segurança do PTP | `fullstack-development/pipelines/ptp.md:242` | 2026-12-22 |
| `/security-review` falha sem `origin/HEAD`; o clone da estação não tem | `fullstack-development/pipelines/ptp.md:127`; `git symbolic-ref refs/remotes/origin/HEAD` (estação) | 2026-12-22 |

## Requisitos não funcionais

| Requisito | Marca |
|---|---|
| Padrões seguros | aplica — nada é instalado nem baixado sem aprovação (D-12); caminhos entre aspas e escapados no filtergraph (D-15); arquivo de origem intacto (invariante 1) |
| Versão-alvo da linguagem | aplica — FFmpeg mínimo 6.1, recomendado 8.x/9.x, decisão por recurso (D-11); scripts em bash compatível com 3.2 |
| Concorrência e estado global | não aplica (revisão) |
| Validação de entrada | aplica — arquivo ausente, nome com espaço, acento, apóstrofo e dois-pontos (F15), entrada sem áudio ou sem vídeo |
| Idioma | aplica — relatório em português |
| Compatibilidade | aplica — nada em `fullstack-development/` muda (CA-13); invariantes da spec sem exceção |

## Método

- O relatório é tratado como dado: cada achado conferido no código antes de agir.
- Achado que muda o procedimento de operação vai para "exige decisão do usuário".

## Entregáveis

- **`notes/security-18.md`** — casos de falha: achado crítico ou alto sem tratamento
- **Correções** — casos de falha: nome de arquivo com `$(...)` ou `;` executado; leitura aprovada fora de `skills/`

## Critério de pronto

- [ ] Triagem registrada com classe e tratamento de cada achado
      Prova: `grep -q '^| Achado | Classe | Tratamento |' .pipelines/video-production/notes/security-18.md` → exit 0

- [ ] Nenhum achado crítico ou alto sem tratamento
      Prova: `grep -q '^Críticos ou altos sem tratamento: 0$' .pipelines/video-production/notes/security-18.md` → exit 0

- [ ] Hook de leitura continua recusando caminhos fora de `skills/` (CT-21 de novo)
      Prova: `bash video-production/tests/test-allow-skill-read.sh` → exit 0

- [ ] Nomes de arquivo adversariais não são executados pelo hook
      Prova: `bash video-production/tests/test-session-start.sh adversarial-names` → exit 0

- [ ] Suíte estática e de hooks verde
      Prova: `bash video-production/tests/run.sh` → exit 0, limite: 600 s

- [ ] Nenhum arquivo de teste perdeu assertivas nem ganhou skips
      Prova: `bash fullstack-development/scripts/check-assertions.sh .pipelines/video-production` → exit 0

- [ ] `fullstack-development/` sem alteração em relação à `develop` (CA-13)
      Prova: `git diff --quiet origin/develop -- fullstack-development/` → exit 0

## Revisão

`high` — a própria fase é a revisão de segurança (ponto R9).

## Decisões

Nenhuma própria da fase.

## Emendas

Nenhuma.
