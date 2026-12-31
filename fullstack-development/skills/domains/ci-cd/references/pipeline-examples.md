# CI/CD — Exemplos de Pipeline

## GitHub Actions

```yaml
name: ci
on:
  push:
    branches: [main, develop]
  pull_request:

jobs:
  build-test:
    runs-on: ubuntu-latest
    permissions:
      contents: read            # menor privilégio
    steps:
      # em produção, fixar cada action por SHA completo do commit (ver domains/devsecops)
      - uses: actions/checkout@v7
      - uses: actions/setup-node@v7
        with:
          node-version-file: '.nvmrc'   # versão fixada no repositório (ex.: 26, LTS ativa)
          cache: 'npm'
      - run: npm ci              # instalação reproduzível
      - run: npm run lint        # gate de estilo
      - run: npm test -- --coverage
      - run: npm audit --audit-level=high   # SCA
```

---

## GitLab CI

```yaml
stages: [test, build, deploy]   # fail fast: testes antes de empacotar

test:
  stage: test
  image: node:26                # mesma linha LTS do .nvmrc
  script:
    - npm ci
    - npm test

build:
  stage: build
  image: docker:29.10.2-cli     # versão fixa; nunca docker:latest
  services:
    - docker:29.10.2-dind
  variables:
    DOCKER_TLS_CERTDIR: "/certs"
  script:
    - echo "$CI_REGISTRY_PASSWORD" | docker login "$CI_REGISTRY" -u "$CI_REGISTRY_USER" --password-stdin
    - docker build -t "$CI_REGISTRY_IMAGE:$CI_COMMIT_SHA" .   # tag imutável por commit
    - docker push "$CI_REGISTRY_IMAGE:$CI_COMMIT_SHA"

deploy_prod:
  stage: deploy
  environment: production       # environment protegido: só "Allowed to deploy" executa
  rules:
    - if: $CI_COMMIT_BRANCH == $CI_DEFAULT_BRANCH
      when: manual              # dentro de rules: bloqueante (allow_failure: false)
  script:
    - ./scripts/deploy.sh "$CI_REGISTRY_IMAGE:$CI_COMMIT_SHA"
```
