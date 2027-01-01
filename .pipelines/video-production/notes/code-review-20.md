# Fase 20 — `/code-review xhigh` da branch (065bc2c, 2026-12-31)

19 achados, relatados como importantes; a triagem fica em `release-review-20.md`.

| Id | Achado | Onde (`skills/domains/`) |
|---|---|---|
| R1 | áudio que começa depois da imagem sai fora de sincronia em `join.py`, `speed.py`, `render_edl.py` e no WAV da transcrição, com OK | `transitions.md:266`, `speed.md:161`, `many-cuts.md:52`, `engines.md:22` |
| R2 | origem `yuvj420p` (celular) é sempre reprovada na exportação em MP4 | `presets.md:348` |
| R3 | HDR vira 8 bits com marca de HDR, sem aviso, em 6 scripts | `many-cuts.md:56`, `reframe.md:162`, `transitions.md:263`, `speed.md`, `privacy.md`, `stabilization.md` |
| R4 | legenda tradicional queimada sai cortada dos lados em vídeo vertical | `traditional.md:191` |
| R5 | destino `youtube` perde o atraso do áudio (`-use_editlist 0`), com OK | `presets.md:375` |
| R6 | LUT em origem RGB (`gbr`) estraga a cor, com OK | `lut.md:236` |
| R7 | junção falha com pixel não quadrado e tamanho gravado igual ao destino | `transitions.md:242` |
| R8 | estabilização apaga a entrada quando ela é o próprio temporário | `stabilization.md:150` |
| R9 | estabilização reprova origem cortada com `-c copy` (conta pacotes não exibidos) | `stabilization.md:94` |
| R10 | `transcribe_fw.py` põe `PYTHONPATH` e `pip --user` antes do venv | `engines.md:95` |
| R11 | exportação recusa RGB (`gbr`); `render_edl.py` converte em BT.601 sem marca | `presets.md:235`, `many-cuts.md:56` |
| R12 | música corta o fim do vídeo quando a voz é mais curta | `ducking.md:40` |
| R13 | diagnóstico diz SEM DEFEITO quando a medida falhou | `diagnosis.md:104` |
| R14 | normalização reprova quando a origem já tem faixas de duração diferente | `loudness.md:116` |
| R15 | normalização e redução de ruído falham em MKV com legenda SRT ou ASS | `loudness.md:92`, `denoise.md:22` |
| R16 | "idioma ouvido" repete sempre o idioma pedido | `engines.md:127` |
| R17 | `--hw` com `--codec h265` ou `av1` entrega H.264 | `presets.md:323` |
| R18 | `hide.py --cor random` ou `bikeshed` pode sair semitransparente, com OK | `privacy.md:143` |
| R19 | conferência de VTT conta os ajustes de posição como texto | `traditional.md:93` |
