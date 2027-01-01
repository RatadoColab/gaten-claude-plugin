# REPORT — video-production

Relatório final do pipeline, escrito em 2027-01-01 a partir dos registros desta pasta e de uma conferência feita na nuvem sobre `315104e`. Detalhe das decisões: `PLAN.md` (`D<n>`). Pendências: `PENDING.md`.

## Exige decisão do usuário

Nada aqui foi feito. Cada item traz a recomendação.

1. **Travamento no FFmpeg 9.1 (P-021).** Recomendo corrigir antes do PR. O FFmpeg 9.1 não termina ao gravar som mono a 192 kbps que começa depois de silêncio, e é isso que a abertura animada faz num vídeo mono. O defeito é do FFmpeg, mas o README manda instalar essa versão no macOS. Proposta: 160 kbps em mono, sem mudar o estéreo. Muda 6 skills.
   Junto, acertar um valor esperado do `test-screen-recording.sh` (P-022), que falha no 9.x sem defeito de skill.
2. **Pendências abertas.** Textos prontos em `notes/closing-issues.md`:
   - P-001 (`check-proofs.sh` em locale C): criar a issue; corrigir em PR próprio do `fullstack-development`.
   - P-002 (ordem de queima sem check): aceitar a cobertura atual e fechar sem issue.
   - P-015 (limite de correções do `new-edit`): criar a issue; corrigir depois do 0.1.0.
   - P-019 (comandos falados no vídeo): criar a issue; feature com spec própria, depois do 0.1.0.
3. **`tools/` e `baseline/` no arquivamento.** Recomendo deixar como estão: somam 80 KB, e os registros citam os scripts. As ferramentas não rodam mais na pasta arquivada (os caminhos são fixos); servem de consulta.
4. **Envio dos commits do encerramento** à `feature/video-production`. Recomendo enviar depois do arquivamento, num envio só.
5. **Ordem do lançamento.** Recomendo:
   1. arquivar na branch e enviar;
   2. abrir um PR único para a `develop` (D1) e juntar com commit de merge, sem squash: a tabela de status aponta para os hashes desta branch;
   3. quando a versão for para a `main`, pôr a data no `CHANGELOG.md` no lugar de "Não lançado";
   4. criar a tag `video-production--v0.1.0` nesse ponto da `main`.

   Motivo: o comando de instalação do README lê a `main`, que é o ramo padrão. Com o plugin só na `develop`, ele ainda não instala por esse comando. A `develop` está 48 commits à frente da `main` e traz o `fullstack-development` 0.9.0-dev.4, ainda sem lançamento: levar a `develop` à `main` lança os dois plugins. Lançar o `video-production` sozinho pede um ramo separado, a partir da `main`.

## Resumo

- **Feito:** o plugin `video-production` 0.1.0, conforme a spec: um router, `video-base`, 9 skills de domínio, o comando `new-edit`, 2 hooks, scripts de verificação, 17 vídeos de teste sintéticos, 20 arquivos de teste e a documentação. As 20 fases estão concluídas.
- **Cobertura:** 40 dos 42 casos de teste da spec provados. CT-23 e CT-32 não exercitados (D76).
- **Não feito:** PR, merge, tag, data no CHANGELOG, issues e arquivamento, que dependem do André.
- **Custo:** nenhum gasto externo. Cerca de 91,6 milhões de tokens em subagentes nas fases 04 e 06 a 15, sem contar as revisões. As outras fases não foram medidas.
- **Ganho medido:** com o plugin, 100% das `expectations` na homologação, em todas as skills e no comando; sem ele, de 30,8% a 80,0% (tabela "Baselines" do `video-production/CLAUDE.md`).
- **Disparo do router:** 27 de 27 pedidos certos e 0 de 9 indevidos (fase 19).

## Status por fase e desvios

A tabela de status está no `PLAN.md`. Desvios do plano:

- A fase 05 rodou depois da 18, quando os vídeos reais chegaram (D26, D69).
- As fases 07 a 15 tiveram execução e revisão mais enxutas, a pedido do André (D43).
- A homologação usou 2 execuções por caso, e não 3, com a revisão antes dos casos (D78).
- As fases 19 e 20 corrigiram código fora do escopo escrito, com o ok do André (D74, D75, D80 a D88).
- A fase 19 fechou com 2 provas manuais em aberto (D76).

## Conferência do encerramento (nuvem)

