---
name: video-production-router
description: Índice das skills do plugin video-production para editar arquivos de vídeo com FFmpeg. Consultar ANTES de qualquer pedido de edição de um vídeo existente — cortar, tirar silêncios, juntar, legendar, transcrever, melhorar imagem ou som, normalizar áudio, corrigir cor, aplicar efeitos ou títulos, deixar vertical, exportar para um destino, reduzir tamanho, converter formato. Não usar para escrever código de aplicação que manipule vídeo (player, upload, componente web).
---

# Índice de skills — video-production

Raiz: `${CLAUDE_PLUGIN_ROOT}/skills/` — todos os caminhos da tabela são relativos a ela. Ler com `Read`. Nas skills lidas, a variável `CLAUDE_PLUGIN_ROOT` no começo de um caminho é a pasta que contém essa raiz.

## Como carregar

1. Ler primeiro a skill base `base/video-base/SKILL.md`, sempre, antes de qualquer outra.
2. Depois, ler só as linhas da tabela que casarem com a tarefa pedida.
3. Ler `references/` apenas quando a `SKILL.md` apontar.
4. Seguir o fluxo da `video-base`: inventário, plano em português simples, aprovação do usuário, prévia, autoverificação e arquivo final.

## Detecção de ambiente

- A linha "video-production:" do contexto da sessão, se houver, é um ponto de partida (quantidade de vídeos, versão do FFmpeg, filtros, encoders, ferramentas e pacotes Python), escrito no início da sessão.
- A `video-base` confere o FFmpeg no primeiro pedido nos casos que ela lista (linha ausente, FFmpeg não encontrado ou sem resposta, versão sem suporte, item com `?` ou fora da linha, usuário que diz ter instalado).
- Sem FFmpeg depois dessa conferência, nenhuma edição: mostrar como instalar no sistema detectado, sem instalar.

## Precedência e exclusões

- A `video-base` vale para todo pedido; as skills de domínio só acrescentam o que é próprio da tarefa.
- Pedido de código de aplicação (player, upload, componente que exibe vídeo) não é edição de vídeo: este índice não se aplica.
- Nada é instalado nem baixado sem aprovação do usuário.
- Projeto Remotion (`remotion=sim` na linha do contexto, ou dependência `remotion` ou `@remotion/...` no `package.json` da pasta do projeto): a composição e a renderização de gráficos animados ficam com as skills oficiais do Remotion (`remotion-dev/skills`), com o aviso de licença da skill `motion-graphics`; as skills deste plugin continuam valendo para o pós-processamento com FFmpeg (cortar, juntar, som, cor, legenda, exportar). Pedido que não cria gráfico animado segue a tabela normalmente.

## Tabela de skills

| Skill | Quando carregar | Caminho |
|---|---|---|
| video-base | todo pedido de edição de vídeo (sempre, antes das demais) | base/video-base/SKILL.md |
| cutting | cortar trechos, juntar vídeos, tirar silêncios ou pausas, jump cut, cortar palavras pela transcrição (EDL), separar cenas, J-cut e L-cut | domains/cutting/SKILL.md |
| transcription | transcrever a fala, gerar ou reaproveitar a transcrição com tempo por palavra (antes de cortar por palavra ou legendar), escolher motor e modelo do Whisper, usar um SRT que o usuário já tem, seguir ordens de edição faladas na gravação ("Comando editor ... fim do comando") | domains/transcription/SKILL.md |
| captions | gerar legenda (SRT, VTT, ASS), legenda queimada ou como faixa, legenda animada estilo Reels ou TikTok, escapar texto com caracteres especiais, conferir limites de leitura | domains/captions/SKILL.md |
| audio | normalizar o volume (loudness) para um destino, tirar ruído ou chiado da fala, ronco, compressor, colocar música de fundo com ducking, fades de áudio, medir LUFS e pico | domains/audio/SKILL.md |
| quality | melhorar a qualidade da imagem, tirar ruído ou granulado do vídeo, nitidez, desentrelaçar, estabilizar vídeo tremido, aumentar a resolução (upscale), mudar o fps ou suavizar o movimento, diagnosticar defeitos da imagem | domains/quality/SKILL.md |
| export | exportar ou converter o vídeo final para um destino (YouTube, Shorts, Reels, TikTok, WhatsApp, apresentação), MP4, WebM ou GIF, reduzir para caber num tamanho (MB), escolher codec (H.264, HEVC, AV1) ou encoder de hardware, arquivo mestre, proxies para editar, miniatura | domains/export/SKILL.md |
| color | corrigir ou ajustar a cor, brilho, contraste, saturação ou balanço de branco, aplicar uma LUT (.cube), tom de pele, igualar a cor de vários clipes, converter BT.601 ou HDR para SDR (BT.709) | domains/color/SKILL.md |
| effects | juntar vídeos com transição (fade, dissolve, wipe), picture-in-picture, logo ou vídeo por cima, fundo verde (chroma key), zoom e Ken Burns, acelerar ou câmera lenta, deixar vertical (9:16) para Reels, Shorts ou TikTok, esconder dados pessoais (placa, documento, rosto, tela), vinheta e granulação | domains/effects/SKILL.md |
| motion-graphics | criar abertura (intro) ou vinheta animada, colocar título, nome ou texto animado no vídeo, cartão de texto, texto que entra junto com a palavra falada, Remotion, diagrama animado | domains/motion-graphics/SKILL.md |
