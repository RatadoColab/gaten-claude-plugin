# Shell — armadilhas em scripts de teste, homologação e automação

Regras para scripts bash de teste, verificação e automação. Em scripts novos, começar com `set -euo pipefail`.

## `set -e` e verificações negativas

- `! comando` **não aborta** o script sob `set -e`: uma verificação negativa que deveria falhar passa em falso. Usar um auxiliar que falha explicitamente quando o comando tem sucesso:

```bash
# Fails explicitly when the command succeeds
must_fail() {
  if "$@" >/dev/null 2>&1; then
    echo "ESPERADO FALHAR: $*" >&2
    exit 1
  fi
}
```

- `set -e` é ignorado dentro de condições (`if`, `while`), de listas `&&`/`||` e em comandos antes de um pipe: sem `pipefail`, só o status do último comando do pipe conta.
- `[ condição ] && comando` como última linha de uma função devolve 1 quando a condição é falsa, e isso aborta sob `set -e`. Preferir `if`.

## Sinais e processos

- `kill 0` sinaliza o grupo de processos inteiro, inclusive o teste e quem o executa. Só enviar sinal com PID numérico maior que zero:

```bash
# Signals only a valid, positive PID
if [[ "$pid" =~ ^[0-9]+$ ]] && [ "$pid" -gt 0 ]; then
  kill "$pid"
fi
```

- `pkill -f <padrão>` casa a linha de comando de qualquer processo, inclusive a do shell que contém o próprio comando. Guardar o PID ao iniciar o processo, ou usar um padrão que não case com o texto do comando (`pkill -f '[s]erver.py'`).

## Git

- `git stash`/`pop` pode converter um CR literal em LF quando `core.autocrlf` ou atributos de fim de linha estão ativos. Conferir o diff depois, ou evitar `stash` para alternar versões de arquivo.

## Ambiente restrito (sandbox, contêiner)

- Sandboxes de ferramenta podem negar conexão a socket Unix fora das áreas permitidas: enviar o comando de dentro do contêiner ou documentar a exceção.
- Verificação com limite de tempo curto não comporta prova lenta: gravar o estado real num passo separado e fazer a verificação apenas ler esse estado.
