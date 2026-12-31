# Azure Pipelines — Exemplo completo (build → scan → deploy no OpenShift)

```yaml
trigger:
  branches: { include: [main, develop] }
pr:                                   # só GitHub/Bitbucket Cloud; em Azure Repos, usar branch policy
  branches: { include: [main] }

pool: { vmImage: 'ubuntu-latest' }

variables:
  - group: prod-secrets                  # secrets via Key Vault
  - name: imageTag
    value: $(Build.SourceVersion)
  - name: acrLoginServer
    value: myregistry.azurecr.io         # login server do ACR da service connection
  - name: ocpProject
    value: minha-app                     # Project alvo (o oc-setup não garante o namespace ativo)

stages:
  - stage: Build
    jobs:
      - job: build_test
        steps:
          - task: UseNode@1                             # versão fixada no repositório
            inputs:
              versionSource: fromFile
              versionFilePath: .nvmrc
          - script: npm ci
          - script: npm run lint
          - script: npm test -- --coverage
          - script: npm audit --audit-level=high      # SCA
          - task: Docker@2                              # build + push imutável
            inputs:
              command: buildAndPush
              containerRegistry: acr-connection         # Docker Registry, workload identity federation
              repository: api
              Dockerfile: Dockerfile                    # explícito; o padrão pega o 1º **/Dockerfile
              tags: $(imageTag)

  - stage: DeployProd
    dependsOn: Build
    # só a main chega a produção; push na develop e validação de PR param no Build
    condition: and(succeeded(), eq(variables['Build.SourceBranch'], 'refs/heads/main'))
    jobs:
      - deployment: deploy
        environment: production                         # exige approval configurado
        # cluster sem rota a partir da nuvem: pool self-hosted ou Managed DevOps Pool na rede privada
        strategy:
          runOnce:
            deploy:
              steps:
                - task: oc-setup@2                       # requer a extensão "Red Hat OpenShift" na org
                  inputs: { openshiftService: 'ocp-connection' }   # conexão do tipo OpenShift
                - script: |
                    oc set image deployment/api -n $(ocpProject) \
                      api=$(acrLoginServer)/api:$(imageTag)   # mesma imagem do Build
                    oc rollout status deployment/api -n $(ocpProject) --timeout=5m
```

## Preparação no cluster

Token da ServiceAccount usada na service connection (*Token Authentication*). Desde o OpenShift 4.16
o secret de token longo não é mais gerado automaticamente:

```yaml
apiVersion: v1
kind: Secret
metadata:
  name: azdo-deployer-token
  namespace: minha-app
  annotations:
    kubernetes.io/service-account.name: azdo-deployer
type: kubernetes.io/service-account-token
```

Dar à ServiceAccount só o papel necessário no Project (ex.: `oc adm policy add-role-to-user edit -z
azdo-deployer -n minha-app`) e guardar o token só na service connection. Para o cluster puxar a
imagem do ACR, criar um pull secret com credencial de leitura do registry e ligá-lo à ServiceAccount
que roda o pod: `oc secrets link default acr-pull --for=pull -n minha-app`.
