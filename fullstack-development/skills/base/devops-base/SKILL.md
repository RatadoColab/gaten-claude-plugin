---
name: devops-base
description: This skill should be used when planning or implementing DevOps and CI/CD work. Covers DevOps culture, automation principles, shift-left and DevSecOps, immutability, idempotency, the five DORA metrics, and how to navigate the CI/CD, containers, Podman, Kubernetes, OpenShift, Azure DevOps, IaC, observability, and DevSecOps domains.
---

# DevOps Base — Fundamentos de DevOps e CI/CD

## Visão Geral

Fornece os princípios culturais e técnicos transversais ao trabalho de DevOps, independente de
ferramenta ou plataforma. As práticas detalhadas de cada disciplina ficam nas skills de domínio
(`ci-cd`, `containers`, `podman`, `kubernetes`, `openshift`, `azure-devops`, `iac`, `observability`,
`devsecops`); esta base estabelece o vocabulário comum, os princípios inegociáveis e a forma de
medir sucesso.

DevOps é a união de cultura, práticas e ferramentas que encurta o ciclo entre uma mudança de
código e sua entrega em produção com segurança e confiabilidade.

## Cultura DevOps

- **Responsabilidade compartilhada:** desenvolvimento e operações compartilham a propriedade do
  ciclo de vida — "you build it, you run it"
- **Colaboração sobre silos:** remover barreiras entre dev, ops, QA e segurança
- **Postmortems sem culpa (blameless):** falhas são oportunidades de aprendizado sistêmico, não de
  punição individual
- **Melhoria contínua:** medir, experimentar, ajustar — pequenos incrementos frequentes
- **Feedback rápido:** encurtar o ciclo entre ação e sinal (testes, deploy, observabilidade)

## Princípios Fundamentais

- **Automatize tudo:** build, teste, deploy, provisionamento e rollback devem ser automáticos e
  reproduzíveis — passos manuais são fonte de erro e gargalo
- **Shift-left:** mover validação (testes, segurança, qualidade) o mais cedo possível no ciclo,
  reduzindo o custo de corrigir defeitos
- **Fail fast:** detectar e sinalizar falhas o quanto antes; pipeline quebrado bloqueia a entrega
- **Idempotência:** executar a mesma operação de provisionamento/deploy múltiplas vezes produz o
  mesmo estado final — base de IaC e automação confiável
- **Imutabilidade:** infraestrutura e artefatos não são alterados in-place; são reconstruídos a
  partir de definições versionadas, eliminando drift e "snowflake servers"
- **Tudo como código:** infraestrutura, pipelines, configuração e políticas vivem em controle de
  versão (Git como fonte da verdade)
- **Versionamento e rastreabilidade:** todo artefato e mudança são versionados e auditáveis

## DevSecOps — Segurança Integrada

Segurança é responsabilidade de todos e deve estar embutida no pipeline, não ser uma etapa final — práticas completas (scans SAST/SCA/DAST/IaC, secrets, SBOM, supply chain) em `domains/devsecops/SKILL.md`. Para segurança de aplicação web/API (OWASP Top 10:2025), ver `domains/security/SKILL.md`.

## Métricas DORA

As cinco métricas DORA (DevOps Research and Assessment) medem a performance de entrega de software
e devem guiar a melhoria contínua. Desde o relatório de 2024 elas se agrupam em dois fatores:
**throughput** (vazão) e **instabilidade**:

| Fator         | Métrica                             | O que mede                                                         | Direção desejada |
|---------------|-------------------------------------|--------------------------------------------------------------------|------------------|
| Throughput    | **Change lead time**                | Tempo do commit em controle de versão até o deploy em produção     | Menor            |
| Throughput    | **Deployment frequency**            | Quantos deploys em produção por período (ou o intervalo entre eles) | Maior            |
| Throughput    | **Failed deployment recovery time** | Tempo para recuperar de um deploy que falhou e exigiu intervenção  | Menor            |
| Instabilidade | **Change fail rate**                | % de deploys que exigem intervenção imediata (rollback, hotfix)    | Menor            |
| Instabilidade | **Deployment rework rate**          | % de deploys não planejados, feitos por causa de incidente em produção | Menor        |

