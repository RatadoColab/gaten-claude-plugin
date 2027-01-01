# Ambiente da fumaça com vídeos reais (fase 05)

Rodada em 2026-12-31, na nuvem. Sem nomes de arquivo nem caminhos (D14).

FFmpeg: 6.1.1 (pacote do Ubuntu 24.04)
Filtros: whisper=não subtitles=sim drawtext=sim vidstabdetect=sim zscale=sim
Encoders: libx265=sim libsvtav1=sim
Ferramentas: auto-editor=não scenedetect=não espeak-ng=não faster_whisper=não whisperx=não
Vídeos: 2 (1 de celular, 1 gravação de tela)
Hook: 0,12 s com os originais, 0,11 s com cópias cortadas ao meio (limite: 5 s); a linha é a mesma nos dois casos

O hook só conta os arquivos, não os abre: a cópia truncada prova que um vídeo estragado não o atrapalha, não que as skills lidam com ele.

## Inventário × ffprobe

Inventário feito com os comandos da `video-base`; conferência com `ffprobe -show_format -show_streams`, com os tempos de todos os quadros e com um quadro decodificado.

| Medida | Celular | Gravação de tela |
|---|---|---|
| Contêiner e codec | MP4, H.264 High | MKV, H.264 Constrained Baseline |
| Resolução gravada → exibida | 1242×560 com rotação de 90° → 560×1242 (quadro decodificado: 560×1242) | 1722×856, sem rotação |
| fps declarado (`r_frame_rate`) e médio (`avg_frame_rate`) | 30 e 29,63 | 60 e 60 |
| fps medido nos quadros | 29,63 (1.328 quadros) | 28,4 (405 quadros) |
| Intervalo entre quadros | 33 ms, com 11 saltos de 67 a 167 ms | de 13 a 963 ms |
| CFR ou VFR | VFR leve; o inventário acerta | VFR forte; **seguido ao pé da letra, o inventário diz 60 fps CFR** (P-010) |
| Duração | 45,09 s (imagem 44,82 s) | 14,37 s |
| Pixel e cor | `yuvj420p`, faixa cheia, BT.601 (`bt470bg`, transferência `smpte170m`) | `yuv420p`, faixa limitada, BT.709 |
| Áudio | AAC estéreo 48 kHz; −22,2 LUFS; pico de +3,3 dBFS | AAC estéreo 48 kHz; −24,5 LUFS; pico de −9,0 dBFS |

Prova manual do inventário (critério 3 da fase): o André conferiu a análise do vídeo do celular em 2026-12-31.

## Estação × real

| Assunto | Fixture | Vídeo real | Efeito |
|---|---|---|---|
| VFR de gravador de tela | F9: MP4 que declara 45 e média 30,05; intervalos de 20 e 47 ms alternados | MKV que declara 60 nos dois campos e entrega 28,4; tela parada fica até 963 ms sem quadro novo | defeito P-010 |
| VFR de celular | nenhum | 30 fps com quadros perdidos; nos 2 primeiros segundos, só um intervalo diferente | a amostra de 2 s da `inventory.md` quase não mostra o VFR (P-010) |
| Fps de destino | F9: média 30,05 → 30 | média 29,63 → 29,97 pela regra do padrão mais próximo, embora a gravação seja de 30 | perde cerca de 1 quadro a cada 33 s; sem efeito visível (P-010) |
| Rotação | F10: 1920×1080 com 90° | 1242×560 com 90°, resolução fora dos padrões | nenhum: a troca de dimensões confere |
| Marca de rotação suspeita | padrão de teste | filmagem de cima para baixo: há desenho e papel de lado, e a marca está certa | a dica "texto de lado = marca errada" pede cuidado nesse tipo de cena; só um segundo objeto na cena tirou a dúvida |
| Ordem das faixas | vídeo na faixa 0 | no celular, o áudio é a faixa 0 | nenhum: as skills escolhem por tipo (`v:0`, `a:0`) |
| Início e duração | começam em 0, com duração por faixa | na tela, a imagem começa em 0,068 s, o áudio em −0,021 s e o MKV não informa duração por faixa | nenhum achado: pela busca nos scripts, eles usam `start_time` ou a duração do contêiner |
| Cor | sem marca | celular em BT.601 com faixa cheia | conferido com origem sintética igual: a `export` converte para BT.709 limitado (0, 128 e 255 viram 16, 126 e 235) |
| Áudio | tons e silêncio digital | voz (pelo espectro, não ouvida); na tela, zumbido grave constante perto de −25 dB | defeito P-011 |
| Pico do áudio | folgado | passa de 0 dBFS num ponto do celular (+3,3) | a `audio` mede e avisa; a `video-base` não pede pico no inventário |

