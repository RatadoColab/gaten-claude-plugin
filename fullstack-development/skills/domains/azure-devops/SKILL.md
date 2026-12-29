---
name: azure-devops
description: This skill should be used when designing or implementing CI/CD pipelines on Azure DevOps (Azure Pipelines). Covers the YAML pipeline structure (stages/jobs/steps), triggers, agent pools, variable groups and Azure Key Vault integration, service connections, environments with approvals and gates, deployment jobs and strategies (runOnce, rolling, canary), pipeline templates, and azure-pipelines.yml examples deploying to OpenShift.
---

# Azure DevOps — Azure Pipelines

## Visão Geral

Diretrizes específicas para construir pipelines de CI/CD no Azure DevOps usando Azure Pipelines em
YAML (`azure-pipelines.yml`), versionado no repositório. Carregar junto de `ci-cd` — aqui ficam
apenas os conceitos próprios da plataforma. Os princípios gerais (fail fast, build once/deploy many,
gates de qualidade) vêm de `ci-cd`.

> Preferir **pipelines YAML** aos *classic pipelines* (editor visual): YAML é pipeline-como-código,
> revisável e versionado. A organização pode desligar a criação de classic pipelines (Organization
> settings → Pipelines → Settings); a Microsoft anunciou essa opção ligada por padrão nas
> organizações criadas depois de mar/2023.

---

## Princípios Fundamentais

- **Pipeline-como-código YAML:** definir em `azure-pipelines.yml` versionado e revisado como código
- **Build once, deploy many:** herdar de `ci-cd` — buildar o artefato uma vez e promovê-lo entre
  environments via tag imutável (`$(Build.SourceVersion)`)
- **Secrets sempre via cofre:** integrar variable groups ao Azure Key Vault; nunca segredo em texto
  puro no YAML
- **Menor privilégio nas service connections:** a credencial só pode fazer o que o deploy exige
- **Gates antes de produção:** environments com approvals/checks bloqueiam deploys não aprovados
- **Recursos protegidos autorizados por pipeline:** service connections, environments, agent pools,
  variable groups e secure files liberados só para os pipelines que precisam — nunca *Open access*

---

## Estrutura do Pipeline

Hierarquia de cima para baixo:

| Nível       | Papel                                                          |
|-------------|----------------------------------------------------------------|
| **stage**   | Fase macro do fluxo (Build, Test, Deploy); roda em sequência ou paralelo |
| **job**     | Unidade que roda em um agente; jobs de um stage rodam em paralelo por padrão |
| **step**    | Ação individual: `task:` (tarefa pronta) ou `script:`/`bash:` (comando) |
| **pool**    | Agente que executa o job: Microsoft-hosted, Managed DevOps Pool ou self-hosted |

- **Triggers:** `trigger` (CI por push em branches) e `pr` (validação de pull request)
- **`pr:` só vale para GitHub e Bitbucket Cloud:** em **Azure Repos Git** o bloco é ignorado; a validação
  de PR vem de uma *branch policy* de **build validation** na branch alvo, que aponta para o pipeline
- **Agent pools:**
  - *Microsoft-hosted:* efêmero, sem manutenção; o rótulo `ubuntu-latest` troca de versão do SO com o
    tempo, então fixar `ubuntu-24.04` quando o build depender dela
  - *Managed DevOps Pools:* agentes gerenciados pela Microsoft que podem entrar na rede privada da
    empresa (GA desde nov/2024; substituto recomendado dos pools de VM Scale Set)
  - *Self-hosted:* controle total, com manutenção e patch por conta do time — útil para alcançar
    recursos on-prem como um cluster OpenShift sem rota a partir da nuvem

---

## Variáveis e Secrets

- **Variable groups:** agrupam variáveis reutilizáveis entre pipelines (Library → Variable groups)
- **Azure Key Vault:** ligar um variable group ao Key Vault para injetar secrets em runtime — nunca
  colocar segredos em texto puro no YAML. Só os nomes dos secrets ficam no grupo e o valor é lido a
  cada run; um secret novo no vault precisa ser adicionado ao grupo manualmente. A service connection
  precisa de *Get* e *List* nos secrets do vault
- **Secret variables:** marcar variáveis sensíveis como `secret`; o valor é mascarado nos logs, mas
  pedaços dele e valores estruturados (JSON) podem escapar — nunca dar `echo` em segredo
- Referenciar variáveis com `$(nome)`. Um secret **não** vira variável de ambiente sozinho: mapear no
  step com `env:` (ex.: `env: { DB_PASS: $(dbPassword) }`) e nunca passá-lo na linha de comando

```yaml
variables:
  - group: prod-secrets        # variable group ligado ao Key Vault
  - name: imageTag
    value: $(Build.SourceVersion)   # hash do commit como tag imutável
```

> Ver `domains/devsecops/SKILL.md` para gestão de secrets e credenciais (OIDC) no pipeline.

---

## Service Connections

- Autenticam o pipeline a recursos externos: container registries, clouds, clusters Kubernetes/OpenShift
- **Azure (Resource Manager, Key Vault, ACR):** usar **workload identity federation** (OIDC) com app
  registration ou managed identity — sem segredo para guardar nem expirar. A conexão *Docker Registry*
  para ACR também oferece essa opção. Converter conexões antigas com client secret
