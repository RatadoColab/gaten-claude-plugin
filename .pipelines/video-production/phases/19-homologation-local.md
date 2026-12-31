# Fase 19 — Homologação no computador do André

Tipo: homologação

## Objetivo

No computador do André (D11, D21, D27): disparo do router de novo com a versão final, CT-23 com o comando de verdade, CT-32 no sistema dele, metade "pasta somente leitura" do CT-25 (D22), convivência com o `fullstack-development` e o procedimento de instalação do README seguido na ordem, numa configuração do Claude Code sem o plugin.

## Por que agora

O que só o computador de quem usa prova: Claude Code autenticado, sistema real (macOS ou Git Bash), usuário sem privilégio de root.

## Pré-requisito

Fases 01 a 18 concluídas. Sessão no computador do André conforme a seção "Execução no computador do André" do RUNBOOK; plugin da fase 16 desinstalado (ou `CLAUDE_CONFIG_DIR` limpo, se o login funcionar nele) antes do passo do README.

## Escopo

- Procedimento do README seguido na ordem, com desvios corrigidos no documento
- `check-router-eval.sh` com a versão final, gravando `notes/router-eval-19.json`
- CT-23, CT-32 e CT-25 somente leitura
- Dados adversariais locais: caminho do Windows com `C\:/` no Git Bash, extensões `.MOV` de celular

## Fora de escopo

- Merge, tag e release
- Escrita em ambiente externo

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| Prova manual só na homologação e listada em "Não exercitado" | `fullstack-development/pipelines/ptp.md:261` | 2026-12-22 |
| Dados adversariais da homologação | `fullstack-development/pipelines/ptp-checklists.md:30-38` | 2026-12-22 |
| CT-23, CT-25 e CT-32 | `.claude/specs/video-production.md:393`, `:395`, `:402` | 2026-12-22 |
| `claude -p` não autentica na nuvem | `claude -p` com `--max-turns 1` (estação) | 2026-12-22 |

## Requisitos não funcionais

| Requisito | Marca |
|---|---|
| Padrões seguros | aplica — nada do computador do André vai para o git além de resumos sem caminhos |
| Versão-alvo da linguagem | aplica — FFmpeg mínimo 6.1, recomendado 8.x/9.x, decisão por recurso (D-11) |
| Concorrência e estado global | não aplica |
| Validação de entrada | aplica — dados adversariais da seção Escopo |
| Idioma | aplica — corpo, exemplos e mensagens em português; `description` em inglês (D-7) |
| Compatibilidade | aplica — nada em `fullstack-development/` muda (CA-13); invariantes da spec sem exceção (D13) |

## Método

- Roteiro com o André; o que roda por script lê o estado gravado.

## Entregáveis

- **Procedimento do README** — casos de falha: passo faltando ou fora de ordem (corrigido no README nesta fase, com `D<n>`)
- **Resumo do disparo** — casos de falha: queda abaixo de 80% com a versão final

## Critério de pronto

- [x] Disparo com a versão final: 80% ou mais dos positivos e nenhum negativo
      Prova: `bash .pipelines/video-production/tools/check-router-eval.sh --read .pipelines/video-production/notes/router-eval-19.json` → exit 0

- [x] Convivência com o `fullstack-development` na versão final (CT-35)
      Prova: `bash .pipelines/video-production/tools/smoke-coexist.sh` → exit 0, limite: 600 s

- [ ] Pedido inviável "caber em 50 KB" com F6 no `new-edit`: para após 3 correções e lista os problemas (CT-23)
      Prova: manual — rodar `/video-production:new-edit` com o pedido e contar as tentativas de correção

- [ ] Hook em macOS (`/bin/bash` 3.2) ou Git Bash produz a mesma linha que no Linux (CT-32)
      Prova: manual — rodar o hook no sistema do André e comparar com a linha da nuvem para os mesmos vídeos

- [x] Exportação de F15 numa pasta somente leitura, como usuário comum, grava em `./edit/` do projeto com aviso (metade local do CT-25)
      Prova: manual — `chmod a-w` na pasta do fixture e pedir "exporte para o YouTube"

- [x] Procedimento de instalação do README seguido na ordem escrita, sem passo faltando
      Prova: manual — seguir o README do plugin numa configuração do Claude Code sem o plugin e anotar desvios

