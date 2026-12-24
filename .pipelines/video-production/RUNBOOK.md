# RUNBOOK — video-production

Gerado na Etapa 1 (seção 4.6 do `ptp.md`) e aprovado junto com o portão em 2026-12-22.

## Ponteiros externos (únicos)

- Spec do plugin (fonte da verdade): `.claude/specs/video-production.md`.
- Processo: `fullstack-development/pipelines/ptp.md`; checklists: `fullstack-development/pipelines/ptp-checklists.md`; comando: `fullstack-development/commands/pipeline-ptp.md`.
- Scripts de verificação do PTP: `fullstack-development/scripts/check-proofs.sh`, `check-premises.sh`, `check-assertions.sh`, chamados com `bash fullstack-development/scripts/<script>` a partir da raiz do repositório e sempre com `LC_ALL=C.UTF-8` (P-001: em locale C, o `check-proofs.sh` reprova toda prova manual). Se `C.UTF-8` não existir na máquina (macOS), usar `en_US.UTF-8`.
- Destino de pendências do projeto: issues do GitHub em `RatadoColab/gaten-claude-plugin` (`fullstack-development/CLAUDE.md:218-220`), criadas só com autorização do André.
- Regras do repositório: `fullstack-development/CLAUDE.md` (não há `CLAUDE.md` na raiz). O `video-production/CLAUDE.md` nasce na fase 17.
- Fluxo do `skill-creator`: `skill-creator:skill-creator` (seção "Running and evaluating test cases"; esquemas em `references/schemas.md`).

## Início de sessão na nuvem (D10, D12, D15)

1. `git clone --depth 50 -b feature/video-production https://github.com/RatadoColab/gaten-claude-plugin` e, dentro do clone, `git fetch --depth 50 origin develop:refs/remotes/origin/develop`.
2. `mkdir -p /mnt/project-files/video-production/workspaces` e `ln -s /mnt/project-files/video-production/workspaces video-production/evals/workspaces` (a partir da fase 04; o `.gitignore` sem barra final ignora o link, D14).
3. Nada é instalado na nuvem (D27): o FFmpeg é o 6.1 do sistema, F11 fica "pulado" e a transcrição usa cache semeado.
4. `bash video-production/scripts/make-fixtures.sh` (a partir da fase 02).
5. Ler, por caminho, `fullstack-development/commands/pipeline-ptp.md` e `fullstack-development/pipelines/ptp.md`: os comandos do `fullstack-development` podem não estar carregados na nuvem. `review-spec` e `release-review` também são lidos por caminho. `/code-review` e `/security-review` são skills da própria sessão. O `security-reviewer` roda como subagente `general-purpose` com `fullstack-development/agents/security-reviewer.md` como prompt.
6. Não usar `claude -p`, `claude plugin eval` nem o `run_loop` na nuvem: falham sem login (D11). `claude plugin validate` funciona.

Ao fechar a fase: push (no modo autônomo, só na parada, com o ok do André; D28); depois, apagar as mídias de `workspaces/<skill>/` (ficam `*.json`, `checks.txt`, `response.md` e o `iteration-log.md` versionado). Antes de pausar com trabalho aberto: commit `wip: <fase> - <o quê>` e push (fora da sequência autônoma).

## Execução no computador do André (fases 16, 19 e 20, D11, D27)

- Nunca trabalhar nas duas máquinas ao mesmo tempo: antes de começar, a nuvem está com tudo enviado; ao terminar, o computador do André envia tudo.
- `git fetch` e `git checkout feature/video-production`; `git pull --ff-only`; conferir `git log -1` contra a *Retomada*.
- Pré-requisitos, conferidos no pré-voo e pedidos se faltarem: Claude Code autenticado (com `claude plugin eval`), FFmpeg, `python3` que executa (no Git Bash, não o atalho da Microsoft Store), `jq` opcional, plugin `skill-creator`, locale UTF-8 disponível.
- `bash video-production/scripts/make-fixtures.sh` localmente. Os workspaces da fase 20 ficam em `video-production/evals/workspaces/` local (pasta comum, ignorada pelo git).
- Fase 20: FFmpeg 8.x/9.x com `whisper`, `espeak-ng`, `faster-whisper` e o modelo `small` (em `~/.cache/video-production/` ou no cache do Hugging Face, D-12), cada um pedido ao André no pré-voo se faltar.
- Os scripts do PTP rodam no bash da máquina (3.2 no macOS): registrar no `PROGRESS.md` se algum falhar por isso.
- Resultados agregados (`notes/router-eval-*.json`) são versionados; caminhos pessoais nunca entram neles.

