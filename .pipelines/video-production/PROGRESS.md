# PROGRESS — video-production

## Retomada

- Etapa: 2 — Execução. Fases 01 a 18 concluídas (a 05 em 2026-12-31, depois da 18).
- Fase em andamento: nenhuma; ajustes da P-010 e da P-011, escolhidos pelo André.
- Próximo passo exato: corrigir a P-010 e a P-011 (D70), com fixtures, testes e revisão, e enviar. Depois, fase 19, no computador do André, quando ele pedir.
- Arquivos não commitados: nenhum.
- Consumo do limite de 5 horas na primeira sessão da fase 16 (informado pelo André por outra sessão): `check-router-eval.sh` (12 casos x 3) com fumaça e convivência, de 3% a 30%; `run_loop`, de 30% a 99% em 3 rodadas. A prova do disparo usa `--read` enquanto a `description` não mudar.
- Não provado: os passos do README no macOS e no Windows (fase 19); as correções da fase 18 com o Claude executando as skills (sem rodada de confirmação; a fase 20 roda todos os casos); o comportamento do Claude diante de texto hostil num arquivo; o hook no bash 3.2 real.
- D62 no FFmpeg 6.1.1 da nuvem: a suíte inteira passa (17 arquivos, com o `color_tags` corrigido na fase 16). Falta a rodada de confirmação das skills alteradas.
- Pendências abertas: P-001, P-002 e, da fase 05, P-010 (gravação de tela VFR lida como 60 fps constantes) e P-011 (zumbido grave esconde as pausas). Resolvidas em 2026-12-31: P-004 e P-005 (fase 18), P-006, P-008 e P-009 (D67).
- Bloqueios: nenhum. Em aberto sem bloquear: D-8 da spec, vídeo original de câmera (o de celular da fase 05 parece recodificado), limite do `.mts` (D33) e do `file_absent` (D36); casos que medem pouco registrados nos `iteration-log.md` (`cutting`, `transcription`, `captions`, `audio`, `quality`, `export`, `effects`, `motion-graphics` e `new-edit`: o F4 é um tom constante, sem fala, com pico folgado; o `afftdn` atrasa o som em cerca de 25 ms; nenhum check da `quality` mede quanto o tremido caiu, e o do `ct-40` passa com a palavra "vidstab"; na `export`, o limite do `ct-14` é 10 MiB e nenhum check distingue corte de reescala nem cobre lista de edição, GOP e B-frames; na `effects`, o F1 e o F7 só diferem na resolução, nenhum check mede o offset da transição nem os pixels da área escondida, e o `fake_log_contains` aceita qualquer `drawbox`; na `motion-graphics`, nenhum check mede tamanho, contraste ou acabamento do título, e o do `ct-42` aceita qualquer PNG em `edit/`, até os de conferência; no `new-edit`, os `checks` de "não" passam também sem o plugin, e nenhum caso exercita legenda queimada, vertical, abertura, vários vídeos ou uma correção); envio real ao YouTube de um MP4 sem lista de edição não testado (D52); a spec cita "scale+crop animados" para o zoom, que não centra no FFmpeg 6.1 (D57).
- Testes de referência: suíte verde (`run.sh`: 18 arquivos do plugin) e `check-assertions` OK; `test-tools.sh` 97.
- Cobertura provada: 38 / 42 (CT-24, CT-28 e CT-35 na fase 16; CT-29 na 17), mais o CT-26 só sem motor e o CT-25 só na metade da nuvem. Pendentes: CT-23, CT-25, CT-26 e CT-32.
- Gasto acumulado: sem gasto externo; fase 04 cerca de 12,5 milhões de tokens em subagentes; fase 06 cerca de 20 milhões; fase 07 cerca de 5 milhões; fase 08 cerca de 9 milhões; fase 09 cerca de 5 milhões (30 execuções e 6 graders); fase 10 cerca de 5,7 milhões (30 execuções e 7 graders); fase 11 cerca de 7,7 milhões (40 execuções, 7 graders e 1 analyzer); fase 12 cerca de 5,3 milhões (30 execuções, 7 graders e 1 analyzer); fase 13 cerca de 7,5 milhões (40 execuções, 9 graders e 1 analyzer); fase 14 cerca de 6,1 milhões (31 execuções e 7 graders); fase 15 cerca de 7,8 milhões (40 execuções e 7 graders), mais as revisões.

## Registro

