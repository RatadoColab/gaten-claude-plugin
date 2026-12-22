# Glossário para o usuário

Explicações curtas para usar na conversa, sem jargão. Usar o termo técnico só junto da explicação.

| Termo | Explicação simples |
|---|---|
| Codec | A forma de comprimir o vídeo ou o som (H.264, H.265, AAC). |
| Container | O "pacote" do arquivo (MP4, MOV, MKV), que guarda vídeo, som e legendas juntos. |
| Resolução | Largura × altura em pixels (1920×1080 é Full HD). |
| fps | Quadros por segundo: quantas imagens por segundo o vídeo tem. |
| CFR | Taxa de quadros fixa: todo quadro dura o mesmo tempo. |
| VFR | Taxa de quadros variável: comum em celular e gravação de tela; atrapalha juntar e cortar com precisão. |
| Rotação (displaymatrix) | Marca que diz ao player para girar o vídeo; o arquivo está gravado deitado. |
| Bitrate | Quantos dados por segundo o arquivo usa; mais bitrate, arquivo maior. |
| Keyframe | Quadro completo, a partir do qual o player monta os seguintes; um corte sem recodificar só cai nele. |
| Recodificar | Gerar o vídeo de novo; permite cortar no quadro exato e aplicar efeitos, mas leva mais tempo. |
| `-c copy` | Copiar sem recodificar: rápido e sem perda, mas o corte fica no keyframe mais próximo. |
| `yuv420p` | Formato de cor que toca em qualquer aparelho. |
| `+faststart` | Arrumação do MP4 para começar a tocar antes de baixar tudo. |
| BT.709 | Padrão de cor de vídeo em alta definição; marcado no arquivo para a cor não mudar de um player para outro. |
| LUFS | Medida de volume percebido; plataformas pedem um alvo (por exemplo −14 LUFS). |
| Pico verdadeiro (dBTP) | O ponto mais alto do som; acima de −1 dBTP pode distorcer. |
| Filtergraph | A "receita" de filtros que o FFmpeg aplica em sequência. |
| Legenda queimada | Texto desenhado na imagem; aparece em qualquer lugar e não dá para desligar. |
| Legenda embutida | Faixa de texto dentro do arquivo; o espectador liga e desliga, mas redes sociais ignoram. |
| Prévia | O resultado em 720 px no lado menor, para conferir antes do render final. |