| Conferência | Resultado |
|---|---|
| Suíte do plugin, em cinco versões do FFmpeg | tabela abaixo |
| Ferramentas do pipeline (`test-tools.sh`) | 102 de 102 |
| `check-assertions.sh`, `check-proofs.sh` (forma) e `check-premises.sh` nas 20 specs | sem falha |
| Provas da fase 20 que a nuvem roda | 5 de 11 passam: matriz, triagem, assertivas, mídia e `fullstack-development/` |
| Provas da fase 20 que a nuvem não roda | filtro `whisper`, F11, iterações `homolog` e `homolog-repeat` (as saídas ficaram na workstation) e a prova manual |
| Junção com a `develop` (`278e597`, 20 commits que a branch não tem) | sem conflito, em clone descartável; `test-packaging`, `test-docs`, `test-router-limits`, `test-validate-router` e `test-bash32` verdes na árvore junta |
| `claude plugin validate` e `claude plugin tag --dry-run` | passam; a tag sairia como `video-production--v0.1.0` |
| Ensaio do arquivamento | `test-packaging`, `test-docs`, `test-bash32` e `test-check-skills` verdes |

Suíte do plugin por versão (D91), com o `test-sources.sh` corrigido e os fixtures gerados por cada uma. Os FFmpeg novos são do conda-forge, sem `whisper`, `vidstab` e `zimg`:

| FFmpeg | Arquivos verdes | Passam | Falham | Motivo das falhas |
|---|---|---|---|---|
| 6.1.1 (Ubuntu) | 20 de 20 | 1.280 | 0 | |
| 7.1.1 | 19 de 20 | 1.273 | 7 | recurso ausente: `vidstab` e `zimg` |
| 8.1.2 | 19 de 20 | 1.273 | 7 | recurso ausente: `vidstab` e `zimg` |
| 9.0.2 | 18 de 20 | 1.272 | 8 | 7 por recurso ausente; 1 por valor esperado do teste (P-022) |
| 9.1.0 | 16 de 20 | 1.267 | 13 | 7 por recurso ausente; 1 da P-022; 5 pelo travamento (P-021) |

As 7 falhas por recurso ausente são do `test-session-start.sh`: o FFmpeg falso do teste é montado sobre o da máquina e promete os dois filtros. O hook respondeu certo, dizendo que eles faltam. O F11 (fala) ficou de fora em todas, por falta do `espeak-ng`.

Divergências entre os registros e a branch:

- `release-review-20.md`, `code-review-20.md` e `security-20-agent.md` só estavam na workstation quando a fase fechou. O André os enviou em 2027-01-01 (`2457148`, `315104e`), e o `check-triage.sh` passa.
- "Suíte verde" valia para o FFmpeg 8.1.4. No 6.1.1, a versão mínima, o arquivo de teste novo da fase 20 não tinha sido rodado e reprovava por causa do próprio teste (P-020, resolvida).
- A D82 diz que 6 dos 10 achados da segunda rodada vieram das correções da D80; a triagem marca 7 (N1 a N6 e N8).
- Acertados agora (D90): hashes de fechamento, total da matriz, checklist da fase 20, *Retomada*, `CHANGELOG.md` e data do disparo no `CLAUDE.md` do plugin. O `README.md` do plugin já estava de acordo com as fases 19 e 20.

## Achados de revisão por fase

A coluna "Classe" segue o que o registro diz; "não classificado" quer dizer que ele só traz o peso do achado. As lições são deste relatório.