| Data | Fase | Feito | Resultado | Próximo passo |
|---|---|---|---|---|
| 2026-12-31 | 05 | O André conferiu a análise do vídeo do celular (prova manual), informou que o arquivo veio do Google Fotos e escolheu fechar a fase, enviar os commits e corrigir a P-010 e a P-011 | 8 de 8 critérios; fase 05 concluída; push para `origin/feature/video-production` com o ok dele, sem PR | Correções da P-010 e da P-011 |
| 2026-12-31 | 05 | Fumaça com 1 vídeo de celular e 1 gravação de tela enviados pelo André (só leitura): `check-real-hook.sh` com casos de falha no `test-tools.sh real-hook`, inventário da `video-base` comparado com o `ffprobe`, `notes/real-env.md` (D69); P-010 e P-011 abertas, nenhuma skill mudou | 7 provas por comando OK, a manual espera o André; suíte verde (18 arquivos), `check-assertions` OK, `test-tools.sh` 97; não exercitado: vídeo original de câmera, `shellcheck` (ausente; `bash -n` OK) | Resposta do André sobre a análise e ok para o push |
| 2026-12-31 | 18+ | Ajustes antes da fase 19, escolhidos pelo André (D67): `ffprobe` fora do `allowed-tools` (P-009), `retime.py` na `transcription` com ponteiros nas skills (P-006) e comandos de instalação iguais aos do README (P-008); revisão `high` com 9 achados, nenhum alto (D68); push para `origin/feature/video-production` com o ok dele | suíte verde (18 arquivos), `check-assertions` OK; `develop` intocada; sem PR | Fase 19, no computador do André |
| 2026-12-31 | 18 | Push de `20d2708` e `80ee3a3` para `origin/feature/video-production` com o ok do André | `origin/feature/video-production` = `80ee3a3` antes deste commit; `develop` intocada; sem PR | Decisões do André (P-009, P-006) |
| 2026-12-31 | 18 | `/security-review` e `security-reviewer` sobre a branch inteira; triagem com `check-triage.sh`; correções com `test-security.sh` (13 scripts, 2 regras na `video-base`, hook) e revisão `high` do commit de correção (10 achados, nenhum alto, D65 e D66); P-004 e P-005 resolvidas, P-009 aberta | nenhum achado crítico ou alto; suíte verde (18 arquivos), `check-assertions` OK, `check-proofs --run` 9/9, `test-tools.sh` 79 | Decisões do André (P-009, P-006); fase 19 no computador dele |
| 2026-12-30 | 17 | Push de `bc6b4df` e `c30d654` para `origin/feature/video-production` com o ok do André | `origin/feature/video-production` = `c30d654`; `develop` intocada; sem PR | Fase 18 |
| 2026-12-30 | 17 | `README.md`, `CLAUDE.md` e `CHANGELOG.md` do plugin; tabela, seção e árvore no README da raiz; `test-docs.sh` e `check-root-readme.sh`; tag `video-production--v0.1.0` (P-003 resolvida, D63); revisão `high` em 1 rodada (10 achados, nenhum alto, D64); P-008 aberta | suíte verde (17 arquivos), `check-assertions` OK, `check-proofs --run` 8/8, `test-tools.sh` 65; instalação pelo marketplace conferida numa configuração vazia (pasta local e branch no GitHub); não exercitado: passos do README no macOS e no Windows, `shellcheck` (ausente) | Fase 18 |
| 2026-12-30 | 16 | Push de `3952906`, `09b1550` e `7a4913a` para `origin/feature/video-production` com o ok do André; Retomada atualizada | `origin/feature/video-production` = `7a4913a` antes deste commit; `develop` intocada; sem PR | Fase 17, quando o André pedir |
| 2026-12-30 | 16 | 12 casos de disparo, 20 consultas, 3 ferramentas e `test-router-limits.sh`; disparo medido; `run_loop` (3 iterações, `description` mantida); P-007 corrigida (D62); revisão `medium` com correções | 13 provas OK; 27/27 positivos, 0/9 negativos; `shellcheck` sem avisos | Push com o ok do André; depois a fase 17 |
| 2026-12-25 | 15 | Push de `05a8807`, `66cc214`, `6cf4768` e `6a3c169` para `origin/feature/video-production` com o ok do André; Retomada atualizada; mídias das execuções apagadas | `origin/feature/video-production` = `6a3c169` antes deste commit; `develop` intocada; sem PR | Fase 16, no computador do André, quando ele pedir |
| 2026-12-25 | 15 | Comando `new-edit` (`commands/new-edit.md`, com as ferramentas de D-17, 9 passos e o script de tempos da transcrição), `evals.json` com 4 casos, oráculo e 2 testes novos (D60); cadeias conferidas na estação: pausa, abertura, som, legenda e WhatsApp; palavra cortada, velocidade, vertical, abertura, legenda animada e tamanho-alvo; junção com transição; iterações 1 e 2 (com o plugin 100% nas duas; sem 42,5% na iteração 1, D43); taxa do som no `render_edl.py` da `cutting`; revisão `high` em 1 rodada (10 achados, nenhum alto, D61); confirmação com 1 execução por caso (19/19); matriz com CT-22, CT-34 e CA-11; P-005 deixada para a 18 e P-006 aberta; início de sessão com o commit `05a8807` puxado do bundle 01-14 | suíte verde (15 arquivos), `check-assertions` OK, `check-proofs --run` 13/13, `check-premises` OK (5), `check-e2e` 3/3 nos 4 casos (iteração 2), `check-skill-evidence` OK (3 iterações), `test-tools.sh` 48; não exercitado: o comando digitado no Claude Code de verdade (perguntas na tela, pedidos de permissão, sessão retomada; fases 16 e 19), o limite de 3 correções (CT-23, fase 19), vídeo e fala reais, `shellcheck` (ausente), macOS e Windows | Push com o ok do André; depois a fase 16, no computador dele |
| 2026-12-25 | 14 | Push de `95ef380`, `81c76f1`, `0e0b07d` e `64645b2` para `origin/feature/video-production` com o ok do André; Retomada atualizada; mídias das execuções apagadas | `origin/feature/video-production` = `64645b2` antes deste commit; `develop` intocada; sem PR | Fase 15, numa sessão nova |
| 2026-12-25 | 14 | Skill `motion-graphics` (SKILL.md com 1.393 palavras e 4 referências, com o `titulo.py` nos motores `drawtext` e Pillow conferido no F1, F7, F9, F10, F15 e em origens de teste com SAR 16:15 a 25 fps sem áudio, RGB, MKV com áudio mais longo, vídeo atrasado, Opus, MP3 e FLAC), `evals.json` com 3 casos e o `package.json` do projeto Remotion, oráculo e termos nos testes, linha e precedência do Remotion no router (D58); licença do Remotion conferida (P11); iterações 1 e 2 (com o plugin 100% nas duas; sem 30,8% na iteração 1, D43); revisão `high` em 1 rodada (10 achados, nenhum alto, D59); confirmação com 1 execução por caso (17/17) e mais 1 do `ct-20-remotion` depois de um ajuste de texto; matriz com CT-20 e CT-42; P-005 aberta para a `effects`; início de sessão com o commit `95ef380` puxado do bundle 01-13 | suíte verde, `check-assertions` OK, `check-proofs --run` 13/13, `check-premises` OK (12), `check-e2e` 3/3 nos 3 casos (iteração 2), `check-skill-evidence` OK (3 iterações); não exercitado: `shellcheck` (ausente; `py_compile` no script Python), skills oficiais do Remotion instaladas e uma renderização de verdade, `drawtext` do FFmpeg 8 e 9, vídeo e fala reais, fontes do macOS e do Windows | Push com o ok do André; depois a fase 15 |
| 2026-12-24 | 13 | Push de `bb25e77`, `10c0736`, `f3bfc62` e `d7fffbe` para `origin/feature/video-production` com o ok do André; Retomada atualizada; mídias das execuções apagadas | `origin/feature/video-production` = `d7fffbe` antes deste commit; `develop` intocada; sem PR | Fase 14, numa sessão nova |
| 2026-12-24 | 13 | Skill `effects` (SKILL.md com 1.753 palavras e 5 referências, com `join.py`, `reframe.py`, `speed.py` e `hide.py` conferidos no F1, F7, F10, numa cópia HDV com SAR 4:3, num vídeo de 25 fps e numa foto 4:3), `evals.json` com 4 casos, oráculo e termos nos testes, linha no router (D56); iterações 1 e 2 (com o plugin 100% nas duas; sem 52,5% na iteração 1, D43); revisão `high` em 1 rodada (9 achados, nenhum alto, D57); confirmação com 1 execução por caso (21/21); matriz com CT-15 e CT-37; início de sessão com o commit `bb25e77` puxado do bundle 01-12 e o clone aprofundado (emenda no RUNBOOK) | suíte verde, `check-assertions` OK, `check-proofs --run` 13/13, `check-premises` OK (12), `check-e2e` 3/3 nos 4 casos (iteração 2), `check-skill-evidence` OK (3 iterações); não exercitado: `shellcheck` (ausente; `ast.parse` nos scripts Python), chroma key num vídeo gravado de verdade, rosto ou placa em movimento, `minterpolate` na câmera lenta, Windows | Push com o ok do André; depois a fase 14 |
| 2026-12-24 | 12 | Push de `eabbab8`, `dd81204`, `d2125ae` e `2caaafe` para `origin/feature/video-production` com o ok do André; Retomada atualizada; mídias das execuções apagadas | `origin/feature/video-production` = `2caaafe` antes deste commit; `develop` intocada; sem PR | Fase 13, numa sessão nova |
| 2026-12-24 | 12 | Skill `color` (SKILL.md com 1.377 palavras e 3 referências, com os scripts de medida e de LUT conferidos no F1, F12, F13 e em origens de teste SD marcada em parte, em pé com rotação, sem vídeo, LUT 1D e `LUT_3D_INPUT_RANGE`), `evals.json` com 3 casos, oráculo e termos nos testes, linha no router (D54); iterações 1 e 2 (com o plugin 100% nas duas; sem 80,0% na iteração 1, D43); revisão `high` em 1 rodada (10 achados, nenhum alto, D55); confirmação com 1 execução por caso (15/15); matriz com o CT-33 | suíte verde, `check-assertions` OK, `check-proofs --run` 12/12, `check-premises` OK (10), `check-e2e` 3/3 nos 3 casos (iteração 2), `check-skill-evidence` OK (3 iterações); não exercitado: HDR real (só um padrão PQ sintético), LUT de log de câmera em material de câmera, cor numa tela calibrada, Windows | Push com o ok do André; depois a fase 13 |
| 2026-12-24 | 11 | Push de `8a22880`, `4448f43`, `26505b6` e `f392096` para `origin/feature/video-production` com o ok do André; Retomada atualizada; mídias das execuções apagadas | `origin/feature/video-production` = `f392096` antes deste commit; `develop` intocada; sem PR | Fase 12, na mesma sessão |
| 2026-12-24 | 11 | Skill `export` (SKILL.md com 1.614 palavras e 3 referências, com o script de exportação conferido no F5, F6, F15 e em origens de teste SD, quadrada, 4:5 e 320×240), `evals.json` com 4 casos, oráculo e termos nos testes, linha no router (D52); iterações 1 e 2 (com o plugin 100% nas duas; sem 50,0% na iteração 1, D43); revisão `high` em 1 rodada (10 achados, nenhum alto, D53); confirmação com 1 execução por caso (18/18); matriz com CT-12, CT-13, CT-14 e a metade nuvem do CT-25; início de sessão com o commit `8a22880` puxado do bundle 01-10 | suíte verde, `check-assertions` OK, `check-proofs --run` 14/14, `check-e2e` 3/3 nos 4 casos (iteração 2), `check-skill-evidence` OK (3 iterações); não exercitado: `shellcheck` (ausente; `ast.parse` no script Python), encoders de hardware com placa (a estação lista e não tem), envio real às plataformas, pasta somente leitura (fase 19, D22), Windows | Push com o ok do André; depois a fase 12 |
| 2026-12-24 | 10 | Push de `46be84a`, `da2f7c0`, `3d96b0d` e `49cf23d` para `origin/feature/video-production` com o ok do André; Retomada atualizada; mídias das execuções apagadas | `origin/feature/video-production` = `49cf23d` antes deste commit; `develop` intocada; sem PR | Fase 11, numa sessão nova |
| 2026-12-23 | 10 | Skill `quality` (SKILL.md com 1.355 palavras e 3 referências com 2 scripts conferidos no F6, F8, F9 e cópias com defeito), `evals.json` com 3 casos, oráculo e termos nos testes, linha no router (D50); iterações 1 e 2 (com o plugin 95,6% e 100%; sem 48,4% na iteração 1, D43); revisão `high` em 1 rodada (10 achados, nenhum alto, D51); confirmação com 1 execução por caso (16/16); matriz com CT-16, CT-36 e CT-40; início de sessão com o commit `46be84a` puxado do bundle 01-09 | suíte verde, `check-assertions` OK, `check-proofs --run` 12/12, `check-e2e` 3/3 nos 3 casos (iteração 2), `check-skill-evidence` OK (3 iterações); não exercitado: `shellcheck` (ausente; `bash -n` no teste alterado e `ast.parse` nos scripts Python), vídeo real tremido, libvidstab com `fileformat` (o 6.1 não tem), upscale por IA, Windows | Push com o ok do André; depois a fase 11 |
| 2026-12-23 | 09 | Push de `9d5d212`, `8618dc0`, `c3a8f59` e `17016a4` para `origin/feature/video-production` com o ok do André; Retomada atualizada; mídias das execuções apagadas | `origin/feature/video-production` = `17016a4` antes deste commit; `develop` intocada; sem PR | Fase 10, numa sessão nova |
| 2026-12-23 | 07 | Push de `38a7cf2`, `c7cbbfd`, `2cfada0` e `6f575ec` para `origin/feature/video-production` com o ok do André; mídias do workspace local apagadas; Retomada atualizada | `origin/feature/video-production` = `6f575ec` antes deste commit; `develop` intocada; sem PR | Fase 08, quando o André pedir |
| 2026-12-23 | 09 | Skill `audio` (SKILL.md com 1.036 palavras e 3 referências, com o script de normalização em duas passadas conferido no F4), `evals.json` com 3 casos, oráculo e termos nos testes, linha no router, uma linha da `video-base` (pasta `edit/` ao lado do vídeo) (D48); iterações 1 e 2 (com o plugin 100% nas duas; sem 40,0% na iteração 1, D43); revisão `high` em 1 rodada (10 achados, nenhum alto, D49); confirmação com 1 execução por caso (15/15); matriz com CT-7, CT-8 e CT-39 | suíte verde, `check-assertions` OK, `check-proofs --run` 12/12, `check-e2e` 3/3 nos 3 casos (iteração 2), `check-skill-evidence` OK (3 iterações); não exercitado: `shellcheck` (ausente), fala real, pico perto do limite depois do AAC (o F4 tem pico folgado), `arnndn` com modelo, Windows | Push com o ok do André; depois a fase 10 |
| 2026-12-23 | 08 | Push de `e796cea`, `80c3899`, `3afa64d` e `46ea33d` para `origin/feature/video-production` com o ok do André; Retomada atualizada; mídias das execuções apagadas | `origin/feature/video-production` = `46ea33d` antes deste commit; `develop` intocada; sem PR | Fase 09 |
| 2026-12-23 | 08 | Skill `captions` (SKILL.md com 1.460 palavras e 5 referências com 3 scripts conferidos no FFmpeg 6.1), `evals.json` com 5 casos e `files/` (`limits.json`, `sample-words.json`, `special.txt`), oráculo e termos nos testes, linha no router (D46); iterações 1 e 2 (com o plugin 98,7% e 100%; sem 60,0% na iteração 1, D43); revisão `high` em 1 rodada (10 achados, nenhum alto, D47); confirmação com 1 execução por caso (25/25); matriz com CT-9, CT-10, CT-11 e CT-41 | suíte verde, `check-assertions` OK, `check-proofs --run` 14/14, `check-e2e` 3/3 nos 5 casos (iteração 2), `check-skill-evidence` OK (3 iterações); não exercitado: `shellcheck` (ausente; `bash -n`), F11 com fala real (fase 20), aparência nos aplicativos de destino, Windows | Push com o ok do André; depois a fase 09 |
| 2026-12-23 | 07 | Skill `transcription` (SKILL.md com 1.403 palavras e 4 referências com 3 scripts conferidos na estação), `evals.json` com 3 casos, cache semeado `files/transcript-f1.json`, oráculo e termos nos testes, linha no router (D44); iterações 1 e 2 (com o plugin 100% nas duas; sem 73,9% na iteração 1, D43); revisão `high` em 2 rodadas (10 e 10 achados, D45), com uma linha da `video-base` (caminho no filtergraph); confirmação com 1 execução por caso (14/14); matriz com CT-18 e CT-26 (sem motor) | suíte verde, `check-assertions` OK, `check-proofs --run` 12/12, `check-e2e` 3/3 nos 3 casos (iteração 2), `check-skill-evidence` OK (3 iterações); não exercitado: `shellcheck` (ausente; `bash -n`), motor real (`faster-whisper`, `whisperx`, filtro `whisper`, fase 20), Windows | Push com o ok do André; depois a fase 08 |
| 2026-12-23 | 07–15 | Plano ajustado a pedido do André para gastar menos (D43): `without_skill` só na iteração 1; revisão em uma rodada `high`, com a segunda só para achado crítico ou alto; uma ou duas fases por sessão; confirmação com 1 execução por caso depois das correções. Emendas no `RUNBOOK.md` e nas specs das fases 07 a 15 (só *Método* e *Revisão*) | `check-proofs` e `check-premises` sem falha nas fases 07 a 15; *Escopo* e *Pronto quando* sem mudança | Push com o ok do André; depois a fase 07, quando ele pedir |
| 2026-12-22 | 06 | Push de `946db47`, `d1951c3` e `81d01b6` para `origin/feature/video-production` com o ok do André; Retomada atualizada; sessão encerrada a pedido dele | `origin/feature/video-production` = `81d01b6` antes deste commit; `develop` intocada; sem PR | Fase 07, quando o André pedir |
| 2026-12-22 | 06 | Fechamento: ajuste aprovado pelo André (pelo menos 0,05 s antes da fala que volta; aviso de frase quebrada) e iteração 3; revisão `high` de `2b95989..HEAD` com 10 achados corrigidos (D41) e iteração 4 (com o plugin 100%, sem 51,0%); revisão `high` de integração `Base..HEAD` com 9 achados corrigidos (D42) e iteração 5 (com o plugin 100%, sem 55,0%); checagem de impacto; matriz com CT-4, CT-5, CT-6 e CT-38 provados | suíte verde, `check-assertions` OK, `check-proofs --run` 15/15, `check-e2e` 3/3 nos 5 casos, `check-skill-evidence` OK (5 iterações); não exercitado: `shellcheck` (ausente), auto-editor e PySceneDetect (ausentes), fala real; `test-session-start.sh` falhou 1 vez em cerca de 10 rodadas da suíte sob carga (P-004) | Push com o ok do André; depois a fase 07 |
| 2026-12-22 | 06 | Skill `cutting` (SKILL.md com 1.590 palavras e 4 referências com 4 scripts conferidos no F1, F3 e F14), `evals.json` com 5 casos, `words-f3.json`, oráculo e termos nos testes, linha no router; 2 iterações do skill-creator (com o plugin 100% nas duas; sem 58,3% e 50,0%); D39, D40; emenda conferida no RUNBOOK | suíte verde, `check-assertions` OK, `check-proofs --run` 15/15, `check-e2e` 3/3 nos 5 casos, `check-skill-evidence` OK; não exercitado: `shellcheck` (ausente; `bash -n`), auto-editor e PySceneDetect (ausentes) | Revisão do André (D40) |
| 2026-12-22 | 04 | Skill `video-base` com 4 referências, `evals.json` com 4 casos, 3 testes novos e 3 iterações do skill-creator (com o plugin 100% nas 3; sem o plugin 61,9%, 58,5% e 58,5%); revisão `xhigh` em 2 rodadas (15 e 15 achados, D37 e D38); workspaces fora da pasta do projeto (D35) | suíte verde (587 assertivas), `check-proofs --run` 14/14, `check-e2e` 3/3 nos 4 casos, `check-skill-evidence` OK; não exercitado: `shellcheck` (ausente), versões do `apt` por distribuição (do conhecimento do modelo) | Parada da sequência: push com o ok do André |
| 2026-12-22 | 03 | Fechamento: revisão `xhigh` em 2 rodadas (15 e 12 achados, todos introduzidos pela fase e corrigidos com teste, D33 e D34); checagem de impacto com emenda na fase 19 (CT-32: `ffmpeg.exe` travado no Git Bash) | suíte verde (548 assertivas), `check-proofs --run` 14/14, `check-assertions` OK; hook em 0,1 s normal e 3,0 s com FFmpeg e Python travados; não exercitado: `shellcheck` (ausente), Git Bash e macOS reais (CT-32, fase 19) | Fase 04 |
| 2026-12-22 | 03 | `hooks/session-start.sh`, entrada `SessionStart` no `hooks.json` e `test-session-start.sh` (10 casos); D32 | suíte verde (10 arquivos, 546 assertivas), `check-proofs --run` 14/14, `check-assertions` OK; hook em 0,3 s com 5.003 arquivos e ~2,2 s com `python3` travado | Commit e revisão `xhigh` |
| 2026-12-22 | 02 | Fechamento: revisão `xhigh` em 2 rodadas (15 e 15 achados, todos introduzidos pela fase e corrigidos com teste, D31); `x.trf` gerado por teste removido do git; checagem de impacto com emenda no RUNBOOK (FFmpeg falso por execução) | suíte verde (491 assertivas), `test-tools.sh` 48, `check-proofs --run` 11/11, `check-assertions` OK; não exercitado: `shellcheck` (ausente) e F11 (sem `espeak-ng`, fase 20) | Fase 03 |
| 2026-12-22 | 02 | `make-fixtures.sh` (F1–F15, F11 pulado), `check-evals.sh` com os 26 tipos, FFmpeg falso, `check-e2e.sh`, `check-skill-evidence.sh` e os testes; D30 | suíte verde (9 arquivos, 454 assertivas), `test-tools.sh` 37, `check-proofs --run` 11/11, `check-assertions` OK; fixtures em 28 s | Commit e revisão `xhigh` |
| 2026-12-22 | 01 | Fechamento: revisão `xhigh` em 2 rodadas (15 e 14 achados, todos introduzidos pela fase e corrigidos com teste, D29); checagem de impacto com emendas nas fases 04, 06 e 19; matriz atualizada | suíte verde (211 assertivas), `check-proofs --run` 14/14, `check-assertions` OK; não exercitado: `shellcheck` (ausente; `bash -n` em todos os scripts) e o hook no Windows real (CT-32, fase 19) | Fase 02 |
| 2026-12-22 | 01 | Esqueleto: manifesto, marketplace, `.gitignore`, LICENSE, router, `video-base` mínima, hook de leitura, `validate-router.sh`, `check-skills.sh`, `tests/` | suíte verde (6 arquivos); `check-proofs --run` 14/14; `check-assertions` OK | Commit e revisão `xhigh` |
| 2026-12-22 | 01 | Início de sessão na nuvem (clone `--depth 50`, `origin/develop`), `check-assertions --snapshot` (0 arquivos de teste) | Estado confere com a Retomada | Fase 01 |
| 2026-12-22 | Etapa 1 | Portão aprovado pelo André; emendas aplicadas na spec | `check-proofs.sh` e `check-premises.sh` sem falha | Fase 01 em modo autônomo |
| 2026-12-22 | Etapa 1 | Revisão das specs (4.5) e execução na nuvem; homologação dividida em 19 e 20 | D10 a D26; checagens sem falha | Portão com o André |
| 2026-12-22 | Etapa 1 | Abertura, descoberta, PLAN, RUNBOOK, 19 specs de fase, matriz A × B | Checagens de prova e premissa sem falha | Validação da divisão em fases pelo André |

