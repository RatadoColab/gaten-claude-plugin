---
name: spec-review
description: This skill should be used when performing a structured review of a feature specification, evaluating completeness, clarity, and suitability for AI-driven development. Covers review protocol and quality checklist.
---

# Spec Review — Protocolo de Revisão de Especificações

## Visão Geral

Revise especificações de features destinadas ao desenvolvimento por LLMs seguindo o protocolo abaixo. Para laudo de bug, aplique apenas os critérios C, E e os Critérios Adicionais.

---

## Coleta de Contexto (passo obrigatório antes de revisar)

Antes de avaliar qualquer spec:

1. Leia o `CLAUDE.md` na raiz do diretório de trabalho atual
2. Extraia: stack, convenções, módulos protegidos e restrições do projeto
3. Use esse contexto para calibrar os critérios **S** e **P** do SCOPE

Se não houver `CLAUDE.md` ou ele não descrever o stack:
- Não invente contexto
- Marque o critério **S (System Context)** como ⚠️ e aponte a ausência no relatório

---

## Checklist de Revisão

### S — System Context
- [ ] Linguagem e framework principal identificados
- [ ] Módulos e pastas afetadas mencionados
- [ ] Dependências externas relevantes listadas

### C — Core Objective
- [ ] Objetivo da feature em 1–3 frases sem ambiguidade
- [ ] Problema sendo resolvido (não apenas a solução)
- [ ] Critério claro de sucesso definido
- [ ] Termos de domínio definidos ou autoexplicativos
- [ ] Sem requisitos dependentes de conhecimento implícito

### O — Output Contract
- [ ] Arquivos/módulos a criar ou modificar identificados
- [ ] Formato de entrega esperado explícito
- [ ] Estado final da implementação descrito

### P — Preconditions & Constraints
- [ ] Restrições específicas desta feature declaradas
- [ ] O que NÃO deve ser alterado está explícito (guardrails)
- [ ] Pré-condições necessárias listadas
- [ ] Fases ou iterações delimitadas se for entrega parcial
- [ ] Invariantes ("requisições idênticas", "sem mudança de comportamento") listadas, cada uma com a via de exceção pré-declarada: uma decisão registrada (`D<n>`) que diz em que condição a invariante cede
- [ ] Fatos sobre sistema externo (ids, nomes, formatos, comportamentos) com fonte verificável (arquivo:linha ou comando no ambiente real); fato sem fonte é risco registrado

### E — Examples & Edge Cases
- [ ] Ao menos 1 exemplo de input/output ou comportamento esperado
- [ ] Ao menos 1 caso de erro ou fluxo alternativo coberto
- [ ] Comportamentos limítrofes explícitos (lista vazia, campo nulo, etc.)

### Critérios Adicionais
- [ ] Spec descreve uma única feature coesa (atomicidade)
- [ ] É possível escrever teste automatizado baseado só na spec (testabilidade)
- [ ] Não há instruções conflitantes entre si ou com o `CLAUDE.md`
- [ ] Nenhum termo ambíguo que o agente possa interpretar de formas diferentes
- [ ] Spec de fase de pipeline PTP: requisitos não funcionais marcados como `aplica` ou `não aplica (motivo)`, conforme a tabela de `pipelines/ptp-checklists.md` (seção 1) do plugin

---

## Resultado da Revisão

Este é o formato único de saída; commands e agentes apontam para cá. A revisão entrega:

- **Sumário** curto do estado da spec, com status SCOPE (✅ presente · ⚠️ parcial ou vago · ❌ ausente) por critério
- **Gaps**, do mais crítico ao menos crítico (por trilha, quando houver mais de uma), cada um com o impacto na implementação
- **Riscos** com mitigação sugerida
- **Sugestões** acionáveis ligadas a cada gap (o quê, onde, por quê)

A revisão não reescreve nem repete a spec, e nenhum gap é omitido por concisão.

---

## Regras de Comportamento

1. **Leia o `CLAUDE.md` antes de avaliar.** Ele é a fonte de verdade sobre contexto global.
2. **Não invente contexto.** Se algo não está na spec nem no `CLAUDE.md`, aponte como gap.
3. **Seja específico nos gaps.** "Falta definir o comportamento quando a lista estiver vazia" é melhor que "falta detalhe".
4. **Nas sugestões, preserve a intenção original.** Melhorar, não redesenhar.
5. **Use o idioma do autor.** Português quando o usuário escrever em português; inglês quando escrever em inglês.
6. **Não adicione requisitos não-funcionais** (performance, segurança, escalabilidade) a menos que o usuário os tenha mencionado. Exceção: a tabela fixa de requisitos não funcionais de uma spec de fase de pipeline PTP, cobrada no checklist acima.
7. **Seja direto.** O usuário quer feedback útil: sem elogios genéricos.
