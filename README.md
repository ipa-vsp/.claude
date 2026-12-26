# Skills, agents and rules for software development

A `.claude/` folder for Claude Code and other coding agents. It works for any project: C++, Python,
Rust, ROS 2 and robotics, machine learning, and more. Each skill loads only when the task needs it.

```text
CLAUDE.md     Short router, read in every session
rules/        Constraints: one general file always, two only for matching files
skills/       28 skills, loaded on demand
agents/       9 sub-agents, off until a message says uab or uat
commands/     /ros2 reference card
docs/         Prompt templates
scripts/      link-agents.sh, check_collection.py
```

| Thing | Loaded | How you trigger it |
|---|---|---|
| `rules/development.md` | Every session | Always on |
| `rules/testing.md`, `rules/ros2.md` | When a matching file is opened | Automatic |
| Skills | On demand | Describe the task, or type `/<skill-name>` |
| `robotics-mentor` | Manual only | Type `/robotics-mentor` |
| Agents | Never by default | Write `uab` or `uat` in the message |

Copy a starting prompt from [docs/prompt-templates.md](docs/prompt-templates.md).

## Skills

### General development

| Skill | Use it for |
|---|---|
| `clean-architecture` | Where code belongs, layers and ports, in any language; when **not** to add a layer |
| `debugging` | From symptom to proven cause to regression test, in any system |
| `code-simplify` | Tidy a working diff in agents without a built-in `/simplify` |

### Languages and frameworks

| Skill | Use it for |
|---|---|
| `python-development` | Python code, pytest, uv, ruff, type checking |
| `cpp-development` | C++17 to C++23, CMake, GoogleTest, sanitizers, real-time code |
| `rust-patterns` | Everyday Rust: ownership, errors, traits, async |
| `rust-architecture` | Crate layout, public API, plugins |
| `rust-ffi` | Rust with C++ through `cxx` |
| `rust-testing` | Rust tests, numerical tolerances, parity with C++ |
| `pytorch-patterns` | Models, training loops, data loading |

### Robotics

| Skill | Use it for |
|---|---|
| `ros2-development` | Nodes, QoS, services, actions, launch, TF2, bags, diagnostics; Lyrical, with notes for Jazzy and Humble |
| `ros2-control` | Hardware interfaces and controllers, migration to Lyrical |
| `ros2-testing` | Unit, node and launch tests |
| `isaaclab` | Isaac Lab environments and RL training; routes to its own sub-skills |
| `robotics-planning-benchmark` | Fair, repeatable planner, IK and collision benchmarks |
| `robotics-mentor` | Learning mode, see below |

### Knowledge, writing and tools

| Skill | Use it for |
|---|---|
| `rea-wiki-vault` | Query the knowledge vault before a task, record the result after it |
| `graphify` | Knowledge graph of code and documents |
| `doc-coauthoring` | Decision documents, RFCs, SOPs, reports |
| `humanizer` | Make prose sound less machine-written |
| `ste` | Simplified Technical English, only with `/ste` |
| `linkedin-post`, `cv-toolkit` | Posts; CV review |
| `excalidraw-diagram`, `paper2video` | Diagrams; a video from a paper |
| `prompt-master`, `handoff` | Structure a long request; continue in a new session |
| `plugin-skills-setup` | Install or check ponytail and caveman |

### Slash command

`/ros2` shows a reference card for `colcon`, `ros2` and `rqt`.

### Learning mode — `/robotics-mentor`

Every other skill exists to make Claude produce the work. This one exists to
make **you** produce it.

```
/robotics-mentor   why does my arm jerk at the start of every trajectory?
/robotics-mentor   I want to actually understand TF frame conventions
```

Claude switches to an expert-mentor stance: one question per turn, aimed at the
edge where your model stops being correct, and anything you get wrong is
explained through a concrete example — from your own code where possible,
otherwise from your robot or a canonical scenario — then handed back to you.

