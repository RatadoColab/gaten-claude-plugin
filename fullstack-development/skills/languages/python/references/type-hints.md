# Python — Sistema de Tipos e Type Hints

Guia de anotações de tipo para **Python 3.14–3.15**, com exemplos práticos. Para a linha do tempo
das mudanças (PEP 695, PEP 649, `TypeIs`), ver **`python314-features.md`**. Recursos exclusivos do
3.15 estão na seção **"Tipos no 3.15"**; usar só com alvo 3.15 confirmado.

---

## Anotações em 3.14 (PEP 649 / 749)

Desde o 3.14 as anotações são avaliadas **tardiamente** por padrão: só são resolvidas quando algo as
lê. Continuam sendo objetos reais — não viram strings.

```python
# Forward reference funciona sem aspas e sem import de __future__
class Node:
    def __init__(self, value: int, next: Node | None = None) -> None:
        self.value = value
        self.next = next
```

**`from __future__ import annotations`** (PEP 563) deixou de ser recomendado:

- Só usar se o alvo mínimo do projeto ainda for **< 3.14**.
- Ele **força** o modo antigo — todas as anotações viram string. Pydantic e dataclasses resolvem as
  strings, mas a introspecção falha com tipos definidos em escopo local ou não resolvíveis nos
  globais do módulo.
- Em projeto 3.14-only, remover o import.

Para ler anotações em runtime, nunca acessar `__annotations__` cru:

```python
from annotationlib import get_annotations, Format
from typing import get_type_hints

get_type_hints(Item)                              # resolve os tipos (uso mais comum)
get_annotations(func, format=Format.FORWARDREF)   # nomes indefinidos viram marcador, não NameError
```

---

## Built-in Types como Genéricos

Usar os tipos built-in diretamente. Não importar `List`, `Dict`, `Tuple`, `Set` de `typing`.

```python
def process(items: list[str]) -> dict[str, int]:
    return {item: len(item) for item in items}

def coordinates() -> tuple[float, float]:
    return (1.0, 2.0)

def parse_scores(raw: str) -> tuple[int, ...]:     # tupla homogênea de tamanho variável
    return tuple(int(x) for x in raw.split(","))

def group(items: list[dict[str, str]]) -> dict[str, list[str]]:   # genéricos aninhados
    result: dict[str, list[str]] = {}
    for item in items:
        result.setdefault(item["key"], []).append(item["value"])
    return result
```

| Tipo | Forma atual | Forma legada (`typing`) |
|---|---|---|
| Lista | `list[str]` | `List[str]` |
| Dicionário | `dict[str, int]` | `Dict[str, int]` |
| Tupla | `tuple[int, str]` | `Tuple[int, str]` |
| Conjunto | `set[float]` | `Set[float]` |
| Frozenset | `frozenset[str]` | `FrozenSet[str]` |

---

## Union e Optional

```python
def find_user(user_id: int) -> User | None: ...    # preferir sobre Optional[User]
def parse(value: str | int | bytes) -> str: ...    # preferir sobre Union[str, int, bytes]
```

`Optional[X]` é exatamente `X | None`; `Union[A, B]` é `A | B`. Usar sempre a forma com `|` em código
novo. `Optional`/`Union` só permanecem para ler código antigo.

---

## Genéricos — Sintaxe PEP 695 (3.12+)

Declarar o parâmetro de tipo entre colchetes na própria função, classe ou alias. Sem `TypeVar` solto,
sem herdar `Generic[T]`.

```python
def first[T](items: list[T]) -> T | None:
    return items[0] if items else None

class Stack[T]:
    def __init__(self) -> None:
        self._items: list[T] = []

    def push(self, item: T) -> None:
        self._items.append(item)

    def pop(self) -> T:
        return self._items.pop()

    def peek(self) -> T | None:
        return self._items[-1] if self._items else None

stack: Stack[int] = Stack()
stack.push(42)
value: int = stack.pop()

type Pair[T] = tuple[T, T]                          # alias genérico
type Json = None | bool | int | float | str | list[Json] | dict[str, Json]  # recursivo; `type` é lazy, sem aspas
```

### Bounds e constraints

```python
from collections.abc import Sequence

def clamp[T: (int, float)](value: T, lo: T, hi: T) -> T:  # constraints: int ou float
    return max(lo, min(value, hi))

def first[T: Sequence[str]](items: T) -> T:              # bound: T é subtipo de Sequence[str]
    return items

def coerce[T: (int, float, str)](raw: str, kind: type[T]) -> T:   # constraints: um dos três
    return kind(raw)
```

### Defaults de parâmetro de tipo (PEP 696, 3.13+)

```python
class Response[T = dict[str, object]]:              # Response sem argumento == Response[dict[str, object]]
    def __init__(self, body: T) -> None:
        self.body = body
```

### Variância e `ParamSpec`

Variância é **inferida** automaticamente na sintaxe PEP 695 — não declarar `covariant`/`contravariant`
à mão. Para assinatura de callables preservada, usar `**P`:

