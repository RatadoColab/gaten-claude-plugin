# Fase 01 — Esqueleto e menor recorte arquitetural

## Objetivo

Criar o esqueleto do plugin e provar, por partes, a cadeia de carregamento: manifesto e marketplace aceitos pelo Claude Code, router registrado com tabela coerente, hook que aprova o `Read` de uma skill base por caminho. Entregam-se também `validate-router.sh`, `check-skills.sh` e a base de testes em `tests/` (D3). O disparo real com o plugin carregado é provado na fase 16 (D11).

## Por que agora

É o menor recorte que valida a arquitetura copiada do `fullstack-development` (seção 6.6 do PTP). Todas as outras fases dependem do router, do hook de leitura e dos scripts de verificação.

## Pré-requisito

Portão aprovado. Início de sessão do RUNBOOK feito, com `origin/develop` presente (D15). `Base:` gravada no `PLAN.md`.

## Escopo

- `video-production/.claude-plugin/plugin.json` (RF-1) e entrada no `.claude-plugin/marketplace.json` (RF-2), só acrescentando
- `.gitignore`: `video-production/evals/results`, `video-production/evals/workspaces`, `video-production/evals/fixtures` — **sem barra final**, para cobrir também o link simbólico de D12 (D14)
- `video-production/LICENSE`: cópia de `fullstack-development/LICENSE`
- `skills/video-production-router/SKILL.md` com `description` provisória em português (RF-3), as seções de RF-4 e a tabela com uma linha (`video-base`)
- `skills/base/video-base/SKILL.md` mínima: só a checagem do FFmpeg no primeiro pedido (D9)
- `hooks/hooks.json` só com `PreToolUse/Read` e `hooks/allow-skill-read.sh` (RF-20); o `SessionStart` entra na fase 03
- `scripts/validate-router.sh` (RF-29) e `scripts/check-skills.sh` (RF-5), com as definições da seção "Definições"
- `tests/lib.sh` (`assert`, `must_fail`), `tests/run.sh`, `tests/test-bash32.sh` e os testes desta fase. Toda verificação se escreve `assert "<descrição>" <comando>`, inclusive as negativas (`assert "<descrição>" must_fail <comando>`), porque só essa forma é contada pelo `check-assertions.sh`

## Fora de escopo

- Hook `SessionStart` (fase 03)
- Conteúdo completo da `video-base` (fase 04)
- `description` final e disparo real do router (fase 16, D11)
- `CLAUDE.md`, `README.md` e `CHANGELOG.md` do plugin (fase 17)

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| O marketplace registra plugins com `name`, `source`, `description` | `.claude-plugin/marketplace.json:4-9` (develop `5287675`) | 2026-12-22 |
| `author` do `fullstack-development` é o objeto `name` + `email` a copiar | `fullstack-development/.claude-plugin/plugin.json:5-8` | 2026-12-22 |
| `fullstack-development/LICENSE` existe | `ls fullstack-development/LICENSE` (estação) | 2026-12-22 |
| O hook de leitura aprova só caminhos absolutos `.md` sob `skills/` (ou `pipelines/`), sem `..` | `fullstack-development/hooks/allow-skill-read.sh:18-25` | 2026-12-22 |
| `validate-router.sh` imprime `OK: N skills em disco = tabela do router` e sai 0; lista divergências nos dois sentidos e sai 1; exclui os routers do `find` | `fullstack-development/scripts/validate-router.sh:27-44` | 2026-12-22 |
| `count_assertions` conta `assert <algo>`, não `must_fail` sozinho; `is_test_file` reconhece `*/tests/*` | `fullstack-development/hooks/pipeline-common.sh` (funções `count_assertions` e `is_test_file`) | 2026-12-22 |
| Uma regra `.../workspaces/` com barra final não ignora um link simbólico com esse nome; sem a barra, ignora | teste com `git check-ignore` em repositório temporário (revisão da Etapa 1) | 2026-12-22 |
| `claude plugin validate <pasta>` roda na nuvem sem login; sai 1 sem `name` ou com JSON inválido; não confere se o `source` do marketplace existe | `claude plugin validate` em pastas temporárias (estação) | 2026-12-22 |
| `claude -p` não autentica na nuvem | `claude -p` com `--max-turns 1` (estação) | 2026-12-22 |

## Requisitos não funcionais

| Requisito | Marca |
|---|---|
| Padrões seguros | aplica — o hook aprova só `.md` sob `video-production/skills/` sem `..`; tudo o mais segue o fluxo normal de permissão (RF-20) |
| Versão-alvo da linguagem | aplica — bash 3.2: sem `mapfile`, `readarray`, `declare -A`, `${v,,}`, `${v^^}`, `&>>` (provado por `test-bash32.sh`); `jq` opcional |
| Concorrência e estado global | não aplica (scripts sem estado) |
| Validação de entrada | aplica — `file_path` vazio, relativo, com `..`, com espaço, fora de `skills/`, não `.md`; entrada malformada; com e sem `jq` no `PATH` |
| Idioma | aplica — mensagens dos scripts em português; comentários em inglês, como no `fullstack-development`; `description` do router em português (D-7) |
| Compatibilidade | aplica — nada em `fullstack-development/` muda (CA-13); invariantes da spec sem exceção (D13) |

