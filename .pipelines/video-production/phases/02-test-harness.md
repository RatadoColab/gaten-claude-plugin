# Fase 02 — Base de provas: fixtures, check-evals e FFmpeg falso

## Objetivo

Entregar tudo o que as fases de skill usam para provar resultado sem ver nem ouvir: `make-fixtures.sh` (F1–F15, RF-26), `check-evals.sh` (RF-30) com os tipos de RF-25, um gerador de FFmpeg falso para simular versão e filtros ausentes, e as ferramentas do pipeline `check-e2e.sh` e `check-skill-evidence.sh` (D4).

## Por que agora

Os CTs de ponta a ponta (fases 04 a 15) dependem dos fixtures e do `check-evals.sh`. Errar aqui faz testes passarem em falso em todas as fases seguintes.

## Pré-requisito

Fase 01 concluída.

## Escopo

- `video-production/scripts/make-fixtures.sh`: gera F1–F15 em `video-production/evals/fixtures/`, idempotente, a partir de `lavfi` e `espeak-ng` quando existir
- `video-production/scripts/check-evals.sh <evals.json> <id> <pasta-saída> [--origem <arquivo>]` com os 17 tipos de RF-25 e mais `file_exists` e `file_contains` (tipos extras permitidos: RF-25 diz "tipos mínimos")
- `video-production/tests/fakes/make-fake-ffmpeg.sh <dir> <versão> <filtros-ausentes> <encoders-ausentes>`: cria `ffmpeg` e `ffprobe` falsos que repassam ao real, exceto `-version`, `-filters` e `-encoders`
- `.pipelines/video-production/tools/check-e2e.sh <skill> <id> | --all [--iteration <nome>]` e `tools/check-skill-evidence.sh <skill>`, com `tools/test-tools.sh`
- Testes: `tests/test-fixtures.sh`, `tests/test-check-evals.sh`, `tests/test-fake-ffmpeg.sh`

## Fora de escopo

- Instalar `espeak-ng` sem aprovação (ação fora da tabela: pedir ao André no pré-voo)
- Qualquer skill

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| Fixtures exigidos: F1–F15 com as propriedades de RF-26 | `.claude/specs/video-production.md:213-226` | 2026-12-22 |
| Interface e códigos de saída do `check-evals.sh`: 0 tudo passou, 1 alguma falha, 2 uso inválido ou dependência ausente; linha `PASS|FAIL <tipo> <detalhe>` | `.claude/specs/video-production.md:230` | 2026-12-22 |
| Tipos mínimos de `checks` | `.claude/specs/video-production.md:212` | 2026-12-22 |
| Caso de ponta a ponta passa com `check-evals.sh` 0 em 2 de 3 execuções | `.claude/specs/video-production.md:273` | 2026-12-22 |
| Regras da legenda tradicional usadas por `srt_rules`: 42 caracteres, 2 linhas, 17 CPS, 0,83–7 s, 2 quadros; CPS conta espaços e pontuação, sem a quebra | `.claude/specs/video-production.md:178` | 2026-12-22 |
| `espeak-ng` ausente na estação; Python 3 com Pillow presente | `which espeak-ng`; `python3 -c 'import importlib.util'` (estação) | 2026-12-22 |
| FFmpeg da estação 6.1.1 com `ebur128`, `silencedetect`, `lut3d`, `libx264` | `ffmpeg -version`, `-filters`, `-encoders` (estação) | 2026-12-22 |

Conferir no pré-voo da fase (premissas "não conferido" da spec, `.claude/specs/video-production.md:111-126`), anexando o resultado à tabela acima:

- `espeak-ng` gera fala pt-BR inteligível para o Whisper (P15) — conferir só se o André autorizar a instalação; senão, F11 fica "pulado: sem espeak-ng"

## Requisitos não funcionais