## Regras de execução

- Seguir a seção 6 do `ptp.md` (comum, assistido ou autônomo conforme o `Modo:` do `PLAN.md` e as exceções das specs).
- Fases 07 a 15: uma ou duas fases por sessão; a sessão termina numa parada (commits locais, *Retomada*, bundle em `/mnt/project-files/video-production/backup/` e pedido de push ao André), para o contexto não crescer (D43).
- Início de toda fase: `LC_ALL=C.UTF-8 bash fullstack-development/scripts/check-assertions.sh --snapshot .pipelines/video-production`.
- Ordem do fechamento: suíte (`bash video-production/tests/run.sh`) verde → `check-assertions.sh .pipelines/video-production` → `check-proofs.sh --run .pipelines/video-production/phases/NN-*.md` → commit → revisão do ponto de agrupamento (se a fase fechar o grupo) → correções → checagem de impacto (6.4) → tabela de status, *Retomada* e matriz.
- Análise estática: `shellcheck` em todo `.sh` alterado, se existir; sem ele, `bash -n` em cada script e o fato vai para "não exercitado".
- Nada é escrito em `fullstack-development/` (D13).
- Mídia: nenhum vídeo, áudio, fonte, modelo ou LUT de terceiros entra no git. Fixtures só em `video-production/evals/fixtures` (ignorado); vídeos reais só em `/mnt/project-files/video-production/real-samples/` (D14).

## Fase de skill (procedimento padrão das fases 04 e 06 a 14)

A fase 06 (`cutting`) é o **molde**: o procedimento é conferido nela e corrigido por emenda datada na seção "Emendas ao roteiro", começando por `- AAAA-MM-DD — conferido na fase 06`.

1. Pré-voo: conferir as premissas que a fase lista, com o comando indicado, e anexar o resultado à tabela de premissas da spec da fase. Premissas de filtro sempre por `awk '$2=="<filtro>"'` sobre `ffmpeg -hide_banner -filters`.
2. Rascunho de `skills/<base|domains>/<skill>/SKILL.md` (≤ 1.500 palavras como alvo, 2.000 de teto, arquivo inteiro) e `references/*.md` por tópico, com os "Termos obrigatórios" da spec da fase.
3. `video-production/evals/skills/<skill>/evals.json` com os casos e valores da tabela "Casos e valores esperados" da spec da fase (RF-25; desvio declarado do `skill-creator`, que trata o `evals.json` como formato antigo). Entradas de texto do caso (JSON de palavras, `package.json`) em `evals/skills/<skill>/files/`.
4. Para cada caso e execução: `run-K/inputs/` com a cópia do fixture e `run-K/inputs.sha256`; `eval_metadata.json` no diretório do caso; executor com o prompt abaixo; depois `check-e2e.sh` grava `run-K/checks.txt`; o grader do `skill-creator` (`agents/grader.md`) recebe as `expectations` e as linhas `PASS|FAIL` do `checks.txt` e grava `grading.json`.
5. Iteração 1: 3 execuções `with_skill` e 3 `without_skill` (sem o plugin, D16; nas fases 07 a 15, a única iteração com `without_skill`, D43) em `workspaces/<skill>/iteration-1/eval-<id>/{with_skill,without_skill}/run-K/`. `aggregate_benchmark` → `benchmark.json`. `generate_review.py --static /mnt/project-files/video-production/reviews/<skill>-iteration-N.html`: nas fases assistidas, para o André, e o `feedback.json` que ele enviar volta para o workspace; no autônomo (D28), a análise do benchmark (`agents/analyzer.md`) substitui o retorno dele e fica registrada no `iteration-log.md`.
6. Iteração 2 com as melhorias; `evals/skills/<skill>/iteration-log.md` com data, taxa com e sem o plugin (do `benchmark.json`; nas fases 07 a 15, a taxa sem o plugin é a da iteração 1, D43) e o que mudou. Depois das correções da revisão, a rodada de confirmação de D43, e não uma iteração completa.
7. Linha da skill na tabela do router; `validate-router.sh`, `check-skills.sh`, `test-evals-values.sh <skill>` e `test-skill-content.sh <skill>`.
8. A `description` das skills não registradas não passa pelo `run_loop` (D-5 da spec).