| Fase | Achados | Classe | Lição |
|---|---|---|---|
| 01 | 15 + 14 (D29) | coding introduzido | Um hook que libera leitura precisa falhar fechado e tratar caminho do Windows desde o começo |
| 02 | 15 + 15 (D31) | coding introduzido | Um FFmpeg falso só serve se recusar como o verdadeiro |
| 03 | 15 + 12 (D33, D34) | coding introduzido | Todo programa externo chamado por um hook precisa de prazo próprio |
| 04 | 15 + 15 (D37, D38) | coding introduzido | Exemplo de skill não pode repetir os números dos vídeos de teste |
| 05 | sem revisão; 2 defeitos de skill (P-010, P-011), depois 8 (D71) e 9 (D73) nas correções | spec (o teste sintético não previa); 3 anteriores às correções, os outros não classificados | O cabeçalho do vídeo mente: medir |
| 06 | 10 (D41) + 9 de integração (D42) | não classificado | A revisão de integração cedo achou regras contraditórias entre skills |
| 07 | 10 + 10 (D45), 1 alto | o alto é da fase | Um sim a um download não cobre outro modelo |
| 08 | 10 (D47) | não classificado | A legenda se mede no quadro final, não na origem |
| 09 | 10 (D49) | não classificado | Conferir se o `loudnorm` rodou no modo pedido |
| 10 | 10 (D51) | não classificado | Arquivo de análise parcial não pode ser reaproveitado |
| 11 | 10 (D53) | não classificado | Testar cada preset com som, e com tamanho fora do padrão |
| 12 | 10 (D55) | não classificado | Filtro em RGB precisa da matriz fixada nos dois sentidos |
| 13 | 9 (D57) | não classificado | A prévia também precisa esconder o dado pessoal |
| 14 | 10 (D59) | não classificado | Conferir o texto, não só se algo mudou no quadro |
| 15 | 10 (D61) | não classificado | Ao refazer uma etapa, tirar do caminho as saídas velhas |
| 16 | 7 (R8) | 1 anterior à fase, os outros não classificados | Cada versão do FFmpeg trata a marca de cor de um jeito |
| 17 | 10 (D64) | não classificado | Seguir o README na ordem acha passo que falta |
| 18 | 15 de segurança (D65) e 10 nas correções (D66) | 3 dos 10 anteriores à fase, os outros não classificados | Pasta de trabalho dentro do projeto do usuário é entrada não confiável |
| 18 a 19 | 9 (D68) | não classificado | Script que muda de lugar muda também quem o chama |
| 19 | 2 defeitos por teste (D74, D75) e 3 por uso (P-015 a P-017) | imprevisível em parte (versões novas do FFmpeg e do PyAV) | A máquina real acha o que o container não mostra |
| 20 | 42 na triagem (1 alto) e 5 no código posterior (D89) | defeito, segurança, coerência e documentação; 7 das próprias correções | Correção em lote pede segunda rodada |

Para o `ptp-checklists.md`, que este pipeline não altera (D13), ficam três sugestões: testar todo padrão de busca dos checks contra maiúsculas e contra a palavra dentro de outra (D50, D51, D85); rodar a suíte também na versão mínima antes de fechar a homologação (P-020); e conferir com `git ls-files` que todo arquivo citado como prova está no git (D90).

## Decisões relevantes

- Um pipeline no lugar de três PRs (D1); nada muda em `fullstack-development/` (D13).
- Recurso do FFmpeg decidido pelo que está instalado, não pela versão (D-11 da spec).
- `ffprobe`, `Write` e `Edit` pedem permissão no `new-edit` (D67, D79).
- Taxa de quadros medida quadro a quadro, com destino mínimo de 30 fps em gravação irregular (D70, D88).
- Pausas: nenhum trecho com menos de 0,5 s entre dois cortes (D87, D89), exceção de D-14 na spec.
- HDR convertido antes, e recusado nos outros scripts (D80); marca de cor lida do quadro (D86).
- Tag `video-production--v<versão>` (D63).

## Emendas feitas no modo autônomo

Só em *Método*, *Entregáveis* ou `RUNBOOK.md`, sem mudar *Escopo* nem *Pronto quando*. A lista completa está na seção "Emendas" de cada spec. As que mais mudaram o trabalho:

- caminhos entre skills e comparação com o ponto de saída da `develop` (D29, fases 01, 04, 06 e 19);
- medida de estalo e respostas do FFmpeg falso (D31, fase 02);
- programas do hook com prazo próprio (D33, D34, fases 03 e 19);
- execuções numa pasta local do container (D35, fase 04 e `RUNBOOK.md`);
- procedimento das fases de skill (D39, D44, `RUNBOOK.md`).

As mudanças na spec do plugin tiveram o ok do André: as do portão, D63, D67, D70, D79 e D87. A D89 ajustou a exceção de D-14 que ele já tinha aprovado.

## Segurança

- **Fase 18:** 15 achados, nenhum crítico ou alto. Tratados, com 3 riscos aceitos: caminho absoluto na lista de cortes, `pip install` sem versão fixa e correções posteriores do FFmpeg 6.1 (`notes/security-18.md`).
- **Fase 20:** 1 alto, corrigido com teste: uma etiqueta escrita num vídeo de terceiros injetava filtros na normalização de som e podia sobrescrever um arquivo do usuário (D81). Os outros, médios e baixos, foram corrigidos (`notes/release-review-20.md`).
- **Aviso que fica:** a CVE-2026-8461 do FFmpeg está corrigida no 8.1.2 e no 7.1.5; não há confirmação para o 6.1. O plugin avisa quando o vídeo é de terceiros, sem bloquear.

## Ambiente real

