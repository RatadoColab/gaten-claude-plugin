# Fase 01 — Esqueleto e menor recorte arquitetural

## Objetivo

Criar o esqueleto do plugin e provar a cadeia completa de carregamento: plugin registrado no marketplace → router registrado → `Read` de uma skill base por caminho, aprovado pelo hook → skill lida. Entregam-se também os dois scripts estáticos de qualidade (`validate-router.sh`, `check-skills.sh`) e a base de testes em `tests/` (D3).

## Por que agora

É o menor recorte que valida a arquitetura copiada do `fullstack-development` (seção 6.6 do PTP). Todas as outras fases dependem do router, do hook de leitura e dos scripts de verificação.

## Pré-requisito

Portão aprovado. Branch `feature/video-production` atualizada, com `Base:` gravada no `PLAN.md`.

## Escopo

- `video-production/.claude-plugin/plugin.json` (RF-1) e entrada no `.claude-plugin/marketplace.json` (RF-2), só acrescentando
- `.gitignore`: `video-production/evals/results/`, `video-production/evals/workspaces/`, `video-production/evals/fixtures/`
- `video-production/LICENSE` (cópia da do `fullstack-development`, se existir; senão, registrar `D<n>`)
- `skills/video-production-router/SKILL.md` com `description` provisória em português (RF-3), as seções de RF-4 e a tabela com uma linha (`video-base`)
- `skills/base/video-base/SKILL.md` mínima: só a checagem do FFmpeg no primeiro pedido (D9)
- `hooks/hooks.json` só com `PreToolUse/Read` e `hooks/allow-skill-read.sh` (RF-20); o `SessionStart` entra na fase 03
- `scripts/validate-router.sh` (RF-29) e `scripts/check-skills.sh` (RF-5)
- `tests/lib.sh` (`assert`, `must_fail`), `tests/run.sh` e os testes desta fase; o auxiliar é chamado como `assert "<descrição>" <comando>`, forma que o `check-assertions.sh` conta
- `.pipelines/video-production/tools/smoke-router.sh` (D4)

## Fora de escopo

- Hook `SessionStart` (fase 03)
- Conteúdo completo da `video-base` (fase 04)
- Otimização da `description` do router (fase 16)
- `CLAUDE.md`, `README.md` e `CHANGELOG.md` do plugin (fase 17)

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| O marketplace registra plugins com `name`, `source`, `description` | `.claude-plugin/marketplace.json:4-9` (develop `5287675`) | 2026-12-22 |
| `author` do `fullstack-development` é o objeto `name` + `email` a copiar | `fullstack-development/.claude-plugin/plugin.json:5-8` | 2026-12-22 |
| O hook de leitura aprova só caminhos absolutos `.md` sob `skills/` (ou `pipelines/`), sem `..` | `fullstack-development/hooks/allow-skill-read.sh:18-25` | 2026-12-22 |
| `validate-router.sh` imprime `OK: N skills em disco = tabela do router` e sai 0; lista divergências nos dois sentidos e sai 1; exclui os routers do `find` | `fullstack-development/scripts/validate-router.sh:27-44` | 2026-12-22 |
| Hooks com `timeout: 5` em `hooks.json` | `fullstack-development/hooks/hooks.json:10` | 2026-12-22 |
| `.gitignore` atual não ignora nada de `video-production/` | `cat .gitignore` na branch (estação) | 2026-12-22 |
| `claude` da estação tem o subcomando `plugin eval` | `claude plugin --help` (estação) | 2026-12-22 |

Conferir no pré-voo da fase (premissas "não conferido" da spec, `.claude/specs/video-production.md:111-126`), anexando o resultado à tabela acima:

- `claude -p --plugin-dir video-production --output-format stream-json --verbose` registra o uso da ferramenta `Skill` e do `Read` no fluxo (usado pelo `smoke-router.sh`) — conferir com uma execução e anotar as flags exatas

## Requisitos não funcionais

