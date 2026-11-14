# Python — Novidades 3.14 → 3.15

Recursos introduzidos no **Python 3.15** (lançado em 09/10/2026). Usar **somente** com versão-alvo
3.15 confirmada (ver §"Detecção de Versão-Alvo" do `SKILL.md`). Fixar no mínimo **3.15.2**: corrige
deadlock de import concorrente introduzido no 3.15.0.

Para o que **quebra** ao subir de 3.14, ver **`migration-314-to-315.md`**. Recursos de 3.12–3.14 em
**`python314-features.md`**.

---

## PEP 810 — Imports Lazy Explícitos

Soft keyword `lazy`: o módulo só é carregado no **primeiro uso do nome**. Reduz tempo de startup de
CLIs e serviços com muitas dependências pesadas.

```python
lazy import json
lazy from pathlib import Path

def load(raw: str) -> dict[str, object]:
    return json.loads(raw)                  # json só é importado na primeira chamada

print("Iniciando...")                       # json e pathlib ainda não foram carregados
```

Regras:

- Só no **escopo de módulo**. Dentro de função, corpo de classe ou `try`/`except`/`finally` é
  `SyntaxError`; `lazy from x import *` e `lazy from __future__ import ...` também.
- Erro de import (módulo ausente) aparece **no ponto de uso**; o traceback mostra o uso e a linha do
  `lazy import`. Não usar `lazy` em import cuja falha precisa abortar o startup.
- Import com efeito colateral (registro de plugins, monkey-patching, `logging.config`) deve ficar
  **eager**.
- Controle global: `-X lazy_imports=all|none|normal` / `PYTHON_LAZY_IMPORTS`; em runtime,
  `sys.set_lazy_imports()` e `sys.set_lazy_imports_filter(fn)` (o filtro recebe módulo importador,
  módulo importado e fromlist, e devolve `True` para lazy).

**Código que roda em 3.14 e 3.15:** usar `__lazy_modules__`, ignorado pelo 3.14:

```python
__lazy_modules__ = ["json", "pathlib"]   # lazy no 3.15; import normal no 3.14
import json
import pathlib
```

**`lazy` × `if TYPE_CHECKING:`** — em alvo 3.15, preferir `lazy import` para imports usados só em
anotações (com PEP 649 a anotação não força o carregamento). O Ruff 0.17 já recomenda isso nas regras
`TC001`–`TC003`; `TID254`/`TID255` impõem listas `require-lazy`/`ban-lazy` e acusam import lazy
resolvido imediatamente.

---

## PEP 814 — `frozendict` Built-in

Mapeamento imutável e hashable (se chaves e valores forem hashable). Preserva ordem de inserção, mas a
igualdade ignora a ordem.

```python
config = frozendict(host="db", port=5432)
config["port"] = 1        # TypeError
cache = {config: conn}    # hashable — serve de chave de dict ou item de set
```

- **Não herda de `dict`** (herda de `object`): `isinstance(x, dict)` devolve `False`. Em API que aceita
  qualquer mapeamento, checar `collections.abc.Mapping`.
- Aceito por `json`, `pickle`, `copy`, `pprint`, `marshal`, `xml.etree`; `eval()`/`exec()` aceitam como
  globals. Para JSON profundamente imutável: `json.loads(s, object_pairs_hook=frozendict,
  array_hook=tuple)`.
- Substitui `types.MappingProxyType` como "dict somente leitura" quando o objetivo é imutabilidade
  real (o proxy reflete mutações do dict original).
- Anotação: `frozendict[str, int]`.

---

## PEP 661 — `sentinel` Built-in

Valor único para "ausente", distinto de `None`, com repr legível, preservado por `copy`/`pickle` e
utilizável em anotações.

```python
MISSING = sentinel("MISSING")

def get(key: str, default: int | MISSING = MISSING) -> int:
    if default is MISSING:          # comparar sempre com `is`
        ...
```

- Atribuir a uma variável de mesmo nome do argumento — é o que permite pickling e o uso em type hints.
  No corpo de uma classe `Cls`, usar o nome qualificado: `MISSING = sentinel("Cls.MISSING")`.
