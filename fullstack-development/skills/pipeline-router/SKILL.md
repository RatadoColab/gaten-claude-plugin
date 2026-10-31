---
name: pipeline-router
description: Encaminha pedidos do pipeline de desenvolvimento em fases do plugin (PTP/Point-To-Point ou Simple) para os comandos pipeline-ptp e pipeline-simple, como "use o pipeline PTP", "use o pipeline Simple", "retome o pipeline <slug>", "encerre o pipeline <slug>" ou menção a .pipelines/ e PLAN.md com Portão. Não usar para pipelines de CI/CD, build, deploy ou GitHub Actions.
---

# Roteador dos pipelines PTP e Simple

Esta skill só encaminha o pedido para o comando correto; as regras ficam nos comandos e em `pipelines/` do plugin.

1. Se o pedido for de pipeline de CI/CD, build ou deploy, abandonar esta skill e seguir o `fullstack-router` (trilha DevOps).
2. Identificar o pipeline pelo nome citado (PTP ou Simple) ou, para um slug existente, pela linha `Pipeline:` do `.pipelines/<slug>/PLAN.md`. Sem nome nem slug: migração, refatoração ampla ou mais de 2 sessões indicam PTP; ajuste ou feature de 1–2 sessões indica Simple. Na dúvida, perguntar.
3. Acionar o comando com a tool `Skill` (`fullstack-development:pipeline-ptp` ou `fullstack-development:pipeline-simple`), passando o pedido original do usuário inteiro em `args`.
