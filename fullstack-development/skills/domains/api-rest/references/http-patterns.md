# HTTP Patterns — API REST

> Referência de exemplos HTTP para `domains/api-rest/SKILL.md`.

---

## Padrões de URL

**Quando usar:** nomenclatura e estrutura de endpoints REST.

```http
GET    /resources              → listar coleção (com paginação)
POST   /resources              → criar novo recurso
GET    /resources/{id}         → buscar recurso específico
PUT    /resources/{id}         → substituir recurso completo
PATCH  /resources/{id}         → atualizar campos parcialmente
DELETE /resources/{id}         → remover recurso
GET    /resources/{id}/sub     → sub-coleção relacionada
POST   /resources/{id}/actions/approve  → ação não-CRUD (verbo como sub-recurso)
QUERY  /resources              → consulta com filtro no corpo (RFC 10008)
```

---

## Método QUERY (RFC 10008)

**Quando usar:** filtro grande ou estruturado demais para a query string, no lugar de `POST /resources/search`.

```http
QUERY /api/v1/orders HTTP/1.1
Content-Type: application/json
Accept: application/json

{ "status": ["paid", "shipped"], "created_after": "2026-01-01T00:00:00Z" }
```

- Seguro, idempotente e cacheável: a chave de cache inclui o corpo, e o cliente pode repetir após falha de conexão.
- O servidor anuncia suporte e os formatos aceitos com o header `Accept-Query`.
- Pode devolver `Location` com uma URI equivalente à consulta, para repeti-la depois com `GET`.
- Antes de adotar, confirme suporte no framework, no proxy/CDN, no CORS (é método não simples, com preflight) e no OpenAPI (operação `query` só na 3.2). Sem suporte, mantenha `POST /resources/search`.

---

## Versionamento — Deprecação

**Quando usar:** notificar clientes que um endpoint ou versão será removido.

```http
Deprecation: @1814399999
Sunset: Fri, 31 Dec 2027 23:59:59 GMT
Link: <https://api.exemplo.com/docs/migracao-v2>; rel="deprecation"; type="text/html"
Link: <https://api.exemplo.com/v2/users>; rel="successor-version"
```

- `Deprecation` (RFC 9745) é um structured field do tipo Date: `@` + segundos Unix (o exemplo é 30/06/2027 23:59:59 UTC). A data pode estar no futuro (deprecação planejada) ou no passado. O valor `true` era de drafts antigos e não vale mais.
- `Sunset` (RFC 8594) usa o formato de data HTTP e não pode ser anterior à data de `Deprecation`.
- `rel="deprecation"` aponta a documentação da deprecação, para leitura humana.

---

## Rate Limiting — 429 com Headers

**Quando usar:** resposta completa ao exceder o limite de requisições.

```http
HTTP/1.1 429 Too Many Requests
Retry-After: 60
RateLimit: "default";a=0;w=60
RateLimit-Policy: "default";q=1000;w=3600
```

> `RateLimit` e `RateLimit-Policy` são os campos do draft IETF corrente
> (`draft-ietf-httpapi-ratelimit-headers-12`, nov/2026, ainda I-D). Na política, `q` é a quota e
> `w` a janela em segundos; no estado atual, `a` é a quota disponível e `w` a janela efetiva
> (opcionais: `pk` chave de partição, `c` custo da requisição). Drafts anteriores usavam `r` e `t`.
> Quando `Retry-After` e `RateLimit` vêm juntos, `Retry-After` prevalece. O formato antigo abaixo
> continua comum em APIs existentes:
>
> ```http
> RateLimit-Limit: 1000
> RateLimit-Remaining: 0
> RateLimit-Reset: 1716912000
> ```

```json
{
  "type": "https://api.exemplo.com/errors/rate-limit-exceeded",
  "title": "Rate Limit Exceeded",
  "status": 429,
  "detail": "You have exceeded 1000 requests per hour. Try again after 60 seconds.",
  "instance": "/api/v1/users"
}
```

---

## Segurança — HSTS Header

**Quando usar:** forçar HTTPS em todos os clientes.

```http
Strict-Transport-Security: max-age=63072000; includeSubDomains; preload
```

---

## Headers Importantes — Catálogo

### Requisição

| Header              | Uso                                              |
|---------------------|--------------------------------------------------|
| `Authorization`     | Token de autenticação (`Bearer <token>`)         |
| `Content-Type`      | Formato do corpo enviado (`application/json`)    |
| `Accept`            | Formato esperado na resposta                     |
| `Idempotency-Key`   | Chave para operações idempotentes                |
| `If-None-Match`     | ETag para requisições condicionais (GET)         |
| `If-Match`          | ETag para atualizações condicionais (PUT/PATCH)  |
| `X-Request-ID`      | ID para rastreamento distribuído                 |

### Resposta

| Header              | Uso                                              |
|---------------------|--------------------------------------------------|
| `Content-Type`      | `application/json` ou `application/problem+json` |
| `Location`          | URI do recurso criado (POST 201)                 |
| `ETag`              | Versão do recurso para cache                     |
| `Cache-Control`     | Diretivas de cache                               |
| `X-Request-ID`      | Espelhamento do ID de rastreamento               |
| `Retry-After`       | Segundos antes de nova tentativa (429, 503)      |
| `WWW-Authenticate`  | Esquema de autenticação esperado; obrigatório no 401 |
| `Allow`             | Métodos aceitos pelo recurso; obrigatório no 405 |
| `Accept-Query`      | Anuncia suporte a `QUERY` e os formatos aceitos  |
| `RateLimit`         | Quota disponível (`a`) e janela efetiva (`w`) (structured fields) |
| `RateLimit-Policy`  | Política de limite anunciada pelo servidor       |
| `RateLimit-Limit` / `-Remaining` / `-Reset` | Formato legado, ainda comum      |
| `Deprecation`       | Data (passada ou futura) da deprecação, `@<epoch>` (RFC 9745) |
| `Sunset`            | Data prevista de remoção do endpoint             |
