# Cliente HTTP — checklist de robustez

Checklist para código que **consome** uma API HTTP (bibliotecas cliente, integrações, scripts). Complementa o lado servidor: idempotência e `Retry-After` em [`../SKILL.md`](../SKILL.md), paginação em [`pagination.md`](pagination.md), headers em [`http-patterns.md`](http-patterns.md). Os itens de segurança abaixo são específicos de código cliente; a política geral de segurança de aplicação continua em `domains/security`.

## Tempo e conexão

- Definir timeout de conexão **e** de leitura em toda chamada; o padrão de muitas bibliotecas é esperar indefinidamente.
- Reaproveitar a sessão para evitar novas conexões e fechá-la ao fim, inclusive quando a chamada falha; em sessão autenticada, fechar também encerra o login no servidor (logout), e esquecê-lo deixa a sessão aberta.

## Redirects e headers

- Redirect para **outro host** não pode levar `Authorization`, cookies nem headers de sessão.
- Mascarar credenciais em logs e mensagens de erro, inclusive em URLs com token e nas URLs seguidas por redirect.
- Verificar na documentação do sistema se há header que altera o formato da resposta (por exemplo, codificação de entidades HTML no conteúdo) e enviá-lo quando o código espera o texto original.

## Retry

- Repetir só operação idempotente; POST e PATCH apenas com chave de idempotência (ver `../SKILL.md`).
- Backoff exponencial com limite de tentativas e respeito a `Retry-After` em 429 e 503. Para a política de limites e backoff, `domains/security` (§Rate Limiting) é a fonte.

## Resposta

- Tratar resposta que não é JSON (HTML de erro de proxy, corpo vazio, 204).
- Ler o corpo do erro antes de lançar a exceção e manter a causa original quando a limpeza também falha.
- Validar o formato antes de usar campos; o tipo declarado no header não garante o conteúdo.

## Download e arquivos

- Baixar em streaming para arquivo temporário e renomear só ao concluir: falha de rede no meio não pode deixar arquivo truncado com o nome final.
- Definir as permissões do arquivo criado explicitamente, em vez de herdar a máscara do processo.
- Validar o nome de arquivo sugerido pelo servidor contra travessia de caminho (`..`, caminho absoluto).

## Paginação, filtros e valores enviados

- Ler as páginas até o fim: uma chamada de listagem sem intervalo explícito costuma devolver só a primeira página.
- O comportamento de uma página além do total varia por sistema (erro ou lista vazia): conferir no sistema real e tratar os dois casos.
- Conferir a semântica de cada operador de filtro no sistema real (por exemplo, igualdade em campo de relação pode comparar com o id e não com o texto) e escapar aspas e caracteres especiais do valor.
- Enviar booleanos, datas e números no formato que o sistema reconhece (a representação da linguagem, como `True` do Python, pode não ser aceita).
- Validar a entrada na borda **e** no transporte que recebe os mesmos valores.
