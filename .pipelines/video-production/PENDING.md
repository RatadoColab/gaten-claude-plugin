# PENDING — video-production

Pendências do pipeline. No fechamento, as abertas viram issues do GitHub em `RatadoColab/gaten-claude-plugin` (destino de pendências do projeto, ver `RUNBOOK.md`), criadas só com autorização do André. Ver D2 do `PLAN.md`.

## P-001 — `check-proofs.sh` reprova prova manual em locale C
- Registrada em: 2026-12-22
- Contexto: `fullstack-development/scripts/check-proofs.sh` usa `grep -niE 'n[ãa]o exercitado'`; com `LANG` vazio o colchete casa um byte e a seção "Não exercitado" não é achada. Herdado do ponto A; fora de escopo (não se altera `fullstack-development/`). Contorno: rodar os scripts com `LC_ALL=C.UTF-8` (RUNBOOK).
- Dono: sem dono (sugestão: André, como issue do `fullstack-development`)
- Pronto quando: o script acha a seção em qualquer locale ou documenta a exigência de UTF-8.

## P-002 — Invariante 3 (ordem de queima) sem check por script
- Registrada em: 2026-12-22
- Contexto: a spec não define check que prove a ordem de queima da legenda; hoje depende das `expectations` do grader e das revisões R4 e R6.
- Dono: sem dono
- Pronto quando: o André decide se aceita a cobertura por grader e revisão ou se a fase 08 ganha um check (ex.: comparar quadro com legenda × quadro reenquadrado).

## P-003 — Formato da tag: D-20 × `claude plugin tag` (resolvida)
- Registrada em 2026-12-22. Resolvida em 2026-12-30 (fase 17, D63): o André escolheu `video-production--v0.1.0`; D-20 e CT-29 da spec emendados.

## P-004 — Caso do hook com lista de filtros cortada falhava às vezes (resolvida)
- Registrada em 2026-12-22 (fase 06). Resolvida em 2026-12-31 (fase 18, D65): o hook conta o prazo em segundos inteiros e, se o relógio virava antes de o vigia parar a lista de filtros, saía sem ler os encoders já respondidos. No momento ruim do relógio, 9 de 32 rodadas falhavam; depois do segundo acerto (D68), nenhuma de 40. No bash 3.2 do macOS resta uma janela pequena; `test-session-start.sh detection` tem um caso que reproduz a falha sempre.

## P-005 — Scripts da `effects` paravam em origem RGB e em Opus para MOV (resolvida)
- Registrada em 2026-12-25 (fase 14). Resolvida em 2026-12-31 (fase 18, D65): `hide.py`, `reframe.py`, `speed.py` e `join.py` aceitam origem RGB (convertida e marcada em BT.709), Opus com saída `.mov` vira AAC, e `%` no nome não estraga os quadros de conferência (`test-security.sh sources` e `names`).

## P-006 — Legenda depois de um corte, fora do comando `new-edit` (resolvida)
- Registrada em 2026-12-25 (fase 15). Resolvida em 2026-12-31 (D67, escolha do André): o `retime.py` mora em `references/retime.md` da `transcription`, com uma tabela do que passar em cada caso; `cutting`, `captions`, `effects`, `motion-graphics` e o comando apontam para ele (`test-new-edit-retime.sh pointers`). O caminho por linguagem natural, com o Claude lendo as skills, é exercitado nas fases 19 e 20.

## P-007 — FFmpeg 7.1 ignora `-color_primaries` e `-color_trc` (resolvida)
- Registrada e resolvida em 2026-12-30 (fase 16, D62). Falta só repetir no FFmpeg 6.1, na homologação (fase 19).

## P-008 — Comandos de instalação das skills diferentes dos do README (resolvida)
- Registrada em 2026-12-30 (fase 17). Resolvida em 2026-12-31 (D67): `ffmpeg-full` e a linha do `PATH` no macOS, Pillow pelo pacote do sistema e `python` no lugar de `python3` no Windows; `test-docs.sh installs` compara com o README. Os comandos do macOS e do Windows continuam por conferir numa máquina real (fase 19).

## P-009 — `ffprobe` aprovado de antemão no comando `new-edit` (resolvida)
- Registrada e resolvida em 2026-12-31 (fase 18 e D67). O André escolheu a opção A: `Bash(ffprobe:*)` saiu do `allowed-tools`, com D-17 da spec emendada; `test-new-edit-frontmatter.sh` reprova se voltar.
