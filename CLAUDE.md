# Working agreement

This folder holds skills, sub-agents and rules for software development in any project: C++,
Python, Rust, ROS 2 and robotics, machine learning, and others. Detailed knowledge is in
`skills/`; this file only routes to it.

## Find the project type, then load the matching skill

Look at the files in the repository. Several rows can apply. To load a skill, use the Skill tool,
or read `.claude/skills/<name>/SKILL.md`.

| In the project | Load | Usual checks (the project's own commands win) |
|---|---|---|
| `CMakeLists.txt`, `.cpp`, `.hpp` | `cpp-development` | `cmake --build build && ctest --test-dir build --output-on-failure` |
| `pyproject.toml`, `setup.py`, `.py` | `python-development` | `ruff check . && pytest -q` |
| `Cargo.toml`, `.rs` | `rust-patterns` | `cargo fmt --check && cargo clippy --all-targets -- -D warnings && cargo test` |
| `package.xml` (ROS 2) | `ros2-development`, plus the language | `colcon build` and `colcon test` from the workspace root, then `colcon test-result --all` |
| `import torch` | `pytorch-patterns` | One batch on a small configuration |
| Isaac Lab | `isaaclab` (routes to its sub-skills) | Smoke test with few environments |
| Anything else (web, Go, scripts) | none; follow the project | Commands in the README, CI or `package.json` |

| Task | Load |
|---|---|
| Decide where code belongs, design a module, untangle a class | `clean-architecture` |
| Something fails, hangs, is slow, or fails sometimes | `debugging` |
| Rust crate layout and public API; Rust with C++; Rust tests and numerics | `rust-architecture`; `rust-ffi`; `rust-testing` |
| ROS 2 controllers and hardware; ROS 2 tests | `ros2-control`; `ros2-testing` |
| Compare planners, IK or collision checkers | `robotics-planning-benchmark` |
| Tidy a working diff | `/simplify` in Claude Code, `code-simplify` in other agents |
| Knowledge vault; code or document graph | `rea-wiki-vault`; `graphify` |
| Documents and writing | `doc-coauthoring`, `humanizer`, `ste` (only when named), `linkedin-post`, `cv-toolkit` |
| Diagrams; a video from a paper | `excalidraw-diagram`; `paper2video` |
| Structure a long request; hand over to a new session | `prompt-master`; `handoff` |
| Install or check ponytail and caveman | `plugin-skills-setup` |

**`robotics-mentor` is manual only.** Load it only when the user types `/robotics-mentor`, never
because a message sounds like a learning question. It stays on until the user says "exit mentor"
or "just tell me".

When the user types `/graphify`, load that skill before anything else.

## Rules

`rules/development.md` always applies. `rules/testing.md` and `rules/ros2.md` load when you open a
matching file. Agents without path-scoped rules should read them when they work on such files.

## Sub-agents: only with `uab` or `uat`

**Default: do not start sub-agents.** Work inline. A message that contains `uab` or `uat` switches
the workflow on **for that message only**; it can contain both. "Skip the agents" switches it off.
Announce each agent in one line.

### `uab`: build and review

| When | Agent |
|---|---|
| Before code: new module, public API, data model, or a choice that is hard to reverse | `uab-architect` (once per feature) |
| New behaviour without tests, or a bug that needs a regression test | `uab-test-writer` |
| A build, install or compile step fails | `uab-build-fixer` |
| Training or inference fails or does not learn | `uab-ml-debugger` |
| The user pastes a log or stack trace | `uat-diagnoser` |
| A set of edits is finished | `uab-reviewer` (once for the whole set) |
| The change can move hardware, hurt someone or destroy data | `uab-safety-reviewer`, in addition |

Skip the review for changes to comments, text or whitespace only. After blocking findings are fixed,
review the fixes once more, not the whole change.

### `uat`: run and test the live system

```text
uat-operator (start, drive) -> as expected? -> uat-operator (stop) -> done
        | no
uat-diagnoser -> uat-fixer -> uat-operator (same test again)
```

- At most three rounds. Then report what is known and ask the user.
- `UNRESOLVED` goes back to the operator for the measurement that is missing.
- If the fixer says that a safety review is needed, run `uab-safety-reviewer` before the re-run.

### The main session's job

- Sub-agents cannot ask the user. When one returns `NEEDS_INPUT` or `NEEDS_APPROVAL`, **ask the
  user**, then start it again with the answer. Never approve hardware motion, production changes or
  costs for the user.
- Give each agent all it needs: goal, files, exact commands, expected result, and earlier reports.
  It does not see this conversation.
- Run read-only agents in parallel. Never let two agents edit the same files.
- Check a claim of success (test output, diff) before you repeat it.

## ponytail and caveman

ponytail means the least code that works. caveman means short replies. In the **main session** both
are off until the user asks. **Sub-agents** have the short rules built in, so they work without the
plugins:

| | ponytail | caveman |
|---|---|---|
| `uab-architect` | names the smallest option | off |
| `uab-reviewer` | flags over-built code | minor findings only |
| `uab-safety-reviewer` | off | off |
| `uab-test-writer` | few, clear tests | on |
| `uab-build-fixer`, `uab-ml-debugger`, `uat-fixer` | on | on |
| `uat-operator`, `uat-diagnoser` | not needed | on |

ponytail never removes input checks, error handling, security, safety code, tests or set-up that a
framework requires. caveman never applies to code, comments, commits, documents, warnings, approval
requests or questions, and exact text (commands, errors, numbers) is never shortened.

## Project facts belong in the project

Robot limits, addresses, crate maps and other project facts go in that project's own `CLAUDE.md` or
docs, not here. For the Arche workspace read `skills/rust-architecture/references/arche.md`.
