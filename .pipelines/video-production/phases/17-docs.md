# Fase 17 — Documentação

## Objetivo

Escrever `video-production/CLAUDE.md`, `README.md` e `CHANGELOG.md` (RF-31) e acrescentar o plugin ao `README.md` da raiz (tabela, seção e árvore), sem mexer no resto.

## Por que agora

A homologação (fases 19 e 20) segue o procedimento de instalação do README; ele precisa existir antes.

## Pré-requisito

Fases 01 a 16 concluídas. Formato da tag decidido pelo André (P-003): `video-production-v0.1.0` (D-20) ou `video-production--v0.1.0` (`claude plugin tag`); se mudar, emenda em D-20 antes desta fase.

## Escopo

- `CLAUDE.md` do plugin: estrutura, carregamento, precedência, decisões, matriz de D-11, baselines com data, como testar
- `README.md` do plugin: instalação (com a linha `/plugin install video-production --marketplace RatadoColab/gaten-claude-plugin` que o `claude plugin validate` sugere), dependências por skill com `apt`, `brew` e `winget` (e `pip` para os pacotes Python), compilação que atenda D-11, exemplos de pedidos, aviso do Remotion
- `CHANGELOG.md` com `[0.1.0]` e o link da tag no rodapé
- `README.md` da raiz: só a linha da tabela, a seção e a pasta na árvore (D24)
- `tests/test-docs.sh` e `.pipelines/video-production/tools/check-root-readme.sh`

## Fora de escopo

- Bump do `fullstack-development`
- Criar a tag ou a release (só a pedido)

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| Conteúdo exigido dos 3 documentos | `.claude/specs/video-production.md:234` | 2026-12-22 |
| Só acrescentar ao README da raiz | `.claude/specs/video-production.md:139` | 2026-12-22 |
| Keep a Changelog com link de release no rodapé | `fullstack-development/CLAUDE.md:49` e `fullstack-development/CHANGELOG.md` | 2026-12-22 |
| Tag por plugin `video-production-v<versão>` | `.claude/specs/video-production.md:80` (D-20) | 2026-12-22 |
| `claude plugin tag` cria `{name}--v{version}` | `claude plugin --help` (estação) | 2026-12-22 |
| `claude plugin validate` sugere a linha de instalação por marketplace no README | `claude plugin validate .` (estação) | 2026-12-22 |

## Requisitos não funcionais

| Requisito | Marca |
|---|---|
| Padrões seguros | aplica — comandos de instalação não usam `curl | sh` nem desligam verificação de certificado |
| Versão-alvo da linguagem | aplica — versões mínimas e recomendadas iguais às de D-11 |
| Concorrência e estado global | não aplica (documentação) |
| Validação de entrada | não aplica (documentação) |
| Idioma | aplica — corpo, exemplos e mensagens em português; `description` em inglês (D-7) |
| Compatibilidade | aplica — nada em `fullstack-development/` muda (CA-13); invariantes da spec sem exceção (D13) |

## Método

- Fase de documentação (seção 6.6): o teste quebra se um nome sumir; a ordem do procedimento é seguida de verdade na fase 19.

### Casos do teste

`test-docs.sh`: os 3 arquivos existem; para cada skill de RF-6 a RF-15, o README tem uma linha de dependência com comando `apt`, `brew` e `winget` (ou `pip` para `faster-whisper`, `whisperx`, `auto-editor`, `scenedetect`, Pillow); o CHANGELOG tem `## [0.1.0]` e o link da tag no formato decidido; o `CLAUDE.md` tem as seções "Estrutura", "Carregamento", "Matriz de recursos" e "Como testar"; cópia do README sem a linha do `winget` reprova (`must_fail`); pré-requisito citado depois do passo que o usa reprova.
- `check-root-readme.sh`: `git diff --numstat` do `README.md` da raiz contra o ponto de saída da `develop` com 0 linhas removidas e as 3 inserções (tabela, seção, árvore).

## Entregáveis

- **Documentos do plugin** — casos de falha: dependência de skill sem comando de instalação; link de tag errado (CT-29)
- **README da raiz** — casos de falha: linha removida ou alterada (reprovado por `check-root-readme.sh`)

## Critério de pronto

- [ ] Documentos do plugin com os casos de `test-docs.sh` (CT-29)
      Prova: `bash video-production/tests/test-docs.sh` → exit 0

- [ ] README da raiz só com acréscimos: linha da tabela, seção e pasta na árvore
      Prova: `bash .pipelines/video-production/tools/check-root-readme.sh` → exit 0

- [ ] Marketplace e plugin ainda aceitos pelo Claude Code depois da documentação
      Prova: `claude plugin validate .` → exit 0, limite: 120 s

- [ ] Todo `SKILL.md` dentro dos limites e com ponteiros válidos (RF-5)
      Prova: `bash video-production/scripts/check-skills.sh` → exit 0

- [ ] Suíte estática e de hooks verde
      Prova: `bash video-production/tests/run.sh` → exit 0, limite: 600 s

- [ ] Nenhum arquivo de teste perdeu assertivas nem ganhou skips
      Prova: `bash fullstack-development/scripts/check-assertions.sh .pipelines/video-production` → exit 0

- [ ] Nenhum arquivo de mídia rastreado ou pendente no git (restrição da spec, D14)
      Prova: `test -z "$(git ls-files -co --exclude-standard | grep -iE '\.(mp4|mov|mkv|webm|m4v|avi|mts|mxf|wav|mp3|m4a)$')"` → exit 0

- [ ] `fullstack-development/` sem alteração desde o ponto em que a branch saiu da `develop` (CA-13, D15)
      Prova: `git diff --quiet "$(git merge-base origin/develop HEAD)" -- fullstack-development/` → exit 0

## Revisão

`medium` — a revisão confere o procedimento escrito contra o código (seção 6.6). Revisado no ponto R8.

## Decisões

D24 do `PLAN.md` e P-003.

## Emendas

- 2026-12-30 — origem P-003 (resposta do André, "Tag com dois hifens"), D63 — *Pré-requisito* e *Casos do teste*: a tag é `video-production--v0.1.0`; o link do `CHANGELOG.md` e o `test-docs.sh` usam esse formato, e a D-20 da spec foi emendada.
