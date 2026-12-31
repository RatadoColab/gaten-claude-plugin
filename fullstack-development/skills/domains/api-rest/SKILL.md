---
name: api-rest
description: This skill should be used when designing or implementing REST APIs. Typical triggers include "design a REST API", "which HTTP status code should I return?", "how do I paginate this endpoint?", "structure this API error response", "version this API", "write the OpenAPI spec for this". Covers HTTP verbs, status codes, URL patterns, versioning, request/response contracts, error handling (RFC 9457), pagination strategies, caching, idempotency, security, OpenAPI 3.1/3.2, and REST best practices.
---

# API REST — Padrões e Boas Práticas

## Visão Geral

Diretrizes para design e implementação de APIs REST consistentes, previsíveis e fáceis de consumir. Aplicar estes padrões garante interoperabilidade, manutenibilidade e segurança ao longo do ciclo de vida da API.

---

## Princípios Fundamentais

- **Recursos como substantivos:** URLs representam recursos, não ações (`/users`, não `/getUsers`)
- **Verbos HTTP semânticos:** cada método HTTP carrega significado preciso — usá-los corretamente comunica intenção ao cliente
- **Stateless:** cada requisição contém todas as informações necessárias; o servidor não mantém estado de sessão entre chamadas
- **Respostas consistentes:** mesma estrutura de envelope em todas as respostas bem-sucedidas
- **Contract-first:** definir o contrato OpenAPI antes de escrever código; o contrato é artefato versionado que dirige desenvolvimento, documentação e testes

---

## Verbos HTTP e Semântica

| Método  | Uso                           | Idempotente | Seguro |
|---------|-------------------------------|-------------|--------|
| GET     | Leitura de recurso ou coleção | Sim         | Sim    |
| POST    | Criação de recurso            | Não         | Não    |
| PUT     | Substituição completa         | Sim         | Não    |
| PATCH   | Atualização parcial           | Não*        | Não    |
| DELETE  | Remoção de recurso            | Sim         | Não    |
| HEAD    | Metadados sem corpo           | Sim         | Sim    |
| OPTIONS | Capacidades do endpoint       | Sim         | Sim    |
| QUERY   | Consulta com corpo (RFC 10008) | Sim        | Sim    |

> *Ver a seção **Idempotência** abaixo. Corpo do PATCH em formato declarado: JSON Merge Patch (`application/merge-patch+json`, RFC 7396) ou JSON Patch (`application/json-patch+json`, RFC 6902).
>
> `QUERY` (RFC 10008, jun/2026) é a alternativa ao `POST /resources/search` quando o filtro não cabe na query string. Detalhes e cuidados de adoção em [`references/http-patterns.md`](references/http-patterns.md).

---

## Padrões de URL

> Ver exemplo completo em [`references/http-patterns.md`](references/http-patterns.md).

**Regras de nomenclatura:**
- Sempre plural para coleções: `/users`, `/orders`, `/products`
- Letras minúsculas com hífens: `/user-profiles`, não `/userProfiles` nem `/user_profiles`
- Sem trailing slash: `/users`, não `/users/`
- Evitar profundidade excessiva (geralmente >3 níveis), salvo quando necessário para clareza semântica: `/resources/{id}/sub-resources/{sub-id}`
- Ações não mapeáveis em CRUD devem usar substantivos de ação: `POST /orders/{id}/actions/cancel`

---

## Versionamento

Prefixar a URL com versão principal: `/api/v1/resources`

**Estratégias e trade-offs:**

| Estratégia          | Exemplo                              | Prós                              | Contras                       |
|---------------------|--------------------------------------|-----------------------------------|-------------------------------|
| URL path (preferida) | `/api/v2/users`                     | Visível, cacheável, testável      | URL muda entre versões        |
| Query string        | `/users?version=2`                   | Simples de implementar            | Mistura versão com filtros; proxies antigos podem não cachear |
| Header customizado  | `API-Version: 2`                     | URL estável                       | Menos visível; cache exige `Vary` |
| Content negotiation | `Accept: application/vnd.api.v2+json` | Padrão HTTP                      | Complexo para clientes; cache exige `Vary` |

