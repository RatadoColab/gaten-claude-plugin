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
- Registrada em 2026-12-22 (fase 06). Resolvida em 2026-12-31 (fase 18, D65): o hook conta o prazo em segundos inteiros e, se o relógio virava antes de o vigia parar a lista de filtros, saía sem ler os encoders já respondidos. No momento ruim do relógio, 9 de 32 rodadas falhavam e agora nenhuma de 32; `test-session-start.sh detection` tem um caso que reproduz a falha sempre.

## P-005 — Scripts da `effects` paravam em origem RGB e em Opus para MOV (resolvida)
- Registrada em 2026-12-25 (fase 14). Resolvida em 2026-12-31 (fase 18, D65): `hide.py`, `reframe.py`, `speed.py` e `join.py` aceitam origem RGB (convertida e marcada em BT.709), Opus com saída `.mov` vira AAC, e `%` no nome não estraga os quadros de conferência (`test-security.sh sources` e `names`).

## P-006 — Legenda depois de um corte, fora do comando `new-edit`
- Registrada em: 2026-12-25 (fase 15)
- Contexto: a transcrição tem os tempos do vídeo original, e nenhuma skill explica como reajustá-los depois de cortar, acelerar ou pôr abertura. O comando `new-edit` traz um script para isso (`retime.py`, D60). Quem pede em linguagem natural ("tire os silêncios e coloque legenda"), sem o comando, passa pelo router e não vê esse script: a legenda pode sair fora do tempo, ou o Claude pode transcrever o vídeo editado de novo.
- Dono: sem dono (sugestão: mover o script para `references/` da `transcription` ou da `captions`, com o comando apontando para lá, antes da homologação da fase 19)
- Recomendação da fase 18 (2026-12-31), à espera do André: mover o `retime.py` para `references/` da `transcription`, com `cutting`, `captions` e o comando apontando para ele, antes da fase 19. É o pedido mais comum em linguagem natural, o script já existe e tem teste, e a 19 é a primeira a exercitar esse caminho.
- Pronto quando: as skills `cutting` e `captions` apontam para o reajuste dos tempos, ou o limite fica escrito nelas.

## P-007 — FFmpeg 7.1 ignora `-color_primaries` e `-color_trc` (resolvida)
- Registrada e resolvida em 2026-12-30 (fase 16, D62). Falta só repetir no FFmpeg 6.1, na homologação (fase 19).

## P-008 — Comandos de instalação das skills diferentes dos do README
- Registrada em: 2026-12-30 (fase 17)
- Contexto: (1) a `video-base` e o `ffmpeg-capabilities.md` mostram `brew install ffmpeg` no macOS; em 2026-12-30, a fórmula `ffmpeg` do Homebrew não traz libass, freetype, libvidstab nem zimg (página da fórmula), então legenda queimada, `drawtext`, `vidstab` e `zscale` faltam e as skills caem na alternativa. A `ffmpeg-full` traz tudo, mas fica fora do `PATH`. (2) A `motion-graphics` mostra `python3 -m pip install Pillow`, que o Ubuntu 24.04, o Debian 12 ou mais novo e o Python do Homebrew recusam. (3) No Windows, o instalador do Python cria `python` e não `python3`, que é o nome que as skills chamam; o README ensina a criar o `python3.exe`, e as skills não falam disso. O README já traz os comandos certos.
- Dono: sem dono (sugestão: corrigir as linhas nas 3 skills antes da fase 19, junto com a P-006)
- Pronto quando: as skills mostram os mesmos comandos do README, com teste, ou o André aceita a diferença.

## P-009 — `ffprobe` aprovado de antemão no comando `new-edit`
- Registrada em: 2026-12-31 (fase 18, achado M3)
- Contexto: `Bash(ffprobe:*)` está em `allowed-tools` por D-17 da spec, como ferramenta só de leitura. Não é: `-o`, `-report` e `-f lavfi` com `metadata=print:file=` gravam arquivos, e uma URL como entrada acessa a rede. Um texto hostil dentro de um vídeo ou legenda teria de convencer o Claude a rodar isso. Mitigado na fase 18 com regras no comando e na `video-base`, que dependem de o Claude segui-las.
- Opções: A) tirar o `ffprobe` da lista (recomendada): a pessoa passa a ver o pedido de permissão também nele, e pode aprovar uma vez para a sessão; muda D-17, CT ligado ao frontmatter e uma frase do comando e do README. B) Hook que confere as opções do `ffprobe`: mantém a comodidade, mais código para manter. C) Aceitar com a mitigação.
- Dono: André (decisão), antes da fase 19
- Pronto quando: a opção escolhida está no comando, na spec e em `test-new-edit-frontmatter.sh`.
