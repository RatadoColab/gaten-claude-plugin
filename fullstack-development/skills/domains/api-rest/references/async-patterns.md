# Async Patterns — API REST

> Referência de exemplos de padrões assíncronos para `domains/api-rest/SKILL.md`.

---

## Processamento Assíncrono — 202 Accepted com Polling

**Quando usar:** operações longas (relatórios, importações, processamentos) que não concluem no ciclo da requisição.

```http
HTTP/1.1 202 Accepted
Location: /api/v1/jobs/job_abc123
Content-Type: application/json
```

```json
{
  "data": {
    "job_id": "job_abc123",
    "status": "queued",
    "links": {
      "status": { "href": "/api/v1/jobs/job_abc123", "method": "GET" }
    }
  }
}
```

O cliente faz polling em `/jobs/{id}` até o status ser `completed` ou `failed`.

---

## Webhooks com HMAC-SHA256 (Standard Webhooks)

**Quando usar:** notificação push de eventos para evitar polling contínuo pelo consumidor.

```http
POST https://cliente.com/webhook HTTP/1.1
webhook-id: msg_2KWPBgLlAfxdpx2AI54pPJ85f4W
webhook-timestamp: 1798761600
webhook-signature: v1,<hmac-sha256-em-base64>
Content-Type: application/json

{ "type": "order.completed", "timestamp": "2026-12-31T00:00:00Z", "data": { "id": "42", "status": "paid" } }
```

A assinatura é o HMAC-SHA256 de `webhook-id.webhook-timestamp.corpo`, em base64.

**Contrato do produtor:**
- Considerar sucesso qualquer `2xx`; timeout de 15 a 30 segundos
- Retry com exponential backoff e jitter, espalhado por horas ou dias, respeitando `Retry-After`; `410` desativa o endpoint

**Contrato do consumidor:**
- Verificar a assinatura sobre o corpo bruto, em tempo constante, e rejeitar timestamp fora da tolerância
- Descartar duplicatas pelo `webhook-id`
- Responder `2xx` rápido e processar de forma assíncrona

---

## Health Check — Resposta JSON

**Quando usar:** endpoints `GET /health` (liveness) e `GET /health/ready` (readiness).

```json
{
  "status": "healthy",
  "checks": {
    "database": "healthy",
    "cache": "degraded"
  },
  "timestamp": "2025-05-27T10:00:00Z"
}
```

- `200` quando `healthy` ou `degraded`
- `503` quando `unhealthy`
- Nunca expor detalhes internos (versão, stack trace) nesses endpoints

---

## Operações em Lote — 207 Multi-Status

**Quando usar:** criar ou atualizar múltiplos recursos em uma única requisição com resultados parcialmente bem-sucedidos.

```http
POST /users/batch HTTP/1.1
Content-Type: application/json

{
  "operations": [
    { "name": "Alice", "email": "alice@example.com" },
    { "name": "Bob",   "email": "email-invalido" }
  ]
}
```

```json
{
  "results": [
    { "index": 0, "status": 201, "data": { "id": "1" } },
    { "index": 1, "status": 400, "error": { "field": "email", "code": "INVALID_FORMAT" } }
  ]
}
```
