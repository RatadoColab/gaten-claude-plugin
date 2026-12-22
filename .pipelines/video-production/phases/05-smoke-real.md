# Fase 05 — Fumaça no ambiente real

Tipo: homologação

## Objetivo

Instalar o plugin da branch no ambiente real (máquina de quem vai usar, com Claude Code e vídeos reais fora do git), conferir a linha do hook e o inventário da `video-base` num vídeo real e registrar as diferenças entre a estação e o ambiente real.

## Por que agora

Fumaça real cedo (seção 6.6): defeitos que só aparecem com FFmpeg, sistema e vídeos reais (permissões, rotação de celular, VFR de gravador de tela, versão do FFmpeg) custam menos antes das 9 skills de domínio.

## Pré-requisito

Fases 01 a 04 concluídas. Ambiente real definido pelo André (ponto a validar 2 do `PLAN.md`), acessível na sessão.

## Escopo

- Instalação do marketplace local a partir da branch
- Sessão nova numa pasta com 1 a 3 vídeos reais (fora do git)
- Pedido "analise este vídeo" e comparação com `ffprobe` rodado à mão
- `notes/real-env.md`: sistema, versão e filtros do FFmpeg, ferramentas opcionais e a seção "Estação × real"

## Fora de escopo

- Edição de vídeo real (só leitura)
- Instalar algo no ambiente real sem aprovação

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| Pré-condições de quem implementa: FFmpeg ≥ 8.0 com libass, libfreetype, libvidstab e libzimg | `.claude/specs/video-production.md:131` | 2026-12-22 |
| A estação (container na nuvem) tem FFmpeg 6.1.1 sem `whisper` e sem `espeak-ng` | `ffmpeg -version`, `-filters`, `which espeak-ng` (estação) | 2026-12-22 |

## Requisitos não funcionais

| Requisito | Marca |
|---|---|
| Padrões seguros | aplica — só leitura no ambiente real; nenhum caminho pessoal, nome de arquivo real ou dado de vídeo real vai para o git (`real-env.md` registra só versões e contagens) |
| Versão-alvo da linguagem | aplica — FFmpeg mínimo 6.1, recomendado 8.x/9.x, decisão por recurso (D-11); scripts em bash compatível com 3.2 |
| Concorrência e estado global | não aplica (só leitura) |
| Validação de entrada | aplica — ao menos um vídeo de celular (rotação) e uma gravação de tela (VFR), se houver |
| Idioma | aplica — corpo, exemplos e mensagens em português; `description` em inglês (D-7) |
| Compatibilidade | aplica — o `fullstack-development` instalado no mesmo ambiente continua funcionando |

## Método

- Roteiro manual com o André, no modo assistido; as provas executáveis leem o estado gravado em `notes/real-env.md`.

## Entregáveis

- **`notes/real-env.md`** — casos de falha: ambiente sem FFmpeg (registrar e seguir RF-17); vídeo ilegível (registrar)

## Critério de pronto

- [ ] Plugin instalado da branch no ambiente real e router listado nas skills da sessão
      Prova: manual — instalar o marketplace local, abrir sessão nova e conferir a lista de skills

- [ ] Inventário da `video-base` de um vídeo real confere com o `ffprobe` rodado à mão
      Prova: manual — pedir "analise este vídeo" e comparar codec, resolução rotacionada, fps, VFR e duração

- [ ] Ambiente real registrado com versão e filtros do FFmpeg
      Prova: `grep -q '^FFmpeg: ' .pipelines/video-production/notes/real-env.md` → exit 0

- [ ] Diferenças entre estação e ambiente real registradas
      Prova: `grep -q '^## Estação × real' .pipelines/video-production/notes/real-env.md` → exit 0

- [ ] `fullstack-development/` sem alteração em relação à `develop` (CA-13)
      Prova: `git diff --quiet origin/develop -- fullstack-development/` → exit 0

## Não exercitado

Itens com prova manual (texto repetido do critério) e o que esta fase não prova:

- Plugin instalado da branch no ambiente real e router listado nas skills da sessão (prova manual)
- Inventário da `video-base` de um vídeo real confere com o `ffprobe` rodado à mão (prova manual)
- Edição real: esta fase só lê
- Outros sistemas além do ambiente real usado (macOS, Git Bash ficam para a fase 19)

## Revisão

`none` — fase sem código.

## Modo

`assistido` — usa o ambiente real e depende do André.

## Decisões

Nenhuma própria da fase.

## Emendas

Nenhuma.
