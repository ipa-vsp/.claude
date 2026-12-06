# Architecture Context

This project is set up with **Claude Skills**, **sub-agents**, and
**rules** to facilitate ROS 2 development following **Clean
Architecture** principles. This file is the persistent orientation
note Claude reads on every session; deep content lives in `skills/`,
`rules/`, `agents/`, and `commands/`.

## Skills

### ROS 2 core

| Skill                  | Description                                | Key Components |
| ---------------------- | ------------------------------------------ | -------------- |
| `ros2-node-creation`   | Clean-arch compliant nodes (Py / C++)      | Node templates, packaging, DI, QoS profiles |
| `ros2-lifecycle`       | Managed (lifecycle) nodes                  | Lifecycle templates, state transitions, clients |
| `ros2-messaging`       | Pub/Sub patterns                           | Domain-driven publishers, thread-safe buffers, synchronization |
| `ros2-service-action`  | Services and Actions                       | Server/Client wrappers, domain use case integration |
| `ros2-launch-config`   | Modular launch files                       | Composition, `IncludeLaunchDescription`, parameters, C++ executables |
| `ros2-transforms`      | TF2 management                             | TF2 wrappers without leaking `geometry_msgs` into domain |
| `ros2-diagnostics`     | Health monitoring                          | `diagnostic_updater` integration, frequency monitoring |
| `ros2-bag`             | Data recording                             | Programmatic rosbag2 record / replay |
| `ros2-testing`         | Testing strategy                           | Unit (domain), integration (node), E2E (launch), GTest/GMock |
| `ros2-control`         | Hardware control framework                 | Hardware interfaces, controllers, API compatibility, URDF |

### Simulation & RL (Isaac Lab)

| Skill      | Description                                                              | Key Components |
| ---------- | ------------------------------------------------------------------------ | -------------- |
| `isaaclab` | NVIDIA Isaac Lab simulation & RL framework (master router to `./skills/`) | Manager-based & direct envs, RL training (RSL-RL, RL-Games, SKRL, SB3), PhysX & Newton backends, sensors, actuators, domain randomization, multi-GPU |

The `isaaclab` skill routes to specialized sub-skills under `.agents/skills/isaaclab/skills/`:
- **User**: `create-environments`, `train-rl-agents`, `train-multi-gpu`, `debug-rl-training`, `use-sensors-actuators`, `domain-randomization-events`, `plan-manipulation-tasks`, `diagnose-joint-poses`, `select-backends`, `use-presets`, `prepare-assets-for-newton`, `isaaclab-transferring-policies-sim-to-sim`, `migrate-from-isaac-gym`, `migrate-2x-to-3x`, `install-isaac-lab`, `setup-troubleshooting`, `convert-direct-to-manager`.
- **Developer**: `pr-workflow`, `coding-style`, `changelog-fragments`, `isaaclab-updating-environment-docs`.

### Language / framework

| Skill                  | Description |
| ---------------------- | ----------- |
| `python-patterns`      | Pythonic idioms, PEP 8, type hints, robustness |
| `python-testing`       | pytest, TDD, fixtures, mocking, parametrization, coverage |
| `cpp-coding-standards` | C++ Core Guidelines — modern, safe, idiomatic C++ |
| `cpp-testing`             | GoogleTest / CTest authoring, flaky-test diagnosis, coverage / sanitizers |
| `rust-patterns`        | Idiomatic Rust 2024 — ownership, typed errors (thiserror/anyhow), traits, concurrency, async, clippy |
| `rust-testing`         | cargo test unit / integration / doc tests, proptest, mockall, llvm-cov, flaky-test guardrails |
| `pytorch-patterns`     | Training pipelines, model architectures, data loading |
| `ai-first-engineering`    | Engineering operating model for teams where AI agents produce most code |
| `content-engine`       | Platform-native content systems (non-ROS, general use) |

### Tooling

| Skill            | Description |
| ---------------- | ----------- |
| `harness2-setup` | Install Harness² (`harness2-cli` fork) and set up a project for Claude Code / Codex / agy: init, guardrails, first task, doctor, dry-run. Never starts a real run. See `wiki/runbooks/Harness2 setup and usage.md` |
| `rea-wiki-vault` | Portable router to this vault from any workspace (Claude `/rea-wiki-vault`, Codex `$rea-wiki-vault`, agy): `--help`, `doctor`, `bootstrap`, `init`/`map`/`graph` a target, and routes for trace / ingest / query / debug / test / experiment / adr / runbook / lint / rea. Helper `scripts/vault.py` previews by default; `--apply` writes. Defers to this vault's `CLAUDE.md`. Installer + tests stay in `rea-wiki-vault-skill/` |
| `plugin-skills-setup` | Install / check / update / uninstall the plugin skills below (ponytail, caveman) at user scope, default mode off; confirms built-in `/simplify`. `scripts/setup_plugins.sh check \| install \| defaults \| uninstall`. Never touches `statusLine`; never installs the caveman CLI |

