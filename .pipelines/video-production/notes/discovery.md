# Descoberta (Etapa 1, seção 4.2) — 2026-12-22

Estação = container na nuvem em que a Etapa 1 foi feita. Fatos conferidos com os comandos indicados.

## Repositório (ponto A)

- `develop` em `5287675`; `feature/video-production` em `e2f3fd4` (só a spec). `main` atrás da `develop`.
- Um único plugin no marketplace (`.claude-plugin/marketplace.json`). Nenhuma pasta `video-production/`. Sem `CLAUDE.md` na raiz.
- `.gitignore` não cobre `video-production/evals/{results,workspaces,fixtures}/`.
- Pendências do repositório: só issues do GitHub (`fullstack-development/CLAUDE.md:218-220`).
- Commits seguem `<plugin>: <tema>` (`git log origin/develop`).

## Estação

- Ubuntu 24.04.5; FFmpeg 6.1.1-3ubuntu5 com `--enable-libass --enable-libfreetype --enable-libvidstab --enable-libzimg`.
- Filtros presentes: `subtitles`, `ass`, `drawtext`, `vidstabdetect`, `vidstabtransform`, `zscale`, `tonemap`, `lut3d`, `xfade`, `pixelize`, `arnndn`, `loudnorm`, `ebur128`, `silencedetect`, `scdet`. Ausente: `whisper`.
- Encoders: `libx264`, `libx265`, `libsvtav1`.
- Ausentes: `espeak-ng`, `auto-editor`, `scenedetect`, `faster_whisper`, `whisperx`. Presentes: Python 3 com Pillow, `jq`, `claude` (com `plugin eval`), plugin `skill-creator`.
- `origin/HEAD` do clone aponta para `origin/main`, que está atrás da `develop`: o `/security-review` compararia com a branch errada (fase 18 faz `git remote set-head origin develop`).

## Armadilhas encontradas

- `ffmpeg -filters | grep -w " drawtext "` devolve 0 linhas mesmo com o filtro presente: a coluna de flags (`T.C`) antes do nome é caractere de palavra. Detectar pela coluna do nome (`awk '$2=="drawtext"'`). Vira caso da fase 03.
- `fullstack-development/scripts/check-proofs.sh` com `LANG` vazio (locale C) não acha a seção "Não exercitado" (o `[ãa]` do `grep` casa um byte só) e reprova toda prova manual de homologação. Com `LC_ALL=C.UTF-8` passa. Herdado do ponto A; registrado como P-001 e no RUNBOOK.

## Estação × ambiente real

- A estação atende o mínimo de D-11 (6.1) e as bibliotecas da pré-condição, mas não o FFmpeg ≥ 8.0 nem o `espeak-ng`.
- Não exercitado na estação sem instalação: F11 (fala), CT-26 com motor real, caminho do filtro `whisper` (P1), macOS e Git Bash (CT-32). Prova obrigatória da fase 19.
- Execução na nuvem decidida pelo André (D10); o que só roda no computador dele ficou nas fases 16 e 19 (D11), e as instalações (FFmpeg novo, `espeak-ng`, `faster-whisper`) ficaram na fase 20, também lá (D27).
- A sessão da nuvem roda como root (`id -u` = 0): `chmod` não impede escrita (D22).

## Ferramentas de revisão

- `/code-review`: alvo por lista de arquivos (não aceita intervalo).
- `/security-review`: precisa de `git remote set-head origin develop`.
- Agente `fullstack-development:security-reviewer`: disponível no plugin.

## Achados de 2026-12-22 (após a escolha da nuvem)

- `claude -p` na nuvem: "Claude Code isn't signed in inside this container". `claude plugin eval`, o `run_loop` do `skill-creator` e fumaças com o plugin carregado não rodam aqui (D11).
- `claude plugin validate <pasta>` roda sem login e aprova o `fullstack-development` e o marketplace com avisos (README sem linha de instalação).
- `claude plugin tag` cria tags no formato `{name}--v{version}`; D-20 da spec pede `video-production-v<versão>`. Decidir na fase 17 (P-003).