## Checklist por fase

Skills e arquivos lidos na sessão de 2026-12-22 (seção 6.1, item 1): `fullstack-development/CLAUDE.md`, `PLAN.md`, `RUNBOOK.md`, `PROGRESS.md`, `ptp.md` (seções 3, 6 e 7), `commands/pipeline-ptp.md`, `skills/base/devops-base/references/shell-pitfalls.md`, `hooks/session-start.sh`, `allow-skill-read.sh`, `pipeline-common.sh`, `scripts/validate-router.sh`, `check-assertions.sh`, `skills/fullstack-router/SKILL.md`, a spec do plugin e as specs das fases 01 a 04.

### Fase 01
- [x] `plugin.json`, entrada no marketplace, 3 linhas do `.gitignore`, LICENSE
- [x] Router com uma linha e `video-base` mínima (D9)
- [x] `hooks.json` com `PreToolUse/Read` e `allow-skill-read.sh`
- [x] `validate-router.sh` e `check-skills.sh`
- [x] `tests/lib.sh`, `run.sh`, `test-bash32.sh`, `test-lib.sh`, `test-packaging.sh`, `test-validate-router.sh`, `test-check-skills.sh`, `test-allow-skill-read.sh`
- [x] Provas do *Critério de pronto* (`check-proofs --run`)
- [x] Revisão `xhigh` (autônomo: `high` + 1), 2 rodadas, e checagem de impacto

