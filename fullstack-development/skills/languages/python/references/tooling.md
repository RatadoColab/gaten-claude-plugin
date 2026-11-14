# Python — Ferramentas e Ambiente

Toolchain recomendada para projetos Python **3.14–3.15** em nov/2026. Tudo configurado num único
`pyproject.toml`. Versões mínimas para o 3.15: **uv 0.13**, **Ruff 0.17**, **mypy 2.4**,
**Pydantic 2.14**.

---

## uv — Gerenciamento de Pacotes e Versões

`uv` é o padrão de facto: substitui `pip`, `pip-tools`, `virtualenv`, `pipx` e `pyenv` num binário.

```bash
uv init meu-projeto              # scaffold com pyproject.toml + .python-version
uv python install 3.15          # instala o interpretador (3.15t para o build free-threaded)
uv python upgrade 3.15           # atualiza para o patch mais recente (ex.: 3.15.0 → 3.15.2)
uv add "pydantic>=2.14" httpx    # adiciona dep e atualiza uv.lock
uv add --dev pytest ruff mypy    # dependências de desenvolvimento
uv sync                          # cria/atualiza o .venv a partir do lock
uv run pytest                    # executa no ambiente do projeto, sem activate
uv lock --upgrade                # recalcula o lock
uv build                         # gera sdist + wheel
```

`uv.lock` é multi-plataforma e determinístico — versionar. Dispensa `requirements.txt` pinado; gerar
um só se algum consumidor externo exigir (`uv export --format requirements-txt`).

Fixar a versão do interpretador em `.python-version` (lido por `uv` e por CI) e em
`requires-python` no `pyproject.toml`.

---

## ruff — Lint + Formatação

`ruff` substitui `black`, `isort`, `flake8`, `pyupgrade`, `pydocstyle` e dezenas de plugins. É ordens
de grandeza mais rápido e roda como linter **e** formatter.

```bash
uv run ruff check --fix .        # lint com autofix
uv run ruff format .             # formatação (compatível com o estilo do black)
```

`target-version` deve ser o **piso** do projeto (o menor `requires-python`), nunca a versão mais
nova instalada. Com `py315`, o Ruff passa a sugerir `lazy import`, `frozendict` etc., que quebram no
3.14. Sem `target-version` nem `requires-python`, o padrão do Ruff 0.17 é `py311`.

Regras de imports lazy (Ruff 0.17, alvo 3.15):

| Regra | Efeito |
|---|---|
| `TID254` (`lazy-import-mismatch`) | Impõe as listas `require-lazy` / `ban-lazy` de `[tool.ruff.lint.flake8-tidy-imports]` |
| `TID255` (`lazy-import-immediately-resolved`) | Acusa `lazy import` usado já no escopo do módulo, sem ganho nenhum |
| `TC001`–`TC003` | Em 3.15+, recomendam `lazy import` no lugar de blocos `TYPE_CHECKING` |

---

## Type checking

| Ferramenta | Nota |
|---|---|
| `mypy --strict` | Baseline recomendado para código de produção; **≥ 2.4** para checar recursos do 3.15 |
| `pyright` | Mais rápido, inferência mais agressiva; base do Pylance no VS Code |
| `ty` (Astral) | Já suporta `TypedDict closed/extra_items` e `TypeForm`, mas segue em 0.0.x — acompanhar, ainda não adotar como único gate |

```bash
uv run mypy src
```

Type checkers nunca avaliam anotações em runtime — comportam-se igual sob PEP 649. Diferenças de
avaliação tardia só afetam ferramentas que introspeccionam em runtime.

---

## pyproject.toml — Configuração de Referência

