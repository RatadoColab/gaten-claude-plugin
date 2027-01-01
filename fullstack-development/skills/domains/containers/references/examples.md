# Containers — Exemplos

## Dockerfile/Containerfile multi-stage (Node.js)

Comentários ficam sempre em linha própria: só a linha que começa com `#` é comentário; um `#` no
meio da linha vira argumento da instrução (em `USER node # ...`, o comentário entraria no nome do
usuário).

```dockerfile
# syntax=docker/dockerfile:1

# Estágio de build com toolchain completo (inclui devDependencies)
FROM node:26-alpine AS build
WORKDIR /app
COPY package*.json ./
# Instalação reproduzível a partir do lockfile
RUN npm ci
COPY . .
RUN npm run build

# Estágio só com as dependências de produção
FROM node:26-alpine AS deps
WORKDIR /app
COPY package*.json ./
RUN npm ci --omit=dev

# Imagem final mínima, somente runtime
FROM node:26-alpine AS runtime
WORKDIR /app
ENV NODE_ENV=production
# Arquivos copiados pertencem ao root por padrão; --chown entrega ao usuário da aplicação
COPY --from=deps --chown=node:node /app/node_modules ./node_modules
COPY --from=build --chown=node:node /app/dist ./dist
# Usuário não-root já presente na imagem oficial
USER node
EXPOSE 3000
# O script precisa estar na imagem e sair com 0 (saudável) ou 1 (não saudável); 2 é reservado
HEALTHCHECK CMD node dist/healthcheck.js || exit 1
CMD ["node", "dist/server.js"]
```

Com Podman/Buildah, o `HEALTHCHECK` só é gravado se o build usar `podman build --format docker`;
no formato OCI (o padrão), a instrução é ignorada.

---

## Variante com pin por digest e labels OCI

Mesmo Dockerfile acima, trocando a base por tag pela mesma imagem fixada por digest e adicionando
rastreabilidade até o commit de origem:

```dockerfile
# syntax=docker/dockerfile:1

# Digest imutável em vez de tag — a tag "26-alpine" pode ser sobrescrita no registry
FROM node:26-alpine@sha256:<digest> AS build
WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY . .
RUN npm run build

FROM node:26-alpine@sha256:<digest> AS deps
WORKDIR /app
COPY package*.json ./
RUN npm ci --omit=dev

FROM node:26-alpine@sha256:<digest> AS runtime
# ARG precisa ser declarado no estágio que o usa (ou num estágio-base dele): sem estas
# linhas, $GIT_SHA e $VERSION chegam vazios ao LABEL
ARG GIT_SHA
ARG VERSION
WORKDIR /app
ENV NODE_ENV=production
COPY --from=deps --chown=node:node /app/node_modules ./node_modules
COPY --from=build --chown=node:node /app/dist ./dist
USER node
EXPOSE 3000
HEALTHCHECK CMD node dist/healthcheck.js || exit 1

# Rastreabilidade: liga a imagem publicada ao commit/versão que a gerou
LABEL org.opencontainers.image.source="https://github.com/org/app" \
      org.opencontainers.image.revision="$GIT_SHA" \
      org.opencontainers.image.version="$VERSION"

CMD ["node", "dist/server.js"]
```

```bash
docker build --build-arg GIT_SHA="$(git rev-parse HEAD)" --build-arg VERSION=1.4.2 -t app:1.4.2 .
```

O digest fixado não se atualiza sozinho: deixar o Dependabot abrir PRs agendados com o
digest novo, para não congelar a base sem patches.

---

## Build secret (registry npm privado)

`ARG` e `ENV` ficam gravados na imagem final; o secret de build é montado só durante o `RUN` e não
entra em nenhuma camada:

```dockerfile
# syntax=docker/dockerfile:1
FROM node:26-alpine AS build
WORKDIR /app
COPY package*.json ./
RUN --mount=type=secret,id=npmrc,target=/root/.npmrc npm ci
```

```bash
docker build --secret id=npmrc,src=$HOME/.npmrc .
podman build --secret id=npmrc,src=$HOME/.npmrc .
```