### Fase 02
- [x] Pré-voo: `espeak-ng` ausente (F11 pulado), Pillow 13.0.0, filtros `silencedetect`, `astats`, `ebur128`, `anoisesrc`, `aevalsrc` presentes (2026-12-22)
- [x] `make-fixtures.sh` e `test-fixtures.sh`
- [x] `check-evals.sh` e `test-check-evals.sh`
- [x] `tests/fakes/make-fake-ffmpeg.sh` e `test-fake-ffmpeg.sh`
- [x] `tools/check-e2e.sh`, `tools/check-skill-evidence.sh` e `tools/tests/test-tools.sh`
- [x] Provas do *Critério de pronto* (`check-proofs --run`)
- [x] Revisão `xhigh` (2 rodadas) e checagem de impacto

### Fase 03
- [x] Pré-voo (filtros, encoders, versão; P16 pelo caso `slow-python`)
- [x] `hooks/session-start.sh` e entrada no `hooks.json`
- [x] `tests/test-session-start.sh` com os 10 casos da spec
- [x] Provas do *Critério de pronto* (`check-proofs --run`)
- [x] Revisão `xhigh` e checagem de impacto

### Fase 04
- [x] Pré-voo (FFmpeg 9.1 e 9.0.3 na página oficial; brew e winget; 4 comportamentos no 6.1.1)
- [x] `SKILL.md` e as 4 referências, com os termos obrigatórios
- [x] `evals.json`, 3 iterações e `iteration-log.md`
- [x] `test-capabilities-matrix.sh`, `test-evals-values.sh`, `test-skill-content.sh`
- [x] Provas do *Critério de pronto* (`check-proofs --run`)
- [x] Revisão `xhigh` e checagem de impacto

