---
name: python
description: This skill should be used when writing, reviewing, refactoring, or migrating Python 3.14/3.15 code. It determines the target version (pyproject `requires-python`, `.python-version`, existing syntax; otherwise ask) before generating code. Covers PEP 8, modern typing (PEP 695/649, Protocol, TypedDict, Pydantic v2), asyncio, free-threading, t-strings, lazy imports, uv/ruff and pytest. Use when the user asks to "write Python code", "review Python", "create a Python class", "implement async", "add type hints", "write pytest tests", "configure pyproject.toml", "migrate to Python 3.15", "upgrade Python 3.14 to 3.15", "what breaks in Python 3.15", "use t-strings", "use lazy imports", "use frozendict", or "use free-threaded Python".
---

# Python — Convenções e Boas Práticas (3.14–3.15)

Diretrizes para código Python moderno, idiomático e de fácil manutenção, nas versões **3.14** e
**3.15**. O corpo cobre o que é comum às duas (incluindo os recursos de 3.12–3.13); o que é exclusivo
de cada versão está em `references/`.

---

## Detecção de Versão-Alvo

Antes de gerar ou revisar código, determinar a versão-alvo nesta ordem:

1. **`pyproject.toml`**: `requires-python` (ex.: `">=3.15"`), `[tool.ruff] target-version` e
   `[tool.mypy] python_version`.
2. **Ambiente**: `.python-version`, saída de `python -V` / `uv python find`, imagem base no
   `Dockerfile`/`Containerfile`, matriz de CI.
3. **Sintaxe já presente no código**: `lazy import` ou `[*x for ...]` ⇒ ≥ 3.15 (também
   `frozendict(`/`sentinel(` sem import de pacote homônimo do PyPI); `t"..."`, `except A, B:` ou
   `annotationlib` ⇒ ≥ 3.14.
4. **Sem indício em nenhuma direção**: perguntar ao usuário ("Python 3.14 ou 3.15?") antes de gerar
   código.

A versão-alvo é o **piso** declarado (`requires-python = ">=3.14"` com `.python-version` 3.15 ⇒
alvo 3.14). Com a versão-alvo confirmada, usar livremente os recursos até ela. Sem confirmação, restringir-se ao
subconjunto comum a 3.14–3.15. Projeto com piso < 3.14 (`requires-python = ">=3.12"`): não usar
t-strings, `except A, B:` nem depender de anotações lazy.

---

## Convenções PEP 8

| Elemento | Convenção | Exemplo |
|---|---|---|
| Variável | `snake_case` | `user_name`, `total_count` |
| Constante | `UPPER_SNAKE_CASE` | `MAX_RETRIES`, `DEFAULT_TIMEOUT` |
| Classe | `PascalCase` | `UserService`, `HttpClient` |
| Função / Método | `snake_case` | `get_user()`, `send_email()` |
| Módulo | `snake_case` | `user_service.py`, `http_client.py` |
| Pacote | `lowercase` sem underscore | `mypackage`, `httputils` |
| Parâmetro privado | `_prefixo` (convencional) | `_cache`, `_session` |
| Dunder | `__dunder__` | `__init__`, `__str__` |

Limitar linhas a **88 caracteres** (padrão do `ruff format`). Usar 4 espaços — nunca tabs.

---

## Runtime e Versões

| Linha | Lançada | Status (nov/2026) | Notas |
|---|---|---|---|
| **3.15** | out/2026 | atual — bugfix | lazy imports, `frozendict`, `sentinel`, UTF-8 padrão; usar **≥ 3.15.2** |
| **3.14** | out/2025 | bugfix | free-threading (PEP 779) e subinterpretadores (PEP 734) suportados; t-strings; anotações lazy |
| 3.13 | out/2024 | security-only | `TypeIs`, defaults de TypeVar, `ReadOnly` |
| 3.12 | out/2023 | security-only | piso realista para bibliotecas; PEP 695, `@override`, f-strings sem restrição |
| 3.11 | out/2022 | security-only (EOL out/2027) | legado — só com indício explícito no projeto |

3.10 chegou ao EOL em out/2026: projeto nele precisa migrar (passando pelos deltas 3.10→3.11 do
`whatsnew/3.11` e depois por `references/migration-311-to-314.md`).