| Requisito | Marca |
|---|---|
| Padrões seguros | aplica — nada é escrito fora de `evals/fixtures/` e de diretórios temporários; FFmpeg falso só no `PATH` dos testes |
| Versão-alvo da linguagem | aplica — FFmpeg mínimo 6.1, recomendado 8.x/9.x, decisão por recurso (D-11); scripts em bash compatível com 3.2 |
| Concorrência e estado global | aplica — `make-fixtures.sh` grava em arquivo temporário e renomeia (escrita atômica); duas execuções seguidas não corrompem fixtures |
| Validação de entrada | aplica — `check-evals.sh` sem argumentos, `id` inexistente, pasta vazia, `--origem` ausente, tipo de check desconhecido (sai 2) |
| Idioma | aplica — corpo, exemplos e mensagens em português; `description` em inglês (D-7) |
| Compatibilidade | aplica — nada em `fullstack-development/` muda (CA-13); invariantes da spec sem exceção |

## Método

- Cada tipo de check tem um teste de aprovação e um de reprovação com arquivo gerado na hora (valor esperado literal da spec, não recalculado com as constantes do script).
- `srt_rules` testado nos limites: 42 e 43 caracteres; 34 caracteres em 2,0 s (17,0 CPS) e em 1,9 s (17,9 CPS); 0,83 s e 7 s.
- `check-e2e.sh` testado com execuções simuladas: 3 aprovadas, 2 aprovadas, 1 aprovada, pasta ausente.

## Entregáveis

- **`make-fixtures.sh`** — casos de falha: FFmpeg ausente sai 2; sem `espeak-ng` marca F11 "pulado" e sai 0; escrita interrompida não deixa fixture truncado
- **`check-evals.sh`** — casos de falha: check falso → `FAIL` e sai 1; uso inválido sai 2 (CT-30)
- **FFmpeg falso** — casos de falha: filtro listado como ausente some de `-filters`; versão reportada é a pedida
- **`check-e2e.sh` e `check-skill-evidence.sh`** — casos de falha: menos de 2 em 3 sai 1; iteração ausente sai 2; `evals.json` com 1 ou 6 casos reprova

## Critério de pronto

- [ ] Fixtures F1–F15 gerados com as propriedades de RF-26 (F11 pulado sem `espeak-ng`)
      Prova: `bash video-production/tests/test-fixtures.sh` → exit 0, limite: 600 s

- [ ] Sem `espeak-ng` no `PATH`, F11 fica marcado "pulado: sem espeak-ng" e o script sai 0
      Prova: `bash video-production/tests/test-fixtures.sh no-espeak` → exit 0, limite: 300 s

- [ ] `check-evals.sh` sai 2 sem argumentos, 1 com check falso e 0 com caso válido, em todos os tipos (CT-30)
      Prova: `bash video-production/tests/test-check-evals.sh` → exit 0, limite: 600 s

- [ ] `srt_rules` aprova 42 caracteres e 17,0 CPS e reprova 43 caracteres numa linha e 17,9 CPS
      Prova: `bash video-production/tests/test-check-evals.sh srt_rules` → exit 0

- [ ] FFmpeg falso esconde filtros e encoders pedidos e reporta a versão pedida
      Prova: `bash video-production/tests/test-fake-ffmpeg.sh` → exit 0

- [ ] Ferramentas do pipeline aplicam a regra de 2 em 3 e reprovam evidência incompleta
      Prova: `bash .pipelines/video-production/tools/test-tools.sh` → exit 0

- [ ] Suíte estática e de hooks verde
      Prova: `bash video-production/tests/run.sh` → exit 0, limite: 600 s

- [ ] Nenhum arquivo de teste perdeu assertivas nem ganhou skips
      Prova: `bash fullstack-development/scripts/check-assertions.sh .pipelines/video-production` → exit 0

- [ ] `fullstack-development/` sem alteração em relação à `develop` (CA-13)
      Prova: `git diff --quiet origin/develop -- fullstack-development/` → exit 0

## Revisão

`high` — é o oráculo de todas as fases de skill; um check frouxo aprova trabalho errado. Revisado no ponto R1.

## Decisões

D4, D5 (FFmpeg falso para CT-39 a CT-42) e D6 do `PLAN.md`.

## Emendas

Nenhuma.
