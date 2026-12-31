# fullstack-development Plugin — Contexto Local

Plugin Claude Code modular para desenvolvimento fullstack. O plugin contém uma forte política de progressive disclosure, com foco em economia de tokens para evitar o carregamento de SKILLs que não fazem parte do contexto do projeto.

## Instalação e Teste

```bash
# Instalar localmente para testar (executar a partir da raiz do plugin — diretório que contém .claude-plugin/)
cc --plugin-dir .

# Verificar agentes carregados
/agents

# Testar agente (só por pedido explícito, ex.: devops-cicd)
# "Use o agente devops-cicd para criar o pipeline de CI/CD desta aplicação"

# Testar commands disponíveis
/fullstack-development:review-spec
/fullstack-development:new-feature
/fullstack-development:release-review

# Testar o revisor de segurança (só por pedido explícito)
# "Use o agente security-reviewer para auditar a release v0.7.2..HEAD"
```

## Estrutura do Plugin

```
.claude-plugin/plugin.json     ← manifesto (nome: fullstack-development)
agents/                        ← 6 agentes: spec-dev, security-reviewer, backend-dev, frontend-dev, devops-cicd, mobile-dev
skills/
  fullstack-router/            ← skill registrada (nível único); índice das demais 52
  pipeline-router/             ← segunda skill registrada: encaminha "use o pipeline PTP/Simple" para os comandos (ver Pipelines)
  base/                        ← 1 skill base por agente (inclui mobile-base)
  domains/                     ← 24 skills de domínio (glpi-10, glpi-11 e glpi-12 têm 4 sub-skills cada; mobile tem 3)
  languages/                   ← 11 skills de linguagem
commands/                      ← 6 slash commands (inclui pipeline-ptp e pipeline-simple)
pipelines/                     ← definições dos pipelines PTP e Simple, lidas por caminho pelos comandos (ver Pipelines)
hooks/                         ← SessionStart (detecta stack), PreToolUse/Read (libera leitura de skills e pipelines), PreToolUse/PostToolUse em Write|Edit|MultiEdit (só com pipeline ativo); prompt-skills.sh é opcional e não registrado
scripts/validate-router.sh     ← confere a tabela do router contra os SKILL.md em disco
scripts/check-assertions.sh    ← varredura de fechamento de fase: assertivas e skips dos testes contra a linha de base
scripts/check-proofs.sh        ← confere que todo critério de aceite tem linha `Prova:`
scripts/check-premises.sh      ← confere que a spec da fase tem a seção `Premissas verificadas` preenchida
evals/                         ← casos de `claude plugin eval` para medir o disparo do router
```

## Versão e Release

- Versão do plugin em `.claude-plugin/plugin.json`; cada release bumpa a versão e adiciona uma entrada em `CHANGELOG.md` (formato Keep a Changelog) + link de release no rodapé.
- **Versionamento centralizado no `plugin.json`** — os `SKILL.md` **não** carregam campo `version:` no frontmatter (apenas `name` + `description`). Decisão tomada para simplificar releases e eliminar o drift de versões entre skills.
- Auditar tamanho dos corpos: `find skills -name SKILL.md -exec wc -w {} \;` (alvo ~1.500–2.000 palavras; ver política de progressive disclosure em Decisões de Design).
- Após adicionar, remover ou renomear uma skill: atualizar a tabela de `skills/fullstack-router/SKILL.md` e rodar `bash scripts/validate-router.sh` (deve acusar 0 divergências; a tabela é fonte duplicada e deriva se não for conferida).
- Medir o disparo do router: `claude plugin eval . --runs 3 -j 4 --ablation none --no-publish --trust-plugin` (os resultados ficam em `evals/results/`, ignorado pelo git).
- Validar ponteiros após editar skills: todo `references/*` citado em SKILL.md deve existir (atenção: sub-skills GLPI usam a forma `../references/` para apontar para `domains/glpi-10/references/`, `domains/glpi-11/references/` ou `domains/glpi-12/references/`, conforme a árvore).

## Agentes e Gatilhos

Planejamento e implementação rodam na conversa principal. Os agentes só entram **por pedido explícito** do usuário; a `description` de todos é uma linha curta, sem blocos `<example>`, para não induzir o auto-disparo.