- **Failed deployment recovery time** substituiu o antigo MTTR (2023): conta só a recuperação de
  falhas causadas por mudança em produção, não de quedas externas (ex.: datacenter)
- Velocidade e estabilidade não são trade-off: os melhores times vão bem nas cinco métricas ao mesmo
  tempo, usando canary releases e feature flags para reduzir risco
- Aplicar no nível da aplicação ou serviço e comparar o time com ele mesmo ao longo do tempo — não
  comparar aplicações muito diferentes nem fazer ranking entre times
- Não transformar as métricas em meta: metas impostas levam o time a "jogar" com os números
- Métricas de entrega dizem *o que* acontece, não *por quê*: combinar com sinais de capacidades,
  plataforma e bem-estar do time — não otimize um número isolado
- Adoção de IA no desenvolvimento aumenta o volume de mudanças: sem testes automatizados fortes,
  controle de versão maduro e feedback rápido, a estabilidade da entrega cai (relatório DORA 2025)
- Coleta: o GitLab (tier Ultimate) calcula nativamente as quatro métricas originais (sem rework
  rate) a partir de deploys, merge requests e incidentes; em GitHub Actions e Jenkins os dados de
  deploy/build existem, mas calcular DORA exige instrumentação ou integração

## Fluxo de Trabalho Recomendado

1. **Entender o contexto:** stack, ambientes, plataforma de CI, restrições de compliance
2. **Definir como código:** pipeline, infraestrutura e configuração versionados
3. **Automatizar o caminho crítico:** build → teste → scan → deploy → verificação
4. **Tornar reversível:** todo deploy deve ter estratégia de rollback clara
5. **Observar:** instrumentar métricas, logs e traces antes de considerar pronto
6. **Iterar:** medir DORA, identificar gargalos, melhorar incrementalmente

## Precedência de Skills de Domínio

Ao trabalhar uma tarefa de DevOps, carregar o domínio pertinente sobre esta base:

| Tarefa                                          | Skill de domínio a carregar          |
|-------------------------------------------------|--------------------------------------|
| Pipeline, build, testes, deploy, releases       | `domains/ci-cd/SKILL.md`       |
| Pipeline no Azure DevOps / Azure Pipelines      | `domains/azure-devops/SKILL.md` (+ `ci-cd`) |
| Imagem OCI, Containerfile/Dockerfile, registries | `domains/containers/SKILL.md`  |
| Runtime rootless em host único, Quadlet/systemd | `domains/podman/SKILL.md` (+ `containers`) |
| Manifests Kubernetes, workloads, probes, Gateway API, Helm/Kustomize | `domains/kubernetes/SKILL.md` (+ `containers`) |
| Deploy/manifests no OpenShift (Route, SCC, oc)  | `domains/openshift/SKILL.md` (+ `kubernetes`) |
| Terraform/IaC, GitOps, provisionamento, secrets | `domains/iac/SKILL.md`         |
| Métricas, logs, traces, alertas, SLO/SLI        | `domains/observability/SKILL.md` |
| Scans no pipeline, IaC/image scanning, SBOM, supply chain, secrets | `domains/devsecops/SKILL.md` |

> `podman` e `kubernetes` são mutuamente exclusivas por tarefa — host único gerenciado por systemd
> **ou** cluster orquestrado, nunca as duas ao mesmo tempo.

## Referências

- [`references/shell-pitfalls.md`](references/shell-pitfalls.md) — armadilhas de scripts bash de teste e automação (`set -e` com verificação negativa e `pipefail`, `kill 0`, `pkill -f`, `git stash`, sandbox)
- [DORA — DevOps Research and Assessment](https://dora.dev/)
- [DORA — Software delivery performance metrics](https://dora.dev/guides/dora-metrics/)
- [Google SRE Book](https://sre.google/books/)
- [OWASP CI/CD Security Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/CI_CD_Security_Cheat_Sheet.html)