- **Nuvem:** Ubuntu 24.04, FFmpeg 6.1.1, fases 01 a 15, 17 e 18.
- **Workstation:** AlmaLinux 10, FFmpeg 7.1.6 e 8.1.4, Claude Code 2.1.358, fases 16, 19 e 20.
- **Homologação:** 41 casos com 2 execuções cada, todos aprovados. Dois checks foram corrigidos com o ok do André e relidos sobre as mesmas respostas (D83, D85).
- **Vídeos reais:** um de celular e uma gravação de tela editados de ponta a ponta e aprovados pelo André (`notes/real-env.md`).
- **Transcrição real:** pelos dois motores, com voz sintética e com os vídeos do André.

### Não exercitado

O André não vai mais testar na workstation (2027-01-01). O que dependia dela ou de outra máquina fica assim:

- **CT-23:** o `new-edit` parar depois de 3 correções. O pedido de teste se mostrou viável, e o limite nunca foi provocado (P-015). O README e o CHANGELOG prometem esse limite.
- **CT-32:** o hook no macOS (bash 3.2) e no Git Bash. Um teste automático no GitHub Actions, com máquinas dos dois sistemas, cobriria o hook e a suíte; fica para depois do lançamento.
- **README no macOS e no Windows:** nenhum passo. Também não: os comandos de AlmaLinux numa máquina limpa e a instalação com o marketplace já cadastrado.
- **Correções D84 a D89 com o Claude executando as skills:** só o `ct-42` e o `ct-14` foram repetidos. As outras têm teste por script e a edição dos vídeos reais.
- **Código final com o Claude executando, fora do FFmpeg 8.1.4:** só a suíte rodou nas outras versões.
- **Nas versões 7.1.1, 8.1.2 e 9.x da nuvem:** estabilização com `vidstab`, HDR com `zimg` e transcrição pelo FFmpeg, que esses pacotes não trazem. Na workstation, o 8.1.4 tinha o `whisper`, e a suíte passou inteira. No 9.x, nada disso foi testado.
- **Claude diante de texto hostil** dentro de um arquivo: a regra existe e só o texto dela é testado.
- **Plataformas:** nenhum envio real a YouTube, Instagram, TikTok ou WhatsApp.
- **Material:** HDR de câmera, LUT de log de câmera, fundo verde gravado e rosto ou placa em movimento.
- **Máquina:** encoders de placa de vídeo, `whisperx`, `arnndn` com modelo e skills oficiais do Remotion instaladas.
- **Som:** o Claude mede e não ouve; só as edições dos vídeos reais foram ouvidas, pelo André. O aviso de som grave não foi observado em uso.

### Limites aceitos nos registros

- Em `.ts` e `.mts`, o atraso do som se perde na transcrição e na busca de pausas (`notes/release-review-20.md`).
- O `afftdn` atrasa o som em cerca de 25 ms, e a skill não diz isso.
- Sem `vidstab`, o `deshake` não estabilizou o vídeo do `ct-40`.
- Vários casos medem pouco: a maioria dos vídeos de teste é tom, sem fala (`iteration-log.md` de cada skill).

## Pendências abertas

P-001, P-002, P-015, P-019, P-021 e P-022, no `PENDING.md`. A P-020 foi resolvida (D91). O destino é issue do GitHub, criada só com o ok do André. A pasta só pode ser arquivada quando cada uma tiver destino. Em aberto também, sem pendência própria: o público-alvo (D-8 da spec) ainda sem confirmação, o limite de 256 KiB para `.mts` (D33) e o alcance do check `file_absent` (D36).

## Bloqueios

Nenhum.

## Arquivamento

Passos, depois do ok do André:

1. Dar destino às pendências e marcar cada uma no `PENDING.md`, com o número da issue ou a decisão.
2. No `PLAN.md`, trocar a linha `Portão: aprovado em 2026-12-22` por `Portão: concluído em AAAA-MM-DD` e pôr `Arquivado em AAAA-MM-DD` no topo. No `PROGRESS.md`, marcar "concluído" com a data.
3. `mkdir -p .pipelines/history` e `git mv .pipelines/video-production .pipelines/history/<AAAA-MM-DD>-video-production`.
4. Trocar o caminho antigo pelo novo em `video-production/CLAUDE.md` (linhas 3 e 121), `video-production/evals/router-description-log.md` (linha 15), `video-production/tests/test-bash32.sh` (linha 41) e `.claude/specs/video-production.md` (linhas 4, 54 e 419).
5. Rodar `test-docs.sh`, `test-bash32.sh` e `test-packaging.sh`.
6. Commit `chore: arquiva pipeline video-production` e envio à branch.

## Próximos passos não executados

- PR para a `develop`, merge, data no `CHANGELOG.md`, tag e levar à `main`.
- Bump: não é preciso; a 0.1.0 é a primeira versão e já está no `plugin.json`.
- README da raiz e do plugin: já trazem a 0.1.0.