## O que não dá para saber

- **O vídeo do celular não parece ser o original da câmera.** Sinais: 1242×560 não é resolução de câmera; a data interna é 21 minutos posterior à hora que o nome dado pela câmera traz; não há marca do aparelho nem de versão do Android. O André informou (2026-12-31) que gravou no smartphone e baixou do Google Fotos. Depois reenviou o arquivo: imagem e som são idênticos aos do primeiro envio (mesmo MD5 de cada faixa), e só a data interna muda, sempre 1 a 2 minutos antes do envio. Isso indica que a recodificação acontece no celular, na hora de anexar, e não no Google Fotos. É inferência forte, não prova.
- O VFR leve, a cor BT.601 em faixa cheia e a resolução de 1242×560 podem vir dessa recodificação, e não da câmera.
- Por isso, HEVC, HDR, 1080p ou 4K de câmera e os metadados originais continuam não exercitados com vídeo real. O André decidiu deixar o original para a fase 20, copiado do celular direto para o computador dele.
- A gravação de tela traz a marca do encoder da placa de vídeo e do multiplexador do gravador, sem sinal de recodificação posterior.

## Depois das correções (D70, 2026-12-31)

| Medida | Antes | Depois |
|---|---|---|
| Gravação de tela: taxa | 60 fps CFR, pelo cabeçalho | VFR, 28,37 fps medidos, destino 29,97 |
| Celular: taxa | VFR, destino 29,97 | VFR, 29,63 fps medidos, destino 30 |
| Gravação de tela: pausas | 0 | 3, com aviso de som grave (rede elétrica: 60 Hz a −22,5 dB e 120 Hz a −37 dB) |
| Celular: pausas | 13 | 13, medidas com o som inteiro |

Só medidas: nenhum vídeo real foi editado.

# Homologação na workstation (fase 20, 2026-12-31)

FFmpeg 8.1.4 compilado com whisper.cpp; `faster-whisper` 1.2.1 no ambiente do plugin; `ggml-small.bin` e VAD Silero 5.1.2 (SHA-256 conferidos).

## Transcrição real do F11 (voz do `espeak-ng`, 8,7 s, 4 frases, 3 pausas de 0,8 s)

| Medida | Filtro `whisper` | `faster-whisper` |
|---|---|---|
| Tempo de execução | 3,2 s | 2,3 s |
| Segmentos | 3 (a 2ª e a 3ª frase vieram juntas) | 4 |
| Texto | as 4 frases certas | 3 certas; "Agora vem a segunda" virou "Adoro também a segunda" |
| Tempo por palavra | não tem, como a skill diz | 23 palavras |
| Cache repetido | não testado | recusa e manda reaproveitar |

- O SRT do filtro no 8.1.4 numera as legendas 0, 1, 1; o `srt_to_json.py` lê certo.
- O fim da palavra antes da pausa vem esticado ("teste." até 2,40 s, com o silêncio começando em 1,73 s): confirma a regra de conferir o corte com `silencedetect`.
- Voz sintética: o erro de texto não mede a precisão com fala humana.

## Vídeos reais do André (fase 20, FFmpeg 8.1.4)