**Regras de evolução:**
- Nunca faça breaking changes em uma versão publicada
- Adicionar campos é não-breaking; remover ou renomear é breaking
- Anuncie deprecação com `Deprecation` (RFC 9745, data em structured field: `Deprecation: @1814399999`) e a remoção com `Sunset` (RFC 8594), nunca anterior à data de `Deprecation`; `Link: <...>; rel="deprecation"` aponta a documentação da migração
- Mantenha ao menos 2 versões ativas simultaneamente durante a migração

> Ver exemplo completo em [`references/http-patterns.md`](references/http-patterns.md).

---

## Status Codes

Use o código mais específico disponível — nunca retorne `200 OK` com um erro no corpo.

| Classe | Mais usados |
|--------|-------------|
| 2xx | `200` OK · `201` criado (+`Location`) · `202` aceito (assíncrono) · `204` sem corpo |
| 3xx | `301` movido · `304` not modified (cache) · `307`/`308` redirect que preserva método e corpo |
| 4xx | `400` malformado · `401` não autenticado (+`WWW-Authenticate`) · `403` sem permissão · `404` inexistente · `405` método (+`Allow`) · `409` conflito · `412`/`428` pré-condição · `422` falha de regra · `429` rate limit |
| 5xx | `500` erro interno · `502` bad gateway · `503` indisponível · `504` timeout |

> Catálogo completo por classe em [`references/status-codes.md`](references/status-codes.md).

---

## Tratamento de Erros — RFC 9457

Use o padrão **RFC 9457 (Problem Details for HTTP APIs)** com `Content-Type: application/problem+json`.

Campos: `type` (URI do tipo), `title`, `status`, `detail` (obrigatórios por convenção do projeto; o RFC não exige nenhum e, sem `type`, assume `about:blank`); `instance` e `errors[]` (opcionais; `errors[]` é extensão para validação campo a campo, e clientes devem ignorar extensões que não conhecem).

> Tabelas de campos e exemplos completos (validação 400, not found 404) em [`references/error-handling.md`](references/error-handling.md).

---

## Paginação

Nunca retorne coleções sem paginação. Escolha a estratégia adequada:

- **Offset/Page** (`?page=2&per_page=25`): datasets pequenos e estáticos; envelope com `total`/`total_pages`. Degrada com grandes offsets e pode duplicar/omitir em dados mutáveis.
- **Cursor/Keyset** (`?limit=25&after=cursor_abc`): datasets grandes ou mutáveis (feeds, timelines, >10k); envelope com `next_cursor`/`has_next`. Performance estável, sem gaps.
- Regras: `limit` padrão + máximo documentado; ordenar por campo estável e indexado (`id`+`created_at`); sempre incluir metadados de paginação.

> Envelopes JSON completos (offset e cursor) em [`references/pagination.md`](references/pagination.md).

---

## Filtragem e Ordenação

```
GET /products?category=electronics&min_price=100&max_price=500
GET /users?status=active&created_after=2024-01-01
GET /orders?sort=created_at:desc,total:asc
GET /users?fields=id,name,email          # sparse fieldsets
```

**Convenções:**
- Parâmetros de filtro como query strings simples: `?status=active`
- Ordenação com `sort=campo:direção` (asc/desc)
- Seleção de campos com `fields=` para reduzir payload (sparse fieldsets)
- Busca textual com `q=` ou `search=`

> Todos os parâmetros de filtro devem ser validados e sanitizados no servidor. Ver seção de Segurança para orientações sobre validação de input.

---

## Caching

Use headers HTTP padrão para controle de cache e validação condicional (evita transferência desnecessária):

```http
Cache-Control: public, max-age=300
ETag: "abc123def456"

# Cliente reenvia a ETag em If-None-Match; servidor responde 304 se não mudou
If-None-Match: "abc123def456"   →   HTTP/1.1 304 Not Modified
```

**Regras:**
- GET de recursos individuais: use `ETag` + `Cache-Control`
- PUT/PATCH: use `If-Match` para evitar conflitos de atualização concorrente; `412` quando a ETag não confere, `428` quando o endpoint exige a condição e ela não veio
- Respostas por usuário: `Cache-Control: private` (só o cliente guarda); dados sensíveis: `no-store` (ninguém guarda)
- Evite cachear erros por padrão, exceto quando explicitamente controlado (ex.: 404, 410, 429) com headers apropriados.

