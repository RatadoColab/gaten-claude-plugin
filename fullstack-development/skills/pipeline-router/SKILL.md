---
name: pipeline-router
description: Aciona o pipeline PTP ou Simple de desenvolvimento quando o usuário pedir "use o pipeline PTP", "use o pipeline Simple", "retome o pipeline <slug>", "continue a definição do pipeline" ou "encerre o pipeline <slug>". Não se aplica a pipeline de CI/CD, build ou deploy.
---

# Roteador dos pipelines PTP e Simple

Esta skill só encaminha o pedido para o comando correto; as regras ficam nos comandos e em `${CLAUDE_PLUGIN_ROOT}/pipelines/`.

1. Identificar o pipeline: pelo nome citado no pedido (PTP ou Simple) ou, para um slug existente, pela linha `Pipeline:` do `.pipelines/<slug>/PLAN.md`.
2. Sem nome nem slug, inferir pelo perfil: migração, refatoração ampla ou mais de 2 sessões → PTP; ajuste ou feature de 1–2 sessões → Simple. Na dúvida, perguntar.
3. Ler **inteiro** `${CLAUDE_PLUGIN_ROOT}/commands/pipeline-ptp.md` ou `${CLAUDE_PLUGIN_ROOT}/commands/pipeline-simple.md` e seguir as instruções dele, tomando o pedido do usuário como `$ARGUMENTS`.
4. Pedidos de pipeline de CI/CD, build ou deploy não passam por aqui: seguir o `fullstack-router` (trilha DevOps).
