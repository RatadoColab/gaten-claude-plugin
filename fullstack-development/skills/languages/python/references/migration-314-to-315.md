# Python — Migração 3.14 → 3.15

Checklist do que **quebra ou muda de comportamento** ao subir um projeto de 3.14 para 3.15, agrupado
por severidade. Fonte: `whatsnew/3.15`, seções *Porting*, *Removed* e *Deprecated*. Os recursos novos
estão em **`python315-features.md`**.

---

## Antes de começar

1. Alvo mínimo **3.15.2**. O 3.15.0 tem deadlock em imports concorrentes de `pkg.submodule` vindos de
   threads diferentes. O 3.15.2 também bloqueia certificados intermediários comprometidos da eMudhra
   (CVE-2026-115557).
2. Conferir wheels das dependências nativas (`pyreadiness.org/3.15`); no build `t`, conferir
   separadamente.
3. Atualizar o ferramental: **mypy ≥ 2.4**, **Ruff ≥ 0.17**, **uv ≥ 0.13**, **Pydantic ≥ 2.14**
   (o `pydantic-core` anterior ao 2.50 não tem wheel cp315).
4. Rodar a suíte no 3.14 com `-W error::DeprecationWarning` e corrigir o que aparecer. Depois, rodar
   no 3.15 com a mesma flag.

---

## Comportamento em runtime

- **UTF-8 padrão (PEP 686):** `open()` sem `encoding=` passa a usar UTF-8 em vez do encoding do
  locale. Afeta sobretudo Windows e containers com `LANG=C`/latin-1. Arquivo legado em cp1252/latin-1
  lido sem `encoding` explícito passa a falhar ou a ler errado. Usar `encoding="locale"` onde o
  comportamento antigo for o desejado. Para localizar os pontos afetados, rodar ainda no 3.14 com
  `-X warn_default_encoding`.
- **`frozendict` (PEP 814):** código que faz `isinstance(x, dict)` para aceitar "qualquer mapping"
  rejeita `frozendict`. Trocar por `collections.abc.Mapping` (ou `(dict, frozendict)`).
- **`sqlite3.connect()`:** todos os parâmetros, exceto `database`, passam a ser keyword-only.
  `connect("db", 5.0)` quebra; usar `connect("db", timeout=5.0)`. Os primeiros parâmetros de
  `create_function()`/`create_aggregate()` passam a ser positional-only.
- **`argparse`:**
  - `parser.add_argument("-f", "-foo")` passa a gerar `dest="foo"` (antes era `"f"`). Fixar
    `dest=` explícito.
  - `suggest_on_error=True` virou o padrão.
- **`unittest.assertWarns()` / `assertWarnsRegex()`** não engolem mais warnings que não casam.
  Testes podem começar a exibir warnings antes ocultos.
- **`base64.urlsafe_b64decode()`** não exige mais padding. Para manter a validação estrita, passar
  `padded=True`.
- **`resource.RLIM_INFINITY`** é sempre positivo; valores negativos em `setrlimit()` estão depreciados.
- **`xml.etree.ElementTree.iterparse()`** não fechado emite `ResourceWarning`. Usar
  `contextlib.closing()`.
- **`email`:** endereço não ASCII que não pode ser achatado agora levanta erro. Usar
  `EmailPolicy.utf8`.
- **`tarfile`:** as checagens de segurança novas podem rejeitar membros antes extraídos. Revisar o
  tratamento de `errorlevel`/`LinkFallbackError`.
- **`locale.getlocale()`** não remove mais modificadores `@`.

---

## Removido no 3.15