```toml
[project]
name = "meu-projeto"
version = "0.1.0"
requires-python = ">=3.14"
dependencies = [
    "pydantic>=2.14",                # 2.14+ tem wheels cp314 e cp315
    "httpx>=0.27",
]

[dependency-groups]
dev = ["pytest>=8", "pytest-cov", "ruff", "mypy"]

[build-system]
requires = ["hatchling"]
build-backend = "hatchling.build"

[tool.ruff]
line-length = 88
target-version = "py314"

[tool.ruff.lint]
select = ["E", "F", "I", "UP", "B", "SIM", "RUF"]   # pycodestyle, pyflakes, isort, pyupgrade, bugbear...
ignore = ["E501"]                                    # linha longa fica a cargo do formatter

[tool.mypy]
python_version = "3.14"
strict = true
warn_unreachable = true

[tool.pytest.ini_options]
testpaths = ["tests"]
addopts = ["--strict-markers", "--strict-config", "-ra"]

[tool.coverage.run]
source = ["src"]
branch = true
```

`target-version = "py314"` faz o `ruff` reescrever para os idiomas mais novos (ex.: `Optional[X]` →
`X | None`, `TypeVar` legado → sintaxe PEP 695 via regra `UP`).

**Projeto 3.15-only:** trocar `requires-python = ">=3.15.2"`, `target-version = "py315"`,
`python_version = "3.15"` e `.python-version` para `3.15`. Projeto que suporta as duas linhas mantém
o piso 3.14 acima e testa a matriz em CI (ver `testing.md`); o piso `pydantic>=2.14` vale para os
dois casos, porque versões anteriores não têm wheel cp315.

---

## pre-commit

```yaml
# .pre-commit-config.yaml — fixar cada `rev` na tag mais recente ao configurar
repos:
  - repo: https://github.com/astral-sh/ruff-pre-commit
    rev: <tag mais recente>
    hooks:
      - id: ruff
        args: [--fix]
      - id: ruff-format
  - repo: https://github.com/pre-commit/mirrors-mypy
    rev: <tag mais recente>
    hooks:
      - id: mypy
        additional_dependencies: [pydantic]
```

```bash
uv run pre-commit install
```

---

## Ferramentas de diagnóstico da stdlib (3.14–3.15)

| Comando | Uso |
|---|---|
| `python -m asyncio ps PID` / `pstree PID` | Tabela / árvore de tasks de um processo async vivo |
| `python -m pdb -p PID` | Anexa o debugger a um processo em execução (PEP 768) |
| `python -X importtime=2 app.py` | Perfil de tempo de import, agora marcando módulos em cache |
| `python -m json data.json` | Formata/valida JSON (substitui `python -m json.tool`) |
| `python -m profiling.sampling run --flamegraph app.py` | Profiler por amostragem com flamegraph (3.15, PEP 799) |
| `python -m profiling.sampling attach --mode cpu PID` | Perfila processo vivo sem reiniciar (3.15); `--live` abre TUI |
| `python -X lazy_imports=all app.py` | Força todos os imports a lazy, para medir o ganho de startup (3.15) |

---

## Docker

```dockerfile
# ou python:3.15-slim com alvo 3.15
FROM python:3.14-slim AS base
# fixar a versão, não `latest`
COPY --from=ghcr.io/astral-sh/uv:0.13.0 /uv /usr/local/bin/uv

WORKDIR /app
COPY pyproject.toml uv.lock ./
# camada de deps, cacheável
RUN uv sync --frozen --no-dev --no-install-project

COPY . .
RUN uv sync --frozen --no-dev
CMD ["uv", "run", "python", "-m", "meu_pacote"]
```

Para o build free-threaded, usar `python:3.14-slim`/`python:3.15-slim` + `uv python install 3.15t`
(ou a tag `t` da imagem, se publicada para a versão). Medir a penalidade single-thread antes de
adotar. Desde o 3.15, compilar dependências nativas preservando as flags de frame pointer de
`sysconfig` (PEP 831).

---

## Supply chain

Auditoria de dependências, SBOM e assinatura ficam em **`domains/security/SKILL.md`** (dependências da
aplicação, A03/A05) e **`domains/devsecops/SKILL.md`** (scanning no pipeline). Não duplicar aqui —
apenas garantir `uv.lock` versionado e `uv sync --frozen` em CI.