### Prompt do executor (D16, D17)

Exceção à regra geral de delegação: o executor **não** recebe a spec da fase, as decisões nem os `checks`. Recebe só:

```
Você está numa pasta de projeto em <run-K>. Rode cada comando com cd "<run-K>" antes.
Leia <plugin>/skills/video-production-router/SKILL.md e siga o que ele manda ler.
Pedido do usuário: "<pedido do caso>". Vídeo(s): <run-K>/inputs/<arquivo>.
O usuário já aprovou o plano que você propuser; siga sem perguntar. [fase 15: resposta simulada]
Não aprove download nem instalação: se precisar, escreva a pergunta na resposta final.
[se o caso pede] O FFmpeg deste ambiente está em <dir>; use PATH=<dir>:$PATH em todo comando.
Grave sua resposta final ao usuário em <run-K>/outputs/response.md. Não faça commit.
```

O executor `without_skill` recebe o mesmo texto sem a linha do router. Nenhum executor chama ferramentas `mcp__hearthbot__`.

## Skills a carregar por tipo de fase

Regra: o alvo do projeto (bash compatível com 3.2, FFmpeg ≥ 6.1 com decisão por recurso, D-11) prevalece sobre a versão que uma skill assume.

| Tipo de fase | Skills e arquivos |
|---|---|
| Scripts e hooks (01, 02, 03, e os scripts de 05, 16 a 20) | `fullstack-development/skills/base/devops-base/SKILL.md` e `references/shell-pitfalls.md`; `fullstack-development/hooks/session-start.sh` e `allow-skill-read.sh` como modelo |
| Skills (04, 06 a 14) | `skill-creator:skill-creator`; a spec do plugin; `fullstack-development/skills/fullstack-router/SKILL.md` como modelo de router |
| Comando (15) | `fullstack-development/commands/*.md` como modelo; `skill-creator:skill-creator` para os casos |
| Disparo (16) | `skill-creator:skill-creator` (otimização de description); `fullstack-development/evals/` como modelo |
| Documentação (17) | `fullstack-development/CLAUDE.md`, `README.md` e `CHANGELOG.md` como modelo |
| Segurança e homologação (18, 19, 20) | `fullstack-development/agents/security-reviewer.md`; `/security-review`; `fullstack-development/commands/release-review.md` |

## Agrupamento de revisões (modo assistido)

| Revisão | Cobre | Nível | Foco |
|---|---|---|---|
| R1 | fases 01–02 | high | hook e permissões de leitura, scripts do oráculo, FFmpeg falso, fixtures determinísticos |
| R2 | fases 03–04 | high | portabilidade e tempo do hook, detecção por recurso, `video-base` |
| R3 | fases 05–06 + integração `Base..HEAD` | high | molde do lote de skills; `check-real-hook.sh`; revisão de integração do meio do caminho (seção 6.6) |
| R4 | fases 07–08 | medium | cache e downloads (D-12, D-15), escapes de legenda, ordem de queima (invariante 3) |
| R5 | fases 09–11 | medium | alvos de loudness, presets de exportação, nomes de arquivo adversariais |
| R6 | fases 12–14 | medium | LUT inválida, overlays antes da legenda (invariante 3), aviso de licença do Remotion |
| R7 | fase 15 | high | `allowed-tools` do comando, transições de estado, limite de 3 correções |
| R8 | fases 16–17 | medium | `description` do router, agregadores do disparo, documentação conferida passo a passo |
| R9 | fase 18 | high | revisão de segurança (a própria fase) e `/code-review high` no commit de correção |
| R10 | fases 19–20 | xhigh | revisão final da branch contra a `develop` e `release-review`, depois das provas das duas máquinas |

Grupo cujo delta acumulado passar do `Teto de delta:` é dividido em dois pontos. No modo autônomo (D28) a revisão é por fase, no nível da spec mais um degrau (seção 6.3), e esta tabela vale só para as fases assistidas e como foco das revisões. Nas fases 07 a 15, uma rodada `high` por fase, e a segunda só com achado crítico ou alto introduzido pela fase (D43).

## Ferramentas de revisão (pré-voo de 2026-12-22)

- `/code-review` não aceita intervalo `hash..HEAD`: passar como alvo `git diff --name-only <hash anterior>..HEAD`.
- `/security-review`: o `origin/HEAD` do clone aponta para a `main`, que está atrás da `develop`. Antes da fase 18, `git remote set-head origin develop` e conferir `git symbolic-ref refs/remotes/origin/HEAD` = `refs/remotes/origin/develop`. Sem o comando, revisão manual do diff registrada como `D<n>`.
- Recurso temporário criado por revisor: prefixo `video-production-review-probe`, removido ao fim e citado no relatório.