- **OpenShift:** as tasks `oc-*` da extensão "Red Hat OpenShift" usam uma service connection do tipo
  **OpenShift** (da própria extensão), com *Token Authentication* de um **ServiceAccount** dedicado,
  com papel só no Project alvo. Desde o OpenShift 4.16 o cluster não gera mais o secret de token
  longo da ServiceAccount: criar o secret `kubernetes.io/service-account-token` à mão (exemplo na
  reference). Com tasks genéricas (`Kubernetes@1`, `KubernetesManifest@1`), a conexão é do tipo
  Kubernetes, com o mesmo token
- Aplicar menor privilégio: a credencial só deve poder fazer o que o deploy exige

---

## Environments, Approvals e Gates

- **Environment:** alvo lógico de deploy (ex.: `staging`, `production`) com histórico e rastreabilidade
- **Approvals & checks:** configurados no recurso (environment, service connection, pool...) pela
  interface web, **não no YAML** — quem edita o pipeline não consegue pular o gate. Checks principais:
  *Approvals*, *Branch control* (só branches autorizadas), *Business hours*, *Exclusive lock* (um run
  por vez; `lockBehavior: sequential | runLatest` no stage), *Required template*, *Query Azure Monitor
  alerts* e *Invoke REST API / Azure Function* como gate automático
- **Stage de produção só na branch de release:** com `trigger`/`pr` em mais de uma branch, pôr
  `condition` no stage de deploy (o approval não deve ser o único filtro). Uma `condition` substitui
  a condição padrão, então manter `succeeded()` junto
- **Deployment job:** job especial (`deployment:`) que registra o deploy no environment e suporta
  estratégias com hooks de ciclo de vida

| Estratégia  | Comportamento                                          | Quando usar              |
|-------------|--------------------------------------------------------|--------------------------|
| **runOnce** | Executa `preDeploy`/`deploy`/`routeTraffic`/`postRouteTraffic`/`on:` uma vez | Padrão            |
| **rolling** | Substitui instâncias em lotes                          | Só para recursos de **VM** do environment |
| **canary**  | Implanta em incrementos (`increments: [10, 20]`) com validação entre eles | Alto risco; exemplo oficial em Kubernetes (AKS) |

Para OpenShift, usar `runOnce` e deixar a troca gradual com o próprio `Deployment` (`RollingUpdate`),
acompanhada por `oc rollout status`; a estratégia `rolling` do Azure Pipelines não se aplica a cluster.

---

## Templates

- Extrair etapas comuns para arquivos de template e reutilizá-las com `extends` ou `- template:` —
  padroniza pipelines entre projetos e centraliza gates de segurança
- **Preferir `extends` para segurança:** o template define a estrutura e só abre pontos de
  customização; `- template:` (include) apenas cola o conteúdo. Exigir o template com o check
  **Required template** na service connection ou no environment de produção
- Templates aceitam `parameters` tipados para customização controlada (`stepList` para steps do
  usuário, `string` com `values` para restringir opções como o pool, `boolean`)

---

## Exemplo — `azure-pipelines.yml` (build → scan → deploy no OpenShift)

Pipeline completo em **`references/azure-pipelines-openshift.md`**. Estrutura: 2 stages (Build com `UseNode@1` lendo o `.nvmrc`, lint/test/SCA + `Docker@2` buildAndPush no ACR via service connection; DeployProd restrito à `main` por `condition: and(succeeded(), eq(variables['Build.SourceBranch'], 'refs/heads/main'))`, com `deployment:` job em `environment: production` exigindo approval), variable group ligado ao Key Vault, tag imutável `$(Build.SourceVersion)` e task `oc-setup@2` (requer a extensão "Red Hat OpenShift" na organização) apontando o `Deployment` para a imagem do ACR, com `-n` explícito nos comandos `oc`. A reference também traz o secret de token da ServiceAccount e o pull secret do ACR no cluster.

---

## Referências

- Ver `domains/ci-cd/SKILL.md` para estágios, gates de qualidade e estratégias de deploy (base desta skill)
- Ver `domains/kubernetes/SKILL.md` para o cluster alvo da service connection Kubernetes/OpenShift
- Ver `domains/openshift/SKILL.md` para o alvo de deploy (Route, SCC, `oc`)
- Ver `domains/containers/SKILL.md` para o build da imagem publicada no registry
- Ver `domains/devsecops/SKILL.md` para SAST/SCA/DAST e gestão de secrets no pipeline
- [Azure Pipelines — YAML schema](https://learn.microsoft.com/azure/devops/pipelines/yaml-schema/)
- [Azure Pipelines — Deployment jobs](https://learn.microsoft.com/azure/devops/pipelines/process/deployment-jobs)
- [Azure Pipelines — Approvals and checks](https://learn.microsoft.com/azure/devops/pipelines/process/approvals)
- [Azure Pipelines — Template security](https://learn.microsoft.com/azure/devops/pipelines/security/templates)
- [Red Hat OpenShift extension para Azure DevOps](https://github.com/redhat-developer/openshift-vsts)
