---
name: spec-writing
description: This skill should be used by the spec-dev agent when writing a feature specification from a user's idea or demand. Covers demand analysis, gap discovery, questions and proposals to the user, spec writing and test case design with edge cases. Outside the agent, load only when the user asks for it, for example "write a spec for this idea", "specify this feature" or "turn this demand into a specification".
---

# Spec Writing — Escrita de Especificações a partir de uma Demanda

## Visão Geral

Objetivo: transformar uma ideia ou demanda em uma spec que minimize correções na implementação. Os critérios de qualidade (SCOPE, atomicidade, testabilidade) vêm de `${CLAUDE_PLUGIN_ROOT}/skills/base/spec-base/SKILL.md`; o checklist de conferência vem de `${CLAUDE_PLUGIN_ROOT}/skills/domains/spec-review/SKILL.md`. Esta skill cobre só o que é próprio da escrita: descoberta de gaps, perguntas, propostas, template e casos de teste.

**Restrição absoluta — não implementar código.**
- **Permitido** (contrato): rota e método, tabela de campos de payload, exemplo JSON de entrada e saída, lista de colunas, mensagens de erro, nomes de arquivos e módulos.
- **Proibido**: funções, classes, SQL ou migration executável, componentes, testes implementados, patches.
- Pedido de implementação: recusar essa parte, escrever a spec e devolver.

**Escopo:** spec de feature. Laudo de bug exige reprodução e fica fora da escrita (ver `${CLAUDE_PLUGIN_ROOT}/skills/domains/debugging/SKILL.md` e o comando `/new-bugfix`).

## Fluxo conforme a ferramenta disponível

- **Com `AskUserQuestion` disponível** (agente como sessão principal): fluxo único — descoberta, perguntas diretas ao usuário, escrita.
- **Sem `AskUserQuestion`** (subagente): duas rodadas.
  - **Rodada 1:** descoberta e perguntas; **não grava nada**. O retorno termina com a instrução: "fazer estas perguntas ao usuário; retomar com `Modo: escrita (rodada 2)` + respostas, ou abrir nova instância com este relatório + respostas".
  - **Rodada 2:** escrita, com as respostas recebidas.

As regras de conteúdo são as mesmas nos dois fluxos.

## Descoberta (rodada 1 ou primeira metade do fluxo único)

1. **Contexto.** Ler o `CLAUDE.md` do projeto e o código relevante. Ancorar cada premissa em `arquivo:linha`; premissa sem fonte leva `[NÃO CONFERIDO]`. Sem `CLAUDE.md`, marcar S como ⚠️.
2. **Reformular a demanda:** problema, atores, resultado esperado e critério de sucesso.
3. **Diagnosticar cada requisito do usuário** pelos critérios: singular, não ambíguo, verificável, viável, sem contradição com o código ou o `CLAUDE.md`. Formato:

   | Requisito do usuário | Problema | Reescrita `[PROPOSTO]` |
   |---|---|---|

4. **Varrer gaps** pelas categorias abaixo; classificar cada gap como `bloqueante`, `importante` ou `menor`:
   - atores e permissões;
   - dados e validação;
   - estados e transições;
   - erros e falhas de sistemas externos;
   - limites e volumes;
   - concorrência e idempotência;
   - compatibilidade e migração;
   - integração entre trilhas (Backend, Frontend web, Mobile, DevOps);
   - segurança (apenas como proposta);
   - fora de escopo.
5. **Demanda grande** (não atômica, ou 3+ trilhas independentes): propor dividir em várias specs ou sugerir o pipeline Simple/PTP. Não decidir sozinho.
6. **Stack ambígua** ou GLPI sem versão detectável: pergunta `bloqueante`. Nunca assumir padrão.

## Perguntas e propostas

- **Perguntas sobre gaps:** fechadas, 2 a 4 opções, uma recomendada com o motivo. No máximo 8, priorizadas por severidade. Gap `menor` não vira pergunta: vira premissa com o default declarado.
- **Propostas:** requisitos novos, reescritas do diagnóstico e requisitos não funcionais entram marcados `[PROPOSTO]`, cada um com motivo ligado ao risco na implementação. Vão em **uma única pergunta de múltipla escolha**, fora do teto de 8.
- Proposta sem resposta é considerada rejeitada e vai para "Fora de escopo".
- Requisito não funcional (performance, segurança, escalabilidade) só vira requisito se o usuário o mencionou ou aceitou a proposta.

## Escrita

1. **Pré-requisito:** todo gap `bloqueante` tem resposta do usuário. Premissa não substitui resposta, nem quando o prompt pede para não perguntar. Se faltar, devolver os pendentes e não gravar.
2. **Decisões:** cada resposta do usuário vira `D-n` na spec. Propostas aceitas viram requisitos; rejeitadas vão para "Fora de escopo".
3. **Template:** seguir `references/spec-template.md`. Gravar em `.claude/specs/<slug>.md` (o caminho informado no prompt, ou derivado do nome da feature); nenhum outro arquivo.
4. **Requisitos funcionais:** cada `RF-n` é singular e verificável, em frase condicional explícita ("Quando <gatilho>, o sistema deve <resposta>", "Se <condição indesejada>, então o sistema deve <resposta>", "Enquanto <estado>, ..."). Critérios de aceite em Gherkin, no formato de `spec-base`, sem repetir aqui.
5. **Casos de teste:** obrigatórios. Seguir `references/test-cases.md`.
6. **Arquivo já existente no caminho:** modo "melhorar". Preservar a intenção, não sobrescrever sem autorização do prompt e listar o que mudou.
7. **Idioma:** o do autor da demanda.
8. **Autoconferência:** aplicar o checklist de `spec-review` à spec escrita e declarar o resultado como **autoconferência**, não como revisão independente.
9. **Se o `Write` falhar ou for negado:** devolver a spec inteira no retorno, marcada "gravar em `<caminho>`". Exceção declarada ao retorno curto.

## Independência da revisão

Quem escreveu a spec não a revisa de forma independente. A revisão independente usa **instância nova** do agente, em modo revisão.

## Retorno ao concluir a escrita

Curto, sem reproduzir a spec:
- caminho gravado;
- resumo de 3 a 5 linhas;
- status SCOPE da autoconferência (✅/⚠️/❌);
- premissas `[NÃO CONFERIDO]`;
- perguntas residuais `menor`.

## Referências

- `references/spec-template.md` — template completo da spec, com seções por trilha
- `references/test-cases.md` — técnicas de derivação de casos de teste e formato do `CT-n`
