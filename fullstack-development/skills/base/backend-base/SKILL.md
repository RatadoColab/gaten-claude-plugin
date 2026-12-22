---
name: backend-base
description: This skill should be used when developing backend features, services, APIs, or data layers. Covers architecture principles, code organization patterns, and general best practices for backend development.
---

# Backend Base — Fundamentos de Desenvolvimento Backend

## Visão Geral

Fornece os princípios de arquitetura e boas práticas gerais aplicáveis ao desenvolvimento backend, independente da linguagem ou framework.

## Princípios Fundamentais

- **Separação de responsabilidades:** Cada camada (controller, service, repository) tem um papel claro
- **Single Responsibility:** Cada classe ou função deve ter um único motivo para mudar
- **Fail fast:** Validar entradas o mais cedo possível, retornar erros claros
- **Idempotência:** Operações que podem ser repetidas devem produzir o mesmo resultado (em HTTP, POST/PATCH com `Idempotency-Key` — ver `domains/api-rest/SKILL.md` §Idempotência)
- **Mínimo de privilégios:** Acesso apenas ao que é necessário para a operação

## Camadas Típicas

- **Controller/Handler:** Recebe a requisição, delega ao service, retorna a resposta
- **Service/Use Case:** Contém a lógica de negócio
- **Repository:** Abstrai o acesso a dados
- **Model/Entity:** Representa os dados do domínio

## Práticas Gerais

- Logs estruturados em operações críticas, com o identificador de trace/span da requisição para correlacionar logs e traces (OpenTelemetry) — detalhes em `domains/observability/SKILL.md`
- Tratamento explícito de erros com mensagens informativas; em APIs HTTP, respostas de erro no formato RFC 9457 (Problem Details, que substitui o RFC 7807) — ver `domains/api-rest/SKILL.md`
- Evitar lógica de negócio em controllers ou repositórios
- Injeção de dependência para facilitar testes — quando o framework permitir; em frameworks que usam globais por design (ex.: GLPI), respeitar as convenções do framework

## Padrões de Implementação

- Estruturar código preferencialmente em orientação a objetos: classes, métodos e encapsulamento — em Go, que tem tipos e métodos mas não tem hierarquia de tipos, usar structs, métodos e interfaces pequenas definidas por quem consome (ver `languages/golang/SKILL.md`)
- Documentar funções, classes e métodos com o padrão adequado da linguagem:
  - **PHP/Java**: docblocks `/** */`
  - **Python**: docstrings `""" """` (PEP 257: primeira linha é um resumo curto no imperativo, terminado em ponto)
  - **JavaScript/Node.js**: JSDoc `/** */`
  - **Go**: comentários `//` imediatamente antes da declaração, em frases completas que começam pelo nome do item (`// ParseConfig lê...`)
  - **Kotlin**: KDoc `/** */` com `@param`, `@return`, `@throws`, gerado pelo Dokka
  - **Dart**: comentários `///` (preferidos a `/** */` pelo Effective Dart)
- Seguir princípios SOLID e DRY para coesão e baixo acoplamento

## Adaptação por Framework

As camadas acima são genéricas. Frameworks com arquitetura própria exigem adaptação: em projetos GLPI, carregar `domains/glpi-10/SKILL.md`, `domains/glpi-11/SKILL.md` ou `domains/glpi-12/SKILL.md` conforme a versão-alvo — a tabela de equivalências de camadas (o GLPI 12 herda a do GLPI 11, que não mudou) e as convenções do framework vivem lá e **prevalecem** sobre os padrões genéricos desta base.

## Referências

- Ver `domains/api-rest/SKILL.md` para padrões de APIs REST
- Ver `domains/database/SKILL.md` para modelagem e queries
- Ver `domains/security/SKILL.md` para práticas de segurança
- Ver `domains/observability/SKILL.md` para logs, métricas e traces
- Ver `domains/glpi-10/SKILL.md` (GLPI 10.0.x), `domains/glpi-11/SKILL.md` (GLPI 11) ou `domains/glpi-12/SKILL.md` (GLPI 12.0.x) para plugins GLPI