| Agente | Quando usar | Modelo | Tools | Color |
|--------|-------------|--------|-------|-------|
| `spec-dev` | Dois modos: **escrita** de spec a partir de uma demanda (opcional no `/new-feature`, Fase 2, ou pedido explícito; também como agente principal via `claude --agent`) e **revisão** independente de spec/laudo (sugerida por `/new-feature` e `/new-bugfix`). Não implementa código; só grava em `.claude/specs/` no modo escrita e usa `Bash` só para leitura (restrições por instrução) | `inherit` | todas (herdadas) | blue |
| `security-reviewer` | Auditoria de segurança independente da release (sugerida ao final de `/release-review`) ou pedido explícito; não deve gravar arquivos (restrição por instrução); `Bash` para git de leitura e scanners já instalados | `inherit` | Read, Grep, Glob, Bash, WebSearch, WebFetch | red |
| `backend-dev` | Somente se o usuário pedir: "use o agente backend-dev" | `inherit` | todas (herdadas) | green |
| `frontend-dev` | Somente se o usuário pedir: "use o agente frontend-dev" | `inherit` | todas (herdadas) | cyan |
| `devops-cicd` | Somente se o usuário pedir: "use o agente devops-cicd" | `inherit` | todas (herdadas) | yellow |
| `mobile-dev` | Somente se o usuário pedir: "use o agente mobile-dev" | `inherit` | todas (herdadas) | magenta |

**Agente como sessão principal (`claude --agent fullstack-development:<agente>`):** com `tools:` no frontmatter, a lista passa a valer para a sessão inteira e ela perde Skill, SendMessage, ToolSearch, Agent, AskUserQuestion etc. Por isso `spec-dev` e os agentes `*-dev`/`devops-cicd` **não declaram `tools:`** e herdam todas as ferramentas (e as MCP); os limites de papel (onde gravar, `Bash` só de leitura no `spec-dev`, nada de alterar arquivo por `Bash`) valem por instrução. Trade-off: o prompt do subagente fica maior, mitigado pelas ferramentas adiadas (ToolSearch). Agentes de plugin não aceitam `permissionMode`, `hooks` nem `mcpServers` no frontmatter: o modo de permissão vem do `--permission-mode` da CLI. Verificado em 2026-11-26 (`claude -p`): sob `--agent` a sessão passa a ter Skill, Agent, SendMessage, ToolSearch e WebSearch; `${CLAUDE_PLUGIN_ROOT}` chega expandido no corpo do agente; um subagente `spec-dev` não recebe `AskUserQuestion`, e por isso a detecção de fluxo do `spec-dev` por presença da ferramenta foi mantida. O `security-reviewer` mantém `tools:` restrito, por ser só subagente de contexto limpo.

Todo prompt de delegação traz a stack detectada, os caminhos exatos das skills, o escopo e o formato de saída esperado; os agentes usam essas skills e não redetectam a stack. O retorno é resumo e lista de arquivos, sem reproduzir código ou spec.

## Organização das Skills

- **Base** (`skills/base/`): carregadas automaticamente por cada agente ao iniciar (inclui `devops-base` e `mobile-base`)
- **Domínio** (`skills/domains/`): `spec-review`, `spec-writing`, `api-rest`, `database`, `security`, `debugging`, `forms`, `glpi-10`, `glpi-11`, `glpi-12`, `ui-components`, `user-experience`, `ci-cd`, `containers`, `podman`, `kubernetes`, `openshift`, `azure-devops`, `iac`, `observability`, `devsecops`, `android-architecture`, `room`, `jetpack-compose`, `flutter`
  - `glpi-10`, `glpi-11` e `glpi-12` têm sub-skills aninhadas em `skills/domains/glpi-10/`, `skills/domains/glpi-11/` e `skills/domains/glpi-12/`, respectivamente: `ajax-handlers`, `form-templates`, `plugin-creation`, `vue` em cada uma — três árvores paralelas completas, carregadas de forma mutuamente exclusiva conforme a versão-alvo detectada
- **Linguagem** (`skills/languages/`): `python`, `php`, `javascript`, `nodejs`, `golang`, `vue`, `twig`, `html`, `kotlin`, `gradle`, `dart`

## Padrão de Carregamento de Skills

**Conversa principal e comandos:** apenas `fullstack-router` é registrada (descrição curta, ~130 tokens por turno). Ela traz a detecção de stack/versão, a precedência e a tabela `skill | quando carregar | caminho` das 52 skills; o modelo lê os `SKILL.md` aplicáveis com `Read`, sob demanda. O hook `SessionStart` (`startup|resume|clear|compact`) detecta a stack por arquivos do projeto e injeta uma linha factual com a stack e as skills aplicáveis — reinjetada após compactação, já que arquivos lidos por `Read` não são reanexados pelo auto-compact. O hook `PreToolUse` com matcher `Read` aprova somente leituras de `.md` dentro de `skills/` do próprio plugin, evitando prompt de permissão para um diretório fora do projeto. Os comandos `new-feature` e `new-bugfix` leem o router por caminho (não têm `Skill` em `allowed-tools`).