- `repr=` opcional: `sentinel("MISSING", repr="<MISSING>")`. Não aceita subclasse.
- Substitui `_MISSING = object()` (repr ilegível, não tipável) e `enum` de um membro só.

---

## PEP 798 — Unpacking em Comprehensions

`*` e `**` passam a valer no elemento de comprehensions e generator expressions.

```python
[*xs for xs in groups]          # achata: [x for xs in groups for x in xs]
{*s for s in sets}              # união de sets
{**d for d in layers}           # merge de dicts; o último vence
(*row for row in rows)          # generator achatado; também em `async for`
```

Preferir à comprehension dupla quando o objetivo for só achatar/mesclar.

---

## PEP 686 — UTF-8 como Encoding Padrão

`open()`, `Path.read_text()` e afins sem `encoding=` passam a usar **UTF-8** em qualquer locale
(inclusive Windows). Fim da classe de bugs "funciona no Linux, quebra no Windows".

- Continuar passando `encoding="utf-8"` explícito em código que também roda em 3.14.
- Para ler arquivo no encoding do sistema: `encoding="locale"`.
- Reverter globalmente: `PYTHONUTF8=0` ou `-X utf8=0` (só como paliativo de migração).

---

## PEP 799 — Pacote `profiling` e o Profiler por Amostragem

- `profiling.tracing`: profiler determinístico (o antigo `cProfile`, que segue como alias).
- `profiling.sampling` (**Tachyon**): profiler estatístico de baixo overhead, até 1 MHz, que se anexa
  a processo vivo sem instrumentação. Modos `--mode wall|cpu|gil|exception`; saídas `--flamegraph`,
  `--collapsed`, `--pstats`, `--gecko` (Firefox Profiler), `--heatmap`; `--live` para TUI;
  `--async-aware` para tasks asyncio.

```bash
python -m profiling.sampling run --flamegraph app.py
python -m profiling.sampling attach --mode cpu 1234
```

- Módulo `profile` (puro Python) **depreciado**, removido no 3.17 → usar `profiling.tracing`.
- Frame pointers ligados por padrão (PEP 831) melhoram o unwinding de `perf`, eBPF e afins.

---

## PEP 791 — `math.integer`

Funções inteiras exatas num módulo próprio: `comb`, `factorial`, `gcd`, `isqrt`, `lcm`, `perm`. As
versões em `math` continuam existindo; preferir `math.integer` em alvo 3.15 por deixar claro que o
resultado é inteiro exato.

---

## `tomllib` lê TOML 1.1

Retrocompatível com TOML 1.0. Novidades: quebra de linha e vírgula final em tabelas inline, escapes
`\xHH` e `\e`, segundos opcionais em datetime/time (`dt = 2010-02-03 14:15`). Um `pyproject.toml` que
usar sintaxe 1.1 **não** é lido por ferramentas em 3.14 — evitar enquanto o projeto suportar 3.14.

---

## `re.prefixmatch()`

Novo nome explícito para `re.match()`/`Pattern.match()`, que entram em *soft deprecation* (sem
remoção prevista). Motivo: em outras engines "match" significa o que no Python é `search`. Em alvo
3.15, preferir `re.prefixmatch()`; para casar a string inteira, continuar com `re.fullmatch()`.

---

## Tipos

| Recurso | Uso |
|---|---|
| `TypedDict(closed=True)` (PEP 728) | Rejeita chaves fora das declaradas |
| `TypedDict(extra_items=T)` (PEP 728) | Aceita chaves extras com valor do tipo `T` |
| `TypeForm[T]` (PEP 747) | Anota parâmetro que recebe uma *expressão de tipo* (`int`, `list[str]`, `A \| B`) |
| `@typing.disjoint_base` (PEP 800) | Base cujo layout impede herança múltipla com outra base disjunta (builtins, extensões C) |
| `TypeVarTuple(bound=..., covariant=...)` | Paridade com `TypeVar`/`ParamSpec` |
| `slice[int, int, int]` | `slice` passa a ser genérico |
| `sentinel` / `frozendict[K, V]` | Ver seções acima |

