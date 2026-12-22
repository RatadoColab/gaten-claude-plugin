# Fase 06 — Skill cutting (molde do lote)

## Objetivo

Criar a skill de cortes e montagem (RF-7), com os valores fixos de remoção de silêncio (D-14) e a regra de montagem com muitos cortes (D-13). É o **molde** das fases 07 a 14: o procedimento "Fase de skill" do `RUNBOOK.md` é conferido aqui e corrigido por emenda datada.

## Por que agora

Cortes são a base de quase todo pedido (o exemplo da spec começa por "tira os silêncios"); o molde precisa ser revisado antes de as demais skills o copiarem (seção 6.6).

## Pré-requisito

Fases 01, 02 e 03 concluídas (scripts, fixtures, ferramentas de prova e hook) e fase 04 (`video-base`) concluída; fase imediatamente anterior com *Pronto quando* cumprido. `make-fixtures.sh` rodado na estação.

## Escopo

- `skills/domains/cutting/SKILL.md` com todos os itens de RF-7
- `references/` por tópico: `silence.md`, `edl.md`, `many-cuts.md`, `scene-detection.md`
- Emenda no `RUNBOOK.md` registrando que o procedimento foi conferido na fase 06
- `evals/skills/cutting/evals.json` com os casos `ct-04`, `ct-05`, `ct-06`, `ct-38`
- Linha da skill na tabela do router

## Fora de escopo

- Transcrição (fase 07): a edição por transcrição usa o JSON de palavras como entrada, sem gerá-lo aqui

## Premissas verificadas

| Fato | Fonte | Data |
|---|---|---|
| Itens obrigatórios de `cutting` | `.claude/specs/video-production.md:174` | 2026-12-22 |
| Valores de silêncio: `-35dB`, 0,5 s, respiro 0,15 s (0,05 + 0,10), fade 30 ms | `.claude/specs/video-production.md:69` (D-14) | 2026-12-22 |
| Proibido AAC por segmento + `-c copy`; um filtergraph ou PCM | `.claude/specs/video-production.md:68` (D-13) | 2026-12-22 |
| Faixas esperadas: F1 8,05–8,30 s; F3 0,49 mantida, 0,50 e 0,51 → 0,15 ± 0,02 s; F14 desvio A/V ≤ 40 ms | `.claude/specs/video-production.md:308-310`, `:374-376`, `:363-365` | 2026-12-22 |
| Corpo do `SKILL.md` com até 2.000 palavras (alvo 1.500), medido com `wc -w`; blocos de código de até 7 linhas | `.claude/specs/video-production.md:51` (D-4) | 2026-12-22 |
| Workspaces do `skill-creator` em `video-production/evals/workspaces/`; evidência versionada em `evals/skills/<skill>/` | `.claude/specs/video-production.md:78` (D-18) | 2026-12-22 |
| Layout do workspace do `skill-creator`: `iteration-N/<caso>/with_skill/run-K/outputs/` | `/mnt/skills/examples/skill-creator/SKILL.md:166-183` (estação) | 2026-12-22 |

Conferir no pré-voo da fase (premissas "não conferido" da spec, `.claude/specs/video-production.md:111-126`), anexando o resultado à tabela acima:

- Scripts do `skill-creator` (`run_loop`, `aggregate_benchmark`, `generate_review.py`) funcionam com skills aninhadas lidas por caminho (P14, risco R6): conferir na iteração 1

## Requisitos não funcionais

| Requisito | Marca |
|---|---|
| Padrões seguros | aplica — nada é instalado nem baixado sem aprovação (D-12); caminhos entre aspas e escapados no filtergraph (D-15); arquivo de origem intacto (invariante 1) |
| Versão-alvo da linguagem | aplica — FFmpeg mínimo 6.1, recomendado 8.x/9.x, decisão por recurso (D-11); scripts em bash compatível com 3.2 |
| Concorrência e estado global | não aplica (skill em Markdown, sem estado compartilhado) |
| Validação de entrada | aplica — arquivo ausente, nome com espaço, acento, apóstrofo e dois-pontos (F15), entrada sem áudio ou sem vídeo |
| Idioma | aplica — corpo, exemplos e mensagens em português; `description` em inglês (D-7) |
| Compatibilidade | aplica — nada em `fullstack-development/` muda (CA-13); invariantes da spec sem exceção |

## Método

- Seguir o procedimento "Fase de skill" do `RUNBOOK.md` (pré-voo, rascunho, `evals.json`, iteração 1 com 3 execuções com e sem a skill, `check-e2e.sh`, revisão no `generate_review.py --static`, iteração 2, `iteration-log.md`, linha no router).
- Os valores esperados dos `checks` vêm da spec do plugin (CA e CT), não do conteúdo da skill.
- O caso passa quando `check-e2e.sh` acha 2 ou mais execuções `with_skill` aprovadas em 3 na iteração mais recente.

## Entregáveis

- **`skills/domains/cutting/SKILL.md` e `references/`** — casos de falha: F2 só silêncio: aviso e nenhum arquivo de saída (CT-5) (caminho feliz coberto por `ct-04`, `ct-06`, `ct-38`)
- **`evals/skills/cutting/evals.json` e `iteration-log.md`** — casos de falha: caso sem `checks`; iteração sem taxa com e sem a skill

## Critério de pronto

- [ ] Remoção de silêncio em F1: duração 8,05–8,30 s e origem intacta (CT-4, CA-4)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh cutting ct-04` → exit 0, limite: 300 s

- [ ] F2 só silêncio: aviso e nenhum arquivo de saída (CT-5)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh cutting ct-05` → exit 0, limite: 300 s

- [ ] F3: pausa de 0,49 s mantida; 0,50 e 0,51 s encurtadas para 0,15 s ± 0,02 s (CT-6)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh cutting ct-06` → exit 0, limite: 300 s

- [ ] F14: desvio A/V ≤ 40 ms e sem estalos nas junções (CT-38, CA-15)
      Prova: `bash .pipelines/video-production/tools/check-e2e.sh cutting ct-38` → exit 0, limite: 300 s

- [ ] Procedimento "Fase de skill" conferido no molde e registrado no RUNBOOK
      Prova: `grep -q 'conferido na fase 06' .pipelines/video-production/RUNBOOK.md` → exit 0

- [ ] Evidência do `skill-creator` de `cutting`: `evals.json` com 2 a 5 casos e `checks`, `iteration-log.md` com 2 ou mais iterações e taxas com e sem a skill (RF-24, RF-25, CA-12, D6)
      Prova: `bash .pipelines/video-production/tools/check-skill-evidence.sh cutting` → exit 0

- [ ] Todo `SKILL.md` dentro dos limites e com ponteiros válidos (RF-5)
      Prova: `bash video-production/scripts/check-skills.sh` → exit 0

- [ ] Tabela do router confere com o disco (RF-29)
      Prova: `bash video-production/scripts/validate-router.sh` → exit 0

- [ ] Suíte estática e de hooks verde
      Prova: `bash video-production/tests/run.sh` → exit 0, limite: 600 s

- [ ] Nenhum arquivo de teste perdeu assertivas nem ganhou skips
      Prova: `bash fullstack-development/scripts/check-assertions.sh .pipelines/video-production` → exit 0

- [ ] `fullstack-development/` sem alteração em relação à `develop` (CA-13)
      Prova: `git diff --quiet origin/develop -- fullstack-development/` → exit 0

## Revisão

`high` — molde do lote de skills e revisão de integração `Base..HEAD` do meio do caminho (ponto R3).

## Decisões

D6 do `PLAN.md` (4 casos neste `evals.json`).

## Emendas

Nenhuma.
