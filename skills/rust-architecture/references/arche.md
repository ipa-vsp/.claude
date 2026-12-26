# Project notes: Arche

Read this only when the workspace contains `src/arche` or `arche-*` crates. The
Rust skills use generic `robot-*` names; in Arche the prefix is `arche-`
(`robot-core` → `arche-core`, `robot_testkit` → `arche_testkit`).

These notes were moved out of the general skills. Check paths and step numbers
against the workspace before you rely on them.

## Read first

| File | Tells you |
|---|---|
| `src/arche/docs/migration/RUST_WORKSPACE.md` | Crate map and allowed dependency edges |
| `src/arche/docs/migration/COMPATIBILITY_MATRIX.md` | C++ behaviour to preserve, port-or-wrap decision, oracle and tolerance per component |
| `STATUS.md` | Current step. Do not implement items planned for a later step |
| `implementation.md` | Step numbers used in ADRs |

ADRs go in `src/arche/docs/migration/adr/NNNN-short-title.md`.

## Crates

```text
adapters / roots   arche-ros2  arche-python  arche-cli  arche-benchmark
implementations    arche-kinematics  arche-planning  arche-trajectory  arche-ffi-*
contracts          arche-plugin-api
domain             arche-core ← arche-model ← arche-scene
test helpers       arche-testkit (dev-dependency only)
```

- FFI crates: one `arche-ffi-<lib>` per library (Pinocchio, coal, OMPL, possibly
  ProxSuite), shared helpers in `arche-ffi-common`. Only these may allow
  `unsafe_code`.
- Pinocchio 3 (Jazzy, hpp-fcl) and Pinocchio 4 (Lyrical, coal) are
  API-incompatible. Never link both.
- `arche-ffi-coal` links coal with octomap.

## Checks (run in `src/rust/`)

```bash
cargo fmt --all --check
cargo clippy --workspace --all-targets --locked -- -D warnings
cargo test --workspace --all-targets --locked
python3 -I tools/check_layering.py     # update ALLOWED when you add a crate
cargo deny check -A unused-wrapper     # update [bans] in deny.toml too
```

## Definition of done

- `STATUS.md` row updated with evidence (test names, commands), not claims.
- Every intended difference from C++ behaviour has an ADR.
- Status codes keep a mapping table, e.g. `ErrorCode::kInvalidState` →
  `ArcheError::InvalidState`.

## Golden files

| Item | Path |
|---|---|
| Input robots (from the C++ tests) | `arche/docs/migration/fixtures/robots/`, provenance in `fixtures/manifest.json` |
| Golden outputs | `arche/docs/migration/fixtures/golden/<area>/<case>.json` |
| Loader | `arche_testkit::robot_fixture(name)`, `robot_fixture_names()` |

Goldens come only from the approved test-only C++ dump harness (`STATUS.md` §6,
item 4). If the golden directory does not exist yet, do not create files by hand
or from the Rust implementation.

## Benchmarks

`arche-benchmark` is the scenario runner; `--profile bench` is release plus debug
info.
