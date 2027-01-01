# Fase 20 — triagem da revisão final

Origem: `release-review` de `origin/develop..HEAD` (L1 a L3), segunda rodada do `/code-review xhigh` sobre `065bc2c..89a91fd` (N1 a N10), `/security-review` sobre `af35a88` (V1, V2), `/code-review xhigh` (`code-review-20.md`, R1 a R19) e `security-reviewer` (`security-20-agent.md`, S1 a S8), sobre `065bc2c`. A severidade dos R é da triagem: "médio" quando o resultado sai errado sem aviso, "baixo" quando o script para ou o caso é raro.

Todo teste citado sem arquivo está em `video-production/tests/test-sources.sh <caso>`; o arquivo foi rodado contra o código de `065bc2c`, e cada achado com caso ali tem pelo menos um assert que falha nele. No código corrigido: tudo verde no FFmpeg 8.1.4 e no 7.1.6.

| Achado | Severidade | Classe | Tratamento | Teste |
|---|---|---|---|---|
| R1 atraso do áudio perdido em junção, velocidade, corte e WAV | médio | defeito | `first_pts=0` no som e `start_time=0` na imagem; imagem atrasada coberta pelo primeiro quadro | `delay` |
| R2 exportação reprova vídeo de celular em faixa cheia | médio | defeito | conversão para faixa limitada antes do formato | `range` |
| R3 HDR vira 8 bits com marca de HDR | médio | defeito | os seis scripts recusam e mandam converter antes; `new-edit` e inventário também | `hdr` |
| R4 legenda tradicional cortada em vertical | médio | defeito | linha de 28 caracteres e letra limitada pela largura útil | `captions` |
| R5 destino `youtube` perde o atraso | médio | defeito | silêncio no lugar do atraso, também para imagem atrasada | `delay` |
| R6 LUT estraga a cor de origem RGB | médio | defeito | RGB entra direto na LUT | `rgb` |
| R7 junção para com pixel não quadrado | baixo | defeito | comparação com o tamanho depois do acerto do pixel | `rgb` |
| R8 estabilização apaga a entrada de mesmo nome | médio | defeito | nome temporário próprio | `quality` |
| R9 estabilização reprova corte feito sem recodificar | baixo | defeito | conta quadros exibidos, não pacotes | `quality` |
| R10 pacote de fora na frente dos do ambiente virtual | baixo | defeito | no ambiente virtual, os de fora vão para o fim | `engine` |
| R11 exportação recusa RGB; corte converte em BT.601 | médio | defeito | conversão e marca em BT.709 | `rgb` |
| R12 música cortada quando a voz acaba antes | médio | defeito | `apad` na voz e `-t` com a duração do vídeo | `audio` |
| R13 diagnóstico diz SEM DEFEITO sem ter medido | médio | defeito | "não medido", `INCONCLUSIVO` ou erro quando nada decodifica | `quality` |
| R14 normalização reprova som mais curto já na origem | baixo | defeito | compara com o começo e o fim da origem e avisa | `audio` |
| R15 legenda SRT copiada para MP4 falha | baixo | defeito | `mov_text`; legenda em imagem fica de fora com aviso | `audio` |
| R16 "idioma ouvido" repetia o pedido | baixo | defeito | detecção à parte, com aviso | `engine` |
| R17 `--hw` ignora o codec pedido | baixo | defeito | recusa com H.265 e AV1 | `header` |
| R18 `--cor random` semitransparente | médio | defeito | recusa, e a cor sai sempre opaca | `header` |
| R19 `--conferir` conta ajustes do VTT como texto | baixo | defeito | descarta o resto da linha do tempo | `captions` |
| S1 pasta do projeto aberta como modelo | médio | segurança | script recusa; texto avisa para o `whisperx`; `ctranslate2` antigo com oferta de atualização | `engine` |
| S2 FFmpeg com a CVE-2026-8461 | médio | segurança | aviso, sem bloquear, para vídeo de terceiros | `texts` |
| S3 `Write` e `Edit` aprovados de antemão | médio | segurança | saíram do `allowed-tools` (escolha do André, D79) | `test-new-edit-frontmatter.sh` |
| S4 duração falsa gera vídeo enorme | baixo | segurança | compara com o último pacote e recusa | `header` |
| S5 `python3` sem `-I` em dois scripts do repositório | baixo | segurança | `-I` nos dois | `texts` (`check-evals.sh`); `check-e2e.sh` só por leitura |
| S6 `pip` do README na pasta do projeto | baixo | segurança | `cd ~` antes; explicado o alcance do `--nogpgcheck` | `texts` |
| S7 modelo de VAD sem SHA-256 | baixo | segurança | revisão fixa e SHA-256 conferido no arquivo baixado | `texts` |
| S8 texto da transcrição forja linha de resultado | baixo | segurança | quebras de linha tiradas e texto encurtado | `header` |
| V1 etiqueta do vídeo imita a medida do `loudnorm`, injeta filtros e grava qualquer arquivo do usuário | alto | segurança | só números finitos chegam ao filtro, e vale a última medida do log | `test-security.sh metadata` |
| V2 etiqueta do vídeo forja pausas no `silence_edl.py` (mesma família, sem gravação) | baixo | segurança | só lê as linhas do próprio filtro | `test-security.sh metadata` |
| N1 corte e exportação para o YouTube com imagem atrasada adiantam a imagem no FFmpeg 7.1 | médio | defeito (da D80) | `fps` com `start_time=0` no lugar de `setpts` e `tpad`; só acima de 40 ms de atraso | `delay` (no 7.1.6) |
| N2 normalização reprova AVI com quadros B | baixo | defeito (da D80) | pacote sem tempo: compara durações | `audio` |
| N3 exportação recusa vídeo com legenda que passa do fim | médio | defeito (da D80) | a duração vai até o fim da imagem e do som | `header` |
| N4 limiar de ruído pelo nível médio não acha pausas | médio | defeito (da D80) | limiar pelo pico das pausas, com o comando | `audio` |
| N5 `new-edit` não pedia a passada CFR antes de velocidade e estabilização | médio | defeito (da D80) | texto da origem VFR refeito | `texts` |
| N6 prévia do YouTube fora de sincronia com imagem atrasada | médio | defeito (da D80) | o mesmo ajuste vale na prévia | `delay` |
| N7 MPEG-TS lido com faixas em dobro na normalização | baixo | defeito | faixas lidas em JSON; caso com legenda em imagem conferido só pela leitura das faixas | `audio` |
| N8 inventário não mostrava HDR | médio | defeito (da D80) | `color_transfer` no comando e regra na `video-base` | `texts` |
| N9 MagicYUV conferido depois de já decodificar | médio | segurança | leitura só do codec com `-nofind_stream_info`, antes do inventário | `texts` |
| N10 etiqueta do vídeo falsifica o pico e o SSIM informados | baixo | segurança | vale a última medida do log | `test-security.sh metadata` |
| L1 textos da `effects`, `captions`, `quality`, `export` e `audio` descreviam o comportamento anterior à D80 | médio | coerência | textos acertados | `texts` (o da `effects`); os outros por leitura |
| L2 README e `CLAUDE.md` do plugin sem a mudança de permissão (D79) e sem o limite de HDR | baixo | documentação | textos acertados | por leitura; `test-docs.sh` continua verde |
| L3 contagem de palavras e taxas da tabela "Baselines" defasadas | baixo | documentação | fica para o fim da iteração `homolog`, que refaz as medidas | conferência no fechamento da fase |

