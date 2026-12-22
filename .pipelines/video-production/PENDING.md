# PENDING — video-production

Pendências do pipeline. No fechamento, as abertas viram issues do GitHub em `RatadoColab/gaten-claude-plugin` (destino de pendências do projeto, ver `RUNBOOK.md`), criadas só com autorização do André. Ver D2 do `PLAN.md`.

## P-001 — `check-proofs.sh` reprova prova manual em locale C
- Registrada em: 2026-12-22
- Contexto: `fullstack-development/scripts/check-proofs.sh` usa `grep -niE 'n[ãa]o exercitado'`; com `LANG` vazio o colchete casa um byte e a seção "Não exercitado" não é achada. Herdado do ponto A; fora de escopo (não se altera `fullstack-development/`). Contorno: rodar os scripts com `LC_ALL=C.UTF-8` (RUNBOOK).
- Dono: sem dono (sugestão: André, como issue do `fullstack-development`)
- Pronto quando: o script acha a seção em qualquer locale ou documenta a exigência de UTF-8.

## P-002 — Invariante 3 (ordem de queima) sem check por script
- Registrada em: 2026-12-22
- Contexto: a spec não define check que prove a ordem de queima da legenda; hoje depende das `expectations` do grader e da revisão R4.
- Dono: sem dono
- Pronto quando: o André decide se aceita a cobertura por grader e revisão ou se a fase 08 ganha um check (ex.: comparar quadro com legenda × quadro reenquadrado).