Os dois foram copiados do computador dele; os originais não mudaram (SHA-256 igual no fim). O do celular é o arquivo da câmera, com marca do aparelho e do Android.

| Medida | Celular | Gravação de tela |
|---|---|---|
| Resolução gravada → exibida | 1920×864 com rotação de 90° → 864×1920 | 1412×683, sem rotação (altura ímpar) |
| Quadros e fps medido | 1.329; 29,65 | 320; 9,45 |
| fps declarado (`r_frame_rate`) | 30 | 30 |
| CFR ou VFR | VFR leve (99,2% em 33 ms), destino 30 | VFR forte (15 a 1.008 ms), destino 23,976 (30 depois da D88) |
| Cor no MP4 ou MKV | BT.709, faixa limitada | BT.709, faixa limitada |
| Cor nos quadros | **BT.601, faixa cheia** (D86) | igual |
| Áudio | −22,1 LUFS, pico de +0,2 dBFS, começa 0,24 s depois da imagem | −14,5 LUFS, pico de +0,4 dBFS |
| Pausas | 13 | 2 |
| Transcrição (`faster-whisper` `small`) | 77 palavras em 5,5 s | 39 palavras em 5,3 s |

Edição completa, com os scripts das skills: normalização, corte de pausas, transcrição, legenda dinâmica (celular), título, volume e exportação. Celular: 44,8 → 33,8 s, Shorts 1080×1920. Tela: 33,9 → 33,0 s, YouTube 1412×682.

- Defeitos corrigidos: marca de cor do MP4 diferente da dos quadros (D86); a receita de normalização falhava com altura ímpar (texto em `inventory.md`).
- Volume do celular: com batidas fortes perto da fala, o `loudnorm` para em −15,9 LUFS com alvo −14; o script reprova e diz o número, como a skill documenta. Com alvo −16, saiu em −16,9. Baixar o limite de pico ou usar um limitador também não chegou a −14.
- Destino de 23,976 fps na gravação de tela: a regra usa a média medida (9,45 fps) e guarda 208 dos 320 quadros; 30 fps guardaria 249 e 60, os 320. A edição usou 30. O André mudou a regra: mínimo de 30 (D88).
- O `check_edl.py` aponta bordas dentro de palavras no corte por silêncio, porque o `faster-whisper` estica a palavra sobre a pausa; as bordas vêm do silêncio medido.
- Primeira conferência do André (2027-01-01): título da tela certo; no celular, imagem piscando perto de 0:09 e dois erros do modelo `small` na legenda; na tela, pausas não cortadas. Os defeitos do corte viraram a D87.
- Segunda versão: celular com 37,1 s (cena mostrada em silêncio mantida, legenda corrigida, −17,4 LUFS); tela com 15,7 s (limiar medido de −21 dB; 6 pausas). Aprovada pelo André em 2027-01-01 (prova manual: viu e ouviu os dois resultados e recebeu o inventário sem reparos).

## Dados adversariais (fase 20, FFmpeg 8.1.4, 2027-01-01)

| Dado | Como foi provado | Resultado |
|---|---|---|
| Nome com apóstrofo, espaço, acento e dois-pontos (F15) | `export ct-25`, iteração `homolog` | 2 de 2 |
| Legenda com caracteres especiais | `captions ct-10`, iteração `homolog` | 2 de 2 |
| Título com `& < > ' " { } \ : %` e acentos, nos motores `drawtext` e Pillow, com entrada e saída de nome especial | `titulo.py`, quadro olhado | texto certo nos dois |
| Pausas de 0,49, 0,50 e 0,51 s (F3) | `cutting ct-06`, iteração `homolog` | 2 de 2 |
| Nome repetido em `edit/` | `export ct-12`, iteração `homolog-repeat` | 2 de 2 |
| Pasta vazia | `new-edit rf-21-empty`, iteração `homolog` | 2 de 2 |
| Celular com rotação e gravação de tela VFR | vídeos reais do André (acima) | aprovados |
