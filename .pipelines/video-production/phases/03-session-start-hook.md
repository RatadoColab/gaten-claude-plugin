# Fase 03 — Hook SessionStart

## Objetivo

Detectar, no início da sessão, vídeos e projeto Remotion e injetar uma linha factual com o ambiente (RF-16), no formato fixo da seção "Linha injetada", ficando em silêncio quando não houver vídeo nem Remotion e em `/` e `$HOME` (D-16), dentro de 5 s (RNF-2).

## Por que agora

A linha do hook é a primeira informação que o Claude recebe sobre o ambiente; as skills contam com ela, e a convivência com o `fullstack-development` (CA-14) depende do silêncio.

## Pré-requisito

Fases 01 e 02 concluídas (FFmpeg falso disponível).

## Escopo

- `video-production/hooks/session-start.sh` e a entrada `SessionStart` em `hooks/hooks.json` (`startup|resume|clear|compact`, `timeout: 5`)
- Raiz do projeto em `${CLAUDE_PROJECT_DIR:-$PWD}`, como no `fullstack-development`
- Busca de vídeos com `-iname` (extensões em qualquer caixa, `.MOV` de celular, D25), até 3 níveis, ignorando `node_modules`, `.git`, `vendor`, `dist`, `build`, `edit`; `package.json` procurado na raiz do projeto
- Filtros e encoders lidos pela coluna do nome (`awk '$2=="x"'`), nunca por `grep -w` com espaços
- Pacotes Python por `importlib.util.find_spec` num processo em segundo plano encerrado com `kill` após 2 s (o macOS não tem `timeout`); `python3` que falha ou demora conta como ausente
- `tests/test-session-start.sh` com os casos da seção "Casos do teste"

## Fora de escopo

- Checagem do FFmpeg em sessão sem vídeo (fica na `video-base`, fase 04)
- macOS e Git Bash reais (CT-32, fase 19)

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| O hook do `fullstack-development` usa `${CLAUDE_PROJECT_DIR:-$PWD}`, pula `/` e `$HOME` e fica calado sem detecção | `fullstack-development/hooks/session-start.sh:6`, `:10-13`, `:182-183` | 2026-12-22 |
| Extensões, profundidade 3, pastas ignoradas e itens da linha | `.claude/specs/video-production.md:197` | 2026-12-22 |
| Silêncio sem vídeo nem Remotion, e em `/` e `$HOME` | `.claude/specs/video-production.md:76` (D-16) | 2026-12-22 |
| `grep -w " drawtext "` não acha o filtro na saída de `ffmpeg -filters` (a coluna de flags antes do nome é caractere de palavra) | `ffmpeg -hide_banner -filters | awk '$2=="drawtext"'` × `grep -wc " drawtext "` (estação) | 2026-12-22 |
| FFmpeg da estação lista `subtitles`, `drawtext`, `vidstabdetect`, `zscale`, `libx265`, `libsvtav1` e não lista `whisper` | `ffmpeg -hide_banner -filters | awk '{print $2}'` e `-encoders` (estação) | 2026-12-22 |

Conferir no pré-voo da fase, anexando o resultado (comando e data) à tabela acima:

- No Git Bash, `python3` pode ser o atalho da Microsoft Store, que não executa (P16): o caso `slow-python` cobre o tratamento; a confirmação real fica para a fase 19

Resultado do pré-voo (2026-12-22, nuvem): `ffmpeg -hide_banner -filters | awk '$2=="whisper"'` vazio e `subtitles`, `drawtext`, `vidstabdetect`, `zscale` presentes; `-encoders` lista `libx265` e `libsvtav1`; `ffmpeg -version` informa `6.1.1-3ubuntu5` (o hook mostra `6.1.1`, sem o sufixo da distribuição). Um `python3` falso que dorme 10 s deixou o hook preso 10 s na primeira versão, porque o processo filho (`sleep`) segurava a saída da substituição de comando: a resposta passou a ser lida de um descritor próprio com `read -t 2` (D32).

## Requisitos não funcionais

| Requisito | Marca |
|---|---|
| Padrões seguros | aplica — nomes de arquivo nunca são avaliados pelo shell; o hook não escreve em disco; texto injetado factual e não imperativo |
| Versão-alvo da linguagem | aplica — bash 3.2 (provado por `test-bash32.sh`); só `bash`, `grep`, `sed`, `find`, `awk`; `jq` só se existir |
| Concorrência e estado global | não aplica (o hook só lê) |
| Validação de entrada | aplica — `CLAUDE_PROJECT_DIR` vazio ou inexistente, nomes com espaço, quebra de linha e `$(...)`, extensões em maiúsculas |
| Idioma | aplica — a linha injetada é em português |
| Compatibilidade | aplica — convive com o hook do `fullstack-development` (CA-14); invariantes sem exceção (D13) |

## Método

- Testes com `PATH` controlado e FFmpeg falso, exceto o caso `timing`, que usa o FFmpeg e o `python3` reais (o falso mede menos tempo).
- O valor esperado é o texto literal da seção "Linha injetada", montado para cada ambiente falso.

### Linha injetada

Formato fixo (exemplo com o ambiente da estação e 3 vídeos):

`video-production: 3 vídeo(s); ffmpeg 6.1.1; filtros: whisper=não subtitles=sim drawtext=sim vidstabdetect=sim zscale=sim; encoders: libx265=sim libsvtav1=sim; ferramentas: auto-editor=não scenedetect=não espeak-ng=não; python: faster_whisper=não whisperx=não; remotion=não`

