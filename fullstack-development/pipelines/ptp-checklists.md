# PTP — checklists das specs e da homologação

Lido sob demanda pelo pipeline PTP (`ptp.md`, na mesma pasta): na escrita das specs das fases (seção 4.4), na descoberta (seção 4.2) e ao detalhar uma fase de homologação (seção 6.6). Não precisa ser lido em outros momentos.

Uso: copiar para a spec da fase as linhas que se aplicam, marcando cada uma com `aplica` ou `não aplica (motivo)`. Linha sem marcação é lacuna da spec e deve ser apontada no `review-spec`.

## 1. Requisitos não funcionais (tabela fixa de toda spec)

| Requisito | O que decidir | Marca |
|---|---|---|
| Padrões seguros | Permissões de arquivos criados ou baixados, TLS e verificação de certificado, segredos fora de logs, mensagens de erro e URLs | `aplica` / `não aplica (motivo)` |
| Versão-alvo da linguagem | Versão exigida pelo projeto; vale sobre a que uma skill assume como base | idem |
| Concorrência e estado global | Acesso concorrente, cache compartilhado, ordem de abrir e fechar recursos | idem |
| Validação de entrada | Na borda exposta **e** em todo transporte ou caminho que recebe os mesmos valores | idem |
| Idioma | Comentários, docstrings, mensagens ao usuário, nomes | idem |
| Compatibilidade | O que não pode mudar para quem já usa; onde a invariante cede (ver `D<n>` pré-declarada no `review-spec`) | idem |

## 2. Casos de falha por tipo de entregável

Cada entregável da spec lista seus casos de falha e traz ao menos uma `Prova:` de caminho de falha (não só de caminho feliz).

- **Cliente HTTP:** os casos de falha vêm do checklist `skills/domains/api-rest/references/http-client.md` (caminho a partir da raiz do plugin).
- **E/S de arquivo:** escrita atômica, falha no meio da escrita sem deixar arquivo truncado, permissões, nomes vindos de fora, limpeza do que foi criado (para download HTTP, ver também o checklist de cliente HTTP).
- **Estado global e cache:** concorrência, invalidação, ordem de abrir e fechar, erro original preservado quando a limpeza também falha.
- **CRUD:** atualização sem `id`, item inexistente, duplicado, valor vazio, parcial e total.
- **Scripts de shell:** as armadilhas e os auxiliares estão em `skills/base/devops-base/references/shell-pitfalls.md` (caminho a partir da raiz do plugin); a spec cita as que se aplicam.
- **Exemplos e documentação:** cada comando do procedimento roda na ordem escrita; pré-requisitos listados antes do passo que os exige.

## 3. Dados adversariais da homologação

O roteiro de uma fase de homologação não usa só valores comportados. Para cada tipo de entrega, exercitar o que se aplica e registrar como "não exercitado" o que ficar de fora:

- texto com `& < > ' "` e acentos, e aspas dobradas em filtros e buscas;
- nomes duplicados e valores vazios;
- paginação e filtros: mais itens que a página padrão, página além do total, campo de link comparado com o id e não com o texto (detalhes em `http-client.md`);
- arquivo de configuração com espaços em volta do `=` e comentário no fim da linha;
- o que a estação de trabalho não prova (runtime e versões diferentes do ambiente real) vira prova obrigatória da homologação.

## 4. Armadilhas do sistema real (levantar na descoberta)

Na seção 4.2, a partir da documentação do próprio sistema externo, listar o que afeta **todo** o transporte e transformar em critério de prova das fases de transporte:

- sanitização ou codificação de conteúdo (entidades HTML, header que desliga o comportamento);
- paginação e semântica de operadores de busca (`equals`, `contains`, conversão de booleanos), conferidas como em `http-client.md`;
- ids de campos e nomes de tipos conferidos contra a instância real, não de memória;
- diferenças entre a estação de trabalho e o ambiente real (runtime, versão, permissões).