- [x] Nenhum arquivo de mídia rastreado ou pendente no git (restrição da spec, D14)
      Prova: `test -z "$(git ls-files -co --exclude-standard | grep -iE '\.(mp4|mov|mkv|webm|m4v|avi|mts|mxf|wav|mp3|m4a)$')"` → exit 0

- [x] `fullstack-development/` sem alteração desde o ponto em que a branch saiu da `develop` (CA-13, D15)
      Prova: `git diff --quiet "$(git merge-base origin/develop HEAD)" -- fullstack-development/` → exit 0

## Não exercitado

Itens com prova manual (texto repetido do critério) e o que esta fase não prova:

- Pedido inviável "caber em 50 KB" com F6 no `new-edit`: para após 3 correções (prova manual, CT-23)
- Hook em macOS (`/bin/bash` 3.2) ou Git Bash produz a mesma linha que no Linux (prova manual, CT-32)
- Exportação de F15 numa pasta somente leitura, como usuário comum (prova manual)
- Procedimento de instalação do README seguido na ordem escrita (prova manual)
- Sistemas que o André não tiver (registrar qual ficou de fora); `winget` real só se ele usar Windows
- Encoders de hardware (`h264_nvenc`, `h264_qsv`, `h264_videotoolbox`, `h264_vaapi`): só o que a máquina dele tiver

Resultado no fechamento (2026-12-31):

- CT-23 não exercitado e CT-32 não exercitado (D76); Windows e macOS não usados.
- CT-25 e README conferidos à mão; no README, não exercitados os comandos de AlmaLinux numa máquina limpa e o `update`/`install` pelo marketplace já cadastrado.
- Não observado: aviso de som grave (a gravação tinha chiado, sem zumbido identificado) e encoders de hardware.

## Revisão

`none` — sem código novo; correções de documento entram na revisão final da fase 20 (R10).

## Modo

`assistido` — computador do André, provas manuais.

## Decisões

D11, D21 e D22 do `PLAN.md`.

## Emendas

- 2026-12-31 — origem D75 — *Escopo*: a fase corrige a transcrição com PyAV 19, a pedido do André.
- 2026-12-31 — origem D74 — *Escopo*: a fase corrige o `join.py` (junção com transição no FFmpeg 7.1), a pedido do André.
- 2026-12-31 — origem D70 e D71 (ajustes depois da fase 05) — *Método*: gerar os fixtures de novo antes de começar (`make-fixtures.sh` agora faz F16 e F17) e rodar `test-screen-recording.sh`, que exercita o comando de medida do inventário no `awk` e no `sort` do sistema do André; pedir "analise este vídeo" e "tire os silêncios" numa gravação de tela dele, com o plugin carregado, e conferir que o Claude mede a taxa e avisa do som grave.
- 2026-12-22 — origem D29 da fase 01 — *Método*: no Git Bash (CT-32), conferir também que o hook de leitura aprova uma skill com a raiz do plugin em forma `C:\...` (a conversão para `/c/...` só foi testada em Linux, com pastas que não existem).
- 2026-12-30 — origem D63 da fase 17 — *Método*: antes do merge, o passo 4 do README é seguido com a branch no endereço (`--marketplace RatadoColab/gaten-claude-plugin#feature/video-production`), porque a `main` ainda não tem o plugin; o resto do README é seguido como está escrito. Conferir o que a nuvem não exercita, no sistema que houver: macOS, o `ffmpeg-full` e o `PATH` (P-008); Windows, o Git, os atalhos da Microsoft Store e a cópia `python3.exe` (D64).
- 2026-12-22 — origem D34 da fase 03 — *Método*: no CT-32 em Git Bash, conferir também que um `ffmpeg.exe` travado (por exemplo um atalho que não retorna) é parado pelo hook dentro de 5 s e não fica rodando depois.
- 2026-12-31 — origem D65 e D66 da fase 18 — *Método*: conferir também, com o comando digitado, que os scripts rodam com `python3 -I` achando o Pillow e o `faster-whisper` instalados; no macOS (bash 3.2), que a linha do hook sai mesmo com um FFmpeg travado.
- 2026-12-31 — origem D67 — *Método*: no comando digitado, o primeiro `ffprobe` já pede permissão (antes não pedia); pedir também, sem o comando, "tire os silêncios e coloque legenda" e conferir que o Claude lê `retime.md` e que a legenda acompanha o vídeo cortado (P-006).