## Método

- Copiar a forma dos scripts e do hook do `fullstack-development`, trocando os prefixos e as exclusões (`video-production-router/`, `*-workspace/`).
- Testes em bash com `tests/lib.sh`; cada teste aceita um nome de caso opcional como argumento.
- Valores esperados literais, escritos nos testes a partir desta spec.

### Definições

- Palavras: `wc -w` sobre o arquivo `SKILL.md` inteiro, com o frontmatter.
- Linhas de um bloco de código: as linhas entre a cerca de abertura e a de fechamento (` ``` ` ou `~~~`), sem contar as cercas.
- Ponteiro: toda ocorrência de `references/[A-Za-z0-9_-]+\.md`, resolvida a partir da pasta do `SKILL.md`.

### Casos dos testes

- `test-packaging.sh`: `jq -e '.plugins|length==2'`; cada `source` é diretório; entrada do `fullstack-development` igual à de `git show origin/develop:.claude-plugin/marketplace.json`; `version` = `0.1.0`; `author` igual ao do `fullstack-development`; as 3 linhas do `.gitignore`; com o link `video-production/evals/workspaces` criado, `git check-ignore -q` aceita; `claude plugin validate` reprova (`must_fail`) uma cópia em `mktemp -d` sem `name` e outra com JSON inválido.
- `test-validate-router.sh`: linha na tabela sem arquivo → sai 1 e lista em "Na tabela, mas sem arquivo"; `SKILL.md` fora da tabela → sai 1 e lista em "Em disco, mas fora da tabela"; `skills/domains/x-workspace/SKILL.md` em disco não muda o `OK: 1`.
- `test-check-skills.sh`: 2.000 palavras passa e 2.001 reprova; bloco de 7 linhas passa e de 8 reprova; ponteiro para arquivo inexistente reprova.
- `test-allow-skill-read.sh` (com e sem `jq`): `<raiz>/skills/x/SKILL.md` → `allow`; `<raiz>/skills/../../x.md`, `<raiz>/skills/x/script.sh`, `/etc/passwd`, `skills/x/SKILL.md` relativo, `file_path` vazio → saída sem decisão.

## Entregáveis

- **`plugin.json` e entrada do marketplace** — casos de falha: JSON inválido e `name` ausente reprovados pelo `claude plugin validate`; entrada do `fullstack-development` alterada; `source` inexistente
- **`allow-skill-read.sh`** — casos de falha: caminhos da lista de `test-allow-skill-read.sh` (CT-21)
- **`validate-router.sh`** — casos de falha: divergência nos dois sentidos (CT-2)
- **`check-skills.sh`** — casos de falha: 2.001 palavras, bloco de 8 linhas, ponteiro quebrado (CT-3)
- **`tests/lib.sh`** — casos de falha: `must_fail` de um comando que passa faz o teste falhar

## Critério de pronto

- [ ] Pacote e marketplace com os casos de `test-packaging.sh` (CT-27)
      Prova: `bash video-production/tests/test-packaging.sh` → exit 0

- [ ] Só o router no nível de registro (CA-1)
      Prova: `test "$(find video-production/skills -mindepth 2 -maxdepth 2 -name SKILL.md)" = "video-production/skills/video-production-router/SKILL.md"` → exit 0

- [ ] `validate-router.sh` confere 1 skill (CT-1)
      Prova: `bash video-production/scripts/validate-router.sh | grep -qx 'OK: 1 skills em disco = tabela do router'` → exit 0

- [ ] `validate-router.sh` acusa divergência nos dois sentidos e ignora `*-workspace/` (CT-2)
      Prova: `bash video-production/tests/test-validate-router.sh` → exit 0

- [ ] `check-skills.sh` nos limites de 2.000 palavras e 7 linhas e com ponteiro quebrado (CT-3)
      Prova: `bash video-production/tests/test-check-skills.sh` → exit 0

- [ ] Hook de leitura aprova só `.md` sob `skills/` sem `..`, com e sem `jq` (CT-21)
      Prova: `bash video-production/tests/test-allow-skill-read.sh` → exit 0

- [ ] Esquema do manifesto do plugin aceito pelo Claude Code
      Prova: `claude plugin validate video-production` → exit 0, limite: 120 s

- [ ] Esquema do marketplace aceito pelo Claude Code
      Prova: `claude plugin validate .` → exit 0, limite: 120 s

- [ ] Scripts compatíveis com bash 3.2
      Prova: `bash video-production/tests/test-bash32.sh` → exit 0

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

`high` — molde do plugin, hook que concede permissão de leitura e scripts que servem de oráculo para as fases seguintes. Revisado no ponto R1.

## Decisões

D3, D9, D13, D14 e D15 do `PLAN.md`.

## Emendas

- 2026-12-22 — origem D29 da fase 01 — *Método*: o `test-packaging.sh` compara a entrada do `fullstack-development` com `git merge-base origin/develop HEAD` (D15), não com a ponta da `develop`, e confere o link dos workspaces num repositório temporário. *Entregáveis*: `video-production/.gitattributes` (LF em `*.sh`, `*.md`, `*.json`); o hook aceita raiz e caminho com letra de unidade do Windows.