---

## Idempotência

Garanta que operações possam ser repetidas com segurança em caso de falha de rede:

- GET, PUT, DELETE e QUERY são idempotentes por definição
- POST e PATCH **não** são idempotentes nativamente — use `Idempotency-Key` (UUID ou valor aleatório equivalente, nunca previsível), retornando o resultado armazenado em reenvios. A chave garante segurança contra reenvio, mas não altera a semântica HTTP do método
- Publique a janela de retenção das chaves (24h é o piso deste projeto); códigos de erro do draft IETF (`400`/`409`/`422`) em [`references/advanced-endpoints.md`](references/advanced-endpoints.md)

---

## Headers Importantes

Mais usados:
- **Requisição:** `Authorization` (Bearer), `Content-Type`, `Accept`, `Idempotency-Key`, `If-None-Match`/`If-Match` (condicionais), `X-Request-ID`
- **Resposta:** `Location` (201), `ETag`, `Cache-Control`, `Retry-After` (429/503), `WWW-Authenticate` (401), `Allow` (405), `RateLimit`/`RateLimit-Policy`, `Deprecation`/`Sunset`

> Catálogo completo de headers (requisição e resposta) em [`references/http-patterns.md`](references/http-patterns.md).

---

## Rate Limiting

Contrato HTTP: retorne `429 Too Many Requests` com `RateLimit`/`RateLimit-Policy` (structured fields do draft IETF `draft-ietf-httpapi-ratelimit-headers`, ainda I-D; a versão -12 usa `a` para a quota disponível e `w` para a janela, no lugar dos antigos `r`/`t`) + `Retry-After` (prevalece sobre `RateLimit` quando os dois vêm) e body RFC 9457; documente os limites por endpoint ou tier no OpenAPI. O formato antigo `RateLimit-Limit`/`RateLimit-Remaining`/`RateLimit-Reset` permanece comum em APIs existentes. Políticas de limite (critérios por usuário/IP/device, backoff): ver `domains/security/SKILL.md` (§Rate Limiting) — fonte autoritativa.

> Ver exemplo completo em [`references/http-patterns.md`](references/http-patterns.md).

---

## Segurança

Específico de API (autenticação/autorização completas em `domains/security/SKILL.md` — fonte autoritativa):

- **Autenticação:** OAuth 2.0 + OIDC; JWT Bearer (access token de 15 min + refresh token — parâmetros em `domains/security/SKILL.md`); API Keys só server-to-server; não pôr dados sensíveis no payload do JWT
- **Transporte:** TLS 1.3 preferencial (1.2 como piso mínimo) e HSTS em todos os endpoints
- **Autorização por objeto:** checar em toda requisição que o usuário pode acessar o recurso do `{id}` (API1:2023 Broken Object Level Authorization, primeiro risco do OWASP API Security Top 10); ID não sequencial não substitui essa checagem
- **Input:** validar/sanitizar contra schema (JSON Schema / OpenAPI); nunca expor stack traces em produção
- **CORS:** allowlist explícita de origens — nunca `*` em APIs autenticadas

---

## Estrutura de Resposta

### Resposta de sucesso (coleção)

Envelope padrão com `data[]`, `pagination` e `meta`.

> Ver exemplo completo em [`references/response-examples.md`](references/response-examples.md).

### Resposta de sucesso (recurso único)

Envelope com `data` como objeto único.

> Ver exemplo completo em [`references/response-examples.md`](references/response-examples.md).

### Resposta de criação (201)

Retorna `Location` header com URI do novo recurso + `data` com o recurso criado.

> Ver exemplo completo em [`references/response-examples.md`](references/response-examples.md).

---

## HATEOAS (Hypermedia)

HATEOAS (Hypermedia as the Engine of Application State) permite que clientes descubram ações disponíveis dinamicamente, sem conhecimento prévio das URLs.

Aplicar quando a API for consumida por clientes que precisam navegar recursos sem acoplamento forte às URLs.

> Ver exemplo completo em [`references/response-examples.md`](references/response-examples.md).

