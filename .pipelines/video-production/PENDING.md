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

## P-004 — Caso do hook com lista de filtros cortada falha às vezes
- Registrada em: 2026-12-22 (fase 06)
- Contexto: `tests/test-session-start.sh`, caso "lista de filtros cortada no meio" (fase 03): em 1 de cerca de 10 rodadas da suíte, com a máquina ocupada, a linha sai com `encoders: libx265=? libsvtav1=?` em vez de `sim` (o FFmpeg falso responde os encoders na hora, e só a lista de filtros fica presa por 10 s). Isolado, o caso passou em 18 de 18 rodadas. Pode ser corrida entre o vigia que para o programa preso e a leitura das outras respostas (D34), ou só o prazo de 3 s sob carga. Não foi mudado na fase 06, que não mexe no hook.
- Ocorrências depois do registro: fase 09, 1 vez numa rodada com subagentes; fase 11 (2026-12-24), 1 vez numa rodada da suíte e 1 vez isolado, com passagem nas rodadas seguintes.
- Dono: sem dono (sugestão: revisar na fase 18 ou na homologação, fase 19, com o tempo do hook no computador do André)
- Pronto quando: a causa é achada e o caso passa em 50 rodadas seguidas da suíte, ou o caso é ajustado com a razão registrada.

## P-005 — Scripts da `effects` param em origem RGB e em Opus para MOV
- Registrada em: 2026-12-25 (fase 14)
- Contexto: as correções da revisão da fase 14 (D59) foram testadas também nos scripts da `effects` (fase 13, fechada): `reframe.py` e `hide.py` param com erro do FFmpeg numa origem H.264 em RGB (`color_space` `gbr`, comum em gravação de tela sem perda), e o `reframe.py` para com áudio Opus e saída `.mov`; com `%d` no nome da saída, os quadros de conferência não são gravados e nada avisa. Nos dois primeiros casos nada é entregue errado: o script sai com `ERRO:`. O `join.py` e o `speed.py` não foram testados com essas entradas.
- Fase 15 (2026-12-25): não corrigida, por estar fora do escopo escrito da fase (D60). No comando `new-edit` os dois casos são contornados (intermediários em MP4, origem em RGB convertida antes).
- Dono: sem dono (sugestão: corrigir na fase 18)
- Pronto quando: os quatro scripts da `effects` passam nesses três casos ou o limite fica escrito na skill.

## P-006 — Legenda depois de um corte, fora do comando `new-edit`
- Registrada em: 2026-12-25 (fase 15)
- Contexto: a transcrição tem os tempos do vídeo original, e nenhuma skill explica como reajustá-los depois de cortar, acelerar ou pôr abertura. O comando `new-edit` traz um script para isso (`retime.py`, D60). Quem pede em linguagem natural ("tire os silêncios e coloque legenda"), sem o comando, passa pelo router e não vê esse script: a legenda pode sair fora do tempo, ou o Claude pode transcrever o vídeo editado de novo.
- Dono: sem dono (sugestão: mover o script para `references/` da `transcription` ou da `captions`, com o comando apontando para lá, antes da homologação da fase 19)
- Pronto quando: as skills `cutting` e `captions` apontam para o reajuste dos tempos, ou o limite fica escrito nelas.

## P-007 — FFmpeg 7.1 ignora `-color_primaries` e `-color_trc` (resolvida)
- Registrada e resolvida em 2026-12-30 (fase 16, D62). Falta só repetir no FFmpeg 6.1, na homologação (fase 19).

## P-008 — Comandos de instalação das skills diferentes dos do README
- Registrada em: 2026-12-30 (fase 17)
- Contexto: (1) a `video-base` e o `ffmpeg-capabilities.md` mostram `brew install ffmpeg` no macOS; em 2026-12-30, a fórmula `ffmpeg` do Homebrew não traz libass, freetype, libvidstab nem zimg (página da fórmula), então legenda queimada, `drawtext`, `vidstab` e `zscale` faltam e as skills caem na alternativa. A `ffmpeg-full` traz tudo, mas fica fora do `PATH`. (2) A `motion-graphics` mostra `python3 -m pip install Pillow`, que o Ubuntu 24.04, o Debian 12 ou mais novo e o Python do Homebrew recusam. (3) No Windows, o instalador do Python cria `python` e não `python3`, que é o nome que as skills chamam; o README ensina a criar o `python3.exe`, e as skills não falam disso. O README já traz os comandos certos.
- Dono: sem dono (sugestão: corrigir as linhas nas 3 skills antes da fase 19, junto com a P-006)
- Pronto quando: as skills mostram os mesmos comandos do README, com teste, ou o André aceita a diferença.
