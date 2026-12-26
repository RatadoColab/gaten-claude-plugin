---
name: spec-base
description: This skill should be used when reviewing, evaluating, or improving specifications for AI-driven development. Typical triggers include "review this spec", "is this specification complete?", "improve this feature spec", "write acceptance criteria". Covers quality criteria (SCOPE framework), structure standards, and completeness checks for feature and system specifications.
---

# Spec Base — Fundamentos de Especificações para IA

## Visão Geral

Aplique estes princípios na avaliação e na criação de especificações destinadas ao desenvolvimento guiado por LLMs.

## Princípios Fundamentais

- **Clareza:** Cada requisito deve ser interpretável de forma única, sem ambiguidade
- **Completude:** A spec deve cobrir fluxo principal, fluxos alternativos e casos de erro
- **Mensurabilidade:** Critérios de aceite devem ser verificáveis objetivamente
- **Contexto suficiente:** O LLM precisa entender o domínio sem conhecimento externo implícito
- **Escopo delimitado:** O que está dentro e fora do escopo deve ser explícito

---

## Framework de Qualidade — SCOPE

Avalie toda spec contra os cinco critérios abaixo. Cada um é obrigatório para que um agente execute a tarefa com precisão. O checklist operacional item a item de cada critério vive em `${CLAUDE_PLUGIN_ROOT}/skills/domains/spec-review/SKILL.md`.

### S — System Context
Linguagem/framework, estrutura relevante do projeto e dependências externas. Sinal de ausência: a spec poderia ser implementada em qualquer stack sem adaptação.

> Se o stack estiver descrito no `CLAUDE.md` do projeto mas ausente na spec, aponte como sugestão — não como gap crítico. O agente já terá esse contexto via CLAUDE.md na execução.

### C — Core Objective
Objetivo principal em 1–3 frases, problema sendo resolvido (não apenas a solução) e critério claro de sucesso. Sinal de ausência: objetivo implícito, vago ou misturado com detalhes de implementação.

### O — Output Contract
Arquivos/módulos a criar ou modificar, formato de entrega, o que deve existir ao final e como o agente confirma que terminou: uma checagem que devolve passa ou falha (comando de teste, build, lint, script que compara a saída com um fixture). Sinal de ausência: não está claro o que o agente deve produzir como entregável, ou ele só tem "parece pronto" para decidir que acabou.

### P — Preconditions & Constraints
Restrições específicas da feature, guardrails (o que NÃO alterar) e pré-condições. Sinal de ausência: o agente pode tomar decisões livres que quebram partes existentes do sistema.

> Restrições globais já definidas no `CLAUDE.md` não precisam ser repetidas na spec. Avalie apenas restrições específicas desta feature.

### E — Examples & Edge Cases
Ao menos 1 exemplo de input/output, 1 caso de erro ou fluxo alternativo e comportamentos limítrofes explícitos. Sinal de ausência: a spec depende de interpretação para casos não-triviais.

---

## Critérios Adicionais

Além do SCOPE, avalie atomicidade, testabilidade, ausência de contradições e clareza de linguagem. O checklist de cada um vive em `${CLAUDE_PLUGIN_ROOT}/skills/domains/spec-review/SKILL.md`.

---

## Estrutura Esperada de uma Spec

1. **Objetivo** — o que a feature resolve e por quê
2. **Contexto** — sistema, usuários e dependências relevantes
3. **Requisitos funcionais** — comportamentos esperados
4. **Requisitos não-funcionais** — performance, segurança, acessibilidade
5. **Critérios de aceite** — condições verificáveis de conclusão
6. **Restrições e exclusões** — o que está fora do escopo
7. **Plano de teste** *(opcional; obrigatório em specs escritas pelo `spec-dev`, conforme `${CLAUDE_PLUGIN_ROOT}/skills/domains/spec-writing/SKILL.md`)* — cenários de validação da implementação

---

## Formatos Recomendados para Requisitos e Critérios de Aceite

**EARS (Easy Approach to Requirements Syntax)** — para requisitos funcionais (`RF-n`). Um padrão por requisito, sempre com "o sistema deve" e uma única resposta:

| Padrão | Modelo |
|---|---|
| Ubíquo (sempre ativo) | O `<sistema>` deve `<resposta>` |
| Evento | Quando `<gatilho>`, o `<sistema>` deve `<resposta>` |
| Estado | Enquanto `<estado>`, o `<sistema>` deve `<resposta>` |
| Opcional | Onde `<funcionalidade incluída>`, o `<sistema>` deve `<resposta>` |
| Indesejado (erro, falha) | Se `<condição indesejada>`, então o `<sistema>` deve `<resposta>` |
| Complexo | Enquanto `<estado>`, quando `<gatilho>`, o `<sistema>` deve `<resposta>` |

**Given/When/Then (Gherkin)** — preferido para critérios de aceite de fluxos condicionais e transições de estado:
```
# language: pt
Cenário: [nome do cenário]
  Dado que [pré-condição]
  Quando [ação do usuário ou evento]
  Então [resultado esperado]
```

- Em arquivo `.feature`, a linha `# language: pt` no topo é o que faz o Cucumber reconhecer as palavras-chave em português (`Dado`, `Quando`, `Então`, `E`, `Mas`).
- Um comportamento por cenário: um único `Quando`. Mais de um indica cenário a dividir.
- Passos declarativos: descrevem a regra de negócio ("Quando o cliente confirma o pedido"), não cliques, campos ou tecnologia.
- `Então` verifica um resultado observável pelo usuário ou pelo chamador, não estado interno (registro no banco, variável).
- Variações de entrada e casos limítrofes da mesma regra: `Esquema do Cenário` com tabela de `Exemplos`, em vez de cenários copiados.

**Checklist SMART (adaptado)** — para requisitos objetivos e diretos. No SMART original, de metas, o T é Time-bound (prazo), que não se aplica a critério de aceite; aqui o T é Testable:
- Specific: descreve um comportamento único
- Measurable: pode ser verificado sem interpretação
- Achievable: realizável dentro do escopo
- Relevant: alinhado ao objetivo da feature
- Testable: pode ser automatizado

---

## Referências

- Ver `${CLAUDE_PLUGIN_ROOT}/skills/domains/spec-review/SKILL.md` para protocolo detalhado de revisão e formato de saída
- Ver `${CLAUDE_PLUGIN_ROOT}/skills/domains/spec-writing/SKILL.md` para escrever uma spec a partir de uma demanda (modo escrita do `spec-dev`)
