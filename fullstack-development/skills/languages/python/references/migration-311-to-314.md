# Python — Migração 3.11 → 3.14

Checklist do que **quebra ou muda de comportamento** ao subir um projeto de 3.11 para 3.14, agrupado
por categoria. Fontes: `whatsnew/3.12`, `whatsnew/3.13` e `whatsnew/3.14`, seções *Porting* e
*Removed*. Os recursos novos de cada versão estão em **`python314-features.md`**; para continuar até o
3.15, ver **`migration-314-to-315.md`**.

---

## Removido no 3.12 e no 3.13

Um projeto 3.11 esbarra nestas remoções antes das do 3.14.

| Versão | Removido | Substituto |
|---|---|---|
| 3.12 | `distutils` | `setuptools` / `packaging` / `sysconfig` |
| 3.12 | `imp` | `importlib` |
| 3.12 | `asynchat`, `asyncore`, `smtpd` | `asyncio`; `aiosmtpd` |
| 3.12 | Aliases antigos de `unittest` (`failUnless`, `assertEquals`, …) | Nomes atuais (`assertTrue`, `assertEqual`, …) |
| 3.12 | `configparser.SafeConfigParser`, `ConfigParser.readfp()` | `ConfigParser`, `read_file()` |
| 3.12 | `ssl.wrap_socket()`, `ssl.match_hostname()` | `SSLContext.wrap_socket()` |
| 3.12 | `setuptools` pré-instalado no `venv` | Declarar `setuptools` como dependência de build, se usado |
| 3.13 | PEP 594: `aifc`, `audioop`, `cgi`, `cgitb`, `chunk`, `crypt`, `imghdr`, `mailcap`, `msilib`, `nis`, `nntplib`, `ossaudiodev`, `pipes`, `sndhdr`, `spwd`, `sunau`, `telnetlib`, `uu`, `xdrlib` | Pacotes do PyPI ou alternativas da stdlib (`shlex.quote` no lugar de `pipes.quote`, `hashlib` no lugar de `crypt`) |
| 3.13 | `lib2to3` e `2to3` | — (remover; usar `ruff --select UP` para modernizar) |
| 3.13 | `typing.io`, `typing.re` | `typing.IO`, `typing.Pattern`/`Match` (ou `re.Pattern`) |
| 3.13 | `locale.resetlocale()` | `locale.setlocale(locale.LC_ALL, "")` |

## Comportamento em runtime

- **Anotações lazy (PEP 649):** qualquer código que leia `__annotations__` cru, ou que dependa da
  anotação ser avaliada no momento da definição, muda de comportamento. Migrar para
  `annotationlib.get_annotations()` / `typing.get_type_hints()`. Testar Pydantic, dataclasses e
  `attrs` — usar **Pydantic ≥ 2.12**.
- **`multiprocessing` / `ProcessPoolExecutor`:** método de start padrão no Unix passou de `fork` para
  `forkserver` (exceto macOS, que já era `spawn`). Código que dependia de herança implícita de estado
  do processo pai via `fork` precisa passar o estado explicitamente ou fixar
  `multiprocessing.set_start_method("fork")` cientes do risco.
- **`int()` não delega mais a `__trunc__()`:** classes conversíveis para `int` devem implementar
  `__int__()` ou `__index__()`.
- **`NotImplemented` em contexto booleano** agora levanta `TypeError` (era `DeprecationWarning`).
- `asyncio.get_event_loop()` sem loop corrente levanta `RuntimeError` (no 3.12–3.13 emitia
  `DeprecationWarning` e criava um loop) — migrar para `asyncio.run()` /
  `asyncio.get_running_loop()`.

## Depreciações a resolver

- `collections.abc.ByteString` / `typing.ByteString` — depreciados (saem do `__all__` no 3.15 e são
  removidos no 3.17). Usar `collections.abc.Buffer` (ou `bytes | bytearray | memoryview`).
- Sistema de políticas do asyncio (`get/set_event_loop_policy`, `*EventLoopPolicy`) e
  `asyncio.iscoroutinefunction()` — depreciados no 3.14, removidos no 3.16. Usar
  `asyncio.run(main(), loop_factory=...)` e `inspect.iscoroutinefunction()`.
- `from __future__ import annotations`: não é erro, mas revisar se ainda é necessário; se o alvo
  mínimo for 3.14, remover.
- Vários utilitários já obsoletos saíram de `argparse`, `ast`, `asyncio`, `email`, `importlib.abc`,
  `itertools`, `pathlib`, `pkgutil`, `pty`, `sqlite3`, `urllib` — rodar a suíte com
  `-W error::DeprecationWarning` antes de migrar.

## Extensões C

- Build free-threaded (`python3.14t`) exige que extensões C sejam recompiladas contra o build `t`
  (que define a macro `Py_GIL_DISABLED`) e declarem o slot `Py_mod_gil = Py_MOD_GIL_NOT_USED`; sem
  ele, importar a extensão reativa o GIL e emite `RuntimeWarning`. Muitas wheels nativas ainda não publicam variante free-threaded — ver
  **`concurrency.md`**.
