# Fase 03 — Hook SessionStart

## Objetivo

Detectar, no início da sessão, vídeos e projeto Remotion e injetar uma linha factual com o ambiente (RF-16), ficando em silêncio quando não houver vídeo e em `/` e `$HOME` (D-16), dentro de 5 s (RNF-2).

## Por que agora

A linha do hook é a primeira informação que o Claude recebe sobre o ambiente; as skills (fase 04 em diante) contam com ela, e a convivência com o `fullstack-development` (CA-14) depende do silêncio.

## Pré-requisito

Fases 01 e 02 concluídas (FFmpeg falso disponível).

## Escopo

- `video-production/hooks/session-start.sh` e a entrada `SessionStart` em `hooks/hooks.json` (`startup|resume|clear|compact`, `timeout: 5`)
- Detecção de filtros e encoders pela **coluna do nome** da saída de `-filters`/`-encoders` (ver premissas), nunca por `grep -w` com espaços
- Pacotes Python por `importlib.util.find_spec`, com tempo limitado, sem importar
- `tests/test-session-start.sh` com os casos `no-ffmpeg`, `timing`, `silent`, `detection`, `remotion`, `hooks-json`, `adversarial-names`

## Fora de escopo

- Checagem do FFmpeg em sessão sem vídeo (fica na `video-base`, fase 04)
- macOS e Git Bash reais (CT-32, fase 19)

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| O hook do `fullstack-development` pula `/` e `$HOME` e fica calado sem detecção | `fullstack-development/hooks/session-start.sh:10-13` e `:182-183` | 2026-12-22 |
| Extensões, profundidade 3, pastas ignoradas e itens da linha | `.claude/specs/video-production.md:197` | 2026-12-22 |
| Silêncio sem vídeo nem Remotion, e em `/` e `$HOME` | `.claude/specs/video-production.md:76` (D-16) | 2026-12-22 |
| `grep -w " drawtext "` não acha o filtro na saída de `ffmpeg -filters` (a coluna de flags antes do nome é caractere de palavra); o filtro existe na estação | `ffmpeg -hide_banner -filters | grep drawtext` × `grep -wc " drawtext "` (estação) | 2026-12-22 |
| FFmpeg da estação lista `subtitles`, `drawtext`, `vidstabdetect`, `zscale`, `libx265`, `libsvtav1` e não lista `whisper` | `ffmpeg -hide_banner -filters` e `-encoders` (estação) | 2026-12-22 |

Conferir no pré-voo da fase (premissas "não conferido" da spec, `.claude/specs/video-production.md:111-126`), anexando o resultado à tabela acima:

- No Git Bash, `python3` pode ser o atalho da Microsoft Store, que não executa (P16): o hook trata `python3` que falha como ausente; confirmação real na fase 19

## Requisitos não funcionais

| Requisito | Marca |
|---|---|
| Padrões seguros | aplica — nomes de arquivo nunca são avaliados pelo shell (nome `$(touch x).mp4`); o hook não escreve em disco; texto injetado factual e não imperativo |
| Versão-alvo da linguagem | aplica — bash 3.2 (macOS), sem `mapfile`, `declare -A` nem `${var,,}`; só `bash`, `grep`, `sed`, `find`; `jq` só se existir |
| Concorrência e estado global | não aplica (o hook só lê) |
| Validação de entrada | aplica — JSON de entrada sem `cwd`, pasta inexistente, nomes com espaço, quebra de linha e `$(...)` |
| Idioma | aplica — a linha injetada é em português |
| Compatibilidade | aplica — nada em `fullstack-development/` muda (CA-13); invariantes da spec sem exceção |

## Método

- Testes com `PATH` controlado e FFmpeg falso; a medição de tempo usa uma pasta temporária com 5.000 arquivos e 3 vídeos.
- Valores esperados literais (texto exato da linha para um ambiente falso conhecido).

## Entregáveis

- **`session-start.sh`** — casos de falha: sem `ffmpeg` (CT-17); 5.000 arquivos (CT-19); `/` e `$HOME`; pasta sem vídeo; nome malicioso; `python3` que falha
- **Entrada no `hooks.json`** — casos de falha: `timeout` diferente de 5; matcher errado

## Critério de pronto

- [ ] Sem `ffmpeg` no `PATH`, a linha informa "ffmpeg não encontrado" (CT-17)
      Prova: `bash video-production/tests/test-session-start.sh no-ffmpeg` → exit 0

- [ ] Pasta com 5.000 arquivos e 3 vídeos: termina em até 5 s com a linha (CT-19, RNF-2)
      Prova: `bash video-production/tests/test-session-start.sh timing` → exit 0, limite: 120 s

- [ ] Silêncio sem vídeo, em `/`, em `$HOME` e em projeto Go sem vídeos (D-16, parte do hook de CA-14)
      Prova: `bash video-production/tests/test-session-start.sh silent` → exit 0

- [ ] Filtros, encoders, ferramentas e pacotes Python detectados pelo nome, sem importar pacotes
      Prova: `bash video-production/tests/test-session-start.sh detection` → exit 0

- [ ] `package.json` com `remotion` é detectado
      Prova: `bash video-production/tests/test-session-start.sh remotion` → exit 0

- [ ] Nome de arquivo com `$(...)`, espaço e quebra de linha não é executado nem quebra a linha
      Prova: `bash video-production/tests/test-session-start.sh adversarial-names` → exit 0

- [ ] `hooks.json` com `SessionStart` de `timeout: 5` e o `PreToolUse/Read` da fase 01 intacto
      Prova: `bash video-production/tests/test-session-start.sh hooks-json` → exit 0

- [ ] Suíte estática e de hooks verde
      Prova: `bash video-production/tests/run.sh` → exit 0, limite: 600 s

- [ ] Nenhum arquivo de teste perdeu assertivas nem ganhou skips
      Prova: `bash fullstack-development/scripts/check-assertions.sh .pipelines/video-production` → exit 0

- [ ] `fullstack-development/` sem alteração em relação à `develop` (CA-13)
      Prova: `git diff --quiet origin/develop -- fullstack-development/` → exit 0

## Revisão

`high` — portabilidade, tempo e entrada vinda do disco do usuário. Revisado no ponto R2.

## Decisões

Nenhuma própria da fase. A armadilha do `grep -w` vira premissa e caso de teste.

## Emendas

Nenhuma.