### Fase 05
- [x] Pré-voo (FFmpeg 6.1.1; vídeos iguais aos enviados, por hash)
- [x] `check-real-hook.sh` e casos de falha no `test-tools.sh real-hook`
- [x] Inventário dos 2 vídeos comparado com o `ffprobe`; `notes/real-env.md`
- [x] Provas por comando do *Critério de pronto* (`check-proofs --run`)
- [x] Prova manual do inventário, com o André (2026-12-31)
- [x] Checagem de impacto

### Fase 06
- [x] Pré-voo (`silencedetect`, keyframes com `-c copy`, `scdet`; scripts do skill-creator com skill aninhada)
- [x] `SKILL.md` e as 4 referências, com os termos obrigatórios
- [x] `evals.json`, `files/words-f3.json`, 2 iterações e `iteration-log.md`
- [x] Oráculo em `test-evals-values.sh`, termos em `test-skill-content.sh`, linha no router
- [x] Provas do *Critério de pronto* (`check-proofs --run`)
- [x] Revisão do André (D40): aprovada com o ajuste; iteração 3
- [x] Revisão `high` da fase (10 achados, D41) e iteração 4
- [x] Revisão `high` de integração `Base..HEAD` (9 achados, D42), iteração 5 e checagem de impacto

### Fase 07
- [x] Pré-voo (sem `whisper` nem pacotes Python; opções do filtro pela documentação do 8.1; tamanho do `small`)
- [x] `SKILL.md` e as 4 referências, com os termos obrigatórios
- [x] `evals.json`, `files/transcript-f1.json`, 2 iterações e `iteration-log.md`
- [x] Oráculo em `test-evals-values.sh`, termos em `test-skill-content.sh`, linha no router
- [x] Provas do *Critério de pronto* (`check-proofs --run`)
- [x] Revisão `high` (2 rodadas, D45), confirmação (D43) e checagem de impacto

