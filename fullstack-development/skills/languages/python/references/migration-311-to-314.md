# Python — Migração 3.11 → 3.14

Checklist do que **quebra ou muda de comportamento** ao subir um projeto de 3.11 para 3.14, agrupado
por severidade. Fonte: `whatsnew/3.14`, seções *Porting* e *Removed*. Os recursos novos de cada versão
estão em **`python314-features.md`**; para continuar até o 3.15, ver **`migration-314-to-315.md`**.

---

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
- `asyncio.get_event_loop()` sem loop em execução emite `DeprecationWarning` ao criar um novo —
  migrar para `asyncio.run()` / `asyncio.get_running_loop()`.

## Depreciações a resolver

- `collections.abc.ByteString` / `typing.ByteString` — depreciados (saem do `__all__` no 3.15 e são
  removidos no 3.17). Usar `collections.abc.Buffer` ou `bytes | bytearray`.
- Sistema de políticas do asyncio (`get/set_event_loop_policy`, `*EventLoopPolicy`) e
  `asyncio.iscoroutinefunction()` — depreciados no 3.14, removidos no 3.16. Usar
  `asyncio.run(main(), loop_factory=...)` e `inspect.iscoroutinefunction()`.
- `from __future__ import annotations`: não é erro, mas revisar se ainda é necessário; se o alvo
  mínimo for 3.14, remover.
- Vários utilitários já obsoletos saíram de `argparse`, `ast`, `asyncio`, `email`, `importlib.abc`,
  `itertools`, `pathlib`, `pkgutil`, `pty`, `sqlite3`, `urllib` — rodar a suíte com
  `-W error::DeprecationWarning` antes de migrar.

## Extensões C

- Build free-threaded (`python3.14t`) exige que extensões C sejam recompiladas e declarem
  `Py_GIL_DISABLED`. Muitas wheels nativas ainda não publicam variante free-threaded — ver
  **`concurrency.md`**.
