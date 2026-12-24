# Tamanho-alvo em duas passadas

## A conta

> bitrate de vídeo (kbps) = tamanho (bytes) × 8 ÷ duração (s) ÷ 1000 × 0,97 − áudio (kbps)

- **× 8** converte bytes em bits; **÷ duração** dá bits por segundo; **÷ 1000**, kbps.
- **× 0,97**: 3% de margem para o contêiner (índice, cabeçalhos) e para a variação do encoder.
- **− áudio**: o áudio tem bitrate fixo (AAC 128 kbps; 64 kbps quando sobram menos de 300 kbps no total).
- **1 MB = 1.000.000 bytes**: o arquivo fica abaixo do limite contado em MB e também em MiB (1.048.576 bytes). "10 MB" vira 10.000.000 bytes.

Exemplo com números redondos (não é medida do vídeo do usuário): 10 MB e 60 s → 10.000.000 × 8 ÷ 60 ÷ 1000 × 0,97 = 1.293 kbps no total; menos 128 de áudio = 1.165 kbps de vídeo.

## Duas passadas

1. Primeira passada: `libx264 -b:v <bitrate> -pass 1 -an -f null -`. Mede onde a imagem precisa de mais bits e grava o arquivo de estatísticas (o script põe em `.video-production-tmp/export/`, com nome simples).
2. Segunda passada: `-b:v <bitrate> -pass 2`, com o áudio, gravando o MP4. O bitrate médio fica perto do pedido, distribuído onde faz falta.

Uma passada só com `-b:v` erra mais o tamanho; CRF não controla tamanho. Encoder de hardware também não serve aqui: o script recusa o tamanho-alvo com `--hw`, `--codec h265` ou `--codec av1`.

Depois da segunda passada, o script mede o arquivo. Passou do alvo: refaz a segunda passada com 5% a menos, até duas vezes. Ainda acima: reprova com `PROBLEMA`.

## Resolução que o bitrate sustenta

Bitrate baixo em resolução alta deixa a imagem em blocos. O script calcula bits por pixel por quadro (bitrate ÷ (largura × altura × fps)) e, se ficar abaixo de 0,04, desce para a próxima altura padrão abaixo da resolução do preset (2160, 1440, 1080, 720, 540, 480, 360) até chegar a 0,04 ou a 360 p. Nunca sobe acima da resolução do preset (o WhatsApp fica em 1280 px no lado maior mesmo com um alvo grande), e uma origem com altura fora do padrão (1279×719) fica na própria resolução quando o bitrate basta. A medida do SSIM usa a origem com o mesmo corte, faixas e escala do final. Com `--manter-resolucao`, não desce. A resposta diz a resolução final e por quê.

Referência das plataformas (YouTube, SDR, 30 fps): 1080p 8 Mbps, 720p 5 Mbps. Um alvo que dá 1 Mbps fica bem abaixo disso: dizer que a qualidade cai e mostrar as opções (trecho menor, menos resolução, tamanho maior).

## Quando é inviável

Bitrate de vídeo abaixo de 80 kbps (por exemplo, 50 KB para 60 s): o script recusa com código 3 e nenhum arquivo é gravado. Dizer ao usuário que não cabe com qualidade legível, com a conta, e oferecer:

- um tamanho maior (com o mínimo que funcionaria);
- um trecho menor (a conta para a duração que caberia);
- só o áudio, ou uma imagem parada com o áudio, quando o que importa é a fala.

Não entregar um arquivo ilegível para cumprir o número.

## Limites

- A duração não muda: o tamanho-alvo só mexe no bitrate e, se preciso, na resolução.
- O tamanho final fica um pouco abaixo do alvo (a margem de 3%): isso é esperado.
- Vídeo com muito movimento (esporte, confete, chuva) sofre mais no mesmo bitrate do que fala parada.
