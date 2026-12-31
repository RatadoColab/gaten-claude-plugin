# Changelog

Todas as mudanças notáveis neste projeto serão documentadas neste arquivo.

O formato segue [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/),
e este projeto adere ao [Versionamento Semântico](https://semver.org/lang/pt-BR/).

## [Não lançado]

### Adicionado

- **Agentes utilizáveis como sessão principal:** os agentes de especificação, backend, frontend, DevOps e
  mobile agora mantêm todas as ferramentas de uma sessão comum quando iniciados diretamente como
  assistente principal. Isso inclui executar revisões de código, fazer perguntas ao usuário, consultar a
  web e usar integrações. Os limites de cada papel continuam valendo: o especificador só grava
  especificações e consulta o projeto em modo leitura, e nenhum agente altera arquivos por comandos de
  terminal nem contorna uma permissão negada.
- **Especificador de funcionalidades:** o agente de especificações agora também escreve a especificação a
  partir de uma ideia ou pedido do usuário. Ele revisa cada requisito informado, aponta lacunas e
  contradições, faz perguntas objetivas, sugere requisitos e restrições adicionais e propõe casos de
  teste, incluindo casos de borda, para reduzir correções na hora de implementar. O agente não escreve
  código. A revisão de especificações e de laudos de bug continua como antes.
- **Escrita delegada na nova funcionalidade:** o comando de nova funcionalidade passa a oferecer, de forma
  opcional, que a especificação seja escrita por esse agente, com as perguntas feitas ao usuário antes
  da escrita. O agente também pode ser usado diretamente como assistente principal da sessão.
- **Pendências em um arquivo por item:** o registro de pendências deixa de ser um arquivo único e passa a ter
  uma pasta própria, com um índice curto das abertas e as resolvidas arquivadas por ano. Isso mantém a
  leitura rápida para pessoas e para o assistente. Os fluxos de correção de bugs e de fechamento dos
  pipelines passam a registrar as pendências nesse formato.
- **Pipelines de desenvolvimento em fases:** o plugin passa a trazer dois processos de trabalho, com
  aprovação do usuário antes da execução. Um é completo, para migrações, refatorações amplas e
  funcionalidades de várias sessões. O outro é compacto, para demandas de uma ou duas sessões. O
  andamento fica guardado e pode ser retomado em outra sessão. A execução pode ser acompanhada pelo
  usuário ou autônoma, dentro dos limites que ele autorizou. Os pipelines podem ser acionados por
  comando ou por pedido em linguagem natural, como "use o pipeline Simple".
- **Critérios de aceite com prova executável:** cada critério passa a vir acompanhado do comando que o
  comprova, e o usuário aprova esses comandos antes de a execução começar. Um verificador aponta
  critérios sem prova e, se pedido, roda as provas.
- **Proteção dos testes existentes:** enquanto um pipeline está ativo, o plugin impede que um teste
  existente seja enfraquecido (menos verificações ou testes desativados) sem autorização expressa do
  usuário para aquele arquivo. Fortalecer ou criar testes continua livre.
- **Varredura de fim de fase:** confere se algum teste perdeu verificações, ganhou testes desativados ou
  desapareceu desde o início da fase.
- **Aviso imediato de erro de código:** ao salvar um arquivo, o plugin faz uma checagem rápida de
  sintaxe e avisa na hora, uma vez por arquivo, até o problema ser corrigido.
- **Limite de tamanho por fase:** cada pipeline pode declarar um teto de linhas alteradas; ao estourar, a
  fase é dividida em duas.
- **Premissas com fonte:** cada fase de um pipeline completo passa a listar os fatos que usa sobre
  sistemas externos, com a origem e a data de cada um, e um verificador aponta fases sem essa lista.
- **Listas de conferência para as especificações:** requisitos que costumam ficar de fora (segurança,
  versão da linguagem, validação de entrada, idioma) e casos de falha por tipo de entrega, para que as
  falhas sejam previstas antes de o código existir.
- **Triagem dos achados de revisão:** cada achado é classificado como da própria fase, herdado do código
  antigo, fora de escopo ou dependente de decisão do usuário. Só os da própria fase podem interromper o
  pipeline; os demais viram pendências com responsável. A segunda rodada revisa apenas as correções.
- **Dados difíceis na homologação:** o roteiro de testes em ambiente real passa a incluir textos com
  caracteres especiais, páginas além do total e arquivos de configuração mal formatados.
- **Revisão no meio do caminho e auditoria do código de partida**, para encontrar defeitos antes da
  revisão final.
- **Tempo limite por prova:** provas mais lentas podem declarar quanto tempo precisam.
- **Guias novos para as skills:** cuidados com cliente de API HTTP e com scripts de shell.
- **Dependência opcional:** a proteção dos testes e o aviso de erro de código usam a ferramenta `jq`; sem
  ela, ficam desligados e o restante dos pipelines segue funcionando.

- **Suporte ao Python 3.15:** a orientação de Python passa a cobrir as versões 3.14 e 3.15. Antes de
  escrever código, identifica qual das duas o projeto usa e, na dúvida, pergunta. Inclui as novidades
  do 3.15 (imports adiados, dicionário imutável, valor sentinela, UTF-8 como padrão, novo profiler) e
  um guia do que muda ao atualizar de 3.14 para 3.15.
- **Skill própria para Room:** a persistência local com Room no Android sai da skill de arquitetura
  Android e ganha guia próprio, com o Room 3, as diferenças para o Room 2, migrações, testes de banco e
  o passo a passo para atualizar do Room 2 para o 3. O índice de skills passa a indicá-la quando o
  projeto usa Room.

### Alterado

- **Leitura sem pedido de permissão** passa a valer também para as definições dos pipelines do plugin.
- **Ferramentas Python atualizadas:** versões mínimas de uv, Ruff, mypy e Pydantic para o 3.15,
  situação atual de cada versão do Python e cuidados com o build sem GIL.

## [0.8.0] - 2026-10-18

### Adicionado

- **Carregamento econômico de skills:** a conversa principal agora enxerga uma única skill de índice, que
  indica quais skills ler conforme a tarefa e a stack do projeto. As demais skills continuam sendo lidas
  sob demanda, sem custo fixo por mensagem.
- **Detecção automática da stack ao abrir a sessão:** o plugin identifica linguagens, frameworks, versões
  (PHP, GLPI) e ferramentas de DevOps do projeto e informa quais skills se aplicam. A informação é
  renovada após a compactação da conversa.
- **Leitura das skills sem pedido de permissão:** o plugin libera sozinho a leitura dos seus próprios
  arquivos de skills.
- **Comandos de nova funcionalidade e de correção de bug** passam a consultar o índice de skills em vez de
  listas fixas.
- **Verificação do índice:** um script confere se o índice cobre todas as skills existentes.
- **Casos de teste de disparo** para medir com que frequência o índice é consultado.
- **Auditoria de segurança independente, sob pedido:** um novo revisor analisa o código da release com
  contexto limpo, segue o caminho dos dados mesmo fora das mudanças recentes, usa os verificadores de
  segurança que já estiverem instalados e entrega achados com cenário de ataque e sugestão de correção.

### Alterado

- **Planejamento mais econômico:** a especificação, o plano e a implementação de novas funcionalidades e
  correções de bug acontecem na própria conversa, sem recomeçar o contexto a cada etapa.
- **Revisão independente de spec e de laudo, opcional:** um único revisor que apenas lê os arquivos
  analisa todas as áreas envolvidas e devolve gaps, riscos e alterações sugeridas, sem repetir o texto.
  É recomendada em specs grandes ou em temas críticos, e nunca obrigatória.
- **Agentes especialistas só por pedido explícito:** os agentes de backend, frontend, mobile e DevOps
  são usados apenas quando você pedir pelo nome, e as descrições ficaram bem mais curtas.
- **Escolha na aprovação do plano:** em planos grandes, você decide entre implementar na conversa ou
  delegar a um agente especialista.
- **Revisão de especificações mais focada:** a revisão entrega gaps e sugestões, sem reescrever a spec.
- **Revisão de código virou revisão de release:** o comando de revisão passa a se chamar `release-review`
  e é feito para rodar uma única vez antes de cada lançamento, cobrindo tudo o que mudou desde a última
  versão. Ele confere o código com as boas práticas do plugin, a coerência entre as camadas e a
  prontidão da release, e ao final sugere a auditoria de segurança.

## [0.7.2] - 2026-10-07

### Alterado

- **`domains/glpi-12`** — revisada e confirmada contra a versão oficial 12.0.0 do GLPI. Os avisos de
  "versão candidata" foram removidos e as orientações que estavam pendentes foram fechadas
  (por exemplo, como escrever filtros de busca personalizados sem erro). A versão do Vue embarcada no
  GLPI 12 e as ferramentas de migração automática disponíveis também foram conferidas.

### Adicionado

- **Novidades do GLPI 12.0.0 oficial em `domains/glpi-12`:** configuração de proxies reversos com
  faixas de IP (CIDR), nova forma de confirmação de identidade via CAS, regras que só funcionam quando
  abertas pelo seu tipo correto e página de navegação em árvore que passa a exigir login.

## [0.7.1] - 2026-10-01

### Adicionado

- **Alertas novos em `domains/glpi-12`** sobre mudanças que o GLPI não documenta: buscas
  personalizadas que deixam de funcionar, tarefas agendadas com novo comportamento de falhas,
  chamadas a serviços da rede interna bloqueadas por padrão e anexos privados que podem ficar públicos.

### Corrigido

- **`domains/glpi-12`** — revisada contra a versão candidata mais recente do GLPI 12, a partir da
  migração de plugins reais. Corrige orientações que causavam erro fatal ao carregar as classes do
  plugin, ajusta o modo de confirmação de identidade ("sudo mode") e a proteção contra requisições
  forjadas, e faz os exemplos de versão aceitarem as versões candidatas do GLPI.

## [0.7.0] - 2026-09-07

Release focada em duas frentes: atualizar as skills às versões atuais dos ecossistemas
(situação de set/2026) e cobrir a correção de bugs, que até agora não tinha fluxo próprio.
Nenhum conteúdo foi removido das skills — material antigo permanece rotulado como legado.
Contexto técnico detalhado das mudanças em `CLAUDE.md`.

### Adicionado

- **Comando `/fullstack-development:new-bugfix`** — corrige um bug em fluxo guiado: reproduz a
  falha, encontra a causa raiz com evidência antes de qualquer código, passa o laudo pela revisão
  dos agentes de domínio e só então corrige, sempre com um teste que falha antes e passa depois.
- **Skill `domains/debugging`** — o método de diagnóstico por trás do `new-bugfix` (reprodução,
  hipótese e refutação, `git bisect`, classes comuns de defeito, teste de regressão), reaproveitável
  pelos agentes de implementação.
- **Skills `domains/glpi-12`** — desenvolvimento e migração de plugins para o **GLPI 12**, no mesmo
  formato das árvores `glpi-10` e `glpi-11` (sub-skills `ajax-handlers`, `form-templates`,
  `plugin-creation`, `vue`). Conteúdo derivado do GLPI 12.0.0 RC — será revalidado contra a versão
  final (ver `PENDENCIAS.md` na raiz).
- Catálogos de recursos e guias de migração do **PHP 8.4 e 8.5**, das novidades do **Python 3.14**,
  ferramental Python (uv/ruff/mypy) e um material de **segurança de aplicações que usam LLM**.

### Alterado

- **`languages/python`** — atualizada para o **Python 3.14** (estava presa ao 3.11): novidades de
  tipos, t-strings, asyncio e free-threading; orientações que ficaram incorretas com as versões
  novas foram corrigidas. Dois arquivos de referência renomeados.
- **`languages/php`** — deixou de ser fixa no PHP 8.3 e passou a cobrir a faixa **8.3–8.5**,
  detectando a versão-alvo do projeto antes de gerar código.
- **`languages/vue`** — atualizada para o **Vue 3.5** (`defineModel`, reactive props destructure,
  novos utilitários de composição, lazy hydration); nota de horizonte sobre o Vue 3.6 (Vapor Mode),
  ainda em RC e marcada como "não usar em produção".
- **`domains/glpi-10/vue`, `glpi-11/vue`, `glpi-12/vue`** — cada uma passou a registrar a versão do
  Vue que o respectivo core GLPI entrega e o que muda por causa disso (GLPI 10 embarca o próprio
  Vue; GLPI 11 e 12 usam o do core, com componentes SFC compilados pelo webpack do plugin).
- **`domains/security`** e skills relacionadas (`devsecops`, `api-rest`, `devops-base`) —
  atualizadas para o **OWASP Top 10:2025** e para requisitos correntes de senha, rate limiting e
  cadeia de suprimentos. Conteúdo remapeado para a nova taxonomia, não removido.
- **`agents/backend-dev`** — passa a distinguir as três versões de GLPI e a carregar apenas a árvore
  da versão detectada.

### Corrigido

- **`domains/security`** — dois erros factuais de conformidade: prazo de retenção de logs no Marco
  Civil (Art. 15 exige 6 meses, não 1 ano) e o número do requisito de retenção do PCI-DSS v4.0.1
  (Req. 10.5.1, não 10.7).
- **`languages/vue`, `languages/python`** — snippets com imports faltando e constraints inexistentes.
- **`domains/glpi-11/vue`** — `output.publicPath` no exemplo de webpack contradizia a referência da
  própria skill (corrigido para `/plugins/meuplugin/build/vue/`); ponteiro para `languages/vue`
  passou a delimitar o que não vem do core (Pinia, Vue Router).

### Projeto

- `plugin.json` — versão `0.7.0`.
- `CLAUDE.md` — contexto técnico das mudanças (baselines de linguagem, versões do Vue por core GLPI,
  convenção de nome das sub-skills GLPI); novas assimetrias de `domains/debugging`; novos gatilhos
  de split futuro (`php-migration`, `python-concurrency`, `ai-security`, `testing`).
- `README.md` (raiz e do plugin) — catálogo e versão atualizados com `glpi-12`, `debugging` e
  `new-bugfix`.
- `.gitignore` — passa a ignorar `settings.local.json`.
- `.claude-plugin/marketplace.json` — descrição do plugin alinhada ao manifesto.
- `PENDENCIAS.md` (novo, na raiz) — revalidar `glpi-12` contra o GLPI 12.0.0 GA; promover a nota de
  Vue 3.6 quando estabilizar.

## [0.6.1] - 2026-08-24

### Fix

- Correção de erro no parâmetro 'author' do arquivo plugin.json.

## [0.6.0] - 2026-08-24

Adição de duas skills de linguagem — `nodejs` e `golang` — cobrindo backend Node.js e Go, ausentes até então (Node.js estava diluído em `languages/javascript`, sem orientação de runtime; Go não tinha skill alguma). Conteúdo pesquisado contra as versões estáveis mais atuais de cada ecossistema (ago/2026): Node.js 26.x (TypeScript nativo estável via type stripping, test runner nativo, permission model) e Go 1.27.x (métodos genéricos, `encoding/json/v2` GA, `goroutineleak` estável). `nodejs` foi desenhada como skill de runtime — plataforma, módulos, toolchain, deploy —, deliberadamente separada de `languages/javascript`, que permanece responsável apenas pela sintaxe da linguagem; as duas se carregam juntas em projeto Node, evitando tanto a duplicação quanto a lacuna anterior.

### Adicionado

#### Skills de linguagem
- `languages/nodejs` — runtime Node.js 26.x/24.x LTS: ESM e resolução de módulos, TypeScript nativo (type stripping), `package.json`/npm/pnpm, test runner nativo (`node:test`), streams/`worker_threads`/`AsyncLocalStorage`, erros e graceful shutdown, comparativo de frameworks HTTP (Fastify/Hono/NestJS/Express), permission model e supply chain (`npm ci`, provenance, trusted publishing); refs: `modules-esm.md`, `typescript-runtime.md`, `testing.md`, `streams-workers.md`, `packaging-deploy.md`, `security-supply-chain.md`
- `languages/golang` — Go 1.27.x: toolchain e `go.mod`, nomenclatura e layout `cmd`/`internal`/`pkg`, erros (`errors.Is/As/Join`), concorrência (`context`, `errgroup`, `synctest`, detecção de vazamento de goroutine), `net/http` idiomático, `log/slog`, testes table-driven, novidades 1.25→1.27, `golangci-lint`/`govulncheck`; refs: `errors.md`, `concurrency.md`, `project-layout.md`, `testing.md`, `stdlib-http-slog.md`, `go127-features.md`, `tooling-build.md`

### Alterado

#### Agentes
- `backend-dev` — carrega `languages/nodejs` junto de `languages/javascript` em projeto Node, e `languages/golang` para Go
- `devops-cicd` — bullet de "scripts Node.js" passa a apontar `languages/nodejs`; adicionado `languages/golang` para CLIs/build em Go

#### Projeto
- `plugin.json` — versão `0.6.0`; corrigida a chave malformada `"author,"` (vírgula dentro do nome da chave) para `"author"`; valor convertido de array (fora do schema documentado, que só aceita objeto único ou string) para string única com os dois coautores
- `CLAUDE.md` — inventário de skills de linguagem (9→11); nova subseção "Assimetrias intencionais do conjunto JavaScript/Node" documentando a fronteira runtime × linguagem; Decisão de Design sobre JavaScript cobrindo Node.js revista; novo gatilho de split futuro (`typescript`, se crescer além de `nodejs`)
- `README.md` (raiz e do plugin) — catálogo de linguagens atualizado com `nodejs` e `golang`; versão do plugin atualizada para `0.6.0`; instrução de manifesto corrigida de `authors` (campo inexistente no schema) para `author`
- `commands/code-review.md`, `commands/new-feature.md` — detecção de stack e exemplos de skill de linguagem passam a citar Node.js/Go; `code-review.md` ganha bullet explícito para o par `javascript`+`nodejs`, em paridade com os bullets de Mobile/DevOps

#### Skills existentes
- `languages/javascript` — `description` delimita explicitamente sintaxe (esta skill) × runtime Node (`nodejs`); "Também consultar" passa a apontar `languages/nodejs/SKILL.md`
- `domains/containers/references/examples.md` — exemplo Dockerfile Node.js atualizado de `node:20-slim` para `node:24-alpine`, alinhado ao `engines.node >=24` recomendado por `languages/nodejs`
- `languages/nodejs/references/packaging-deploy.md` — Dockerfile multi-stage completo removido por duplicar `domains/containers/references/examples.md`; mantido apenas o delta específico de Node (pnpm, `--permission` no `CMD`, distroless); seção `--permission em Produção` removida por duplicar `references/security-supply-chain.md`
- `languages/golang` — corrigida frase truncada e descrição incorreta do modernizer `slicesbackward` em `references/go127-features.md`; corrigido exemplo de método genérico em `SKILL.md` (constraint `intType` inexistente); adicionado ponteiro para `domains/security/SKILL.md`

### Removido
- Árvore legada `skills/domains/glpi/` (duplicava `glpi-10/`, renomeada na 0.5.0 mas deixada no disco por engano)

## [0.5.0] - 2026-08-05

Divisão da skill `glpi` (GLPI 10.0.x) em duas árvores independentes e mutuamente exclusivas — `glpi-10` e `glpi-11` — para cobrir tecnicamente o GLPI 11 (estável desde out/2025) sem risco de o agente aplicar padrão de uma versão em plugin da outra. As 4 sub-skills (`plugin-creation`, `ajax-handlers`, `form-templates`, `vue`) foram duplicadas por versão em vez de compartilhadas, dado o número de rupturas reais entre 10 e 11 (fim de `include inc/includes.php`, `csrf_compliant` depreciado, `$DB->query()`/`queryOrDie()` proibidos, auto-sanitização removida, Controllers Symfony, assets em `public/`, Vue fornecido pelo core via `window._vue`). Conteúdo do `glpi-11` verificado contra o `CHANGELOG.md` e `src/Glpi/Plugin/Hooks.php` do core GLPI (branch `11.0/bugfixes`) onde a doc oficial de plugins está desatualizada. Revisado pelo agente `plugin-dev:skill-reviewer`, com correções de nomenclatura (`plugin_init_<nome>()`), do modelo `window._vue`/`window.Vue` na sub-skill `vue`, de exemplos que contradiziam regras do próprio texto (prefixo `/ajax`, exceção de `exit()` em handler legado), e de duas divergências deixadas fora da árvore GLPI pela duplicação (`ui-components`, `forms`).

### Adicionado

#### Skills de domínio
- `domains/glpi-11` — plugins GLPI 11: Controllers Symfony (`src/Controller/`, `#[Route]`) como caminho recomendado com suporte a `front/`/`ajax/` legados via `Firewall::addPluginStrategyForLegacyScripts()`, `$DB->request()`/`doQuery()` (query builder obrigatório, `query()`/`queryOrDie()` proibidos), fim da auto-sanitização (`htmlescape()`/`jsescape()`), namespace PSR-4 `GlpiPlugin\Nomedoplugin\`, diretório `public/` para assets web-acessíveis, tabela de hooks removidos/depreciados/novos (`csrf_compliant`, `show_in_timeline`→`timeline_items`, ~50 hooks novos); refs: `architecture.md`, `migration-10-to-11.md` (checklist de migração agrupado por severidade, ~35 itens)
  - `glpi-11/plugin-creation` — scaffold completo com `setup.php` + `boot()` opcional, Controller de exemplo, `install.php` via `Migration`+`doQuery`; ref: `plugin-structure.md`
  - `glpi-11/ajax-handlers` — duas rotas documentadas (Controller recomendado + `ajax/` legado sem `$AJAX_INCLUDE`), erros via `Glpi\Exception\Http\*`; ref: `patterns.md`; preserva a sobreposição intencional com `api-rest` (RFC 9457)
  - `glpi-11/form-templates` — mesmas macros/grid Bootstrap 5 do GLPI 10.x com os deltas do 11 (`|verbatim_value` removido, `path()` no lugar de `get_plugin_web_dir()`); refs: `layouts.md`, `dropdowns.md`; preserva a sobreposição intencional com `domains/forms` (asterisco de campo obrigatório)
  - `glpi-11/vue` — reescrita: Vue consumido via `window._vue` do core (não um build próprio do plugin), webpack com `externals: { vue: 'window _vue' }`, SFC exclusivamente Composition API, componentes em `js/src/Plugin/Nomedoplugin/`; refs: `vue-build.md` (novo), `integration-patterns.md`, `runtime-patterns.md`, `twig-integration.md`

### Alterado

#### Skills de domínio
- `domains/glpi` → renomeada para `domains/glpi-10` (conteúdo preservado, escopo GLPI 10.0.x inalterado); `references/glpi-architecture.md` → `references/architecture.md`; `description` de todas as 10 SKILL.md GLPI (2 pais + 8 sub-skills) ganhou heurísticas explícitas de detecção de versão, cláusula de fallback cruzado e instrução de perguntar ao usuário quando a versão for indeterminável; `glpi-10/form-templates` trocou um indício negativo (ausência de `|verbatim_value`) por indícios positivos observáveis
- `domains/ui-components` — orientação de API de componente Vue em plugins GLPI (§3) e nota sobre testes (§7) qualificadas por versão — descreviam só o modelo GLPI 10 (global build/Options API/PHPUnit) e contradiziam `glpi-11/vue` (SFC/Composition API/webpack)
- `domains/forms` — referência a `Sanitizer::sanitize()` como mecanismo GLPI de proteção contra XSS qualificada por versão (depreciada no GLPI 11 em favor de `htmlescape()`)

#### Agente
- `backend-dev` — carregamento de skill GLPI passa por detecção de versão-alvo (indícios em `setup.php`/estrutura de diretório/menção do usuário) antes de escolher entre `domains/glpi-10` e `domains/glpi-11`; sem indício em nenhuma direção, o agente pergunta ao usuário antes de gerar código; corrigida instrução de registro de hooks (`Plugin::addHook()`, que não existe no GLPI, → array `$PLUGIN_HOOKS`)

#### Projeto
- `plugin.json` — versão `0.5.0`
- `CLAUDE.md` — inventário de domínios (20→21); lista de domínios GLPI atualizada; precedência de carregamento "GLPI > Languages > Domains" reinterpretada para a árvore da versão detectada; sobreposições intencionais GLPI reescritas para valer nas duas versões; nova assimetria documentando a duplicação deliberada `glpi-10`/`glpi-11` e o contrato de detecção de versão; gap pré-existente (`frontend-dev` sem sub-skills GLPI) registrado em Próximos Passos
- `README.md` (raiz e do plugin) — catálogo de skills e versão atualizados para refletir `glpi-10`/`glpi-11`

## [0.4.0] - 2026-07-28

Especialização do agente `devops-cicd` em infraestrutura de containers moderna: duas novas skills de domínio (`podman` e `kubernetes`), executando o split de orquestração já previsto em `CLAUDE.md`, e refatoração de `containers` para a camada de imagem OCI runtime-agnóstica. Conteúdo alinhado aos padrões atuais do ecossistema (jul/2026): Quadlet como padrão de produção do Podman, Pod Security Standards `restricted`, e Gateway API como padrão de tráfego norte-sul após o fim de vida do `ingress-nginx` (24/03/2026).

### Adicionado

#### Skills de domínio
- `domains/podman` — runtime OCI daemonless/rootless; paridade de CLI com Docker, Quadlet + systemd em produção (`.container`/`.pod`/`.volume`/`.network`/`.kube`), rootless (subuid/subgid, portas privilegiadas), `podman-auto-update`, ecossistema (Buildah/Skopeo), ponte `podman kube play` para Kubernetes; refs: `quadlet-units.md`, `rootless-e-cli.md`
- `domains/kubernetes` — workloads de aplicação (Deployment/StatefulSet/DaemonSet/Job/CronJob), as três probes, QoS/resources, confiabilidade (PDB, topologySpreadConstraints, HPA/VPA), Pod Security Standards `restricted`, RBAC de menor privilégio, NetworkPolicy, Gateway API (primário) e Ingress (legado, com nota de migração via `ingress2gateway`), Kustomize × Helm, validação de manifests; refs: `manifests.md`, `gateway-api.md`, `packaging.md`

### Alterado

#### Skills de domínio
- `domains/containers` (550→~610 palavras) — vira camada de imagem OCI runtime-agnóstica (Docker/Podman/Buildah); adicionado Containerfile≡Dockerfile, pin por digest, `.containerignore`, labels `org.opencontainers.image.*`, nota sobre `HEALTHCHECK` vs probes; seção "Fundamentos de Kubernetes" removida (migrada para `domains/kubernetes`); `references/examples.md` ganhou variante de Dockerfile com digest pinado e labels OCI, Deployment YAML movido para `domains/kubernetes/references/manifests.md`
- `domains/openshift` — cross-refs realinhados para `kubernetes` (orquestração) + `containers` (imagem); notas curtas SCC×Pod Security Standards e Route×Gateway API

#### Skill base
- `base/devops-base` — tabela de precedência de domínios atualizada com `podman` e `kubernetes`; description e listagem de domínios atualizadas

#### Agente
- `devops-cicd` — gatilhos e exemplo para Podman/Quadlet; skills a carregar incluem `podman`/`kubernetes`; nota de exclusividade reescrita (`containers` soma a `podman`/`kubernetes`, não é alternativa)

#### Commands
- `/fullstack-development:new-feature` — sinais de detecção DevOps ampliados (Podman/Quadlet/rootless, Gateway API, Helm/Kustomize)

#### Projeto
- `plugin.json` — versão `0.4.0`
- `CLAUDE.md` — inventário de domínios (18→20); gatilho de split `kubernetes` consumido e substituído por `gateway-api`/`helm`; nova assimetria documentando o eixo imagem→runtime→orquestração→plataforma e a exclusividade `podman`×`kubernetes`
- `README.md` — catálogo de skills e versão atualizados

## [0.3.0] - 2026-06-14

Expansão do plugin para desenvolvimento mobile: novo agente `mobile-dev` com suporte a Android nativo (Kotlin + Jetpack Compose) e Flutter (Dart), acompanhado de skill base, 3 domínios e 3 linguagens com política de progressive disclosure.

### Adicionado

#### Agente
- `mobile-dev` — desenvolvimento mobile Android nativo (Kotlin/Compose) e Flutter (Dart) (color magenta); carregamento mínimo de skills por stack detectada; Compose e Flutter mutuamente exclusivos

#### Skill base
- `base/mobile-base` — fundamentos mobile independentes de stack: Clean Architecture (camadas data/domain/ui), MVVM/MVI, estados obrigatórios (loading/erro/vazio/sucesso), ciclo de vida Android e Flutter, KDoc/DartDoc

#### Skills de domínio mobile
- `domains/android-architecture` — ViewModel + StateFlow, Lifecycle (`repeatOnLifecycle`), Navigation Component, Hilt (DI), Repository pattern, Room (`@Upsert`, Flow, `exportSchema`); refs: `jetpack.md`, `room.md`, `di-hilt.md`
- `domains/jetpack-compose` — composables, state hoisting, `remember`/`derivedStateOf`, Modifier, `LazyColumn`/`LazyRow`, navegação Compose, Material3, performance; refs: `state.md`, `performance.md`
- `domains/flutter` — widget tree, StatelessWidget/StatefulWidget, state management (Provider/Riverpod/BLoC — resumo + referência), GoRouter, layout widgets, FutureBuilder/StreamBuilder; refs: `state-management.md`, `widgets.md`

#### Skills de linguagem mobile
- `languages/kotlin` — null safety, data/sealed classes, extension functions, scope functions, coroutines (visão geral), coleções, anti-patterns; refs: `coroutines-flow.md`, `idioms.md`
- `languages/gradle` — Kotlin DSL vs Groovy, `build.gradle.kts`, version catalog (`libs.versions.toml`), build types, product flavors, signing config, multi-módulo; refs: `build-config.md`, `dependencies.md`
- `languages/dart` — null safety, sound type system, async/await, Futures, Streams, classes/mixins/extensions, coleções, anti-patterns; refs: `async.md`, `language-tour.md`

#### Projeto
- `plugin.json` — versão `0.3.0`; description atualizada para incluir mobile
- `CLAUDE.md` — tabela de agentes atualizada (mobile-dev + magenta); organização de skills atualizada (3 novos domínios, 3 novas linguagens, mobile-base); assimetrias intencionais do conjunto mobile; gatilhos de split futuro (`room`, `flutter-state`)

## [0.2.1] - 2026-06-11

Rodada de otimização de consumo de tokens: redução do vetor de dados externos, carregamento mínimo de skills e aplicação de progressive disclosure nos `SKILL.md` (corpos enxutos + conteúdo detalhado movido para `references/` por tópico, sem perda de informação).

Segunda rodada de otimização de tokens: aplicação integral da regra de código inline (máx. 1 bloco curto por seção), eliminação de duplicações entre skills carregadas juntas e consolidação de fontes autoritativas únicas — preservando a precedência GLPI > Languages > Domains. Economia estimada de ~3.000+ palavras nos corpos carregados em runtime, sem perda de informação (conteúdo movido para `references/`).

### Alterado

#### Agentes
- `devops-cicd` — removida a ferramenta `WebSearch` (elimina o vetor de dados externos do agente); reforço de que as skills de domínio são mutuamente exclusivas por tarefa
- `spec-dev` — `WebSearch` mantido, mas com guardrail: usar apenas quando o usuário pedir explicitamente verificação de versão/documentação online, sem buscas especulativas
- `spec-dev`, `backend-dev`, `frontend-dev`, `devops-cicd` — adicionada diretriz de **carregamento mínimo** (carregar só a base + a skill da stack detectada; `references/` sob demanda)

#### Skills — progressive disclosure (corpos reduzidos)
- `domains/security` (2.683→~950 palavras) — OWASP Top 10 detalhado movido para `references/owasp-top10.md`; defesas web (XSS, CSRF, upload, CORS, secrets, supply chain) para `references/web-defenses.md`
- `domains/user-experience` (2.447→~1.355) — seções 6–12 movidas para `references/mobile-responsive.md`, `motion-darkmode-a11y.md`, `ux-writing-flows.md`; seção de formulários colapsada para ponteiro a `forms`
- `domains/api-rest` (2.385→~1.555) — `references/status-codes.md`, `error-handling.md` (RFC 9457), `advanced-endpoints.md` e `pagination.md`; tabelas de headers movidas para `http-patterns.md`
- `domains/database` (1.943→~1.640) — `references/migrations.md` e `sql-vs-nosql.md`; blocos SQL/Python inline duplicados removidos
- `domains/forms` (1.698→~1.350) — `references/brazilian-inputs.md`, `multi-step-and-upload.md` e `autocomplete.md`; seção de segurança colapsada para ponteiro a `security`
- `domains/glpi/vue` (1.726→~1.630) — modais e ciclo de vida movidos para `references/runtime-patterns.md`; bloco AJAX reduzido com ponteiro a `integration-patterns.md`
- `languages/twig` (1.663→~1.320) — catálogo de filters/functions reduzido a resumo (duplicava `references/filters-functions.md`); regra `|raw`/HTMLPurifier deduplicada
- `languages/html` (1.653→~1.520) — grid/breakpoints reduzidos a resumo (duplicava `references/bootstrap5-layout.md`)

#### Skills GLPI (precedência preservada)
- `glpi/ajax-handlers` — blocos de inicialização, validação, CRUD/`op`, respostas JSON, delegação e try-catch movidos para `references/patterns.md` (novas seções: Validação de Parâmetros, Operações Múltiplas via `op`, Estruturas de Resposta JSON); mantidos no corpo: sessão expirada em AJAX, nota RFC 9457 (sobrepõe `api-rest` deliberadamente), tabela de códigos HTTP e checklist de segurança
- `glpi/form-templates` — estrutura base e catálogo de macros movidos para `references/layouts.md`; §9 (Regras de UX) agora aponta para `domains/forms` mantendo inline apenas os específicos GLPI (asterisco `<span class="required">`, botão à direita, verbos de ação)
- `glpi` — árvore de estrutura condensada (completa em `plugin-creation`); tabela de Nomenclatura unificada (removida da sub-skill); repetições das Restrições Absolutas removidas das seções do próprio arquivo; bloco CommonDBTM reduzido
- `glpi/vue` — §8 (Compatibilidade) removida por repetir a introdução; bridge de dropdowns reduzido a 1 bloco + ponteiro para `references/integration-patterns.md`

#### Skills de linguagem (sintaxe básica condensada em tabelas)
- `languages/javascript` — exemplos de var/arrow/destructuring/template literals/classes/async reduzidos; classes ES6 movidas para `references/es6-features.md`; `references/modules.md` agora referenciado
- `languages/vue` — exemplos completos delegados a `references/` (composition-api, state-management, performance); tabelas mantidas
- `languages/python` — Boas Práticas Essenciais viraram tabela; estrutura de projeto e tratamento de erros condensados
- `languages/php` — blocos de PSR/tipos/8.3/erros encurtados; Boas Práticas viraram tabela
- `languages/twig` — tags de controle reduzidas a `for/else` + notas (`verbatim`, `apply`, `cycle`)
- `languages/html` — checklist WCAG restrito a markup puro (contraste/foco/teclado → `ui-components`); tabela de Input Types condensada (completa em `references/forms.md`); padronizado WCAG 2.2 (era 2.1)

#### Skills DevOps (criados os primeiros `references/` do conjunto)
- `domains/ci-cd` — YAMLs GitHub Actions/GitLab CI movidos para `references/pipeline-examples.md`; Segurança do Pipeline reduzida a ponteiro para `devsecops`
- `domains/containers` — Dockerfile multi-stage e Deployment movidos para `references/examples.md`
- `domains/azure-devops` — pipeline de ~43 linhas movido para `references/azure-pipelines-openshift.md`
- `domains/openshift` — Route YAML movido para `references/examples.md`
- `domains/iac` — bloco Terraform movido para `references/terraform-examples.md`
- `base/devops-base` — dupla listagem de skills removida das Referências; seção DevSecOps reduzida a ponteiro

#### Deduplicação entre pares carregados juntos
- `base/backend-base` — tabela "Adaptação por Framework" substituída por frase de roteamento (a tabela vive em `domains/glpi`, que prevalece)
- `base/spec-base` ↔ `domains/spec-review` — SCOPE em spec-base reduzido a definições conceituais; checklist operacional só em spec-review
- `base/frontend-base` — seções Segurança e Performance viraram ponteiros (`domains/security`, `ui-components`/`languages/vue`)
- `domains/ui-components` — §8 Performance aponta para `languages/vue`, mantendo só itens específicos de componente; `references/component-api.ts` e `composables.ts` agora referenciados
- `domains/api-rest` — JWT alinhado com `security` (15 min); `Idempotency-Key` consolidado; Caching fundido em 1 bloco; Rate Limiting restrito ao contrato HTTP + ponteiro
- `domains/user-experience` e `domains/database` — ajustes menores de duplicação e ponteiros

#### Agentes e Commands
- `backend-dev` — restrições GLPI substituídas por ponteiro às Restrições Absolutas de `domains/glpi`; alinhado `Session::checkRight()` como padrão em entry points
- `devops-cicd` — restrição security/devsecops encurtada
- `/fullstack-development:new-feature` — reafirmações da condicional DevOps removidas das Fases 4–5

#### Skills — descriptions e versões
- `domains/security`, `api-rest`, `database`, `forms` — adicionadas *trigger phrases* literais à `description` para melhorar a ativação
- `domains/glpi/vue` — `version` da skill alinhada para `0.2.0`

#### Projeto
- `plugin.json` — versão `0.2.1`; `version:` de todos os 29 `SKILL.md` alinhados a `0.2.1`
- `CLAUDE.md` — nova subseção "Política de progressive disclosure nos SKILL.md" (alvo de corpo ~1.500–2.000 palavras, máx. 1 bloco de código curto por seção, fonte autoritativa única por tópico transversal)
- Descriptions com trigger phrases adicionadas: `ui-components`, `spec-base`, `ci-cd`, `containers`, `iac`, `observability`

### Removido
- `domains/forms/references/rhf-zod-example.tsx` (React Hook Form — fora da stack do plugin)
- `domains/ui-components/references/storybook-example.ts` e `testing-examples.ts` (incoerentes com a nota "testes via PHPUnit, sem runner JS")

## [0.2.0] - 2026-06-10

### Adicionado

#### Agentes
- `devops-cicd` — DevOps, CI/CD, containerização, infraestrutura como código e observabilidade (color yellow)

#### Skills base
- `base/devops-base` — fundamentos de DevOps: cultura, princípios transversais, DevSecOps, métricas DORA e navegação entre os domínios

#### Skills de domínio
- `domains/ci-cd` — pipelines, estágios, gates de qualidade e estratégias de deploy (exemplos GitHub Actions/GitLab CI)
- `domains/containers` — Docker e Kubernetes (imagens multi-stage, probes, limites, scan e registries)
- `domains/openshift` — especificidades do OpenShift sobre Kubernetes (Route, SCC `restricted-v2`, BuildConfig/ImageStream, S2I, `oc`, OpenShift GitOps)
- `domains/azure-devops` — Azure Pipelines (stages/jobs/steps, service connections, variable groups/Key Vault, environments com approvals, deployment strategies)
- `domains/iac` — infraestrutura como código e GitOps (Terraform/Pulumi, state, drift, ArgoCD/Flux, secrets)
- `domains/observability` — três pilares (métricas/logs/traces), OpenTelemetry, golden signals, SLI/SLO/error budget e alerting acionável
- `domains/devsecops` — segurança no pipeline e na infraestrutura (SAST/SCA/DAST, IaC/image scanning, SBOM/cosign, OIDC, supply chain)

### Alterado

#### Commands
- `/fullstack-development:new-feature` — orquestração condicional do `devops-cicd`: quando a demanda tem solicitações explícitas de DevOps, o `spec-dev` gera uma seção DevOps na spec e o `devops-cicd` revisa apenas essa seção, restrito ao seu escopo

#### Skills de domínio
- `domains/security` — adicionada seção `## Referências` com cross-links (incl. `devsecops`); escopo reafirmado como segurança de aplicação web/API, complementar ao `devsecops` (pipeline/infra)

#### Projeto
- `plugin.json` — versão `0.2.0` e `description` atualizada para incluir o eixo DevOps/CI-CD
- `CLAUDE.md` — documentação do conjunto devops, das assimetrias intencionais (`ci-cd` inline vs `azure-devops`; `security` vs `devsecops` por audiência) e dos gatilhos de split futuro
- Precedência de carregamento: skills de plataforma (`openshift`/`azure-devops`) complementam as genéricas; `security` (app) e `devsecops` (pipeline/infra) separadas por audiência

## [0.1.0] - 2026-05-28

### Adicionado

#### Agentes
- `spec-dev` — revisão e validação de especificações de features para desenvolvimento com IA
- `backend-dev` — desenvolvimento backend com boas práticas por linguagem e domínio
- `frontend-dev` — desenvolvimento frontend com foco em componentes, formulários e UX

#### Skills base
- `base/spec-base` — fundamentos de especificação para IA
- `base/backend-base` — arquitetura e padrões backend
- `base/frontend-base` — arquitetura e padrões frontend

#### Skills de domínio
- `domains/spec-review` — critérios de revisão de especificações
- `domains/api-rest` — padrões REST, OpenAPI e respostas HTTP
- `domains/database` — modelagem, queries, transações e controle de acesso
- `domains/security` — OWASP, autenticação, CSRF, CORS e upload seguro
- `domains/forms` — formulários, validação e integração com APIs externas
- `domains/ui-components` — componentes UI, acessibilidade e design tokens
- `domains/user-experience` — UX, fluxos de usuário e boas práticas de interface
- `domains/glpi` — desenvolvimento de plugins GLPI 10.x com sub-skills especializadas:
  - `glpi/ajax-handlers` — padrões de endpoints AJAX no GLPI
  - `glpi/form-templates` — templates de formulários e dropdowns GLPI
  - `glpi/plugin-creation` — estrutura e ciclo de criação de plugins
  - `glpi/vue` — integração Vue.js em plugins GLPI via Twig

#### Skills de linguagem
- `languages/python` — Python moderno, type hints, async e testes
- `languages/php` — PHP 8.3, tipos, padrões e segurança
- `languages/javascript` — ES6+, async, módulos e DOM
- `languages/vue` — Vue.js, Composition API, estado e roteamento
- `languages/twig` — herança de templates, macros e performance
- `languages/html` — semântica, acessibilidade e Bootstrap 5

#### Commands
- `/fullstack-development:review-spec` — revisão completa de especificação de feature
- `/fullstack-development:new-feature` — iniciar desenvolvimento de nova feature
- `/fullstack-development:code-review` — revisão de código fullstack

#### Projeto
- Manifesto do plugin (`plugin.json`) com nome `fullstack-development` v0.1.0
- Documentação do projeto (`CLAUDE.md`) com estrutura, agentes e decisões de design
- Precedência de carregamento de skills: GLPI > Languages > Domains

[0.8.0]: https://github.com/RatadoColab/gaten-claude-plugin/releases/tag/v0.8.0
[0.7.2]: https://github.com/RatadoColab/gaten-claude-plugin/releases/tag/v0.7.2
[0.7.1]: https://github.com/RatadoColab/gaten-claude-plugin/releases/tag/v0.7.1
[0.7.0]: https://github.com/RatadoColab/gaten-claude-plugin/releases/tag/v0.7.0
[0.6.1]: https://github.com/RatadoColab/gaten-claude-plugin/releases/tag/v0.6.1
[0.6.0]: https://github.com/RatadoColab/gaten-claude-plugin/releases/tag/v0.6.0
[0.5.0]: https://github.com/RatadoColab/gaten-claude-plugin/releases/tag/v0.5.0
[0.4.0]: https://github.com/RatadoColab/gaten-claude-plugin/releases/tag/v0.4.0
[0.3.0]: https://github.com/RatadoColab/gaten-claude-plugin/releases/tag/v0.3.0
[0.2.1]: https://github.com/RatadoColab/gaten-claude-plugin/releases/tag/v0.2.1
[0.2.0]: https://github.com/RatadoColab/gaten-claude-plugin/releases/tag/v0.2.0
[0.1.0]: https://github.com/RatadoColab/gaten-claude-plugin/releases/tag/v0.1.0