Links disponíveis variam conforme o estado do recurso — um pedido já confirmado não expõe o link `confirm`.

---

## OpenAPI 3.1 / 3.2

Toda API deve ter especificação OpenAPI mantida como fonte de verdade. A 3.2 (set/2025, patch atual 3.2.1) não quebra a 3.1 e acrescenta `QUERY`, `additionalOperations`, parâmetro `querystring`, streaming (`itemSchema`, SSE) e tags aninhadas. Use 3.2 quando todo o toolchain (lint, mock, gerador) a suportar; senão, 3.1.x (o Prism, por exemplo, ainda não suporta 3.2).

> Ver modelo completo em [`references/openapi-example.yaml`](references/openapi-example.yaml).

**Práticas com OpenAPI:**
- Manter schema em `components/schemas` e responses em `components/responses` para reuso
- Documentar todos os parâmetros, tipos, exemplos e códigos de erro
- Usar `deprecated: true` para marcar endpoints que serão removidos
- Lint com **Spectral** para enforçar style guide no CI
- Usar **Prism** ou **Schemathesis** para testes de contrato automatizados
- Versionar o arquivo `.yaml` junto ao código no repositório

---

## Datas e Formatos

- **Datas/horários:** RFC 3339 (perfil da ISO 8601 usado pelo `format: date-time` do OpenAPI) em UTC: `2025-05-27T10:00:00Z`
- **IDs:** strings UUID (RFC 9562: v4 aleatório, ou v7 ordenado por tempo, melhor para índice) ou ULID; evitar inteiros sequenciais expostos. O RFC 9562 avisa que UUID não deve ser tratado como difícil de adivinhar nem como credencial
- **Moeda:** usar centavos como inteiro **ou** string decimal com precisão definida — documente a escolha
- **Booleanos:** `true`/`false` JSON nativo, nunca `"yes"`/`"no"` ou `1`/`0`
- **Enumerações:** strings em `SCREAMING_SNAKE_CASE` ou `snake_case` — seja consistente

---

## Endpoints Avançados

Padrões detalhados (com exemplos) em [`references/advanced-endpoints.md`](references/advanced-endpoints.md):

- **Processamento assíncrono:** `202 Accepted` + `Location` do job; cliente faz polling em `/jobs/{id}`
- **Webhooks:** `POST` à URL do consumidor no formato Standard Webhooks (`webhook-id`, `webhook-timestamp`, `webhook-signature` HMAC-SHA256), proteção contra replay, retry com backoff e jitter
- **Health check:** `GET /health` (liveness) e `/health/ready` (readiness), sem autenticação, sem detalhes internos
- **Operações em lote:** `POST /resources/batch`, `207 Multi-Status` (vem do WebDAV, RFC 4918) para resultados parciais
- **Soft delete:** marcar `deleted_at`, filtrar por padrão, restaurar via `actions/restore`

---

## Referências

- Ver `domains/security/SKILL.md` para autenticação e autorização em APIs
- [`references/http-client.md`](references/http-client.md) — checklist de robustez de quem **consome** uma API (timeouts, redirects, retry, download atômico, paginação)
- [RFC 9457 — Problem Details for HTTP APIs](https://www.rfc-editor.org/rfc/rfc9457.html)
- [OpenAPI Specification (versão atual)](https://spec.openapis.org/oas/latest) · [guia de upgrade 3.1 → 3.2](https://learn.openapis.org/upgrading/v3.1-to-v3.2.html)
- [RFC 9745 — Deprecation header](https://www.rfc-editor.org/rfc/rfc9745.html) · [RFC 10008 — método QUERY](https://datatracker.ietf.org/doc/html/rfc10008.html)
- [Microsoft — Web API design best practices (Azure Architecture Center)](https://learn.microsoft.com/en-us/azure/architecture/best-practices/api-design) · [Azure REST API Guidelines](https://github.com/microsoft/api-guidelines/blob/vNext/azure/Guidelines.md)
- [OWASP API Security Top 10 (2023)](https://owasp.org/API-Security/editions/2023/en/0x11-t10/) · [OWASP REST Security Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/REST_Security_Cheat_Sheet.html)