**Agentes:** cada agente instrui explicitamente quais skills carregar via `${CLAUDE_PLUGIN_ROOT}`, a menos que o prompt de delegação já traga a stack e os caminhos das skills:

```
${CLAUDE_PLUGIN_ROOT}/skills/base/<agente>-base/SKILL.md        ← sempre
${CLAUDE_PLUGIN_ROOT}/skills/domains/<dominio>/SKILL.md          ← conforme contexto
${CLAUDE_PLUGIN_ROOT}/skills/languages/<linguagem>/SKILL.md      ← conforme stack
```

## Precedência de Carregamento de Skills

Quando múltiplas skills são candidatas, a ordem de prioridade é: **GLPI > Languages > Domains**. Skills de domínio GLPI têm precedência sobre skills de linguagem, que têm precedência sobre domínios genéricos. "GLPI" aqui significa a árvore da versão detectada (`glpi-10`, `glpi-11` ou `glpi-12`) — nunca mais de uma simultaneamente, exceto em tarefa explícita de migração (10→11 ou 11→12), onde a árvore de destino é autoritativa e a de origem serve apenas de referência do código-fonte. O salto 10→12 direto não é suportado — a migração passa obrigatoriamente pelo 11.

> O conjunto mobile (`mobile-base`, `kotlin`, `gradle`, `dart`, `android-architecture`, `room`, `jetpack-compose`, `flutter`) está **fora deste conflito de precedência**: não há sub-skills GLPI mobile, portanto a regra GLPI > Languages > Domains não se aplica a projetos exclusivamente mobile.

As skills de plataforma do domínio devops (`openshift`, `azure-devops`) **complementam** as genéricas, não as substituem: ao detectar OpenShift, carregar `kubernetes` + `openshift` (+ `containers` se houver build de imagem); ao detectar Azure DevOps, carregar `ci-cd` + `azure-devops`. As específicas trazem só as diferenças da plataforma.

### Sobreposições intencionais das skills GLPI (não deduplicar)

- `glpi-10/ajax-handlers`, `glpi-11/ajax-handlers` e `glpi-12/ajax-handlers`: envelope `{success, code, message, errors}` sobrepõe deliberadamente o RFC 9457 de `api-rest` (handlers/controllers são endpoints internos). Válido nas três versões.
- `glpi-10/form-templates`, `glpi-11/form-templates` e `glpi-12/form-templates`: asterisco `<span class="required">*</span>` prevalece sobre o markup `aria-hidden`+`sr-only` de `domains/forms`. Válido nas três versões.
- Sub-skills GLPI disparam pela própria description, sem garantia da skill pai ou das genéricas em contexto — não remover conteúdo apostando que outra skill estará carregada; usar ponteiro explícito.

### Assimetrias intencionais do conjunto GLPI

- **`glpi-10`, `glpi-11` e `glpi-12` são árvores paralelas completas e deliberadamente duplicadas**, não uma skill compartilhada com variantes — decisão tomada para eliminar o risco de o agente aplicar padrão de uma versão em projeto de outra (ex.: `include inc/includes.php` num plugin GLPI 11+, `$DB->doQuery()` sem query builder num plugin GLPI 10, ou `csrf_token()` num plugin GLPI 12). O custo é a paridade tripla: `form-templates` fica ~95% idêntico entre as três e `glpi-12` deriva de `glpi-11` por deltas (`glpi-12/SKILL.md` só cobre as diferenças 11→12). Correções de conteúdo comum devem ser replicadas manualmente nas três árvores; auditar paridade estrutural com `diff <(cd skills/domains/glpi-11 && find . -type f|sort) <(cd skills/domains/glpi-12 && find . -type f|sort)` (deve acusar só o nome do arquivo de migração).
- **Contrato de detecção de versão:** cada `description` de `glpi-10`/`glpi-11`/`glpi-12` (pai e sub-skills) lista indícios de projeto (`setup.php`, `requirements.glpi.min`, `public/`, `#[Route]`, `$DB->doQuery`/`queryOrDie`, `csrf_compliant`, presença/ausência de `csrf_token()`/`_glpi_csrf_token`, `Glpi\Toolbox\HttpClient`) e menção explícita do usuário. Sem indício em nenhuma direção, o agente **pergunta** qual versão antes de gerar código — nenhuma das três assume um default.
- **Migrações vivem como reference dentro da árvore de destino:** `glpi-11/references/migration-10-to-11.md` e `glpi-12/references/migration-11-to-12.md`, não como skills separadas — migrar *para* uma versão já implica que aquela árvore é a autoritativa a carregar. Não há migração 10→12.
- **`glpi-12` foi conferida contra o GLPI 12.0.0 GA** (2026-10-07), a partir do código-fonte do core. Não há documentação oficial de plugins para o 12; onde o código diverge do `CHANGELOG.md` do GLPI, vale o código.
- **`name` das sub-skills GLPI é prefixado com a versão** (`glpi-12-vue` no diretório `vue`, etc.), quebrando de propósito a convenção "name = diretório": as três árvores têm sub-skills homônimas e precisam de `name` único, e os agentes carregam essas skills por caminho explícito (`${CLAUDE_PLUGIN_ROOT}/...`), não por auto-discovery. Não reabrir esse ponto em auditorias.
- **Vue por core GLPI** (apurado no código-fonte em 2026-09-07 para o 11.0.8 e em 2026-10-07 para o 12.0.0 GA): GLPI 11.0.8 empacota Vue **3.5.35** e GLPI 12.0.0 **3.5.43**, ambos expostos com namespace completo em `window._vue` — todas as APIs de reatividade/componentes/composição do Vue 3.5 se aplicam, mas **Pinia e Vue Router não vêm do core**. O GLPI 10 **não traz Vue no core**: o plugin embarca o próprio `vue.global.prod.js`, com piso **≥ 3.5.0** recomendado; o global build não tem compilação SFC, logo `<script setup>` e as macros `define*` não valem lá. 