```python
import functools
import logging
from collections.abc import Callable

logger = logging.getLogger(__name__)

def with_logging[**P, R](fn: Callable[P, R]) -> Callable[P, R]:
    @functools.wraps(fn)                                 # preserva __name__, __doc__, __wrapped__
    def wrapper(*args: P.args, **kwargs: P.kwargs) -> R:
        logger.info("calling %s", fn.__name__)
        return fn(*args, **kwargs)
    return wrapper
```

### Sintaxe legada (só para ler código anterior a 3.12)

```python
from typing import TypeVar, Generic

T = TypeVar("T")
class Box(Generic[T]): ...          # equivalente a `class Box[T]`
```

### Variadic generics — `TypeVarTuple`

Para preservar os tipos de uma coleção de tamanho variável (frameworks de pipeline, `zip` tipado).
Avançado — usar só em código de biblioteca de baixo nível; em código de aplicação, preferir `Protocol`
ou um genérico simples.

```python
def pipeline[*Ts](*steps: *Ts) -> tuple[*Ts]:      # sintaxe PEP 695 para *Ts
    return steps
```

---

## `@override` (3.12+)

```python
from typing import override

class SqlRepository(Repository):
    @override
    def save(self, entity: object) -> None:        # erro estático se `save` sumir do pai
        ...
```

---

## `TypeIs` × `TypeGuard`

`TypeIs` refina o tipo **nos dois ramos**; `TypeGuard` só no ramo verdadeiro. Usar `TypeIs` por padrão.

```python
from typing import TypeIs

def is_str(val: int | str) -> TypeIs[str]:      # o tipo estreitado deve ser subtipo do de entrada
    return isinstance(val, str)

def describe(value: int | str) -> str:
    if is_str(value):
        return value.upper()     # value: str
    return str(value + 1)        # value: int
```

---

## Protocol — Duck Typing Estático

Verificação estrutural, sem herança nem import da interface pela classe concreta.

```python
from typing import Protocol, runtime_checkable

@runtime_checkable
class Drawable(Protocol):
    def draw(self, x: int, y: int) -> None: ...
    def bounds(self) -> tuple[int, int, int, int]: ...

class Circle:                                        # não herda de Drawable
    def __init__(self, radius: int) -> None:
        self.radius = radius
    def draw(self, x: int, y: int) -> None: ...
    def bounds(self) -> tuple[int, int, int, int]:
        return (0, 0, self.radius * 2, self.radius * 2)

def render_all(shapes: list[Drawable]) -> None:
    for shape in shapes:
        shape.draw(0, 0)

assert isinstance(Circle(5), Drawable)              # só funciona com @runtime_checkable
```

Protocol genérico usa a mesma sintaxe PEP 695: `class Container[T](Protocol): ...`.

---

## TypedDict

```python
from typing import TypedDict, Required, NotRequired, ReadOnly

class UserDict(TypedDict):                          # todas as chaves obrigatórias
    id: int
    name: str
    email: str

class UpdatePayload(TypedDict, total=False):        # todas opcionais
    name: str
    email: str

class EventDict(TypedDict):                         # misto
    id: ReadOnly[int]                               # imutável para o type checker (3.13+)
    title: Required[str]
    description: NotRequired[str]
    tags: NotRequired[list[str]]
```

---

## Dataclasses

```python
from dataclasses import dataclass, field
from datetime import datetime

@dataclass
class Product:
    name: str
    price: float
    tags: list[str] = field(default_factory=list)   # default mutável
    created_at: datetime = field(default_factory=datetime.now)

    def __post_init__(self) -> None:
        if self.price < 0:
            raise ValueError(f"price must be non-negative, got {self.price}")

@dataclass(frozen=True, slots=True)                  # imutável, hashable, sem __dict__
class Point:
    x: float
    y: float

    def distance_to(self, other: Point) -> float:
        return ((self.x - other.x) ** 2 + (self.y - other.y) ** 2) ** 0.5
```

| Característica | `@dataclass` | `NamedTuple` |
|---|---|---|
| Mutável | Sim (padrão) | Não |
| `__post_init__` | Sim | Não |
| `field(default_factory=)` | Sim | Não |
| Compatível com tuple | Não | Sim |
| `frozen=True` / `slots=True` | Sim | N/A (sempre imutável) |

---

## Pydantic v2

Usar **Pydantic ≥ 2.12** no Python 3.14 (versões anteriores não lidam com anotações lazy da PEP 649)
e **≥ 2.14** no 3.15 (primeira linha com wheels cp315 do `pydantic-core`).

```python
from pydantic import BaseModel, field_validator, model_validator, Field
from datetime import datetime

class Address(BaseModel):
    street: str
    city: str
    zip_code: str = Field(pattern=r"^\d{5}-\d{3}$")

class User(BaseModel):
    id: int
    name: str = Field(min_length=2, max_length=100)
    email: str
    age: int = Field(ge=0, le=150)
    address: Address | None = None
    created_at: datetime = Field(default_factory=datetime.now)

    @field_validator("email")
    @classmethod
    def normalize_email(cls, value: str) -> str:
        if "@" not in value:
            raise ValueError("invalid email format")
        return value.lower()

    @model_validator(mode="after")
    def check_minor(self) -> User:
        if self.age < 18 and self.address is None:
            raise ValueError("minors must have an address")
        return self

user = User(id=1, name="Carlos", email="CARLOS@Example.com", age=25)
user.email                       # "carlos@example.com"
user.model_dump()                # dict
user.model_dump_json()           # str
User.model_validate(raw_dict)    # parse (substitui .parse_obj() da v1)
```

