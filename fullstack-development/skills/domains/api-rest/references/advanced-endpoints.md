# Endpoints Avançados — Idempotência, Assíncrono, Webhooks, Health, Lote, Soft Delete

Padrões para endpoints avançados. Resumo no `SKILL.md`. Exemplos completos de
processamento assíncrono, webhooks, health check e lote em
[`async-patterns.md`](async-patterns.md).

## Idempotência

Garanta que operações possam ser repetidas com segurança em caso de falha de rede:

- GET, PUT, DELETE e QUERY são idempotentes por definição
- POST e PATCH **não** são idempotentes nativamente — use `Idempotency-Key`

```http
POST /payments HTTP/1.1
Idempotency-Key: 550e8400-e29b-41d4-a716-446655440000
Content-Type: application/json

{
  "amount": "150.00",
  "currency": "BRL"
}
```

**Comportamento esperado** (`draft-ietf-httpapi-idempotency-key-header-09`, nov/2026, ainda I-D):
- Valor da chave: UUID (RFC 9562) ou outro identificador aleatório; chaves previsíveis devem ser evitadas
- Primeira chamada: processa e armazena resultado associado à chave, com um fingerprint do corpo
- Chamadas subsequentes com mesma chave e mesmo corpo: retorna resultado armazenado (sem reprocessar)
- Chave ausente em endpoint que a exige: `400`
- Mesma chave com corpo diferente (fingerprint não confere): `422`
- Mesma chave enquanto a requisição original ainda está em processamento: `409`
- Janela de retenção: mínimo 24 horas neste projeto, publicada na documentação da API (o draft pede que a política de expiração seja documentada)

## Processamento Assíncrono

Para operações longas, retorne `202 Accepted` com `Location` apontando para o job e link de polling no corpo.

> Ver exemplo completo em [`async-patterns.md`](async-patterns.md).

O cliente faz polling em `/jobs/{id}` até o status ser `completed` ou `failed`.

## Webhooks

Para notificação push de eventos, prefira webhooks ao polling contínuo:

Seguir o formato [Standard Webhooks](https://github.com/standard-webhooks/standard-webhooks) (especificação aberta da comunidade, não IETF):

- Entregar eventos via `POST` para URL cadastrada pelo consumidor, com os headers `webhook-id` (igual em todas as tentativas), `webhook-timestamp` (segundos Unix) e `webhook-signature`
- Assinar `webhook-id.webhook-timestamp.corpo` com HMAC-SHA256, em base64 com prefixo `v1,`; várias assinaturas separadas por espaço permitem rotacionar o segredo
- Qualquer `2xx` é sucesso; `3xx` conta como falha (não seguir redirect); `410` desativa o endpoint; respeitar `Retry-After`
- Retry com exponential backoff e jitter, espalhado por horas ou dias, e timeout de requisição na faixa de 15 a 30 segundos
- O consumidor verifica a assinatura sobre o corpo bruto (sem re-serializar o JSON), compara em tempo constante, rejeita timestamp fora da tolerância (replay) e usa `webhook-id` para descartar duplicatas
- O consumidor deve responder `2xx` rápido e processar de forma assíncrona

> Ver exemplo completo em [`async-patterns.md`](async-patterns.md).

## Health Check

Expor endpoints de saúde sem autenticação:

```
GET /health        → liveness (processo está vivo)
GET /health/ready  → readiness (pronto para receber tráfego)
```

> Ver exemplo completo em [`async-patterns.md`](async-patterns.md).

- `200` quando `healthy` ou `degraded`
- `503` quando `unhealthy`
- Nunca expor detalhes internos (versão, stack trace) nesses endpoints

## Operações em Lote

Para criar ou atualizar múltiplos recursos em uma requisição, use `POST /resources/batch` com array `operations`.

> Ver exemplo completo em [`async-patterns.md`](async-patterns.md).

- Usar `207 Multi-Status` quando a operação tem resultados parcialmente bem-sucedidos. O código vem do WebDAV (RFC 4918), onde o corpo é XML; aqui o corpo é o JSON de resultados por item. Se os clientes não tratam `207`, `200` com o mesmo corpo é a alternativa
- Garantir idempotência com `Idempotency-Key` no header da requisição em lote

## Soft Delete

Quando recursos removidos precisam ser auditados ou restaurados:

- `DELETE /resources/{id}` retorna `204` e marca o registro como excluído (`deleted_at`)
- Coleções filtram registros excluídos por padrão
- Para incluir excluídos: `GET /resources?include_deleted=true`
- Para restaurar: `POST /resources/{id}/actions/restore`
- Expor `deleted_at` no schema quando o estado importa para o consumidor
- Em tabelas de alto volume, avaliar impacto de performance antes de adotar soft delete