Fixar a versão em `.python-version` (lido por `uv` e por CI) **e** em `requires-python` no
`pyproject.toml`. Instalar interpretadores com `uv python install 3.15` (`3.15t` para o build
free-threaded). Biblioteca que suporta as duas linhas: testar a matriz 3.14 + 3.15 em CI.

---

## Sistema de Tipos

Anotar **todos os parâmetros e retornos de funções públicas**. Variáveis locais, só quando o tipo não
for óbvio.

```python
def process(items: list[str]) -> dict[str, int]:   # generics built-in — não importar List/Dict
    return {item: len(item) for item in items}

def first[T](items: list[T]) -> T | None:          # genérico — sintaxe PEP 695 (3.12+)
    return items[0] if items else None

def find_user(user_id: int) -> User | None: ...    # `X | None` — nunca Optional/Union
```

Desde o 3.14 as anotações são **lazy por padrão** (PEP 649): forward references funcionam sem aspas e
`from __future__ import annotations` deixou de ser recomendado — só usar se o alvo mínimo for < 3.14.

| Anotação | Quando usar |
|---|---|
| `list[str]`, `dict[str, int]` | Coleções homogêneas |
| `str \| None` | Valor opcional — preferir sobre `Optional[str]` |
| `str \| int` | União de tipos — preferir sobre `Union[str, int]` |
| `def f[T](...)`, `class C[T]` | Função/classe genérica — sintaxe PEP 695 |
| `type X = ...` | Alias de tipo: união ou estrutura recorrente |
| `Protocol` | Duck typing com verificação estática |
| `TypedDict` | Dicionários com estrutura conhecida |
| `TypeIs[T]` | Predicado que estreita o tipo nos dois ramos do `if` |
| `@override` | Método que sobrescreve o da superclasse |
| `Final` | Constantes que não podem ser reatribuídas |
| `Literal` | Conjunto fixo de valores aceitos |
| `Any` | Interop com código não tipado — evitar em código novo |

Referência completa — PEP 695, PEP 649, `TypeIs`, Protocol, TypedDict, dataclasses, Pydantic v2 — em
**`references/type-hints.md`**.

---

## Novidades 3.12 → 3.15

| Recurso | Desde | Resumo |
|---|---|---|
| Sintaxe `def f[T]` / `class C[T]` / `type X =` (PEP 695) | 3.12 | Genéricos sem `TypeVar` explícito nem `Generic[T]` |
| `@override` | 3.12 | Erro estático se o método da superclasse mudar de nome ou sumir |
| f-strings sem restrição (PEP 701) | 3.12 | Reúso de aspas, aninhamento, multilinha, barra invertida |
| `TypeIs` | 3.13 | Estreitamento de tipo nos dois ramos, ao contrário de `TypeGuard` |
| `warnings.deprecated` | 3.13 | Obsolescência com efeito em runtime + type checker |
| Anotações lazy (PEP 649/749) | 3.14 | Forward refs sem aspas; `from __future__ import annotations` desnecessário |
| t-strings (PEP 750) | 3.14 | `Template` separa estático de interpolado — habilita processador que parametriza SQL / escapa HTML |
| `except A, B:` (PEP 758) | 3.14 | Múltiplos tipos de exceção sem parênteses (quando não há `as`) |
| Free-threading suportado (PEP 779) | 3.14 | Build `python3.14t` sem GIL deixa de ser experimental |
| Subinterpretadores (PEP 734) | 3.14 | `concurrent.interpreters` — paralelismo de CPU sem IPC |
| `compression.zstd` (PEP 784) | 3.14 | Zstandard na stdlib; `tarfile`/`zipfile`/`shutil` |
| Debug e introspecção remotos | 3.14 | `python -m pdb -p PID`, `python -m asyncio ps\|pstree PID` |
| `lazy import` (PEP 810) | 3.15 | Carrega no primeiro uso |
| `frozendict` (PEP 814) | 3.15 | Mapeamento imutável e hashable; não é `dict` |
| `sentinel` (PEP 661) | 3.15 | Valor "ausente" tipável |
| `[*xs for xs in ...]` (PEP 798) | 3.15 | Unpacking em comprehensions |
| UTF-8 padrão (PEP 686) | 3.15 | `open()` sem `encoding` usa UTF-8 |
| `profiling.sampling` (PEP 799) | 3.15 | Profiler por amostragem de processo vivo |
| `TypedDict(closed=True)`, `TypeForm` | 3.15 | PEP 728 / PEP 747 |

