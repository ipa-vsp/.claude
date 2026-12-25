# Testing with pytest

- [Shape of a test](#shape-of-a-test)
- [Fixtures](#fixtures)
- [Fakes and mocks](#fakes-and-mocks)
- [Async and time](#async-and-time)
- [Properties](#properties)
- [Flaky tests](#flaky-tests)
- [Commands](#commands)

## Shape of a test

Name the behaviour, not the method: `test_rejects_negative_rate`. Arrange, act,
assert, with one reason to fail. Use parametrize for a table of cases, and give
each case an id when the values do not explain themselves.

```python
# file: test_config.py
from pathlib import Path

import pytest

from config import Config, ConfigError


def test_reads_valid_file(tmp_path: Path) -> None:
    path = tmp_path / "c.toml"
    path.write_text('rate_hz = 50\nname = "arm"\n', encoding="utf-8")
    assert Config.from_file(path) == Config(rate_hz=50.0, name="arm")


@pytest.mark.parametrize(
    "rate",
    [
        pytest.param(0, id="zero"),
        pytest.param(1001, id="too-high"),
        pytest.param(True, id="bool-is-not-a-number"),
        pytest.param("50", id="string"),
        pytest.param(float("nan"), id="nan"),
    ],
)
def test_rejects_bad_rate(rate: object) -> None:
    with pytest.raises(ConfigError, match="rate_hz"):
        Config.from_dict({"rate_hz": rate, "name": "arm"})


def test_missing_file_keeps_the_cause(tmp_path: Path) -> None:
    with pytest.raises(ConfigError) as caught:
        Config.from_file(tmp_path / "missing.toml")
    assert isinstance(caught.value.__cause__, FileNotFoundError)
```

Compare floats with `pytest.approx(expected, abs=...)` and choose the tolerance
from the problem.

## Fixtures

- Use a fixture for setup that needs cleanup or that many tests share. A plain
  helper function is simpler for building data.
- `yield` in the fixture, and clean up after it. This also runs when a test fails.
- Keep the default function scope. Use a wider scope only for something slow that
  no test changes.
- Built in: `tmp_path`, `monkeypatch`, `capsys`, `caplog`.
- Put shared fixtures in the nearest `conftest.py`.

## Fakes and mocks

Prefer, in this order: the real object, a small fake, a mock.

- Pass the dependency as an argument and give the test a fake. Patching an import
  is the last choice.
- If you must patch, patch the name **where it is used** and use `autospec=True`, so
  that a wrong call fails.
- Do not assert the order of internal calls. The test then breaks with every
  refactoring and finds no bugs.

## Async and time

```python
# file: test_fetch.py
import asyncio

import pytest

from fetch import fetch_all


def test_limits_concurrency_and_keeps_order() -> None:
    running = peak = 0

    async def fake(url: str) -> bytes:
        nonlocal running, peak
        running += 1
        peak = max(peak, running)
        await asyncio.sleep(0)  # let the other tasks run
        running -= 1
        return url.encode()

    urls = [str(i) for i in range(20)]
    result = asyncio.run(fetch_all(urls, fake, limit=3))

    assert result == [u.encode() for u in urls]
    assert peak == 3


def test_failure_is_reported() -> None:
    async def broken(url: str) -> bytes:
        raise ConnectionError(url)

    with pytest.raises(ExceptionGroup) as caught:
        asyncio.run(fetch_all(["a"], broken))
    assert caught.group_contains(ConnectionError)
```

For many async tests use `pytest-asyncio` (`asyncio_mode = "auto"`) or the `anyio`
plugin. Do not use both.

Pass a clock (`Callable[[], float]`) to code that depends on time, and move it
forward in the test. Wait for events with a deadline, never with a fixed sleep.

## Properties

Use Hypothesis when a rule holds for all inputs: parse and print give the same
value, the result is sorted, a limit is never exceeded, the fast version equals the
simple one.

```python
# file: test_property.py
from hypothesis import given
from hypothesis import strategies as st


def clamp(x: float, low: float, high: float) -> float:
    return max(low, min(x, high))


@given(st.floats(allow_nan=False))
def test_clamp_stays_in_range(x: float) -> None:
    assert -1.0 <= clamp(x, -1.0, 1.0) <= 1.0
```

## Flaky tests

Look for: a sleep, shared state, order (`pytest -p no:randomly` against random
order), real time, an unseeded generator, a fixed port or path. Fix the cause.
Do not add a rerun plugin to hide it.

## Commands

```bash
pytest -q path/test_x.py::test_name   # one test
pytest --lf -x                        # last failures, stop at the first
pytest --durations=10                 # slowest tests
pytest -n auto                        # parallel, with pytest-xdist
pytest --cov=my_tool --cov-branch --cov-report=term-missing
```

Coverage shows what is not tested. It does not show that the tests are good. Look
at the missing lines; do not chase a number.