## Limites que ficam

- Em MPEG-TS (`.ts`, `.mts`), o FFmpeg descarta o atraso quando só o som é lido: o WAV da transcrição e a detecção de pausas perdem o atraso. Em MP4 e MKV, não. Medido com um arquivo sintético; câmeras costumam gravar as duas faixas juntas.
- A correção da CVE-2026-8461 no ramo 6.1 do FFmpeg não foi confirmada.
- A P-016 mudou só texto de skill; o efeito com ruído real é conferido na iteração `homolog` e com os vídeos reais.

## Resultado do `release-review`

Intervalo `origin/develop..HEAD` (97 commits, 196 arquivos), confirmado pelo André. Veredito: **pronta com ressalvas** para a homologação.

- Trilhas do router (backend, frontend, mobile, DevOps): nenhuma se aplica por inteiro; o código é bash e Python embutido nas referências. Conferidos: hooks, comando, `SKILL.md` de todas as skills, scripts das correções, README, CHANGELOG, manifestos, `.gitignore`.
- Sem migração, variável de ambiente nova, dependência obrigatória nova, resto de depuração, `TODO` ou mídia no git. `fullstack-development/` sem mudança.
- Ressalvas: falta a iteração `homolog` e a tabela "Baselines" (L3); macOS, Windows e FFmpeg 6.1 não exercitados com o código final.
- Lidos só por busca ou em parte: casos de `evals/`, testes antigos, `check-evals.sh`, `make-fixtures.sh` e os scripts não mudados na fase 20, já revisados nas rodadas anteriores.
