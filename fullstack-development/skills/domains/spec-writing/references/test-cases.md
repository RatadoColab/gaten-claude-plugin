# Casos de teste no nível da spec

Aqui só se desenha **o quê** testar, em texto. Sem código de teste. O formato Gherkin dos critérios de aceite está em `${CLAUDE_PLUGIN_ROOT}/skills/base/spec-base/SKILL.md`. Os casos de falha por tipo de entregável e os dados adversariais estão em `${CLAUDE_PLUGIN_ROOT}/pipelines/ptp-checklists.md` (seções 2 e 3). Teste de regressão de bug e sintaxe de cada linguagem ficam em `${CLAUDE_PLUGIN_ROOT}/skills/domains/debugging/references/regression-tests.md` e em `${CLAUDE_PLUGIN_ROOT}/skills/languages/*/references/testing.md`.

## Regra de cobertura

Todo `RF-n` tem pelo menos 1 caso positivo e 1 caso negativo ou de borda. Requisito sem caso de teste é gap da própria spec.

## Técnicas para derivar casos

| Técnica | Como aplicar |
|---|---|
| Valor limite | Para cada limite numérico, de tamanho ou de data: mín−1, mín, máx, máx+1 (ex.: limite de 100 itens → 99, 100, 101 e lista vazia) |
| Partição de equivalência | Uma classe válida e uma inválida por entrada; um representante de cada classe |
| Tabela de decisão | Regras com várias condições combinadas: uma linha por combinação relevante |
| Transição de estado | Cada transição válida e pelo menos uma inválida (ex.: cancelar pedido já entregue) |
| Dados degenerados | Vazio, nulo, duplicado, espaços, texto com `& < > ' "` e acentos |
| Concorrência e repetição | Mesma operação duas vezes (idempotência); duas operações simultâneas sobre o mesmo recurso |
| Falha externa | Timeout, resposta inválida e indisponibilidade de sistema externo |
| Permissão | Perfil sem acesso, perfil com acesso parcial, sessão expirada |

## Formato do `CT-n`

| Campo | Conteúdo |
|---|---|
| ID | `CT-n` |
| RF de origem | `RF-n` ou `RNF-n` coberto |
| Técnica | uma das técnicas acima, ou "fluxo principal" |
| Pré-condição | estado inicial exigido |
| Entrada | valores concretos |
| Resultado esperado | observável e verificável sem interpretação |
| Nível sugerido | unitário, integração ou e2e |

## Checagens finais

- Cada `CA-n` tem ao menos um `CT-n`.
- Nenhum `CT-n` depende de dado ou estado que a spec não define.
- Casos de borda e de falha somam pelo menos tantos quanto os de fluxo principal nas regras de entrada e de estado.