### Plugin skills (installed per machine, user scope)

Not files in this repo: Claude Code plugins installed with `/plugin-skills-setup`
(`/simplify` is built in). ponytail and caveman are **off until asked** on this machine.

| Skill | Use it when | Don't use it for |
| ----- | ----------- | ---------------- |
| `/simplify` (built in) | A change works and you want the diff tidied before commit/PR: reuse, less nesting, fewer layers. Quality only, no bug hunt: run `/code-review` first, then `/simplify` | Finding bugs |
| `/ponytail [lite\|full\|ultra\|off]` (DietrichGebert/ponytail) | New features where the agent over-builds (extra abstractions, speculative options). `/ponytail-audit` and `/ponytail-debt` rank bloat in existing code; `/ponytail-review` reviews a diff for it | Safety-critical paths, lifecycle/QoS boilerplate the rules require: ROS 2 rules in `rules/` win over "less code" |
| `/caveman` (JuliusBrussee/caveman) | Fast back-and-forth coding when you know the context; saves output tokens. "normal mode" ends it | Explanations, design discussions, docs, ADRs, reviewer-agent reports |

### Learning (manual-only)

| Skill | Description |
| ----- | ----------- |
| `robotics-mentor` | Socratic tutoring across all of robotics (not workspace-specific): Claude asks, the user derives the answer; for any implementation request (snippet → plan → architecture, any language) Claude guides one step per turn in chat — exact file/location, snippet, explanation, diagram — and the user types it in and says "next" (Claude never edits files) |