---

## Typing Extras

```python
from typing import Literal, Final, ClassVar, Annotated

Mode = Literal["read", "write", "append"]
def open_file(path: str, mode: Mode = "read") -> None: ...

MAX_SIZE: Final = 1000                              # não pode ser reatribuída

class Config:
    DEBUG: ClassVar[bool] = False                   # atributo de classe, não de instância
    instance_value: int                             # atributo de instância

# Annotated: metadados no tipo (Pydantic, FastAPI)
PositiveInt = Annotated[int, Field(gt=0)]
NonEmptyStr = Annotated[str, Field(min_length=1)]
```

---

## Tipos no 3.15

Só com versão-alvo 3.15 confirmada. Requer mypy ≥ 2.4 (ou Pyright/ty atuais).

### `TypedDict` fechado e com itens extras (PEP 728)

```python
from collections.abc import Mapping
from typing import TypedDict

class Point(TypedDict, closed=True):        # chave não declarada é erro
    x: int
    y: int

class Headers(TypedDict, extra_items=str):  # chaves extras permitidas, valor sempre str
    content_type: str

def total(values: Mapping[str, int]) -> int: ...
total(Point(x=1, y=2))                       # ok só porque Point é closed (sem chaves ocultas)
```

Sem `closed=True`, um `TypedDict` pode carregar chaves extras não declaradas (via subtipo
estrutural), então o type checker não o aceita como `Mapping[str, int]`. `closed` fecha essa porta;
`extra_items` declara o tipo das chaves a mais. É a forma tipada de "payload estrito" sem recorrer a
Pydantic.

### `TypeForm` (PEP 747)

Anota parâmetro que recebe uma **expressão de tipo**, não uma instância: fábricas, validadores
genéricos, `cast` próprio.

```python
from typing import Any, TypeForm

def parse_as[T](tp: TypeForm[T], raw: Any) -> T: ...

parse_as(int | None, data)       # T inferido como int | None
parse_as(list[str], data)        # T inferido como list[str]
```

`type[T]` só aceita classes; `TypeForm[T]` aceita uniões, `Literal`, genéricos parametrizados etc.

### `sentinel` e `frozendict` como tipos

```python
MISSING = sentinel("MISSING")

def lookup(key: str, default: str | MISSING = MISSING) -> str:
    if default is MISSING:
        raise KeyError(key)
    return default

FROZEN_DEFAULTS: frozendict[str, int] = frozendict(retries=3, timeout=30)
```

O type checker estreita `default` para `str` depois do `is MISSING`. Em 3.14, a alternativa tipável
é um `enum` de um único membro.

### Outros

- `@typing.disjoint_base` (PEP 800): marca classes cujo layout impede herança múltipla com outra
  base disjunta. Uso principal é em stubs de extensões C, raramente em código de aplicação.
- `TypeVarTuple` aceita `bound=`, `covariant=`, `contravariant=` e `infer_variance=`.
- `slice[int, int, int]`: `slice` passa a ser genérico.
- Removidos: `NamedTuple("P", x=int)` (forma com kwargs), `TypedDict("TD")` sem campos,
  `typing.no_type_check_decorator`. Ver **`migration-314-to-315.md`**.

---

## Tabela de Referência Rápida

| Necessidade | Anotação | Quando usar |
|---|---|---|
| Coleção homogênea | `list[str]`, `set[int]` | Tipo único de elemento |
| Mapeamento | `dict[str, Any]` | Chave-valor |
| Valor opcional | `X \| None` | Campo ou retorno pode ser `None` |
| Múltiplos tipos | `str \| int \| bytes` | União de tipos distintos |
| Função/classe genérica | `def f[T]`, `class C[T]` | Reutilização preservando o tipo |
| Alias de tipo | `type Nome = ...` | Nomear união ou estrutura recorrente |
| Estreitar tipo | `-> TypeIs[T]` | Predicado que refina nos dois ramos |
| Sobrescrita explícita | `@override` | Método que sobrescreve o da superclasse |
| Interface estrutural | `Protocol` | Duck typing com checagem estática |
| Dict com schema fixo | `TypedDict` | Resposta de API, configuração |
| Data model simples | `@dataclass` | Agrupamento de campos relacionados |
| Data model imutável | `@dataclass(frozen=True, slots=True)` | Value objects |
| Data model + validação | `pydantic.BaseModel` | Input externo, APIs |
| Conjunto fixo de valores | `Literal["a", "b"]` | Parâmetros com opções fixas |
| Constante ireatribuível | `Final` | Configurações, limites |
