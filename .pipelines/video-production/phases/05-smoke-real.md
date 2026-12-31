# Fase 05 — Fumaça com vídeos reais

Tipo: homologação

## Objetivo

Na nuvem (D10), com o FFmpeg da nuvem (6.1) e vídeos reais enviados pelo André a `/mnt/project-files/video-production/real-samples/` (fora do repositório, D14), conferir a linha do hook e o inventário da `video-base` em vídeos reais e registrar o ambiente. A comparação com FFmpeg 8.x/9.x fica para a fase 20 (D27).

## Por que agora

Fumaça real cedo (seção 6.6): rotação de celular, VFR de gravador de tela e versões do FFmpeg mostram defeitos que os fixtures sintéticos não mostram, e custam menos antes das 9 skills de domínio.

## Pré-requisito

Fases 01 a 04 concluídas. 1 a 3 vídeos reais na pasta acima, de preferência um de celular e uma gravação de tela. Sem vídeos enviados, a fase é adiada e roda no computador do André antes da fase 20, com os vídeos de lá (D26).

## Escopo

- `.pipelines/video-production/tools/check-real-hook.sh <pasta>`: roda o hook com `CLAUDE_PROJECT_DIR=<pasta>` e confere a versão e os filtros da linha contra `ffmpeg -version` e `awk '$2=="x"'`
- Pedido "analise este vídeo" seguindo a `video-base` e comparação com `ffprobe` rodado à mão
- `notes/real-env.md`: versões, filtros, contagens e a seção "Estação × real", sem nomes de arquivo nem caminhos

## Fora de escopo

- Edição de vídeo real (só leitura)
- Instalar algo sem aprovação
- Plugin instalado no Claude Code do André (fase 16, D11)

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| Pré-condições de quem implementa: FFmpeg ≥ 8.0 com libass, libfreetype, libvidstab e libzimg | `.claude/specs/video-production.md:131` | 2026-12-22 |
| A estação tem FFmpeg 6.1.1 sem `whisper` e sem `espeak-ng` | `ffmpeg -version`, `-filters`, `which espeak-ng` (estação) | 2026-12-22 |
| Execução na nuvem decidida pelo André (D10) | mensagem do André no thread do plano (2026-12-22) | 2026-12-22 |

Conferido no pré-voo (2026-12-31, nuvem):

| Fato | Comando | Resultado |
|---|---|---|
| FFmpeg da nuvem | `ffmpeg -version`, `-filters`, `-encoders` | 6.1.1, os mesmos filtros e encoders do pré-voo de 2026-12-22 |
| Vídeos na pasta, sem alteração | `sha256sum` contra os arquivos enviados | 2 vídeos, iguais aos enviados antes e depois da fase |

## Requisitos não funcionais

| Requisito | Marca |
|---|---|
| Padrões seguros | aplica — só leitura; nenhum vídeo real, nome de arquivo real ou caminho vai para o git (`real-env.md` só com versões e contagens; provado por critério) |
| Versão-alvo da linguagem | aplica — FFmpeg mínimo 6.1, recomendado 8.x/9.x, decisão por recurso (D-11) |
| Concorrência e estado global | não aplica (só leitura) |
| Validação de entrada | aplica — cópia truncada de um vídeo real (`head -c`) em `mktemp -d` |
| Idioma | aplica — corpo, exemplos e mensagens em português; `description` em inglês (D-7) |
| Compatibilidade | não aplica (só leitura; a convivência com o `fullstack-development` é provada na fase 16) |

## Método

- A comparação do hook é automatizada; só o inventário da `video-base` fica como prova manual, com o André.

## Entregáveis

- **`check-real-hook.sh`** — casos de falha: vídeo truncado: o hook termina em até 5 s e a linha sai íntegra
- **`notes/real-env.md`** — casos de falha: nome de arquivo ou caminho gravado (reprovado por critério)

## Critério de pronto

- [ ] Linha do hook sobre a pasta dos vídeos reais confere com `ffmpeg -version` e com os filtros e encoders do FFmpeg em uso
      Prova: `bash .pipelines/video-production/tools/check-real-hook.sh /mnt/project-files/video-production/real-samples` → exit 0

- [ ] Hook termina em até 5 s com uma cópia truncada de vídeo real
      Prova: `bash .pipelines/video-production/tools/check-real-hook.sh --truncated /mnt/project-files/video-production/real-samples` → exit 0

- [ ] Inventário da `video-base` de um vídeo real confere com o `ffprobe` rodado à mão
      Prova: manual — pedir "analise este vídeo" e comparar codec, resolução rotacionada, fps, VFR e duração

- [ ] Ambiente registrado com versão, filtros e quantidade de vídeos
      Prova: `grep -q '^FFmpeg: ' .pipelines/video-production/notes/real-env.md && grep -q '^Filtros: ' .pipelines/video-production/notes/real-env.md && grep -qE '^Vídeos: [1-9]' .pipelines/video-production/notes/real-env.md` → exit 0

- [ ] `real-env.md` sem caminhos nem nomes de vídeo
      Prova: `grep -qE '/mnt/|/home/|\.(mp4|mov|mkv|webm|MOV|MP4)' .pipelines/video-production/notes/real-env.md` → exit 1

- [ ] Diferenças entre os fixtures sintéticos e os vídeos reais registradas
      Prova: `grep -q '^## Estação × real' .pipelines/video-production/notes/real-env.md` → exit 0

- [ ] Nenhum arquivo de mídia rastreado ou pendente no git (restrição da spec, D14)
      Prova: `test -z "$(git ls-files -co --exclude-standard | grep -iE '\.(mp4|mov|mkv|webm|m4v|avi|mts|mxf|wav|mp3|m4a)$')"` → exit 0

- [ ] `fullstack-development/` sem alteração desde o ponto em que a branch saiu da `develop` (CA-13, D15)
      Prova: `git diff --quiet "$(git merge-base origin/develop HEAD)" -- fullstack-development/` → exit 0

## Não exercitado

Itens com prova manual (texto repetido do critério) e o que esta fase não prova:

- Inventário da `video-base` de um vídeo real confere com o `ffprobe` rodado à mão (prova manual)
- Edição real: esta fase só lê
- FFmpeg 8.x/9.x e o computador de quem usa o plugin (sistema, macOS e Git Bash): fases 16, 19 e 20

## Revisão

`none` — só uma ferramenta de prova do pipeline, sem código do plugin; a ferramenta entra na revisão R3.

## Modo

`assistido` — depende dos vídeos e das autorizações do André.

## Decisões

D10, D14, D26 e D69 do `PLAN.md`.

## Emendas

Nenhuma.