### Fase 08
- [x] Pré-voo (P5 Netflix pt-BR, P7 margens 9:16, P9 legenda por container; escapes de ASS e `drawtext` e troca de fonte conferidos em quadros)
- [x] `SKILL.md` e as 5 referências, com os termos obrigatórios
- [x] `evals.json`, `files/` (3 arquivos), 2 iterações e `iteration-log.md`
- [x] Oráculo em `test-evals-values.sh`, termos em `test-skill-content.sh`, linha no router
- [x] Provas do *Critério de pronto* (`check-proofs --run`)
- [x] Revisão `high` (1 rodada, D47), confirmação (D43) e checagem de impacto

### Fase 09
- [x] Pré-voo (P8 podcast; `loudnorm` a 192 kHz; salto no tempo do áudio depois do `loudnorm` em AAC; filtros da estação, nenhum `.rnnn`)
- [x] `SKILL.md` e as 3 referências, com os termos obrigatórios
- [x] `evals.json`, 2 iterações e `iteration-log.md`
- [x] Oráculo em `test-evals-values.sh`, termos em `test-skill-content.sh`, linha no router
- [x] Provas do *Critério de pronto* (`check-proofs --run`)
- [x] Revisão `high` (1 rodada, D49), confirmação (D43) e checagem de impacto

### Fase 10
- [x] Pré-voo (filtros da estação; duas passadas do vidstab e `deshake` no F8; falso 6.1 sem vidstab; diagnóstico calibrado em cópias com defeito)
- [x] `SKILL.md` e as 3 referências, com os termos obrigatórios
- [x] `evals.json`, 2 iterações e `iteration-log.md`
- [x] Oráculo em `test-evals-values.sh`, termos em `test-skill-content.sh`, linha no router
- [x] Provas do *Critério de pronto* (`check-proofs --run`)
- [x] Revisão `high` (1 rodada, D51), confirmação (D43) e checagem de impacto

### Fase 15
- [x] Pré-voo (formato de comando e `disable-model-invocation` na página do Claude Code; cadeia de scripts das skills no F1)
- [x] `commands/new-edit.md` com o literal de D-17 e o script de tempos da transcrição
- [x] `evals.json`, 2 iterações e `iteration-log.md`
- [x] Oráculo em `test-evals-values.sh`, `test-new-edit-frontmatter.sh` e `test-new-edit-retime.sh`
- [x] Provas do *Critério de pronto* (`check-proofs --run`)
- [x] Revisão `high` (1 rodada, D61), confirmação (D43) e checagem de impacto

### Fase 14
- [x] Pré-voo (licença do Remotion e skills oficiais em remotion.dev; comando de instalação nos pacotes da CLI; opções e matriz de cor do `drawtext`; Pillow; `loop` e `fps`)
- [x] `SKILL.md` e as 4 referências, com os termos obrigatórios
- [x] `evals.json`, `files/remotion-project/package.json`, 2 iterações e `iteration-log.md`
- [x] Oráculo em `test-evals-values.sh`, termos em `test-skill-content.sh`, linha e precedência no router
- [x] Provas do *Critério de pronto* (`check-proofs --run`)
- [x] Revisão `high` (1 rodada, D59), confirmação (D43) e checagem de impacto

### Fase 13
- [x] Pré-voo (filtros `xfade`, `acrossfade`, `pixelize`, `atempo`, `chromakey`, `colorkey`, `despill`, `zoompan`, `drawbox`, `delogo`, `vignette` e `noise` da estação; mensagens do `xfade` com entradas diferentes; matriz do `overlay` e do `despill`)
- [x] `SKILL.md` e as 5 referências, com os termos obrigatórios
- [x] `evals.json`, 2 iterações e `iteration-log.md`
- [x] Oráculo em `test-evals-values.sh`, termos em `test-skill-content.sh`, linha no router
- [x] Provas do *Critério de pronto* (`check-proofs --run`)
- [x] Revisão `high` (1 rodada, D57), confirmação (D43) e checagem de impacto

### Fase 12
- [x] Pré-voo (filtros `lut3d`, `lut1d`, `zscale`, `colorspace`, `tonemap` da estação; formato `.cube`; matriz do FFmpeg em volta de filtros RGB)
- [x] `SKILL.md` e as 3 referências, com os termos obrigatórios
- [x] `evals.json`, 2 iterações e `iteration-log.md`
- [x] Oráculo em `test-evals-values.sh`, termos em `test-skill-content.sh`, linha no router
- [x] Provas do *Critério de pronto* (`check-proofs --run`)
- [x] Revisão `high` (1 rodada, D55), confirmação (D43) e checagem de impacto

### Fase 11
- [x] Pré-voo (encoders e filtros da estação; páginas do YouTube, Shorts, miniatura e WhatsApp; guia secundário para Reels e TikTok)
- [x] `SKILL.md` e as 3 referências, com os termos obrigatórios
- [x] `evals.json`, 2 iterações e `iteration-log.md`
- [x] Oráculo em `test-evals-values.sh`, termos em `test-skill-content.sh`, linha no router
- [x] Provas do *Critério de pronto* (`check-proofs --run`)
- [x] Revisão `high` (1 rodada, D53), confirmação (D43) e checagem de impacto

### Fase 17
- [x] Pré-voo (fórmulas `ffmpeg` e `ffmpeg-full` do Homebrew; compilações da gyan.dev; pacotes no PyPI; instalação de plugins na página do Claude Code)
- [x] `README.md`, `CLAUDE.md`, `CHANGELOG.md` e README da raiz
- [x] `tests/test-docs.sh`, `tools/check-root-readme.sh` e o caso `root-readme` do `test-tools.sh`
- [x] Provas do *Critério de pronto* (`check-proofs --run`)
- [x] Revisão `high` (1 rodada, D64) e checagem de impacto