| Item | Substituto |
|---|---|
| `NamedTuple("P", x=int)` (forma com kwargs) | `class P(NamedTuple): x: int` |
| `TypedDict("TD")` / `TypedDict("TD", None)` sem campos | `class TD(TypedDict): pass` ou `TypedDict("TD", {})` |
| `typing.no_type_check_decorator` | — (remover) |
| `ByteString` em `typing.__all__`/`collections.abc.__all__` | `collections.abc.Buffer` ou `bytes \| bytearray \| memoryview` |
| Atributo de módulo `__cached__` | `__spec__.cached` |
| `http.server.CGIHTTPRequestHandler` / `--cgi` | Servidor WSGI/ASGI real |
| `PurePath.is_reserved()` | `os.path.isreserved()` |
| `glob.glob0()` / `glob1()` | `glob.glob()` |
| `importlib` `Loader.load_module()` / `zipimporter.load_module()` | `exec_module()` |
| Parâmetro `package` de `importlib.resources.files()` | `files(anchor)` |
| Módulos `sre_compile`, `sre_constants`, `sre_parse` | `re` |
| `ctypes.SetPointerType()`, `platform.java_ver()`, `types.CodeType.co_lnotab` | `co_lines()` no lugar de `co_lnotab` |
| `datetime.strptime()` com `%d` sem ano | Incluir o ano no formato |
| `ast`: construtor sem argumento obrigatório | Passar todos os campos obrigatórios |

---

## Depreciações — calendário de remoção

**Remover já (somem no 3.16; os dois primeiros já estão depreciados desde o 3.14):**
- Sistema de políticas do asyncio: `get/set_event_loop_policy` e as classes `*EventLoopPolicy`.
  Trocar por `asyncio.run(main(), loop_factory=...)` (ex.: `loop_factory=uvloop.new_event_loop`).
- `asyncio.iscoroutinefunction()` → `inspect.iscoroutinefunction()`.
- Atributo `__loader__` de módulo, código `'u'` de `array`, `~True`/`~False`, argumento `strm` de
  `logging`, extensões sem ponto em `mimetypes`, `shutil.ExecError`.

**Planejar (somem no 3.17):**
- Módulo `profile` → `profiling.tracing`.
- `typing.ByteString` / `collections.abc.ByteString` (já emitem `DeprecationWarning` no import).
- `typing._UnionGenericAlias` → `typing.get_origin()`/`get_args()`.
- `datetime.strptime()` com `%e` sem ano.

**Horizonte (3.18–3.20):**
- Linhas `import` em arquivos `.pth` dão lugar aos arquivos `.start` (PEP 829), com entry points
  `pkg.mod:callable`. Pacotes que usam `.pth` para rodar código no startup devem publicar `.start`.
- Atributos `__version__`/`version`/`VERSION` de ~25 módulos da stdlib → `sys.version_info`.
- `isinstance()` contra protocolo derivado de um `@runtime_checkable` sem o decorador próprio →
  vira `TypeError` no 3.20; decorar o protocolo filho.

**Soft deprecation (sem remoção):** `re.match()` → `re.prefixmatch()`; `PyGILState_*` na C API.

---

## Extensões C e builds nativos

- **Frame pointers (PEP 831):** build systems que compilam código nativo devem **preservar as flags
  de `sysconfig`**. Um único componente sem frame pointers quebra o unwinding de stack de profilers.
- **Free-threaded:** usar `abi3t` (PEP 803) se o build tool suportar (meson-python,
  scikit-build-core, Maturin); senão, publicar wheels `abi3` e `cp315t` separadas.
- C API removida: `PyUnicode_AsDecoded*`/`AsEncoded*`, `PyImport_ImportModuleNoBlock`,
  `PyWeakref_GetObject`/`GET_OBJECT`, `PySys_ResetWarnOptions` e as funções `Py_Get*` de
  caminho/prefixo (usar `PyConfig_Get()`).
- Build do próprio CPython: escolher explicitamente `--with-system-libmpdec` ou
  `--without-system-libmpdec`.

---

## Ajustes de projeto

- `requires-python = ">=3.15.2"` e `.python-version` com `3.15`, se o projeto abandonar o 3.14. Se
  suportar os dois, manter `>=3.14` e testar a matriz 3.14 + 3.15 em CI.
- `[tool.ruff] target-version = "py315"` e `[tool.mypy] python_version = "3.15"` **só** quando o
  piso for 3.15; senão o Ruff sugere sintaxe (`lazy`, `frozendict`) que quebra no 3.14.
- Imagem base `python:3.15-slim`.
- Considerar (opcional, sem urgência):
  - Trocar `if TYPE_CHECKING:` por `lazy import`.
  - Trocar `_MISSING = object()` por `sentinel`.
  - Trocar `MappingProxyType` usado como constante por `frozendict`.