**`robotics-mentor` is manual-only — never load it automatically, by topic
match, or because a message sounds like a learning question ("explain…", "help
me understand…", "why does…"). Only a literal `/robotics-mentor` activates it.**
Once activated it stays on for the session until the user says "just tell me" /
"exit mentor". Every other skill in this file auto-matches as usual.

To use a skill, reference its file (e.g.
`.agents/skills/ros2-node-creation/SKILL.md` or
`.agents/skills/isaaclab/SKILL.md`).

## Sub-agents

All sub-agents run on **Opus**. They group into two opt-in workflows:
**`uab`** (building / reviewing code) and **`uat`** (running &
testing the live system).

### `uab` — build & review agents

| Agent | When to use |
|-------|-------------|
| `clean-arch-architect` | **Before** writing ROS 2 code — node vs use case, topic vs service vs action, compose vs split, where a new port belongs. Returns an architectural recommendation with trade-offs, not code. |
| `ros2-style-reviewer`  | **Before** opening a ROS 2 PR — Clean Architecture, lifecycle, QoS, pluginlib, tests, build manifests. Returns a punch list with `file:line` anchors. |
| `code-reviewer`        | After any code change — general quality, security, maintainability review. MUST be used after edits. |
| `cpp-reviewer`         | After any C++ change — memory safety, modern C++ idioms, concurrency, performance. MUST be used for C++. |
| `python-reviewer`      | After any Python change — PEP 8, Pythonic idioms, type hints, security, performance. MUST be used for Python. |
| `cpp-build-resolver`   | When a C++ / CMake / linker build fails — surgical fixes, minimal changes. |
| `pytorch-build-resolver` | When PyTorch training or inference crashes — tensor shape, device, gradient, DataLoader, AMP issues. |
| `ros2-runtime-diagnoser` | When a runtime failure is reported via a pasted log / stack trace / `~/.ros/log` dump — parses, reproduces, isolates root cause, applies a skill-guided fix. |

### `uat` — run & test agents

A pipeline driven by the **main session**: `uat-runner` →
`uat-injector` → `uat-diagnoser` → `uat-fixer` → (re-run `uat-runner`).

| Agent | When to use |
|-------|-------------|
| `uat-runner`    | Starts the app/command under test (`ros2 launch` / `run`, python / C++ binary, `colcon test`). Asks for the command if none is given. |
| `uat-injector`  | Injects the target/goal(s) (`topic pub`, `service call`, `action send_goal`, param set) — single or multiple. Asks for the goal(s) if none given. |
| `uat-diagnoser` | Monitors & diagnoses the result (read-only); reuses the symptom→cause→skill routing of `ros2-runtime-diagnoser`. Hands off to `uat-fixer`. |
| `uat-fixer`     | Applies the minimal, layer-respecting fix; names a uab agent/skill to escalate to when needed. Main session then re-runs `uat-runner`. |

### Agent delegation policy (opt-in via `uab` / `uat`)

**Default: do NOT spawn sub-agents.** Behave normally and handle tasks
inline.

Two per-message opt-in triggers activate the routing tables below. The
opt-in applies to **that message only** — it does not persist unless a
later message repeats the trigger. A message may contain both.

* **`uab`** — *Use Agents for Building.* Activates the build/review
  routing table.
* **`uat`** — *Use Agents for Testing.* Activates the run/test loop.

When a trigger is present, proactively start the matching sub-agent(s)
for any row the task hits, announcing each spawn in one line first.

#### `uab` routing

| Trigger (what just happened / is about to happen) | Spawn this agent | Timing |
| ------------------------------------------------- | ---------------- | ------ |
| About to write a new node, use case, port, or decide topic vs service vs action / compose vs split | `clean-arch-architect` | **Before** writing code |
| Finished editing any source file | `code-reviewer` | After the edit |
| Finished editing any **C++** file (`.cpp`/`.hpp`/`.cc`/`.h`) | `cpp-reviewer` (in addition to `code-reviewer`) | After the edit |
| Finished editing any **Python** file (`.py`) | `python-reviewer` (in addition to `code-reviewer`) | After the edit |
| About to open a ROS 2 / Nav2 PR (or user asks to prep/open one) | `ros2-style-reviewer` | **Before** the PR |
| A C++ / CMake / linker build fails | `cpp-build-resolver` | On failure |
| PyTorch training or inference crashes | `pytorch-build-resolver` | On failure |
| A runtime failure is reported via a pasted log / stack trace / log dump | `ros2-runtime-diagnoser` | On report |

`uab` guidelines:
* **Batch reviews.** After a related set of edits is complete (not after
  every single `Edit` call), trigger the reviewer(s) once on the whole
  change. Don't re-spawn mid-sequence.
* **Skip when trivial.** Pure docs/comment/whitespace edits, or changes
  the user told you not to review, do not trigger a reviewer.
* **One architect pass per feature** — consult `clean-arch-architect`
  once for the design, not for each file it produces.

#### `uat` routing (main-session-orchestrated loop)

The main session runs the agents in sequence, passing each one's report
to the next, and **re-runs `uat-runner` after `uat-fixer`** to confirm.

| Step | Spawn this agent | What it does |
| ---- | ---------------- | ------------ |
| 1. Bring the system up | `uat-runner` | Runs the command under test. **Asks the user** for the run command if not provided. |
| 2. Drive the behaviour | `uat-injector` | Injects single/multiple goal(s). **Asks the user** for the goal/command if not provided. |
| 3. Observe & diagnose | `uat-diagnoser` | Monitors the result, isolates root cause (read-only), names the fix skill. |
| 4. Fix | `uat-fixer` | Applies the minimal fix. May **name** a uab agent/skill to escalate to (it cannot spawn agents itself). |
| 5. Confirm | `uat-runner` (re-run) | Main session re-runs the loop from step 1/2 to verify the fix. |

`uat` guidelines:
* **Runner and Injector must ask** when the command or goal is missing —
  never guess a package, executable, or payload.
* **Sub-agents don't nest.** `uat-fixer` reports an escalation target
  (e.g. `cpp-build-resolver`, `clean-arch-architect`); the main session
  spawns it, then resumes the loop.
* **Stop on PASS.** If `uat-diagnoser` reports PASS, end the loop — do
  not run the Fixer.

The user can always say "skip the agents" / "no review" to suppress
either workflow for a given task.

## Rules

| Rule file                | What it constrains |
| ------------------------ | ------------------ |
| `ros2_general.md`        | Project-wide ROS 2 conventions (naming, layout, launch, params) |
| `ros2_nodes.md`          | Node design — lifecycle, callback groups, parameters |
| `ros2_communication.md`  | Topic naming, QoS profiles, custom interfaces |
| `testing.md`             | Unit / integration / launch test coverage requirements |
| `robot_specific.md`      | Robot-level overrides — replace per project |
| `colcon_build.md`        | Workspace build standards, execution directory constraints, colcon best practices |

## Conventions worth remembering

* **Domain code does not import `rclpy`, `rclcpp`, or any `*_msgs`
  package.** If it needs ROS, it is not domain.
* **Lifecycle by default** for anything owning a resource (sensor,
  actuator, hardware bridge).
* **`declare_parameter` for every parameter** — silent
  `get_parameter` on undeclared names is a bug.
* **QoS matches semantics** — sensor data = best-effort, commands =
  reliable, latched config = transient-local.
* **Tests run via `colcon test`** — never `sleep(N)` to synchronize;
  use futures, conditions, or `launch_testing.ReadyToTest`.
* **Manager-based by default for Isaac Lab** — direct environments only
  for migrations or custom control flow prototypes. Use suffixless task names
  in smoke-test and training commands.

## Common commands

```bash
# Build the workspace
colcon build --symlink-install
source install/setup.bash

# Test
colcon test --packages-select <pkg>
colcon test-result --all
```

See `.claude/commands/ros2.md` for the full reference card (`colcon`,
`ros2`, `rqt`, etc.).
# graphify
- **graphify** (`.agents/skills/graphify/SKILL.md`) - any input to knowledge graph. Trigger: `/graphify`
When the user types `/graphify`, use the installed graphify skill or instructions before doing anything else.
