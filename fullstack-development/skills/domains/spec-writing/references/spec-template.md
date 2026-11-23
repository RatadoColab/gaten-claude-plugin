# Template de spec de feature

Usado pelo modo escrita do `spec-dev`. Preencher todas as seções; seção que não se aplica traz `não se aplica (motivo)`. Seções de trilha só existem para as trilhas ativas.

```markdown
# <Nome da feature>

## Objetivo
<1–3 frases: problema resolvido e critério de sucesso>

## Contexto
<sistema, stack, usuários e dependências externas relevantes; módulos e pastas afetados>

## Decisões
- D-1: <decisão> — origem: <resposta do usuário | premissa com default>

## Premissas verificadas
- <fato> — fonte: `arquivo:linha` ou comando executado

## Premissas não conferidas
- [NÃO CONFERIDO] <fato> — como conferir

## Pré-condições
- <o que precisa existir antes da implementação>

## Restrições e guardrails (o que não alterar)
- <comportamento, módulo ou contrato que deve permanecer igual>

## Invariantes
- <invariante> — exceção: D-n (condição em que cede)

## Requisitos funcionais
- RF-1: Quando <gatilho>, o sistema deve <resposta>.
- RF-2: Se <condição indesejada>, então o sistema deve <resposta>.

## Requisitos não funcionais
- RNF-1: <apenas os mencionados pelo usuário ou aceitos como proposta>

## Backend
- Objetivo, fluxo de dados, restrições, contratos (rota/método, campos, exemplo JSON de entrada e saída, mensagens de erro) e arquivos esperados

## Frontend web / Mobile / DevOps-Infraestrutura
- Mesma estrutura de Backend; estados de borda (loading, erro, vazio, sucesso) para UI

## Critérios de aceite
Cenário CA-1 (RF-1): <nome>
  Dado que <pré-condição>
  Quando <ação>
  Então <resultado verificável>
  (Em spec usada por pipeline, acrescentar `Prova:` a cada CA, conforme `${CLAUDE_PLUGIN_ROOT}/pipelines/ptp.md`.)

## Casos de teste
| ID | RF de origem | Técnica | Pré-condição | Entrada | Resultado esperado | Nível |
|---|---|---|---|---|---|---|

## Fora de escopo
- <itens rejeitados, propostas não aceitas e o que não será feito agora>
```