Sem FFmpeg, o trecho `ffmpeg 6.1.1` vira `ffmpeg não encontrado` e os filtros e encoders saem como `?`.

### Casos do teste

`no-ffmpeg` (CT-17); `timing` (5.000 arquivos e 3 vídeos, ≤ 5 s, CT-19); `silent` (sem vídeo, `/`, `$HOME`, projeto Go sem vídeos); `detection` (cada filtro, encoder, ferramenta e pacote, com o FFmpeg falso escondendo cada um); `remotion` (`package.json` com `remotion` e 0 vídeos → linha com `0 vídeo(s)` e `remotion=sim`); `depth` (vídeo no nível 4 não conta; vídeo dentro de `edit/` não conta); `uppercase` (`.MOV` conta); `slow-python` (`python3` falso que dorme 10 s: hook termina em menos de 5 s e os pacotes saem `não`); `adversarial-names` (`$(touch x).mp4`, nome com espaço e com quebra de linha: nada executado, linha íntegra); `hooks-json` (`timeout: 5`, matcher, `PreToolUse/Read` intacto).

## Entregáveis

- **`session-start.sh`** — casos de falha: sem `ffmpeg` (CT-17); 5.000 arquivos (CT-19); `/` e `$HOME`; pasta sem vídeo; nome malicioso; `python3` lento ou quebrado
- **Entrada no `hooks.json`** — casos de falha: `timeout` diferente de 5; matcher errado; manifesto recusado

## Critério de pronto

- [ ] Sem `ffmpeg` no `PATH`, a linha informa "ffmpeg não encontrado" (CT-17)
      Prova: `bash video-production/tests/test-session-start.sh no-ffmpeg` → exit 0

- [ ] Pasta com 5.000 arquivos e 3 vídeos: termina em até 5 s com a linha, com FFmpeg e Python reais (CT-19, RNF-2)
      Prova: `bash video-production/tests/test-session-start.sh timing` → exit 0, limite: 120 s

- [ ] Silêncio sem vídeo, em `/`, em `$HOME` e em projeto Go sem vídeos (D-16, parte do hook de CA-14)
      Prova: `bash video-production/tests/test-session-start.sh silent` → exit 0

- [ ] Linha literal da seção "Linha injetada" para cada combinação de recurso ausente
      Prova: `bash video-production/tests/test-session-start.sh detection` → exit 0

- [ ] Remotion sem vídeos gera a linha com `remotion=sim`
      Prova: `bash video-production/tests/test-session-start.sh remotion` → exit 0

- [ ] Profundidade, pasta `edit/` e extensões em maiúsculas tratadas
      Prova: `bash video-production/tests/test-session-start.sh depth uppercase` → exit 0

- [ ] `python3` lento ou quebrado não estoura os 5 s e conta como ausente
      Prova: `bash video-production/tests/test-session-start.sh slow-python` → exit 0, limite: 60 s

- [ ] Nome de arquivo com `$(...)`, espaço e quebra de linha não é executado nem quebra a linha
      Prova: `bash video-production/tests/test-session-start.sh adversarial-names` → exit 0

- [ ] `hooks.json` com `SessionStart` de `timeout: 5` e o `PreToolUse/Read` intacto
      Prova: `bash video-production/tests/test-session-start.sh hooks-json` → exit 0

- [ ] Manifesto do plugin ainda aceito depois da mudança no `hooks.json`
      Prova: `claude plugin validate video-production` → exit 0, limite: 120 s

- [ ] Suíte estática e de hooks verde
      Prova: `bash video-production/tests/run.sh` → exit 0, limite: 600 s

- [ ] Nenhum arquivo de teste perdeu assertivas nem ganhou skips
      Prova: `bash fullstack-development/scripts/check-assertions.sh .pipelines/video-production` → exit 0

- [ ] Nenhum arquivo de mídia rastreado ou pendente no git (restrição da spec, D14)
      Prova: `test -z "$(git ls-files -co --exclude-standard | grep -iE '\.(mp4|mov|mkv|webm|m4v|avi|mts|mxf|wav|mp3|m4a)$')"` → exit 0

- [ ] `fullstack-development/` sem alteração desde o ponto em que a branch saiu da `develop` (CA-13, D15)
      Prova: `git diff --quiet "$(git merge-base origin/develop HEAD)" -- fullstack-development/` → exit 0

## Revisão

`high` — portabilidade, tempo e entrada vinda do disco do usuário. Revisado no ponto R2.

## Decisões

D13 e D25 do `PLAN.md`.

## Emendas

- 2026-12-22 — origem D33 da fase 03 — *Método*: FFmpeg e Python rodam em paralelo a partir de `/`, lidos até um prazo de 4 s; `.mts` conta como vídeo só acima de 256 KiB (um módulo TypeScript `.mts` não pode quebrar o silêncio de D-16); a linha tem a forma `ffmpeg não respondeu` quando o FFmpeg existe mas não responde; o caso `uppercase` usa um `.MTS` de 300 KiB e verifica `vite.config.mts`; `/`, `//` e a raiz de unidade do Git Bash ficam em silêncio.
- 2026-12-22 — origem D34 da fase 03 — *Método*: cada programa (FFmpeg, `python3`, `python`) tem um vigia que o para, com os filhos diretos, até 3 s depois do início do hook, e imprime `rc=N` no fim; uma lista de filtros ou encoders só vale com `rc=0`, senão cada item sai `?`; o Python roda na pasta do projeto, com a pasta tirada do `sys.path`; a raiz de unidade só é pulada no Git Bash, Cygwin e WSL; um link conta só quando leva a um arquivo comum (o limite do `.mts` vale para o destino).