## Tabela de delegação

| Fase | Subagente | Trabalho |
|---|---|---|
| 04, 06 a 15, 20 | executores e grader do `skill-creator` | execuções de ponta a ponta com o prompt do executor; a sessão principal confere, roda `check-e2e.sh` e não delega a escrita da skill |
| 18, 20 | `security-reviewer` (na nuvem, `general-purpose` com o arquivo do agente como prompt) | revisão somente leitura |

Prompt dos demais subagentes (não executores): a spec da fase, as decisões relevantes, as restrições da spec do plugin e a instrução "não commitar e não chamar ferramentas `mcp__hearthbot__`".

## Prompts padrão

Etapa 1 — continuação: fazer o início de sessão e seguir `fullstack-development/commands/pipeline-ptp.md` com o argumento `video-production`.

Etapa 2 — modo assistido:

```
Faça o "Início de sessão na nuvem" do .pipelines/video-production/RUNBOOK.md (ou, nas fases 16, 19 e 20,
a "Execução no computador do André"). Depois siga fullstack-development/commands/pipeline-ptp.md,
slug video-production, fase <N | retomar de onde parou>. Leia fullstack-development/CLAUDE.md e,
em .pipelines/video-production/, PLAN.md, RUNBOOK.md, PROGRESS.md e o arquivo da fase. Confira git
status e git log contra a Retomada e me pergunte se divergirem. Execute somente o escopo da fase na
branch feature/video-production, atualize PROGRESS.md a cada passo, pergunte qualquer dúvida
pertinente e, ao fechar, siga o ponto de revisão do RUNBOOK e faça a checagem de impacto. Não faça
commit, push nem merge fora do que a tabela de autorização do PLAN.md cobre.
```

Etapa 2 — modo autônomo:

```
Faça o "Início de sessão na nuvem" do .pipelines/video-production/RUNBOOK.md. Depois siga
fullstack-development/commands/pipeline-ptp.md, slug video-production, em modo autônomo, a partir
da Retomada. Leia fullstack-development/CLAUDE.md e, em .pipelines/video-production/, PLAN.md,
RUNBOOK.md, PROGRESS.md e os arquivos das fases. Confira git status e git log contra a Retomada.
Faça somente o que a tabela de autorização do PLAN.md permite, sem AskUserQuestion: decida pela
opção mais recomendada e registre como D<n>. Siga o ciclo e o protocolo de bloqueio da seção 6.3.
Nas fases 07 a 15, faça no máximo duas fases nesta sessão e pare com o pedido de push (D43).
```

## Emendas ao roteiro