Exemplos em **`references/python314-features.md`** (até 3.14) e **`references/python315-features.md`**.
Checklists de migração: **`references/migration-311-to-314.md`** e
**`references/migration-314-to-315.md`**.

---

## Estrutura de Projeto

Layout `src/`: pacote em `src/meu_pacote/` (`models.py`, `services.py`, `repositories.py`,
`exceptions.py`), testes em `tests/` (`conftest.py` com fixtures compartilhadas, subdivisão `unit/` e
`integration/`), metadados/deps/config de ferramentas centralizados em `pyproject.toml` (`[project]`,
`[dependency-groups]`, `[tool.ruff]`, `[tool.mypy]` com `strict = true`, `[tool.pytest.ini_options]`).
Dependências resolvidas em `uv.lock` versionado — dispensa `requirements.txt` pinado.

```toml
[project]
name = "meu-projeto"
requires-python = ">=3.14"
dependencies = ["pydantic>=2.14", "httpx>=0.27"]
```

Setup completo (uv, ruff, pre-commit, Docker) em **`references/tooling.md`**.

---

## Boas Práticas Essenciais

| Padrão | Regra | Exemplo compacto |
|---|---|---|
| Context managers | `with` para todo recurso; múltiplos num só `with (...)` | `with open(p, encoding="utf-8") as f:` |
| Encoding explícito | Sempre `encoding="utf-8"` (ou `"locale"`) — no 3.15 UTF-8 já é o padrão, mas o explícito é portável | `Path(p).read_text(encoding="utf-8")` |
| Comprehensions | Preferir a `map`/`filter` em transformações simples; vale para dict e set | `{w: len(w) for w in words}` |
| Generator expressions | Evitam materializar a lista inteira | `sum(len(line) for line in file)` |
| f-strings | Para interpolação de saída — **exceto** SQL/HTML com dado externo (usar t-string) | `f"Pi ≈ {value:.2f}"` |
| t-strings | Dado externo em SQL/HTML/shell — passar o `Template` a um processador que faz binding/escape | `as_query(t"WHERE id = {uid}")` |
| Walrus `:=` | Só quando remove duplicação real (while, comprehension) | `while chunk := f.read(8192):` |
| Generators vs listas | Generator para iteração única/grandes volumes; lista para acesso aleatório e `len()` | `yield line.strip()` |

Exemplos completos em **`references/patterns.md`**.

---

## Tratamento de Erros

Capturar do mais específico para o mais geral, sempre encadeando a causa com `from`; definir hierarquia
própria de exceções de domínio:

```python
class AppError(Exception): ...
class NotFoundError(AppError): ...

try:
    result = int(user_input)
except ValueError as exc:
    raise InvalidInputError(f"Valor inválido: {user_input!r}") from exc
```

- **PEP 758 (3.14):** múltiplos tipos sem parênteses quando não há `as` — `except TimeoutError,
  ConnectionRefusedError:`.
- **PEP 765 (3.14):** `return`/`break`/`continue` dentro de `finally` emitem `SyntaxWarning` —
  engolem a exceção em andamento; nunca usar.
- Erros de tarefas paralelas: `except*` com `ExceptionGroup`, tipicamente vindo de `asyncio.TaskGroup`
  — ver `references/concurrency.md`.
- Nunca engolir exceções silenciosamente (ver Anti-Patterns).

---

## Anti-Patterns

