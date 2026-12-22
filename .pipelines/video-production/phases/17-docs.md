# Fase 17 — Documentação

## Objetivo

Escrever `video-production/CLAUDE.md`, `README.md` e `CHANGELOG.md` (RF-31) e acrescentar o plugin ao `README.md` da raiz (tabela, seção e árvore), sem mexer no resto.

## Por que agora

A homologação (fase 19) valida o procedimento de instalação do README; ele precisa existir antes.

## Pré-requisito

Fases 01 a 16 concluídas.

## Escopo

- `CLAUDE.md` do plugin: estrutura, carregamento, precedência, decisões, matriz de D-11, baselines com data, como testar
- `README.md` do plugin: instalação, dependências por skill com `apt`, `brew` e `winget`, compilação que atenda D-11, exemplos de pedidos, aviso do Remotion
- `CHANGELOG.md` com `[0.1.0]` e link da tag `video-production-v0.1.0` no rodapé (D-20)
- `README.md` da raiz: só a linha da tabela, a seção e a pasta na árvore
- `tests/test-docs.sh`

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

## Requisitos não funcionais

| Requisito | Marca |
|---|---|
| Padrões seguros | aplica — comandos de instalação não usam `curl | sh` nem desligam verificação de certificado |
| Versão-alvo da linguagem | aplica — versões mínimas e recomendadas iguais às de D-11 |
| Concorrência e estado global | não aplica (documentação) |
| Validação de entrada | não aplica (documentação) |
| Idioma | aplica — corpo, exemplos e mensagens em português; `description` em inglês (D-7) |
| Compatibilidade | aplica — nada em `fullstack-development/` muda (CA-13); invariantes da spec sem exceção |

## Método

- Fase de documentação (seção 6.6): o teste quebra se um nome sumir; a ordem do procedimento é conferida passo a passo na fase 19.

## Entregáveis

- **Documentos do plugin** — casos de falha: dependência de skill sem comando de instalação; link de tag errado (CT-29)
- **README da raiz** — casos de falha: tabela ou árvore sem o plugin; texto do `fullstack-development` alterado

## Critério de pronto

- [ ] `CLAUDE.md`, `README.md` e `CHANGELOG.md` existem; README lista dependências por skill; CHANGELOG com `[0.1.0]` e link `video-production-v0.1.0` (CT-29)
      Prova: `bash video-production/tests/test-docs.sh` → exit 0

- [ ] README da raiz só com acréscimos: linha da tabela, seção e pasta na árvore
      Prova: `bash video-production/tests/test-docs.sh root-readme` → exit 0

- [ ] Todo `SKILL.md` dentro dos limites e com ponteiros válidos (RF-5)
      Prova: `bash video-production/scripts/check-skills.sh` → exit 0

- [ ] Suíte estática e de hooks verde
      Prova: `bash video-production/tests/run.sh` → exit 0, limite: 600 s

- [ ] Nenhum arquivo de teste perdeu assertivas nem ganhou skips
      Prova: `bash fullstack-development/scripts/check-assertions.sh .pipelines/video-production` → exit 0

- [ ] `fullstack-development/` sem alteração em relação à `develop` (CA-13)
      Prova: `git diff --quiet origin/develop -- fullstack-development/` → exit 0

## Revisão

`medium` — a revisão confere o procedimento escrito contra o código (seção 6.6). Revisado no ponto R8.

## Decisões

Nenhuma própria da fase. O README do plugin é criado sem bump porque o plugin não tem README (exceção da seção 6.6).

## Emendas

Nenhuma.
