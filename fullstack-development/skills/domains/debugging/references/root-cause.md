# Causa Raiz — Protocolo Detalhado

Detalhamento do método de diagnóstico. Resumo e ponteiros ficam no `SKILL.md`.

## Protocolo passo a passo

1. **Congelar o defeito.** Registrar por escrito, antes de investigar: sintoma exato (mensagem
   literal, código de status, valor incorreto), passos de reprodução, esperado × observado,
   ambiente e versão. Esse registro é a linha de base contra a qual toda hipótese é testada.
2. **Reproduzir localmente.** Recriar a falha no ambiente de trabalho. Se só reproduz em
   produção, tornar o ambiente local mais parecido (mesmos dados, mesma config, mesma versão de
   runtime) até reproduzir — ou instrumentar produção com log/trace suficiente para observar o
   estado no instante da falha.
3. **Minimizar o caso.** Remover partes do input, do fluxo e da config até que qualquer remoção
   adicional faça a falha sumir. O que resta é a superfície mínima.
4. **Mapear o caminho de execução.** Do ponto de entrada até o ponto onde o sintoma aparece,
   listar as funções/camadas atravessadas. As hipóteses vivem nesse caminho.
5. **Enumerar hipóteses.** Para cada ponto do caminho, "o que aqui poderia produzir esse
   sintoma?". Incluir hipóteses sobre dados (input inesperado), estado (valor residual, cache),
   ambiente (versão, permissão) e concorrência.
6. **Ordenar e refutar.** Testar primeiro a hipótese que mais reduz o espaço de busca. Para cada
   uma, produzir evidência que a confirma ou derruba: `print`/log de um valor, teste unitário
   pontual, `git blame`, execução com um fator alterado.
7. **Explicar o mecanismo.** Ao restar uma hipótese, articular a cadeia causal completa: "o campo
   X chega `null` porque o parser Y ignora a chave Z quando o payload usa o formato W; três
   camadas adiante, `a.b()` estoura porque assume X preenchido". Se não é possível narrar a
   cadeia, a causa raiz ainda não foi encontrada.
8. **Verificar amplitude.** `grep` pelo mesmo padrão em todo o código: a condição que causou o
   defeito quase nunca existe num único lugar.

## Checklist — bug que não reproduz

Quando a falha é relatada mas não dispara sob demanda:

- [ ] **Dados.** O caso real usa dados que o teste não tem? Registro específico, volume, valores
      nulos/extremos, encoding, tamanho. Obter uma cópia (anonimizada) do dado que falha.
- [ ] **Timing / ordem.** Só falha sob carga, em horário específico, ou depois de outra operação?
      Aponta para race, cache, expiração de sessão/token, job agendado.
- [ ] **Estado acumulado.** Falha só na segunda execução, ou após N operações? Estado global,
      conexão não liberada, pool exaurido, memória, arquivo temporário.
- [ ] **Ambiente.** Versão de runtime, SO, locale, timezone, variáveis de ambiente, feature flag,
      config por ambiente. Comparar o ambiente que falha com o que não falha, item a item.
- [ ] **Concorrência.** Reproduz ao rodar a operação em paralelo (2+ requisições simultâneas no
      mesmo recurso)? Ferramentas de stress local ajudam a forçar a janela.
- [ ] **Permissão / contexto de usuário.** Falha só para um perfil, tenant ou nível de acesso?
- [ ] **Rede.** Latência, timeout, DNS, proxy, TLS, serviço externo intermitente. Simular
      latência e falha de rede localmente.
- [ ] **Observabilidade.** Se nada acima reproduz, subir o nível de log no caminho suspeito e
      aguardar a próxima ocorrência com o estado capturado — ver `domains/observability`.

## `git bisect`

Localiza o commit que introduziu uma regressão por busca binária no histórico.

```bash
git bisect start
git bisect bad                 # HEAD (ou um commit) tem o defeito
git bisect good v1.4.0         # este commit/tag comprovadamente não tem
# git marca um commit no meio — testar e classificar:
git bisect good                # ou: git bisect bad
# repetir até o git apontar "<sha> is the first bad commit"
git bisect reset               # volta ao estado original
```