Exemplos em **`type-hints.md`**. Suporte de ferramentas: mypy ≥ 2.4, ty 0.0.86+, Pyright atual.

---

## Free-threading e Extensões C

- O build `python3.15t` continua **opt-in** (o padrão segue com GIL). Instaladores oficiais do macOS
  já incluem o build free-threaded.
- **Stable ABI free-threaded `abi3t` (PEP 803):** uma única wheel serve a várias versões do build
  `t`. Exige APIs da PEP 697 e o export hook `PyModExport_*` (PEP 793). Suportado por meson-python,
  scikit-build-core e Maturin.
- C API protegida contra finalização do interpretador (PEP 788); `PyGILState_*` em soft deprecation.
- Detalhes de adoção e ressalvas em **`concurrency.md`**.

---

## JIT e Performance

- JIT experimental bem mais rápido (~7–8% de média geométrica em x86-64 Linux; 11–12% em AArch64
  macOS sobre o interpretador tail-call). **Continua experimental e desligado por padrão** — não
  contar com ele para decisões de arquitetura.
- Binários oficiais Windows 64-bit passam a usar o interpretador tail-call.
- `base64` ~2–3x mais rápido; Base32/Ascii85/Base85/Z85 reescritos em C.
- `subprocess.Popen.wait(timeout=...)` orientado a evento (`pidfd`/`kqueue`), sem polling.

---

## Mensagens de Erro e DX

- `AttributeError` sugere atributos aninhados (`Did you mean '.inner.area'?`) e nomes de outras
  linguagens (`'list' object has no attribute 'push'. Did you mean '.append'?`).
- Cores por padrão em `python --help`, exceções não levantáveis e várias CLIs da stdlib; autocomplete
  colorido no REPL, com sugestão de atributos em `from ... import`.
- `argparse` sugere opção parecida em erro de digitação (`suggest_on_error=True` por padrão).

---

## Miscelânea de stdlib

| Adição | Uso |
|---|---|
| `bytearray.take_bytes()` | Extrai o conteúdo como `bytes` sem cópia extra |
| `unicodedata` (Unicode 17) | `iter_graphemes()`, `grapheme_cluster_break()`, `isxidstart()`, `block()` |
| `urllib.parse.urlsplit(..., missing_as_none=True)` | Distingue componente ausente de vazio |
| `zlib.crc32_combine()` / `adler32_combine()` | Combina checksums de blocos processados em paralelo |
| `xml.is_valid_name()` / `is_valid_text()` | Validação de nomes e texto XML |
| `__slots__` com `__dict__`/`__weakref__` | Declarável em qualquer classe |
| `match` com `+` unário em literal | `case +1:` |

---

## Resumo Rápido

| Recurso | Benefício principal |
|---|---|
| `lazy import` (PEP 810) | Startup mais rápido sem `import` dentro de função |
| `__lazy_modules__` | Lazy no 3.15, inofensivo no 3.14 |
| `frozendict` (PEP 814) | Mapeamento imutável e hashable nativo |
| `sentinel` (PEP 661) | Valor "ausente" tipável, com repr e pickle |
| `[*xs for xs in ...]` (PEP 798) | Achatar/mesclar sem comprehension dupla |
| UTF-8 padrão (PEP 686) | Fim da dependência do locale em `open()` |
| `profiling.sampling` (PEP 799) | Profiler por amostragem que se anexa a processo vivo |
| `math.integer` (PEP 791) | Funções inteiras exatas agrupadas |
| TOML 1.1 em `tomllib` | Tabelas inline multilinha |
| `re.prefixmatch()` | Nome sem ambiguidade para `re.match` |
| `TypedDict closed/extra_items`, `TypeForm` | Tipagem mais precisa de dicts e de fábricas de tipo |
| `abi3t` (PEP 803) | Uma wheel nativa para várias versões free-threaded |