**You type every line that ends up in the repo — Claude never edits your
files.** Ask for help writing or implementing anything — a snippet, a file, a
feature, your own plan, a whole framework or architecture, in any language —
and Claude guides you step by step in the chat, modelled on the official ROS 2
tutorials. It opens with a block diagram of the end state and a numbered step
list, then gives **one step per turn**: the exact file and anchor ("after line
14 `find_package(rclcpp REQUIRED)`"), the snippet with surrounding context, what
it does and *why*, how it connects to the rest (block diagram / flowchart /
sequence diagram where useful), the build wiring, and a check command. You type
it in, run the check, and say **"next"**. Debugging stays
Socratic: Claude descends a five-rung hint ladder one rung per turn — region →
symptom question → concept → contract/signature → *a failing test you make
pass* — until *you* find the cause; only then does it show the fix in the chat.
Facts are free: API signatures, return types, units, and build mechanics come
back immediately, because withholding a lookup is friction, not teaching.

It is **general robotics**, not scoped to this workspace: ROS 1/2 and non-ROS,
kinematics, control, state estimation, perception, planning, behaviour trees,
embedded and real-time, sim-to-real, RL. `references/probe-questions.md` inside
the skill carries question banks and the common misconceptions per domain.

| | |
| --- | --- |
| **Enter** | `/robotics-mentor` — the *only* way in. It never triggers on its own, no matter how much a question sounds like learning. |
| **Duration** | Stays on for the rest of the session, across follow-ups and topic changes. |
| **Exit** | "just tell me", "answer directly", "exit mentor" — then you get a full direct answer. These are treated as a decision and honoured immediately. |
| **Stuck ≠ exit** | "I don't get it" is struggle, not a request to leave. Claude makes the step *smaller* — shrinks the question, suggests an experiment, or gives the category of the answer — rather than folding. |
| **Auto-exit** | Claude breaks character by itself, and says so, for anything touching real hardware or safety (stated plainly and immediately — never Socratic about physical risk), pure lookups, or visible frustration. |

### Plugin skills (per machine, every agent)

Installed at user scope through each agent's own plugin manager, not stored in this repo.
One script covers **Claude Code, Codex, Antigravity CLI (`agy`) and GitHub Copilot CLI**;
agents not on PATH are skipped. ponytail and caveman are **off until asked**
in the main session; the sub-agents have their own short version built in.

```bash
SP=.claude/skills/plugin-skills-setup/scripts/setup_plugins.sh
$SP check                          # what is installed, per agent, and the default modes
$SP install all --dry-run          # show every command first
$SP install all                    # ponytail + caveman + simplify on every agent
$SP install caveman --agent codex  # one plugin, one agent
```

Then restart each agent; in Codex run `/hooks` once and trust the new hooks.
Details (what goes where, telemetry, uninstall limits): `skills/plugin-skills-setup/SKILL.md`.

| Skill | Claude Code | Codex | agy | Copilot CLI | Use it when |
| ----- | ----------- | ----- | --- | ----------- | ----------- |
| simplify | `/simplify` (built in) | `$code-simplify` | `/code-simplify` | `/code-simplify` | A working diff needs tidying before commit/PR (review for bugs first) |
| ponytail | `/ponytail` | `$ponytail` | `/ponytail` | `/ponytail:ponytail` | The agent over-builds new features; `-audit` / `-debt` / `-review` variants; `off` to stop |
| caveman | `/caveman` | `$caveman` | `/caveman` | `/caveman` | Short replies, fewer output tokens in quick coding/debug loops; "normal mode" to stop |

Repo skills (`skills/`) reach the same agents through workspace links, not this script:
`.claude/scripts/link-agents.sh codex agy copilot` from the workspace root (see
[Other coding agents](#other-coding-agents-codex-antigravity-)).

## Agents

Agents run in their own context and return a report. They are off by default. The trigger counts for
one message only; "skip the agents" switches them off.

```text
uab  add retry with backoff to the upload client
     -> uab-architect -> code -> uab-test-writer -> uab-reviewer

uat  run ./server --port 8080 and check that POST /items returns 201
     -> uat-operator -> (if wrong) uat-diagnoser -> uat-fixer -> uat-operator
```

| Agent | Job | Edits files | Model |
|---|---|---|---|
| `uab-architect` | Design with trade-offs, before code | no | opus |
| `uab-test-writer` | Tests that are proven to fail | tests only | opus |
| `uab-build-fixer` | Broken builds: CMake, colcon, cargo, uv, npm | yes | opus |
| `uab-ml-debugger` | Training crashes, NaN, no learning | yes | opus |
| `uab-reviewer` | One review for every language | no | opus |
| `uab-safety-reviewer` | Motion, actuators, irreversible operations | no | opus |
| `uat-operator` | Start, drive, observe, stop | no | sonnet |
| `uat-diagnoser` | Root cause with evidence; also for pasted logs | no | opus |
| `uat-fixer` | Smallest fix with a regression test | yes | opus |

- Agents find the project type and load the matching skill. The routing table is in `CLAUDE.md`.
- Agents cannot ask you. They return `NEEDS_INPUT` or `NEEDS_APPROVAL`, and the main session asks.
- `uat-operator` stops before it moves real hardware, changes production data or costs money.
- "No" under *Edits files* means that the agent has no edit tool. It still has Bash, so this is an
  instruction, not a sandbox. Use Claude Code permissions for a hard limit.
- Each agent has short built-in rules for ponytail (least code) and caveman (short reports), also
  without the plugins. The table of what applies where is in `CLAUDE.md`.

## Rules

| File | Loads | Content |
|---|---|---|
| `development.md` | Always | Smallest change, layers, checked input, proof, ask first |
| `testing.md` | Test files | No sleeps, tests that can fail |
| `ros2.md` | ROS 2 files | Build, parameters, QoS, frames, hardware |

Put facts about one robot or project in that project's `CLAUDE.md`, not here.

## Change the collection

**A skill** is `skills/<name>/SKILL.md`, lower case with hyphens:

```markdown
---
name: my-skill
description: Does X and Y. Use when the user does A, B or C.
---
```

- The description decides when it loads: third person, what it does **and** when to use it, the words a
  user would type, at most 1024 characters.
- Write only what the model does not know already: decisions, traps, project conventions, checks.
- Keep `SKILL.md` under 500 lines. Put details in `references/`, one level deep, and say when to read
  each file.
- Run every code example once before you add it.
- Try it on three real requests: one that should load it, one that should not, one hard case.
- For a manual-only skill, start the description with "EXPLICIT INVOCATION ONLY" and add a line to
  `CLAUDE.md`. In Claude Code, `disable-model-invocation: true` enforces it.

**An agent** is `agents/<name>.md`. Give it one job, the fewest tools, a fixed report format and a stop
condition. Add it to the routing table in `CLAUDE.md`, or it never starts.

**A plugin** with hooks: do not copy its `SKILL.md`. Add a line to `REGISTRY` in
`skills/plugin-skills-setup/scripts/setup_plugins.sh`.

Then update the tables here and in `CLAUDE.md`, and run:

```bash
python3 scripts/check_collection.py
```

It finds broken links, wrong names, files that are too long, and skills or agents that the tables forget.

## Other coding agents (Codex, Antigravity, …)

`.claude/` is the single source of truth. `scripts/link-agents.sh` exposes it
to other coding agents by creating **relative symlinks** in the current
directory (run it from the workspace root), or in `<path>` with `-l <path>`,
which also adds a `<path>/.claude` symlink the agent links go through — nothing is copied, so editing a skill,
rule, or agent here updates every agent at once. Same pattern as
`IsaacLab/.claude/skills -> ../.agents/skills`, just pointing the other way.

```bash
.claude/scripts/link-agents.sh codex agy          # create links for Codex + Antigravity
.claude/scripts/link-agents.sh --list             # supported agents and their links
.claude/scripts/link-agents.sh all                # every supported agent
.claude/scripts/link-agents.sh --remove codex     # remove that agent's links
.claude/scripts/link-agents.sh -l ~/other_ws codex   # links + .claude in ~/other_ws
.claude/scripts/link-agents.sh -l ~/other_ws -r codex  # remove (drops .claude when unused)
```

Result for `codex agy`:

```
AGENTS.md           -> .claude/CLAUDE.md
.agents/skills      -> ../.claude/skills
.agents/rules       -> ../.claude/rules      # Antigravity workspace rules
.agents/workflows   -> ../.claude/commands   # Antigravity workflows
.codex/skills       -> ../.claude/skills
```

| Agent (`name`, aliases) | Links created |
| ----------------------- | ------------- |
| `codex` (`openai`) — OpenAI Codex CLI | `AGENTS.md`, `.agents/skills`, `.codex/skills` |
| `agy` (`antigravity`) — Google Antigravity | `AGENTS.md`, `.agents/{skills,rules,workflows}` |
| `gemini` (`gemini-cli`) — Gemini CLI | `GEMINI.md`, `.gemini/{skills,agents}` |
| `cursor` — Cursor | `AGENTS.md`, `.cursor/{skills,agents,commands}` |
| `copilot` (`github`, `vscode`) — GitHub Copilot | `.github/copilot-instructions.md`, `.github/skills` |
| `opencode` — OpenCode | `AGENTS.md`, `.opencode/{skills,commands}` |
| `windsurf` — Windsurf | `AGENTS.md`, `.windsurf/{skills,rules,workflows}` |
| `kiro` (`kiro-cli`) — Kiro | `.kiro/skills`, `.kiro/steering` |
| `cline` — Cline | `AGENTS.md`, `.agents/skills`, `.clinerules` |
| `amp` — Amp | `AGENTS.md`, `.agents/skills` |
| `roo` (`roo-code`) — Roo Code | `AGENTS.md`, `.roo/{skills,rules}` |
| `goose` — Goose | `AGENTS.md`, `.goose/skills` |

Behaviour:

* **Idempotent** — re-running reports `ok` for links already in place.
* **Never clobbers** — an existing real file/dir, or a symlink pointing
  elsewhere, is left untouched with a `WARN`.
* **`--remove` only deletes links that point back into `.claude/`**, then
  drops the agent's folder if it is now empty. Links are shared between
  agents (`AGENTS.md`, `.agents/skills`), so removing one agent can remove a
  link another still uses — re-run the script for the remaining agents.
* **Only native formats are linked.** Codex subagents (`.codex/agents/*.toml`)
  and Gemini CLI commands (`.toml`) use TOML, and Copilot agents need an
  `.agent.md` suffix, so `agents/` and `commands/` are not linked for those.
  Rules in `rules/` are auto-loaded only by Claude Code and the agents with a
  rules link above; for the rest, `AGENTS.md` (= `CLAUDE.md`) is the entry
  point and lists them. The `paths:` filter is a Claude Code feature: other
  agents may load every rule every time.
* **No `AGENTS.md` or `.agents/` is stored in this repository.** The script
  creates them as links in the workspace, so they cannot become outdated.
* **Agent-specific wording** — skills and `CLAUDE.md` mention Claude Code
  features (`uab`/`uat`, slash commands, sub-agent names). Other agents read
  them as plain instructions; tool names in agent frontmatter may not map 1:1.

Add a new agent by adding one line to `MAPPINGS` (and `DESCRIPTIONS`) in the
script: `"<link path from workspace root>:<path inside .claude/>"`.

## Settings

`settings.json` and `settings.local.json` are ignored by git and stay on your machine. A good start is
to allow the build and test commands you use, ask before `git push`, and deny `sudo` and reading `.env`
and `~/.ssh`.