Automatizado — o script deve sair com `0` para "good" e de `1` a `127` (exceto `125`) para "bad";
qualquer outro código aborta a bissecção (um `exit(-1)` vira `255` e aborta):

```bash
git bisect start HEAD v1.4.0
git bisect run ./scripts/repro-bug.sh
```

Boas práticas:

- O script de `bisect run` deve ser determinístico e rápido; se um commit não compila, sair com
  `125` para que o `git` o pule
- Reduzir o intervalo antes de começar: quanto mais próximo o "good" conhecido, menos passos
- Em repositório com merges, `git bisect` já lida com o grafo — não é preciso linearizar. Se a
  branch mergeada tinha commits quebrados ou que não compilam, `git bisect start --first-parent`
  (Git 2.29+) segue só o primeiro pai e aponta o merge como introdutor
- Commit que não dá para testar na mão: `git bisect skip` (aceita intervalo, ex.: `v2.5..v2.6`);
  se o pulado for vizinho do culpado, o `git` não consegue apontar qual dos dois é o primeiro ruim
- Classificou um commit errado: salvar `git bisect log` num arquivo, apagar a linha errada,
  `git bisect reset` e `git bisect replay <arquivo>`
- Mudança que não é defeito (ex.: ficou lento): `git bisect start --term-old rapido --term-new
  lento` e classificar com `git bisect rapido` / `git bisect lento`

## Teste intermitente (flaky)

Teste que às vezes passa e às vezes falha quase sempre depende de ordem, estado compartilhado,
tempo ou recurso externo. Antes de formular hipótese, transformar a intermitência num caso
repetível:

1. **Repetir o teste isolado** muitas vezes. Se falhar sozinho, a causa está nele (tempo, rede,
   concorrência interna); se só falha com a suíte, a causa é ordem ou estado vazado de outro teste.
2. **Rodar a suíte em ordem aleatória** e guardar a semente da execução que falhou — repetir com a
   mesma semente reproduz a mesma ordem.
3. **Reduzir a ordem:** com a semente que falha, cortar testes da execução até sobrar o par (ou
   grupo) mínimo que dispara a falha — o teste que vaza estado é o que roda antes.

| Runner | Repetir | Ordem aleatória (semente reportada) | Reusar a semente |
|---|---|---|---|
| Go | `go test -run TestX -count=100` | `go test -shuffle=on ./...` | `go test -shuffle=<semente> ./...` |
| Node.js (26.1+) | — | `node --test --test-randomize` | `node --test --test-random-seed=<semente>` |
| PHPUnit | — | `phpunit --order-by=random` | `phpunit --order-by=random --random-order-seed=<semente>` |

No Go, a semente sai na linha `-test.shuffle <semente>` da saída com `-v` ou quando a execução
falha. No Node.js, `--test-randomize` e `--test-random-seed` não combinam com `--watch`. No PHPUnit,
`--order-by=defects,random` roda primeiro os testes que falharam na execução anterior. Em runners
sem opção nativa, repetir em laço e variar a ordem por seleção de arquivos; sintaxe e plugins de
cada linguagem ficam nos `references/testing.md` das skills de linguagem.

## Erros de diagnóstico a evitar

Os antipadrões de método (parar na primeira hipótese plausível, corrigir onde o erro estoura em
vez de onde nasce, mexer em vários fatores de uma vez, aceitar "sumiu" sem explicar a causa,
confundir a mensagem de erro com a causa) estão nos **Princípios Fundamentais** e na **Fase 4** do
`SKILL.md`. Específicos deste protocolo:

- **Ignorar a amplitude** — corrigir uma ocorrência e deixar as outras que o `grep` do passo 8
  encontraria
- **Encerrar sem o passo 7** — parar quando o sintoma some, sem conseguir narrar a cadeia causal
  completa do início ao fim