### Fase 18
- [x] Pré-voo (`origin/HEAD` na `develop`, merge-base presente, retrato das assertivas)
- [x] `/security-review` (na sessão principal, sem subagentes) e `security-reviewer`; relatórios em `notes/`
- [x] Triagem em `notes/security-18.md`, `tools/check-triage.sh` e o caso `triage` do `test-tools.sh`
- [x] Correções com teste e varredura do mesmo padrão (`tests/test-security.sh`)
- [x] Provas do *Critério de pronto* (`check-proofs --run`)
- [x] Revisão `high` do commit de correção (1 rodada, D66) e checagem de impacto

## Checagem de impacto

- Fase 01 (2026-12-22): D29 afeta fases futuras — ponteiros entre skills na forma `${CLAUDE_PLUGIN_ROOT}/skills/...` (emendas nas fases 04 e 06, só *Método*) e conferência do hook com raiz `C:\...` no Git Bash (emenda na fase 19, só *Método*). Nenhuma decisão anterior contrariada; nenhuma fase fechada reaberta.
- Fase 02 (2026-12-22): D30 e D31 afetam as fases de skill — o FFmpeg falso é criado por execução com o log como 5º argumento e o modo `ausente` serve ao caso sem FFmpeg (emenda no RUNBOOK, passo 4 da "Fase de skill"); `junction_peaks` mantém os valores da fase 06 (20 ms, 6 dB) com a medição por agudos. Nenhuma fase fechada reaberta; D29 não é contrariada.
- Fase 03 (2026-12-22): D32, D33 e D34 afetam só a fase 19 — no CT-32 em Git Bash, conferir que um `ffmpeg.exe` travado é parado (emenda só no *Método*); a linha injetada mantém o formato da spec, com `?` também para lista cortada. O limite de 256 KiB do `.mts` (D33) fica para o André confirmar no fim da sequência. Nenhuma decisão anterior contrariada; nenhuma fase fechada reaberta.
- Fase 04 (2026-12-22): D35 muda o RUNBOOK (workspaces e FFmpeg falso numa pasta local do container; emenda já aplicada) e vale para as fases 06 a 15. D36 e D38 afetam as fases 11 e 12 (regra de marcação BT.709 numa origem sem marca de cor) e as fases de skill (oráculo com `fixtures/`, campo `ffmpeg` e frase do pedido em `test-evals-values.sh`). O limite do `file_absent` (só `inputs/edit/`) e o regex de VFR com a sigla ficam para o André decidir, porque mudar exige reabrir a fase 02 ou os valores do portão. Nenhuma fase fechada reaberta.
- Fase 06 (2026-12-22): D39 e o procedimento conferido valem para as fases 07 a 14 (emenda no RUNBOOK: página de revisão sem mídia, `checks.txt` das `without_skill` à mão, arquivo de check com nome fixo, grader avisado da aprovação prévia). A fase 07 deve gravar o JSON de palavras no formato que a `cutting` lê (`words` com `word`, `start` e `end`), já pedido pelo RF-8. D41 é uma leitura de D-14 (respiro de 0,15 s no total, com pelo menos 0,05 s antes da fala que volta), sem mudar o valor da spec. A revisão de integração `Base..HEAD` do ponto R3 foi feita (D42) e mudou uma linha da `video-base` (fase 04, cor numa origem sem marca), sem reabrir a fase: os casos da `video-base` não medem cor, e a regra vale até as skills `export` e `color` decidirem (D36). D42 também emenda o passo 2 da "Fase de skill" (ponteiros entre referências e arquivos antes da aprovação). Nenhuma fase fechada reaberta.
- Fase 07 (2026-12-23): D44 vale para as fases com FFmpeg falso (o log do falso é criado vazio no preparo, para um caso que não chama o FFmpeg não reprovar por "log ausente"). D45 mudou uma linha da `video-base` (caminho no filtergraph entre aspas simples, com `\:` dentro e `/` no lugar de `\`), sem reabrir a fase 04: os casos da `video-base` não passam caminho por filtergraph; a fase 08 (`subtitles`, `fontsdir`) confere a regra. A `cutting` lê o JSON da `transcription` sem mudança (conferido com o script de palavras no JSON semeado); a frase dela "quando ela estiver na tabela do router" agora é verdadeira e ficou como está. A fase 20 prova o motor real (CT-26 com motor, P1) e o ambiente virtual. Nenhuma decisão anterior contrariada; nenhuma fase fechada reaberta.
- Fase 08 (2026-12-23): D46 e D47 valem para as fases que desenham sobre o vídeo. Fases 11 (exportação), 13 (reenquadramento e efeitos) e 14 (títulos): a legenda queimada é o último filtro, e o ASS é gerado com a largura e a altura do quadro final, então essas skills passam o tamanho da saída para a `captions` e não põem filtro depois dela; a fase 14 pode reaproveitar a regra de escape do `drawtext` de `escaping.md` (dois níveis, ou `textfile` com `expansion=none`). Fase 15: o comando chama a `captions` por último. Fase 20: CA-6 com a fala do F11. Os nomes fixos `<base>.srt/.vtt/.ass` são um desvio de D-15 registrado em D46. P-002 segue aberta (invariante 3 sem check por script). Nenhuma decisão anterior contrariada; nenhuma fase fechada reaberta.
- Fase 09 (2026-12-23): D48 mudou uma linha da `video-base` (a pasta `edit/` é a do vídeo, não a pasta onde o comando roda), sem reabrir a fase 04: os casos da `video-base` já gravam ao lado do vídeo. A regra de refazer os tempos do áudio com `asetpts` depois do `loudnorm` vale para as fases 11 (exportação, que normaliza para o destino) e 15 (comando que encadeia as skills); a 11 pode reaproveitar o script de `loudness.md`. A mistura com música em PCM antes da única codificação AAC segue D-13. Nenhuma decisão anterior contrariada; nenhuma fase fechada reaberta.
- Fase 10 (2026-12-23): D50 e D51 valem para as fases que recodificam o vídeo inteiro (11 exportação, 12 cor, 13 efeitos, 15 comando): `-fps_mode passthrough` para não mudar o número de quadros de um VFR sem pedido, áudio copiado só quando o contêiner aceita o codec (PCM de câmera vira AAC 48 kHz em MP4) e aviso das faixas de legenda ou dados que ficam de fora. A fase 15 encadeia a `quality` numa codificação só (`--antes` e `--depois` do script de estabilização, nitidez por último). A fase 13 (velocidade, `minterpolate` só para suavizar) e a 12 (cor e brilho ficam fora do diagnóstico da `quality`) têm a fronteira escrita na skill. O teste de termos agora exige palavra inteira para termo só de letras e números; os termos das fases 04 a 09 passaram assim. Nenhuma decisão anterior contrariada; nenhuma fase fechada reaberta.
- Fase 11 (2026-12-24): D52 e D53 valem para as fases que entregam o arquivo final (12 cor, 13 efeitos, 14 motion graphics, 15 comando): a marca BT.709 numa origem HD sem marca é da entrega (exportação), e o corte e a junção continuam sem acrescentar marca (D36); HDR e BT.2020 param na exportação e são da fase 12 (`tonemap`); reenquadrar 16:9 para 9:16 é da fase 13, e a exportação só põe faixas pretas com `--encaixar`; a fase 15 termina com o script de exportação, e o arquivo final é o último vídeo gravado em `edit/`. A prévia da exportação fica na resolução do final, exceção declarada à regra de 720 px da `video-base`, que não muda. Nenhuma decisão anterior contrariada; nenhuma fase fechada reaberta.
- Fase 12 (2026-12-24): D54 e D55 valem para as fases que mexem na cor ou filtram em RGB (13 efeitos, 14 motion graphics, 15 comando): filtro que trabalha em RGB vai entre `scale` com a matriz BT.709 fixada nos dois sentidos, senão o FFmpeg usa BT.601 e o filtro vê outra cor; origem SD ou BT.601 é convertida antes de ganhar a marca BT.709; HDR e BT.2020 vão para SDR com `zscale` e `tonemap` antes de qualquer outro filtro. A fase 15 encadeia a cor antes da exportação, e a exportação não marca de novo uma saída que a `color` já marcou. A regra da `video-base` (corte e junção sem acrescentar marca, D36) não muda. Nenhuma decisão anterior contrariada; nenhuma fase fechada reaberta.
- Fase 13 (2026-12-24): D56 e D57 valem para as fases 14 (motion graphics) e 15 (comando). Fase 14: um PNG ou um título com fundo transparente entra no `overlay` depois de converter para YUV com a matriz BT.709 (`scale=out_color_matrix=bt709:out_range=tv,format=yuva420p`), senão a cor muda; o `zoompan` precisa de `fps` igual ao da origem e da entrada já cortada na proporção de saída; animação de zoom por `scale` com `eval=frame` + `crop` não serve. Fase 15: o comando encadeia efeitos antes da cor final, da exportação e da legenda (a legenda continua a última, D46), e uma junção com transição usa o `join.py` (iguala fps, formato, SAR e timebase antes do `xfade`). A exportação continua com as faixas pretas (`--encaixar`) e passa o reenquadramento 9:16 para a `effects` (D53), agora existente. A linha da `cutting` sobre juntar vídeos não muda: junção sem transição fica nela, com transição na `effects`. Nenhuma decisão anterior contrariada; nenhuma fase fechada reaberta.
- Fase 14 (2026-12-25): D58 e D59 valem para a fase 15 (comando). O título ou a abertura entra depois do corte, dos efeitos e da cor, e antes da legenda e da exportação; a abertura soma a duração do cartão aos tempos da fala, então a legenda é gerada depois dela ou com os tempos somados. Num projeto Remotion, o comando não gera abertura sem a resposta do usuário. As falhas achadas nos scripts da `effects` (P-005) ficam para a fase 15 ou a 18, sem reabrir a 13: os scripts param com erro e não entregam nada errado. Fase 17 (documentação): o aviso de licença do README pode usar a tabela de `remotion.md`, com a data e a regra para órgão público e instituição de ensino. Fase 20: conferir o `drawtext` do FFmpeg 8 ou 9 (`y_align`, cor). A linha da `effects` que apontava para a `motion-graphics` "quando estiver no router" foi atualizada. Nenhuma decisão anterior contrariada; nenhuma fase fechada reaberta.
- Fase 15 (2026-12-25): D60 e D61. Fase 16: o comando fica fora do contexto do modelo (`disable-model-invocation`), então não entra na disputa de disparo do router nem nos evals dele. Fase 17: o README e o `CLAUDE.md` do plugin descrevem o `new-edit` (o que ele pergunta, a aprovação, onde ficam os arquivos, os pedidos de permissão do `ffmpeg` e do `python3`). Fase 18: revisar também o comando (permissões, pastas apagadas) e decidir P-005. Fase 19: além do CT-23, rodar o comando digitado no Claude Code, com as perguntas na tela e os pedidos de permissão, que a nuvem não exercita; P-006 decidida antes dela. A `cutting` (fase 06) ganhou a taxa do som no `render_edl.py`, conferida por script em `ct-04`, `ct-06` e `ct-38`, sem reabrir a fase. Nenhuma decisão anterior contrariada; nenhuma fase fechada reaberta.
- Fase 16 (2026-12-30): sem mudança de escopo nas fases 17 e 18; a 19 herda o `--read` que recusa resumo de outra `description` e a prova da D62 no 6.1.
- Fase 17 (2026-12-30): D63 e D64. Fase 18: os documentos entram no intervalo da revisão. Fase 19: emenda só no *Método* (instalar pela branch antes do merge; conferir os passos do Mac e do Windows). Fase 20: sem impacto. O `[0.1.0] - Não lançado` do CHANGELOG ganha a data quando a tag for criada. A P-008 (comandos de instalação das skills) não reabre a fase 04: nada quebra, as skills usam a alternativa e avisam. Nenhuma decisão anterior contrariada além de D-20, emendada a pedido do André.
- Fase 18 (2026-12-31): D65 e D66 mudam scripts e regras das skills das fases 04 e 06 a 15 sem reabrir nenhuma: as saídas esperadas são as mesmas, os `evals.json` não mudaram e os scripts foram rodados nos fixtures; a fase 20 roda todos os casos de novo. Fase 19: emenda só no *Método*; P-009 e P-006 decididas antes. Fase 20: usa o `check-triage.sh` na revisão final. D-17 da spec só muda se o André escolher a opção A ou B da P-009. Nenhuma outra decisão anterior contrariada.
- Ajustes D67 e D68 (2026-12-31): D-17 da spec emendada por escolha do André. Fase 15: o script saiu do comando sem mudar a conta, com o mesmo teste. Fase 19: emenda só no *Método*. Fase 20: os casos de `new-edit`, `captions` e `cutting` rodam com os textos novos. Nenhuma fase reaberta.
- Fase 05 (2026-12-31): D69. Nenhuma fase fechada reaberta: P-010 e P-011 mudam regras da `video-base` (fase 04) e da `cutting` (fase 06) só se o André aprovar, como nos ajustes D67. Fase 19: a linha do hook para comparar no CT-32 está em `notes/real-env.md`; sem emenda. Fase 20: emenda só no *Método* (vídeo original de câmera, gravação de tela em MKV com trechos parados e ruído). Nenhuma decisão anterior contrariada.