### Assimetrias intencionais do conjunto devops

- **GitHub Actions/GitLab CI ficam inline em `ci-cd`**, enquanto **Azure DevOps é skill separada** (`azure-devops`). Não é inconsistência: GitHub/GitLab cabem como exemplo curto do conceito; o Azure DevOps tem modelo próprio rico (environments, service connections, variable groups, deployment jobs) que não cabe inline. Mesma lógica de `openshift` sobre `kubernetes`.
- **`security` (app) e `devsecops` (pipeline/infra) são distintas por audiência:** o `backend-dev` carrega `security` (OWASP Top 10:2025, XSS, CSRF, JWT, supply chain da aplicação, segurança de LLM — segurança de aplicação web/API); o `devops-cicd` carrega `devsecops` (SAST/SCA/DAST no pipeline, IaC/image scanning, SBOM/cosign, OIDC, supply chain do pipeline). Elas se referenciam mutuamente. A cadeia de suprimentos aparece nas duas por ângulos distintos — `security` cobre as dependências da aplicação (A03:2025), `devsecops` cobre a proteção do caminho de entrega.
- **Eixo imagem → runtime → orquestração → plataforma:** `containers` cobre só a imagem OCI (Containerfile/Dockerfile, runtime-agnóstica); `podman` cobre execução em host único via Quadlet/systemd; `kubernetes` cobre orquestração em cluster (workloads, probes, Gateway API, Helm/Kustomize); `openshift` complementa `kubernetes` com as particularidades da plataforma (SCC, Route, S2I). Cada camada soma a anterior — `containers` soma a `podman` ou `kubernetes` quando a tarefa também envolve execução/deploy; quando a demanda for exclusivamente a imagem (Containerfile/Dockerfile), carregar apenas `containers`.
- **`podman` e `kubernetes` são mutuamente exclusivos por contexto** (mesma lógica de Compose × Flutter no conjunto mobile): um host único gerenciado por systemd **ou** um cluster orquestrado — nunca carregar as duas ao mesmo tempo.

### Assimetrias intencionais do conjunto mobile

- **`android-architecture` e `jetpack-compose` são distintas por camada:** `android-architecture` cobre a camada de dados e domínio (ViewModel, Hilt, Navigation, Repository); `jetpack-compose` cobre exclusivamente a camada de UI (composables, state, Modifier, listas lazy). Carregar ambas em tarefas de tela Android.
- **`flutter` cobre widgets + estado + navegação**, enquanto `dart` (linguagem) cobre null safety, async, Streams e idioms. Compose e Flutter são **mutuamente exclusivos por contexto** — nunca carregar ambos ao mesmo tempo.
- **`room` é separada de `android-architecture`** (extraída em dez/2026, quando a referência de Room passou de ~180 linhas com a chegada do Room 3): `room` cobre o banco local (entities, DAOs, setup, migrações, Room 3 × 2.x, testes de DAO); `android-architecture` cobre o Repository que consome os DAOs e o provimento do banco via Hilt, e só aponta para `room`. Carregar as duas quando a tarefa tocar o Repository e o banco. `domains/database` segue sendo a skill de modelagem relacional genérica; `room` é específica da biblioteca.

