# gaten-claude-plugin

Marketplace local de plugins Claude Code mantido pela equipe **Equipe GATEN**.

## O que é isso?

Este repositório centraliza plugins reutilizáveis para o [Claude Code](https://claude.ai/code), organizados para uso compartilhado pela equipe. Cada plugin é um diretório autocontido com agentes, skills e commands prontos para carregar em qualquer projeto.

## Plugins disponíveis

| Plugin | Versão | Descrição |
|--------|--------|-----------|
| [`fullstack-development`](./fullstack-development/) | 0.8.0 | Desenvolvimento fullstack e mobile com agentes especializados em spec, backend, frontend, DevOps/CI-CD e mobile (Android/Flutter) |
| [`video-production`](./video-production/) | 0.1.0 | Edição de vídeo com FFmpeg para quem não é editor: cortes, legendas, áudio, qualidade, cor, efeitos, títulos e exportação para cada destino |

## Como usar

### Carregando um plugin no Claude Code

```bash
# Apontar o Claude Code para este diretório de plugins
cc --plugin-dir /caminho/para/gaten-claude-plugin
```

### Verificar o que foi carregado

```bash
# Dentro de uma sessão Claude Code
/agents       # lista agentes disponíveis
/skills       # lista skills carregadas
```

## Plugin: fullstack-development

Plugin modular para desenvolvimento fullstack com agentes especializados por área de atuação.

### Agentes

| Agente | Cor | Gatilhos típicos |
|--------|-----|-----------------|
| `spec-dev` | blue | "revise esta spec", "valide a especificação" |
| `backend-dev` | green | "desenvolva o backend", "implemente a API", "crie o endpoint" |
| `frontend-dev` | cyan | "desenvolva o frontend", "crie o componente", "implemente o formulário" |
| `devops-cicd` | yellow | "crie o pipeline", "configure o CI/CD", "configure o Azure DevOps", "escreva o Dockerfile/Containerfile", "crie a unidade Quadlet (Podman)", "crie o manifest Kubernetes", "faça deploy no OpenShift", "provisione a infraestrutura" |
| `mobile-dev` | magenta | "desenvolva o app Android", "crie a tela em Compose", "implemente a ViewModel", "configure o Gradle", "crie o app Flutter", "implemente o widget Flutter" |
| `security-reviewer` | red | "audite a segurança da release" |

Os agentes só são usados quando pedidos pelo nome; o fluxo normal acontece na conversa principal.

### Slash commands

```
/fullstack-development:review-spec    — revisão completa de especificação de feature
/fullstack-development:new-feature    — iniciar desenvolvimento de nova feature
/fullstack-development:new-bugfix     — corrigir um bug: reprodução → causa raiz → revisão de domínio → correção com teste de regressão
/fullstack-development:release-review — revisão pré-release, uma vez por versão
```

### Skills incluídas

**Índice:** `fullstack-router` — única skill visível na conversa; indica quais skills ler conforme a tarefa e a stack detectada na abertura da sessão

**Base** (carregadas automaticamente por cada agente):
- `spec-base`, `backend-base`, `frontend-base`, `devops-base`, `mobile-base`

**Domínios:**
- `spec-review`, `api-rest`, `database`, `security`, `debugging`, `forms`, `ui-components`, `user-experience`
- DevOps/CI-CD: `ci-cd`, `containers`, `podman`, `kubernetes`, `openshift`, `azure-devops`, `iac`, `observability`, `devsecops`
- `glpi-10` — plugins GLPI 10.0.x, com sub-skills: `ajax-handlers`, `form-templates`, `plugin-creation`, `vue`
- `glpi-11` — plugins GLPI 11, com sub-skills: `ajax-handlers`, `form-templates`, `plugin-creation`, `vue`
- `glpi-12` — plugins GLPI 12, com sub-skills: `ajax-handlers`, `form-templates`, `plugin-creation`, `vue`. As três árvores GLPI são carregadas de forma mutuamente exclusiva conforme a versão-alvo detectada
- Mobile: `android-architecture`, `jetpack-compose`, `flutter`

**Linguagens:**
- `python`, `php`, `javascript`, `nodejs`, `golang`, `vue`, `twig`, `html`
- Mobile: `kotlin`, `gradle`, `dart`

**Precedência de carregamento:** GLPI > Languages > Domains — "GLPI" refere-se à árvore da versão detectada (`glpi-10`, `glpi-11` ou `glpi-12`, nunca mais de uma ao mesmo tempo, exceto em tarefa de migração)

**Progressive disclosure:** cada `SKILL.md` mantém o corpo enxuto (~1.500–2.000 palavras) com o detalhamento (catálogos, exemplos longos) extraído para `references/` por tópico, carregados apenas quando necessários — foco em economia de tokens, evitando carregar conteúdo fora do contexto da tarefa.

## Plugin: video-production

Plugin para editar vídeos conversando, com o FFmpeg da própria máquina. O pedido é em português ("tire os silêncios", "coloque legenda", "exporte para o Reels"); o Claude mede o vídeo, propõe um plano, espera a aprovação e entrega o resultado na pasta `edit/`, sem alterar o original.

- **Instalação:** precisa do FFmpeg 6.1 ou mais novo e do Python 3. Os passos por sistema (Linux, macOS e Windows) estão no [README do plugin](./video-production/README.md).
- **Comando:** `/video-production:new-edit <pasta-ou-arquivo>` conduz uma edição do começo ao fim.
- **Skills:** `video-production-router` é a única visível na conversa e indica as outras: `video-base`, `cutting`, `transcription`, `captions`, `audio`, `quality`, `color`, `effects`, `motion-graphics` e `export`.

## Estrutura do repositório

```
gaten-claude-plugin/
├── .claude-plugin/
│   └── marketplace.json          ← registro de plugins do marketplace
├── fullstack-development/        ← plugin fullstack
│   ├── .claude-plugin/
│   │   └── plugin.json           ← manifesto do plugin
│   ├── agents/                   ← spec-dev, backend-dev, frontend-dev, devops-cicd, mobile-dev, security-reviewer
│   ├── commands/                 ← review-spec, new-feature, new-bugfix, release-review
│   ├── hooks/                    ← detecção de stack e liberação de leitura das skills
│   ├── scripts/                  ← verificação do índice de skills
│   ├── evals/                    ← casos de teste de disparo do índice
│   ├── skills/                  ← cada skill: SKILL.md + references/ (detalhes sob demanda)
│   │   ├── fullstack-router/     ← índice de skills
│   │   ├── base/                 ← skills base por agente
│   │   ├── domains/              ← skills de domínio (inclui glpi-10/, glpi-11/ e glpi-12/)
│   │   └── languages/            ← skills por linguagem
│   ├── CLAUDE.md
│   └── CHANGELOG.md
├── video-production/             ← plugin de edição de vídeo
│   ├── .claude-plugin/
│   │   └── plugin.json           ← manifesto do plugin
│   ├── commands/                 ← new-edit
│   ├── hooks/                    ← detecção do FFmpeg e liberação de leitura das skills
│   ├── scripts/                  ← verificação das skills e geração dos vídeos de teste
│   ├── tests/                    ← suíte estática e de hooks
│   ├── evals/                    ← casos de disparo do índice e de cada skill
│   ├── skills/                   ← video-production-router/, base/ e domains/
│   ├── CLAUDE.md
│   ├── README.md
│   └── CHANGELOG.md
└── README.md
```

## Adicionando um novo plugin

1. Crie um diretório com o nome do plugin na raiz deste repositório.
2. Adicione o manifesto `.claude-plugin/plugin.json` com `name`, `version`, `description` e `author`.
3. Registre o plugin em `.claude-plugin/marketplace.json`:

```json
{
  "name": "gaten-marketplace",
  "owner": { "name": "Equipe GATEN" },
  "plugins": [
    {
      "name": "nome-do-plugin",
      "source": "./nome-do-plugin",
      "description": "Descrição breve do plugin"
    }
  ]
}
```

## Autores

- André Proto — <andre.proto@gmail.com>
- Aparecido Hermogenes Leite — <soulrunna@gmail.com>