| Anti-Pattern | Padrão Python Correto |
|---|---|
| `f"... {user_input} ..."` para montar SQL ou HTML | `t"..."` + binding do driver / `html.escape` — ver `domains/security` |
| `from __future__ import annotations` em projeto 3.14-only | Desnecessário; força anotações como string, o que quebra a introspecção de tipos definidos em escopo local |
| `TypeVar("T")` + `Generic[T]` em código novo | Sintaxe PEP 695: `def f[T](...)`, `class C[T]`, `type X = ...` |
| `Optional[X]` / `Union[A, B]` | `X \| None` / `A \| B` |
| `except Exception: pass` | Logar e relançar ou tratar explicitamente |
| `from module import *` | Importações explícitas: `from module import Foo, Bar` |
| Mutável como default arg `def f(x=[])` | `def f(x: list \| None = None): x = [] if x is None else x` |
| `type(x) == int` | `isinstance(x, int)` |
| Concatenar strings em loop `s += item` | `"".join(items)` |
| `open()` sem `with` | Sempre `with open(...) as f` |
| Checar `if len(lista) == 0` | `if not lista:` |
| `print()` para logging | `import logging; logger.info(...)` |
| Variáveis globais mutáveis | Injeção de dependência / encapsulamento |
| Ignorar type hints em código novo | Anotar parâmetros e retornos de funções públicas |
| `isinstance(x, dict)` para aceitar qualquer mapeamento | `isinstance(x, Mapping)` — aceita `frozendict` (3.15) |
| `_MISSING = object()` | `sentinel("MISSING")` (3.15); em 3.14, enum de um membro |
| `import` dentro de função para adiar startup | `lazy import` (3.15); com alvo 3.14, manter o import local |
| `if TYPE_CHECKING:` só para evitar import caro | `lazy import` (3.15) |
| `MappingProxyType` como constante | `frozendict` (3.15) |
| `asyncio.set_event_loop_policy(...)` | `asyncio.run(main(), loop_factory=...)` — removido no 3.16 |

---

## Ferramentas

| Ferramenta | Uso |
|---|---|
| `uv` | Pacotes, venv e versão do Python — substitui pip/pyenv/pipx; `uv.lock` versionado, `uv sync --frozen` em CI |
| `ruff` | Lint + formatação num binário — substitui black/isort/flake8/pyupgrade; `target-version` igual ao **piso** do projeto |
| `mypy --strict` | Type checking em CI; ≥ 2.4 para o 3.15 (alternativas: `pyright`; `ty` da Astral ainda 0.0.x) |
| `pytest` | Testes — ver `references/testing.md` |
| `python -m asyncio ps\|pstree PID` | Introspecção de tasks de um processo async vivo (3.14) |
| `python -m pdb -p PID` | Anexar debugger a processo em execução (3.14) |
| `python -m profiling.sampling attach PID` | Profiling por amostragem de processo vivo, com flamegraph (3.15) |

Configuração de referência (`pyproject.toml`, pre-commit, Docker) em **`references/tooling.md`**.

---

## Referências Detalhadas

Consultar conforme necessário — carregados sob demanda:

| Arquivo | Conteúdo |
|---|---|
| **`references/type-hints.md`** | PEP 695, PEP 649, `@override`, `TypeIs`, Protocol, TypedDict, dataclasses, Pydantic v2 |
| **`references/python314-features.md`** | Novidades 3.12 → 3.14 em detalhe |
| **`references/python315-features.md`** | Novidades do 3.15: lazy imports, `frozendict`, `sentinel`, UTF-8, profiling, tipos, `abi3t` |
| **`references/migration-311-to-314.md`** | Checklist do que quebra ao subir de 3.11 para 3.14 |
| **`references/migration-314-to-315.md`** | Checklist do que quebra ao subir de 3.14 para 3.15 + calendário de remoções 3.16/3.17 |
| **`references/patterns.md`** | match/case, ExceptionGroup/except*, tomllib, Self, walrus, comprehensions, context managers |
| **`references/concurrency.md`** | asyncio (TaskGroup, timeout, Queue), free-threading (PEP 779), subinterpretadores (PEP 734) |
| **`references/testing.md`** | pytest, fixtures, parametrize, mocking, cobertura, execução free-threaded |
| **`references/tooling.md`** | uv, ruff, mypy/pyright, `pyproject.toml`, pre-commit, Docker |

---

## Também consultar

- `domains/api-rest/SKILL.md` — APIs REST com FastAPI/Flask/Django REST
- `domains/database/SKILL.md` — acesso a banco com SQLAlchemy / asyncpg
- `domains/security/SKILL.md` — validação de input, autenticação, proteção contra injeções (t-strings)