### Assimetrias intencionais do conjunto JavaScript/Node

- **`javascript` cobre a sintaxe da linguagem** (ES6+, async/await, classes, DOM) para backend e frontend no mesmo arquivo; **`nodejs` cobre exclusivamente o runtime** (ESM/resolução de módulos, APIs `node:`, type stripping de TypeScript, test runner nativo, permission model, npm/supply chain, deploy). Divisão análoga a `containers`/`podman`/`kubernetes` no conjunto devops: cada skill soma a camada anterior, não a substitui.
- **Carregar as duas juntas em projeto Node** — `nodejs` pressupõe a sintaxe de `javascript` já carregada e não a repete; código Node gerado só com `javascript` carregada fica sem orientação de runtime (ESM, graceful shutdown, `node:test`).
- **Vue/frontend continuam carregando só `javascript`** — `nodejs` não se aplica a código que roda no browser.

### Assimetrias intencionais de `domains/debugging`

- **`debugging` cobre o método de diagnóstico** (reprodução determinística, hipótese/refutação, bissecção, leitura de evidência, classes recorrentes de defeito, correção mínima × estrutural, teste de regressão), transversal a todas as linguagens e stacks. É a skill sempre carregada pelo command `new-bugfix` (Fase 1), análoga ao papel de `spec-base` no `review-spec`.
- **Fronteira com `domains/observability`:** `observability` é a fonte autoritativa de **como produzir** os sinais (logs estruturados, traces, métricas); `debugging` apenas **os consome** para localizar a causa. Não duplicar instrumentação em `debugging`.
- **Fronteira com `languages/*/references/testing.md`:** `debugging` cobre *o que* testar e em que nível da pirâmide; a sintaxe e o runner de cada linguagem continuam nos `references/testing.md` de `python`/`php`/`golang`/`nodejs`, apontados por `debugging/references/regression-tests.md` via `../../../languages/`. Não há `domains/testing` — seria fragmentação prematura (ver gatilho de split abaixo).
- **Fronteira com `domains/security`:** vulnerabilidade é uma classe de defeito, mas seu diagnóstico e mitigação seguem `security` (OWASP Top 10:2025); `debugging` só a cita como classe.
- **Precedência:** entra como domínio genérico — `GLPI > Languages > Domains` aplica-se, `debugging` fica no último nível.

### Assimetrias intencionais de `domains/spec-writing`

- **`spec-writing` cobre a escrita de spec a partir de uma demanda** (descoberta de gaps, perguntas, propostas, template e desenho de casos de teste no nível da spec); só o modo escrita do `spec-dev` a carrega. Na conversa principal, só quando o usuário pedir.
- **Fronteira com `spec-base` e `spec-review`:** critérios de qualidade e Gherkin ficam em `spec-base`, o checklist de revisão em `spec-review`; `spec-writing` só aponta para eles. Em `spec-writing` o requisito não funcional entra apenas como proposta aceita pelo usuário, e a regra 6 de `spec-review` segue valendo na revisão.
- **Fronteira de testes:** `spec-writing/references/test-cases.md` cobre *o quê* testar no nível da spec; regressão de bug fica em `debugging`; sintaxe e runner em `languages/*/references/testing.md`. Não há `domains/testing`.

### Gatilhos de split futuro (evitar fragmentação prematura)