- 2026-12-22 — origem D31 da fase 02 — passo 4 da "Fase de skill": nos casos com FFmpeg falso, criar o falso por execução com `bash video-production/tests/fakes/make-fake-ffmpeg.sh run-K/fake-bin <versão> <filtros> <encoders> run-K/fake-ffmpeg.log` (o log fica gravado no falso, porque a variável de ambiente não passa de um comando do executor para o outro); no caso sem FFmpeg, `make-fake-ffmpeg.sh run-K/fake-bin ausente - -` e a linha do prompt "use PATH=<dir> em todo comando" sem `:$PATH`. `check-e2e.sh` exige exatamente `run-1` a `run-3` e não reescreve o `checks.txt` depois que as mídias de origem foram apagadas.
- 2026-12-22 — origem D35 da fase 04 — passo 2 do "Início de sessão na nuvem" e passo 4 da "Fase de skill": `video-production/evals/workspaces` aponta para uma pasta local do container (`/home/claude/vp-ws`), nunca para `/mnt/project-files` (que altera os `.mp4` e não executa arquivos); o FFmpeg falso de cada execução fica em `/home/claude/vp-fakes/<iteração>/<caso>/<config>/run-K/fake-bin`, com o log em `run-K/fake-ffmpeg.log`; ao fechar a fase, copiar para `/mnt/project-files/video-production/workspaces/<skill>/` só os `*.json`, `checks.txt`, `response.md` e `analysis.md`.
- 2026-12-22 — conferido na fase 06 — procedimento da "Fase de skill" seguido de ponta a ponta no molde (`cutting`), com estes acertos: (1) `aggregate_benchmark` e `generate_review.py` funcionam com a skill aninhada lida por caminho (`--skill-path .../skills/domains/<skill>`; premissa P14, risco R6); (2) o `generate_review.py --static` embute os vídeos das saídas (123 MB na iteração 1): gerar a página a partir de uma cópia do workspace sem mídia (só texto, mais a EDL copiada para `outputs/`), com `--previous-workspace` na iteração 2; (3) o `check-e2e.sh` só grava o `checks.txt` das execuções `with_skill`: nas `without_skill`, rodar `check-evals.sh` à mão e gravar `checks.txt` com `# exit=<código>` antes do grader; (4) `timing.json` com `total_tokens` e `duration_ms` do uso que o resultado do subagente informa; (5) caso com arquivo de entrada que não é vídeo (JSON de palavras): o arquivo vai para `inputs/` e entra na linha do prompt como "Vídeo(s): <run-K>/inputs/<vídeo>; transcrição: <run-K>/inputs/<arquivo>"; (6) um grader por caso, que recebe a informação de que o prompt do executor traz a aprovação prévia do plano; (7) arquivo que um check `file_contains` lê precisa de nome fixo na skill (o check não aceita glob). Iteração 2 com 1 execução `without_skill` por caso (R2).
- 2026-12-22 — origem D42 da fase 06 — passo 2 da "Fase de skill": dentro de `references/`, apontar para outra referência da mesma skill pelo nome do arquivo ("`many-cuts.md`, nesta pasta"), nunca por `references/x.md`; ponteiro para outra skill só com "quando estiver no router" enquanto ela não existir. Arquivo que a skill calcula antes da aprovação (como uma EDL) espera em `.video-production-tmp/` e só vai para `edit/` com o plano aprovado.
- 2026-12-23 — origem D43 (pedido do André) — fases 07 a 15, "Fase de skill", "Regras de execução" e revisão: (1) `without_skill` só na iteração 1 (3 por caso); nas iterações seguintes, nenhuma, e o `iteration-log.md` repete a taxa da iteração 1 com a nota "linha de base da iteração 1, não repetida (D43)" (substitui, nessas fases, a execução `without_skill` por caso da iteração 2 conferida na fase 06); (2) revisão em uma rodada `high` sobre `<hash anterior>..HEAD`, e a segunda rodada, focada no commit de correção, só se a primeira trouxer achado crítico ou alto introduzido pela fase (na fase 15, `high` em vez de `xhigh`); (3) uma ou duas fases por sessão, e cada sessão termina numa parada com commits locais, *Retomada* atualizada, bundle em `/mnt/project-files/video-production/backup/` e pedido de push ao André; (4) quando as correções mudam `SKILL.md`, `references/` ou scripts (ou o comando, na fase 15), rodada de confirmação em `workspaces/<skill>/confirm-<N>/eval-<id>/with_skill/run-1/`: 1 execução `with_skill` por caso, `check-evals.sh` à mão gravando o `checks.txt`, um grader para todos os casos e uma seção `## Iteração <N> — <data>` com "- Tipo: confirmação (D43)" no `iteration-log.md`. O `check-e2e.sh` ignora essa pasta e continua lendo a última iteração completa; caso que falha na confirmação pede uma iteração completa nova (3 `with_skill` por caso, sem `without_skill`) e um novo `check-proofs --run` da fase.
- 2026-12-23 — origem D44 da fase 07 — passo 4 da "Fase de skill": nos casos com FFmpeg falso, criar o `run-K/fake-ffmpeg.log` vazio logo depois do falso (`: > run-K/fake-ffmpeg.log`): o falso só cria o log na primeira chamada, e um caso que não chama o FFmpeg (cache reaproveitado) reprovaria o `fake_log_absent` por "log ausente". Arquivo de entrada que o caso põe dentro de `inputs/edit/` (cache semeado) entra no `inputs.sha256` com o caminho relativo a `inputs/`.
- 2026-12-24 — origem da fase 13 — passo 1 do "Início de sessão na nuvem": com os dois clones rasos (`--depth 50`), o `git merge-base origin/develop HEAD` pode não achar a base, e o `test-packaging.sh` e a prova do `fullstack-development/` falham por isso, não pelo código. Conferir `git merge-base origin/develop HEAD` logo depois do clone e, se falhar, `git fetch --deepen 200 origin feature/video-production develop`.
