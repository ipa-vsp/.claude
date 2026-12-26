---
name: python-development
description: Writes, reviews, tests and packages Python using type hints, dataclasses, clear error handling, asyncio, pytest, uv and ruff. Use when creating or changing any .py file or pyproject.toml, setting up a Python project, writing pytest tests or fixtures, fixing type or lint errors, or modernising older Python code.
---

# Python Development

## First, look at the project

- `requires-python` sets the syntax you may use. Do not raise it without asking.
- Use the tools the project already has (uv, Poetry, pip; ruff, Black; mypy,
  pyright, ty). For a new project see [references/tooling.md](references/tooling.md).
- Match the style of the file you are in.

| Syntax | From |
|---|---|
| `X \| None`, `match` | 3.10 |
| `StrEnum`, `TaskGroup`, `asyncio.timeout`, `tomllib`, `ExceptionGroup` | 3.11 |
| `def f[T](x: T)`, `type A = ...`, `@override` | 3.12 |
| Annotations evaluated lazily, t-strings | 3.14 |

Python 3.10 reached its end of life in October 2026. Target 3.11 or newer in new
work.

## Types and data

- Annotate every function signature. Let inference handle local variables.
- Accept wide types and return exact ones: take `Iterable[T]`, `Sequence[T]` or
  `Mapping[K, V]`; return `list[T]` or `dict[K, V]`.
- Use `list[int]` and `X | None`, not `List` and `Optional`.
- Use `Protocol` for a dependency that you replace in tests. Use `object`, not
  `Any`, for a value whose type you do not know, and narrow it.
- Group values in `@dataclass(frozen=True, slots=True)`. Check invariants in
  `__post_init__`. Frozen does not freeze a list inside.
- Type hints do not check input at run time. Validate data from files, networks
  and users once, at the edge (Pydantic, or an explicit parser).

```python
# file: config.py
"""Parse untrusted configuration into a value that is always valid."""

import tomllib
from dataclasses import dataclass
from pathlib import Path
from typing import Any


class ConfigError(ValueError):
    """The configuration file is missing, malformed or out of range."""


@dataclass(frozen=True, slots=True)
class Config:
    rate_hz: float
    name: str

    @classmethod
    def from_file(cls, path: Path) -> "Config":
        try:
            raw = tomllib.loads(path.read_text(encoding="utf-8"))
        except (OSError, tomllib.TOMLDecodeError) as err:
            raise ConfigError(f"cannot read {path}: {err}") from err
        return cls.from_dict(raw)

    @classmethod
    def from_dict(cls, raw: dict[str, Any]) -> "Config":
        rate = raw.get("rate_hz")
        name = raw.get("name")
        # bool is a subclass of int, so exclude it by name.
        if isinstance(rate, bool) or not isinstance(rate, int | float):
            raise ConfigError(f"rate_hz must be a number, got {rate!r}")
        if not 0 < rate <= 1000:
            raise ConfigError(f"rate_hz must be in (0, 1000], got {rate}")
        if not isinstance(name, str) or not name:
            raise ConfigError("name must be a non-empty string")
        return cls(rate_hz=float(rate), name=name)
```

## Errors

- Catch the narrowest exception, close to the call that raises it.
- Keep the cause: `raise DomainError(...) from err`.
- Never `except: pass`. If you ignore an error on purpose, use
  `contextlib.suppress(SpecificError)` and say why.
- Release resources with `with`. Write your own with `@contextmanager` and
  `try/finally`.
- `assert` is for invariants and tests, not for input: `python -O` removes it.

## Common mistakes

| Wrong | Right |
|---|---|
| `def f(items=[])` | `def f(items=None)`, then create the list |
| `if x:` when 0 or `""` is valid | `if x is not None:` |
| `datetime.now()` or `utcnow()` | `datetime.now(UTC)` |
| `time.time()` for durations | `time.monotonic()` |
| `os.path` string handling | `pathlib.Path` |
| `open(p)` without encoding | `open(p, encoding="utf-8")` |
| `subprocess.run(cmd, shell=True)` | `subprocess.run([...], check=True)` |
| `logging.info(f"...")` in a hot path | `logging.info("%s", x)` |
| `zip(a, b)` when lengths must match | `zip(a, b, strict=True)` |
| Lambda or closure that uses a loop variable | Bind it: `lambda i=i: ...` |
| `pickle.load`, `yaml.load` on foreign data | JSON, `yaml.safe_load` |

## Concurrency

| Work | Use |
|---|---|
| Many network calls | `asyncio` with `TaskGroup` |
| A few blocking calls | `ThreadPoolExecutor` |
| Heavy Python computation | `ProcessPoolExecutor`, or NumPy or native code |

```python
# file: fetch.py
"""Bounded concurrency; the first failure cancels the rest."""

import asyncio
from collections.abc import Awaitable, Callable


async def fetch_all(
    urls: list[str],
    fetch: Callable[[str], Awaitable[bytes]],
    *,
    limit: int = 10,
    timeout_s: float = 30.0,
) -> list[bytes]:
    gate = asyncio.Semaphore(limit)

    async def one(url: str) -> bytes:
        async with gate, asyncio.timeout(timeout_s):
            return await fetch(url)

    async with asyncio.TaskGroup() as group:
        tasks = [group.create_task(one(url)) for url in urls]
    return [task.result() for task in tasks]
```

- Never call blocking code in a coroutine. Use `await asyncio.to_thread(f)`.
- Keep a reference to every task you create; otherwise it can be collected.
- Do not swallow `CancelledError`. Clean up, then raise it again.
- Set a timeout on every network call.

## Tests

Read [references/testing.md](references/testing.md) when you write or fix tests.
The essentials: test behaviour through the public interface; one reason to fail
per test; no sleep, no real network, no real clock; a bug fix starts with a test
that fails.

## Before you finish

Run the project's own commands. If there are none:

```bash
ruff check --fix . && ruff format .
mypy src        # or the checker in pyproject.toml
pytest -q
```

- [ ] No new `Any`, `# type: ignore` or `# noqa` without a reason beside it
- [ ] New code paths and error paths have tests
- [ ] No dependency added for something the standard library does

For deep learning code see `pytorch-patterns`; for layers see `clean-architecture`.