Manter unido até o conteúdo amadurecer; extrair quando:
- **`gateway-api`** ← separar de `kubernetes` se a seção de rede/exposição crescer além do essencial (roteamento avançado, TLS multi-domínio, service mesh).
- **`helm`** ← separar de `kubernetes` se o empacotamento via Helm ganhar profundidade equivalente à de `azure-devops` (templating avançado, hooks, subcharts, testes de chart).
- **`gitops`** ← separar de `iac` se ArgoCD/Flux crescer (App-of-apps, ApplicationSets, progressive sync, multi-cluster).
- **`github-actions`** ← extrair de `ci-cd` se ganhar profundidade equivalente à de `azure-devops` (reusable workflows, OIDC, matrix, environments).
- **`flutter-state`** ← separar de `flutter` se a seção de gerenciamento de estado (Provider/Riverpod/BLoC) crescer e precisar de skill própria como `azure-devops`.
- **`typescript`** ← separar de `nodejs` se a seção de type stripping/`tsconfig.json` crescer além do essencial (hoje cabe em §TypeScript Nativo + `references/typescript-runtime.md`); relevante também se TypeScript passar a ser usado fora do runtime Node (ex.: build para frontend).
- **`ai-security`** ← extrair de `domains/security` se `references/llm-security.md` (OWASP Top 10 for LLM Applications) crescer além do essencial — RAG, agentes/tool calling, guardrails, avaliação adversarial. Hoje cabe como reference único apontado pela §Segurança de Aplicações com LLM.
- **`php-migration`** ← extrair de `languages/php` se `references/migration-83-to-84.md` e `references/migration-84-to-85.md` crescerem a ponto de justificar skill própria (com gatilhos de detecção e checklist executável, à moda de `glpi-11/references/migration-10-to-11.md`). Hoje cabem como dois references sob demanda, apontados pela §Recursos por Versão do `SKILL.md`.
- **`python-migration`** ← extrair de `languages/python` se `references/migration-311-to-314.md` e `references/migration-314-to-315.md` crescerem a ponto de justificar skill própria (mesmo critério de `php-migration`). Hoje cabem como dois references sob demanda, apontados pela §Novidades do `SKILL.md`.
- **`python-concurrency`** ← extrair de `languages/python` se as seções de free-threading (PEP 779) e subinterpretadores (PEP 734) de `references/concurrency.md` crescerem além do essencial — thread-safety de estruturas compartilhadas, canais entre interpretadores, benchmarking do build `python3.14t`/`python3.15t`, estado de cobertura de wheels (incluindo `abi3t`). Hoje cabem como duas seções no fim de `concurrency.md`, ao lado do conteúdo de asyncio.
- **`testing`** ← separar de `domains/debugging` se a estratégia de testes (pirâmide, cobertura, test doubles, dados de teste, testes de contrato) crescer além do recorte "teste de regressão de bug" hoje em `debugging/references/regression-tests.md`. Gatilho natural: a criação de um command `/write-tests` com profundidade própria. Hoje o método transversal de testes vive só como Fase 6 de `debugging` + os `references/testing.md` por linguagem, mais o desenho de casos na spec em `spec-writing/references/test-cases.md`.

## Baselines das skills (situação de set/2026)

Versão-alvo de cada skill que acompanha um ecossistema externo. Atualizadas na 0.7.0.

| Skill | Baseline | Detecção de versão-alvo |
|---|---|---|
| `languages/python` | **3.14–3.15** (era 3.14 fixo; atualizada em nov/2026) | §"Detecção de Versão-Alvo" (`requires-python` → `.python-version`/ambiente → sintaxe → pergunta; sem confirmação, só o subconjunto comum); recursos por versão em `references/python31{4,5}-features.md` + guias `migration-311-to-314.md` e `migration-314-to-315.md`; `from __future__ import annotations` é anti-pattern (PEP 649) |
| `languages/php` | **8.3–8.5** (era 8.3 fixo) | §"Detecção de Versão-Alvo" (`composer.json` → ambiente → sintaxe → pergunta, sem default); recursos por versão em `references/php8{4,5}-features.md` + guias de migração |
| `languages/vue` | **3.5.x** (era ~3.3) | linha "Versões de referência" no `SKILL.md`; Vue 3.6 / Vapor Mode só como nota de horizonte (RC, não usar em produção) |
| `domains/security` (+ `devsecops`, `api-rest`) | **OWASP Top 10:2025** | SSRF absorvido em A01, supply chain promovida a A03, A10 nova; senhas no NIST SP 800-63B-4; rate limit em `RateLimit`/`RateLimit-Policy` |
| `languages/nodejs` / `languages/golang` | Node **26.x** / Go **1.27.x** | inalteradas desde a 0.6.0 |

## Pipelines (PTP e Simple)

Processos de desenvolvimento em fases, com estado em disco (`.pipelines/<slug>/` no projeto). Comandos: `/fullstack-development:pipeline-ptp` (trabalho grande, 3+ sessões) e `/fullstack-development:pipeline-simple` (1–2 sessões). Cada comando lê **inteiro** o arquivo correspondente em `pipelines/` (`ptp.md`, `simple.md`); `ptp-rationale.md` é só consulta e `ptp-checklists.md` é lido sob demanda (escrita das specs e homologação). Os arquivos de `pipelines/` não são skills: ficam fora da tabela do router e do `validate-router.sh`, e são lidos por caminho (o hook `PreToolUse/Read` aprova `skills/*.md` e `pipelines/*.md`).

