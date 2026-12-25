# Python tooling

Versions seen in December 2026: uv 0.14, ruff 0.17, mypy 2.5, ty 1.5, pytest 9.2.
Let the lock file fix the exact versions.

## New project

```bash
uv init --package my-tool && cd my-tool
uv add httpx                       # run-time dependency
uv add --dev pytest ruff mypy      # development tools
uv run pytest                      # creates the environment when needed
```

- Commit `pyproject.toml` **and** `uv.lock`. In CI use `uv sync --locked`.
- Use the `src/` layout, so that tests import the installed package.
- Do not mix `pip install` into an environment that uv manages.
- One tool for one job: ruff replaces Black, isort, Flake8 and pyupgrade.

```toml
[project]
name = "my-tool"
version = "0.1.0"
requires-python = ">=3.11"
dependencies = []

[project.scripts]
my-tool = "my_tool.cli:main"

[dependency-groups]
dev = ["mypy", "pytest", "ruff"]

[build-system]
requires = ["hatchling"]
build-backend = "hatchling.build"

[tool.ruff.lint]
select = ["E", "F", "W", "I", "UP", "B", "SIM", "RUF", "PT", "PTH", "ASYNC", "S"]

[tool.ruff.lint.per-file-ignores]
"tests/**" = ["S101"]  # assert is right in tests

[tool.mypy]
strict = true

[tool.pytest.ini_options]
testpaths = ["tests"]
addopts = ["-ra", "--import-mode=importlib"]
strict = true
filterwarnings = ["error"]
```

Ruff reads the target version from `requires-python`. `strict = true` for pytest
needs version 9; before that use `--strict-markers --strict-config` and
`xfail_strict = true`.

## Single-file scripts

Declare dependencies in the file and run it with `uv run script.py`:

```python
# /// script
# requires-python = ">=3.11"
# dependencies = ["httpx"]
# ///
```

## Type checkers

mypy and pyright are the safe choices for a library. ty (from Astral) is much
faster; compare its result on your code before you depend on it. Use one checker
in CI. For an old code base, make new modules strict and leave the rest.

## Native code

Bind C++ with nanobind (or pybind11 when the project uses it) and Rust with PyO3
and maturin. Release the GIL during long native work, and keep the binding thin.

## Existing projects

Do not migrate Poetry, Black or `setup.py` as part of another change. Propose it
separately. ROS 2 `ament_python` packages keep their `setup.py`, because colcon
needs it.