| Requisito | Marca |
|---|---|
| Padrões seguros | aplica — o hook aprova só `.md` sob `video-production/skills/` sem `..`; tudo o mais segue o fluxo normal de permissão (RF-20) |
| Versão-alvo da linguagem | aplica — FFmpeg mínimo 6.1, recomendado 8.x/9.x, decisão por recurso (D-11); scripts em bash compatível com 3.2 |
| Concorrência e estado global | não aplica (scripts sem estado; o smoke usa diretório temporário próprio) |
| Validação de entrada | aplica — `file_path` vazio, relativo, com `..`, fora de `skills/`, não `.md`; JSON de entrada malformado no hook |
| Idioma | aplica — mensagens dos scripts em português; comentários em inglês, como no `fullstack-development`; `description` do router em português (D-7) |
| Compatibilidade | aplica — nada em `fullstack-development/` muda (CA-13); invariantes da spec sem exceção |

## Método

- Copiar a forma dos scripts e do hook do `fullstack-development`, trocando os prefixos e as exclusões (`video-production-router/`, `*-workspace/`).
- Testes em bash com `tests/lib.sh`; cada teste aceita um nome de caso opcional como argumento.
- Fumaça na estação: `smoke-router.sh` cria um diretório temporário com um vídeo `lavfi` de 2 s, roda o Claude com o plugin e confere que o router foi invocado e que `skills/base/video-base/SKILL.md` foi lido.

## Entregáveis

- **`plugin.json` e entrada do marketplace** — casos de falha: JSON inválido; entrada do `fullstack-development` alterada; `source` errado
- **`allow-skill-read.sh`** — casos de falha: caminho com `..`, relativo, `.sh`, fora de `skills/`, `/etc/passwd`, entrada sem `file_path` (CT-21)
- **`validate-router.sh`** — casos de falha: linha na tabela sem arquivo; arquivo fora da tabela (CT-2)
- **`check-skills.sh`** — casos de falha: 2.001 palavras; bloco de 8 linhas; ponteiro para `references/` inexistente (CT-3)
- **`smoke-router.sh`** — casos de falha: `claude` ausente sai 2; router não invocado sai 1

## Critério de pronto

- [ ] Pacote e marketplace válidos, entrada do `fullstack-development` idêntica à da `develop` e `.gitignore` com as 3 linhas (CT-27)
      Prova: `bash video-production/tests/test-packaging.sh` → exit 0

- [ ] Só o router no nível de registro (CA-1)
      Prova: `test "$(find video-production/skills -mindepth 2 -maxdepth 2 -name SKILL.md)" = "video-production/skills/video-production-router/SKILL.md"` → exit 0

- [ ] `validate-router.sh` confere 1 skill (CT-1)
      Prova: `bash video-production/scripts/validate-router.sh | grep -qx 'OK: 1 skills em disco = tabela do router'` → exit 0

- [ ] `validate-router.sh` acusa divergência nos dois sentidos e sai 1 (CT-2)
      Prova: `bash video-production/tests/test-validate-router.sh` → exit 0

- [ ] `check-skills.sh` aceita 2.000 palavras e 7 linhas e recusa 2.001, 8 e ponteiro quebrado (CT-3)
      Prova: `bash video-production/tests/test-check-skills.sh` → exit 0

- [ ] Hook de leitura aprova só `.md` sob `skills/` sem `..` (CT-21)
      Prova: `bash video-production/tests/test-allow-skill-read.sh` → exit 0

- [ ] Fumaça na estação: router invocado e `video-base` lida por caminho
      Prova: `bash .pipelines/video-production/tools/smoke-router.sh video-base` → exit 0, limite: 300 s

- [ ] Todo `SKILL.md` dentro dos limites e com ponteiros válidos (RF-5)
      Prova: `bash video-production/scripts/check-skills.sh` → exit 0

- [ ] Suíte estática e de hooks verde
      Prova: `bash video-production/tests/run.sh` → exit 0, limite: 600 s

- [ ] Nenhum arquivo de teste perdeu assertivas nem ganhou skips
      Prova: `bash fullstack-development/scripts/check-assertions.sh .pipelines/video-production` → exit 0

- [ ] `fullstack-development/` sem alteração em relação à `develop` (CA-13)
      Prova: `git diff --quiet origin/develop -- fullstack-development/` → exit 0

## Revisão

`high` — molde do plugin, hook que concede permissão de leitura e scripts que servem de oráculo para as fases seguintes. Revisado no ponto R1.

## Decisões

D3, D4 e D9 do `PLAN.md`.

## Emendas

Nenhuma.