**Enforcement (só com pipeline ativo, isto é, `PLAN.md` com `Portão: aprovado em AAAA-MM-DD` fora de `.pipelines/history/`; sem pipeline ativo os hooks saem em silêncio):**
- `hooks/pipeline-oracle-guard.sh` (`PreToolUse`): nega edição de arquivo de teste **existente** que reduz assertivas ou aumenta marcadores de skip, salvo caminho autorizado na linha `Enfraquecer oráculo` do `PLAN.md`. Cobre só `Write`/`Edit`/`MultiEdit`; `Bash` (`sed -i`, redirecionamento, `git checkout`) é risco residual aceito, compensado pela varredura de `scripts/check-assertions.sh` no fechamento de cada fase.
- `hooks/pipeline-fast-check.sh` (`PostToolUse`): checagem local rápida (`php -l`, `ast.parse` do Python, `node --check`, `gofmt -l`, `dart format`, `ktlint`, quando existirem) do arquivo editado; avisa uma vez por arquivo, em texto factual.
- `scripts/check-proofs.sh`: critério de aceite sem `Prova:` é falha; `--run` executa os comandos de prova (120 s por padrão; `limite: N s` após o comando, até 1800 s).
- `scripts/check-premises.sh`: spec de fase sem a seção `Premissas verificadas` preenchida é falha.
- `hooks/pipeline-common.sh` concentra detecção de pipeline ativo, contadores e padrões de arquivo de teste (PHP, Go, Python, JS/TS, Kotlin, Dart).

**Divergências declaradas das convenções acima:**
- **`Skill`, `AskUserQuestion` e `Agent` em `allowed-tools`** dos dois comandos de pipeline: a Etapa 1 é sempre assistida e pergunta por `AskUserQuestion`; o pipeline invoca `/code-review` e `/security-review` por `Skill` de forma explícita; `Agent` serve à delegação do modo autônomo. Vale só para esses dois comandos; `new-feature` e `new-bugfix` seguem sem `Skill`.
- **Hooks de pipeline exigem `jq`** (extrair `content`/`old_string` de JSON multilinha com `sed` não é confiável). Sem `jq` os dois hooks saem em silêncio e o controle recai sobre `check-assertions.sh` e `check-proofs.sh`, que não dependem dele: há detecção no fechamento, não prevenção.
- **`PreToolUse` em `Write|Edit` foi reaberto** (ver Decisões de Design). A decisão original avaliou o evento para orientar planejamento; aqui a finalidade é **bloquear** uma classe específica de alteração, e para bloquear chegar depois da geração é irrelevante porque o conteúdo gerado não é aplicado. A objeção "exige estado" deixou de valer: o pipeline mantém estado durável em `.pipelines/<slug>/PLAN.md`, que é o que o hook consulta. O escopo é estreito: só teste existente, só com pipeline ativo, só quando enfraquece o oráculo, só fora da autorização.
- **`pipeline-router` é a segunda skill registrada** (a primeira é `fullstack-router`), para manter o disparo por linguagem natural. `description` curta que exige "pipeline PTP/Simple" ou "retomar/encerrar pipeline", e exclui CI/CD (o termo "pipeline" também nomeia a trilha DevOps). Evals: `router-pipeline-ptp` (positivo) e `router-neg-pipeline-cicd` (negativo). Nos testes de 2026-10-31 os próprios comandos já foram acionados por linguagem natural sem o router.

**Verificado em 2026-10-31** (sessões `claude -p --plugin-dir`): a guarda nega o `Edit` que remove uma assertiva de teste existente, na sessão principal e também dentro de subagente (`Agent`); com a linha `Enfraquecer oráculo` listando o caminho (inclusive em tabela de 3 colunas) a edição passa; a verificação rápida devolve o erro de `php -l` ao agente.


## Decisões de Design

- Skills organizadas em subdirs (`base/`, `domains/`, `languages/`) para separação clara por responsabilidade
- Commands em `commands/` (formato legado, mas intencional para slash commands diretos)
- **A estrutura aninhada (`base/`, `domains/`, `languages/`) não é registrada como skills — de propósito.** O Claude Code varre `skills/<nome>/SKILL.md` num único nível; registrar as 52 custaria ~8 mil tokens de descrições em todo turno. Por isso só o router fica no nível único e as demais são carregadas por caminho. Não achatar a estrutura nem preencher `skills` no `plugin.json`.
- **Hooks em bash puro, sem `jq`:** os hooks usam bash/grep/sed/find e só aproveitam `jq` quando existe (opcional), para funcionar em Linux, macOS e Git Bash (Windows) sem dependências. *Exceção: os hooks de pipeline exigem `jq` e degradam para silêncio (ver seção Pipelines).* O texto injetado é factual (não imperativo) — a documentação alerta que imperativo pode ser tratado como prompt injection.
- **`UserPromptSubmit` (`hooks/prompt-skills.sh`) não está registrado:** em 2026-10-17, com o hook ativo, o modelo não passou a ler mais skills nos prompts de teste. O script fica como opção; para ativar, acrescentar o evento em `hooks/hooks.json`.
- **Agentes só por pedido explícito** (como subagente ou como sessão principal via `claude --agent`, sem `tools:` nos agentes de escrita; ver "Agente como sessão principal"): especificação, plano e implementação ocorrem na conversa principal, com as skills carregadas uma única vez. A revisão independente é opcional, feita por um único `spec-dev` em modo revisão (não grava arquivos) que cobre todas as trilhas ativas com checklist por trilha. A escrita da spec também pode ser delegada ao `spec-dev` (opcional, oferecida na Fase 2 do `/new-feature`), em fluxo único quando ele é o agente principal (tem `AskUserQuestion`) ou em duas rodadas quando é subagente. O modelo passou de `sonnet` para `inherit` porque escrever spec pede mais raciocínio; as delegações de revisão dos comandos passam `model: sonnet` para conter o custo. Quem escreveu a spec não a revisa de forma independente: a revisão usa instância nova; compensa em specs grandes, com 3 ou mais trilhas, ou em temas críticos (autenticação, pagamento, dados sensíveis), onde o contexto limpo vale o custo. Não existe opção documentada para desabilitar agentes por completo; a `description` curta reduz o auto-disparo, não o elimina.
- **Revisão de código × segurança:** `/release-review` é revisão **pré-release** (uma vez por release, sobre o intervalo desde a última tag), complementar ao `/code-review` nativo — foca em conformidade com as skills, coerência entre camadas e prontidão de release, e encerra sugerindo o `security-reviewer`. O revisor independente é **só de segurança**: um revisor de código genérico seria redundante com o nativo (diff, `--fix`, `ultra`).
- **Descartados:** `skills:` no frontmatter de agentes (injetaria o corpo completo das skills), `maxTurns` em revisores (pode truncar a revisão sem aviso) e limitar a revisão a arquivos citados (cria lacunas em revisões de segurança). O teto de saída dos agentes vale para prosa e duplicação, nunca para o número de achados.
- **`PreToolUse` em `Write|Edit` foi avaliado e descartado:** chega depois de o conteúdo ser gerado, não ajuda o planejamento e exige estado. *Reaberto apenas para a guarda do oráculo dos pipelines, com a justificativa da seção Pipelines.*
- Skills com conteúdo mínimo — intencionalmente para expansão posterior
- `javascript` cobre a sintaxe da linguagem (backend e frontend); `nodejs` cobre exclusivamente o runtime — ver assimetria dedicada abaixo

### Política de progressive disclosure nos SKILL.md

Para conter o consumo de tokens (o corpo do SKILL.md é sempre carregado quando a skill dispara):

- **Alvo de corpo:** ~1.500–2.000 palavras. Catálogos extensos, enumerações e exemplos longos vão para `references/` por tópico, deixando no corpo um resumo + ponteiro `> ... em [\`references/x.md\`](references/x.md)`.
- **Código inline:** no máximo **1 bloco curto (<8 linhas) por seção**; exemplos maiores ou repetidos vão para `references/`.
- **Sem duplicação:** uma informação vive em um único lugar — não repetir no corpo o que já está num reference (nem entre skills). Tópicos transversais têm fonte autoritativa única (ex.: segurança de aplicação → `domains/security`; acessibilidade WCAG 2.2 → `domains/ui-components`; performance Vue → `languages/vue`; UX de formulários → `domains/forms`); as demais skills apenas apontam.

## Pendências

Pendências deste repositório são registradas só como issues do GitHub (`RatadoColab/gaten-claude-plugin`). Não criar arquivo de pendências no repositório.

- Uma issue por pendência. O corpo traz: **Registrado em**, **Dono** (ou "sem dono"), **Contexto** suficiente para retomar sem reinvestigar, **Ação** e **Critério de pronto**.
- Labels: `bug` (defeito), `enhancement` (melhoria ou ideia), `documentation` (documentação ou validação de instalação), `question` (decisão em aberto).
- Fatos novos entram como comentário na issue.
- Ao resolver, fechar a issue citando o commit ou o PR. Se a decisão for não fazer, fechar como "not planned" com a justificativa.
- **Migração em andamento:** ainda há pendências antigas em `docs/pending/` (diretório fora do git, só na máquina do mantenedor). Elas devem ser migradas para issues; não acrescentar novas entradas lá. As que já estavam versionadas (`PENDENCIAS.md`/`PENDING.md`) são as issues #1 a #6.

## Autores

- André Proto <andre.proto@gmail.com>
- Aparecido Hermogenes Leite <soulrunna@gmail.com>
